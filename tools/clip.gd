extends Node
## Plans filmés pour la vidéo de présentation (voir tools/video.sh). Un plan par lancement, avec --write-movie.
## Options : --mode=start|trick|select|drift|choc|bump  --kind=N  --bare (sans titre)  --back (de dos)

const HOW := ["À petits coups de pieds", "À la rame", "Un genou dessus, l'autre pousse", "Sprint, puis plongeon", "Course, traîneau au dos", "Poussée de skateboard", "Poussée, puis saut assis", "Poussée à deux", "À la rame, puis couché"]
const HOLD := [1.1, 1.0, 1.1, 1.0, 1.1, 0.95, 0.95, 0.95, 1.15]   # durée d'appui sur Y, s

var kind := 4
var mode := "start"
var race: Race
var r: Racer
var track: Track
var cam: Camera3D
var main: Node
var t := 0.0
var y := 0.0        # pente suivie par la caméra
var air := 0.0
var slow: Label
var back := false   # figure vue de dos, comme en course

func _ready() -> void:
	var bare := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mode="):
			mode = a.get_slice("=", 1)
		elif a.begins_with("--kind="):
			kind = int(a.get_slice("=", 1))
		elif a == "--bare":
			bare = true
		elif a == "--back":
			back = true
	Sfx.music_on = false
	if mode == "select":   # vrai écran de sélection (lancer avec --page=select)
		main = load("res://scenes/main.tscn" if ResourceLoader.exists("res://scenes/main.tscn") else ProjectSettings.get_setting("application/run/main_scene")).instantiate()
		add_child(main)
		for i in 3:
			main.slots[i].ready = false
		return
	Hud.fonts()
	var w := Node3D.new()
	add_child(w)
	track = Track.new()
	w.add_child(track)
	track.build_meshes()
	track.course.build(w, track)
	race = Race.new()
	w.add_child(race)
	race.set_process(false)   # après add_child, qui le réactive
	var e := []
	for i in kind % 4 + 1:   # une couleur de joueur différente à chaque plan
		e.append({kind = kind, input = null})
	race.setup(track, e, 3)
	r = race.racers.pop_back()
	for o in race.racers:
		race.drivers.erase(o)
		o.free()
	race.racers = [r] as Array[Racer]
	r.is_human = true   # pour les sons
	if mode == "start":
		race.clock = 2.45
		race._count = 2
		r.place_at(CourseQuebec.START_S, 0.0)
		r.ready_start()
	else:
		r.locked = false
		r._start_t = RiderRig.START
		r.place_at(CourseQuebec.FALL_A - 38.0, 0.0)
		r.vel = r.fwd() * 50.0
	if mode in ["drift", "choc", "bump"]:   # conduite vue de dos, sur une portion sans saut
		back = true
		r.place_at(160.0 if mode == "drift" else 360.0, 0.0)
		r.vel = r.fwd() * 34.0
	r.tag.visible = false
	cam = Camera3D.new()
	cam.far = 3800.0
	cam.near = 0.15
	cam.fov = 46.0
	add_child(cam)
	cam.current = true
	cam.add_child(Fx.snowfall())
	_shoot(0.0)
	if not bare:
		var l := CanvasLayer.new()
		add_child(l)
		_text(l, SledModels.NAMES[kind], 58, Color.WHITE, 560)
		_text(l, "Départ : " + HOW[kind].to_lower() if mode == "start" else "Figure : " + SledModels.TRICKS[kind], 34, Color("ffc93c"), 628)
		if mode in ["drift", "choc", "bump"]:
			l.get_child(1).text = {drift = "Drift", choc = "Gros choc", bump = "Bousculade"}[mode]
		slow = _text(l, "RALENTI", 24, Color.WHITE, 30)
		slow.visible = false

func _text(l: Node, s: String, size: int, col: Color, at: float) -> Label:
	var q := Label.new()
	q.text = s
	q.position = Vector2(48, at)
	q.add_theme_font_override("font", Hud.F)
	q.add_theme_font_size_override("font_size", size)
	q.add_theme_color_override("font_color", col)
	q.add_theme_color_override("font_outline_color", Hud.NAVY)
	q.add_theme_constant_override("outline_size", int(size * 0.35))
	l.add_child(q)
	return q

func _process(dt: float) -> void:
	t += dt
	if mode == "select":
		for i in 3:
			main.slots[i].kind = (int(t / 1.5) * 3 + i) % SledModels.NAMES.size()
		if t > 4.5:
			get_tree().quit()
		return
	if mode == "start":
		race.step(dt)
		_shoot(dt)
		if t > 3.3:
			get_tree().quit()
		return
	if mode in ["drift", "choc", "bump"]:
		_drive(dt)
		return
	var g := dt * (1.0 if r.grounded else 0.5)
	if slow:
		slow.visible = not r.grounded
	for i in 3:
		r.in_trick = not r.grounded and r._trick_t < HOLD[kind]
		r.tick(g / 3.0, 0.0)
	r.visual(g)
	air = air + dt if r.grounded and t > 1.5 else 0.0
	_shoot(g)
	if air > 0.6 or t > 6.0:
		get_tree().quit()

var _shocked := false

## Drift tenu puis relâché, ou choc suivi de la reprise de contrôle.
func _drive(dt: float) -> void:
	var on := mode == "drift" and t > 0.5 and t < 2.0
	var dir := -signf(track.curv_at(190.0))
	r.in_drift_axis = dir if on else 0.0
	r.in_steer = dir * 0.4 if on else clampf(-r.d * 0.15, -1.0, 1.0)
	if mode != "drift" and t > 0.5 and not _shocked:
		_shocked = true
		if mode == "choc":
			r.hit(0.8)
		else:
			r.shove(track.right(r.s) * 9.0, 1.0)
	for i in 3:
		r.tick(dt / 3.0, 0.0)
	r.visual(dt)
	_shoot(dt)
	if t > 3.0:
		get_tree().quit()

## Caméra de côté qui accompagne le bolide.
func _shoot(dt: float) -> void:
	var f := r.fwd()
	f.y = 0.0
	f = f.normalized()
	var side := f.cross(Vector3.UP)
	var at := r.pos
	var down := (track.height(r.s + 3.0, r.d) - track.height(r.s - 3.0, r.d)) / 6.0
	y = lerpf(y, down, 1.0 - exp(-6.0 * dt)) if dt > 0.0 else down   # pente, lissée
	f.y = y if mode == "start" else y * 0.6
	var p: Vector3
	if mode == "start":
		var k := smoothstep(0.4, 3.6, t)
		p = at + side * lerpf(4.3, 3.6, k) + f * lerpf(2.4, 4.6, k) + Vector3.UP * 1.5
	else:
		p = at + side * 4.6 + f * 2.8 + Vector3.UP * 0.9
		if back:
			p = at + side * 0.6 - f * 5.4 + Vector3.UP * 1.9
		elif kind == 8:   # le can can se lit de face
			p = at + side * 1.6 + f * 5.4 + Vector3.UP * 0.8
	var q := track.locate(p, r.s)
	p.y = maxf(p.y, track.height(q.x, clampf(q.y, -track.half_width(q.x), track.right_edge(q.x))) + 0.7)
	cam.global_position = p
	cam.look_at(at + Vector3.UP * (0.75 if mode == "start" else 0.95) - f * (0.3 if kind == 7 else 0.0))
