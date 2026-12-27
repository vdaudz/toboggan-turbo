extends Node
## Test de bout en bout avec entrées simulées (clavier + manette) :
##   godot --headless --fixed-fps 60 res://tools/flow_test.tscn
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
			r.place_at(Track.START_S, 0.0)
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
	for q in Track.PICKUPS:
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
			rc.state = "race"
			var r := rc.racers[0]
			for o in rc.racers:
				o.locked = o != r
				rc.drivers[o].hunter = false
			var dr: AiDriver = rc.drivers[r]
			dr.hunter = true
			dr.lane = 0.0
			dr.shortcut = q[0] == "choco"
			for m in rc.snowmen:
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
	check(kinds.size() == 4 and Track.PICKUPS.size() == 4, "un seul exemplaire de chaque bonus")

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
			while r.s < Track.FINISH_S and time < 90.0:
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
	for z in [["tremplin du plongeon 3", 606.0, 0.0], ["tremplin du plongeon 4", 1516.0, 0.0], ["chute Montmorency", Track.FALL_A - 36.0, 0.0]]:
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
			while r._t < 14.0 and r.s < Track.FINISH_S - 20.0:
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
		r.place_at(Track.LANE_A - 6.0, t.lane_center(i))
		r.vel = r.fwd() * 45.0
	var kept := true
	var near := 99.0
	while rc.racers[0].s < Track.LANE_B - 1.0 and rc.racers[0]._t < 10.0:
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
		r.place_at(Track.LANE_A, 0.8)
		r.vel = r.fwd() * 60.0
		while r.s < Track.VILLAGE_B and r._t < 40.0:
			var w := t.half_width(r.s) - 2.5   # comme un bon pilote : loin des bandes
			r.in_steer = clampf((clampf(t.balance_d(r.s, r.speed()), -w, w) - r.d) * 0.3, -1.0, 1.0)
			r.tick(1.0 / 90.0, 0.0)
			if r.s < Track.SLIDE_B:
				fast.append(r.speed() * 3.6)
			elif r.s > Track.CHATEAU_S:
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
			r.place_at(Track.FALL_A - 36.0, 0.0)
			r.vel = r.fwd() * 50.0
			var fell := [false]
			r.event.connect(func(k, _r, _x): fell[0] = fell[0] or k == "wipeout")
			var boosted := false
			while r.s < Track.FALL_A + 150.0 and r._t < 8.0:
				r.in_trick = not r.grounded and (greedy or r._trick_t < 0.45)
				r.tick(1.0 / 90.0, 0.0)
				r.visual(1.0 / 90.0)
				if greedy and r.grounded and r._t > 0.8 and fell[0]:
					break
				boosted = boosted or (r.style > 0 and r.boost_t > 0.0)
			res.append([r.style, fell[0], boosted])
			r.free()
		var flip: bool = SledModels.TURN[kind] > 0.0
		check(res[0][0] > 0 and not res[0][1] and res[0][2] and (res[1][1] or flip), "figure %s : relâchée à temps +%d, entêtée %s" % [SledModels.TRICKS[kind], res[0][0], "chute" if res[1][1] else "tour bouclé par chance (+%d)" % res[1][0]])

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
			["poudreuse", 2, Track.TUNNEL_A, Track.TUNNEL_B - 2.0, -6.8, 40.0, 6.0], ["chute Montmorency", 3, Track.FALL_A + 1.0, Track.FALL_A + 94.0, 0.0, 45.0, 20.0]]:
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
	for q in Track.ICE:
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

func _ready() -> void:
	seed(3)
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await frames(5)
	main.devices[0] = PlayerInput.new(0)
	pickups_reachable(main.track)
	ice_boosts(main.track)
	no_bounce(main.track)
	strengths(main.track)
	flights(main.track)
	tricks(main.track)
	drifts(main.track)
	shoves(main.track)
	lanes(main.track)
	pace(main.track)
	finales(main.track)
	starts(main.track)
	can_can()
	saucer(main.track)
	check(main.state == main.TITLE, "écran titre")
	await tap(KEY_SPACE)
	check(main.state == main.SELECT and main.slots.size() == 1, "J1 (clavier) rejoint")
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
		r.place_at(Track.FALL_A - 36.0, -2.0 if r == r1 else 2.0)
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
	await tapb(JOY_BUTTON_START)
	await tapb(JOY_BUTTON_B)
	check(main.state == main.TITLE, "retour au titre depuis la pause")
	print("RÉSULTAT : %s" % ("tout passe" if fails == 0 else "%d échec(s)" % fails))
	get_tree().quit(1 if fails else 0)
