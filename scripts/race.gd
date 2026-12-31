class_name Race
extends Node3D
## Une descente : 4 traîneaux, bonus, collisions, chrono, classement, caméras.

signal over(results: Array)
## Pour les effets (voir SnowFx) : nuage de poudreuse et éclats de glace, puis figure réussie.
signal puff(at: Vector3, puffs: int, chips: int, size: float, human: bool)
signal trick_landed(index: int, at: Vector3, up: Vector3, vel: Vector3, strength: float, human: bool)

const ITEMS := ["choco", "ball", "cone", "shield"]
const NAMES := {choco = "CHOCOLAT CHAUD !", ball = "BOULE DE NEIGE !", cone = "CÔNE ORANGE !", shield = "TUQUE-BOUCLIER !"}
const ORD := ["1er", "2e", "3e", "4e"]
## Obstacles : r = rayon, h = hauteur (on passe par-dessus), sev = gravité du choc,
## solid = reste debout et fait dévier (sinon il vole en éclats)
const OBSTACLES := {
	snowman = {r = 1.35, h = 1.5, sev = 0.55, solid = false},
	bin = {r = 1.15, h = 1.2, sev = 0.35, solid = false},
	rock = {r = 1.9, h = 1.7, sev = 0.8, solid = true},
	fir = {r = 1.25, h = 5.0, sev = 0.8, solid = true},
	crag = {r = 4.6, h = 8.0, sev = 0.8, solid = true},   # îlot de roc : on passe d'un côté ou de l'autre
}

var track: Track
var racers: Array[Racer] = []
var drivers := {}      # Racer -> AiDriver
var inputs := {}       # Racer -> PlayerInput
var huds := {}         # Racer -> Hud
var cams := []         # {cam, racer, pos, yaw}
var pickups := []
var cones := []
var balls := []
var obstacles := []
var avalanche: Avalanche
var snow: SnowFx       # neige qui vole ; null dans les simulations
var _out := 0          # éliminés par l'avalanche
var time := 0.0
var clock := 0.0
var state := "count"
var paused := false:
	set(on):
		paused = on
		if snow:
			snow.paused = on
var silent := false
var attract := false
var _count := -1
var _finished := 0
var _end_t := 0.0
var _slow_real := 0.0
var _wait_crash := false
var _rng := RandomNumberGenerator.new()

## entries : [{kind, input (PlayerInput ou null), view (bool)}] — toujours 4
const CONTACT := 2.7      # distance de contact entre deux traîneaux, m
var bumps := 0            # bousculades de la course (réglage)

func setup(t: Track, entries: Array, sd: int, level := 2) -> void:
	track = t
	_rng.seed = sd
	if not (silent and DisplayServer.get_name() == "headless"):   # simulations : aucun rendu
		snow = SnowFx.new()
		add_child(snow)
		puff.connect(snow.on_puff)
		trick_landed.connect(snow.on_trick)
	var lanes := [-4.5, -1.5, 1.5, 4.5]
	for i in entries.size():
		var e: Dictionary = entries[i]
		var r := Racer.new()
		add_child(r)
		var human: bool = e.input != null
		r.setup(track, i, e.kind, human, "J%d" % (i + 1) if human else "CPU")
		r.place_at(track.course.start_s, lanes[i])
		r.ready_start()
		r.event.connect(_on_event)
		if snow:
			r.glide.connect(snow.on_glide)
			r.landed.connect(snow.on_landed)
		racers.append(r)
		if human:
			inputs[r] = e.input
		else:
			drivers[r] = AiDriver.new(r, self, sd * 7 + i * 13 + 1, level)
	for q in track.course.pickups:
		var n := Decor.pickup(q[0])
		add_child(n)
		pickups.append({kind = q[0], s = q[1], d = q[2], up = q[3], node = n, base = track.point(q[1], q[2], q[3])})
	for m in track.course.obstacles:
		var n := Decor.obstacle(m[2], int(m[0]))
		add_child(n)
		n.position = track.point(m[0], m[1])
		n.rotation.y = track.yaw_at(m[0]) + PI
		var o: Dictionary = OBSTACLES[m[2]]
		obstacles.append({s = m[0], d = m[1], node = n, up = true, kind = m[2], r = o.r, h = o.h, sev = o.sev, solid = o.solid})
	if not track.course.avalanche.is_empty():
		avalanche = Avalanche.new()
		add_child(avalanche)
		avalanche.setup(track, level, silent)

func add_view(r: Racer, vp: SubViewport, hud: Hud) -> void:
	var cam := Camera3D.new()
	cam.far = 5000.0
	cam.near = Grounding.CAM_NEAR
	vp.add_child(cam)
	cam.current = true
	cam.set_cull_mask_value(r.index + 2, false)
	r.mark = LandingMark.new(r.index, r.color)
	r.add_child(r.mark)
	for i in 4:   # chacun ne voit que son propre point de chute
		cam.set_cull_mask_value(LandingMark.LAYER + i, i == r.index)
	if snow:
		snow.add_view(cam)
	var c := {cam = cam, racer = r, yaw = r.heading, y = r.pos.y, fov = 68.0, first = true, up = Vector3.UP, back = false}
	cams.append(c)
	if hud and avalanche:   # petit miroir : il ne calcule une image que lorsqu'il est ouvert
		var m := SubViewport.new()
		m.world_3d = vp.world_3d
		m.size = Vector2i(560, 190)
		m.render_target_update_mode = SubViewport.UPDATE_DISABLED
		hud.add_child(m)
		c.mirror = Camera3D.new()
		c.mirror.far = 1200.0
		c.mirror.fov = 42.0
		c.mirror.set_cull_mask_value(r.index + 2, false)
		for i in 4:
			c.mirror.set_cull_mask_value(LandingMark.LAYER + i, false)
		if snow:
			snow.hide_wind(c.mirror)
		m.add_child(c.mirror)
		hud.mirror = m
	if hud:
		huds[r] = hud
		hud.setup(r, self)

## Obstacles et cônes encore debout : (s, d, rayon)
func hazards() -> Array:
	var out := []
	for m in obstacles:
		if m.up:
			out.append(Vector3(m.s, m.d, m.r))
	for c in cones:
		out.append(Vector3(c.s, c.d, 1.35))
	return out

func _process(delta: float) -> void:
	if paused:
		return
	if _slow_real > 0.0:   # ralenti du gagnant
		_slow_real -= delta
		delta *= 0.3
	step(minf(delta, 0.1))

func step(delta: float) -> void:
	var n := maxi(1, ceili(delta * 90.0))
	for i in n:
		_sim(delta / n)
	for r in racers:
		r.visual(delta)
	if avalanche:
		avalanche.show_now()
	_cameras(delta)
	_audio()

func _sim(dt: float) -> void:
	clock += dt
	if state == "count":
		var c := int(clock / 0.8)
		if c != _count:
			_count = c
			if c >= 1 and c <= 3:
				_sound("beep")
				_popup_all(str(4 - c), Color.WHITE, 0.75, true)
			elif c == 4:
				state = "race"
				_sound("go")
				_popup_all("GO!", Color("ffd23c"), 0.9, true)
				for r in racers:
					r.locked = false
					r.vel = r.fwd() * 8.0
	elif state == "race":
		time += dt
	var lead := 0.0
	for r in racers:
		if not r.finished:
			lead = maxf(lead, r.s)
	for r in racers:
		if r.crashed:
			continue
		if r.finished or state == "count":
			_auto(r)
		elif drivers.has(r):
			drivers[r].think(dt)
		else:
			var p: PlayerInput = inputs[r]
			r.in_steer = p.steer
			r.in_drift_axis = p.drift_axis
			r.in_drift_hold = p.drift_hold
			r.in_trick = p.held("trick")
		r.tick(dt, lead)
		if not r.finished and r.s >= track.course.finish_s:
			_finish(r)
		if r.finished and (r.s > track.length - 13.0 or r.speed() < 3.0):
			r.crash_finale()
			puff.emit(r.pos, 26, 0, 1.6, r.is_human)
			_sound_for(r, "land")
	_collide()
	_items(dt)
	if avalanche and state != "count":
		_chase(dt)
	_rank()
	var humans_done := true
	for r in racers:
		if not r.finished and (r.is_human or inputs.is_empty()):
			humans_done = false
	if state == "race" and (_finished > 0 or humans_done):
		_end_t += dt
		if _finished + _out == racers.size() or (humans_done and _end_t > 2.0) or _end_t > 15.0:
			state = "done"
			_end_t = 0.0
	elif state == "done":
		_end_t += dt
		var landed := true
		for r in racers:
			if (r.is_human or inputs.is_empty()) and r.finished and not r.crashed:
				landed = false
		if not landed and _end_t < 8.0:
			pass
			_wait_crash = true
		elif _wait_crash:
			_wait_crash = false
			_end_t = 0.3
		if landed and _end_t > (3.6 if _finished > 0 else 2.6) or _end_t > 8.0:
			state = "over"
			over.emit(_results())

## Appelé une fois par image : lit les boutons (fronts montants).
func poll_buttons() -> void:
	if state != "race":
		return
	for r in inputs:
		var p: PlayerInput = inputs[r]
		if p.just("jump"):
			r.press_jump()
		if p.just("item") and not r.finished:
			use_item(r)

func _auto(r: Racer) -> void:
	r.in_drift_axis = 0.0
	r.in_drift_hold = false
	var spread := (r.index - 1.5) * 3.2
	r.in_steer = clampf((spread - r.d) * 0.3, -0.6, 0.6)

func _finish(r: Racer) -> void:
	r.finished = true
	r.finish_time = time
	_finished += 1
	r.place = _finished
	puff.emit(r.pos + Vector3.UP, 14, 10, 1.2, r.is_human)
	if huds.has(r):
		huds[r].popup("VICTOIRE !" if _finished == 1 else "ARRIVÉE !", Color("ffd23c"), 3.0, true)
	if _finished == 1:
		# le ralenti touche tous les écrans : jamais si un autre joueur est encore en course
		var others := false
		for o in racers:
			if o != r and o.is_human and not o.finished:
				others = true
		if not attract and not others and (r.is_human or inputs.is_empty()):
			_slow_real = 1.6
		_sound("win")

## L'avalanche avance ; elle emporte ceux qu'elle rattrape.
func _chase(dt: float) -> void:
	var prey: Racer = null   # le dernier encore en piste
	for r in racers:
		if not r.finished and (prey == null or r.s < prey.s):
			prey = r
	# on la voit toujours venir : la distance ne peut pas fondre plus vite que la menace ne dure
	var limit := INF
	for r in racers:
		if r.finished:
			continue
		r.threat = r.threat + dt if avalanche.s > 0.0 and r.s - avalanche.s < Avalanche.SEEN + 2.0 else 0.0
		if r.threat < Avalanche.WARN:
			limit = minf(limit, r.s - Avalanche.SEEN * (1.0 - r.threat / Avalanche.WARN))
		if r.errors < Avalanche.FATAL and r.sorry(avalanche.grace):   # juste après une erreur, un répit : la vague lui souffle dans le cou
			limit = minf(limit, r.s - 12.0)
	avalanche.advance(dt, prey, time, limit)
	for r in racers:
		if r.finished:
			continue
		var gap := r.s - avalanche.s
		if r.errors > r.told and r._t - r.error_t > 0.8:   # après « OUPS ! » ou « CHUTE ! »
			r.told = r.errors
			if r.errors < Avalanche.FATAL - 1:
				_popup(r, "%d ERREUR%s : TU PERDS DU TERRAIN !" % [r.errors, "S" if r.errors > 1 else ""], Color("ffb45c"), 1.6)
			elif r.errors < Avalanche.FATAL:
				_popup(r, "%d ERREURS : PLUS DROIT À L'ERREUR !" % r.errors, Color("ff8a4a"), 1.8)
			elif r.errors == Avalanche.FATAL:
				_popup(r, "%d ERREURS : ELLE EST SUR TOI !" % r.errors, Color("ff5a4a"), 2.0)
		if gap <= 0.0:
			_eliminate(r)
		elif gap < 38.0:
			r.shake = maxf(r.shake, 0.55 * (1.0 - gap / 38.0))
			if huds.has(r) and not r.warned:
				r.warned = true
				_popup(r, "AVALANCHE !", Color("ff5a4a"), 1.4)
				_sound_for(r, "avalanche")
		elif gap > 60.0:
			r.warned = false

func _eliminate(r: Racer) -> void:
	r.place = racers.size() - _out
	_out += 1
	r.finish_time = time
	r.bury()
	puff.emit(r.pos + Vector3.UP, 30, 6, 2.6, r.is_human)
	_sound_for(r, "hit")
	if huds.has(r):
		huds[r].popup("EMPORTÉ !", Color("ff5a4a"), 2.4, true)

## Le meilleur encore en piste : c'est lui que regardent les éliminés.
func _leader() -> Racer:
	var best: Racer = null
	for r in racers:
		if not r.out and (best == null or (best.finished and not r.finished) or (best.finished == r.finished and r.s > best.s)):
			best = r
	return best

func _rank() -> void:
	var live: Array[Racer] = []
	for r in racers:
		if not r.finished:
			live.append(r)
	live.sort_custom(func(a, b): return a.s > b.s)
	for i in live.size():
		live[i].place = _finished + i + 1

func _results() -> Array:
	var out := racers.duplicate()
	out.sort_custom(func(a, b): return a.place < b.place)
	return out

# ------------------------------------------------------------ bousculades

func _collide() -> void:
	for i in racers.size():
		for j in range(i + 1, racers.size()):
			var a := racers[i]
			var b := racers[j]
			if a.crashed or b.crashed or a.locked:
				continue
			if a.lane >= 0 and b.lane >= 0 and a.lane != b.lane:   # chacun son couloir
				continue
			var dx := b.pos - a.pos
			if absf(dx.y) > 1.8:
				continue
			dx.y = 0.0
			var dist := dx.length()
			if dist > CONTACT:
				continue
			var n := dx / dist if dist > 0.01 else a.track.right(a.s)
			var right := track.right(a.s)
			var lat := signf(n.dot(right))
			lat = lat if lat != 0.0 else 1.0
			var rel := maxf(0.0, (a.vel - b.vel).dot(n))
			var overlap := CONTACT - dist
			var ma: float = a.stats.mass * (4.0 if a.shield_t > 0.0 else 1.0)
			var mb: float = b.stats.mass * (4.0 if b.shield_t > 0.0 else 1.0)
			var fa := mb / (ma + mb)
			var fb := ma / (ma + mb)
			a.pos -= n * overlap * fa * 0.5
			b.pos += n * overlap * fb * 0.5
			if a.bump_cd <= 0.0 or b.bump_cd <= 0.0:
				# le plus lourd et celui qui percute encaissent moins
				var force := clampf(0.45 + rel / 12.0, 0.0, 1.0)
				var push := 15.0 + rel * 1.8
				a.shove(-right * lat * push * fa - n * rel * 0.3 * fa, minf(1.0, force * fa * 2.0))
				b.shove(right * lat * push * fb + n * rel * 0.3 * fb, minf(1.0, force * fb * 2.0))
				a.bump_cd = 0.6
				b.bump_cd = 0.6
				bumps += 1
				puff.emit((a.pos + b.pos) * 0.5 + Vector3.UP * 0.4, 14, 16, 1.2, a.is_human or b.is_human)
				for r in [a, b]:
					_popup(r, "BOUSCULADE !", Color("ffd23c"), 0.8)
				if a.is_human or b.is_human:
					_sound("bump")

# ------------------------------------------------------------ bonus

func use_item(r: Racer) -> void:
	var it := r.item
	if it == "" or r.finished or r.stun_t > 0.0:
		return
	r.item = ""
	match it:
		"choco":
			r.add_boost(1.7, 11.0)
			_popup(r, "CHOCOLAT TURBO !", Color("ffb45c"), 1.0)
			_sound_for(r, "boost")
		"shield":
			r.shield_t = 5.0
			_popup(r, "PROTÉGÉ !", Color("9fe4ff"), 1.0)
			_sound_for(r, "shield")
		"cone":
			var n := Decor.cone()
			add_child(n)
			var s := maxf(1.0, r.s - 3.2)
			n.position = track.point(s, r.d)
			n.basis = Basis(Vector3.UP, track.yaw_at(s))
			cones.append({s = s, d = r.d, node = n, owner = r, age = 0.0})
			_sound_for(r, "drop")
		"ball":
			var n := Decor.snowball()
			add_child(n)
			balls.append({s = r.s + 2.0, d = r.d, v = r.speed() + 26.0, node = n, owner = r, age = 0.0, y = r.pos.y + 0.7})
			_sound_for(r, "throw")

func _items(dt: float) -> void:
	for b in pickups.duplicate():
		b.node.position = b.base + Vector3.UP * sin(clock * 3.0) * 0.12
		b.node.rotation.y += dt * 2.2
		for r in racers:
			if r.item == "" and not r.finished and absf(r.s - b.s) < 1.8 and absf(r.d - b.d) < 1.5 and absf(r.pos.y + 0.6 - b.base.y) < 1.6:
				r.item = b.kind
				_popup(r, NAMES[b.kind], Color("ffd23c"), 1.2)
				_sound_for(r, "pickup")
				puff.emit(b.base, 6, 10, 0.8, r.is_human)
				b.node.queue_free()
				pickups.erase(b)
				break
	for m in obstacles:
		if not m.up:
			continue
		for r in racers:
			if absf(r.s - m.s) < (m.r if m.solid else 1.3) and absf(r.d - m.d) < m.r and r.pos.y < m.node.position.y + m.h and not r.out:
				if m.solid:
					_deflect(r, m)
					continue
				m.up = false
				m.node.visible = false
				puff.emit(m.node.position + Vector3.UP, 24, 4, 1.3, r.is_human)
				if r.stats.plow and r.shield_t <= 0.0:
					r.vel *= 0.94
					r.shake = 0.35
					_popup(r, "BULLDOZER !", Color("ffb45c"), 0.9)
					_sound_for(r, "bump")
				else:
					r.hit(m.sev, true)
				break
	for c in cones.duplicate():
		c.age += dt
		for r in racers:
			if (r == c.owner and c.age < 1.0) or r.finished:
				continue
			if absf(r.s - c.s) < 1.3 and absf(r.d - c.d) < 1.3 and r.pos.y < c.node.position.y + 1.1:
				if r.hit(0.8):
					r.slow_t = 1.6
				puff.emit(c.node.position, 8, 0, 0.8, r.is_human)
				c.node.queue_free()
				cones.erase(c)
				break
	for b in balls.duplicate():
		b.age += dt
		b.s += b.v * dt
		var target: Racer = null
		for r in racers:
			if r != b.owner and not r.finished and r.s > b.s - 1.0 and r.s < b.s + 40.0 and absf(r.d - b.d) < 5.0:
				if target == null or r.s < target.s:
					target = r
		if target:
			b.d = move_toward(b.d, target.d, 7.0 * dt)
		var gone: bool = b.age > 2.2 or b.s > track.length - 5
		var w := track.half_width(b.s)
		var hi := track.right_edge(b.s)
		var ground := track.height(b.s, clampf(b.d, -w, hi))
		b.y = maxf(ground + 0.55, b.y - 12.0 * dt)
		if ground > b.y + 1.5:
			gone = true
		b.node.position = track.center(b.s) + track.right(b.s) * b.d
		b.node.position.y = b.y
		b.node.rotation.x -= dt * 14.0
		for r in racers:
			if r != b.owner and not r.finished and absf(r.s - b.s) < 2.0 and absf(r.d - b.d) < 1.5 and absf(r.pos.y + 0.5 - b.y) < 1.8:
				if r.hit(1.0) and huds.has(b.owner):
					_popup(b.owner, "TOUCHÉ !", Color("9fe4ff"), 0.9)
				gone = true
				break
		if gone:
			puff.emit(b.node.position, 14, 2, 1.0, b.owner.is_human)
			b.node.queue_free()
			balls.erase(b)

## Roche ou sapin : le choc ralentit et fait dévier sur le côté le plus proche.
func _deflect(r: Racer, m: Dictionary) -> void:
	if r.stun_t <= 0.0 and r.shield_t <= 0.35:
		puff.emit(m.node.position + Vector3.UP, 12, 8, 1.1, r.is_human)
	r.hit(m.sev, true)
	var side := signf(r.d - m.d)
	if side == 0.0 or absf(m.d + side * (m.r + 1.0)) > track.half_width(m.s) - 1.0:
		side = -signf(m.d) if m.d != 0.0 else 1.0
	var rt := track.right(r.s)
	r.pos += rt * side * minf(0.35, m.r - absf(r.d - m.d) + 0.05)
	r.vel += rt * (side * 7.0 - r.vel.dot(rt)) * 0.5

# ------------------------------------------------------------ évènements

func _on_event(kind: String, r: Racer, x: float) -> void:
	match kind:
		"driftboost":
			_popup(r, "DRIFT BOOST !", Color("7fdcff"), 0.9)
			_sound_for(r, "boost")
			puff.emit(r.pos, 10, 0, 1.0, r.is_human)
		"ice":
			_popup(r, "GLACE BLEUE !!", Color("7fdcff"), 1.0)
			_sound_for(r, "ice")
		"dive":
			_popup(r, "MÉGA PLONGEON !", Color("ffffff"), 0.9)
			_sound_for(r, "boost")
		"line":
			_popup(r, "BELLE LIGNE !", Color("8be36b"), 0.9)
			_sound_for(r, "ice")
		"jump": _sound_for(r, "jump")
		"pipe":
			_popup(r, "QUARTER-PIPE !", Color("8be36b"), 0.9)
			_sound_for(r, "jump")
		"trick":
			_popup(r, "%s  +%d" % [SledModels.trick_name(r.kind, r.trick_turns), int(x)], Color("ffd23c"), 1.3)
			_sound_for(r, "boost")
			var up := track.normal(r.s, r.d)
			trick_landed.emit(r.index, r.pos, up, r.along_snow(up), minf(1.0, x / 220.0), r.is_human)
		"box":
			_popup(r, "BOÎTE GLISSÉE !  +%d" % int(x), Color("ffd23c"), 1.0)
			_sound_for(r, "ice")
		"push":
			_popup(r, "POUSSE !", Color("ffd23c"), 1.2)
			_sound_for(r, "go")
		"trickstart": _sound_for(r, "jump")
		"wipeout": _popup(r, "CHUTE !", Color("ff5a4a"), 1.2)
		"land":
			_sound_for(r, "land")
		"wall":
			_sound_for(r, "bump")
			puff.emit(r.pos + Vector3.UP * 0.4, 8, 12, 0.8, r.is_human)
		"hit":
			_popup(r, "OUPS !", Color("ff8b7a"), 0.9)
			_sound_for(r, "hit")
			puff.emit(r.pos, 12, 0, 1.0, r.is_human)
		"shield":
			_popup(r, "BLOQUÉ !", Color("9fe4ff"), 0.8)
			_sound_for(r, "shield")
		"splat":
			puff.emit(r.finale_pos + Vector3.UP * 0.15, int(6 + 14 * x), 0, 0.6 + 0.7 * x, r.is_human)
			if x > 0.4:
				_sound_for(r, "hit" if x > 0.9 else "land")

func _popup(r: Racer, text: String, col: Color, t: float) -> void:
	if huds.has(r):
		huds[r].popup(text, col, t, false)

func _popup_all(text: String, col: Color, t: float, big: bool) -> void:
	for r in huds:
		huds[r].popup(text, col, t, big)

func _sound(n: String) -> void:
	if not silent:
		Sfx.play(n)

func _sound_for(r: Racer, n: String) -> void:
	if not silent and r.is_human:
		Sfx.play(n)

func _audio() -> void:
	if silent:
		return
	var i := 0
	for r in inputs:
		var v: float = r.speed() / 35.0 if r.grounded and not r.crashed else 0.0
		Sfx.slide(i, v, 1.25 if r.on_ice else (0.8 if r.drift_dir != 0 else 1.0))
		i += 1

## Vue arrière tenue par le joueur ?
func looks_back(r: Racer) -> bool:
	return inputs.has(r) and not r.out and not r.crashed and inputs[r].held("mirror")

## Le miroir s'ouvre tout seul quand l'avalanche est en vue.
func mirror_on(r: Racer) -> bool:
	return avalanche != null and not r.finished and r.threat > 0.0 and not looks_back(r)

func _mirror(c: Dictionary, r: Racer) -> void:
	var hud: Hud = huds[r]
	var on := mirror_on(r)
	# profils allégés : une image sur `every`, chacun son tour en écran partagé ; la première tout de suite
	var every := Qualite.now.mirror_every
	c.turn = c.get("turn", 0) + 1
	var due: bool = on and (every == 1 or not hud.mirror_on or (c.turn + r.index) % every == 0)
	hud.mirror.render_target_update_mode = (SubViewport.UPDATE_ALWAYS if every == 1 else SubViewport.UPDATE_ONCE) if due else SubViewport.UPDATE_DISABLED
	hud.mirror_on = on
	if due:
		c.mirror.global_position = r.pos + Vector3.UP * 2.4
		c.mirror.look_at(track.point(maxf(1.0, r.s - 26.0), r.d * 0.7, 4.5))

func _cameras(dt: float) -> void:
	for c in cams:
		var r: Racer = c.racer
		if c.has("mirror"):
			_mirror(c, r)
		if r.out:   # éliminé : 1,8 s dans la neige, puis on suit le meneur
			c.lost = c.get("lost", 0.0) + dt
			if c.lost < 1.8:
				c.cam.rotate_object_local(Vector3.FORWARD, sin(clock * 31.0) * 0.01 * (1.8 - c.lost) * Options.shake())
				continue
			var l := _leader()
			if l == null:
				continue
			if c.get("watch") != l:
				c.watch = l
				c.first = true
			r = l
		var v := r.speed()
		var want := r.heading
		if v > 5.0:
			want = lerp_angle(r.heading, atan2(-r.vel.x, -r.vel.z), 0.45)
		# arrivée : la caméra glisse vers le pilote et tourne doucement autour de lui
		c.end = move_toward(c.get("end", 0.0), 1.0 if r.crashed else 0.0, dt / 1.8)
		var fin := smoothstep(0.0, 1.0, c.end)
		if r.crashed:
			want += 0.45 * fin
		c.yaw = lerp_angle(c.yaw, want, 1.0 if c.first else 1.0 - exp(-6.5 * dt))
		var gy := r.pos.y
		var follow := 16.0 if r.grounded else 7.0
		if not r.grounded and r.s < track.course.wild_b:   # longue chute de falaise : le pilote reste au milieu de l'image
			follow += clampf(-r.vy - 6.0, 0.0, 18.0)
		c.y = gy if c.first else lerpf(c.y, gy, 1.0 - exp(-follow * dt))
		c.first = false
		var f := Vector3(-sin(c.yaw), 0, -cos(c.yaw))
		var slope := track.height(minf(r.s + 6.0, track.length - 2.0), r.d) - track.height(r.s, r.d)
		slope = clampf(slope / 6.0, -0.62, 0.15)
		var focus := Vector3(r.pos.x, c.y, r.pos.z)
		if r.crashed:
			c.aim = c.get("aim", focus).lerp(r.finale_pos, 1.0 - exp(-4.0 * dt))
			focus = c.aim
		var up_w := Vector3.UP.lerp(r.surface_up(), 0.72).normalized() if r.grounded else Vector3.UP
		c.up = c.up.lerp(up_w, 1.0 - exp(-7.0 * dt)).normalized()
		var p: Vector3 = focus - f * (5.1 + v * 0.018) + c.up * (2.45 - slope * 2.6)
		p += (Vector3.UP * 0.5 - f * 0.4) * fin
		var cs := track.locate(p, r.s)
		p.y = maxf(p.y, track.height(cs.x, clampf(cs.y, -track.half_width(cs.x), track.right_edge(cs.x))) + 1.2)
		var cam: Camera3D = c.cam
		var look: Vector3 = focus + f * 6.0 + c.up * (1.0 + slope * 5.0)
		cam.global_position = p
		cam.look_at(look, c.up)
		if r.shake > 0.0:
			var q := r.shake * r.shake * 0.05 * Options.shake()
			cam.rotate_object_local(Vector3.FORWARD, sin(clock * 47.0) * q)
			cam.rotate_object_local(Vector3.RIGHT, cos(clock * 39.0) * q)
		var fov := 64.0 + clampf((v - 15.0) / 45.0, 0.0, 1.0) * 24.0 + (6.0 if r.boost_t > 0.0 or r.surge_t > 0.0 else 0.0)
		c.fov = lerpf(c.fov, fov, 1.0 - exp(-5.0 * dt))
		cam.fov = c.fov
		c.back = looks_back(r)
		if c.back:   # vue arrière : devant le pilote, tournée vers l'amont ; la vue avant reste prête
			var q := focus + f * 6.4 + Vector3.UP * 2.3
			var qs := track.locate(q, r.s)
			q.y = maxf(q.y, track.height(qs.x, clampf(qs.y, -track.half_width(qs.x), track.right_edge(qs.x))) + 1.4)
			cam.global_position = q
			cam.look_at(focus - f * 10.0 + Vector3.UP * (1.2 - slope * 9.0), Vector3.UP)
			cam.fov = 70.0
