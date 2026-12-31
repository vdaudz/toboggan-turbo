class_name SnowFx
extends Node3D
## Toute la neige qui vole pendant une course : vent, gerbes, glace, impacts.
## Ne connaît ni Racer ni la physique : il écoute leurs signaux (voir Race) et n'y répond jamais. Sans lui, la course est la même.
## Tout est réservé d'avance : rien n'est créé en course, le plafond est donc tenu par construction.
## Réglages : materials/particules.tres.

const LAYER := 16                   # calque du vent de la première vue ; un calque par vue
const RIDERS := 4
const BOX := Vector3(30, 18, 30)    # boîte de flocons autour de la caméra, m
const JUMP := 160.0                 # plus vite, la caméra a changé de point de vue, m/s
const LIFE := {spray = 0.55, ice = 0.6, burst = 1.0, chip = 0.8}   # durée de vie, s

static var _puff: QuadMesh

var cfg: SnowSettings
var paused := false: set = _pause
var _winds := []        # {node, cam, last, wind}
var _sprays := []       # par pilote : [gauche, droite]
var _ices := []         # par pilote
var _flows := []        # par pilote : vitesse le long de la neige, qui entraîne ses nuages
var _iced := []         # par pilote : sur la glace à l'image précédente
var _pools := {}        # genre -> [{node, until, mine}]
var _now := 0.0
var _sway := Vector3.ZERO
var _shots := 0         # explosions tirées : graine de la suivante

func _init(settings: SnowSettings = null) -> void:
	cfg = settings if settings else SnowSettings.settings()

func _ready() -> void:
	for i in RIDERS:
		_sprays.append([_emitter(cfg.spray_amount, LIFE.spray, i * 3), _emitter(cfg.spray_amount, LIFE.spray, i * 3 + 1)])
		for p: GPUParticles3D in _sprays[i]:
			_tune(p, {scatter = 1.1, zone = Vector3(0.22, 0.05, 0.45), grow = 2.0, gravity = 6.0, drag = 0.4, opacity = 0.75, fine = 0.35})
		var ice := _emitter(cfg.ice_amount, LIFE.ice, i * 3 + 2)
		_tune(ice, {scatter = 2.4, zone = Vector3(0.6, 0.05, 0.5), grow = 2.2, gravity = 1.5, drag = 0.4, opacity = 0.8, fine = 0.3, tint = cfg.ice_tint})
		_ices.append(ice)
		_iced.append(false)
		_flows.append(Vector3.ZERO)
	_pools = {burst = [], chip = []}
	for i in cfg.burst_slots:
		var p := _emitter(cfg.burst_amount, LIFE.burst, 0, true)
		_tune(p, {grow = 1.8, gravity = 5.0, drag = 0.4, opacity = 0.75})
		_pools.burst.append({node = p, until = 0.0, mine = false, who = -1})
	for i in cfg.burst_chip_slots:
		var p := _emitter(cfg.burst_chip_amount, LIFE.chip, 0, true)
		p.draw_pass_1 = Fx.chip_mesh()
		_tune(p, {gravity = 16.0, drag = 0.2, solid = true, scatter = 5.0, zone = Vector3.ONE * 0.3})
		_pools.chip.append({node = p, until = 0.0, mine = false, who = -1})

## Particules réservées en tout : il ne peut pas y en avoir plus.
func ceiling() -> int:
	return cfg.wind_amount + RIDERS * (2 * cfg.spray_amount + cfg.ice_amount) + cfg.burst_slots * cfg.burst_amount + cfg.burst_chip_slots * cfg.burst_chip_amount

## Ce que les émetteurs peuvent vraiment produire, compté dans la scène.
func reserved() -> int:
	return get_children().reduce(func(n, p): return n + p.amount, 0)

# ------------------------------------------------------------ vues

## Une caméra de plus : ses flocons, qu'elle est seule à voir. À appeler avant la course.
func add_view(cam: Camera3D) -> void:
	var p := GPUParticles3D.new()
	p.process_material = ShaderMaterial.new()
	p.process_material.shader = preload("res://shaders/flocons.gdshader")
	p.process_material.set_shader_parameter("box", BOX)
	var q := QuadMesh.new()
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/vent.gdshader")
	m.set_shader_parameter("box", BOX)
	m.set_shader_parameter("flake", cfg.wind_flake)
	m.set_shader_parameter("opacity", cfg.wind_opacity)
	q.material = m
	p.draw_pass_1 = q
	p.lifetime = 600.0
	p.explosiveness = 1.0   # tous semés d'un coup
	p.fixed_fps = 0
	p.interpolate = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.custom_aabb = AABB(Vector3.ONE * -9000.0, Vector3.ONE * 18000.0)
	p.layers = 1 << (LAYER + _winds.size() - 1)
	p.visible = Options.wind()
	add_child(p)
	_winds.append({node = p, cam = cam, mat = m, last = Vector3.INF, wind = Vector3.ZERO})
	for i in _winds.size():
		_winds[i].node.amount = maxi(1, cfg.wind_amount / _winds.size())
		for j in RIDERS:
			_winds[i].cam.set_cull_mask_value(LAYER + j, i == j)

## Option du joueur : couper les flocons, pas les gerbes ni les impacts.
func show_wind(on: bool) -> void:
	for w in _winds:
		w.node.visible = on

## Caméra secondaire (miroir) : aucun flocon.
func hide_wind(cam: Camera3D) -> void:
	for j in RIDERS:
		cam.set_cull_mask_value(LAYER + j, false)

func _process(dt: float) -> void:
	if dt <= 0.0:
		return
	_now += dt
	_sway += Vector3(0.5, -1.4, 0.2) * dt
	for w in _winds:
		if not is_instance_valid(w.cam) or not w.cam.is_inside_tree():
			continue
		var at: Vector3 = w.cam.global_position
		var v: Vector3 = (at - w.last) / dt if w.last != Vector3.INF else Vector3.ZERO
		w.last = at
		if v.length() < JUMP:   # sinon : autre point de vue, on garde le vent d'avant
			w.wind = w.wind.lerp(v, 1.0 - exp(-12.0 * dt))
		w.mat.set_shader_parameter("wind", w.wind)
		w.mat.set_shader_parameter("streak", cfg.streak(w.wind.length()))
		w.mat.set_shader_parameter("sway", _sway)

func _pause(on: bool) -> void:
	paused = on
	set_process(not on)
	for p in get_children():
		p.speed_scale = 0.0 if on else 1.0

# ------------------------------------------------------------ signaux

## Un traîneau glisse. state : {at Transform3D, vel Vector3, dt, ground, lean -1..1 (+ = à droite), deep 0..1, ice, human}
func on_glide(i: int, state: Dictionary) -> void:
	var v: float = state.vel.length() if state.ground else 0.0
	var on := v > cfg.spray_from
	_flows[i] = state.vel if state.ground else _flows[i] * exp(-4.0 * state.dt)   # en l'air, il laisse ses nuages derrière lui
	for p: GPUParticles3D in _sprays[i] + [_ices[i]]:
		_tune(p, {flow = _flows[i] * cfg.spray_follow})
	for q in _pools.burst:
		if q.who == i and q.until > _now:
			_tune(q.node, {flow = _flows[i] * cfg.burst_follow})
	for k in 2:
		_sprays[i][k].emitting = on
	_ices[i].emitting = on and state.ice
	if on and state.ice and not _iced[i]:   # une plaque se traverse en une fraction de seconde : l'entrée fait déjà un nuage
		_crown(i, state.at.origin, state.at.basis.y, state.vel, cfg.ice_entry, 1.0, state.human, cfg.ice_tint)
	_iced[i] = on and state.ice
	if not on:
		return
	var at: Transform3D = state.at
	var path: Vector3 = state.vel * state.dt
	for k in 2:
		var side := -1.0 if k == 0 else 1.0
		var p: GPUParticles3D = _sprays[i][k]
		p.global_transform = at.translated_local(Vector3(side * 0.5, 0.08, 0.55))
		p.amount_ratio = cfg.spray_rate(v, state.lean, side, state.deep)
		_tune(p, {jet = at.basis * cfg.spray_jet(v, state.lean, side),
			path = path, up = at.basis.y, size = cfg.spray_size(v, state.lean, state.deep)})
	if state.ice:
		var p: GPUParticles3D = _ices[i]
		p.global_transform = at.translated_local(Vector3(0.0, 0.1, 0.6))
		_tune(p, {jet = at.basis.y * 2.6, path = path, up = at.basis.y, size = cfg.ice_size})

## Retour sur la neige : couronne de poudreuse, d'après le temps en l'air et la vitesse d'impact.
func on_landed(i: int, at: Vector3, up: Vector3, vel: Vector3, air: float, shock: float, mine: bool) -> void:
	_crown(i, at, up, vel, cfg.landing(air, shock), 1.0, mine)

## Figure réussie : un second nuage, plus gros. x : 0..1 selon les points.
func on_trick(i: int, at: Vector3, up: Vector3, vel: Vector3, x: float, mine: bool) -> void:
	_crown(i, at, up, vel, 0.6 + 0.4 * x, cfg.burst_trick, mine)

func _crown(i: int, at: Vector3, up: Vector3, vel: Vector3, k: float, big: float, mine: bool, tint := Color.WHITE) -> void:
	_fire("burst", i, at, mine, lerpf(0.3, 1.0, k), {up = up, tint = tint, size = lerpf(cfg.burst_small, cfg.burst_large, k) * big, zone = Vector3(0.6, 0.05, 0.6), hollow = 1.0,
		ring = cfg.burst_ring * lerpf(0.4, 1.0, k) * sqrt(big), scatter = 0.6, flow = vel * cfg.burst_follow, jet = up * 1.5 * k})

## Choc, bonus, obstacle : nuage de poudreuse et éclats, en nombre de grains.
func on_puff(at: Vector3, puffs: int, chips: int, size: float, mine: bool) -> void:
	if puffs > 0:
		_fire("burst", -1, at, mine, float(puffs) / cfg.burst_amount, {up = Vector3.UP, flow = Vector3.ZERO, tint = Color.WHITE, size = 1.5 * size, zone = Vector3.ONE * 0.4 * size, hollow = 0.0, ring = 0.0, scatter = 4.0 * size, jet = Vector3.UP * 1.5 * size})
	if chips > 0:
		_fire("chip", -1, at, mine, float(chips) / cfg.burst_chip_amount, {up = Vector3.UP, size = 0.95, jet = Vector3.UP * 3.0 * size})

# ------------------------------------------------------------ pool

## Émetteur à reprendre : un libre, sinon la plus vieille explosion d'un CPU, sinon la plus vieille d'un joueur, mais
## seulement pour un autre joueur. null : on s'en passe.
func _slot(kind: String, mine: bool) -> Variant:
	var best = null
	for q in _pools[kind]:
		if q.until <= _now:
			return q
		if q.mine and not mine:
			continue
		if best == null or (best.mine and not q.mine) or (best.mine == q.mine and q.until < best.until):
			best = q
	return best

func _fire(kind: String, who: int, at: Vector3, mine: bool, ratio: float, opts: Dictionary) -> void:
	var q = _slot(kind, mine)
	if q == null:
		return
	var p: GPUParticles3D = q.node
	q.until = _now + LIFE[kind]
	q.mine = mine
	q.who = who
	_shots += 1
	p.global_position = at
	p.amount_ratio = clampf(ratio, 0.0, 1.0)
	p.seed = _shots * 7919
	_tune(p, opts)
	p.restart(true)

func _emitter(amount: int, life: float, sd: int, once := false) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.emitting = false
	p.one_shot = once
	p.explosiveness = 0.95 if once else 0.0
	p.fixed_fps = 0           # à chaque image, sinon la gerbe se troue à haute vitesse
	p.interpolate = false
	p.use_fixed_seed = true   # clips reproductibles
	p.seed = sd + 1
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3.ONE * -60.0, Vector3.ONE * 120.0)
	p.process_material = ShaderMaterial.new()
	p.process_material.shader = preload("res://shaders/poudre.gdshader")
	p.draw_pass_1 = _quad()
	add_child(p)
	return p

func _tune(p: GPUParticles3D, opts: Dictionary) -> void:
	for k in opts:
		p.process_material.set_shader_parameter(k, opts[k])

## Bouffée de Fx, qui s'efface devant l'objectif : un nuage ne doit jamais blanchir l'écran.
static func _quad() -> QuadMesh:
	if _puff == null:
		_puff = QuadMesh.new()
		_puff.material = Fx.puff_mesh().material.duplicate()
		_puff.material.albedo_texture = Fx.cloud_texture()
		_puff.material.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		_puff.material.distance_fade_min_distance = 1.2
		_puff.material.distance_fade_max_distance = 4.0
		_puff.material.proximity_fade_enabled = true   # se fond dans la neige au lieu d'y être coupée net
		_puff.material.proximity_fade_distance = 0.35
	return _puff
