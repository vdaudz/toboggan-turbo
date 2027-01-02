class_name Banc
extends Control
## Banc d'essai (F4 à l'écran titre, ou -- --perf) : joue seul les cinq pistes à 1 puis 4 vues et rend un tableau à coller.
## Quatre extraits de 5 s par course, répartis du haut au bas de la piste ; la première seconde de chacun n'est pas comptée.

const VIEWS := [1, 4]
const GOAL := {1: 60.0, 4: 30.0}     # FPS visés : docs/specs/arcade-mid-poly.md
const STARTS := [2.0, 11.0, 20.0, 29.0]
const SIZE := Vector2i(1600, 900)
const SEED := 5
const WARM := 1.0        # s : le temps que la neige vole et que les shaders soient prêts

var main: Node
var shot := 5.0          # durée d'un extrait, s
var rows := []           # {piste, vues, fps, ms, p95, gpu, tri, draws, verdict, worst}
var done := false
var report := ""
var path := ""
var _stop := false
var _old := {}

func run() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_old = {shown = main.diag.shown, vsync = DisplayServer.window_get_vsync_mode(), mode = DisplayServer.window_get_mode(), size = DisplayServer.window_get_size(),
		at = DisplayServer.window_get_position(), piste = main.piste, fps = Engine.max_fps}
	main.diag.shown = true
	await _window()
	var n := 0
	for i in Courses.IDS.size():
		main.load_piste(i)
		for v in VIEWS:
			n += 1
			main.diag.note = "Banc d'essai %d sur %d  ·  %s, %d vue%s  ·  Échap : arrêter" % [n, Courses.IDS.size() * VIEWS.size(), main.track.course.place, v, "s" if v > 1 else ""]
			main.bench_race(v)
			var images := []
			var worst := {p95 = -1.0}   # l'extrait qui saccade le plus
			for t in STARTS:
				main.skip_to(t)
				if not await _pause(minf(WARM, shot * 0.2) * (2.0 if t == STARTS[0] else 1.0)):
					return _close()
				main.diag.start()
				if not await _pause(shot - minf(WARM, shot * 0.2)):
					return _close()
				var part := Diag.summary(main.diag.log)
				if part.p95 > worst.p95:
					worst = {p95 = part.p95, at = t, gpu = Diag.centile(main.diag.log.map(func(k): return k.gpu), 0.95)}
				images.append_array(main.diag.log)
				main.diag.stop()
			var q := Diag.summary(images)
			q.piste = main.track.course.place
			q.vues = v
			q.worst = worst
			q.verdict = verdict(q, GOAL[v])
			rows.append(q)
	_finish()

## Laisse tourner le jeu ; faux si on arrête le banc.
func _pause(s: float) -> bool:
	var end := Time.get_ticks_usec() + int(s * 1e6)
	var n := 0
	while Time.get_ticks_usec() < end or n < 3:
		await get_tree().process_frame
		n += 1
		if _stop:
			return false
	return true

## Mêmes conditions partout : 1600x900 et aucune limite d'images. Un écran trop petit reste en plein écran.
func _window() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var screen := DisplayServer.screen_get_size()
	if not Engine.is_embedded_in_editor():
		if screen.x > SIZE.x and screen.y > SIZE.y + 60:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_size(SIZE)
			DisplayServer.window_set_position(DisplayServer.screen_get_position() + (screen - SIZE) / 2)
		else:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	for i in 10:   # le système met quelques images à redimensionner
		await get_tree().process_frame

## « tenu » : même les saccades restent sous la limite ; « juste » : seulement l'image ordinaire.
static func verdict(q: Dictionary, goal: float) -> String:
	if q.p95 <= 1000.0 / goal:
		return "tenu"
	return "juste" if q.ms <= 1000.0 / goal else "manqué"

func stop() -> void:
	if done:
		_close()
	_stop = true

func _finish() -> void:
	done = true
	report = table()
	print(report)
	DirAccess.make_dir_recursive_absolute("user://mesures")
	path = "user://mesures/banc-%s.txt" % Time.get_datetime_string_from_system().replace(":", "-")
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(report)
		f.close()
	if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		DisplayServer.clipboard_set(report)
	main.diag.note = ""
	main.diag.shown = false
	queue_redraw()
	if main.quit_after_bench:
		get_tree().quit()

func _close() -> void:
	main.diag.note = ""
	main.diag.shown = _old.shown
	main.diag.stop()
	DisplayServer.window_set_vsync_mode(_old.vsync)
	Engine.max_fps = _old.fps
	if not Engine.is_embedded_in_editor():
		DisplayServer.window_set_mode(_old.mode)
		if _old.mode == DisplayServer.WINDOW_MODE_WINDOWED:
			DisplayServer.window_set_size(_old.size)
			DisplayServer.window_set_position(_old.at)
	main.end_bench(_old.piste)
	queue_free()

# ------------------------------------------------------------ tableau

func machine() -> Array:
	var px := get_viewport().get_visible_rect().size
	var card := RenderingServer.get_video_adapter_name()
	return ["Toboggan Turbo %s%s, banc du %s" % [ProjectSettings.get_setting("application/config/version"), commit(), Time.get_datetime_string_from_system(false, true)],
		"%s %s, %s, %.0f Go" % [OS.get_distribution_name(), OS.get_version(), OS.get_processor_name(), OS.get_memory_info().physical / 1073741824.0],
		"%s, OpenGL %s" % [card if card != "" else "Carte inconnue", RenderingServer.get_video_adapter_api_version()],
		"%d x %d%s, profil %s, 4 extraits de %s s par course" % [px.x, px.y, " (fenêtre intégrée à Godot)" if Engine.is_embedded_in_editor() else "", Options.describe(), String.num(shot, 1).replace(".0", "").replace(".", ",")]]

## Version exacte du code quand on lance depuis le dépôt ; rien dans un exécutable.
static func commit() -> String:
	var head := FileAccess.get_file_as_string("res://.git/HEAD").strip_edges()
	if head.begins_with("ref: "):
		head = FileAccess.get_file_as_string("res://.git/" + head.trim_prefix("ref: ")).strip_edges()
	return " (%s)" % head.left(7) if head.length() == 40 else ""

const HEAD := ["Piste", "Vues", "FPS", "Image", "Pire 5 %", "Pire moment", "Carte", "Triangles", "Dessins", "Visé", "Verdict"]

## Où ça saccade le plus, et le temps de la carte à ce moment : proche du pire 5 %, c'est l'image qui coûte.
static func moment(w: Dictionary) -> String:
	return "à %.0f s%s" % [w.at, ", carte %.1f ms" % w.gpu if w.gpu > 0.0 else ""]

static func cells(q: Dictionary) -> Array:
	return [q.piste, str(q.vues), "%.0f" % q.fps, "%.1f ms" % q.ms, "%.1f ms" % q.p95, moment(q.worst), Diag.gpu_text(q.gpu), "%.2f M" % (q.tri / 1e6), "%d" % q.draws, "%.0f" % GOAL[q.vues], q.verdict].map(func(s): return s.replace(".", ","))

func table() -> String:
	var out := machine() + ["", "| " + " | ".join(HEAD) + " |", "|" + " :-- |".repeat(HEAD.size())]
	for q in rows:
		out.append("| " + " | ".join(cells(q)) + " |")
	return "\n".join(out) + "\n"

func _draw() -> void:
	if not done:
		return
	var u := minf(size.y / 900.0, size.x / 1600.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color(Hud.NAVY, 0.94))
	Hud.text(self, Hud.F, Vector2(size.x * 0.5, 92 * u), "BANC D'ESSAI", 68 * u, Hud.GOLD, 1)
	var x0 := size.x * 0.5 - 700 * u
	var info := machine()
	for i in info.size():
		Hud.text(self, Hud.FB, Vector2(x0, (138 + i * 28) * u), info[i], 21 * u, Color("bcd3e8"), 0)
	var xs := [0, 170, 238, 304, 414, 530, 765, 910, 1034, 1144, 1220]
	for k in HEAD.size():
		Hud.text(self, Hud.FB, Vector2(x0 + xs[k] * u, 288 * u), HEAD[k], 22 * u, Hud.GOLD, 0)
	for i in rows.size():
		var y := 306 + i * 42
		if i % 4 < 2:
			draw_rect(Rect2(x0 - 14 * u, y * u, 1428 * u, 42 * u), Color(1, 1, 1, 0.06))
		var c := cells(rows[i])
		for k in c.size():
			var col := Color.WHITE
			if k == c.size() - 1:
				col = {tenu = Color("6fd08c"), juste = Hud.GOLD}.get(c[k], Color("ff8b7a"))
			Hud.text(self, Hud.FB, Vector2(x0 + xs[k] * u, (y + 30) * u), c[k], 23 * u, col, 0)
	Hud.text(self, Hud.FB, Vector2(size.x * 0.5, 782 * u), "Tableau copié : colle-le dans la conversation." if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD) else "Tableau enregistré :", 30 * u, Color.WHITE, 1)
	Hud.text(self, Hud.FB, Vector2(size.x * 0.5, 818 * u), ProjectSettings.globalize_path(path), 19 * u, Color("bcd3e8"), 1)
	Hud.text(self, Hud.FB, Vector2(size.x * 0.5, 862 * u), "A / Espace / Entrée : écran titre", 26 * u, Color("cfe5f4"), 1)
