extends Node
## Flux du jeu : titre -> choix de la piste -> choix des traîneaux -> descente -> pointage -> revanche.

const POINTS := [10, 6, 4, 2]

enum { TITLE, SELECT, RACE, RESULTS, COURSE, BANC }

var state := TITLE
var world: Node3D
var track: Track
var piste := 0            # piste chargée (Courses.IDS)
var pick := 0             # piste survolée à l'écran de choix
var sets := {}            # pistes déjà construites : numéro -> {root, track}
var _load_wait := 0       # images à attendre avant de construire (le temps d'afficher « Chargement »)
var race: Race
var devices := {}          # dev -> PlayerInput
var slots := []            # joueurs inscrits : {input, kind, ready}
var totals := [0, 0, 0, 0]
var style_totals := [0, 0, 0, 0]
var round_no := 0
var cpu_kinds := range(SledModels.NAMES.size())
var level := 1            # difficulté des CPU : 0 facile, 1 moyen, 2 difficile
var last_results: Array = []
var style_results: Array = []
var grid: Control
var overlay: Overlay
var options: OptionsScreen  # O ou Y, au titre et en pause
var diag := Diag.new()     # F3 : FPS et coût de l'image
var bench: Banc            # F4, à l'écran titre : banc d'essai
var quit_after_bench := false
var _auto := 0
var _shots := []
var _shot_dir := ""
var _clock := 0.0
var _from := 0.0        # --from=s : la démo commence à ce moment de la course
var _seed := -1         # --seed=N : même course à chaque lancement (clips de tools/clips.sh)
var _busy := false

func _ready() -> void:
	Hud.fonts()
	process_mode = Node.PROCESS_MODE_ALWAYS
	Options.start(OS.get_cmdline_user_args(), DisplayServer.get_name() == "headless")
	Qualite.now = Options.quality()
	world = Node3D.new()
	add_child(world)
	if "--sim" in " ".join(OS.get_cmdline_user_args()):   # réglage : la piste seule, sans décor
		track = Track.new(Courses.make(maxi(0, Courses.from_args())))
		world.add_child(track)
	else:
		load_piste(maxi(0, Courses.from_args()))
	var layer := CanvasLayer.new()
	add_child(layer)
	grid = Control.new()
	grid.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(grid)
	overlay = Overlay.new()
	overlay.main = self
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(overlay)
	options = OptionsScreen.new()
	options.main = self
	options.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(options)
	diag.main = self
	add_child(diag)
	Qualite.now.shadows()
	Engine.max_fps = Options.fps()
	get_viewport().disable_3d = true
	get_viewport().size_changed.connect(_fit)
	for d in [PlayerInput.KB1, PlayerInput.KB2]:
		devices[d] = PlayerInput.new(d)
	var page := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--auto="):
			_auto = int(a.get_slice("=", 1))
		elif a.begins_with("--shots="):   # dossier:t1,t2,...
			var v := a.trim_prefix("--shots=")
			_shot_dir = v.get_slice(":", 0)
			for x in v.get_slice(":", 1).split(","):
				_shots.append(float(x))
		elif a.begins_with("--from="):
			_from = float(a.get_slice("=", 1))
		elif a.begins_with("--seed="):
			_seed = int(a.get_slice("=", 1))
			seed(_seed)
		elif a.begins_with("--sim="):
			_simulate(int(a.get_slice("=", 1)))
			return
		elif a.begins_with("--page="):
			page = a.get_slice("=", 1)
	if _auto > 0:
		start_race()
	elif page == "options":
		_goto_title()
		options.open()
	elif page == "course":
		_goto_title()
		slots.append({input = PlayerInput.new(-1), kind = 0, ready = false})
		_goto_course()
	elif page == "select" or page == "results":
		_goto_title()
		for i in 3:
			slots.append({input = PlayerInput.new([-1, -2, 0][i]), kind = i + (4 if "--new" in OS.get_cmdline_user_args() else 0), ready = i == 1})
		_goto_select()
		if page == "results":
			start_race()
			race.time = 21.3
			for i in 4:
				race.racers[i].place = i + 1
				race.racers[i].finish_time = 20.4 + i * 0.61
				race.racers[i].style = [180, 540, 0, 320][i]
			_on_over(race.racers.duplicate())
	else:
		_goto_title()
	for a in OS.get_cmdline_user_args():   # banc d'essai sans toucher au clavier ; --perf=0.5 : extraits de 0,5 s
		if a == "--perf" or a.begins_with("--perf="):
			quit_after_bench = true
			start_bench(float(a.get_slice("=", 1)) if "=" in a else 5.0)

func _input(e: InputEvent) -> void:
	InputLocations.feed(e)
	if e is InputEventKey and e.pressed and not e.echo:
		if e.physical_keycode == KEY_F11:
			var m := DisplayServer.window_get_mode()
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if m == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
		elif e.physical_keycode == KEY_F3:
			if state != BANC:
				diag.toggle()
		elif e.physical_keycode == KEY_F4 and not e.alt_pressed:   # Alt+F4 ferme la fenêtre
			if state == TITLE and not options.visible:
				start_bench()
		elif e.physical_keycode == KEY_M:
			Sfx.music_on = not Sfx.music_on
			Sfx.music(true)

func _process(dt: float) -> void:
	_clock += dt
	# captures : avance la course sans rendu jusqu'à ~1,2 s avant chaque image
	while state == RACE and race and not _shots.is_empty() and _shots[0] - _clock > 1.2 and race.state != "over":
		race.step(1.0 / 30.0)
		_clock += 1.0 / 30.0
	if _from > 0.0 and state == RACE and race:
		skip_to(_from)
		_from = 0.0
	for j in Input.get_connected_joypads():
		if not devices.has(j):
			devices[j] = PlayerInput.new(j)
	for d in devices:
		devices[d].update()
	if _busy:
		return
	if options.visible:   # rien d'autre n'écoute les touches ; la course du titre continue derrière
		options.control(devices)
		return
	match state:
		TITLE: _title()
		COURSE: _course()
		SELECT: _select()
		RACE: _race()
		RESULTS: _on_results()
		BANC:
			if _any("pause") or (bench.done and (_any("ok") or _any("back"))):
				bench.stop()
	# captures : on ne dessine que la dernière seconde avant chacune (exige --fixed-fps) ; il la faut entière, car les
	# particules n'avancent que sur les images dessinées
	if not _shots.is_empty():
		RenderingServer.render_loop_enabled = _shots[0] - _clock < 1.2
	if not _shots.is_empty() and _clock >= _shots[0]:
		if race:
			print("RENDU s=%.0f triangles=%d appels=%d" % [race.racers[0].s, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		var t: float = _shots.pop_front()
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/shot_%05.1f.png" % [_shot_dir, t])
		if _shots.is_empty():
			get_tree().quit()

## Avance la course sans la dessiner jusqu'à ce moment.
func skip_to(t: float) -> void:
	while race.time < t and race.state != "over":
		race.step(1.0 / 60.0)
	for c in race.cams:
		c.first = true
	for h in race.huds.values():   # messages lancés pendant l'avance rapide
		h._pops.clear()

func _any(a: String) -> PlayerInput:
	for d in devices:
		if devices[d].just(a):
			return devices[d]
	return null

## Choix du joueur, appliqués à ce qui est déjà à l'écran.
func apply_options() -> void:
	Qualite.use(Options.quality(), self)
	Engine.max_fps = Options.fps()
	if race and race.snow:
		race.snow.show_wind(Options.wind())

# ------------------------------------------------------------ états

func _goto_title() -> void:
	state = TITLE
	slots.clear()
	totals = [0, 0, 0, 0]; style_totals = [0, 0, 0, 0]
	round_no = 0
	_demo_race()
	Sfx.quiet()
	Sfx.music(true)

func _demo_race() -> void:
	cpu_kinds.shuffle()
	_new_race(range(4).map(func(i): return {kind = cpu_kinds[i], input = null}), true)
	race.over.connect(func(_r): _demo_race.call_deferred())
	_views([race.racers[randi() % 4]], false)

func _title() -> void:
	var p := _any("ok")
	if p:
		Sfx.play("ui")
		slots.append({input = p, kind = 0, ready = false})
		_goto_course()
	elif _any("options"):
		options.open()
	elif devices[PlayerInput.KB1].just("pause"):
		get_tree().quit()

## Met une piste en scène ; chacune n'est construite qu'une fois.
func load_piste(i: int) -> void:
	if track and piste == i:
		return
	if sets.has(piste):
		world.remove_child(sets[piste].root)
	piste = i
	if not sets.has(i):
		var r := Node3D.new()
		var t := Track.new(Courses.make(i))
		r.add_child(t)
		t.build_meshes()
		t.course.build(r, t)
		sets[i] = {root = r, track = t}
		Qualite.now.dress(r)
	world.add_child(sets[i].root)
	track = sets[i].track

func _goto_course() -> void:
	state = COURSE
	pick = piste
	_load_wait = 0
	_clear_race()
	overlay.drop_previews()
	overlay.t0 = 0.0
	Sfx.music(true)

func _course() -> void:
	if _load_wait > 0:
		_load_wait -= 1
		if _load_wait == 0:
			load_piste(pick)
			_goto_select()
		return
	for d in devices:
		var p: PlayerInput = devices[d]
		if p.just("left") or p.just("right"):
			pick = posmod(pick + (1 if p.just("right") else -1), Courses.IDS.size())
			Sfx.play("ui")
		elif p.just("ok"):
			Sfx.play("pickup")
			if _slot_of(p) < 0 and slots.size() < 4:
				slots.append({input = p, kind = slots.size() % 4, ready = false})
			_load_wait = 3
			return
		elif p.just("back"):
			Sfx.play("drop")
			_goto_title()
			return

func loading() -> bool:
	return _load_wait > 0

func _goto_select() -> void:
	state = SELECT
	_clear_race()
	overlay.build_previews()
	Sfx.music(true)

func _slot_of(p: PlayerInput) -> int:
	for i in slots.size():
		if slots[i].input == p:
			return i
	return -1

func _select() -> void:
	for d in devices:
		var p: PlayerInput = devices[d]
		var i := _slot_of(p)
		if i < 0:
			if p.just("ok") and slots.size() < 4:
				slots.append({input = p, kind = slots.size() % 4, ready = false})
				Sfx.play("pickup")
			continue
		var sl: Dictionary = slots[i]
		if slots.size() < 4 and (p.just("up") or p.just("down")):
			level = clampi(level + (1 if p.just("up") else -1), 0, 2)
			Sfx.play("ui")
		if not sl.ready:
			if p.just("left") or p.just("right"):
				sl.kind = posmod(sl.kind + (1 if p.just("right") else -1), SledModels.NAMES.size())
				Sfx.play("ui")
			if p.just("ok"):
				sl.ready = true
				Sfx.play("pickup")
			elif p.just("back"):
				slots.remove_at(i)
				Sfx.play("drop")
				if slots.is_empty():   # J1 recule : on revient au choix de la piste
					slots.append({input = p, kind = sl.kind, ready = false})
					_goto_course()
				return
		elif p.just("back"):
			sl.ready = false
			Sfx.play("drop")
	for sl in slots:
		if not sl.ready:
			return
	if not slots.is_empty():
		totals = [0, 0, 0, 0]; style_totals = [0, 0, 0, 0]
		round_no = 0
		cpu_kinds.shuffle()
		start_race()

func start_race() -> void:
	state = RACE
	round_no += 1
	overlay.drop_previews()
	var e := []
	for i in 4:
		if i < slots.size():
			e.append({kind = slots[i].kind, input = slots[i].input})
		else:
			e.append({kind = cpu_kinds[i], input = null})
	for a in OS.get_cmdline_user_args():   # test visuel : --kind=N, traîneau du pilote suivi
		if a.begins_with("--kind="):
			e[0].kind = int(a.get_slice("=", 1))
		elif a.begins_with("--kinds="):   # les quatre : --kinds=4,5,6,7
			var q := a.get_slice("=", 1).split(",")
			for i in q.size():
				e[i].kind = int(q[i])
	_new_race(e, false)
	race.over.connect(_on_over)
	var v := []
	var n := slots.size() if _auto == 0 else _auto
	for i in n:
		v.append(race.racers[i])
	if n == 3:
		v.append(race.racers[3])
	_views(v, true)
	if "--pipe" in OS.get_cmdline_user_args():   # test visuel des quarter-pipes
		race.drivers[race.racers[0]].showoff = 1.0
	if "--trick" in OS.get_cmdline_user_args():   # test visuel des figures
		race.drivers[race.racers[0]].trickster = 1.0
	if "--cut" in OS.get_cmdline_user_args():   # test visuel du raccourci
		for r in race.drivers:
			race.drivers[r].shortcut = true
	Sfx.music(true)

# ------------------------------------------------------------ banc d'essai

func start_bench(shot := 5.0) -> void:
	state = BANC
	bench = Banc.new()
	bench.main = self
	bench.shot = shot
	overlay.get_parent().add_child(bench)
	bench.run()

## Une course de CPU, toujours la même, sur `n` vues.
func bench_race(n: int) -> void:
	var old := [_auto, _seed]
	_auto = n
	_seed = Banc.SEED
	seed(_seed)
	cpu_kinds = range(SledModels.NAMES.size())
	start_race()
	race.over.disconnect(_on_over)
	_auto = old[0]
	_seed = old[1]
	state = BANC

func end_bench(back_to: int) -> void:
	bench = null
	randomize()
	_clear_race()
	load_piste(back_to)
	_goto_title()

func _new_race(entries: Array, demo: bool) -> void:
	_clear_race()
	race = Race.new()
	race.silent = demo
	race.attract = demo
	world.add_child(race)
	race.setup(track, entries, _seed if _seed >= 0 else (randi() if _shots.is_empty() else 5), 2 if demo or _auto > 0 else level)

func _clear_race() -> void:
	for c in grid.get_children():
		grid.remove_child(c)
		c.queue_free()
	if race:
		race.set_process(false)
		race.queue_free()
		race = null
	Sfx.quiet()

func _views(rs: Array, with_hud: bool) -> void:
	for r in rs:
		var box := SubViewportContainer.new()
		box.stretch = true
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		grid.add_child(box)
		var vp := SubViewport.new()
		vp.world_3d = get_viewport().world_3d
		Qualite.now.view(vp, rs.size())
		vp.audio_listener_enable_3d = false
		box.add_child(vp)
		var hud: Hud = null
		if with_hud:
			hud = Hud.new()
			hud.set_anchors_preset(Control.PRESET_FULL_RECT)
			box.add_child(hud)
		race.add_view(r, vp, hud)
	_fit()

func _fit() -> void:
	var sz := get_viewport().get_visible_rect().size
	var n := grid.get_child_count()
	for i in n:
		var c := grid.get_child(i) as SubViewportContainer
		var r := Rect2(Vector2.ZERO, sz)
		if n == 2:
			r = Rect2(sz.x * 0.5 * i, 0, sz.x * 0.5, sz.y)
		elif n > 2:
			r = Rect2(sz.x * 0.5 * (i % 2), sz.y * 0.5 * (i / 2), sz.x * 0.5, sz.y * 0.5)
		if n > 1:
			r = r.grow(-1.5)
		c.position = r.position
		c.size = r.size
		for q in c.get_children():
			if q is Hud:
				q.set_deferred("size", r.size)

func _race() -> void:
	var p: PlayerInput = null
	for d in devices:
		if devices[d].just("pause"):
			p = devices[d]
	if p:
		race.paused = not race.paused
		Sfx.quiet()
		Sfx.play("ui")
	if race.paused:
		if _any("options"):
			options.open()
		elif _any("back"):
			_goto_title()
		return
	race.poll_buttons()

func _on_over(res: Array) -> void:
	last_results = []
	for r in res:
		totals[r.index] += POINTS[r.place - 1]
		style_totals[r.index] += r.style
		last_results.append({name = "J%d" % (r.index + 1) if r.is_human else "CPU %d" % (r.index + 1), color = r.color, kind = r.kind,
			place = r.place, time = r.finish_time if r.finished and not r.out else -1.0, out = r.out, pts = POINTS[r.place - 1], total = totals[r.index], style = r.style, style_total = style_totals[r.index], prize = false})
	# classement de style, distinct de la course : le premier reçoit le Prix du style
	style_results = last_results.duplicate()
	style_results.sort_custom(func(a, b): return a.style > b.style or (a.style == b.style and a.place < b.place))
	style_results[0].prize = style_results[0].style > 0
	Sfx.quiet()
	overlay.t0 = 0.0
	state = RESULTS

func _on_results() -> void:
	if overlay.t0 < 0.6:
		return
	if _any("ok"):
		Sfx.play("ui")
		start_race()
	elif _any("trick") and not slots.is_empty():
		Sfx.play("ui")
		for sl in slots:
			sl.ready = false
		_goto_course()
	elif _any("back"):
		Sfx.play("ui")
		for sl in slots:
			sl.ready = false
		if slots.is_empty():
			_goto_title()
		else:
			_goto_select()

# ------------------------------------------------------------ réglage : N courses sans rendu

func _simulate(n: int) -> void:
	_busy = true
	Sfx.music(false)
	var nk := SledModels.NAMES.size()
	var sums := []
	var wins := []
	var runs := []
	var prof := []
	for i in nk:
		sums.append(0.0)
		wins.append(0)
		runs.append(0)
		prof.append([0.0, 0.0, 0.0, 0.0])
	var s0 := 0
	var lv := -1          # --level=N : un pilote type « bon joueur » contre 3 CPU de ce niveau
	var ref := [0, 0.0]   # victoires et avance moyenne de ce pilote
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seed0="):
			s0 = int(a.get_slice("=", 1))
		elif a.begins_with("--level="):
			lv = int(a.get_slice("=", 1))
	for q0 in n:
		var q := q0 + s0
		race = Race.new()
		race.silent = true
		race.set_process(false)
		world.add_child(race)
		var kinds := range(nk)   # 4 traîneaux différents, tirés au sort
		seed(q)
		kinds.shuffle()
		var e := []
		for i in 4:
			e.append({kind = kinds[i], input = null})
		race.setup(track, e, q * 31 + 3, maxi(lv, 0) if lv >= 0 else 2)
		if lv >= 0:
			var hero := race.racers[q % 4]
			race.drivers[hero] = AiDriver.new(hero, race, q * 17 + 5, 2)
			race.drivers[hero].aggro = 0.0
			hero.is_human = true
		var log := {}
		for r in race.racers:
			log[r] = {}
			r.event.connect(func(k, rr, _x): log[rr][k] = log[rr].get(k, 0) + 1)
			if "--cut" in OS.get_cmdline_user_args():
				race.drivers[r].shortcut = true
		if "--passive" in OS.get_cmdline_user_args():
			race.drivers[race.racers[0]].passive = true
		var m := {}
		for r in race.racers:
			m[r] = [0.0, 0.0, 0.0, 0.0]
		var guard := 0
		while race.state != "over" and guard < 60 * 60:
			race.step(1.0 / 60.0)
			guard += 1
			for r in race.racers:
				m[r][0] = maxf(m[r][0], r.speed() * 3.6)
				if m[r][1] == 0.0 and r.s > 50.0:
					m[r][1] = race.time
				if absf(track.bank_at(r.s)) > 0.6 and not r.finished:
					m[r][2] += 1.0 / 60.0
				elif track.grade_at(r.s) > 0.4 and not r.finished:
					m[r][3] += 1.0 / 60.0
				if r.s > track.course.ramp_a + 65.0 and track.on_shortcut(r.s, r.d):
					log[r]["REMPART"] = 1
				if "--trace" in OS.get_cmdline_user_args() and r.index == 0 and guard % 6 == 0 and r.s > 40 and r.s < track.length - 40:
					print("s %.0f d %.1f w %.1f edge %.1f bal %.1f y-g %.1f steer %.1f v %.0f" % [r.s, r.d, track.half_width(r.s), track.right_edge(r.s), track.balance_d(r.s, r.speed()), r.pos.y - track.height(r.s, r.d), r.in_steer, r.speed()])
		var line := "course %d : " % q
		for r in race.racers:
			for i in 4:
				prof[r.kind][i] += m[r][i]
			runs[r.kind] += 1
			sums[r.kind] += r.finish_time if r.finished and not r.out else 60.0
			if r.place == 1:
				wins[r.kind] += 1
			line += "[%s %de %.2f %s] " % [["TROIS", "SOUC", "TRAINE", "SKEL", "SNOWR", "TROTT", "TUBE", "BOB", "LUGE"][r.kind], r.place, -1.0 if r.out else r.finish_time, str(log[r]).replace("\"", "").replace(" ", "")]
		if lv >= 0:
			var hero := race.racers[q % 4]
			var best := 99.0
			for r in race.racers:
				if r != hero and r.finished and not r.out:
					best = minf(best, r.finish_time)
			ref[0] += 1 if hero.place == 1 else 0
			ref[1] += (best - hero.finish_time) / n
			if q == s0 + n - 1:
				print("JOUEUR TYPE contre %s : %d/%d victoires, avance %.2f s" % [AiDriver.LEVELS[lv], ref[0], n, ref[1]])
		print(line, "bousculades %d" % race.bumps)
		race.free()
		race = null
	for i in nk:
		var c := maxf(1.0, runs[i])
		print("%-18s pointe %3.0f km/h | départ 0-50 m %.2f s | virages %.2f s | plongeons %.2f s | courses %d | total %.2f | victoires %d" % [SledModels.NAMES[i], prof[i][0] / c, prof[i][1] / c, prof[i][2] / c, prof[i][3] / c, runs[i], sums[i], wins[i]])
	get_tree().quit()
