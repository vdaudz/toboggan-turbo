class_name Avalanche
extends Node3D
## Avalanche qui suit la course. Elle a son propre rythme et charge par vagues : une descente propre lui
## échappe (sauf en difficile, où il faut aussi de l'élan), un retardataire non. Une erreur ne coûte que le temps perdu, jusqu'à la quatrième : là, elle
## colle aux talons du dernier.
## Elle ne se laisse jamais distancer au point de disparaître.

const BITS := 60          # blocs qui roulent au pied du front
const LOBES := 120        # volutes de poudreuse, de plus en plus hautes vers l'arrière
const SEEN := 60.0        # menace visible à partir de cette distance, m
const PACE := [43.0 / 47.5, 1.0, 52.0 / 47.5]   # rythme selon le niveau : 43, 47,5 et 52 m/s à Whistler
const GRACE := [10.0, 8.0, 5.0]   # répit après une erreur selon le niveau, s : elle reste à 12 m au moins
const FATAL := 4          # nombre d'erreurs qui la lance aux trousses d'un pilote
const CLOSE := 30.0       # distance à laquelle elle revient alors, m
const WARN := 2.0         # durée minimale de menace visible avant d'emporter quelqu'un, s

var s := -90.0
var v := 0.0
var _track: Track
var _speed := 40.0      # rythme de croisière, m/s
var _gap := 95.0        # au-delà de cette distance du dernier, elle accélère
var _delay := 2.0
var grace := 8.0
var _surge := 0.0       # vitesse de plus au sommet d'une vague, m/s
var _bits: MultiMeshInstance3D
var _lobes: MultiMeshInstance3D
var _seed := []         # [écart latéral -1..1, recul, hauteur, taille, phase]
var _seed2 := []
var _clouds := []
var _t := 0.0

func setup(track: Track, level: int, quiet: bool) -> void:
	_track = track
	var c := track.course.avalanche
	_speed = c.speed * PACE[level]
	_gap = c.gap
	_delay = c.delay
	grace = GRACE[level]
	_surge = c.get("surge", 0.0)
	visible = false
	if quiet and DisplayServer.get_name() == "headless":   # simulations : aucun rendu
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	_bits = _multi(BITS, Color("dfeaf6"), 4, 6)
	_lobes = _multi(LOBES, Color("f6f9fd"), 5, 9)
	for i in BITS:
		_seed.append([rng.randf_range(-1.0, 1.0), rng.randf() * 9.0, rng.randf(), rng.randf_range(0.5, 1.7), rng.randf() * TAU])
	for i in LOBES:
		var back := 34.0 * float(i) / LOBES
		_seed2.append([rng.randf_range(-1.0, 1.0), back, rng.randf(), rng.randf_range(1.8, 3.2) + back * 0.11, rng.randf() * TAU])
	for i in 7:   # panaches de poudreuse
		var p := Fx.powder_trail()
		p.amount = 40
		p.lifetime = 1.6
		p.emission_box_extents = Vector3(4.0, 1.5, 3.0)
		p.direction = Vector3(0, 1, 0)
		p.spread = 65
		p.initial_velocity_min = 4.0
		p.initial_velocity_max = 15.0
		p.scale_amount_min = 5.0
		p.scale_amount_max = 14.0
		p.position = Vector3.ZERO
		add_child(p)
		_clouds.append(p)

func _multi(n: int, col: Color, rings: int, segs: int) -> MultiMeshInstance3D:
	var k := MeshKit.new(0.02)
	k.ball(Vector3.ZERO, Vector3.ONE, col, rings, segs)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = k.build()
	mm.instance_count = n
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = MeshKit.material()
	add_child(mi)
	return mi

## `prey` : le dernier encore en piste. `limit` : elle ne peut pas aller plus loin pour
## l'instant, car quelqu'un vient tout juste de la voir arriver.
func advance(dt: float, prey: Racer, time: float, limit := INF) -> void:
	_t += dt
	if time < _delay:
		return
	var steep := clampf(0.56 + 1.15 * _track.grade_at(maxf(0.0, s)), 0.65, 1.25)   # elle dévale plus vite dans le raide
	var want := _speed * steep + _surge * maxf(0.0, sin(time * 0.75))
	if prey:
		var gap := prey.s - s
		want += clampf((gap - _gap) * 1.2, 0.0, 30.0)   # jamais hors course, mais sans élan qui la ferait dépasser
		if prey.errors >= FATAL:
			want = maxf(want, prey.speed() + clampf((gap - CLOSE) * 0.9, -4.0, 14.0))
	v = move_toward(v, want, 30.0 * dt)
	var to := minf(s + v * dt, _track.course.finish_s - 25.0)   # elle meurt juste avant l'arrivée
	s = maxf(s, minf(to, limit))

func _spot(at: float, x: float) -> Vector3:
	var hw := _track.half_width(at)
	var d := x * (hw + minf(12.0, hw * 0.5))
	var edge := clampf(d, -hw, hw)
	return _track.point(at, edge) + _track.right(at) * (d - edge)

## Replace tout ce qui se voit : une fois par image (Race.step), jamais à chaque pas de calcul.
func show_now() -> void:
	if _bits == null:
		return
	visible = s > 1.0
	if not visible:
		return
	var top := _track.length - 2.0
	for i in BITS:
		var q: Array = _seed[i]
		var at := clampf(s - q[1] + 2.0 * sin(_t * 5.0 + q[4]), 0.0, top)
		var p := _spot(at, q[0])
		p.y += 0.4 + 1.6 * absf(sin(_t * 6.0 + q[4])) * q[2]
		_bits.multimesh.set_instance_transform(i, Transform3D(Basis(_track.right(at), -_t * 9.0 + q[4]).scaled(Vector3.ONE * q[3]), p))
	for i in LOBES:   # chaque volute roule vers l'avant : elle monte derrière et retombe devant
		var q: Array = _seed2[i]
		var a: float = _t * (2.4 + q[2]) + q[4]
		var at := clampf(s - 1.5 - q[1] - 2.2 * cos(a), 0.0, top)
		var p := _spot(at, q[0])
		p.y += q[2] * (3.5 + q[1] * 0.62) + 1.3 * sin(a)
		var r: float = q[3] * (1.0 + 0.16 * sin(a * 1.7))
		_lobes.multimesh.set_instance_transform(i, Transform3D(Basis(_track.right(at), -a).scaled(Vector3(r, r * 0.86, r)), p))
	for i in _clouds.size():
		var at := clampf(s - 3.0, 0.0, top)
		_clouds[i].global_position = _spot(at, (i - 3) / 3.0) + Vector3.UP * 2.5
		_clouds[i].emitting = v > 5.0
