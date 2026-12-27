class_name Avalanche
extends Node3D
## Avalanche qui suit la course. Elle accélère pour rester sur les talons du dernier, puis avance à
## son propre rythme : celui qui roule plus lentement qu'elle finit par être rattrapé.

const N := 46

var s := -90.0
var v := 0.0
var _track: Track
var _speed := 40.0      # rythme de croisière, m/s
var _gap := 95.0        # au-delà de cette distance du dernier, elle accélère
var _delay := 2.0
var _bits: MultiMeshInstance3D
var _seed := []         # [écart latéral -1..1, recul, hauteur, taille, phase]
var _clouds := []
var _t := 0.0
var _quiet := false

func setup(track: Track, pace: float, quiet: bool) -> void:
	_track = track
	var c := track.course.avalanche
	_speed = c.speed * pace
	_gap = c.gap
	_delay = c.delay
	_quiet = quiet
	visible = false
	if quiet and DisplayServer.get_name() == "headless":   # simulations : aucun rendu
		return
	var k := MeshKit.new(0.03)
	k.ball(Vector3.ZERO, Vector3.ONE, Color("eaf3fb"), 4, 7)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = k.build()
	mm.instance_count = N
	_bits = MultiMeshInstance3D.new()
	_bits.multimesh = mm
	_bits.material_override = MeshKit.material()
	add_child(_bits)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in N:
		var back := rng.randf() * rng.randf() * 34.0
		_seed.append([rng.randf_range(-1.0, 1.0), back, rng.randf(), rng.randf_range(1.6, 3.6) + back * 0.13, rng.randf() * TAU])
	for i in 5:   # nuages de poudreuse
		var p := Fx.powder_trail()
		p.amount = 34
		p.lifetime = 1.5
		p.emission_box_extents = Vector3(4.0, 1.2, 3.0)
		p.direction = Vector3(0, 1, 0)
		p.spread = 60
		p.initial_velocity_min = 4.0
		p.initial_velocity_max = 13.0
		p.scale_amount_min = 4.0
		p.scale_amount_max = 11.0
		p.position = Vector3.ZERO
		add_child(p)
		_clouds.append(p)

func advance(dt: float, last: float, time: float) -> void:
	_t += dt
	if time < _delay:
		return
	var want := _speed
	if last < INF:
		want += maxf(0.0, last - s - _gap) * 1.2   # jamais hors course
	v = move_toward(v, want, 30.0 * dt)
	s = minf(s + v * dt, _track.course.finish_s - 25.0)   # elle meurt juste avant l'arrivée
	if _bits:
		_show()

func _show() -> void:
	visible = s > 1.0
	if not visible:
		return
	for i in N:
		var q: Array = _seed[i]
		var at := clampf(s - q[1] + 2.0 * sin(_t * 5.0 + q[4]), 0.0, _track.length - 2.0)
		var w := _track.half_width(at) + 3.0
		var d: float = q[0] * w
		var edge := clampf(d, -_track.half_width(at), _track.half_width(at))
		var p := _track.point(at, edge) + _track.right(at) * (d - edge)
		p.y += q[2] * (2.0 + q[1] * 0.28) + 1.1 * absf(sin(_t * 7.0 + q[4]))
		_bits.multimesh.set_instance_transform(i, Transform3D(Basis(_track.right(at), -_t * 9.0 + q[4]).scaled(Vector3.ONE * q[3]), p))
	for i in _clouds.size():
		var at := clampf(s - 3.0, 0.0, _track.length - 2.0)
		_clouds[i].global_position = _track.point(at, (i - 2) * 0.42 * _track.half_width(at), 1.5)
		_clouds[i].emitting = v > 5.0
