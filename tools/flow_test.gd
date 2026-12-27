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

## Chaque bonus caché doit être attrapable par un pilote qui le vise.
func pickups_reachable(t: Track) -> void:
	var kinds := {}
	for q in Track.PICKUPS:
		kinds[q[0]] = true
		var got := 0
		for k in 4:
			var rc := Race.new()
			rc.silent = true
			rc.set_process(false)
			main.world.add_child(rc)
			var e := []
			for i in 4:
				e.append({kind = (k + i) % 4, input = null})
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
		check(got >= 2, "bonus %s attrapable (%d traîneaux sur 4), unique" % [q[0], got])
	check(kinds.size() == 4 and Track.PICKUPS.size() == 4, "un seul exemplaire de chaque bonus")

## Aucun rebond : après une réception, le traîneau ne doit pas redécoller aussitôt.
func no_bounce(t: Track) -> void:
	for kind in 4:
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

## Chaque traîneau doit dominer nettement son domaine, à conditions identiques.
func strengths(t: Track) -> void:
	# [nom, champion, s0, s1, voie, vitesse d'entrée m/s, écart exigé sur le 2e]
	for z in [["virage du Château", 0, 352.0, 465.0, 5.0, 45.0, 6.0], ["départ", 1, 14.0, 55.0, 0.0, 0.0, 6.0],
			["poudreuse", 2, 1552.0, 1608.0, -6.8, 40.0, 6.0], ["chute Montmorency", 3, 1281.0, 1374.0, 0.0, 45.0, 6.0]]:
		var v := []
		for kind in 4:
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
		for i in 4:
			if i != z[1]:
				second = maxf(second, v[i])
		check(v[z[1]] > second + z[6], "atout %s : %d / %d / %d / %d km/h à la sortie" % [z[0], v[0], v[1], v[2], v[3]])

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
	check(main.state == main.TITLE, "écran titre")
	await tap(KEY_SPACE)
	check(main.state == main.SELECT and main.slots.size() == 1, "J1 (clavier) rejoint")
	await tapb(JOY_BUTTON_A)
	check(main.slots.size() == 2, "J2 (manette) rejoint")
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
	for i in [2, 3]:
		main.race.racers[i].place_at(13.0 + i, -6.0)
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
	key(KEY_SPACE, true); btn(JOY_BUTTON_A, true)
	await frames(4)
	key(KEY_SPACE, false); btn(JOY_BUTTON_A, false)
	check(seen.has([0, "jump"]), "saut clavier")
	check(seen.has([1, "jump"]), "saut manette (A)")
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
