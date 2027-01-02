extends Node
## Test de bout en bout avec entrées simulées (clavier + manette) :
##   godot --headless --fixed-fps 60 res://tools/flow_test.tscn
## Avec « -- --piste=whistler » : seulement les vérifications propres à cette piste.
var main: Node
var fails := 0
var seen := {}

func check(ok: bool, what: String) -> void:
	print(("OK    " if ok else "ÉCHEC ") + what)
	if not ok:
		fails += 1

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func key(k: Key, down: bool, loc := KEY_LOCATION_UNSPECIFIED) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.location = loc
	e.pressed = down
	Input.parse_input_event(e)

func btn(b: JoyButton, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device = 0
	e.button_index = b
	e.pressed = down
	Input.parse_input_event(e)

func axis(a: JoyAxis, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = 0
	e.axis = a
	e.axis_value = v
	Input.parse_input_event(e)

func tap(k: Key) -> void:
	key(k, true)
	await frames(3)
	key(k, false)
	await frames(3)

func tapb(b: JoyButton) -> void:
	btn(b, true)
	await frames(3)
	btn(b, false)
	await frames(3)

const NK := 9   # nombre de bolides

## Départs : 2 s d'animation sans à-coup, qui finissent exactement assis et ne changent rien à la course.
func starts(t: Track) -> void:
	for kind in NK:
		var ends := []
		var step := 0.0
		var low := 9.0
		var gap := 0.0
		var ran := false
		for shown in [false, true]:
			var r := Racer.new()
			main.world.add_child(r)
			r.setup(t, 0, kind, false, "")
			r.place_at(CourseQuebec.START_S, 0.0)
			if shown:
				r.ready_start()
				for i in 20:   # décompte
					r.tick(1.0 / 60.0, 0.0)
					r.visual(1.0 / 60.0)
				ran = r._rig.visible and not (r.model.get_node("Rider") as Node3D).visible
			r.locked = false
			r.vel = r.fwd() * 8.0
			var old := []
			for i in 130:
				r.tick(1.0 / 60.0, 0.0)
				if not shown:
					continue
				r.visual(1.0 / 60.0)
				if r.starting():
					var now := []
					for p in [r._rig, r._mate]:
						if p:
							now.append_array([p.cur[0], p.cur[1]] + p.cur[4] + p.cur[5])
							low = minf(low, minf(p.cur[4][5].y, p.cur[5][5].y))
					for j in old.size():
						step = maxf(step, now[j].distance_to(old[j]))
					old = now
			if shown:
				var sit := RiderRig.seated_pose(kind)
				var want: Array = [sit[0], sit[1]] + sit[4] + sit[5]
				for j in want.size():
					gap = maxf(gap, want[j].distance_to(old[j]))
				ran = ran and not r._rig.visible and r._mate == null and (r.model.get_node("Sled") as Node3D).transform.is_equal_approx(Transform3D.IDENTITY)
			ends.append(r.pos)
			r.free()
		check(ran and step < 0.22 and low > 0.13 and gap < 0.03 and ends[0].distance_to(ends[1]) < 0.001, "départ %s : pas max %.2f m par image, pied au plus bas à %.2f m, fin à %.3f m de la pose assise" % [SledModels.NAMES[kind], step, low, gap])

## Chaque bonus caché doit être attrapable par un pilote qui le vise.
func pickups_reachable(t: Track) -> void:
	var kinds := {}
	for q in t.course.pickups:
		kinds[q[0]] = true
		var got := 0
		for k in NK:
			var rc := Race.new()
			rc.silent = true
			rc.set_process(false)
			main.world.add_child(rc)
			var e := []
			for i in 4:
				e.append({kind = (k + i) % NK, input = null})
			rc.setup(t, e, 100 + k)
			_no_avalanche(rc)
			rc.state = "race"
			var r := rc.racers[0]
			for o in rc.racers:
				o.locked = o != r
				rc.drivers[o].hunter = false
			var dr: AiDriver = rc.drivers[r]
			dr.hunter = true
			dr.lane = 0.0
			dr.shortcut = q[0] == "choco" and t.course.ramp_a > 0.0
			for m in rc.obstacles:
				m.up = false
			r.place_at(q[1] - 160.0, 0.0)
			r.vel = r.fwd() * 40.0
			for i in 60 * 7:
				rc.step(1.0 / 60.0)
				if "--v" in OS.get_cmdline_user_args() and r.s > q[1] - 125.0:
					print("K%d %s s-%.0f d %.1f/%.1f y %.1f/%.1f v %.0f gr %s" % [k, q[0], q[1] - r.s, r.d, q[2], r.pos.y + 0.6 - rc.track.center_y(r.s), q[3] + rc.track.height(q[1], q[2]) - rc.track.center_y(q[1]), r.speed(), r.grounded])
				if r.item != "" or r.s > q[1] + 5.0:
					break
			if r.item == q[0] and rc.pickups.size() == 3:
				got += 1
			rc.free()
		check(got * 2 >= NK, "bonus %s attrapable (%d traîneaux sur %d), unique" % [q[0], got, NK])
	check(kinds.size() == 4 and t.course.pickups.size() == 4, "un seul exemplaire de chaque bonus")

## Aucun rebond : après une réception, le traîneau ne doit pas redécoller aussitôt.
func no_bounce(t: Track) -> void:
	for kind in NK:
		for lane in [-4.0, 0.0, 4.0]:
			var r := Racer.new()
			main.world.add_child(r)
			r.setup(t, 0, kind, false, "")
			r.locked = false
			r.place_at(20.0, lane)
			var flights := 0
			var bounces := 0
			var since := 9.0
			var high := 0.0
			var time := 0.0
			var was := true
			while r.s < t.course.finish_s and time < 90.0:
				r.d = clampf(r.d, -6.0, 6.0)
				r.tick(1.0 / 90.0, 0.0)
				time += 1.0 / 90.0
				since += 1.0 / 90.0
				if was and not r.grounded:
					flights += 1
					if since < 0.65 and r.vy > 2.0 and "--v" in OS.get_cmdline_user_args():
						print("REB kind %d lane %.0f s %.0f vy %.1f since %.2f v %.0f" % [kind, lane, r.s, r.vy, since, r.speed()])
					if since < 0.65 and r.vy > 2.0:
						bounces += 1
				if not was and r.grounded:
					since = 0.0
				elif since < 0.65:
					high = maxf(high, r.pos.y - t.height(r.s, r.d))
				was = r.grounded
			check(bounces == 0 and high < 0.3 and flights > 0 and time < 90.0, "sans rebond : traîneau %d voie %+.0f, %d vols, %d rebonds, écart max %.2f m, %.1f s" % [kind, lane, flights, bounces, high, time])
			r.free()

## Vols : sans bouton, la vitesse décide ; le bouton A n'ajoute qu'un peu ; les parois lancent aussi.
func flights(t: Track) -> void:
	for z in [["tremplin du plongeon 3", 606.0, 0.0], ["tremplin du plongeon 4", 1516.0, 0.0], ["chute Montmorency", CourseQuebec.FALL_A - 36.0, 0.0]]:
		var res := []
		for c in [[30.0, false], [42.0, false], [56.0, false], [56.0, true]]:
			var r := Racer.new()
			main.world.add_child(r)
			r.setup(t, 0, 0, false, "")
			r.locked = false
			r.place_at(z[1], z[2])
			r.vel = r.fwd() * c[0]
			var air := 0.0
			var top := 0.0
			while r.s < z[1] + 150.0 and r._t < 12.0:
				if c[1]:
					r.press_jump()
				if r.air_time == 0.0 and top == 0.0:   # vitesse imposée jusqu'à l'envol
					r.vel = r.vel.normalized() * c[0]
				r.tick(1.0 / 90.0, 0.0)
				if not r.grounded:
					air = maxf(air, r.air_time)
					top = maxf(top, r.pos.y - t.height(r.s, r.d))
				elif air > 0.3:
					break
			res.append([air, top])
			r.free()
		check(res[2][0] > 0.75 and res[2][0] < 1.9 and res[0][1] < res[2][1] * 0.75 and res[3][1] > res[2][1] + 0.3, "vol %s : 108 km/h %.1f s/%.1f m, 151 km/h %.1f s/%.1f m, 202 km/h %.1f s/%.1f m, avec A %.1f s/%.1f m" % [z[0], res[0][0], res[0][1], res[1][0], res[1][1], res[2][0], res[2][1], res[3][0], res[3][1]])
	# crête hors tremplin : petit saut sans A, vrai saut avec A
	var hop := []
	for a in [false, true]:
		var r := Racer.new()
		main.world.add_child(r)
		r.setup(t, 0, 0, false, "")
		r.locked = false
		r.place_at(236.0, 6.0)
		r.vel = r.fwd() * 50.0
		var air := 0.0
		var top := 0.0
		while r.s < 330.0 and r._t < 6.0:
			if a:
				r.press_jump()
			r.tick(1.0 / 90.0, 0.0)
			if not r.grounded:
				air = maxf(air, r.air_time)
				top = maxf(top, r.pos.y - t.height(r.s, r.d))
		hop.append([air, top])
		r.free()
	check(hop[0][0] < 0.6 and hop[0][1] < 1.2 and hop[1][0] > 0.8 and hop[1][1] > hop[0][1] * 2.5, "saut de crête hors tremplin : sans A %.1f s/%.1f m, avec A %.1f s/%.1f m" % [hop[0][0], hop[0][1], hop[1][0], hop[1][1]])
	for z in [[352.0, 465.0, 1.0], [150.0, 245.0, -1.0], [735.0, 845.0, -1.0], [1975.0, 2100.0, 1.0]]:
		var ok := 0
		var txt := ""
		for kind in NK:
			var r := Racer.new()
			main.world.add_child(r)
			r.setup(t, 0, kind, false, "")
			r.locked = false
			r.place_at(z[0] + 18.0, 0.0)
			r.vel = r.fwd() * 48.0
			var air := 0.0
			var top := 0.0
			var pipe := false
			while r.s < z[1] + 60.0 and r._t < 12.0:
				r.in_steer = z[2] if not pipe else 0.0
				r.press_jump()
				r.tick(1.0 / 90.0, 0.0)
				if r._pipe != 0.0:
					pipe = true
				if pipe and not r.grounded and r._pipe != 0.0:
					air = maxf(air, r.air_time)
					top = maxf(top, r.pos.y - t.height(r.s, r.d))
			ok += int(pipe and air > 0.4 and r.speed() > 25.0)
			txt += " %.1f s/%.1f m" % [air, top]
			r.free()
		check(ok == NK, "quarter-pipe à %d m :%s" % [z[0], txt])

## Drift : même stick à fond, pas de mur intérieur ni de gros ralentissement ; vraie poussée au relâchement.
func drifts(t: Track) -> void:
	for kind in NK:
		var worst := 999.0
		var gain := 999.0
		var walls := [0]
		for z in [160.0, 360.0, 750.0]:
			for stick in [0.0, 0.5, 1.0]:
				var r := Racer.new()
				main.world.add_child(r)
				r.setup(t, 0, kind, false, "")
				r.locked = false
				var dir := -signf(t.curv_at(z + 30.0))
				r.place_at(z, -dir * 4.0)
				r.vel = r.fwd() * 42.0
				r.event.connect(func(k, _r, _x): walls[0] += 1 if k == "wall" else 0)
				while r._t < 1.0:
					r.in_drift_axis = dir
					r.in_steer = dir * stick
					r.tick(1.0 / 90.0, 0.0)
				var v := r.speed() * 3.6
				worst = minf(worst, v)
				r.in_drift_axis = 0.0
				var top := 0.0
				while r._t < 2.0:
					r.in_steer = clampf(-r.d * 0.3, -1.0, 1.0)
					r.tick(1.0 / 90.0, 0.0)
					top = maxf(top, r.speed() * 3.6)
				gain = minf(gain, top - v)
				r.free()
		check(walls[0] == 0 and worst > 138.0 and gain > 25.0, "drift %s : entrée 151 km/h, au pire %.0f pendant, au moins +%.0f après le boost, %d mur" % [SledModels.NAMES[kind], worst, gain, walls[0]])

## Drift : bien en travers à l'écran, sans saut, et un virage à peine plus précis (spec drift-et-reprise).
func drift_feel(t: Track) -> void:
	const SLOWEST := [191, 166, 157, 152, 159, 167, 160, 163, 157]   # km/h, avant la spec, mêmes essais que drifts()
	for kind in NK:
		var least := 9.0
		var jump := 0.0
		var ratio := [9.0, 0.0]
		var worst := 999.0
		for z in [160.0, 360.0, 750.0]:
			for stick in [0.0, 0.5, 1.0]:
				var dir := -signf(t.curv_at(z + 30.0))
				var r := _alone(t, kind, z, -dir * 4.0)
				var y: float = r.model.rotation.y - r._sauc
				while r._t < 1.0:
					r.in_drift_axis = dir
					r.in_steer = dir * stick
					r.tick(1.0 / 60.0, 0.0)
					r.visual(1.0 / 60.0)
					var now: float = r.model.rotation.y - r._sauc
					jump = maxf(jump, absf(now - y))
					y = now
					if r._t > 0.5:
						least = minf(least, -now * dir)
				worst = minf(worst, r.speed() * 3.6)
				r.free()
		# cap seul : même départ avec et sans drift, l'écart ne vient que de la commande
		for stick in [0.0, 0.5, 1.0]:
			var turned := []
			for on in [true, false]:
				var r := _alone(t, kind, 160.0, 0.0)
				r.steer_smooth = stick if on else 0.0
				r.in_drift_axis = 1.0 if on else 0.0
				r.in_steer = stick if on else 0.11   # au-delà de 0,1 : pas de redressement automatique
				var h := r.heading
				r.tick(0.001, 0.0)
				turned.append(wrapf(r.heading - h, -PI, PI) + (0.0 if on else r.steer_smooth * r.stats.turn * 0.001))
				r.free()
			var q: float = (turned[1] - turned[0]) / 0.001 / (Racer.STATS[kind].turn * (0.62 + 0.50 * stick))
			ratio = [minf(ratio[0], q), maxf(ratio[1], q)]
		check(least > deg_to_rad(34.0) and jump < 0.2, "drift %s : au moins %.0f° en travers, au pire %.0f° par image" % [SledModels.NAMES[kind], rad_to_deg(least), rad_to_deg(jump)])
		check(ratio[0] > 1.03 and ratio[1] < 1.08 and worst > SLOWEST[kind] - 2.0, "drift %s : virage de %+.1f à %+.1f %%, au pire %.0f km/h (avant : %d)" % [SledModels.NAMES[kind], ratio[0] * 100.0 - 100.0, ratio[1] * 100.0 - 100.0, worst, SLOWEST[kind]])

func _alone(t: Track, kind: int, at: float, side: float) -> Racer:
	var r := Racer.new()
	main.world.add_child(r)
	r.setup(t, 0, kind, false, "")
	r.locked = false
	r._start_t = RiderRig.START
	r.place_at(at, side)
	r.vel = r.fwd() * 42.0
	return r

## Après un choc : un tour si le choc est gros, puis des drifts alternés de plus en plus petits.
func recoveries(t: Track) -> void:
	for kind in NK:
		for what in ["gros choc", "petit choc", "bousculade", "mur"]:
			var r := _alone(t, kind, 160.0, 0.0)
			var walls := [0]
			r.event.connect(func(k, _r, _x): walls[0] += 1 if k == "wall" else 0)
			match what:
				"gros choc": r.hit(0.8)
				"petit choc": r.hit(0.35)
				"bousculade": r.shove(t.right(r.s) * 12.0, 1.0)
				"mur":
					r.place_at(160.0, t.right_edge(160.0) - Racer.RADIUS)
					r.vel = r.fwd() * 40.0 + t.right(r.s) * 24.0
					r.tick(1.0 / 60.0, 0.0)
			walls[0] = 0
			var ctl := r.control()
			var low := ctl
			var peaks: Array[float] = []
			var top := 0.0
			var jump := 0.0
			var bond := 0.0
			var zig := 0.0
			var far := 0.0
			var y := r.sway_yaw()
			var dizzy := 0.0
			while r.sway_t > 0.0 and r._t < 3.0:
				zig += -r._zigzag().dot(t.right(r.s)) / 60.0
				far = maxf(far, absf(zig))
				r.tick(1.0 / 60.0, 0.0)
				r.visual(1.0 / 60.0)
				var w := r.sway_drift()
				if w != 0.0 and (peaks.is_empty() or signf(w) != signf(peaks[-1])):
					peaks.append(w)
				elif w != 0.0 and absf(w) > absf(peaks[-1]):
					peaks[-1] = w
				var now := r.sway_yaw()
				var move := wrapf(now - y, -PI, PI)
				dizzy += move
				jump = maxf(jump, absf(move))
				top = maxf(top, absf(dizzy))
				y = now
				bond = maxf(bond, absf(r.control() - ctl))
				if r.control() < ctl - 0.001:
					bond = 1.0
				ctl = r.control()
			var fades := true
			for i in range(1, peaks.size()):
				fades = fades and absf(peaks[i]) < absf(peaks[i - 1])
			var turns := roundi(absf(dizzy) / TAU)
			var big: bool = what == "gros choc"
			var ok := turns == int(big) and (peaks.size() == 3 if big else peaks.size() == 2) and fades and absf(peaks[0]) > deg_to_rad(45.0) and (big or top < PI)
			check(ok, "%s, %s : %d tour, drifts %s" % [what, SledModels.NAMES[kind], turns, peaks.map(func(p): return "%.0f°" % rad_to_deg(p))])
			check(low < 0.3 and ctl == 1.0 and bond < 0.05 and r._t >= 0.95 and r._t <= 1.63 and jump < 0.35 and far > 0.05 and far < 1.0 and walls[0] == 0, "%s, %s : contrôle de %.0f à 100 %% en %.2f s, zigzag %.2f m, %d mur" % [what, SledModels.NAMES[kind], low * 100.0, r._t, far, walls[0]])
			r.free()
	# deux bousculades de suite ne prolongent pas la reprise ; un gros choc en pleine reprise ne fait pas sauter l'image
	var r := _alone(t, 0, 160.0, 0.0)
	r.shove(t.right(r.s) * 5.0, 1.0)
	var before := r.sway_t
	r.tick(0.1, 0.0)
	r.shove(t.right(r.s) * 5.0, 1.0)
	check(r.sway_t < before, "bousculé pendant la reprise : elle ne repart pas de zéro")
	r.visual(1.0 / 60.0)
	var y0 := r.model.rotation.y
	r.hit(1.0)
	r.visual(1.0 / 60.0)
	check(absf(wrapf(r.model.rotation.y - y0, -PI, PI)) < 0.35, "choc pendant la reprise : pas de saut à l'écran")
	r.free()

## Arrivée : la culbute avance sans à-coup, ne traverse pas la neige et finit assise à côté du traîneau.
func finales(t: Track) -> void:
	for kind in NK:
		var r := Racer.new()
		main.world.add_child(r)
		r.setup(t, kind % 4, kind, false, "")
		r.locked = false
		r.place = 1 + kind % 2
		r.place_at(t.length - 13.0, kind % 4 - 1.5)
		r.vel = r.fwd() * 9.0
		r.visual(1.0 / 60.0)
		var splats := [0]
		r.event.connect(func(k, _r, _x): splats[0] += 1 if k == "splat" else 0)
		r.crash_finale()
		var old := r._rig.global_transform
		var jump := 0.0
		var spin := 0.0
		var low := 9.0
		for i in 200:
			r.visual(1.0 / 60.0)
			var now := r._rig.global_transform
			jump = maxf(jump, now.origin.distance_to(old.origin))
			spin = maxf(spin, old.basis.get_rotation_quaternion().angle_to(now.basis.get_rotation_quaternion()))
			low = minf(low, now.origin.y - r._floor_at(now.origin))
			old = now
		var sled := r.model.get_node("Sled") as Node3D
		var apart := sled.global_position.distance_to(old.origin)
		check(splats[0] == 3 and jump < 0.22 and spin < 0.45 and low > 0.35 and old.basis.y.y > 0.98 and apart > 2.4, "arrivée %s : %d rebonds, pas max %.2f m / %.0f° par image, assis à %.1f m du traîneau" % [SledModels.NAMES[kind], splats[0], jump, rad_to_deg(spin), apart])
		r.free()

## Soucoupe : pivote et passe parfois à reculons, sans changer la trajectoire.
func saucer(t: Track) -> void:
	var back := []
	var gap := 0.0
	for sd in 4:   # les tours sont tirés au sort : quatre tirages fixes
		var ends := []
		var sum := 0.0
		for shown in [false, true]:
			var r := Racer.new()
			main.world.add_child(r)
			r.setup(t, 0, 1, false, "")
			r._sauc_rng.seed = 40 + sd
			r.locked = false
			r.place_at(400.0, 0.0)
			r.vel = r.fwd() * 35.0
			while r._t < 14.0 and r.s < CourseQuebec.FINISH_S - 20.0:
				r.in_steer = clampf(-r.d * 0.3, -1.0, 1.0)
				r.tick(1.0 / 60.0, 0.0)
				if shown:
					r.visual(1.0 / 60.0)
					sum += 1.0 / 60.0 if cos(r._sauc) < -0.7 else 0.0
			ends.append(r.pos)
			r.free()
		back.append(snappedf(sum, 0.1))
		gap = maxf(gap, ends[0].distance_to(ends[1]))
	var avg: float = back.reduce(func(a, b): return a + b) / back.size()
	check(avg > 1.0 and back.max() < 9.0 and gap < 0.01, "soucoupe : %s s à reculons sur 14 s (moyenne %.1f), même trajectoire" % [str(back), avg])

## Glissade : quatre couloirs vraiment fermés, même en poussant de toutes ses forces vers le voisin.
func lanes(t: Track) -> void:
	var rc := Race.new()
	rc.silent = true
	rc.set_process(false)
	main.world.add_child(rc)
	var e := []
	for k in [2, 1, 3, 6]:
		e.append({kind = k, input = null})
	rc.setup(t, e, 4)
	for i in 4:
		var r := rc.racers[i]
		r.locked = false
		r.place_at(CourseQuebec.LANE_A - 6.0, t.lane_center(i))
		r.vel = r.fwd() * 45.0
	var kept := true
	var near := 99.0
	while rc.racers[0].s < CourseQuebec.LANE_B - 1.0 and rc.racers[0]._t < 10.0:
		for i in 4:
			var r := rc.racers[i]
			r.in_steer = 1.0 if i < 2 else -1.0
			r.tick(1.0 / 90.0, 0.0)
			kept = kept and (not t.in_lanes(r.s) or absf(r.d - t.lane_center(i)) <= Track.LANE_W * 0.5 + 0.01)
		rc._collide()
		near = minf(near, rc.racers[2].d - rc.racers[1].d)
	var free := 0
	for i in 40:
		for r in rc.racers:
			r.tick(1.0 / 90.0, 0.0)
	for r in rc.racers:
		free += int(r.lane == -1)
	check(kept and rc.bumps == 0 and free == 4, "glissade : chacun reste dans son couloir (%.1f m entre voisins au plus près), %d bousculade, %d libérés en bas" % [near, rc.bumps, free])
	rc.free()

## Rythme : le faux plat et le Petit-Champlain ralentissent nettement, sans jamais arrêter la course.
func pace(t: Track) -> void:
	var fast := []
	var slow := []
	var low := 999.0
	for kind in NK:
		var r := Racer.new()
		main.world.add_child(r)
		r.setup(t, 0, kind, false, "")
		r.locked = false
		r.place_at(CourseQuebec.LANE_A, 0.8)
		r.vel = r.fwd() * 60.0
		while r.s < CourseQuebec.VILLAGE_B and r._t < 40.0:
			var w := t.half_width(r.s) - 2.5   # comme un bon pilote : loin des bandes
			r.in_steer = clampf((clampf(t.balance_d(r.s, r.speed()), -w, w) - r.d) * 0.3, -1.0, 1.0)
			r.tick(1.0 / 90.0, 0.0)
			if r.s < CourseQuebec.SLIDE_B:
				fast.append(r.speed() * 3.6)
			elif r.s > CourseQuebec.CHATEAU_S:
				slow.append(r.speed() * 3.6)
				low = minf(low, r.speed() * 3.6)
		r.free()
	var a: float = fast.reduce(func(x, y): return x + y) / fast.size()
	var b: float = slow.reduce(func(x, y): return x + y) / slow.size()
	check(b < a * 0.75 and low > 90.0, "rythme : %.0f km/h dans la glissade, %.0f km/h du Château au Petit-Champlain (jamais sous %.0f)" % [a, b, low])

## Bousculade : le léger est projeté, dévié pendant un moment, puis il repart.
func shoves(t: Track) -> void:
	var rc := Race.new()
	rc.silent = true
	rc.set_process(false)
	main.world.add_child(rc)
	var e := []
	for k in [2, 1]:
		e.append({kind = k, input = null})
	rc.setup(t, e, 4)
	var heavy: Racer = rc.racers[0]
	var light: Racer = rc.racers[1]
	for r in rc.racers:
		r.locked = false
	heavy.place_at(500.0, -2.0)
	light.place_at(500.0, 0.6)
	light.vel = light.fwd() * 40.0
	heavy.vel = heavy.fwd() * 40.0 + t.right(500.0) * 7.0
	var hit := 0.0
	var far := 0.0
	var tm := 0.0
	while tm < 1.5:
		rc._collide()
		for r in rc.racers:
			r.tick(1.0 / 90.0, 0.0)
		if light.bump_t > 0.0:
			hit += 1.0 / 90.0
		far = maxf(far, light.d - 0.6)
		tm += 1.0 / 90.0
	check(rc.bumps > 0 and hit > 0.5 and far > 3.0 and light.speed() > 25.0 and absf(heavy.d + 2.0) < 6.0, "bousculade Traîne contre Soucoupe : projetée de %.1f m, déséquilibrée %.1f s, repart à %.0f km/h" % [far, hit, light.speed() * 3.6])
	rc.free()

## Figures : réussie si on relâche à temps, chute si on s'entête, et rien au ras du sol.
func tricks(t: Track) -> void:
	for kind in NK:
		var res := []
		for greedy in [false, true]:
			var r := Racer.new()
			main.world.add_child(r)
			r.setup(t, 0, kind, false, "")
			r.locked = false
			r.place_at(CourseQuebec.FALL_A - 36.0, 0.0)
			r.vel = r.fwd() * 50.0
			var fell := [false]
			r.event.connect(func(k, _r, _x): fell[0] = fell[0] or k == "wipeout")
			var boosted := false
			while r.s < CourseQuebec.FALL_A + 150.0 and r._t < 8.0:
				r.in_trick = not r.grounded and (greedy or r._trick_t < 0.45)
				r.tick(1.0 / 90.0, 0.0)
				r.visual(1.0 / 90.0)
				if greedy and r.grounded and r._t > 0.8 and fell[0]:
					break
				boosted = boosted or r.surge_t > 0.0
			res.append([r.style, fell[0], boosted])
			r.free()
		var flip: bool = SledModels.TURN[kind] > 0.0
		check(res[0][0] > 0 and not res[0][1] and res[0][2] and (res[1][1] or flip) and res[1][2] == not res[1][1], "figure %s : relâchée à temps +%d, entêtée %s" % [SledModels.TRICKS[kind], res[0][0], "chute" if res[1][1] else "tour bouclé par chance (+%d)" % res[1][0]])

## Boost de réussite : ×1,4 pendant 1 s après une figure réussie ou en touchant la glace bleue, puis retour à la vitesse d'avant.
func surges(t: Track) -> void:
	# courbe : comparée à un jumeau parti du même endroit, sans boost ; pente régulière, car le boosté prend 25 m d'avance
	var runs := []
	for n in [0, 1, 2]:   # sans boost, un déclenchement, un second 0,5 s plus tard
		var r := _alone(t, 0, 2000.0, 0.0)
		var v := []
		if n > 0:
			r.surge()
		for i in 180:
			if n == 2 and i == 45:
				r.surge()
			r.tick(1.0 / 90.0, 0.0)
			v.append(r.speed())
		runs.append(v)
		r.free()
	var hold := [9.0, 0.0]
	var jump := 0.0
	for i in 180:
		var x: float = runs[1][i] / runs[0][i]
		if i >= 18 and i < 63:
			hold = [minf(hold[0], x), maxf(hold[1], x)]
		if i > 0:
			jump = maxf(jump, absf(runs[1][i] - runs[1][i - 1]))
	check(hold[0] > Racer.SURGE * 0.95 and hold[1] < Racer.SURGE * 1.05, "boost : vitesse tenue entre x%.2f et x%.2f" % hold)
	check(absf(runs[1][92] / runs[0][92] - 1.0) < 0.05 and absf(runs[1][179] / runs[0][179] - 1.0) < 0.05, "boost : 1 s plus tard, vitesse d'avant (x%.2f)" % (runs[1][92] / runs[0][92]))
	check(jump < 2.5, "boost : la vitesse monte et descend sans à-coup (%.1f m/s d'une image à l'autre)" % jump)
	var most := 0.0
	for i in 180:
		most = maxf(most, runs[2][i] / runs[0][i])
	check(most < Racer.SURGE * 1.05 and runs[2][110] / runs[0][110] > 1.3 and absf(runs[2][140] / runs[0][140] - 1.0) < 0.05, "boost : un second relance la seconde sans se cumuler (x%.2f au plus)" % most)
	# un choc l'arrête : obstacle, objet ou mur percuté fort
	var after := []
	for on in [false, true]:
		var r := _alone(t, 0, 2000.0, 0.0)
		if on:
			r.surge()
		for i in 30:
			r.tick(1.0 / 90.0, 0.0)
		r.hit(1.0)
		after.append(r.speed())
		check(r.surge_t == 0.0, "boost : plus rien après un choc")
		r.free()
	check(absf(after[1] / after[0] - 1.0) < 0.05, "boost : un choc coûte autant avec que sans (%.0f et %.0f m/s)" % [after[1], after[0]])
	var w := _alone(t, 0, CourseQuebec.START_S + 60.0, 0.0)   # muret droit : ailleurs, la paroi relevée se glisse sans choc
	w.surge()
	for i in 90:
		if w.sway_t > 0.0:
			break
		w.vel = w.fwd() * 40.0 + t.right(w.s) * 25.0
		w.tick(1.0 / 90.0, 0.0)
	check(w.sway_t > 0.0 and w.surge_t == 0.0, "boost : un mur percuté fort l'arrête")
	w.free()
	# déclencheurs : la glace, partout où il y en a
	for q in t.course.ice:
		var r := _alone(t, 0, q[0] - 3.0, q[2])
		var got := false
		while r.s < q[1] and r._t < 3.0:
			r.tick(1.0 / 90.0, 0.0)
			got = got or r.surge_t > 0.0
		check(got, "boost : déclenché par la glace à %d m" % q[0])
		r.free()

## Can can : jambes parallèles, tendues des deux côtés tour à tour, sans traverser la luge, mains sur les patins.
func can_can() -> void:
	var rig := RiderRig.new()
	main.world.add_child(rig)
	rig.setup(8, Color.RED)
	var reach := [0.0, 0.0]   # à droite, à gauche
	var apart := 0.0
	var low := 9.0
	var kicks := 0
	var last := 0
	for i in 120:
		var t := i / 60.0
		rig.apply(1.0, t)
		var a: Vector3 = rig.cur[4][5]
		var b: Vector3 = rig.cur[5][5]
		reach[0] = maxf(reach[0], minf(a.x, b.x))
		reach[1] = maxf(reach[1], -maxf(a.x, b.x))
		var out := absf(SledModels.can_can(t)) > 0.9
		if out:
			apart = maxf(apart, (a - rig.cur[4][4]).angle_to(b - rig.cur[5][4]))
			if int(signf(a.x)) != last:
				last = int(signf(a.x))
				kicks += 1
		var inv: Transform3D = SledModels.trick(8, 1.0, t, 0.0).sled.affine_inverse()
		for q in [a, b, rig.cur[4][4], rig.cur[5][4]]:
			var v: Vector3 = inv * q
			if absf(v.x) < 0.30 and absf(v.z) < 0.85:
				low = minf(low, v.y)
	rig.free()
	check(reach[0] > 0.75 and reach[1] > 0.75 and rad_to_deg(apart) < 8.0 and low > 0.40 and kicks >= 4, "figure CAN CAN : %d lancers en 2 s, pieds à %.2f m à droite et %.2f m à gauche, jambes à %.0f° l'une de l'autre, au moins %.2f m au-dessus de la luge" % [kicks, reach[0], reach[1], rad_to_deg(apart), low])

## Chaque traîneau doit dominer nettement son domaine, à conditions identiques.
func strengths(t: Track) -> void:
	# [nom, champion, s0, s1, voie, vitesse d'entrée m/s, écart exigé sur le 2e]
	for z in [["virage de la Citadelle", 0, 352.0, 465.0, 5.0, 45.0, 6.0], ["départ", 1, 14.0, 55.0, 0.0, 0.0, 6.0],
			["poudreuse", 2, CourseQuebec.TUNNEL_A, CourseQuebec.TUNNEL_B - 2.0, -6.8, 40.0, 6.0], ["chute Montmorency", 3, CourseQuebec.FALL_A + 1.0, CourseQuebec.FALL_A + 94.0, 0.0, 45.0, 20.0]]:
		var v := []
		for kind in NK:
			var r := Racer.new()
			main.world.add_child(r)
			r.setup(t, 0, kind, false, "")
			r.locked = false
			r.place_at(z[2], z[4])
			r.vel = r.fwd() * z[5]
			t.ice_on = false
			var n := 0
			while r.s < z[3] and n < 2000:
				n += 1
				r.tick(1.0 / 90.0, 0.0)
				if r.s >= z[3] - 0.5 or n == 2000:
					break
			t.ice_on = true
			v.append(r.speed() * 3.6)
			r.free()
		var second := 0.0
		for i in NK:
			if i != z[1]:
				second = maxf(second, v[i])
		check(v[z[1]] > second + z[6], "atout %s : %s km/h à la sortie" % [z[0], " / ".join(v.map(func(x): return str(roundi(x))))])

## La glace doit toujours accélérer, y compris dans le dernier droit après le plongeon final.
func ice_boosts(t: Track) -> void:
	for q in t.course.ice:
		var res := []
		for on in [true, false]:
			var r := Racer.new()
			main.world.add_child(r)
			r.setup(t, 0, 1, false, "")
			r.locked = false
			r.place_at(q[0] - 1.0, q[2])
			r.vel = r.fwd() * 50.0
			while r.s < q[1]:
				t.ice_on = on
				r.tick(1.0 / 90.0, 0.0)
				t.ice_on = true
			res.append(r.speed())
			r.free()
		check(res[0] > 51.5 and res[0] > res[1] + 3.0, "glace à %d m : 180 -> %d km/h (sans glace %d)" % [q[0], res[0] * 3.6, res[1] * 3.6])

# ------------------------------------------------------------ choix de la piste et nouvelles pistes

func _no_avalanche(rc: Race) -> void:
	if rc.avalanche:
		rc.avalanche.free()
		rc.avalanche = null

func _race(t: Track, kinds: Array, sd := 4) -> Race:
	var rc := Race.new()
	rc.silent = true
	rc.set_process(false)
	main.world.add_child(rc)
	rc.setup(t, kinds.map(func(k): return {kind = k, input = null}), sd)
	return rc

## Tracé : la piste ne repasse jamais sur elle-même, et ses repères sont dans l'ordre.
func shape(t: Track) -> void:
	var near := INF
	for i in range(0, int(t.length), 6):
		for j in range(i + 130, int(t.length), 6):
			var gap := Vector2(t.cx[i] - t.cx[j], t.cz[i] - t.cz[j]).length() - t.half_width(i) - t.half_width(j)
			near = minf(near, gap)
	check(near > 10.0, "tracé : au moins %.0f m entre deux passages" % near)
	var c := t.course
	check(c.start_s < c.finish_s and c.finish_s + 60.0 < t.length and t.center_y(c.start_s) - t.center_y(c.finish_s) > 300.0, "tracé : départ %.0f, arrivée %.0f sur %.0f m, dénivelé %.0f m" % [c.start_s, c.finish_s, t.length, t.center_y(c.start_s) - t.center_y(c.finish_s)])
	var inside := true
	for o in c.obstacles:
		inside = inside and Race.OBSTACLES.has(o[2]) and absf(o[1]) < t.half_width(o[0]) and o[0] > c.start_s + 100.0 and o[0] < c.finish_s
	check(inside, "tracé : %d obstacles, tous sur la piste et loin du départ" % c.obstacles.size())
	check(ResourceLoader.exists("res://assets/pistes/%s.jpg" % c.id) and c.notes.size() == 3 and c.blurb != "" and c.stars >= 1 and c.stars <= 5, "écran de choix : vignette, description, 3 points forts, %d étoile(s)" % c.stars)

## Montréal : au faux plat, chacun s'essouffle, repart une seule fois en poussant, puis plonge vers le stade.
func push(t: Track) -> void:
	var c := t.course
	for kind in NK:
		var r := Racer.new()
		main.world.add_child(r)
		r.setup(t, 0, kind, false, "")
		r.locked = false
		r.place_at(c.push_a - 120.0, 0.0)
		r.vel = r.fwd() * 38.0
		var pushes := [0]
		r.event.connect(func(k, _r, _x): pushes[0] += 1 if k == "push" else 0)
		var before := 0.0
		var low := 999.0
		var afoot := false
		var top := 0.0
		while r.s < c.finish_s and r._t < 60.0:
			r.in_steer = clampf(-r.d * 0.3, -1.0, 1.0)
			r.tick(1.0 / 90.0, 0.0)
			if r.s < c.push_a:
				before = r.speed()
			elif r.s < c.push_b + 20.0:
				low = minf(low, r.speed())
				afoot = afoot or r.starting()
			else:
				top = maxf(top, r.speed())
		check(pushes[0] == 1 and afoot and low < before * 0.6 and low > 4.0 and top > 45.0 and r.s >= c.finish_s, "faux plat %s : %.0f -> %.0f km/h, %d poussée, puis %.0f km/h dans le plongeon" % [SledModels.NAMES[kind], before * 3.6, low * 3.6, pushes[0], top * 3.6])
		r.free()

## Charlevoix : large partout ; les skieurs s'écartent sans rien changer à la course.
func skiers(t: Track) -> void:
	var lo := 99.0
	for s in range(0, int(t.course.finish_s), 5):
		lo = minf(lo, t.half_width(s) * 2.0)
	check(lo >= 20.0, "piste large : jamais moins de %.0f m" % lo)
	var decor: Array = main.sets[main.piste].root.find_children("*", "", true, false).filter(func(n): return n is Props.Skiers)
	check(not decor.is_empty(), "%d groupe(s) de skieurs" % decor.size())
	var times := []
	for shown in [false, true]:
		var rc := _race(t, [0, 3, 5, 8])
		var n := 0
		while rc.state != "over" and n < 60 * 70:
			rc.step(1.0 / 60.0)
			n += 1
			if shown:
				for d in decor:
					d._process(1.0 / 60.0)
		times.append(rc.racers.map(func(r): return r.finish_time))
		rc.free()
	check(times[0] == times[1] and times[0].min() > 30.0, "skieurs : décor seulement, mêmes temps avec ou sans eux (%s)" % str(times[0].map(func(x): return snappedf(x, 0.01))))
	var aside := 0   # un skieur sur la trajectoire d'un traîneau lui laisse la place
	var tries := 0
	for g in decor:
		for q in g.base:
			var r := Racer.new()
			main.world.add_child(r)
			r.setup(t, 0, 0, false, "")
			var d0: float = t.half_width(q[0]) * q[1] * q[2]
			r.place_at(q[0], d0)
			q[6] = 0.0
			for i in 40:
				r.s = q[0]
				g._process(1.0 / 60.0)
			aside += int(absf(q[6]) > 2.0)
			tries += 1
			r.free()
	check(aside == tries and tries > 0, "skieurs : %d sur %d s'écartent devant un traîneau" % [aside, tries])

## Tremblant : trois lignes de sauts, et des boîtes qui récompensent celui qui les glisse d'un bout à l'autre.
func park(t: Track) -> void:
	var rows := {}
	for q in t.course.kickers:
		if q[0] > CourseTremblant.PARK_A and q[1] < CourseTremblant.PARK_B:
			rows[signf(roundf((q[3] + q[4]) * 0.5 / 3.0))] = true
	check(rows.size() == 3, "snowpark : des modules à gauche, au centre et à droite")
	for q in t.course.kickers:
		if q.size() < 6 or q[5] != "box":
			continue
		var res := []
		for on in [true, false]:
			var r := Racer.new()
			main.world.add_child(r)
			r.setup(t, 0, 0, false, "")
			r.locked = false
			var d: float = (q[3] + q[4]) * 0.5 if on else q[4] + 1.6
			r.place_at(q[0] - 12.0, d)
			r.vel = r.fwd() * 30.0
			var ev := [0]
			r.event.connect(func(k, _r, _x): ev[0] += 1 if k == "box" else 0)
			var boost := false
			while r.s < q[1] + 20.0 and r._t < 6.0:
				r.in_steer = clampf((d - r.d) * 0.4, -1.0, 1.0)
				r.tick(1.0 / 90.0, 0.0)
				boost = boost or r.boost_t > 0.0
			res.append([ev[0], r.style, boost])
			r.free()
		check(res[0][0] == 1 and res[0][1] >= 60 and res[0][2] and res[1][0] == 0, "boîte à %d m (d %.0f) : +%d de style et un élan ; rien à côté" % [q[0], (q[3] + q[4]) * 0.5, res[0][1]])

## Whistler : bol très large, couloir étroit, falaises, obstacles pleins ou cassants, sillons.
func alpine(t: Track) -> void:
	var lo := 99.0
	var hi := 0.0
	for s in range(100, int(t.course.finish_s), 5):
		lo = minf(lo, t.half_width(s))
		hi = maxf(hi, t.half_width(s))
	check(hi >= lo * 3.0 and t.course.obstacles.size() >= 30, "alpin : de %.0f à %.0f m de large, %d obstacles" % [lo * 2.0, hi * 2.0, t.course.obstacles.size()])
	var bad := 0
	for o in t.course.obstacles:   # foncer droit dessus : ça coûte cher, mais on n'y reste jamais coincé
		var rc := _race(t, [0])
		_no_avalanche(rc)
		var r: Racer = rc.racers[0]
		r.locked = false
		rc.drivers[r].passive = true
		r.place_at(o[0] - 14.0, o[1])
		r.vel = r.fwd() * 32.0
		var hit := [false]
		r.event.connect(func(k, _r, _x): hit[0] = hit[0] or k == "hit")
		for i in 60 * 5:
			rc._items(1.0 / 60.0)
			r.tick(1.0 / 60.0, 0.0)
		if r.s < o[0] + 25.0:
			bad += 1
			print("   coincé : obstacle %s à %d m, arrêté à %.0f m" % [o[2], o[0], r.s])
		rc.free()
	check(bad == 0, "obstacles : aucun ne bloque un traîneau (%d essayés)" % t.course.obstacles.size())

## Hors-piste : poudreuse vierge partout, terrain large et ondulé, îlots de roc à contourner.
func wild(t: Track) -> void:
	var c := t.course
	var groomed := 0
	for s in range(40, int(c.wild_b) - 20, 5):
		for x in [-0.9, -0.5, 0.0, 0.5, 0.9]:
			if t.powder(s, x * t.half_width(s)) < 0.99 or t.ice(s, x * t.half_width(s)) > 0.0:
				groomed += 1
	check(c.wild_b > 1900.0 and c.trails and groomed == 0, "hors-piste : poudreuse sans trace damée ni glace jusqu'à %.0f m (%d points damés)" % [c.wild_b, groomed])
	var built: int = c.kickers.filter(func(q): return Track.genre(q) != "drop").size()
	check(built == 0, "hors-piste : aucun module ni tremplin construit (%d)" % built)
	for z in [["bol", 180, 740], ["glacier", 1270, 1560]]:
		var narrow := 99.0
		var bumps := 0.0
		for s in range(z[1], z[2], 5):
			narrow = minf(narrow, t.half_width(s) * 2.0)
			var lo := 99.0
			var hi := -99.0
			for x in range(-6, 7):   # relief en travers de la pente, au milieu, loin des bords relevés
				var y := t.course.relief(t, s, x * 2.0)
				lo = minf(lo, y)
				hi = maxf(hi, y)
			bumps = maxf(bumps, hi - lo)
		check(narrow >= 58.0 and bumps > 2.0, "%s : au moins %.0f m de large, relief jusqu'à %.1f m" % [z[0], narrow, bumps])
	var isles := 0
	for o in c.obstacles:
		if o[2] == "crag":
			var w := t.half_width(o[0])
			var r: float = Race.OBSTACLES.crag.r
			isles += 1
			check(maxf(o[1] - r + w, w - o[1] - r) >= 15.0 and minf(o[1] - r + w, w - o[1] - r) >= 4.0, "îlot de roc à %d m : %.0f m libres à gauche, %.0f m à droite" % [o[0], o[1] - r + w, w - o[1] - r])
	check(isles >= 5, "%d îlots de roc séparent des passages" % isles)

## Falaises naturelles : on descend jusqu'au bord, puis le sol manque.
func cliffs(t: Track) -> void:
	for q in t.course.kickers:
		var d := clampf((maxf(q[3], -t.half_width(q[1])) + minf(q[4], t.half_width(q[1]))) * 0.5, -t.half_width(q[1]) + 2.0, t.half_width(q[1]) - 2.0)
		var e := t.lip(q, d)
		var climb := -9.0
		var s: float = q[0]
		while s < e - 1.1:
			climb = maxf(climb, t.height(s + 1.0, d) - t.height(s, d))
			s += 1.0
		var fall := t.height(e - 0.05, d) - t.height(e + 0.05, d)
		var edges := []
		for i in 12:
			edges.append(t.lip(q, d - 6.0 + i))
		check(climb < 0.0 and fall >= 10.0 and edges.max() - edges.min() > 0.8, "falaise à %d m : chute de %.1f m, aucune montée avant (pente %.0f %%), bord irrégulier" % [q[1], fall, -climb * 100.0])
		# les 9 bolides, à vitesse lente puis rapide : assez d'air pour une figure complète, réception sans chute
		var least := 9.0
		var hurt := 0
		var tricks := 0
		var zone := [INF, 0.0]
		for k in NK:
			for v in [32.0, 52.0]:
				var f := _leap(t, k, e - 25.0, d, v, 0.0)
				least = minf(least, f.air)
				hurt += 1 if f.hurt or not f.landed else 0
				tricks += 1 if f.trick else 0
				zone = [minf(zone[0], f.at), maxf(zone[1], f.at)]
		check(least >= 1.3 and hurt == 0, "falaise à %d m : au moins %.2f s de vol, %d chute" % [q[1], least, hurt])
		check(tricks == NK * 2, "falaise à %d m : figure réussie %d fois sur %d" % [q[1], tricks, NK * 2])
		var clear: bool = t.course.obstacles.all(func(o): return o[0] < zone[0] - 4.0 or o[0] > zone[1] + 12.0 or absf(o[1] - d) > 6.0)
		check(clear, "falaise à %d m : réception dégagée de %.0f à %.0f m" % [q[1], zone[0], zone[1]])
		# au bord juste après une réception, ou au milieu d'un petit bond : jamais plaqué au sol
		var glued := _leap(t, 0, e - 6.0, d, 45.0, 0.7)
		var hop := _leap(t, 0, e - 12.0, d, 45.0, -1.0)
		var skim := range(8, 26, 3).map(func(x): return _leap(t, 3, e - x, d, 50.0, -2.0))
		check(glued.air >= 1.2 and glued.snap < 1.5, "falaise à %d m, juste après une réception : %.2f s de vol, %.1f m au plus en une image" % [q[1], glued.air, glued.snap])
		check(hop.air >= 1.2 and hop.snap < 1.5, "falaise à %d m, en plein petit bond : %.2f s de vol" % [q[1], hop.air])
		check(skim.all(func(f): return not f.hurt), "falaise à %d m, figure lancée dans un petit bond avant le vide : aucune chute" % q[1])

## Un saut de falaise. stick > 0 : encore collé après une réception ; stick < 0 : déjà dans un petit bond.
func _leap(t: Track, kind: int, s: float, d: float, v: float, stick: float) -> Dictionary:
	var rc := _race(t, [kind])
	_no_avalanche(rc)
	var r: Racer = rc.racers[0]
	r.locked = false
	r.place_at(s, d)
	r.vel = r.fwd() * v
	r._stick_t = maxf(stick, 0.0)
	r.vy = (t.height(s + 1.0, d) - t.height(s, d)) * v   # il glisse déjà le long de la pente
	if stick < 0.0:
		r._take_off(s, d, v)
		r._air_g = maxf(r._air_g, 30.0)
	var out := {air = 0.0, hurt = false, landed = false, trick = false, snap = 0.0, at = 0.0}
	r.event.connect(func(k, _r, _x):
		out.hurt = out.hurt or k == "hit" or k == "fail"
		out.landed = out.landed or (k == "land" and r.s > s + 26.0)
		out.trick = out.trick or k == "trick")
	for i in 60 * 4:
		var y := r.pos.y
		var on := r.grounded
		r.in_trick = (stick == 0.0 or stick < -1.5) and not r.grounded and r.air_time < 0.45 and (r.s > s + 20.0 or stick < 0.0)
		r.tick(1.0 / 60.0, 0.0)
		out.air = maxf(out.air, r.air_time)
		if on and r.grounded:
			out.snap = maxf(out.snap, y - r.pos.y)
		out.at = r.s
		if out.landed:
			break
	rc.free()
	return out

## L'avalanche emporte environ quatre pilotes moyens sur dix ; une descente propre lui échappe en facile et en moyen.
func chase(t: Track) -> void:
	var out := 0
	var n := 8
	for q in n:
		var rc := Race.new()
		rc.silent = true
		rc.set_process(false)
		main.world.add_child(rc)
		rc.setup(t, range(4).map(func(i): return {kind = (q * 4 + i) % NK, input = null}), 40 + q, 1)
		var g := 0
		while rc.state != "over" and g < 60 * 90:
			rc.step(1.0 / 60.0)
			g += 1
		out += rc._out
		rc.free()
	check(out >= n and out <= n * 3, "avalanche : %d pilotes moyens emportés sur %d (la mesure fine est dans tools/balance.sh)" % [out, n * 4])
	mistakes(t)
	for lv in 3:
		var near := INF
		var safe := 0
		for k in NK:
			var rc := Race.new()
			rc.silent = true
			rc.set_process(false)
			main.world.add_child(rc)
			rc.setup(t, [{kind = k, input = null}], 7, lv)
			var r := rc.racers[0]
			rc.drivers[r] = AiDriver.new(r, rc, 7, 2)   # seul, sans choc, avec la luge d'un joueur (aucun handicap de CPU)
			r.skill = 1.0
			r.pace = 1.0
			r.catch_up = 0.0
			rc.drivers[r].trickster = 0.0
			for m in rc.obstacles:
				m.up = false
			var g := 0
			while not r.finished and g < 60 * 90:
				rc.step(1.0 / 60.0)
				g += 1
				near = minf(near, r.s - rc.avalanche.s)
			safe += 0 if r.out else 1
			rc.free()
		if lv < 2:
			check(safe == NK, "avalanche, niveau %s : une descente propre lui échappe (au plus près %.0f m)" % [AiDriver.LEVELS[lv], near])
		else:   # sans élan de figure ni bonus, seuls les bolides rapides s'en tirent
			check(safe >= 2 and safe < NK, "avalanche, niveau %s : une descente propre mais sans élan ne suffit pas toujours (%d bolides sur %d)" % [AiDriver.LEVELS[lv], safe, NK])

## Une à trois erreurs ne coûtent que le temps perdu (en difficile, c'est souvent déjà trop) ; à la quatrième, elle colle aux talons, sans freiner le traîneau.
func mistakes(t: Track) -> void:
	const SPOTS := [400.0, 750.0, 1100.0, 1400.0]
	for lv in 3:
		var safe := [0, 0, 0, 0]   # rescapés après 1, 2, 3 et 4 chutes complètes, sinon sans faute
		for k in NK:
			for n in range(1, 5):
				var rc := Race.new()
				rc.silent = true
				rc.set_process(false)
				main.world.add_child(rc)
				rc.setup(t, [{kind = k, input = null}], 7, lv)
				var r := rc.racers[0]
				rc.drivers[r] = AiDriver.new(r, rc, 7, 2)
				r.skill = 1.0
				r.pace = 1.0
				r.catch_up = 0.0
				rc.drivers[r].trickster = 0.0
				for m in rc.obstacles:
					m.up = false
				var left := SPOTS.slice(0, n)
				var g := 0
				while not r.finished and g < 60 * 90:
					rc.step(1.0 / 60.0)
					g += 1
					if not left.is_empty() and r.s > left[0]:
						left.pop_front()
						r.hit(1.0, true)
				safe[n - 1] += 0 if r.out else 1
				rc.free()
		var few: int = safe[0] + safe[1] + safe[2]
		if lv < 2:
			check(few >= NK * 3 * 0.85, "avalanche, niveau %s : une à trois chutes se rattrapent (%d fois sur %d)" % [AiDriver.LEVELS[lv], few, NK * 3])
		else:   # 52 m/s, choix de l'auteur : chaque chute s'y paie cher, sans être fatale à tout coup
			check(few >= 3 and few <= NK * 2, "avalanche, niveau %s : une à trois chutes pardonnent rarement (%d fois sur %d)" % [AiDriver.LEVELS[lv], few, NK * 3])
		if lv > 0:
			check(safe[3] <= 2, "avalanche, niveau %s : la quatrième est presque toujours de trop (%d rescapés sur %d)" % [AiDriver.LEVELS[lv], safe[3], NK])
	# répit : elle ne passe pas les 12 m tant qu'il dure, puis reprend sa course
	var rests := []
	for lv in 3:
		var rc3 := Race.new()
		rc3.silent = true
		rc3.set_process(false)
		main.world.add_child(rc3)
		rc3.setup(t, [{kind = 0, input = null}], 4, lv)
		var o3: Racer = rc3.racers[0]
		o3.place_at(700.0, 0.0)   # à l'arrêt : seul le répit la retient
		rc3.time = 10.0
		rc3.avalanche.s = 685.0
		o3.threat = 9.0
		o3.errors = 1
		o3.error_t = o3._t
		var held := 0.0
		while not o3.out and held < 20.0:
			o3._t += 1.0 / 60.0
			rc3._chase(1.0 / 60.0)
			if o3.s - rc3.avalanche.s >= 11.99:
				held += 1.0 / 60.0
		rests.append(snappedf(held, 0.1))
		rc3.free()
	check(absf(rests[0] - 10.0) < 0.15 and absf(rests[1] - 8.0) < 0.15 and absf(rests[2] - 5.0) < 0.15, "avalanche : répit après une erreur de %s s selon le niveau" % str(rests))
	# à avance égale, le nombre d'erreurs ne change rien avant la quatrième
	var rc1 := _race(t, [0])
	var p: Racer = rc1.racers[0]
	var pace := []
	var sled := []
	for n in 5:
		p.place_at(700.0, 0.0)
		p.vel = p.fwd() * 45.0
		p.errors = n
		rc1.avalanche.s = 640.0
		rc1.avalanche.v = 40.0
		rc1.avalanche._speed = 20.0   # rythme lent : c'est la poursuite qu'on mesure
		for i in 60:
			rc1.avalanche.advance(1.0 / 60.0, p, 10.0)
		pace.append(rc1.avalanche.s)
		p.locked = false
		for i in 60:
			p.tick(1.0 / 60.0, p.s)
		sled.append(p.speed())
	check(pace[0] == pace[1] and pace[0] == pace[2] and pace[0] == pace[3] and pace[4] > pace[0] + 3.0, "avalanche : même rythme de 0 à 3 erreurs, %.0f m de plus par seconde à la quatrième" % (pace[4] - pace[0]))
	check(absf(sled[4] - sled[0]) < 0.01, "avalanche : la quatrième erreur ne freine pas le traîneau")
	rc1.free()
	# le coup d'un rival n'est pas une erreur ; un même accrochage ne compte qu'une fois
	var rc2 := _race(t, [0])
	var o: Racer = rc2.racers[0]
	o.hit(1.0)
	var rival := o.errors
	o.stun_t = 0.0
	o.hit(1.0, true)
	o.stun_t = 0.0
	o.hit(1.0, true)
	check(rival == 0 and o.errors == 1, "erreurs : un coup de rival ne compte pas, un accrochage compte une fois")
	rc2.free()

## Rien du décor ne barre la piste : rayons tirés dans le sens de la descente, à hauteur de pilote et de caméra.
func unblocked(t: Track) -> void:
	var rays := []
	for s in range(24, int(t.course.finish_s) - 12, 4):
		for x in [-0.8, -0.5, -0.2, 0.2, 0.5, 0.8]:
			var d: float = x * t.half_width(s)
			if t.course.obstacles.any(func(o): return absf(o[0] - s - 2.0) < 9.0 and absf(o[1] - d) < 7.0):
				continue   # rocher ou sapin de la piste : voulu, et il s'esquive
			for u in [2.6, 6.0]:
				rays.append([t.point(s, x * t.half_width(s), u), t.point(s + 4, x * t.half_width(s + 4), u), s])
	var bad := {}
	var seen := 0
	var skip := t.find_children("*", "MeshInstance3D", true, false)   # la neige et les falaises elles-mêmes
	for m in main.world.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or m in skip or not m.is_visible_in_tree():
			continue
		var tm: TriangleMesh = null
		var box: AABB = (m.global_transform * m.get_aabb()).grow(0.1)
		var inv: Transform3D = m.global_transform.affine_inverse()
		seen += 1
		for q in rays:
			if not box.intersects_segment(q[0], q[1]):
				continue
			if tm == null:
				tm = m.mesh.generate_triangle_mesh()
				if tm == null:
					break
			if not tm.intersect_segment(inv * q[0], inv * q[1]).is_empty():
				bad[q[2]] = true
	check(seen > 20 and bad.is_empty(), "décor : rien ne barre la piste (%d éléments examinés, %s)" % [seen, "libre" if bad.is_empty() else "bloquée à %s m" % str(bad.keys())])

## Vue arrière : tenue, la caméra regarde vers l'amont ; relâchée, elle revient aussitôt. Sans effet sur la conduite.
func rear_view(r1: Racer, r2: Racer) -> void:
	var cams: Array = main.race.cams
	var ahead := func(c: Dictionary) -> float: return (-c.cam.global_basis.z).dot(c.racer.fwd())
	check(main.race.huds[r1].proximity() < 0.0 and main.race.avalanche == null, "pas de barre d'avalanche hors de Whistler")
	check(ahead.call(cams[0]) > 0.5 and ahead.call(cams[1]) > 0.5, "vue avant au départ")
	var own := true
	for i in cams.size():
		for j in cams.size():
			var bit: int = cams[j].racer.mark.find_children("*", "MeshInstance3D", true, false)[0].layers
			own = own and ((cams[i].cam.cull_mask & bit) != 0) == (i == j)
	check(own, "repère de chute : chacun ne voit que le sien")
	key(KEY_S, true)
	btn(JOY_BUTTON_DPAD_DOWN, true)
	await frames(3)
	check(ahead.call(cams[0]) < -0.5 and ahead.call(cams[1]) < -0.5, "rétroviseur : S au clavier et croix bas à la manette montrent l'arrière")
	check(main.race.inputs[r1].drift_axis == 0.0 and not main.race.inputs[r1].drift_hold and r2.in_steer == 0.0, "rétroviseur : la conduite ne change pas")
	key(KEY_S, false)
	btn(JOY_BUTTON_DPAD_DOWN, false)
	await frames(3)
	check(ahead.call(cams[0]) > 0.5 and ahead.call(cams[1]) > 0.5, "rétroviseur relâché : vue avant aussitôt")
	axis(JOY_AXIS_LEFT_Y, 1.0)
	await frames(3)
	check(ahead.call(cams[1]) > 0.5, "stick vers le bas : pas de rétroviseur")
	axis(JOY_AXIS_LEFT_Y, 0.0)
	var kb2 := PlayerInput.new(PlayerInput.KB2)
	key(KEY_SLASH, true)
	await frames(2)
	kb2.update()
	check(kb2.held("mirror") and not kb2.drift_hold, "rétroviseur clavier 2 : touche É (/)")
	key(KEY_SLASH, false)
	key(KEY_DOWN, true)
	await frames(2)
	kb2.update()
	check(kb2.drift_hold and not kb2.held("mirror"), "clavier 2 : la flèche bas reste le drift")
	key(KEY_DOWN, false)
	await frames(2)

## Avalanche : le retardataire est emporté, classé dernier, et suit le meneur ; les autres finissent.
func avalanche(t: Track) -> void:
	main.start_race()   # J1 au clavier, trois CPU
	var rc: Race = main.race
	rc.set_process(false)
	_state_race(rc)
	var slow: Racer = rc.racers[0]
	var buried := -1.0
	var ok := true
	var seen_t := 0.0      # durée pendant laquelle le miroir montre la vague
	var warned := 0.0      # la même, au moment d'être emporté
	var hud: Hud = rc.huds[slow]
	slow.s = 200.0
	var levels := []
	for gap in [150.0, 120.0, 60.0, 30.0, 0.0]:
		rc.avalanche.s = slow.s - gap
		levels.append(hud.proximity())
	check(levels == [0.0, 0.0, 0.5, 0.75, 1.0], "barre de proximité : vide à 120 m, à moitié à 60 m, pleine au contact %s" % str(levels))
	# en pleine chute, le pilote reste bien visible dans l'image
	var low := INF
	for q in t.course.kickers:
		slow.place_at(q[1] - 14.0, clampf((q[3] + q[4]) * 0.5, -t.half_width(q[1]) + 2.0, t.half_width(q[1]) - 2.0))
		slow.vel = slow.fwd() * 50.0
		rc.cams[0].first = true
		for i in 120:
			slow.tick(1.0 / 60.0, 0.0)
			rc._cameras(1.0 / 60.0)
			var cam: Camera3D = rc.cams[0].cam
			var at := cam.global_transform.affine_inverse() * (slow.pos + Vector3.UP * 0.5)
			low = minf(low, at.y / -at.z / tan(deg_to_rad(cam.fov * 0.5)))
	check(low > -0.75, "caméra : en chute de falaise, le pilote ne descend pas sous %.0f %% de la demi-image" % (-low * 100.0))
	slow.vel = Vector3.ZERO
	slow.place_at(t.course.start_s, slow.d)
	slow.errors = 0
	slow.style = 0
	slow.boost_t = 0.0
	slow.s = t.course.start_s
	rc.avalanche.s = -90.0
	var n := 0
	while rc.state != "over" and n < 60 * 100:
		slow.vel = slow.vel.limit_length(18.0)
		rc.step(1.0 / 60.0)
		n += 1
		if not slow.out:
			seen_t = seen_t + 1.0 / 60.0 if hud.mirror_on else 0.0
			warned = seen_t
		if slow.out and buried < 0.0:
			buried = rc.time
			ok = slow.place == 4 and rc.state == "race"
	check(buried > 3.0 and ok, "avalanche : le retardataire est emporté après %.0f s, classé 4e, la course continue" % buried)
	check(warned >= 1.95 and not hud.mirror_on, "avalanche : le miroir l'a montrée %.1f s avant qu'elle emporte le pilote, puis se referme" % warned)
	var places: Array = rc.racers.map(func(r): return r.place)
	places.sort()
	check(rc.state == "over" and places == [1, 2, 3, 4] and slow.place == 4, "avalanche : la course se termine, places %s" % str(places))
	check(hud.proximity() < 0.0, "barre de proximité : disparaît une fois emporté")
	check(rc.cams[0].get("watch") != null and rc.cams[0].watch != slow, "avalanche : l'éliminé regarde le meneur")
	check(main.state == main.RESULTS and main.last_results[3].out and main.last_results[3].time < 0.0 and main.last_results[3].pts == 2, "avalanche : tableau, dernier « enseveli », 2 points")
	# tous emportés : la course doit quand même finir, avec quatre places distinctes
	rc = _race(t, [0, 1, 2, 3])
	n = 0
	while rc.state != "over" and n < 60 * 100:
		for r in rc.racers:
			r.vel = r.vel.limit_length(12.0)
		rc.step(1.0 / 60.0)
		n += 1
	places = rc.racers.map(func(r): return r.place)
	places.sort()
	check(rc.state == "over" and rc._out == 4 and places == [1, 2, 3, 4], "avalanche : tous emportés, la course se termine quand même (%d éliminés)" % rc._out)
	rc.free()
	main._goto_title()

## Ses 180 morceaux se replacent une fois par image, pas à chaque pas de calcul : sinon Whistler saccade de plus en plus.
func avalanche_drawn_once(t: Track) -> void:
	main.start_race()
	var rc: Race = main.race
	rc.set_process(false)
	_state_race(rc)
	for r in rc.racers:   # hors de portée
		r.place_at(500.0, r.d)
	rc.time = 20.0
	rc.avalanche.s = 150.0
	rc.avalanche.v = 45.0
	rc.step(1.0 / 60.0)
	var cloud: Node3D = rc.avalanche._clouds[0]
	var was := cloud.global_position
	var from: float = rc.avalanche.s
	rc._sim(1.0 / 90.0)
	check(rc.avalanche.s > from and cloud.global_position == was, "avalanche : un pas de calcul l'avance sans la redessiner")
	rc.step(1.0 / 60.0)
	check(rc.avalanche.visible and cloud.global_position.distance_to(was) > 0.5, "avalanche : redessinée à chaque image")
	main._goto_title()

func _state_race(rc: Race) -> void:
	var g := 0
	while rc.state == "count" and g < 600:
		rc.step(1.0 / 60.0)
		g += 1

## F3 et F4 : panneau de fluidité et banc d'essai (écourté : extraits de 0,1 s).
func fluency() -> void:
	var v := range(1, 101).map(func(i): return float(i))
	check(Diag.centile(v, 0.5) == 50.0 and Diag.centile(v, 0.95) == 95.0 and Diag.centile([], 0.5) == 0.0, "médiane et pire 5 %")
	check(Banc.verdict({ms = 20.0, p95 = 33.0}, 30.0) == "tenu" and Banc.verdict({ms = 20.0, p95 = 40.0}, 30.0) == "juste" and Banc.verdict({ms = 40.0, p95 = 50.0}, 30.0) == "manqué", "verdict : tenu, juste, manqué")
	var d: Diag = main.diag
	check(not d.visible and not d.is_processing(), "F3 éteint : rien n'est mesuré")
	await tap(KEY_F3)
	await frames(5)
	check(d.visible and not d._parts.is_empty(), "F3 affiche la fluidité : %s" % " · ".join(d._parts))
	# en course, le panneau tient entre la jauge et le rang de la vue du bas à gauche, à toutes les tailles
	var was: int = main.state
	for n in [1, 2, 4]:
		main.bench_race(n)
		for sz in [Vector2(1366, 768), Vector2(1600, 900), Vector2(1920, 1080), Vector2(3840, 2160)]:
			d._panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
			d._panel.size = sz
			d._parts = ["100 FPS", "image 100.0 ms", "pire 5 % : 100.0 ms", "carte 100.0 ms", "10.00 M triangles", "1000 dessins", "1000 Mo vidéo", "10000 particules"]
			var b: Rect2 = d.layout().box
			var view := Vector2(sz.x * (0.5 if n > 1 else 1.0), sz.y * (0.5 if n > 2 else 1.0))
			var u := minf(view.y / 540.0, view.x / 720.0)
			var pilot: float = sz.y - view.y * 0.22   # le pilote et son traîneau restent au-dessus
			check(b.position.x >= 260 * u and b.end.x <= view.x - 122 * u and b.end.y <= sz.y and b.position.y >= pilot, "panneau F3 à sa place : %d vue(s), %d x %d" % [n, sz.x, sz.y])
	d._panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main._goto_title()
	check(main.state == was, "retour au titre")
	await tap(KEY_F3)
	check(not d.visible and not d.is_processing(), "F3 cache le panneau")
	# banc : arrêt en route, puis en entier
	main.start_bench(0.1)
	await frames(30)
	check(main.state == main.BANC and d.visible, "banc d'essai lancé")
	await tap(KEY_ESCAPE)
	await frames(5)
	check(main.state == main.TITLE and main.bench == null and not d.visible, "Échap arrête le banc et rend l'écran titre")
	main.start_bench(0.1)
	var g := 0
	while not main.bench.done and g < 60000:
		await frames(1)
		g += 1
	var b: Banc = main.bench
	check(b.done and b.rows.size() == 10, "banc : 5 pistes à 1 et 4 vues, %d lignes" % b.rows.size())
	check(b.rows.all(func(q): return q.n >= 12 and q.fps > 0.0 and q.p95 >= q.ms and q.worst.p95 >= q.p95 and q.worst.at in Banc.STARTS and q.verdict in ["tenu", "juste", "manqué"]), "chaque ligne a ses images, sa médiane, ses saccades, leur moment et un verdict")
	var saved := FileAccess.get_file_as_string(b.path)
	check(saved == b.report and "Whistler" in saved and b.machine()[2] in saved and "%d x " % get_viewport().get_visible_rect().size.x in saved and str(ProjectSettings.get_setting("application/config/version")) in saved, "tableau enregistré, avec la carte, la définition et la version")
	print(b.report)
	DirAccess.remove_absolute(b.path)
	await tap(KEY_SPACE)
	await frames(3)
	check(main.state == main.TITLE and main.piste == 0 and not d.visible, "retour au titre, piste d'avant")

## Profils graphiques : ils changent l'image, jamais la course, et « Beau » rend tout comme avant.
func quality() -> void:
	var pick := func(a: Array, hl := false) -> String: return Qualite.choice(PackedStringArray(a), hl)
	check(pick.call([]) == "equilibre" and pick.call(["--perf"]) == "equilibre" and pick.call(["--perf", "--qualite=fluide"]) == "fluide", "profil : Équilibré par défaut, --qualite= le remplace")
	check(["--auto=1", "--shots=a:1", "--sim=2", "--page=select", "--from=3"].all(func(a): return pick.call([a]) == "beau") and pick.call([], true) == "beau", "profil : clips, captures et simulations restent en Beau")
	check(pick.call(["--auto=1", "--qualite=fluide"]) == "fluide", "profil : une capture peut en demander un autre")
	var beau: Qualite = load(Qualite.path("beau"))
	var dir := "rendering/lights_and_shadows/directional_shadow/"
	check(Qualite.now == beau and beau.shadow_size == ProjectSettings.get_setting(dir + "size") and beau.shadow_softness == ProjectSettings.get_setting(dir + "soft_shadow_filter_quality") and beau.shadow_distance == 0.0 and beau.decor == 1.0 and beau.scale == 1.0, "profil Beau : les réglages du projet")
	var was: int = main.piste
	main.load_piste(Courses.IDS.find("whistler"))
	var before := _look()
	var runs := []
	for id in Qualite.IDS:
		Qualite.use(load(Qualite.path(id)), main)
		if id == "fluide":   # le confort non plus ne change pas la course
			Options.comfort = {images = 0, vent = 0, secousse = 0}
		main.bench_race(4)
		var rc: Race = main.race
		rc.set_process(false)
		var q := Qualite.now
		var vps: Array = main.grid.get_children().map(func(b): return b.get_children().filter(func(c): return c is SubViewport)[0])
		check(vps.size() == 4 and vps.all(func(v): return is_equal_approx(v.scaling_3d_scale, q.scale) and v.msaa_3d == q.msaa_split), "profil %s : appliqué aux 4 vues" % q.title)
		var shown := 0
		var drawn := 0
		var late := 0
		var open := {}
		for i in 30 * 24:
			rc.step(1.0 / 30.0)
			for h: Hud in rc.huds.values():
				var due := h.mirror.render_target_update_mode != SubViewport.UPDATE_DISABLED
				shown += int(h.mirror_on)
				drawn += int(due)
				late += int(h.mirror_on and not open.get(h, false) and not due)   # il s'ouvrirait sur une vieille image
				open[h] = h.mirror_on
		check(shown > 100 and late == 0 and absf(drawn - shown / float(q.mirror_every)) <= 12.0, "profil %s : miroir dessiné %d fois sur %d, dès l'ouverture" % [q.title, drawn, shown])
		runs.append(rc.racers.map(func(r): return [r.pos, r.vel, r.style, r.errors]) + [rc.avalanche.s, rc.time])
	Options.reset("beau")
	check(runs[0] == runs[1] and runs[0] == runs[2], "profils : la course est identique dans les trois")
	# arbres : aucun groupe étalé sur toute la piste n'apparaît ou ne disparaît d'un bloc, et aucun arbre ne manque
	for i in main.sets:
		var root: Node3D = main.sets[i].root
		var wide := 0
		var split := 0
		var lost := 0
		for g: MultiMeshInstance3D in root.find_children("*", "MultiMeshInstance3D", true, false):
			if g.has_meta("pieces"):
				split += 1
				lost += g.multimesh.instance_count
				for p in g.get_meta("pieces").get_children():
					lost -= p.multimesh.instance_count
			if not g.is_visible() or g.visibility_range_end <= 0.0 or g.multimesh.instance_count == 0:
				continue
			var a := AABB(g.get_meta("xfs")[0].origin, Vector3.ZERO)
			for x in g.get_meta("xfs"):
				a = a.expand(x.origin)
			wide += int(maxf(a.size.x, a.size.z) > Qualite.LONG)
		check(wide == 0 and lost == 0, "profil Fluide, %s : %d groupes découpés, aucun trop étendu, aucun arbre perdu" % [Courses.IDS[i], split])
	Qualite.use(beau, main)
	check(before.size() > 100 and _look() == before, "retour à Beau : lumière, relief et distances d'origine (%d réglages)" % before.size())
	main._goto_title()
	main.load_piste(was)
	main._goto_title()

## Écran d'options : au titre et en pause, au clavier et à la manette, effet immédiat, choix gardés.
func options() -> void:
	const TMP := "user://test-options.cfg"
	var o: OptionsScreen = main.options
	DirAccess.remove_absolute(TMP)
	check(Options.file == "" and Options.profil == "beau" and Options.quality() == load(Qualite.path("beau")), "options : les outils partent de Beau et n'écrivent rien")
	Options.start(PackedStringArray(), false, TMP)
	check(Options.profil == Qualite.DEFAULT and Options.custom.is_empty() and Options.fps() == 0 and Options.shake() == 1.0 and Options.wind(), "options : sans fichier, le profil par défaut")
	main.apply_options()
	# titre, clavier
	await tap(KEY_O)
	check(o.visible and not main.overlay.visible and main.state == main.TITLE, "O ouvre les options au titre")
	await tap(KEY_D)
	check(Options.profil == "beau" and Qualite.now.title == "Beau", "Droite : profil Beau, appliqué tout de suite")
	await tap(KEY_D)
	check(Options.profil == "beau", "pas de profil au-delà de Beau")
	await tap(KEY_DOWN)
	await tap(KEY_LEFT)
	var vp: SubViewport = main.grid.get_child(0).get_child(0)
	check(Options.shown("profil") == "Personnalisé" and is_equal_approx(vp.scaling_3d_scale, load(Qualite.path("equilibre")).scale), "clavier 2 : finesse baissée, profil « Personnalisé », vue mise à jour")
	check("Beau (finesse de l'image : 85 %)" in Options.describe(), "le banc d'essai dira : %s" % Options.describe())
	await tap(KEY_RIGHT)
	check(Options.shown("profil") == "Beau", "réglage remis : le profil retrouve son nom")
	await tap(KEY_F4)
	check(main.state == main.TITLE, "F4 ne part pas depuis les options")
	await tap(KEY_ESCAPE)
	check(not o.visible and main.overlay.visible and main.state == main.TITLE, "Échap ferme les options et reste au titre")
	# chaque ligne, chaque valeur
	var bad := []
	for q in Options.rows():
		for i in q.picks.size():
			Options.change(q.key, i)
			main.apply_options()
			if Options.value(q.key) != i or Options.shown(q.key) == "" or not q.picks[i][1].keys().all(func(f): return Qualite.now.get(f) == q.picks[i][1][f]):
				bad.append([q.key, i])
	check(bad.is_empty() and Engine.max_fps == Options.fps(), "options : chaque valeur de chaque ligne s'applique %s" % str(bad))
	# en pause, manette
	Options.reset("beau")
	main.apply_options()
	main.slots = [{input = main.devices[0], kind = 0, ready = true}]
	main.start_race()
	await frames(5)
	await tapb(JOY_BUTTON_START)
	await tapb(JOY_BUTTON_Y)
	check(main.race.paused and o.visible, "Y ouvre les options en pause")
	await tapb(JOY_BUTTON_DPAD_LEFT)
	for i in 9:
		await tapb(JOY_BUTTON_DPAD_DOWN)
	await tapb(JOY_BUTTON_DPAD_LEFT)
	var lit: Array = main.race.snow._winds.map(func(w): return w.node.visible)
	check(Options.profil == "equilibre" and not Options.wind() and lit == [false], "manette : profil et neige dans le vent, sans quitter la pause")
	await tapb(JOY_BUTTON_DPAD_DOWN)
	await tapb(JOY_BUTTON_DPAD_LEFT)
	check(is_equal_approx(Options.shake(), 0.5), "manette : secousse à 50 %")
	await tapb(JOY_BUTTON_B)
	check(not o.visible and main.state == main.RACE and main.race.paused, "B ferme les options, la pause reste")
	await tapb(JOY_BUTTON_START)
	check(not main.race.paused, "la course reprend")
	# fichier : relu tel quel, puis abîmé de plusieurs façons
	Options.change("ombres", 0)
	Options.change("images", 1)
	var want := [Options.profil, Options.custom.duplicate(), Options.comfort.duplicate()]
	Options.start(PackedStringArray(), false, TMP)
	check([Options.profil, Options.custom, Options.comfort] == want and Options.custom == {ombres = 0} and Options.fps() == 60, "options gardées d'une partie à l'autre %s" % str(want))
	Options.start(PackedStringArray(["--qualite=fluide"]), false, TMP)
	check(Options.profil == "fluide" and Options.custom.is_empty() and Options.fps() == 60, "--qualite= l'emporte sur le profil gardé, pas sur le confort")
	Options.start(PackedStringArray(["--auto=1"]), false, TMP)
	check(Options.profil == "beau" and Options.file == "" and Options.wind(), "un clip ignore les choix du joueur")
	var f := FileAccess.open(TMP, FileAccess.WRITE)
	f.store_string("[image]\nprofil=\"geant\"\nombres=99\ndecor=\"x\"\nrelief=0\n[confort]\nvent=-3\nsecousse=0\nimages=null\n")
	f.close()
	Options.start(PackedStringArray(), false, TMP)
	check(Options.profil == Qualite.DEFAULT and Options.custom == {relief = 0} and Options.comfort == {images = 2, vent = 1, secousse = 0}, "fichier : valeurs impossibles ignorées, les bonnes gardées")
	for junk in ["", "[[[ ceci n'est pas = un fichier", "\u0001\u0002\u0003"]:
		f = FileAccess.open(TMP, FileAccess.WRITE)
		f.store_string(junk)
		f.close()
		Options.start(PackedStringArray(), false, TMP)
		check(Options.profil == Qualite.DEFAULT and Options.custom.is_empty() and Options.comfort == Options.COMFORT, "fichier abîmé (%d octets) : profil par défaut" % junk.length())
	DirAccess.remove_absolute(TMP)
	Options.start(PackedStringArray(), true)
	main.apply_options()
	main._goto_title()
	await frames(3)

## Tout ce qu'un profil peut changer dans la piste chargée.
func _look() -> Array:
	var root: Node3D = main.sets[main.piste].root
	var out := [MeshKit.DECOR.get_shader_parameter("octaves"), MeshKit.TERRAIN.get_shader_parameter("octaves"), MeshKit.MURET.get_shader_parameter("octaves")]
	for w in root.find_children("*", "WorldEnvironment", true, false):
		out.append(w.environment.ssao_enabled)
	for s in root.find_children("*", "DirectionalLight3D", true, false):
		out.append_array([s.directional_shadow_max_distance, s.directional_shadow_mode, s.shadow_enabled])
	for g: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		if g.visibility_range_end > 0.0 or g.visibility_range_begin > 0.0:
			if not g.has_meta("piece"):
				out.append_array([g.visibility_range_begin, g.visibility_range_end, g.visible])
	return out

## Deux tournages du même clip doivent être identiques : aucun panache du décor ne tire ses particules au hasard.
func plumes() -> void:
	var all := main.find_children("*", "CPUParticles3D", true, false)
	var seeds := {}
	for p: CPUParticles3D in all:
		if p.use_fixed_seed:
			seeds[p.seed] = true
	check(seeds.size() == all.size(), "panaches du décor reproductibles, chacun sa graine : %d sur %d" % [seeds.size(), all.size()])
	if main.track.course.id == "charlevoix":
		check(all.size() > 0, "cheminées qui fument au village")

func piste_tests(t: Track) -> void:
	plumes()
	shape(t)
	grounding(t)
	pickups_reachable(t)
	ice_boosts(t)
	no_bounce(t)
	match t.course.id:
		"montreal": push(t)
		"charlevoix": skiers(t)
		"tremblant": park(t)
		"whistler":
			main.slots.append({input = PlayerInput.new(-1), kind = 0, ready = true})
			unblocked(t)
			wild(t)
			cliffs(t)
			chase(t)
			alpine(t)
			avalanche(t)
			avalanche_drawn_once(t)

## Ancrage visuel : creux teintés, ombre à la verticale, repère du point de chute.
func grounding(t: Track) -> void:
	var cfg := Grounding.settings()
	var env: Environment = main.world.find_children("*", "WorldEnvironment", true, false)[0].environment
	var sun: DirectionalLight3D = main.world.find_children("*", "DirectionalLight3D", true, false)[0]
	check(env.ssao_enabled == cfg.ssao_enabled and is_equal_approx(env.ssao_radius, cfg.engine_radius()) and sun.shadow_enabled and is_equal_approx(sun.shadow_normal_bias, cfg.sun_normal_bias), "ancrage : SSAO et ombres du soleil suivent materials/ancrage.tres")
	# creux : rien sur le plat du départ, une teinte dans les virages relevés, jamais hors bornes
	var low := 1.0
	var high := 0.0
	for i in range(0, t.length, 7):
		for d in [-1.0, -0.5, 0.0, 0.5, 1.0]:
			var k := t.dip(i, d * t.half_width(i))
			low = minf(low, k)
			high = maxf(high, k)
	check(low >= 0.0 and high <= 1.0 and high > 0.3 and t.dip(30.0, 0.0) < 0.05, "creux de la neige : %.2f à %.2f, %.2f au départ" % [low, high, t.dip(30.0, 0.0)])
	# une seule trajectoire : ombre et repère suivent le vol, image par image
	var big := t.course.kickers.filter(func(k): return Track.genre(k) != "box" and k[3] < 0.0 and k[4] > 0.0)
	big.sort_custom(func(x, y): return x[2] > y[2])
	var q: Array = big[0]
	var r := Racer.new()
	main.world.add_child(r)
	r.setup(t, 0, 0, false, "")
	r.mark = LandingMark.new(0, r.color)
	r.add_child(r.mark)
	r.locked = false
	r.place_at(maxf(q[0] - 12.0, q[1] - 30.0), clampf((q[3] + q[4]) * 0.5, -6.0, 6.0))
	r.vel = r.fwd() * 52.0
	var posed := r.drop.visible and r.drop.height < 0.05 and not r.mark.visible
	var off := 0.0
	var lift := 0.0
	var top := 0.0
	var wrong := 0
	var marks := []
	var past := []   # [hauteur, opacité, flou]
	while r._t < 8.0 and not (r.grounded and top > 1.0):
		r.tick(1.0 / 60.0, 0.0)
		r.visual(1.0 / 60.0)
		var at := r.drop.global_position
		off = maxf(off, Vector2(at.x - r.pos.x, at.z - r.pos.z).length())
		lift = maxf(lift, absf(at.y - t.height(r.s, clampf(r.d, -t.half_width(r.s), t.right_edge(r.s)))))
		if not r.grounded:
			top = maxf(top, r.drop.height)
			for o in past:
				if (r.drop.height - o[0]) * (r.drop.opacity() - o[1]) > 0.0001 or (r.drop.height - o[0]) * (r.drop.soft() - o[2]) < -0.0001:
					wrong += 1
			past.append([r.drop.height, r.drop.opacity(), r.drop.soft()])
			if r.mark.visible:
				marks.append(r.mark.spot)
	check(posed and off < 0.01 and lift < 0.01, "ombre de saut : posée au sol, à %.3f m de la verticale au pire en vol" % off)
	check(top > 1.0 and wrong == 0, "ombre de saut : plus haut, plus pâle et plus floue (%.1f m, %d images)" % [top, past.size()])
	var miss := 0.0
	if not marks.is_empty():
		miss = Vector2(marks[-1].x - r.pos.x, marks[-1].z - r.pos.z).length()
	check((marks.size() > 5) == (top > cfg.mark_min_height + 1.0) and miss < 4.0 and not r.mark.visible, "repère de chute : %d images pour un vol de %.1f m, à %.1f m du vrai point" % [marks.size(), top, miss])
	var bare := r.model.find_children("*", "GeometryInstance3D", true, false).filter(func(n): return n.material_override.stencil_mode != BaseMaterial3D.STENCIL_MODE_CUSTOM)
	check(bare.is_empty() and MeshKit.material().stencil_mode == BaseMaterial3D.STENCIL_MODE_DISABLED, "ombre de saut : jamais peinte sur le bolide (%d pièces oubliées)" % bare.size())
	r.crashed = true
	r._ground_cues(0.0)
	check(not r.drop.visible and not r.mark.visible, "ombre de saut : effacée pendant la chute finale")
	r.free()

## Réglages de l'ancrage : dans l'inspecteur, avec des bornes ; la courbe par défaut ne remonte jamais.
func grounding_settings() -> void:
	var cfg := Grounding.settings()
	var free := []
	for p in cfg.get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and p.type == TYPE_FLOAT and p.hint != PROPERTY_HINT_RANGE:
			free.append(p.name)
	check(free.is_empty() and cfg.drop_falloff != null, "réglages de l'ancrage : bornés, courbe présente %s" % [free if free else ""])
	var up := 0
	var h := 0.0
	while h < cfg.drop_max_height * 1.5:
		if cfg.strength(h + 0.25) > cfg.strength(h) + 0.0005 or cfg.softness(h + 0.25) < cfg.softness(h) - 0.0005:
			up += 1
		h += 0.25
	check(up == 0 and cfg.strength(0.0) > 0.95 and is_equal_approx(cfg.strength(cfg.drop_max_height), cfg.strength(500.0)), "courbe de l'ombre : %.2f au sol, %.2f à %.0f m et au-delà" % [cfg.strength(0.0), cfg.strength(500.0), cfg.drop_max_height])

## Neige qui vole : elle suit la vitesse, l'inclinaison et les réceptions, sous un plafond fixe, sans toucher à la course.
func snow(t: Track) -> void:
	var cfg := SnowSettings.settings()
	var free := []
	for p in cfg.get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and p.type in [TYPE_FLOAT, TYPE_INT] and p.hint != PROPERTY_HINT_RANGE:
			free.append(p.name)
	check(free.is_empty(), "réglages de la neige : bornés %s" % [free if free else ""])
	# réglages : tout croît avec la vitesse, l'inclinaison, le vol et le choc
	var wrong := 0
	for i in 40:
		var v := i * 2.0
		if cfg.streak(v + 2.0) < cfg.streak(v) or cfg.landing(1.0, v + 2.0) < cfg.landing(1.0, v) or cfg.landing((i + 1) * 0.05, 20.0) < cfg.landing(i * 0.05, 20.0):
			wrong += 1
		for k in 10:
			var l := k * 0.1
			if cfg.spray_rate(v + 2.0, -l, 1.0, 0.0) < cfg.spray_rate(v, -l, 1.0, 0.0) or cfg.spray_rate(v, -l - 0.1, 1.0, 0.0) < cfg.spray_rate(v, -l, 1.0, 0.0):
				wrong += 1
			if cfg.spray_size(v + 2.0, l, 0.0) < cfg.spray_size(v, l, 0.0) or cfg.spray_jet(v, -l - 0.1, 1.0).x < cfg.spray_jet(v, -l, 1.0).x or cfg.spray_size(v, l + 0.1, 0.0) < cfg.spray_size(v, l, 0.0):
				wrong += 1
			if not is_equal_approx(cfg.spray_rate(v, l, -1.0, 0.0), cfg.spray_rate(v, -l, 1.0, 0.0)):
				wrong += 1
	check(wrong == 0 and cfg.streak(0.0) == 0.0 and cfg.streak(60.0) > 0.5 and cfg.spray_rate(40.0, 1.0, -1.0, 0.0) > 3.0 * cfg.spray_rate(40.0, 1.0, 1.0, 0.0), "neige : flocons ronds à l'arrêt, gerbe croissante et du côté extérieur (%d écarts)" % wrong)
	check(cfg.landing(1.4, 20.0) > cfg.landing(0.5, 20.0) + 0.1 and cfg.landing(1.0, 50.0) > cfg.landing(1.0, 15.0) + 0.1, "neige : réception plus forte après un long vol, et après un gros choc")
	# quatre vues : chacune ses flocons
	var fx := SnowFx.new()
	main.world.add_child(fx)
	var cams := []
	for i in 4:
		var c := Camera3D.new()
		main.world.add_child(c)
		fx.add_view(c)
		cams.append(c)
	var seen_by := fx._winds.map(func(w): return cams.filter(func(c): return c.cull_mask & w.node.layers).size())
	check(seen_by == [1, 1, 1, 1] and range(4).all(func(i): return cams[i].cull_mask & fx._winds[i].node.layers), "vent : chaque joueur ne voit que ses flocons")
	# plafond : 200 explosions d'un coup
	var nodes := fx.get_child_count()
	for i in 200:
		fx.on_puff(Vector3.ZERO, 30, 16, 1.0, i % 3 == 0)
		fx.on_landed(i % 4, Vector3.ZERO, Vector3.UP, Vector3.ZERO, 1.0, 30.0, i % 2 == 0)
	check(fx.get_child_count() == nodes and fx.reserved() <= fx.ceiling() and fx.ceiling() <= 1328, "neige : 400 explosions d'un coup, %d particules au plus, aucun nœud créé" % fx.reserved())
	# priorité aux joueurs
	var pool: Array = fx._pools.burst
	for q in pool:
		q.until = 0.0
	fx.on_puff(Vector3.ZERO, 30, 0, 1.0, true)
	for i in 30:
		fx.on_puff(Vector3.ZERO, 30, 0, 1.0, false)
	var kept: bool = pool.filter(func(q): return q.mine).size() == 1
	for i in pool.size() + 3:
		fx.on_puff(Vector3.ZERO, 30, 0, 1.0, true)
	fx.on_puff(Vector3.ZERO, 30, 0, 1.0, false)
	check(kept and pool.all(func(q): return q.mine), "neige : pool plein, l'explosion d'un joueur n'est jamais reprise par un CPU")
	fx.paused = true
	check(fx.get_children().all(func(p): return p.speed_scale == 0.0) and not fx.is_processing(), "neige : figée pendant la pause")
	fx.paused = false
	# même course avec et sans effets ; le jet part à l'extérieur, la réception est signalée une fois
	var runs := []
	var log := []
	var jets := 0
	var bad := 0
	for shown in [false, true]:
		var r := Racer.new()
		main.world.add_child(r)
		r.setup(t, 0, 0, false, "")
		r.locked = false
		if shown:
			r.glide.connect(fx.on_glide)
			r.landed.connect(fx.on_landed)
			r.landed.connect(func(_i, _at, _up, _v, air, shock, _h): log.append([air, shock]))
		var lands := [0]
		r.event.connect(func(k, _r, _x): lands[0] += 1 if k == "land" else 0)
		r.place_at(40.0, 0.0)
		r.vel = r.fwd() * 40.0
		for i in 900:
			r.in_drift_axis = [0.0, 1.0, 0.0, -1.0][(i / 50) % 4]
			r.in_steer = r.in_drift_axis
			r.tick(1.0 / 60.0, 0.0)
			r.visual(1.0 / 60.0)
			var l := r.lean()
			if shown and r.grounded and r.speed() > 20.0 and absf(l) > 0.4:
				jets += 1
				var out: GPUParticles3D = fx._sprays[0][0 if l > 0.0 else 1]
				var inner: GPUParticles3D = fx._sprays[0][1 if l > 0.0 else 0]
				var jet: Vector3 = out.process_material.get_shader_parameter("jet")
				if not out.emitting or out.amount_ratio <= inner.amount_ratio or jet.dot(r.global_basis.x) * l >= 0.0:
					bad += 1
		runs.append([r.pos, r.vel, r.s, lands[0]])
		r.free()
	check(jets > 60 and bad == 0, "gerbe : du côté extérieur du virage, à gauche comme à droite (%d images)" % jets)
	check(runs[0] == runs[1] and runs[1][3] > 0 and log.size() == runs[1][3] and log.all(func(q): return q[0] > 0.3 and q[1] > 0.0), "neige : course identique avec et sans effets, %d réception(s) signalée(s)" % log.size())
	for c in cams:
		c.free()
	fx.free()

## Le grain est projeté depuis le monde : il glisserait sur un objet qui bouge.
func surfaces() -> void:
	await frames(1)   # les courses des essais précédents finissent de disparaître
	var at := {}
	for n: GeometryInstance3D in main.world.find_children("*", "GeometryInstance3D", true, false):
		if n.material_override in [MeshKit.DECOR, MeshKit.MURET, MeshKit.TERRAIN]:
			at[n] = _places(n)
	await frames(30)
	var sliding := at.keys().filter(func(n): return is_instance_valid(n) and at[n] != _places(n))
	check(at.size() > 4 and sliding.is_empty(), "relief : %d pièces de décor, %d mobile(s)" % [at.size(), sliding.size()])

func _places(n: GeometryInstance3D) -> Array:
	var out := [n.global_transform]
	if n is MultiMeshInstance3D:
		out.append(n.multimesh.buffer)
	return out

## Réglages du relief : tous dans l'inspecteur avec des bornes, 4 octaves au plus, aucun nom périmé dans les matériaux.
func relief_settings() -> void:
	const KEYS := ["noise_scale", "octaves", "gain", "relief", "roughness_contrast", "tint", "tint_strength", "blend_sharpness", "fade_distance"]
	for f in ["piste", "terrain", "muret", "decor"]:
		var m: ShaderMaterial = load("res://materials/%s.tres" % f)
		var hints := {}
		for u in m.shader.get_shader_uniform_list():
			hints[u.name] = u.hint
		var free := KEYS.filter(func(k): return hints.get(k, PROPERTY_HINT_NONE) != (PROPERTY_HINT_COLOR_NO_ALPHA if k == "tint" else PROPERTY_HINT_RANGE))
		var stale := []
		for l in FileAccess.get_file_as_string("res://materials/%s.tres" % f).split("\n"):
			if l.begins_with("shader_parameter/") and not hints.has(l.get_slice(" ", 0).trim_prefix("shader_parameter/")):
				stale.append(l)
		var oct: int = m.get_shader_parameter("octaves")
		check(free.is_empty() and stale.is_empty() and oct >= 1 and oct <= 4, "matériau %s : réglages bornés, %d octaves %s" % [f, oct, free + stale if free + stale else ""])

## Écran de choix : survol, retour au titre, difficulté inchangée, puis bolides.
func choose_piste() -> void:
	await tap(KEY_SPACE)
	check(main.state == main.COURSE and main.slots.size() == 1, "J1 (clavier) rejoint, écran de choix de la piste")
	await tap(KEY_A)
	check(main.pick == Courses.IDS.size() - 1, "choix de la piste : à gauche de la première, la dernière")
	await tap(KEY_D)
	await tapb(JOY_BUTTON_DPAD_RIGHT)
	check(main.pick == 1, "choix de la piste : clavier et manette")
	await tapb(JOY_BUTTON_B)
	check(main.state == main.TITLE and main.slots.is_empty() and main.track.course.id == "quebec", "choix de la piste : retour au titre")
	await tap(KEY_SPACE)
	check(main.state == main.COURSE and main.pick == 0, "choix de la piste : Vieux-Québec proposé d'abord")

func _ready() -> void:
	seed(3)
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await frames(5)
	main.devices[0] = PlayerInput.new(0)
	if Courses.from_args() > 0:
		piste_tests(main.track)
		await surfaces()
		_end()
		return
	plumes()
	shape(main.track)
	relief_settings()
	grounding_settings()
	grounding(main.track)
	snow(main.track)
	pickups_reachable(main.track)
	ice_boosts(main.track)
	no_bounce(main.track)
	strengths(main.track)
	flights(main.track)
	tricks(main.track)
	surges(main.track)
	drifts(main.track)
	drift_feel(main.track)
	recoveries(main.track)
	shoves(main.track)
	lanes(main.track)
	pace(main.track)
	finales(main.track)
	starts(main.track)
	can_can()
	saucer(main.track)
	check(main.state == main.TITLE, "écran titre")
	await fluency()
	quality()
	await options()
	await surfaces()
	await choose_piste()
	await tap(KEY_SPACE)
	check(main.state == main.SELECT and main.slots.size() == 1 and main.track.course.id == "quebec", "piste choisie, J1 choisit son bolide")
	await tapb(JOY_BUTTON_A)
	check(main.slots.size() == 2, "J2 (manette) rejoint")
	check(main.level == 1, "difficulté par défaut : moyen")
	await tap(KEY_W)
	check(main.level == 2, "difficulté : difficile")
	await tapb(JOY_BUTTON_DPAD_DOWN)
	await tapb(JOY_BUTTON_DPAD_DOWN)
	check(main.level == 0, "difficulté : facile (manette)")
	await tap(KEY_D)
	check(main.slots[0].kind == 1, "choix de la Soucoupe")
	await tap(KEY_SPACE)
	check(main.slots[0].ready and main.state == main.SELECT, "J1 prêt, on attend J2")
	await tapb(JOY_BUTTON_A)
	check(main.state == main.RACE and main.grid.get_child_count() == 2, "course lancée, 2 vues")
	var r1: Racer = main.race.racers[0]
	var r2: Racer = main.race.racers[1]
	for r in [r1, r2]:
		r.event.connect(func(k, rr, _x): seen[[rr.index, k]] = true)
	var g := 0
	while main.race.state == "count" and g < 600:
		await frames(1)
		g += 1
	check(main.race.state == "race", "3-2-1-GO")
	check(main.race.snow != null and main.race.snow._winds.size() == 2, "neige : branchée sur la course, un vent par vue")
	await frames(40)
	# on écarte les joueurs pour mesurer la direction sans bousculade
	r1.place_at(22.0, -4.0)
	r2.place_at(30.0, 4.0)
	for r in [r1, r2]:
		r.vel = r.fwd() * 30.0   # sans l'élan d'une bousculade précédente
	for i in [2, 3]:
		main.race.racers[i].place_at(100.0 + i * 4.0, -6.0)   # loin : ils viendraient bousculer
	# directions
	var y0 := r1.d
	key(KEY_D, true)
	await frames(20)
	key(KEY_D, false)
	check(r1.d > y0 + 0.3, "D dirige à droite (d %.1f -> %.1f)" % [y0, r1.d])
	var z0 := r2.d
	axis(JOY_AXIS_LEFT_X, -1.0)
	await frames(30)
	axis(JOY_AXIS_LEFT_X, 0.0)
	check(r2.d < z0 - 0.3 , "stick gauche dirige à gauche (d %.1f -> %.1f)" % [z0, r2.d])
	# saut
	while not (r1.grounded and r2.grounded):
		await frames(1)
	# A juste avant une crête : coup de pouce pris en compte à l'envol
	for r in [r1, r2]:
		r.place_at(238.0, -2.0 if r == r1 else 2.0)
		r.vel = r.fwd() * 48.0
	key(KEY_SPACE, true); btn(JOY_BUTTON_A, true)
	for i in 60:
		await frames(1)
		if i % 10 == 5:
			key(KEY_SPACE, i % 20 < 10); btn(JOY_BUTTON_A, i % 20 < 10)
	key(KEY_SPACE, false); btn(JOY_BUTTON_A, false)
	check(seen.has([0, "jump"]), "saut clavier")
	check(seen.has([1, "jump"]), "saut manette (A)")
	# Y / W en l'air
	for r in [r1, r2]:
		r.stun_t = 0.0
		r.place_at(CourseQuebec.FALL_A - 36.0, -2.0 if r == r1 else 2.0)
		r.vel = r.fwd() * 50.0
	key(KEY_W, true); btn(JOY_BUTTON_Y, true)
	for i in 70:
		await frames(1)
		if r1.tricking and r1._trick_t > 0.3:
			key(KEY_W, false)
		if r2.tricking and r2._trick_t > 0.3:
			btn(JOY_BUTTON_Y, false)
	key(KEY_W, false); btn(JOY_BUTTON_Y, false)
	await frames(60)
	check(seen.has([0, "trickstart"]), "figure clavier (W)")
	check(seen.has([1, "trickstart"]), "figure manette (Y)")
	for r in [r1, r2]:
		r.place_at(150.0, -2.0 if r == r1 else 2.0)
		r.vel = r.fwd() * 30.0
	await frames(5)
	await frames(50)
	# drift : Maj gauche + D / stick droit
	r1.stun_t = 0.0; r2.stun_t = 0.0
	key(KEY_D, true); key(KEY_SHIFT, true, KEY_LOCATION_LEFT); axis(JOY_AXIS_RIGHT_X, 1.0)
	await frames(12)
	check(r1.drift_dir == 1, "drift clavier (Maj gauche + D)")
	check(r2.drift_dir == 1, "drift stick droit")
	await frames(25)
	r1.charge = 0.8; r2.charge = 0.8; r1.stun_t = 0.0; r2.stun_t = 0.0
	key(KEY_SHIFT, false, KEY_LOCATION_LEFT); key(KEY_D, false); axis(JOY_AXIS_RIGHT_X, 0.0)
	await frames(3)
	check(r1.boost_t > 0.5 and r2.boost_t > 0.5, "relâcher donne le Drift Boost")
	axis(JOY_AXIS_TRIGGER_RIGHT, 1.0); axis(JOY_AXIS_LEFT_X, 0.8)
	await frames(12)
	check(r2.drift_dir == 1, "drift gâchette RT")
	axis(JOY_AXIS_TRIGGER_RIGHT, 0.0); axis(JOY_AXIS_LEFT_X, 0.0)
	# bonus
	for it in Race.ITEMS:
		for b in [JOY_BUTTON_X, JOY_BUTTON_RIGHT_SHOULDER]:
			r2.stun_t = 0.0
			r2.item = it
			await tapb(b)
			check(r2.item == "", "bonus %s via %s" % [it, "X" if b == JOY_BUTTON_X else "RB"])
	check(main.race.pickups.size() <= 4, "au plus 4 bonus sur la piste")
	# pause
	await tapb(JOY_BUTTON_START)
	var t0: float = main.race.time
	await frames(20)
	check(main.race.paused and main.race.time == t0, "pause")
	await tapb(JOY_BUTTON_START)
	check(not main.race.paused, "reprise")
	await rear_view(r1, r2)
	# aucun contrôle : l'arrivée doit rester atteignable
	g = 0
	while main.state == main.RACE and g < 60 * 80:
		await frames(1)
		g += 1
	check(main.state == main.RESULTS, "tableau des scores atteint")
	check(r1.finished and r2.finished, "joueurs arrivés (%.1f s, %.1f s)" % [r1.finish_time, r2.finish_time])
	var tot := 0
	for x in main.totals:
		tot += x
	check(tot == 22, "points 10/6/4/2 distribués")
	await frames(60)
	await tap(KEY_SPACE)
	check(main.state == main.RACE and main.round_no == 2, "revanche instantanée")
	# revanche terminée : on change de piste, à la manette, sans repasser par le titre
	main.race.over.emit(main.race._results())
	await frames(60)
	check(main.state == main.RESULTS, "tableau de la revanche")
	await tapb(JOY_BUTTON_Y)
	check(main.state == main.COURSE and main.slots.size() == 2, "changer de piste depuis le tableau, joueurs gardés")
	await tapb(JOY_BUTTON_DPAD_RIGHT)
	await tapb(JOY_BUTTON_A)
	await frames(6)
	check(main.state == main.SELECT and main.track.course.id == "montreal", "nouvelle piste chargée : %s" % main.track.course.place)
	await tapb(JOY_BUTTON_B)   # J2 se retire, puis J1 : retour au choix de la piste
	await tap(KEY_Q)
	check(main.state == main.COURSE and main.slots.size() == 1, "J1 recule des bolides vers le choix de la piste")
	await tap(KEY_SPACE)
	await frames(6)
	await tap(KEY_SPACE)
	check(main.state == main.RACE and main.race.track.course.id == "montreal", "course lancée sur la nouvelle piste")
	await tapb(JOY_BUTTON_START)
	await tapb(JOY_BUTTON_B)
	check(main.state == main.TITLE, "retour au titre depuis la pause")
	_end()

func _end() -> void:
	print("RÉSULTAT : %s" % ("tout passe" if fails == 0 else "%d échec(s)" % fails))
	get_tree().quit(1 if fails else 0)
