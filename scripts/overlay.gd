class_name Overlay
extends Control
## Écrans par-dessus la course : titre, choix des traîneaux, pause, pointage.

const NAVY := Color("1d2a3d")
const GOLD := Color("ffc93c")
var main: Node
var t0 := 0.0
var _t := 0.0
var _prev := []     # {vp, holder, kind, model}
var _cards := []    # pistes : {c, img, long, drop, path}

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(dt: float) -> void:
	_t += dt
	t0 += dt
	if not _prev.is_empty():
		for i in 4:
			var p: Dictionary = _prev[i]
			var kind: int = main.slots[i].kind if i < main.slots.size() else -1
			if kind != p.kind:
				p.kind = kind
				if p.model:
					p.model.queue_free()
					p.model = null
				if kind >= 0:
					p.model = SledModels.make(kind, Racer.COLORS[i])
					p.holder.add_child(p.model)
			p.holder.rotation.y = PI + 0.65 + sin(_t * 0.8 + i) * 0.7
	queue_redraw()

func build_previews() -> void:
	drop_previews()
	for i in 4:
		var vp := SubViewport.new()
		vp.own_world_3d = true
		vp.transparent_bg = true
		vp.size = Vector2i(560, 480)
		vp.msaa_3d = Viewport.MSAA_4X
		add_child(vp)
		var env := WorldEnvironment.new()
		env.environment = Environment.new()
		env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.environment.ambient_light_color = Color("b9d0ea")
		env.environment.ambient_light_energy = 0.75
		vp.add_child(env)
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-45, 35, 0)
		sun.light_energy = 0.95
		vp.add_child(sun)
		var h := Node3D.new()
		vp.add_child(h)
		var k := MeshKit.new()
		k.cyl(Vector3(0, -0.25, 0), Vector3.ZERO, 1.75, 1.6, 20, Color("eef6fc"))
		h.add_child(k.node())
		var cam := Camera3D.new()
		cam.fov = 34
		vp.add_child(cam)
		cam.position = Vector3(0, 2.3, 5.0)
		cam.look_at_from_position(cam.position, Vector3(0, 0.62, 0))
		_prev.append({vp = vp, holder = h, kind = -1, model = null})

func drop_previews() -> void:
	for p in _prev:
		p.vp.queue_free()
	_prev.clear()

func _txt(pos: Vector2, s: String, sz: float, col := Color.WHITE, align := 1, outline := 0.0, bold := false) -> void:
	Hud.text(self, Hud.FB if bold else Hud.F, pos, s, sz, col, align, outline)

func _draw() -> void:
	if main == null or size.y < 50.0:
		return
	var u := minf(size.y / 900.0, size.x / 1600.0)
	match main.state:
		main.TITLE: _title(u)
		main.SELECT: _select(u)
		main.COURSE: _course(u)
		main.RACE:
			if main.race and main.race.paused:
				draw_rect(Rect2(Vector2.ZERO, size), Color(NAVY, 0.6))
				_txt(size * 0.5, "PAUSE", 120 * u, Color.WHITE, 1, 26 * u)
				_txt(size * 0.5 + Vector2(0, 70 * u), "Start / Échap : reprendre      Y / O : options      B / Q : menu principal", 30 * u, Color.WHITE, 1, 8 * u, true)
		main.RESULTS: _results(u)

func _title(u: float) -> void:
	var c := size * 0.5
	draw_rect(Rect2(0, size.y - 170 * u, size.x, 170 * u), Color(NAVY, 0.72))
	var y := size.y * 0.27 + sin(_t * 1.6) * 6 * u
	draw_set_transform(Vector2(c.x, y), -0.05)
	_txt(Vector2.ZERO, "TOBOGGAN", 170 * u, Color.WHITE, 1, 44 * u)
	_txt(Vector2(50 * u, 140 * u), "TURBO", 190 * u, GOLD, 1, 48 * u)
	draw_set_transform(Vector2.ZERO)
	if fmod(_t, 1.1) < 0.8:
		_txt(Vector2(c.x, size.y - 105 * u), "APPUIE SUR  A  •  ESPACE  •  ENTRÉE", 46 * u, Color.WHITE)
	_txt(Vector2(c.x, size.y - 48 * u), "1 à 4 joueurs en écran partagé      O / Y : options      M : musique      F3 : fluidité      F4 : banc d'essai      F11 : plein écran      Échap : quitter", 24 * u, Color("bcd3e8"), 1, 0.0, true)

## Fiche de chaque piste : vignette, longueur, dénivelé et tracé vu du ciel.
func _load_cards() -> void:
	for i in Courses.IDS.size():
		var c := Courses.make(i)
		var img := "res://assets/pistes/%s.jpg" % c.id
		var q := {c = c, img = load(img) if ResourceLoader.exists(img) else null, long = c.finish_s, drop = 0.0, path = PackedVector2Array()}
		var a := 0.0
		var p := Vector2.ZERO
		var lo := Vector2.ZERO
		var hi := Vector2.ZERO
		for sec in c.sections:
			q.drop += sec[0] * sec[2]
			for k in 6:
				a += deg_to_rad(sec[1]) / 6.0
				p += Vector2(-sin(a), -cos(a)) * sec[0] / 6.0
				lo = lo.min(p)
				hi = hi.max(p)
				q.path.append(p)
		var span := maxf(hi.x - lo.x, hi.y - lo.y)
		for k in q.path.size():
			q.path[k] = ((lo + hi) * 0.5 - q.path[k]) / span   # départ en haut
		_cards.append(q)

func _star(p: Vector2, r: float, col: Color) -> void:
	var v := PackedVector2Array()
	for i in 10:
		v.append(p + Vector2.UP.rotated(i * PI / 5.0) * (r if i % 2 == 0 else r * 0.45))
	draw_colored_polygon(v, col)

func _picture(q: Dictionary, r: Rect2) -> void:
	if q.img:
		draw_texture_rect(q.img, r, false)
	else:
		draw_rect(r, Color("7fa9cc"))

func _course(u: float) -> void:
	if _cards.is_empty():
		_load_cards()
	draw_rect(Rect2(Vector2.ZERO, size), Color("cfe5f4"))
	for i in 9:
		var x := size.x * (i / 8.0)
		draw_colored_polygon([Vector2(x - 260 * u, size.y), Vector2(x, size.y - (330 + 90 * sin(i * 2.4)) * u), Vector2(x + 260 * u, size.y)], Color("b7d5ea") if i % 2 == 0 else Color("c1dcee"))
	_txt(Vector2(size.x * 0.5, 72 * u), "CHOISIS TA PISTE", 62 * u, Color.WHITE, 1, 18 * u)
	var q: Dictionary = _cards[main.pick]
	var c: Course = q.c
	var x0 := size.x * 0.5 - 752 * u
	# grande vignette
	var big := Rect2(x0, 104 * u, 896 * u, 504 * u)
	draw_rect(big.grow(8 * u), Color.WHITE)
	_picture(q, big)
	draw_rect(Rect2(big.position + Vector2(0, 404 * u), Vector2(big.size.x, 100 * u)), Color(NAVY, 0.72))
	_txt(big.position + Vector2(30, 476) * u, c.title, 74 * u, Color.WHITE, 0, 16 * u)
	# fiche
	var f := Rect2(x0 + 928 * u, 96 * u, 576 * u, 520 * u)
	Hud.rbox(self, f, Color.WHITE, 22 * u)
	_txt(f.position + Vector2(34, 58) * u, "DIFFICULTÉ", 26 * u, Color("5d7690"), 0, 0.0, true)
	for i in 5:
		_star(f.position + Vector2(214 + i * 54, 48) * u, 24 * u, (Color("e5322d") if c.stars > 4 else GOLD) if i < c.stars else Color("dbe6ef"))
	var y := 118.0
	for l in _lines(c.blurb, 30 * u, f.size.x - 68 * u):
		_txt(f.position + Vector2(34, y) * u, l, 30 * u, NAVY, 0, 0.0, true)
		y += 38.0
	var facts := [["Longueur", "%d m" % (roundi(q.long / 10.0) * 10)], ["Dénivelé", "%d m" % (roundi(q.drop / 10.0) * 10)], ["Largeur", c.size_note()]]
	for i in 3:
		_txt(f.position + Vector2(34, 226 + i * 38) * u, facts[i][0], 25 * u, Color("5d7690"), 0, 0.0, true)
		_txt(f.position + Vector2(172, 226 + i * 38) * u, facts[i][1], 29 * u, NAVY, 0)
	y = 356.0
	for l in c.notes:
		draw_circle(f.position + Vector2(43, y - 9) * u, 6 * u, GOLD)
		_txt(f.position + Vector2(62, y) * u, l, 25 * u, NAVY, 0, 0.0, true)
		y += 37.0
	# tracé vu du ciel : la bille suit la descente
	var mid := f.position + Vector2(452, 262) * u
	var path := PackedVector2Array()
	for p in q.path:
		path.append(mid + p * 150 * u)
	draw_polyline(path, Color("b7d5ea"), 11 * u, true)
	draw_polyline(path, Color("3f8fd0"), 5 * u, true)
	draw_circle(path[0], 8 * u, Color("2f9e55"))
	draw_circle(path[path.size() - 1], 8 * u, Color("e5322d"))
	var z := fmod(_t * 0.28, 1.0) * (path.size() - 1)
	draw_circle(path[int(z)].lerp(path[mini(int(z) + 1, path.size() - 1)], fmod(z, 1.0)), 7 * u, NAVY)
	# les cinq pistes
	for i in _cards.size():
		var on: bool = i == main.pick
		var r := Rect2(x0 + i * 304 * u, (644 if on else 654) * u, 288 * u, 162 * u)
		draw_rect(r.grow((8 if on else 4) * u), GOLD if on else Color.WHITE)
		_picture(_cards[i], r)
		if not on:
			draw_rect(r, Color(NAVY, 0.28))
		draw_rect(Rect2(r.position + Vector2(0, 118 * u), Vector2(r.size.x, 44 * u)), Color(NAVY, 0.78))
		_txt(r.position + Vector2(14, 150) * u, _cards[i].c.title, 28 * u, GOLD if on else Color.WHITE, 0)
		for k in _cards[i].c.stars:
			_star(r.position + Vector2(272 - k * 20, 141) * u, 9 * u, GOLD)
	draw_rect(Rect2(0, size.y - 64 * u, size.x, 64 * u), Color(NAVY, 0.9))
	_txt(Vector2(size.x * 0.5, size.y - 22 * u), "Gauche / Droite : changer      A / Espace / Entrée : choisir      B / Q : retour", 27 * u, Color.WHITE, 1, 0.0, true)
	if main.loading():
		draw_rect(Rect2(Vector2.ZERO, size), Color(NAVY, 0.6))
		_txt(size * 0.5, "ON DAME LA PISTE...", 84 * u, Color.WHITE, 1, 22 * u)

func _lines(s: String, sz: float, w: float) -> Array:
	var out := []
	var l := ""
	for word in s.split(" "):
		if l != "" and Hud.FB.get_string_size(l + " " + word, HORIZONTAL_ALIGNMENT_LEFT, -1, int(sz)).x > w:
			out.append(l)
			l = word
		else:
			l = word if l == "" else l + " " + word
	out.append(l)
	return out

func _select(u: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("cfe5f4"))
	for i in 9:   # crêtes stylisées
		var x := size.x * (i / 8.0)
		draw_colored_polygon([Vector2(x - 260 * u, size.y), Vector2(x, size.y - (230 + 90 * sin(i * 2.4)) * u), Vector2(x + 260 * u, size.y)], Color("b7d5ea") if i % 2 == 0 else Color("c1dcee"))
	_txt(Vector2(size.x * 0.5, 64 * u), "CHOISIS TON TRAÎNEAU", 58 * u, Color.WHITE, 1, 17 * u)
	# difficulté des adversaires (haut / bas)
	if main.slots.size() < 4:
		var c0 := size.x * 0.5
		_txt(Vector2(c0 - 330 * u, 112 * u), "ADVERSAIRES CPU", 25 * u, NAVY, 1, 0.0, true)
		for i in 3:
			var b := Rect2(c0 + (-200 + i * 172) * u, 84 * u, 160 * u, 40 * u)
			var sel: bool = i == main.level
			Hud.rbox(self, b, [Color("35b04a"), Color("ff9a1f"), Color("e5322d")][i] if sel else Color(1, 1, 1, 0.6), 9 * u, 0.12)
			_txt(b.get_center() + Vector2(0, 10) * u, AiDriver.LEVELS[i], 27 * u, Color.WHITE if sel else Color("7f97ad"), 1, 6 * u if sel else 0.0)
		_txt(Vector2(c0 + 405 * u, 112 * u), "Haut / Bas", 23 * u, Color("5d7690"), 1, 0.0, true)
	var cw := 366 * u
	var gap := 20 * u
	var x0 := (size.x - cw * 4 - gap * 3) * 0.5
	for i in 4:
		var r := Rect2(x0 + i * (cw + gap), 135 * u, cw, 640 * u)
		var on: bool = i < main.slots.size()
		var col: Color = Racer.COLORS[i]
		Hud.rbox(self, r, Color.WHITE if on else Color(1, 1, 1, 0.45), 22 * u, 0.0, 6 * u if on else 0.0, col)
		Hud.rbox(self, Rect2(r.position + Vector2(18, 18) * u, Vector2(84, 46) * u), col if on else Color("9db4c8"), 8 * u, 0.2)
		_txt(r.position + Vector2(60, 53) * u, "J%d" % (i + 1), 36 * u)
		var cx := r.get_center().x
		if not on:
			_txt(Vector2(cx, r.position.y + 290 * u), "REJOINDRE", 44 * u, Color("5d7690"))
			_txt(Vector2(cx, r.position.y + 335 * u), "A  •  Espace  •  Entrée", 25 * u, Color("5d7690"), 1, 0.0, true)
			_txt(Vector2(cx, r.position.y + 372 * u), "sinon : CPU " + AiDriver.LEVELS[main.level].to_lower(), 21 * u, Color("7f97ad"), 1, 0.0, true)
			continue
		var sl: Dictionary = main.slots[i]
		_txt(Vector2(r.end.x - 18 * u, r.position.y + 48 * u), sl.input.label(), 21 * u, Color("5d7690"), 2, 0.0, true)
		if i < _prev.size():
			draw_texture_rect(_prev[i].vp.get_texture(), Rect2(r.position + Vector2(8, 70) * u, Vector2(cw - 16 * u, (cw - 16 * u) * 480.0 / 560.0)), false)
		if not sl.ready:
			var b := 5 * u * sin(_t * 6.0)
			for sd in [-1.0, 1.0]:
				var a := Vector2(cx + sd * (cw * 0.44 + b), r.position.y + 235 * u)
				draw_colored_polygon([a + Vector2(sd * 12, 0) * u, a + Vector2(-sd * 10, -20) * u, a + Vector2(-sd * 10, 20) * u], col)
		var nk := SledModels.NAMES.size()
		for z in nk:   # position dans la liste
			draw_circle(Vector2(cx + (z - (nk - 1) * 0.5) * 17 * u, r.position.y + 360 * u), (6.0 if z == sl.kind else 4.0) * u, col if z == sl.kind else Color("a3b8c9"))
		_txt(Vector2(cx, r.position.y + 402 * u), SledModels.NAMES[sl.kind], 37 * u, NAVY)
		_txt(Vector2(cx, r.position.y + 428 * u), SledModels.TAGLINES[sl.kind], 22 * u, col.darkened(0.2), 1, 0.0, true)
		_txt(Vector2(cx, r.position.y + 453 * u), "+  " + SledModels.PLUS[sl.kind], 19 * u, Color("2f8f4e"), 1, 0.0, true)
		_txt(Vector2(cx, r.position.y + 475 * u), "–  " + SledModels.MINUS[sl.kind], 19 * u, Color("c4433a"), 1, 0.0, true)
		for q in 5:
			var y := r.position.y + (499 + q * 19) * u
			_txt(Vector2(r.position.x + 32 * u, y), ["Vitesse", "Accélération", "Maniabilité", "Poids", "Drift"][q], 18 * u, NAVY, 0, 0.0, true)
			for z in 5:
				Hud.rbox(self, Rect2(r.position.x + (152 + z * 38) * u, y - 12 * u, 33 * u, 11 * u), col if z < SledModels.BARS[sl.kind][q] else Color("dbe6ef"), 3 * u, 0.2)
		if sl.ready:
			Hud.rbox(self, Rect2(r.position.x + 20 * u, r.end.y - 58 * u, cw - 40 * u, 46 * u), col, 10 * u)
			_txt(Vector2(cx, r.end.y - 23 * u), "PRÊT !", 34 * u)
		else:
			_txt(Vector2(cx, r.end.y - 26 * u), "A / Espace / Entrée : prêt", 22 * u, NAVY, 1, 0.0, true)
	draw_rect(Rect2(0, size.y - 98 * u, size.x, 98 * u), Color(NAVY, 0.9))
	_txt(Vector2(size.x * 0.5, size.y - 58 * u), "MANETTE   Stick G : diriger    Stick D ou RT : drift    A : grand saut    Y : figure    Croix bas : vue arrière    X / RB : bonus    Start : pause", 25 * u, Color.WHITE, 1, 0.0, true)
	_txt(Vector2(size.x * 0.5, size.y - 22 * u), "WASD   A/D, Maj G : drift, Espace : saut, W : figure, E : bonus, S : arrière      FLÈCHES   Gauche/Droite, Bas : drift, Haut : saut, Maj D : figure, Entrée : bonus, É : arrière", 21 * u, Color("bcd3e8"), 1, 0.0, true)

func _results(u: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(NAVY, 0.62))
	_txt(Vector2(size.x * 0.5, 120 * u), "RÉSULTATS", 96 * u, GOLD, 1, 26 * u)
	_txt(Vector2(size.x * 0.5, 168 * u), "%s  •  Descente %d" % [main.track.course.place, main.round_no], 30 * u, Color.WHITE, 1, 8 * u, true)
	for i in main.last_results.size():
		var q: Dictionary = main.last_results[i]
		var k := clampf(t0 * 4.0 - i * 0.35, 0, 1)
		var x := size.x * 0.5 - 480 * u + (1.0 - k) * (1.0 - k) * 900 * u
		var r := Rect2(x, (212 + i * 118) * u, 960 * u, 102 * u)
		Hud.rbox(self, r, Color(1, 1, 1, 0.96), 14 * u)
		Hud.rbox(self, Rect2(r.position, Vector2(140 * u, r.size.y)), q.color, 14 * u)
		_txt(r.position + Vector2(68, 72) * u, Race.ORD[i], 60 * u)
		_txt(r.position + Vector2(172, 50) * u, q.name, 42 * u, NAVY, 0)
		_txt(r.position + Vector2(172, 82) * u, SledModels.NAMES[q.kind], 24 * u, Color("5d7690"), 0, 0.0, true)
		_txt(r.position + Vector2(520, 66) * u, Hud.fmt(q.time) if q.time > 0 else ("ENSEVELI" if q.out else "—"), 42 * u, Color("c4433a") if q.out else NAVY)
		_txt(r.position + Vector2(790, 66) * u, "+%d" % q.pts, 42 * u, Color("2f9e55"))
		_txt(r.position + Vector2(660, 62) * u, "%d" % q.style, 38 * u, Color("c98a00") if q.style > 0 else Color("a9b8c6"))
		_txt(r.position + Vector2(660, 86) * u, "style", 18 * u, Color("5d7690"), 1, 0.0, true)
		if q.prize:   # distinction du meilleur styliste
			var bd := Rect2(r.position + Vector2(292, 20) * u, Vector2(158, 34) * u)
			Hud.rbox(self, bd, GOLD, 8 * u, 0.2, 3 * u, NAVY)
			_txt(bd.get_center() + Vector2(0, 8) * u, "PRIX DU STYLE", 22 * u, NAVY)
		_txt(r.position + Vector2(925, 62) * u, "%d" % q.total, 52 * u, NAVY, 2)
		_txt(r.position + Vector2(925, 86) * u, "cumul", 18 * u, Color("5d7690"), 2, 0.0, true)
	# classement de style, distinct de la course
	var sb := Rect2(size.x * 0.5 - 480 * u, 680 * u, 960 * u, 46 * u)
	Hud.rbox(self, sb, GOLD, 12 * u)
	_txt(sb.position + Vector2(20, 33) * u, "STYLE", 32 * u, NAVY, 0)
	for i in main.style_results.size():
		var q: Dictionary = main.style_results[i]
		_txt(sb.position + Vector2(220 + i * 212, 32) * u, "%s  %s  %d" % [Race.ORD[i], q.name, q.style], 26 * u, NAVY if i == 0 else Color(NAVY, 0.75), 1, 0.0, true)
	_txt(Vector2(size.x * 0.5, 772 * u), "A / Espace / Entrée : REVANCHE", 44 * u, Color.WHITE, 1, 14 * u)
	_txt(Vector2(size.x * 0.5, 816 * u), "Y / W / Maj D : changer de piste      B / Q / Retour : changer de traîneau", 28 * u, Color("cfe5f4"), 1, 8 * u, true)
