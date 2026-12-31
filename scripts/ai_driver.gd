class_name AiDriver
extends RefCounted
## Pilote artificiel : vise un point devant lui sur la piste.

var r: Racer
var race: Race
var lane := 0.0
var shortcut := false
var passive := false
var hunter := false    # tente d'attraper les bonus cachés
var _rng := RandomNumberGenerator.new()
var _use_t := 0.0
var _jumped := -1.0
var showoff := 0.2     # chances de tenter un quarter-pipe à chaque virage
var trickster := 0.45   # chances de tenter une figure à chaque grand saut
var _tr := 0           # figure : 0 = au sol, 1 = on tente, 2 = non, 3 = trop gourmand (chute)
var _row := -1         # couloir visé dans la glissade
var _lip := 0          # quarter-pipe : 0 = virage pas encore décidé, 1 = on tente, 2 = non

var aggro := 0.0       # part du temps passée à chercher le contact
var _hunt_t := 0.0     # fin de l'attaque en cours (> 0) ou pause (< 0)
const LEVELS := ["FACILE", "MOYEN", "DIFFICILE"]
## [vitesse min, max, agressivité, figures, quarter-pipes, bonus cachés, rattrapage, rythme]
const TUNING := [
	[0.90, 0.95, 0.35, 0.25, 0.08, 0.10, 0.06, 0.86],
	[0.93, 0.97, 0.65, 0.35, 0.14, 0.22, 0.10, 0.93],
	[0.955, 0.995, 0.85, 0.45, 0.20, 0.35, 0.12, 1.0],
]

func _init(racer: Racer, rc: Race, sd: int, level := 2) -> void:
	r = racer
	race = rc
	_rng.seed = sd
	lane = _rng.randf_range(-2.0, 2.0)
	shortcut = _rng.randf() < 0.4
	var q: Array = TUNING[level]
	hunter = _rng.randf() < q[5]
	r.skill = _rng.randf_range(q[0], q[1])
	r.catch_up = q[6]
	r.pace = q[7]
	aggro = q[2]
	trickster = q[3]
	showoff = q[4]

func think(dt: float) -> void:
	var t := r.track
	var v := r.speed()
	var look := 7.0 + v * 0.42
	var ts := r.s + look
	var w := t.half_width(ts)
	var k := t.curv_at(r.s + 14.0)
	var target := lane
	var open := t.course.wild_b > ts and w > 15.0   # terrain ouvert : pas de paroi à suivre, on coupe le virage
	if absf(t.bank_at(ts)) > 0.25 and not open:
		target = t.balance_d(ts, r.cruise()) + lane * 0.4
	elif absf(k) > 0.004:
		target = clampf(-k * 70.0, -1.0, 1.0) * w * 0.42 + lane
	target += t.course.line(ts)
	if t.course.wild_b > ts:   # hors-piste : chacun choisit son passage sur toute la largeur
		target += lane * maxf(0.0, w / 5.0 - 1.5)
	# la glace est rare : l'IA la vise si elle n'est pas trop loin latéralement
	for q in r.track.course.ice:
		if r.s < q[1] and q[0] - r.s < 60.0 and absf(q[2] - r.d) < 5.5 and q[2] < w and absf(lane) > 0.7:
			target = q[2]
	var hunting := false
	var cut_now := t.on_shortcut(r.s, r.d)
	if r.item == "" and hunter:
		for b in race.pickups:
			if b.s > r.s + 4.0 and b.s < r.s + 85.0 and (b.d < w or cut_now):
				target = b.d + (clampf((b.d - r.d) * 1.5, -2.0, 2.0) if cut_now else 0.0)
				hunting = true
				if b.up > 2.5:
					r.press_jump()
				break
	# bousculade : venir coller un rival à sa hauteur, par vagues
	_hunt_t -= dt * signf(_hunt_t)
	if absf(_hunt_t) <= dt:
		_hunt_t = _rng.randf_range(0.8, 1.8) if _rng.randf() < aggro else -_rng.randf_range(0.6, 1.4)
	if _hunt_t > 0.0 and not hunting and r.stun_t <= 0.0 and r.bump_t <= 0.0:
		var best := 9.0
		for o in race.racers:
			var gap := absf(o.s - r.s)
			if o != r and not o.finished and absf(o.d - r.d) < 6.0 and gap + (0.0 if o.is_human else 2.0) < best:
				best = gap + (0.0 if o.is_human else 2.0)
				target = o.d
	# glissade : choisir un couloir libre, puis y rester
	if r.s > r.track.course.lane_a - 100.0 and r.s < r.track.course.lane_b:
		if _row < 0:
			_row = t.lane_of(r.d)
			if hunter:
				_row = 0   # celui de la glace
			for i in 4:
				for o in race.racers:
					if o != r and absf(o.s - r.s) < 14.0 and t.lane_of(o.d) == _row:
						_row = (_row + 1) % Track.LANES
						break
		target = t.lane_center(r.lane if r.lane >= 0 else _row)
	else:
		_row = -1
	var cut: bool = shortcut and r.s > r.track.course.ramp_a - 58.0 and r.s < r.track.course.ramp_b
	if cut:
		target = (target if hunting and cut_now else w + 2.7) if r.s > r.track.course.ramp_a - 34.0 else w - 2.0
		if r.s > r.track.course.ramp_a + 24.0 and not t.on_shortcut(r.s, r.d):
			cut = false
			shortcut = false
	if not cut:
		if not hunting:
			target = clampf(target, -w + 2.2, w - 2.2)
		if t.course.crowded:
			target = _dodge(target, w, v)
		else:
			for o in race.hazards():
				var ds: float = o.x - r.s
				if ds > 0.0 and ds < 26.0 and absf(o.y - target) < 1.9:
					target = o.y + (2.4 if target >= o.y else -2.4)
					if absf(target) > w - 1.8:
						target = o.y - signf(target - o.y) * 2.4
	# angle voulu par rapport à l'axe de la piste ; la paroi se charge de la courbe
	var want := t.yaw_at(r.s) - clampf(atan2((target - r.d) * 1.3, look), -0.6, 0.6)
	var err := wrapf(want - atan2(-r.vel.x, -r.vel.z), -PI, PI)
	r.in_steer = clampf(-(err * 2.8), -1, 1)
	r.in_drift_axis = 0.0
	# de temps en temps, on va chercher la lèvre de la paroi pour s'envoler
	if absf(t.bank_at(r.s)) < 0.5 or open:
		_lip = 0
	elif _lip == 0:
		_lip = 1 if _rng.randf() < showoff and not hunting and not cut else 2
	if _lip == 1:
		r.press_jump()   # sans A, la paroi ne donne qu'un petit saut
		if r._pipe != 0.0:
			_lip = 2
		elif r.grounded and r.stun_t <= 0.0:
			r.in_steer = signf(t.bank_at(r.s))
	var kk := t.curv_at(r.s + 8.0)
	if absf(kk) > 0.012 and not cut and not hunting and v > 20.0 and (absf(t.bank_at(r.s)) < 0.25 or r.d * signf(kk) > absf(t.balance_d(r.s, r.cruise())) + 0.4 - (r.stats.drift - 0.7) * 2.0):
		if r.drift_dir != 0 or (_rng.randf() < dt * 3.0 and absf(r.d) < w - 2.5):
			var dd := -signf(kk)
			if signf(r.in_steer) == dd or absf(r.in_steer) < 0.75:
				r.in_drift_axis = dd
	for q in r.track.course.kickers:
		if r.s > q[1] - 2.0 and r.s < q[1] and _jumped != q[0] and r.d > q[2 + 1] and r.d < q[4]:
			_jumped = q[0]
			if _rng.randf() < 0.5:
				r.press_jump()
	# figures : relâcher juste à temps, sauf quand l'IA est trop gourmande
	r.in_trick = false
	if r.grounded:
		_tr = 0
	elif _tr == 0:
		_tr = (3 if _rng.randf() < 0.05 else 1) if _rng.randf() < trickster else 2
	if _tr == 3:
		r.in_trick = true
	elif _tr == 1:
		var turn: float = SledModels.TURN[r.kind]
		var left := r.air_left()
		if not r.tricking:
			r.in_trick = r.can_trick()
		elif turn == 0.0:
			r.in_trick = left > 0.34
		else:
			r.in_trick = left > (ceilf(r.trick_rot + 0.01) - r.trick_rot + 1.0) * turn + 0.08
	if passive:
		r.in_steer = 0.0
		r.in_drift_axis = 0.0
	if r.item != "":
		_use_t += dt
		if _use_t > 0.7 and _should_use():
			_use_t = 0.0
			race.use_item(r)
	else:
		_use_t = 0.0

## Contourne les obstacles : le passage libre le plus proche de la cible et de la position actuelle.
func _dodge(target: float, w: float, v: float) -> float:
	var near := []
	var wild := r.track.course.wild_b > r.s
	var reach := maxf(26.0, v * (1.5 if wild else 0.8))   # terrain libre : on lit la pente de plus loin
	for o in race.hazards():
		var ds: float = o.x - r.s
		if ds > (-o.z if wild else 0.0) and ds < reach and absf(o.y - r.d) < 14.0 + maxf(0.0, o.z - 1.9) * 2.0:
			near.append(o)
	if near.is_empty():
		return target
	var tries := [target]
	for o in near:
		tries.append(o.y + o.z + (1.9 if wild else 1.05))
		tries.append(o.y - o.z - (1.9 if wild else 1.05))
	var best := target
	var score := INF
	for x in tries:
		if absf(x) > w - 1.8:
			continue
		var q := absf(x - target) + 0.5 * absf(x - r.d)
		for o in near:   # le chemin direct vers x touche-t-il un obstacle ?
			var at := lerpf(r.d, x, clampf((o.x - r.s) / (6.0 + v * (0.6 if wild else 0.3)), 0.0, 1.0))
			var miss: float = o.z + (1.1 if wild else 0.55) - absf(o.y - at)
			if miss > 0.0:
				q += 6.0 + miss * 3.0
		if q < score:
			score = q
			best = x
	return best

func _should_use() -> bool:
	if _use_t > 5.0:
		return true
	match r.item:
		"choco": return absf(r.track.curv_at(r.s + 10.0)) < 0.01 or _use_t > 2.5
		"ball":
			for o in race.racers:
				if o != r and o.s > r.s + 4.0 and o.s < r.s + 45.0 and absf(o.d - r.d) < 5.0:
					return true
		"cone":
			for o in race.racers:
				if o != r and o.s < r.s - 3.0 and o.s > r.s - 30.0:
					return true
		"shield":
			for o in race.racers:
				if o != r and absf(o.s - r.s) < 7.0:
					return true
	return false
