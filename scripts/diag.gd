class_name Diag
extends CanvasLayer
## Mesure de la fluidité : panneau F3, et relevé des images pour le banc d'essai (banc.gd). Éteint, il ne fait rien.

const REFRESH := 0.5      # s entre deux mises à jour du panneau
const SPAN := 5000.0      # durée couverte par le panneau, ms

var main: Node
var shown := false:
	set(v):
		shown = v
		_switch()
var note := ""            # ligne de tête, pendant le banc
var rec := false          # le banc garde toutes les images
var log := []             # {ms, gpu, tri, draws} : une entrée par image
var _last := 0            # heure de l'image précédente, µs ; 0 : aucune
var _wait := 0.0
var _parts := []          # texte du panneau, coupé aux largeurs étroites
var _timed := {}          # vues dont la carte chronomètre le dessin
var _panel := Control.new()

func _ready() -> void:
	layer = 100
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.draw.connect(_draw_panel)
	add_child(_panel)
	_switch()

func toggle() -> void:
	shown = not shown

func start() -> void:
	log.clear()
	rec = true
	_switch()

func stop() -> void:
	rec = false
	_switch()

func _switch() -> void:
	visible = shown
	var on := shown or rec
	if on == is_processing():
		return
	set_process(on)
	_last = 0
	_wait = 0.0
	if not on:
		log.clear()
		for rid in _views():
			RenderingServer.viewport_set_measure_render_time(rid, false)
	_timed.clear()

## Tout ce qui se dessine : la fenêtre, chaque vue, et les miroirs ouverts.
func _views() -> Array:
	var out := [get_viewport().get_viewport_rid()]
	for box in main.grid.get_children():
		for q in box.get_children():
			if q is SubViewport:
				out.append(q.get_viewport_rid())
			elif q is Hud and q.mirror and q.mirror.render_target_update_mode != SubViewport.UPDATE_DISABLED:
				out.append(q.mirror.get_viewport_rid())
	return out

func _process(_dt: float) -> void:
	var now := Time.get_ticks_usec()
	var gpu := 0.0
	for rid in _views():
		if not _timed.has(rid):
			_timed[rid] = true
			RenderingServer.viewport_set_measure_render_time(rid, true)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
	if _last > 0:
		log.append({ms = (now - _last) / 1000.0, gpu = gpu,
			tri = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
			draws = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)})
		_wait -= log[-1].ms / 1000.0
	_last = now
	if shown and _wait <= 0.0 and not log.is_empty():
		_wait = REFRESH
		_refresh()

func _refresh() -> void:
	var ms := 0.0
	var i := log.size()
	while i > 0 and ms < SPAN:
		i -= 1
		ms += log[i].ms
	var q := summary(log.slice(i))
	if not rec:
		log = log.slice(i)
	_parts = ["profil %s" % Qualite.now.title, "%.0f FPS" % q.fps, "image %.1f ms" % q.ms, "pire 5 %% : %.1f ms" % q.p95, "carte %s" % gpu_text(q.gpu),
		"%.2f M triangles" % (log[-1].tri / 1e6), "%d dessins" % log[-1].draws, "%.0f Mo vidéo" % video_mb(), "%d particules" % particles()]
	_panel.queue_redraw()

# ------------------------------------------------------------ chiffres

## Valeur sous laquelle tombe la part `k` des images.
static func centile(v: Array, k: float) -> float:
	if v.is_empty():
		return 0.0
	var s := v.duplicate()
	s.sort()
	return s[clampi(ceili(k * s.size()) - 1, 0, s.size() - 1)]

static func summary(images: Array) -> Dictionary:
	var ms := centile(images.map(func(q): return q.ms), 0.5)
	return {n = images.size(), ms = ms, fps = 1000.0 / maxf(ms, 0.001),
		p95 = centile(images.map(func(q): return q.ms), 0.95),
		gpu = centile(images.map(func(q): return q.gpu), 0.5),
		tri = centile(images.map(func(q): return q.tri), 1.0),
		draws = centile(images.map(func(q): return q.draws), 1.0)}

## Certains pilotes ne chronomètrent pas la carte : le dire, plutôt qu'afficher zéro.
static func gpu_text(ms: float) -> String:
	return "%.1f ms" % ms if ms > 0.0 else "non mesurée"

static func video_mb() -> float:
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0

## Particules réservées, émises ou non.
func particles() -> int:
	var n := 0
	for kind in ["GPUParticles3D", "CPUParticles3D"]:
		for p in main.world.find_children("*", kind, true, false):
			n += p.amount
	return n

# ------------------------------------------------------------ panneau

## Place libre : en course, au bas de la vue de gauche, entre la jauge et le rang ; dans les menus, en haut à gauche.
func room() -> Rect2:
	var sz := _panel.size
	if main.state != main.RACE and main.state != main.BANC:
		return Rect2(12, 12, sz.x * 0.3, sz.y * 0.4)
	var n: int = main.grid.get_child_count()
	var w := sz.x * (0.5 if n > 1 else 1.0)
	var u := minf(sz.y * (0.5 if n > 2 else 1.0) / 540.0, w / 720.0)
	return Rect2(266 * u, sz.y * 0.75, w - (266 + 128) * u, sz.y * 0.25 - 8)

func lines(width: float, sz: float) -> Array:
	var out := [] if note == "" else [note]
	var cur := ""
	for p in _parts:
		var t: String = p if cur == "" else cur + "  ·  " + p
		if cur != "" and Hud.FB.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(sz)).x > width:
			out.append(cur)
			t = p
		cur = t
	return (out + [cur]).map(func(s): return s.replace(".", ","))

## Cadre du panneau et texte : en bas en course, en haut ailleurs.
func layout() -> Dictionary:
	var r := room()
	var sz := roundf(maxf(13.0, _panel.size.y * 0.0178))
	var l := lines(r.size.x - 16, sz)
	var w := 0.0
	for s in l:
		w = maxf(w, Hud.FB.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(sz)).x)
	var box := Vector2(w + 16, l.size() * sz * 1.3 + 10)
	var race: bool = main.state == main.RACE or main.state == main.BANC
	var at := Vector2(r.get_center().x - box.x * 0.5, r.end.y - box.y) if race else r.position
	return {box = Rect2(at, box), lines = l, sz = sz}

func _draw_panel() -> void:
	if _parts.is_empty():
		return
	var q := layout()
	Hud.rbox(_panel, q.box, Color(Hud.NAVY, 0.88), 6.0)
	for i in q.lines.size():
		var col := Hud.GOLD if i == 0 and note != "" else Color.WHITE
		Hud.text(_panel, Hud.FB, q.box.position + Vector2(8, 4 + (i + 0.92) * q.sz * 1.3), q.lines[i], q.sz, col, 0)
