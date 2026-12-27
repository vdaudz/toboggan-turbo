class_name Racer
extends Node3D
## Un traîneau + pilote. Physique arcade maison : la vitesse suit le cap avec
## une adhérence limitée (inertie), le tout projeté sur la surface de la piste.

signal event(kind: String, racer: Racer, strength: float)

const COLORS := [Color("e5322d"), Color("35b04a"), Color("2f7fe0"), Color("ff9a1f")]
const GRAVITY := 28.0
## Sauts : gravité en vol, faible pour que ça flotte. Rien ne pousse le traîneau vers
## le haut : il quitte la neige quand le relief se dérobe plus vite qu'il ne tombe.
const AIR_G := 18.0
const LIFT := 0.0046          # vitesse d'envol sur une crête = LIFT x v² (la vitesse décide)
const AIR_MAX := 1.5         # durée maximale visée d'un vol, en s
const POP := 3.0              # coup de pouce du bouton A juste avant la lèvre, m/s
const PIPE_MIN := 4.5         # vitesse latérale minimale pour décoller du haut d'une paroi, m/s
const PIPE_MAX := 18.0        # vitesse verticale maximale d'un quarter-pipe, m/s
const RADIUS := 0.95
const HOP_T := 0.45           # sans le bouton A et hors tremplin : petit saut, durée en s
const HOP_UP := 4.0           # et élan vertical par rapport à la pente, m/s
const TURN_ASSIST := 1.3      # maniabilité : braquage dans le sens du virage
const DRIFT_KEEP := 0.5       # part du glissement qui redevient de l'élan en drift

## Chaque traîneau domine nettement dans un domaine et souffre dans un autre.
## vmax m/s, acc accélération, turn virage rad/s, grip adhérence, drift vitesse de
## charge, mass poids (bousculades), powder vitesse gardée dans la poudreuse,
## ice bonus m/s sur glace bleue, dive gain dans les plongeons, jump hauteur de saut,
## rec durée des étourdissements, line élan de « belle ligne », plow défonce les obstacles
## top : vitesse maximale m/s, élans compris
## scrub : vitesse perdue dans les virages relevés (négatif = il y gagne)
const STATS := [
	{vmax = 36.4, acc = 14.0, turn = 1.95, grip = 9.0, drift = 1.60, mass = 1.0, powder = 0.74, ice = 8.0, dive = 0.65, jump = 1.0, rec = 1.0, line = 1.7, scrub = -16.0, top = 65.0, plow = false},
	{vmax = 36.4, acc = 28.0, turn = 1.65, grip = 5.5, drift = 1.10, mass = 0.45, powder = 0.80, ice = 12.0, dive = 0.92, jump = 1.35, rec = 0.45, line = 1.0, scrub = -3.0, top = 70.0, plow = false},
	{vmax = 43.2, acc = 7.5, turn = 1.05, grip = 6.0, drift = 0.70, mass = 3.0, powder = 0.98, ice = 10.0, dive = 1.09, jump = 0.8, rec = 0.8, line = 0.8, scrub = 10.0, top = 73.0, plow = true},
	{vmax = 35.9, acc = 10.0, turn = 1.15, grip = 6.0, drift = 0.75, mass = 0.8, powder = 0.58, ice = 20.0, dive = 1.65, jump = 0.9, rec = 1.2, line = 0.8, scrub = 8.0, top = 86.0, plow = false},
]

var track: Track
var index := 0
var kind := 0
var is_human := false
var stats: Dictionary
var color := Color.WHITE

# commandes
var in_steer := 0.0
var in_drift_axis := 0.0
var in_drift_hold := false
var in_jump := false

# état
var pos := Vector3.ZERO
var vel := Vector3.ZERO
var heading := 0.0
var s := 0.0
var d := 0.0
var vy := 0.0
var grounded := true
var air_time := 0.0
var drift_dir := 0
var charge := 0.0
var boost_t := 0.0
var boost_power := 0.0
var ice_t := 0.0
var on_ice := false
var in_powder := false
var stun_t := 0.0
var slow_t := 0.0
var shield_t := 0.0
var item := ""
var place := 1
var finished := false
var finish_time := 0.0
var skill := 1.0
var pace := 1.0          # rythme général selon la difficulté des CPU
var locked := true
var bump_cd := 0.0
var crashed := false
var steer_smooth := 0.0
var shake := 0.0
var line_t := 0.0      # temps passé sur la bonne ligne dans le virage
var turn_t := 0.0
var diving := false
var _air_cd := 0.0
var _stick_t := 0.0   # après une réception, le traîneau reste collé à la neige

var model: Node3D
var tag: Label3D
var _snow: CPUParticles3D
var _chips: CPUParticles3D
var _shield: MeshInstance3D
var _basis := Basis.IDENTITY
var _spin := 0.0
var _slip := 0.0
var _squash := 0.0
var _jump_buf := 0.0
var _air_g := AIR_G
var _air_t := 1.0      # durée prévue du vol
# --- figures aériennes
var in_trick := false     # bouton Y tenu
var tricking := false
var style := 0            # points de style de la descente
var trick_w := 0.0        # 0 = assis, 1 = pose complète
var trick_rot := 0.0      # tours effectués (périlleux, kickflip)
var _trick_t := 0.0       # temps de pose
var _trick_hold := false
var _trick_end := 0.0     # nombre de tours à terminer après avoir relâché
var _trick_pts := 0       # points en attente de la réception
var _fall_t := 0.0
var _tilt: Node3D
var _rig: RiderRig
var _hug_dir := 0
var _hug_t := 0.0
var bump_t := 0.0         # déséquilibré après une bousculade
var _bump_yaw := 0.0      # sens dans lequel le traîneau part en travers
var catch_up := 0.12      # coup de main aux retardataires
var _pipe := 0.0       # côté de la paroi pendant un quarter-pipe (0 = aucun)
var _wall_cd := 0.0
var _t := 0.0

func setup(t: Track, idx: int, k: int, human: bool, name_tag: String) -> void:
	track = t
	index = idx
	kind = k
	is_human = human
	stats = STATS[k]
	color = COLORS[idx]
	model = SledModels.make(k, color)
	_tilt = Node3D.new()
	add_child(_tilt)
	_tilt.add_child(model)
	_rig = RiderRig.new()
	_rig.visible = false
	model.add_child(_rig)
	_rig.setup(k, color)
	tag = Label3D.new()
	tag.text = name_tag
	tag.font = load("res://assets/fonts/Barlow-BlackItalic.ttf")
	tag.font_size = 72
	tag.outline_size = 22
	tag.modulate = color.lightened(0.25)
	tag.outline_modulate = Color("1d2a3d")
	tag.pixel_size = 0.0055
	tag.layers = 1 << (idx + 1)   # masquée dans la vue de son propre pilote
	tag.visibility_range_begin = 9.0   # pas d'étiquette géante au contact
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.position.y = 2.35
	add_child(tag)
	_snow = Fx.powder_trail()
	add_child(_snow)
	_chips = Fx.ice_chips()
	add_child(_chips)
	_shield = MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 1.45
	sp.height = 2.9
	sp.radial_segments = 12
	sp.rings = 6
	_shield.mesh = sp
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.55, 0.85, 1.0, 0.28)
	m.rim_enabled = true
	m.rim = 1.0
	m.roughness = 0.1
	_shield.material_override = m
	_shield.position.y = 0.75
	_shield.visible = false
	_shield.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shield)

func place_at(s0: float, d0: float) -> void:
	s = s0
	d = d0
	pos = track.point(s, d)
	heading = track.yaw_at(s)
	_basis = _surface_basis()
	_apply_visual(1.0)
	grounded = true
	air_time = 0.0
	_air_cd = 0.0
	_trick_stop()
	_trick_pts = 0
	_stick_t = 0.05   # posé sur la neige : pas de chute au premier instant
	_pipe = 0.0

func speed() -> float:
	return Vector2(vel.x, vel.z).length()

func fwd() -> Vector3:
	return Vector3(-sin(heading), 0, -cos(heading))

func press_jump() -> void:
	_jump_buf = 0.4
	if grounded:
		_squash = maxf(_squash, 0.16)   # le pilote se ramasse avant la lèvre

func add_boost(t: float, power: float) -> void:
	boost_t = maxf(boost_t, t)
	boost_power = maxf(boost_power, power)
	vel += fwd() * power * 0.35

## Bousculé par un autre traîneau : projeté de côté, en travers, moins dirigeable.
func shove(push: Vector3, force: float) -> void:
	vel += push
	bump_t = maxf(bump_t, 0.35 + 0.55 * force)
	_bump_yaw = -signf(push.dot(track.right(s))) * (0.35 + 0.45 * force)
	shake = maxf(shake, 0.3 + 0.7 * force)

func hit(sev: float) -> bool:
	## Percuté par un objet ou un obstacle. Retourne false si le bouclier absorbe.
	if shield_t > 0.0:
		shield_t = minf(shield_t, 0.35)
		event.emit("shield", self, 1.0)
		return false
	if stun_t > 0.0:
		return false
	stun_t = 0.95 * sev * stats.rec
	_trick_stop()
	_trick_pts = 0
	vel *= lerpf(0.75, 0.45, sev)
	boost_t = 0.0
	drift_dir = 0
	charge = 0.0
	shake = 0.8
	event.emit("hit", self, sev)
	return true

func tick(dt: float, lead_s: float) -> void:
	_t += dt
	for q in ["boost_t", "ice_t", "stun_t", "slow_t", "shield_t", "bump_t", "_hug_t", "bump_cd", "_wall_cd", "_air_cd", "_stick_t", "_jump_buf"]:
		set(q, maxf(0.0, get(q) - dt))
	shake = maxf(0.0, shake - dt * 2.5)
	if boost_t <= 0.0:
		boost_power = 0.0
	if locked:
		return
	var steer := clampf(in_steer, -1, 1)
	if stun_t > 0.0:
		steer *= 0.25
	elif bump_t > 0.0:
		steer *= 0.45
	steer_smooth = move_toward(steer_smooth, steer, dt * 12.0)
	var v := speed()

	# --- dérapage
	var want := 0
	if in_drift_axis != 0.0:
		want = int(signf(in_drift_axis))
	elif in_drift_hold:
		want = drift_dir if drift_dir != 0 else (int(signf(steer)) if absf(steer) > 0.25 else 0)
	if stun_t > 0.0 or v < 10.0 or finished:
		want = 0
	if want != drift_dir:   # possible aussi en l'air : le drift s'engage à la réception
		if drift_dir != 0:
			_release_drift()
		drift_dir = want
		if want != 0:
			event.emit("drift", self, 1.0)
	if drift_dir != 0 and grounded:
		charge = minf(1.0, charge + dt * 0.62 * stats.drift * (0.6 + 0.4 * minf(1.0, absf(_slip) / 0.25)))

	# --- cap
	var k := track.curv_at(s)
	var rate: float
	if drift_dir != 0:
		rate = -drift_dir * stats.turn * (0.62 + 0.50 * steer_smooth * drift_dir)
	else:
		rate = -steer_smooth * stats.turn
	if rate * k > 0.0 and drift_dir == 0:   # on tourne avec la piste : le traîneau répond mieux
		rate *= lerpf(1.0, TURN_ASSIST, minf(1.0, absf(k) / 0.012))
	rate *= clampf(v / 14.0, 0.0, 1.0) * (1.0 if grounded else (0.4 if _pipe == 0.0 else 0.0))
	var off := wrapf(heading - track.yaw_at(s), -PI, PI)
	if absf(steer) < 0.1 and drift_dir == 0:
		rate -= off * 1.6
	heading += rate * dt
	_carve(k, v, steer, dt)
	off = wrapf(heading - track.yaw_at(s), -PI, PI)
	heading -= off - clampf(off, -1.0, 1.0)
	if drift_dir != 0:
		_hug_dir = drift_dir
		_hug_t = 0.5
	if grounded and _hug_t > 0.0 and (drift_dir != 0 or steer * _hug_dir < 0.6):   # y compris juste après le relâchement
		_hug_edge()
	elif _pipe == 0.0 and drift_dir == 0 and stun_t <= 0.0:
		_save_edge(dt)

	# --- vitesse
	var f := fwd()
	var side := Vector3(-f.z, 0, f.x)
	var vf := vel.dot(f)
	var vs := vel.dot(side)
	_slip = atan2(vs, maxf(vf, 1.0))
	if grounded:
		var ice := track.ice(s, d)
		if ice > 0.5 and not on_ice:
			event.emit("ice", self, 1.0)
			vf += 3.0 + stats.ice * 0.3   # coup de fouet immédiat
			shake = maxf(shake, 0.2)
		on_ice = ice > 0.5
		if on_ice:
			ice_t = 1.0
		var pw := track.powder(s, d)
		in_powder = pw > 0.5
		var vt: float = stats.vmax * skill * lerpf(1.0, stats.powder, pw if boost_t <= 0.0 else pw * 0.4)
		# montagnes russes : la pente donne la vitesse, l'élan se conserve ensuite
		var gr := track.grade_at(s)
		vt -= stats.scrub * absf(track.bank_at(s))
		# (le plat ne pénalise pas : seules les montées ralentissent)
		vt += clampf((gr - 0.15) * 50.0, 0.0, 24.0) * stats.dive + clampf(gr * 35.0, -5.0, 0.0)
		if gr > 0.40 and not diving:
			event.emit("dive", self, 1.0)
		diving = gr > 0.40
		vt *= 1.0 + clampf((lead_s - s) / 90.0, 0.0, 1.0) * catch_up
		if ice_t > 0.0:
			vt += stats.ice
		if boost_t > 0.0:
			vt += boost_power
		# seule la glace permet de dépasser sa vitesse maximale
		var cap: float = stats.top + (stats.ice if ice_t > 0.0 else 0.0)
		cap *= pace
		vt = minf(vt * pace, cap)
		if vf > cap:
			vf = maxf(cap, vf - 14.0 * dt)
		if stun_t > 0.0:
			vt *= 0.45
		if slow_t > 0.0:
			vt *= 0.6
		if finished:
			vt *= clampf((track.length - 8.0 - s) / 60.0, 0.12, 0.9)
		if vf < vt:
			vf += stats.acc * (1.8 if boost_t > 0.0 or ice_t > 0.0 else 1.0) * (1.0 + maxf(0.0, gr - 0.2) * 4.5) * dt * clampf((vt - vf) / 5.0, 0.0, 1.0)
		else:
			vf -= minf(vf - vt, ((vf - vt) * (2.4 if finished else (1.3 if in_powder or stun_t > 0.0 or slow_t > 0.0 else 0.30)) + 0.3) * dt * (0.0 if ice_t > 0.0 and not finished and stun_t <= 0.0 else 1.0))
		var grip: float = stats.grip * (0.42 if drift_dir != 0 else 1.0) * (0.75 if on_ice else 1.0) * (0.3 if bump_t > 0.0 else 1.0)
		var vs2 := vs * exp(-grip * dt)
		vf += (absf(vs) - absf(vs2)) * (DRIFT_KEEP if drift_dir != 0 else 0.35)   # une partie du glissement redevient de l'élan
		vs = vs2
	else:   # en vol au-dessus d'un plongeon, la gravité continue de lancer le traîneau
		var gr := track.grade_at(s)
		if gr > 0.25 and stun_t <= 0.0:
			vf += minf(26.0, 15.0 * stats.dive * stats.dive) * gr * dt * clampf(((stats.vmax * skill + 24.0 * stats.dive) * pace - vf) / 6.0, 0.0, 1.0)
	vel = f * vf + side * vs
	if _pipe != 0.0:   # quarter-pipe : on suit la courbe de la paroi et on y retombe
		var tr := track.right(s)
		var out_v := vel.dot(tr)
		vel += tr * (3.2 * (1.0 - 2.0 * air_time / _air_t) * _pipe - out_v) * minf(1.0, dt * 10.0)
		heading = lerp_angle(heading, atan2(-vel.x, -vel.z), minf(1.0, dt * 10.0))

	# --- intégration + surface
	var np := pos + vel * dt
	var sd := track.locate(np, s)
	var ns := sd.x
	var nd := sd.y
	var lo := -(track.half_width(ns) - RADIUS * 0.8)
	var hi := track.right_edge(ns) - RADIUS * 0.8
	if _pipe != 0.0:   # en l'air, on peut passer un peu au-delà de la lèvre
		lo -= 1.4
		hi += 1.4
	var side_hit := 0.0
	if nd < lo:
		side_hit = -1.0
		nd = lo
	elif nd > hi:
		side_hit = 1.0
		nd = hi
	var g := track.height(ns, nd)
	if g > pos.y + 0.8 + 1.4 * absf(track.bank_at(ns)) and absf(nd - d) > 0.0001:   # muret (rempart, côté de tremplin)
		side_hit = signf(nd - d)
		nd = d
		g = track.height(ns, nd)
	if side_hit != 0.0:
		var r := track.right(ns)
		var vr := vel.dot(r) * side_hit
		var on_wall := grounded and side_hit * track.bank_at(ns) > 0.5
		if on_wall and vr >= PIPE_MIN and side_hit * track.bank_at(ns + v * 0.9) > 0.5 and _stick_t <= 0.0 and stun_t <= 0.0 and not finished:
			_pipe = side_hit
			pos.y = maxf(pos.y, g)
			vy = -v * track.grade_at(ns) + minf(PIPE_MAX, vr * track.bank_slope(ns, nd))
			_take_off(ns, nd, v)
			vel = _along(ns) * v * 0.98 + r * side_hit * 0.5
			event.emit("pipe", self, 1.0)
		elif on_wall and vr > 0.0:   # on glisse le long de la lèvre, sans choc
			vel = _along(ns) * v * (1.0 - minf(0.10, vr * 0.004))
			heading = lerp_angle(heading, track.yaw_at(ns), 0.2)
		elif vr > 0.0:
			vel -= r * side_hit * vr * 1.25
			vel *= 1.0 - minf(0.22, vr * 0.010)
			heading = lerp_angle(heading, track.yaw_at(ns), minf(1.0, 0.25 + vr * 0.02))
			if vr > 4.0 and _wall_cd <= 0.0:
				_wall_cd = 0.4
				shake = maxf(shake, minf(1.0, vr / 14.0))
				event.emit("wall", self, minf(1.0, vr / 12.0))
		np = track.center(ns) + track.right(ns) * nd
	np.y = pos.y
	if grounded:
		var ball := pos.y + vy * dt - 0.5 * GRAVITY * dt * dt
		var crest := _crest_lift(ns, nd, v)
		var stuck := _stick_t > 0.0
		if not stuck and (ball > g + 0.05 or crest):
			if crest:
				_air_cd = 1.0   # il garde sa vitesse verticale réelle : aucune poussée
			_take_off(ns, nd, v)
			event.emit("air", self, 1.0)
		else:
			vy = clampf((g - pos.y) / dt, -60.0, 26.0)
			np.y = g
	if not grounded:
		vy -= _air_g * dt   # parabole pure
		np.y = pos.y + vy * dt
		air_time += dt
		if np.y <= g and air_time < 0.05:
			np.y = g + 0.002   # tout juste envolé : on ne se repose pas au même instant
		elif np.y <= g:
			np.y = g
			grounded = true
			if air_time > 0.3:
				_squash = minf(0.22, air_time * 0.25)
				shake = maxf(shake, minf(0.25, air_time * 0.2))
				event.emit("land", self, minf(1.0, air_time))
			# réception sans rebond : on épouse aussitôt la pente au lieu de repartir à plat
			vy = clampf((g - track.height(s, d)) / dt, -60.0, 26.0)
			_stick_t = 0.7
			_pipe = 0.0
			air_time = 0.0
	pos = np
	s = ns
	d = nd
	_tricks(dt)

## Une crête nous lâche-t-elle ici ? Le traîneau épouse d'abord l'arrondi, puis
## s'envole dès que la pente restante correspond à ce que sa vitesse peut franchir.
func _crest_lift(ns: float, nd: float, v: float) -> bool:
	if finished or _air_cd > 0.0 or v * v * -track.vcurv_at(ns) < AIR_G * 1.3:
		return false
	for q in Track.KICKERS:   # un tremplin arrive : c'est lui qui lancera
		if ns > q[0] - 35.0 and ns < q[1] and nd > q[3] and nd < q[4]:
			return false
	var here := track.grade_at(ns)
	var ahead := here
	for i in range(3, 34, 3):
		ahead = maxf(ahead, track.grade_at(ns + i))
	var w := v * (ahead - here)
	return w > 3.0 and w <= LIFT * v * v

func _along(at: float) -> Vector3:
	var y := track.yaw_at(at)
	return Vector3(-sin(y), 0, -cos(y))

## Départ d'un vol. La gravité reste constante jusqu'au sol ; elle n'est renforcée que
## si le relief donnerait un vol plus long qu'AIR_MAX.
## Sur la lèvre d'un tremplin ?
func on_kicker(ns: float, nd: float) -> bool:
	for q in Track.KICKERS:
		if ns > q[0] and ns < q[1] + 4.0 and nd > q[3] - 0.5 and nd < q[4] + 0.5:
			return true
	return false

func _take_off(ns: float, nd: float, v: float) -> void:
	grounded = false
	air_time = 0.0
	var big := on_kicker(ns, nd)
	if _jump_buf > 0.0 and stun_t <= 0.0:
		_jump_buf = 0.0
		big = true
		vy += POP * stats.jump
		event.emit("jump", self, 1.0)
	if not big:   # saut non voulu : on effleure la neige au lieu de s'envoler
		_squash = -0.05
		vy = minf(vy, -v * track.grade_at(ns)) + HOP_UP
		_air_g = clampf(2.0 * (pos.y + vy * HOP_T - track.height(ns + v * HOP_T, nd)) / (HOP_T * HOP_T), 12.0, 120.0)
		_air_t = HOP_T
		return
	if vy > 6.0:   # on part vers l'avant plutôt que vers le ciel
		vy = 6.0 + (vy - 6.0) * 0.45
	_squash = -0.12
	_air_g = AIR_G / lerpf(1.0, stats.jump, 0.6)
	var t := 0.1
	while t < 4.0 and pos.y + vy * t - 0.5 * _air_g * t * t > track.height(ns + v * t, nd):
		t += 0.05
	if t > 1.3:
		t = 1.3 + (AIR_MAX - 1.3) * (1.0 - exp(-(t - 1.3) / 0.6))
		_air_g = clampf(2.0 * (pos.y + vy * t - track.height(ns + v * t, nd)) / (t * t), _air_g, 70.0)
	_air_t = maxf(t, 0.3)

## Temps restant avant de toucher la neige.
func air_left() -> float:
	if grounded:
		return 0.0
	var v := speed()
	var t := 0.04
	while t < 3.0 and pos.y + vy * t - 0.5 * _air_g * t * t > track.height(s + v * t, d):
		t += 0.04
	return t

## Assez de temps en l'air pour lancer une figure et la terminer ?
func can_trick() -> bool:
	return not grounded and not tricking and stun_t <= 0.0 and not finished and air_left() > (SledModels.TURN[kind] + 0.12 if SledModels.TURN[kind] > 0.0 else 0.6)

func _trick_stop() -> void:
	tricking = false
	trick_w = 0.0
	trick_rot = 0.0
	_trick_t = 0.0

func _trick_points() -> int:
	var turn: float = SledModels.TURN[kind]
	return int(roundf((roundf(trick_rot) * (90.0 + turn * 110.0) if turn > 0.0 else 40.0 + _trick_t * 170.0) / 10.0)) * 10

## Y tenu : la pose dure ou les tours s'enchaînent. Relâché : le pilote se replace.
## Toucher la neige avant d'avoir fini = chute.
func _tricks(dt: float) -> void:
	var turn: float = SledModels.TURN[kind]
	if not grounded:
		if not tricking and in_trick and can_trick():
			tricking = true
			_trick_hold = true
			_trick_t = 0.0
			trick_rot = 0.0
			event.emit("trickstart", self, 1.0)
		if not tricking:
			return
		if _trick_hold and not in_trick and _trick_t > 0.12:
			_trick_hold = false
			_trick_end = maxf(1.0, ceilf(trick_rot - 0.03))
		if turn > 0.0:
			trick_rot += dt / turn
			if not _trick_hold:
				trick_rot = minf(trick_rot, _trick_end)
		var out := not _trick_hold and (turn == 0.0 or trick_rot > _trick_end - 0.25)
		trick_w = move_toward(trick_w, 0.0 if out else 1.0, dt / 0.2)
		if _trick_hold:
			_trick_t += dt
		if not _trick_hold and trick_w <= 0.0 and (turn == 0.0 or trick_rot >= _trick_end):
			_trick_pts += _trick_points()
			_trick_stop()
	else:
		if tricking:
			var ok := trick_w < 0.35
			if turn > 0.0:
				ok = trick_rot > 0.85 and absf(trick_rot - roundf(trick_rot)) < 0.15
			if ok:
				_trick_pts += _trick_points()
			else:
				_trick_pts = 0
			_trick_stop()
			if not ok and not finished:
				if hit(1.0):
					_fall_t = 1.0
					event.emit("wipeout", self, 1.0)
		if _trick_pts > 0:
			style += _trick_pts
			var q := minf(1.0, _trick_pts / 220.0)
			add_boost(0.35 + 0.35 * q, 3.0 + 3.0 * q)
			event.emit("trick", self, _trick_pts)
			_trick_pts = 0

## Virage relevé : plus la paroi est raide sous le traîneau, plus elle le fait
## tourner. Sans rien toucher, on grimpe jusqu'au point d'équilibre et on y reste.
func _carve(k: float, v: float, steer: float, dt: float) -> void:
	var need := maxf(0.05, v * v * absf(k) / GRAVITY)
	var out := signf(k)
	var vr := vel.dot(track.right(s)) * out
	var hold := 0.50 + 0.50 * clampf(track.bank_slope(s, d) / need, 0.0, 1.45) + clampf(vr * 0.035, -0.25, 0.5)
	if not grounded:
		hold = 0.75
	var a := k * v / maxf(0.5, 1.0 + k * d) * hold * dt
	heading += a
	vel = vel.rotated(Vector3.UP, a)
	# bonne ligne : tenir la zone médiane de la paroi donne un élan en sortie
	if absf(track.bank_at(s)) > 0.6:
		turn_t += dt
		var x := d * out / track.half_width(s)
		if grounded and x > 0.22 and x < 0.80:
			line_t += dt
	elif turn_t > 0.0:
		if turn_t > 0.5 and line_t / turn_t > 0.62 and stun_t <= 0.0:
			add_boost(0.7 * stats.line, 5.0 + stats.line)
			event.emit("line", self, 1.0)
		turn_t = 0.0
		line_t = 0.0

## Braquer pour s'éloigner d'un mur suffit à l'éviter : la dérive vers l'extérieur
## est freinée à mesure que la place manque. Sans braquer, le mur reste une menace.
func _save_edge(dt: float) -> void:
	var rt := track.right(s)
	var out_v := vel.dot(rt)
	var sd := signf(out_v)
	if steer_smooth * sd > -0.35:
		return
	var edge := track.right_edge(s) if sd > 0.0 else track.half_width(s)
	var limit := maxf(0.0, edge - RADIUS - d * sd) * 2.6
	if out_v * sd > limit:
		var v := vel.length()
		vel = (vel - rt * sd * (out_v * sd - limit) * minf(1.0, dt * 12.0)).normalized() * v

## En drift, on longe le bord intérieur au lieu de s'y écraser : la trajectoire se
## redresse à mesure que la place manque, sans perdre de vitesse.
func _hug_edge() -> void:
	var edge := track.right_edge(s) if _hug_dir > 0 else track.half_width(s)
	var room := maxf(0.0, edge - RADIUS - 0.3 - d * _hug_dir)
	var side := track.right(s) * _hug_dir
	var inward := vel.dot(side)
	var limit := room * 2.2
	if inward > limit:
		var v := vel.length()
		vel = (vel - side * (inward - limit)).normalized() * v
	var off := wrapf(heading - track.yaw_at(s), -PI, PI) * -_hug_dir
	var most := 0.28 + room * 0.12
	if off > most:
		heading += (off - most) * _hug_dir

func _release_drift() -> void:
	if charge > 0.28 and stun_t <= 0.0 and not finished:
		add_boost(0.65 + charge * 1.25, 11.0 + 9.0 * charge)
		event.emit("driftboost", self, charge)
	charge = 0.0

func _surface_basis() -> Basis:
	var up := track.normal(s, d) if grounded else _basis.y.lerp(Vector3.UP, 0.05).normalized()
	var f := fwd()
	if not grounded:
		f = (f * maxf(speed(), 8.0) + Vector3.UP * clampf(vy, -30.0, 10.0) * 0.8).normalized()
	else:
		f = (f - up * f.dot(up)).normalized()
	var r := f.cross(up).normalized()
	return Basis(r, r.cross(f), -f).orthonormalized()

func surface_up() -> Vector3:
	return _basis.y

func visual(dt: float) -> void:
	if not crashed:
		_basis = _basis.slerp(_surface_basis(), 1.0 - exp(-(14.0 if grounded else 5.0) * dt)).orthonormalized()
	_apply_visual(dt)
	var v := speed()
	var strong := drift_dir != 0 or in_powder or boost_t > 0.0
	_snow.emitting = grounded and v > 6.0
	_snow.scale_amount_max = 1.7 if strong else 0.65
	_snow.scale_amount_min = 0.7 if strong else 0.25
	_snow.initial_velocity_max = 5.0 if strong else 2.0
	_chips.emitting = grounded and v > 8.0 and on_ice
	_shield.visible = shield_t > 0.0 and (shield_t > 1.0 or fmod(shield_t, 0.2) > 0.08)
	_shield.rotation.y += dt * 2.0

func _apply_visual(dt: float) -> void:
	global_position = pos
	basis = _basis
	if crashed:
		return
	var slip_vis := (0.75 if kind == 1 else 0.42) * drift_dir
	var target_yaw := -slip_vis - steer_smooth * 0.10
	if bump_t > 0.0:   # en travers, puis il se rattrape
		target_yaw += _bump_yaw * minf(1.0, bump_t * 2.5) * (1.0 + 0.25 * sin(_t * 22.0))
	if stun_t > 0.0:
		_spin += dt * 13.0
	else:
		_spin = lerpf(_spin, roundf(_spin / TAU) * TAU, minf(1.0, dt * 9.0))
	model.rotation.y = lerp_angle(model.rotation.y - _spin_applied, target_yaw, minf(1.0, dt * 9.0)) + _spin
	_spin_applied = _spin
	var lean := -steer_smooth * 0.16 - drift_dir * 0.12
	model.rotation.z = lerpf(model.rotation.z, lean, minf(1.0, dt * 10.0))
	_squash = lerpf(_squash, 0.0, minf(1.0, dt * 9.0))
	model.scale = Vector3(1.0 + _squash * 0.5, 1.0 - _squash, 1.0 + _squash * 0.5)
	var rider := model.get_node("Rider") as Node3D
	rider.rotation.z = lerpf(rider.rotation.z, -steer_smooth * 0.14 - drift_dir * 0.12, minf(1.0, dt * 8.0))
	rider.position.y = (0.10 if not grounded else 0.0) + (sin(_t * 31.0) * 0.008 * minf(1.0, speed() / 20.0))
	var head := rider.get_node("Head") as Node3D
	head.rotation.y = lerp_angle(head.rotation.y, -steer_smooth * 0.35 + slip_vis * 0.7, minf(1.0, dt * 7.0))
	_pose_trick(rider, dt)

func _pose_trick(rider: Node3D, dt: float) -> void:
	var w := smoothstep(0.0, 1.0, trick_w)
	var sled := model.get_node("Sled") as Node3D
	var b := Basis.IDENTITY
	var c := Vector3(0, 0.5, 0)
	sled.transform = Transform3D.IDENTITY
	match kind:
		0: b = Basis.from_euler(Vector3(0.12, 0.55, 0.10) * w)
		1: b = Basis(Vector3.RIGHT, trick_rot * TAU)
		2: b = Basis.from_euler(Vector3(0.50, 1.10, -0.55) * w * (1.0 + 0.10 * sin(_trick_t * 9.0)))
		3:
			var sb := Basis(Vector3.BACK, trick_rot * TAU)
			sled.transform = Transform3D(sb, Vector3(0, 0.06 - 0.10 * w, 0) - sb * Vector3(0, 0.06, 0))
			rider.position.y += 0.55 * w
	_tilt.transform = Transform3D(b, c - b * c)
	_rig.visible = w > 0.0
	rider.visible = not _rig.visible
	if _rig.visible:
		_rig.position = rider.position
		_rig.apply(w)
	# chute : le pilote est éjecté, roule et remonte sur son traîneau
	if _fall_t > 0.0:
		_fall_t = maxf(0.0, _fall_t - dt)
		var p := 1.0 - _fall_t
		rider.position.y += 4.0 * p * (1.0 - p) * 1.7
		rider.position.z = sin(PI * p) * 1.3
		rider.rotation.x = -TAU * p if _fall_t > 0.0 else 0.0
		if _fall_t <= 0.0:
			rider.position.z = 0.0

var _spin_applied := 0.0

## Arrivée comique : le traîneau plante dans le banc de neige et le pilote s'envole.
func crash_finale() -> void:
	crashed = true
	_trick_stop()
	_fall_t = 0.0
	_pose_trick(model.get_node("Rider"), 0.0)
	vel = Vector3.ZERO
	drift_dir = 0
	model.rotation = Vector3(0.35, model.rotation.y, 0.1)
	model.scale = Vector3.ONE
	var rider := model.get_node("Rider") as Node3D
	var tw := create_tween()
	var land := Vector2(0.4, -3.6)
	tw.set_parallel(true)
	tw.tween_property(rider, "position:x", land.x, 0.75)
	tw.tween_property(rider, "position:z", land.y, 0.75)
	tw.tween_property(rider, "rotation:x", -PI * 1.0, 0.75)
	tw.tween_property(rider, "position:y", 2.6, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(rider, "position:y", -0.15, 0.4).set_delay(0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.chain().tween_callback(func(): event.emit("splat", self, 1.0))
	# gigote des jambes
	for i in 6:
		tw.chain().tween_property(rider, "rotation:z", 0.16 * (1 if i % 2 == 0 else -1), 0.12)
	tw.chain().tween_property(rider, "rotation:z", 0.0, 0.2)
