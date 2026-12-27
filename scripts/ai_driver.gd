class_name AiDriver
extends RefCounted
## Pilote artificiel : vise un point devant lui sur la piste.

var r: Racer
var race: Race
var lane := 0.0
var shortcut := false
var _rng := RandomNumberGenerator.new()
var _use_t := 0.0
var _jumped := -1.0

func _init(racer: Racer, rc: Race, sd: int) -> void:
	r = racer
	race = rc
	_rng.seed = sd
	lane = _rng.randf_range(-2.0, 2.0)
	shortcut = _rng.randf() < 0.4
	r.skill = _rng.randf_range(0.955, 0.995)

func think(dt: float) -> void:
	var t := r.track
	var v := r.speed()
	var look := 7.0 + v * 0.42
	var ts := r.s + look
	var w := t.half_width(ts)
	var k := t.curv_at(r.s + 14.0)
	var target := clampf(-k * 70.0, -1.0, 1.0) * w * 0.42 + lane
	var near_box := false
	if r.item == "":
		for b in race.boxes:
			if b.cool <= 0.0 and b.s > r.s + 6.0 and b.s < r.s + 45.0 and absf(b.d - r.d) < 4.0 and b.d < w:
				target = b.d
				near_box = true
				break
	var cut: bool = shortcut and r.s > Track.RAMP_A - 58.0 and r.s < Track.RAMP_B
	if cut:
		target = w + 2.7 if r.s > Track.RAMP_A - 34.0 else w - 2.0
		if r.s > Track.RAMP_A + 24.0 and not t.on_shortcut(r.s, r.d):
			cut = false
			shortcut = false
	if not cut:
		target = clampf(target, -w + 2.8, w - 2.8)
		for o in race.hazards():
			var ds: float = o.x - r.s
			if ds > 0.0 and ds < 26.0 and absf(o.y - target) < 1.9:
				target = o.y + (2.4 if target >= o.y else -2.4)
				if absf(target) > w - 1.8:
					target = o.y - signf(target - o.y) * 2.4
	var p := t.center(ts) + t.right(ts) * target
	var dir := p - r.pos
	var want := atan2(-dir.x, -dir.z)
	var err := wrapf(want - r.heading, -PI, PI)
	# compense l'assistance de courbe déjà appliquée par la physique
	r.in_steer = clampf(-(err * 2.8), -1, 1)
	r.in_drift_axis = 0.0
	var kk := t.curv_at(r.s + 8.0)
	if absf(kk) > 0.012 and not cut and not near_box and v > 20.0:
		if r.drift_dir != 0 or (_rng.randf() < dt * 3.0 and absf(r.d) < w - 2.5):
			var dd := -signf(kk)
			if signf(r.in_steer) == dd or absf(r.in_steer) < 0.75:
				r.in_drift_axis = dd
	for q in Track.KICKERS:
		if r.s > q[1] - 2.0 and r.s < q[1] and _jumped != q[0] and r.d > q[2 + 1] and r.d < q[4]:
			_jumped = q[0]
			if _rng.randf() < 0.5:
				r.press_jump()
	if r.item != "":
		_use_t += dt
		if _use_t > 0.7 and _should_use():
			_use_t = 0.0
			race.use_item(r)
	else:
		_use_t = 0.0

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
