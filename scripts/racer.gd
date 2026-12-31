class_name Racer
extends Node3D
## Un traîneau + pilote. Physique arcade maison : la vitesse suit le cap avec
## une adhérence limitée (inertie), le tout projeté sur la surface de la piste.

signal event(kind: String, racer: Racer, strength: float)
## Pour les effets, jamais pour la physique (voir SnowFx) : état à chaque image, et retour sur la neige.
signal glide(index: int, state: Dictionary)
signal landed(index: int, at: Vector3, up: Vector3, vel: Vector3, air: float, shock: float, human: bool)

const COLORS := [Color("e5322d"), Color("35b04a"), Color("2f7fe0"), Color("ff9a1f")]
const GRAVITY := 28.0
## Sauts : gravité en vol, faible pour que ça flotte. Rien ne pousse le traîneau vers
## le haut : il quitte la neige quand le relief se dérobe plus vite qu'il ne tombe.
const AIR_G := 18.0
const LIFT := 0.0046          # vitesse d'envol sur une crête = LIFT x v² (la vitesse décide)
const AIR_MAX := 1.5         # durée maximale visée d'un vol, en s
const CLIFF_MAX := 1.8       # même chose du haut d'une falaise naturelle
const BRINK := 1.5           # le sol se dérobe d'au moins autant en une image : bord de falaise, m
const POP := 3.0              # coup de pouce du bouton A juste avant la lèvre, m/s
const PIPE_MIN := 4.5         # vitesse latérale minimale pour décoller du haut d'une paroi, m/s
const PIPE_MAX := 18.0        # vitesse verticale maximale d'un quarter-pipe, m/s
const RADIUS := 0.95
const HOP_T := 0.45           # sans le bouton A et hors tremplin : petit saut, durée en s
const HOP_UP := 4.0           # et élan vertical par rapport à la pente, m/s
const TURN_ASSIST := 1.3      # maniabilité : braquage dans le sens du virage
const DRIFT_KEEP := 0.5       # part du glissement qui redevient de l'élan en drift
const DRIFT_GRIP := 0.46      # part de l'adhérence gardée en drift
const DRIFT_YAW := 0.66       # angle affiché en drift, rad
## Reprise après un choc : drifts alternés, de plus en plus petits (angle affiché, rad).
const SWAY := [0.87, 0.52, 0.26]
const SWAY_TURN := 0.4        # gros choc : part de la reprise prise par le tour complet
const SWAY_PUSH := 2.2        # zigzag : vitesse latérale par radian d'angle, m/s
const SWAY_STEER := 0.25      # direction disponible juste après le choc
const BIG_HIT := 0.8          # gravité à partir de laquelle on fait un tour complet
const HARD_WALL := 9.0        # vitesse contre un mur qui fait chasser l'arrière, m/s

## Chaque traîneau domine nettement dans un domaine et souffre dans un autre.
## vmax m/s, acc accélération, turn virage rad/s, grip adhérence, drift vitesse de
## charge, mass poids (bousculades), powder vitesse gardée dans la poudreuse,
## ice bonus m/s sur glace bleue, dive gain dans les plongeons, jump hauteur de saut,
## rec durée des étourdissements, line élan de « belle ligne », plow défonce les obstacles
## top : vitesse maximale m/s, élans compris
## scrub : vitesse perdue dans les virages relevés (négatif = il y gagne)
const STATS := [
	{vmax = 36.4, acc = 14.0, turn = 1.95, grip = 9.0, drift = 1.60, mass = 1.0, powder = 0.74, ice = 8.0, dive = 0.65, jump = 1.0, rec = 1.0, line = 1.7, scrub = -14.5, top = 65.0, plow = false},
	{vmax = 36.8, acc = 28.0, turn = 1.65, grip = 5.5, drift = 1.10, mass = 0.45, powder = 0.80, ice = 12.0, dive = 0.92, jump = 1.35, rec = 0.45, line = 1.0, scrub = -3.0, top = 70.0, plow = false},
	{vmax = 42.4, acc = 7.5, turn = 1.05, grip = 6.0, drift = 0.70, mass = 3.0, powder = 0.98, ice = 10.0, dive = 1.09, jump = 0.8, rec = 0.8, line = 0.8, scrub = 10.0, top = 73.0, plow = true},
	{vmax = 37.3, acc = 10.0, turn = 1.15, grip = 6.0, drift = 0.75, mass = 0.8, powder = 0.58, ice = 20.0, dive = 1.65, jump = 0.9, rec = 1.2, line = 0.8, scrub = 8.0, top = 86.0, plow = false},
	{vmax = 37.7, acc = 13.0, turn = 1.45, grip = 7.5, drift = 1.05, mass = 1.1, powder = 0.84, ice = 10.0, dive = 0.94, jump = 1.0, rec = 0.55, line = 1.0, scrub = -0.8, top = 70.0, plow = false},
	{vmax = 36.5, acc = 15.0, turn = 1.65, grip = 8.0, drift = 1.30, mass = 0.75, powder = 0.64, ice = 9.0, dive = 0.85, jump = 1.55, rec = 1.0, line = 1.1, scrub = -5.0, top = 69.0, plow = false},
	{vmax = 38.1, acc = 14.5, turn = 1.40, grip = 5.2, drift = 1.25, mass = 0.7, powder = 0.90, ice = 13.0, dive = 1.05, jump = 1.20, rec = 0.35, line = 1.1, scrub = -1.0, top = 72.0, plow = false},
	{vmax = 40.0, acc = 6.5, turn = 1.05, grip = 7.5, drift = 0.65, mass = 2.6, powder = 0.70, ice = 11.0, dive = 1.24, jump = 0.75, rec = 0.9, line = 0.9, scrub = 6.0, top = 76.0, plow = false},
	{vmax = 38.0, acc = 10.0, turn = 1.35, grip = 7.0, drift = 0.85, mass = 0.7, powder = 0.60, ice = 15.0, dive = 1.10, jump = 0.9, rec = 1.2, line = 1.2, scrub = 1.0, top = 73.0, plow = false},
]

## Pilote qui décolle un peu de son siège en vol, m (moins s'il est debout, encastré ou accroché).
const FLOAT := [0.10, 0.10, 0.10, 0.10, 0.04, 0.02, 0.05, 0.03, 0.04]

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
var out := false         # emporté par l'avalanche
var warned := false      # déjà prévenu que l'avalanche approche
var steer_smooth := 0.0
var shake := 0.0
var line_t := 0.0      # temps passé sur la bonne ligne dans le virage
var turn_t := 0.0
var diving := false
var _air_cd := 0.0
var _stick_t := 0.0   # après une réception, le traîneau reste collé à la neige

var model: Node3D
var tag: Label3D
var _shield: MeshInstance3D
var _basis := Basis.IDENTITY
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
var trick_turns := 0      # tours de la dernière figure
var _trick_pts := 0       # points en attente de la réception
var _fall_t := 0.0
var _tilt: Node3D
var _pose_t := 0.0
var _rig: RiderRig
var _hug_dir := 0
var _hug_t := 0.0
var bump_t := 0.0         # déséquilibré après une bousculade
# --- reprise de contrôle après un choc
var sway_t := 0.0         # temps restant avant le plein contrôle
var _sway_len := 1.0
var _sway_side := 1.0     # côté du premier drift : 1 = nez à gauche
var _sway_n := 0          # nombre de drifts alternés
var _sway_turn := false   # commence par un tour complet
var _sway_rest := 0.0     # angle qui restait d'une reprise interrompue par un nouveau choc
var _sway_mix := 1.0      # atténuée si le pilote drifte pendant la reprise
var _yaw := 0.0           # angle du traîneau dû à la conduite
var _yaw_v := 0.0
var catch_up := 0.12      # coup de main aux retardataires
var lane := -1         # couloir de la glissade (-1 = aucun)
var _pipe := 0.0       # côté de la paroi pendant un quarter-pipe (0 = aucun)
var _wall_cd := 0.0
var _t := 0.0

var dive := 1.0         # élan dans les plongeons, selon le traîneau et la piste
var soft := 1.0         # vitesse gardée dans la poudreuse, selon le traîneau et la piste
var drop: DropShadowProjector   # ombre à la verticale, repère de hauteur en vol
var mark: LandingMark           # point de chute, seulement pour un pilote qui a sa vue
var trail: Trail       # sillon dans la poudreuse (pistes « trails »)

func setup(t: Track, idx: int, k: int, human: bool, name_tag: String) -> void:
	add_to_group("racers")
	track = t
	index = idx
	kind = k
	is_human = human
	stats = STATS[k]
	soft = stats.powder if t.course.soft == 1.0 else lerpf(0.78, stats.powder, t.course.soft)
	if not t.course.floats.is_empty():
		soft = t.course.floats[k]
	dive = stats.dive if t.course.dive == 1.0 else lerpf(1.0, stats.dive, t.course.dive)
	color = COLORS[idx]
	model = SledModels.make(k, color)
	_tilt = Node3D.new()
	add_child(_tilt)
	_tilt.add_child(model)
	_rig = RiderRig.new()
	_rig.visible = false
	model.add_child(_rig)
	_rig.setup(k, color)
	MeshKit.mask(model)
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
	drop = DropShadowProjector.new()
	add_child(drop)
	if t.course.trails and DisplayServer.get_name() != "headless":
		trail = Trail.new()
		trail.top_level = true
		trail.setup(t)
		add_child(trail)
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
	_ground_cues(0.0)
	air_time = 0.0
	_air_cd = 0.0
	bump_t = 0.0
	sway_t = 0.0
	_sway_rest = 0.0
	_hug_t = 0.0
	_trick_stop()
	_trick_pts = 0
	surge_t = 0.0
	_surge = 1.0
	lane = -1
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

# --- boost de réussite (figure réussie, glace bleue)
const SURGE := 1.4        # la vitesse est multipliée par ce facteur
const SURGE_LEN := 1.0    # durée totale, s
const SURGE_IN := 0.15    # montée, s
const SURGE_OUT := 0.25   # retour à la vitesse d'avant, s
var surge_t := 0.0        # temps restant
var _surge := 1.0         # facteur déjà compris dans vel

## Déclenché de nouveau pendant l'effet, il relance la durée sans jamais dépasser SURGE.
func surge() -> void:
	if stun_t <= 0.0 and not finished:
		surge_t = SURGE_LEN

## Un choc l'arrête net : la vitesse redevient celle d'avant.
func _surge_stop() -> void:
	vel /= _surge
	_surge = 1.0
	surge_t = 0.0

## Vitesse sans le boost de réussite : c'est elle qui compte pour tenir un virage.
func cruise() -> float:
	return speed() / _surge

func _surge_step(dt: float) -> void:
	if surge_t > SURGE_OUT:
		_surge = minf(SURGE, _surge + (SURGE - 1.0) * dt / SURGE_IN)
	else:
		_surge = minf(_surge, lerpf(1.0, SURGE, smoothstep(0.0, SURGE_OUT, surge_t)))

## Bousculé par un autre traîneau : projeté de côté, en travers, moins dirigeable.
func shove(push: Vector3, force: float) -> void:
	vel += push
	bump_t = maxf(bump_t, 0.35 + 0.55 * force)
	_sway(1 if force < 0.5 else 2, -signf(push.dot(track.right(s))), 1.0 + 0.3 * force)
	shake = maxf(shake, 0.3 + 0.7 * force)

## Début d'une perte de contrôle : n drifts alternés, en len secondes, après un tour complet si turn.
## Un petit choc (bousculade, mur) ne prolonge jamais une reprise en cours.
func _sway(n: int, side: float, length: float, turn := false, major := false) -> void:
	if finished or (sway_t > 0.0 and not major):
		return
	_sway_rest = wrapf(sway_yaw(), -PI, PI)
	_sway_n = n
	_sway_side = side if side != 0.0 else 1.0
	_sway_len = length
	_sway_turn = turn
	sway_t = length
	_sauc_to = roundf(_sauc / TAU) * TAU   # la soucoupe revient de face

## Drift en cours pendant la reprise : angle signé, rad (0 pendant le tour complet).
func sway_drift() -> float:
	if sway_t <= 0.0:
		return 0.0
	var p := 1.0 - sway_t / _sway_len
	if _sway_turn:
		p = (p - SWAY_TURN) / (1.0 - SWAY_TURN)
	if p <= 0.0:
		return 0.0
	var i := mini(int(p * _sway_n), _sway_n - 1)
	var size: float = SWAY[i] if _sway_n > 1 else SWAY[1]
	return _sway_side * (1.0 if i % 2 == 0 else -1.0) * size * sin(PI * pow(p * _sway_n - i, 0.8))

## Angle total dû au choc, tour complet compris.
func sway_yaw() -> float:
	var q := (1.0 - sway_t / _sway_len) / SWAY_TURN
	var turn := 0.0
	if _sway_turn and sway_t > 0.0 and q < 1.0:   # part d'un coup, puis ralentit
		turn = _sway_side * TAU * q * (1.6 - 0.6 * q)
	return turn + sway_drift()

## Part de la direction disponible : elle revient petit à petit après un choc.
func control() -> float:
	return lerpf(1.0, SWAY_STEER, sway_t / _sway_len) if sway_t > 0.0 else 1.0

func hit(sev: float, own := false) -> bool:
	## Percuté par un objet ou un obstacle. Retourne false si le bouclier absorbe.
	## own : c'est sa propre erreur (obstacle, figure ratée), pas le coup d'un rival.
	if shield_t > 0.0:
		shield_t = minf(shield_t, 0.35)
		event.emit("shield", self, 1.0)
		return false
	if stun_t > 0.0:
		return false
	stun_t = 0.95 * sev * stats.rec
	var big := sev >= BIG_HIT
	_sway(3 if big else 2, signf(d), (1.25 if big else 1.0) + 0.29 * stats.rec, big, true)
	_trick_stop()
	_trick_pts = 0
	_surge_stop()
	vel *= lerpf(0.75, 0.45, sev)
	boost_t = 0.0
	drift_dir = 0
	charge = 0.0
	shake = 0.8
	if own and _t - error_t > 1.5:   # un même accrochage ne compte qu'une fois
		errors += 1
		error_t = _t
	event.emit("hit", self, sev)
	return true

## A-t-il fait une erreur il y a moins de `span` secondes ?
func sorry(span: float) -> bool:
	return errors > 0 and _t - error_t < span

func tick(dt: float, lead_s: float) -> void:
	_t += dt
	for q in ["boost_t", "surge_t", "ice_t", "stun_t", "slow_t", "shield_t", "bump_t", "sway_t", "_hug_t", "bump_cd", "_wall_cd", "_air_cd", "_stick_t", "_jump_buf", "push_t"]:
		set(q, maxf(0.0, get(q) - dt))
	shake = maxf(0.0, shake - dt * 2.5)
	if boost_t <= 0.0:
		boost_power = 0.0
	if locked:
		return
	var steer := clampf(in_steer, -1, 1)
	steer *= control()
	steer_smooth = move_toward(steer_smooth, steer, dt * 12.0)
	var v := speed()

	# --- dérapage
	var want := 0
	if in_drift_axis != 0.0:
		want = int(signf(in_drift_axis))
	elif in_drift_hold:
		want = drift_dir if drift_dir != 0 else (int(signf(steer)) if absf(steer) > 0.25 else 0)
	if stun_t > 0.0 or v < 10.0 or finished or lane >= 0:
		want = 0
	if want != drift_dir:   # possible aussi en l'air : le drift s'engage à la réception
		if drift_dir != 0:
			_release_drift()
		drift_dir = want
		if want != 0:
			event.emit("drift", self, 1.0)
	if drift_dir != 0 and grounded:
		charge = minf(1.0, charge + dt * 0.62 * stats.drift * (0.6 + 0.4 * minf(1.0, absf(_slip) / 0.23)))

	# --- cap
	var k := track.curv_at(s)
	var rate: float
	if drift_dir != 0:
		rate = -drift_dir * stats.turn * (0.65 + 0.53 * steer_smooth * drift_dir)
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
	vel /= _surge   # tout se calcule sans le boost de réussite, remis à la fin
	var vf := vel.dot(f)
	var vs := vel.dot(side)
	_slip = atan2(vs, maxf(vf, 1.0))
	if grounded:
		var ice := track.ice(s, d)
		if ice > 0.5 and not on_ice:
			event.emit("ice", self, 1.0)
			vf += 3.0 + stats.ice * 0.3   # coup de fouet immédiat
			shake = maxf(shake, 0.2)
			surge()
		on_ice = ice > 0.5
		if on_ice:
			ice_t = 1.0
		var pw := track.powder(s, d)
		in_powder = pw > 0.5
		var vt: float = stats.vmax * skill * lerpf(1.0, soft, pw if boost_t <= 0.0 else pw * 0.4)
		# montagnes russes : la pente donne la vitesse, l'élan se conserve ensuite
		var gr := track.grade_at(s)
		var drag := track.drag_at(s)   # neige foulée, virages serrés : l'élan s'y perd pour tous
		vt -= stats.scrub * absf(track.bank_at(s)) * (1.0 - 1.1 * drag) + 6.0 * drag
		# (le plat ne pénalise pas : seules les montées ralentissent)
		vt += clampf((gr - 0.15) * 50.0, 0.0, 24.0) * dive + clampf(gr * 35.0, -5.0, 0.0)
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
		var tired := track.course.push_a > 0.0 and not finished and s > track.course.push_a and s < track.course.push_b
		if tired:
			vt = _push_zone(vt)
			if vf > vt and not _pushed:
				vf -= (vf - vt) * 1.5 * dt
		else:
			_pushed = false
		if finished:
			vt *= clampf((track.length - 8.0 - s) / 60.0, 0.34, 0.9)   # encore assez d'élan pour une vraie culbute
		if vf < vt:
			vf += stats.acc * (1.8 if boost_t > 0.0 or ice_t > 0.0 or push_t > 0.0 else 1.0) * (1.0 + maxf(0.0, gr - 0.2) * 4.5) * dt * clampf((vt - vf) / 5.0, 0.0, 1.0)
		else:
			vf -= minf(vf - vt, ((vf - vt) * (2.4 if finished else (1.3 if in_powder or stun_t > 0.0 or slow_t > 0.0 else 0.30 + 0.75 * drag)) + 0.3) * dt * (0.0 if ice_t > 0.0 and not finished and stun_t <= 0.0 else 1.0))
		var grip: float = stats.grip * (DRIFT_GRIP if drift_dir != 0 else 1.0) * (0.75 if on_ice else 1.0) * (0.3 if bump_t > 0.0 else 1.0)
		var vs2 := vs * exp(-grip * dt)
		vf += (absf(vs) - absf(vs2)) * (DRIFT_KEEP if drift_dir != 0 else 0.35)   # une partie du glissement redevient de l'élan
		vs = vs2
	else:   # en vol au-dessus d'un plongeon, la gravité continue de lancer le traîneau
		var gr := track.grade_at(s)
		if gr > 0.25 and stun_t <= 0.0:
			vf += minf(26.0, 15.0 * dive * dive) * gr * dt * clampf(((stats.vmax * skill + 24.0 * dive) * pace - vf) / 6.0, 0.0, 1.0)
	_surge_step(dt)
	vel = (f * vf + side * vs) * _surge
	if _pipe != 0.0:   # quarter-pipe : on suit la courbe de la paroi et on y retombe
		var tr := track.right(s)
		var out_v := vel.dot(tr)
		vel += tr * (3.2 * (1.0 - 2.0 * air_time / _air_t) * _pipe - out_v) * minf(1.0, dt * 10.0)
		heading = lerp_angle(heading, atan2(-vel.x, -vel.z), minf(1.0, dt * 10.0))

	# --- intégration + surface
	var np := pos + vel * dt + _zigzag() * dt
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
	if track.in_lanes(ns):   # couloir fermé : on glisse entre ses deux bourrelets
		if lane < 0:
			lane = track.lane_of(nd)
		var mid := track.lane_center(lane)
		var room := lerpf(Track.LANE_W * 0.5, Track.LANE_W * 0.5 - RADIUS, smoothstep(0.0, 16.0, ns - track.course.lane_a))
		if absf(nd - mid) > room:
			nd = clampf(nd, mid - room, mid + room)
			var tr := track.right(ns)
			vel -= tr * vel.dot(tr)
			np = track.center(ns) + tr * nd
			np.y = pos.y
			heading = lerp_angle(heading, track.yaw_at(ns), minf(1.0, dt * 14.0))
	else:
		lane = -1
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
				if vr > HARD_WALL and shield_t <= 0.0:
					var f2 := minf(1.0, (vr - HARD_WALL) / 9.0)
					_sway(1 if f2 < 0.5 else 2, side_hit, 1.0 + 0.3 * f2)
					_surge_stop()
		np = track.center(ns) + track.right(ns) * nd
	np.y = pos.y
	var here := track.height(s, d)
	var brink := ns < track.course.wild_b and here - g > BRINK and pos.y - here < 2.5   # bord de falaise, au ras de la neige
	if brink:   # collé par une réception ou en plein petit bond : on s'envole quand même
		_stick_t = 0.0
		vy = maxf(vy, -v * track.grade_at(ns))
	if grounded:
		var ball := pos.y + vy * dt - 0.5 * GRAVITY * dt * dt
		var crest := _crest_lift(ns, nd, v)
		var on_box := track.on_box(ns, nd)
		var stuck := _stick_t > 0.0 or on_box or (ns > track.course.slide_a - 40.0 and ns < track.course.slide_b)   # la glissade se prend au sol
		if not stuck and (ball > g + 0.05 or crest):
			if crest:
				_air_cd = 1.0   # il garde sa vitesse verticale réelle : aucune poussée
			_take_off(ns, nd, v)
			event.emit("air", self, 1.0)
		else:
			vy = clampf((g - pos.y) / dt, -60.0, 26.0)
			np.y = g
	if not grounded:
		if brink:
			_fly(ns, nd, v, CLIFF_MAX)
		vy -= _air_g * dt   # parabole pure
		np.y = pos.y + vy * dt
		air_time += dt
		if np.y <= g and air_time < 0.05:
			np.y = g + 0.002   # tout juste envolé : on ne se repose pas au même instant
		elif np.y <= g and ns < track.course.wild_b and g - track.height(ns + v * 0.14, nd) > 6.0:   # le vide est juste devant : on frôle la neige sans s'y poser
			np.y = g + 0.002
			vy = maxf(vy, -v * track.grade_at(ns))
		elif np.y <= g:
			np.y = g
			grounded = true
			if air_time > 0.3:
				_squash = minf(0.22, air_time * 0.25)
				shake = maxf(shake, minf(0.25, air_time * 0.2))
				event.emit("land", self, minf(1.0, air_time))
				var up := track.normal(ns, nd)
				landed.emit(index, np, up, along_snow(up), air_time, maxf(0.0, ((g - track.height(s, d)) / dt - vy) * up.y), is_human)
			# réception sans rebond : on épouse aussitôt la pente au lieu de repartir à plat
			vy = clampf((g - track.height(s, d)) / dt, -60.0, 26.0)
			_stick_t = 0.7
			_pipe = 0.0
			air_time = 0.0
	pos = np
	s = ns
	d = nd
	_tricks(dt)
	_slide_box(dt)

## Module de snowpark : le glisser presque d'un bout à l'autre donne du style et un petit élan.
var _box_t := 0.0
func _slide_box(dt: float) -> void:
	if grounded and stun_t <= 0.0 and track.on_box(s, d):
		_box_t += dt * speed()
	elif _box_t > 0.0:
		if _box_t > 9.0 and stun_t <= 0.0 and not finished:
			style += 60
			add_boost(0.45, 4.0)
			event.emit("box", self, 60.0)
		_box_t = 0.0

## Faux plat : l'élan s'épuise, le pilote descend et repart en poussant, comme au départ.
const PUSH_V := 11.0         # vitesse à laquelle le bolide s'essouffle, m/s
const PUSH_GO := 19.0        # vitesse atteinte en poussant
var push_t := 0.0
var told := 0           # dernière erreur annoncée à l'écran
var errors := 0         # obstacles percutés et figures ratées depuis le départ
var error_t := -9.0     # moment de la dernière (horloge _t)
var threat := 0.0       # depuis combien de temps l'avalanche est en vue, s
var _pushed := false

func _push_zone(vt: float) -> float:
	var c := track.course
	if not _pushed:
		if grounded and stun_t <= 0.0 and (speed() < PUSH_V + 3.0 or s > c.push_b - 36.0):
			_pushed = true
			push_t = RiderRig.START
			ready_start(true)
			event.emit("push", self, 1.0)
		return minf(vt, PUSH_V)
	return minf(vt, PUSH_GO + boost_power * 0.4) if push_t > 0.0 else vt

## Une crête nous lâche-t-elle ici ? Le traîneau épouse d'abord l'arrondi, puis
## s'envole dès que la pente restante correspond à ce que sa vitesse peut franchir.
func _crest_lift(ns: float, nd: float, v: float) -> bool:
	if finished or _air_cd > 0.0 or v * v * -track.vcurv_at(ns) < AIR_G * 1.3:
		return false
	for q in track.course.kickers:   # un tremplin arrive : c'est lui qui lancera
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
	for q in track.course.kickers:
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
	_fly(ns, nd, v, AIR_MAX)

## Gravité constante jusqu'au sol, renforcée seulement si le vol devait durer plus que « most ».
func _fly(ns: float, nd: float, v: float, most: float) -> void:
	_air_g = AIR_G / lerpf(1.0, stats.jump, 0.6)
	var t := 0.1
	while t < 4.0 and pos.y + vy * t - 0.5 * _air_g * t * t > track.height(ns + v * t, nd):
		t += 0.05
	if t > 1.3:
		t = 1.3 + (most - 1.3) * (1.0 - exp(-(t - 1.3) / 0.6))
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
	trick_turns = roundi(trick_rot)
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
				if hit(1.0, true):
					_fall_t = 1.0
					event.emit("wipeout", self, 1.0)
		if _trick_pts > 0:
			style += _trick_pts
			surge()
			event.emit("trick", self, _trick_pts)
			_trick_pts = 0

## Virage relevé : plus la paroi est raide sous le traîneau, plus elle le fait
## tourner. Sans rien toucher, on grimpe jusqu'au point d'équilibre et on y reste.
func _carve(k: float, v: float, steer: float, dt: float) -> void:
	var need := maxf(0.05, cruise() * cruise() * absf(k) / GRAVITY)   # le boost de réussite ne déporte pas
	var out := signf(k)
	var vr := vel.dot(track.right(s)) * out / _surge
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

## Reprise : le traîneau serpente un peu du côté où il pointe, sans jamais aller toucher un bord.
func _zigzag() -> Vector3:
	var w := sway_drift()
	if w == 0.0 or not grounded or lane >= 0 or _pipe != 0.0:
		return Vector3.ZERO
	var room := track.half_width(s) + d if w > 0.0 else track.right_edge(s) - d
	return -track.right(s) * w * SWAY_PUSH * clampf((room - RADIUS - 0.5) / 1.5, 0.0, 1.0)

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

## Emporté par l'avalanche : la descente s'arrête là.
func bury() -> void:
	out = true
	finished = true   # plus rien ne l'atteint
	crashed = true
	_trick_stop()
	vel = Vector3.ZERO
	drift_dir = 0
	visible = false
	_glide(0.0)

func visual(dt: float) -> void:
	if out:
		return
	if not crashed:
		_basis = _basis.slerp(_surface_basis(), 1.0 - exp(-(14.0 if grounded else 5.0) * dt)).orthonormalized()
	_apply_visual(dt)
	_ground_cues(dt)
	_glide(dt)
	if trail:
		trail.push(s, d, grounded and not crashed and track.powder(s, d) > 0.3)
	_shield.visible = shield_t > 0.0 and (shield_t > 1.0 or fmod(shield_t, 0.2) > 0.08)
	_shield.rotation.y += dt * 2.0

## Inclinaison en virage, -1..1 (+ = à droite) : direction, drift, reprise après un choc et paroi du virage relevé.
func lean() -> float:
	return clampf(steer_smooth * 0.35 + drift_dir * 0.75 - sway_drift() * 2.0 - track.bank_at(s) * 0.4, -1.0, 1.0)

## Vitesse le long de la neige : `vel` est horizontale, la neige soulevée doit suivre la pente.
func along_snow(up: Vector3) -> Vector3:
	return Vector3(vel.x, -(vel.x * up.x + vel.z * up.z) / maxf(up.y, 0.3), vel.z)

func _glide(dt: float) -> void:
	glide.emit(index, {at = Transform3D(_basis, pos), vel = along_snow(_basis.y), dt = dt, ground = grounded and not crashed, lean = lean(),
		deep = maxf(1.0 if in_powder else 0.0, 0.6 if boost_t > 0.0 or surge_t > 0.0 else 0.0), ice = on_ice, human = is_human})

## Ombre à la verticale et, en grand vol, repère du point de chute. Purement visuel.
func _ground_cues(dt: float) -> void:
	drop.visible = not crashed
	if crashed:
		if mark:
			mark.clear()
		return
	if grounded:   # la neige est juste là : inutile de la rechercher
		drop.project(pos, pos.y, surface_up(), fwd())
	else:
		var on := clampf(d, -track.half_width(s), track.right_edge(s))
		drop.project(pos, track.height(s, on), track.normal(s, on), fwd())
	if mark == null:
		return
	if grounded or (drop.height < mark.cfg.mark_min_height and mark.shown <= 0.0):
		mark.clear()
		return
	var left := air_left()
	var q := landing(left)
	mark.aim(pos, track.point(q.x, q.y), track.normal(q.x, q.y), fwd(), left, drop.height, dt)

## Où il touchera la neige dans `left` secondes s'il ne tourne pas : (s, d).
func landing(left: float) -> Vector2:
	var q := track.locate(pos + Vector3(vel.x, 0, vel.z) * left, minf(s + speed() * left, track.length - 2.0))
	return Vector2(q.x, clampf(q.y, -track.half_width(q.x), track.right_edge(q.x)))

func _apply_visual(dt: float) -> void:
	global_position = pos
	basis = _basis
	if crashed:
		_finale(dt)
		return
	var slip_vis := (0.87 if kind == 1 else DRIFT_YAW) * drift_dir
	var target_yaw := -slip_vis - steer_smooth * (0.05 if drift_dir != 0 else 0.10)
	if dt > 0.2:
		_yaw = target_yaw
		_yaw_v = 0.0
	else:   # ressort peu amorti : l'arrière chasse un peu trop à l'entrée et au relâchement
		var h := dt / 2.0
		for i in 2:
			_yaw_v += ((target_yaw - _yaw) * 150.0 - _yaw_v * 14.0) * h
			_yaw += _yaw_v * h
	_sway_rest *= exp(-9.0 * dt)
	_sway_mix = move_toward(_sway_mix, 0.4 if drift_dir != 0 and not _sway_turn else 1.0, dt * 3.0)
	var sway := sway_drift() * _sway_mix
	model.rotation.y = _yaw + sway_yaw() - sway_drift() + sway + _sway_rest + _saucer(dt)
	var turned := cos(_sauc)   # à reculons, il penche du même côté de la piste
	var lean := (-steer_smooth * 0.16 - drift_dir * 0.12) * turned
	model.rotation.z = lerpf(model.rotation.z, lean, minf(1.0, dt * 10.0))
	_squash = lerpf(_squash, 0.0, minf(1.0, dt * 9.0))
	model.scale = Vector3(1.0 + _squash * 0.5, 1.0 - _squash, 1.0 + _squash * 0.5)
	var rider := model.get_node("Rider") as Node3D
	rider.rotation.z = lerpf(rider.rotation.z, (-steer_smooth * 0.14 - drift_dir * 0.245 + sway * 0.35) * turned, minf(1.0, dt * 8.0))
	rider.position.y = (FLOAT[kind] if not grounded else 0.0) + (sin(_t * 31.0) * 0.008 * minf(1.0, speed() / 20.0))
	var head := rider.get_node("Head") as Node3D
	var look := -steer_smooth * 0.35 + slip_vis * 0.7 - sway * 0.6
	if turned < 0.0:   # de reculons, il regarde par-dessus son épaule
		look = 1.25 * _sauc_dir * -turned
	head.rotation.y = lerp_angle(head.rotation.y, look, minf(1.0, dt * 7.0))
	_pose_trick(rider, dt)

## Soucoupe : elle pivote en glissant, tantôt un tour complet, tantôt un moment à reculons.
## Purement visuel : la conduite ne change pas.
var _sauc := 0.0
var _sauc_v := 0.0
var _sauc_to := 0.0
var _sauc_dir := 1.0
var _sauc_wait := 1.2
var _sauc_rng := RandomNumberGenerator.new()

func _saucer(dt: float) -> float:
	if kind != 1:
		return 0.0
	_sauc_wait -= dt
	var back := cos(_sauc_to) < 0.0
	if _sauc_wait <= 0.0 and grounded and not tricking and not finished and stun_t <= 0.0 and sway_t <= 0.0 and speed() > 12.0:
		if back:   # finit son tour pour revenir de face
			_sauc_to += PI * _sauc_dir
			_sauc_wait = _sauc_rng.randf_range(1.6, 3.4)
		else:
			_sauc_dir = float(drift_dir) * -1.0 if drift_dir != 0 else (1.0 if _sauc_rng.randf() < 0.5 else -1.0)
			var half := _sauc_rng.randf() < 0.55
			_sauc_to += (PI if half else TAU) * _sauc_dir
			_sauc_wait = _sauc_rng.randf_range(1.3, 2.2) if half else _sauc_rng.randf_range(2.2, 4.0)
	elif back and (finished or locked):
		_sauc_to += PI * _sauc_dir
	if tricking:   # le périlleux se fait de face
		_sauc_to = roundf(_sauc / TAU) * TAU
		_sauc_wait = maxf(_sauc_wait, 0.8)
	# ressort amorti : départ et arrêt en douceur
	var k := 4.0 if tricking else 1.0
	_sauc_v += ((_sauc_to - _sauc) * 16.0 * k * k - _sauc_v * 7.5 * k) * minf(dt, 0.03)
	_sauc += _sauc_v * minf(dt, 0.03)
	return _sauc

## Départ : lancé par la course, il se met en position puis s'élance au GO (visuel seulement).
var _start_t := RiderRig.START
var _mate: RiderRig

var _again := false   # relance en pleine course : on part de la position assise

func ready_start(again := false) -> void:
	_start_t = 0.0
	_again = again
	if kind == 7 and _mate == null:
		_mate = RiderRig.new()
		model.add_child(_mate)
		_mate.setup(kind, color)
		MeshKit.mask(_mate)

func starting() -> bool:
	return _start_t < RiderRig.START

func _pose_start(rider: Node3D, sled: Node3D, dt: float) -> void:
	if not starting():
		return
	if not locked:
		_start_t += dt
	if stun_t > 0.0 or tricking or finished or _fall_t > 0.0:
		_start_t = RiderRig.START   # interrompu : il est déjà à bord
	var on := starting()
	_rig.visible = on
	rider.visible = not on
	if on:
		_rig.position = Vector3.ZERO
		var blend := smoothstep(0.0, 0.35, _start_t) if _again else 1.0
		_rig.show_pose(RiderRig._mix(RiderRig.seated_pose(kind), RiderRig.start_pose(kind, _start_t, _t + index * 0.7), blend))
		sled.transform = Transform3D.IDENTITY.interpolate_with(RiderRig.start_sled(kind, _start_t), blend)
		_sauc_wait = maxf(_sauc_wait, 0.4)   # la soucoupe pivotera après
	if _mate:
		(sled.get_node("Mate") as Node3D).visible = not on
		_mate.visible = on
		if on:
			_mate.show_pose(RiderRig._mix(RiderRig.mate_pose(), RiderRig.start_pose(kind, _start_t, _t + 0.4, true), smoothstep(0.0, 0.35, _start_t) if _again else 1.0))
		else:
			_mate.queue_free()
			_mate = null

func _pose_trick(rider: Node3D, dt: float) -> void:
	var w := smoothstep(0.0, 1.0, trick_w)
	var sled := model.get_node("Sled") as Node3D
	var m := SledModels.trick(kind, w, _pose_t, trick_rot)
	sled.transform = m.sled
	if kind == 5:
		(sled.get_node("Deck") as Node3D).transform = m.deck
	rider.position.y += m.lift
	_tilt.transform = Transform3D(m.body, m.c - m.body * m.c)
	_rig.visible = w > 0.0
	_pose_t = _pose_t + dt if w > 0.0 else 0.0
	rider.visible = not _rig.visible
	if _rig.visible:
		_rig.position = rider.position
		_rig.apply(w, _pose_t)
	_pose_start(rider, sled, dt)
	# chute : le pilote est éjecté en boule, fait un tour et retombe sur son traîneau
	if _fall_t > 0.0:
		var base := _rig.seated()
		var mid: Vector3 = base[0].lerp(base[1], 0.4)
		if not _falling:
			_falling = true
			_rig.apply(0.0)
			_rig.cur = RiderRig.shifted(_rig.cur, -mid)
		_fall_t = maxf(0.0, _fall_t - dt)
		var p := 1.0 - _fall_t
		_rig.visible = true
		rider.visible = false
		_rig.transform = Transform3D(Basis(Vector3.RIGHT, -TAU * smoothstep(0.0, 0.92, p)), mid + Vector3(0, 4.0 * p * (1.0 - p) * 1.6, 1.2 * sin(PI * p)))
		_rig.chase(RiderRig.TUCK if p < 0.6 else RiderRig.shifted(base, -mid), dt, 1.0 if p < 0.6 else 1.5)
		if _fall_t <= 0.0:
			_falling = false
			_rig.visible = false
			rider.visible = true

var _falling := false

# --- arrivée : le traîneau plante dans la neige, le pilote culbute, glisse et finit assis
const ROLL_T := 1.4        # durée de la culbute, s
const HOPS := [[0.72, 1.7], [0.40, 0.42], [0.22, 0.09]]   # rebonds : [durée, hauteur]
var _fin_t := -1.0
var _fin_from := Transform3D.IDENTITY
var _fin_dir := Vector3.FORWARD
var _fin_dist := 3.0
var _fin_side := 1.0
var _fin_off := 0.0
var _fin_sled := Transform3D.IDENTITY
var _fin_hit := 0
var finale_pos := Vector3.ZERO   # la caméra suit le pilote

func crash_finale() -> void:
	crashed = true
	if not _rig.visible:
		_rig.position = Vector3.ZERO
		_rig.apply(0.0)
	var v := speed()
	_fin_dir = vel.normalized() if v > 1.0 else fwd()
	_fin_dir.y = 0.0
	_fin_dir = _fin_dir.normalized()
	_fin_dist = clampf(v * 0.4, 3.9, maxf(3.9, minf(5.5, track.length - 7.5 - s)))
	_fin_side = 1.0 if index % 2 == 0 else -1.0
	# chacun atterrit dans son couloir : personne ne culbute dans un autre
	_fin_off = clampf((index - 1.5) * 3.2 - d, -2.6, 2.6)
	if absf(_fin_off) < 0.6:
		_fin_off = 0.6 * _fin_side
	shield_t = 0.0
	_shield.visible = false
	var sled := model.get_node("Sled") as Node3D
	_fin_sled = sled.global_transform
	var c := _rig.center()
	_fin_from = _rig.global_transform * Transform3D(Basis(), c)
	_fin_from.basis = _fin_from.basis.orthonormalized()
	_rig.cur = RiderRig.shifted(_rig.cur, -c)
	_rig.top_level = true
	sled.top_level = true
	_rig.visible = true
	(model.get_node("Rider") as Node3D).visible = false
	_trick_stop()
	_fall_t = 0.0
	_fin_t = 0.0
	_fin_hit = 0
	finale_pos = pos
	vel = Vector3.ZERO
	drift_dir = 0
	_finale(0.0)

func _floor_at(p: Vector3) -> float:
	var q := track.locate(p, s)
	return track.height(q.x, clampf(q.y, -track.half_width(q.x), track.right_edge(q.x)))

func _finale(dt: float) -> void:
	_fin_t += dt
	var u := _fin_t
	# traîneau : il s'enfonce, se cabre et se stabilise comme un ressort
	var sp := pos + _fin_dir * 0.7 * (1.0 - exp(-4.5 * u))
	sp.y = lerpf(_fin_sled.origin.y, _floor_at(sp) - 0.05, 1.0 - exp(-9.0 * u))
	var set_in := 1.0 - exp(-5.0 * u) * cos(8.0 * u)
	var lat := _fin_dir.cross(Vector3.UP)
	var tip := Basis(lat, (-0.13 if kind in [2, 6, 7] else -0.28) * set_in) * Basis(_fin_dir, 0.20 * _fin_side * set_in) * Basis(Vector3.UP, 0.35 * _fin_side * (1.0 - exp(-3.0 * u)))
	(model.get_node("Sled") as Node3D).global_transform = Transform3D(tip * _fin_sled.basis, sp)
	# pilote : avance qui s'épuise sans à-coup, rebonds de plus en plus petits
	var p := _fin_from.origin + _fin_dir * _fin_dist * (1.0 - exp(-2.3 * u)) / (1.0 - exp(-2.3 * 2.2)) if u < 2.2 else _fin_from.origin + _fin_dir * _fin_dist
	p += _fin_dir.cross(Vector3.UP) * _fin_off * smoothstep(0.0, 1.3, u)   # il passe à côté du traîneau
	var ground := _floor_at(p)
	var up := 0.0
	var t0 := 0.0
	for i in HOPS.size():
		var h: float = (u - t0) / HOPS[i][0]
		if h >= 0.0 and h < 1.0:
			up = 4.0 * HOPS[i][1] * h * (1.0 - h)
		t0 += HOPS[i][0]
		if h >= 1.0 and _fin_hit == i:
			_fin_hit = i + 1
			finale_pos = Vector3(p.x, ground, p.z)
			event.emit("splat", self, [1.0, 0.45, 0.2][i])
	var first := clampf(u / HOPS[0][0], 0.0, 1.0)
	p.y = lerpf(_fin_from.origin.y, ground + RiderRig.FLOOR, first) + up
	finale_pos = Vector3(p.x, ground, p.z)
	# deux tours vers l'avant qui ralentissent, avec une vrille qui l'amène face à la caméra
	var x := clampf(u / ROLL_T, 0.0, 1.0)
	var turns := 2.0 * (1.0 - pow(1.0 - x, 1.8))
	var twist := (PI - 0.35) * _fin_side * smoothstep(0.0, 1.0, x)
	var face := Basis(Vector3.UP, atan2(-_fin_dir.x, -_fin_dir.z))
	var roll := face * Basis(Vector3.RIGHT, -turns * TAU) * Basis(Vector3.UP, twist)
	var q0 := _fin_from.basis.get_rotation_quaternion()
	_rig.global_transform = Transform3D(Basis(q0.slerp(roll.get_rotation_quaternion(), smoothstep(0.0, 0.16, u))), p)
	# poses : étiré, en boule, assis, puis le geste de fin
	var pose: Array = RiderRig.FLY if u < 0.16 else (RiderRig.TUCK if u < 1.02 else RiderRig.SIT)
	pose = pose.duplicate(true)
	_rig.head_turn = Vector2.ZERO
	_rig.head_aim = _rig.head_aim.slerp(Quaternion.IDENTITY, 1.0 - exp(-10.0 * dt))
	if u >= 0.16 and u < 1.02:   # boule un peu molle : bras et jambes vivent
		for side in 2:
			var a := u * 11.0 + side * 2.1
			pose[4 + side][2] += Vector3(0.05 * sin(a), 0.07 * cos(a), 0.06 * sin(a * 0.7))
			pose[4 + side][5] += Vector3(0.0, 0.06 * sin(a * 0.8), 0.07 * cos(a * 0.9))
	elif u > 1.75:
		var g: Array = RiderRig.CHEER if place == 1 else RiderRig.DIZZY
		var k := smoothstep(1.75, 2.1, u)
		var wave := sin(u * 7.0) * 0.10 * k
		for side in 2:
			pose[4 + side][1] = pose[4 + side][1].lerp(g[side * 2], k)
			pose[4 + side][2] = pose[4 + side][2].lerp(g[side * 2 + 1], k)
			if place == 1:
				pose[4 + side][2] += Vector3(wave, 0.03 * cos(u * 7.0), 0.0)
		if place != 1:   # la tête tourne encore
			var dz := exp(-0.5 * (u - 1.75)) * k
			_rig.head_turn = Vector2(0.30 * sin(u * 4.2), 0.20 * cos(u * 4.2)) * dz
	_rig.chase(pose, dt, 1.0 if u < 1.02 else 0.65)
