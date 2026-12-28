class_name Hud
extends Control
## HUD d'une vue, dessiné à la main ; tout est à l'échelle de la hauteur de la vue.

const NAVY := Color("1d2a3d")
const GOLD := Color("ffc93c")
static var F: Font
static var FB: Font

var r: Racer
var race: Race
var demo := false
var mirror: SubViewport      # vue arrière, seulement là où une avalanche menace
var mirror_on := false
var _open := 0.0             # ouverture du miroir, 0..1
var _gone := 0.0             # temps depuis qu'on a été emporté, s
var _pops := []
var _t := 0.0

static func fonts() -> void:
	if F == null:
		F = load("res://assets/fonts/Barlow-BlackItalic.ttf")
		FB = load("res://assets/fonts/Barlow-Bold.ttf")

func setup(racer: Racer, rc: Race) -> void:
	fonts()
	r = racer
	race = rc
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func popup(text: String, col: Color, t: float, big: bool) -> void:
	if big:
		_pops = _pops.filter(func(p): return not p.big)
	else:
		_pops = _pops.filter(func(p): return p.big)
	_pops.append({text = text, col = col, t = 0.0, dur = t, big = big})

func _process(dt: float) -> void:
	if race and race.paused:
		return
	_t += dt
	_open = move_toward(_open, 1.0 if mirror_on else 0.0, dt * 5.0)
	_gone = _gone + dt if r and r.out else 0.0
	for p in _pops:
		p.t += dt
	_pops = _pops.filter(func(p): return p.t < p.dur)
	if r and race and race.avalanche:
		_beat += dt * lerpf(5.0, 22.0, maxf(0.0, proximity()))
	queue_redraw()

static func text(ci: CanvasItem, font: Font, pos: Vector2, s: String, sz: float, col: Color, align := 0, outline := 0.0) -> void:
	sz = maxf(sz, 1.0)
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(sz)).x
	var p := pos - Vector2(w * align * 0.5, 0)
	if outline > 0.0:
		ci.draw_string_outline(font, p + Vector2(0, sz * 0.05), s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(sz), int(outline), NAVY)
	ci.draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(sz), col)

static func rbox(ci: CanvasItem, rect: Rect2, col: Color, rad: float, skew := 0.0, border := 0.0, bcol := Color.WHITE) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(int(rad))
	sb.skew = Vector2(skew, 0)
	if border > 0.0:
		sb.set_border_width_all(int(maxf(1, border)))
		sb.border_color = bcol
	ci.draw_style_box(sb, rect)

static func fmt(t: float) -> String:
	return "%d:%05.2f" % [int(t / 60.0), fmod(t, 60.0)]

func _draw() -> void:
	if r == null or size.y < 50.0:
		return
	var u := minf(size.y / 540.0, size.x / 720.0)
	var W := size.x
	var H := size.y
	_wind(u)
	_whiteout()
	_mirror(u)
	# étiquette joueur
	rbox(self, Rect2(-20 * u, 22 * u, 104 * u, 38 * u), r.color, 5 * u, 0.25)
	text(self, F, Vector2(38 * u, 51 * u), "J%d" % (r.index + 1) if r.is_human else "CPU", 28 * u, Color.WHITE, 1)
	# progression
	var bw := minf(400 * u, W - 330 * u)
	var x0 := (W - bw) * 0.5
	var y := 38 * u
	text(self, F, Vector2(W * 0.5, 24 * u), race.track.course.title, 18 * u, Color.WHITE, 1, 6 * u)
	draw_rect(Rect2(x0 - 3 * u, y - 7 * u, bw + 6 * u, 14 * u), NAVY)
	var span := r.track.course.finish_s - r.track.course.start_s
	var prog := clampf((r.s - r.track.course.start_s) / span, 0, 1)
	draw_rect(Rect2(x0, y - 4 * u, bw * prog, 8 * u), GOLD)
	for o in race.racers:
		if o != r:
			draw_circle(Vector2(x0 + bw * clampf((o.s - r.track.course.start_s) / span, 0, 1), y), 5 * u, o.color)
	draw_circle(Vector2(x0 + bw * prog, y), 10 * u, Color.WHITE)
	draw_circle(Vector2(x0 + bw * prog, y), 7.5 * u, r.color)
	_flag(Vector2(x0 + bw + 8 * u, y - 18 * u), u)
	rbox(self, Rect2(W * 0.5 - 84 * u, y + 10 * u, 168 * u, 32 * u), Color(NAVY, 0.92), 7 * u)
	if race.avalanche and race.avalanche.s > 0.0:   # l'avalanche remonte la barre de progression
		var ax := x0 + bw * clampf((race.avalanche.s - r.track.course.start_s) / span, 0, 1)
		draw_rect(Rect2(x0, y - 4 * u, ax - x0, 8 * u), Color("eef6ff"))
		for i in 3:
			draw_circle(Vector2(ax - i * 5 * u, y - (3 if i == 1 else 0) * u), (8 - i) * u, Color("eef6ff"))
	var tm := r.finish_time if r.finished and not r.out else (race.time if not r.out else r.finish_time)
	text(self, FB, Vector2(W * 0.5, y + 34 * u), "%d%%  •  %s" % [int(prog * 100), fmt(tm)], 22 * u, Color.WHITE, 1)
	_danger(u)
	_proximity(u)
	if r.out:
		rbox(self, Rect2(W * 0.5 - 190 * u, H - 74 * u, 380 * u, 48 * u), Color(NAVY, 0.9), 9 * u)
		var l := race._leader()
		text(self, F, Vector2(W * 0.5, H - 41 * u), "ÉLIMINÉ" + ("  •  tu suis %s" % ("J%d" % (l.index + 1) if l.is_human else "CPU %d" % (l.index + 1)) if l else ""), 25 * u, Color("ff8b7a"), 1)
		_announce(u)
		return
	# compteur de vitesse
	var c := Vector2(82 * u, H - 78 * u)
	var a0 := deg_to_rad(140)
	var a1 := deg_to_rad(360)
	draw_arc(c, 52 * u, a0 - 0.06, a1 + 0.06, 40, NAVY, 20 * u, true)
	var cols := [Color("5cc8f0"), Color("6fd08c"), Color("ffd23c"), Color("ff9a3c"), Color("ff5a4a")]
	for i in 5:
		draw_arc(c, 52 * u, lerpf(a0, a1, i / 5.0) + 0.02, lerpf(a0, a1, (i + 1) / 5.0) - 0.02, 10, cols[i], 13 * u, true)
	var vv := clampf(r.speed() / 66.0, 0, 1) if not r.locked else 0.0
	var na := lerpf(a0, a1, vv)
	var nd := Vector2(cos(na), sin(na))
	draw_line(c, c + nd * 46 * u, NAVY, 9 * u, true)
	draw_line(c, c + nd * 45 * u, Color("ff4a3c"), 5 * u, true)
	draw_circle(c, 9 * u, NAVY)
	text(self, F, c + Vector2(4 * u, 32 * u), str(int(r.speed() * 3.6)), 22 * u, Color.WHITE, 1, 6 * u)
	# jauge de drift boost
	var g := Rect2(116 * u, H - 62 * u, 140 * u, 20 * u)
	rbox(self, g.grow(3 * u), NAVY, 6 * u, 0.25, 2.5 * u, Color.WHITE)
	var boosting := r.boost_t > 0.0 and r.drift_dir == 0
	var amt := clampf(r.boost_t / 1.45, 0, 1) if boosting else r.charge
	var gc := GOLD if boosting else Color("4fb8f5").lerp(Color("c8f6ff"), r.charge)
	if r.charge >= 1.0 and fmod(_t, 0.16) < 0.08:
		gc = Color.WHITE
	if amt > 0.02:
		rbox(self, Rect2(g.position, Vector2(g.size.x * amt, g.size.y)), gc, 3 * u, 0.25)
	for i in 3:
		var lx := g.position.x + g.size.x * (i + 1) / 4.0
		draw_line(Vector2(lx + 2.5 * u, g.position.y), Vector2(lx - 2.5 * u, g.end.y), NAVY, 2 * u)
	text(self, F, Vector2(g.get_center().x, H - 20 * u), "DRIFT BOOST", 15 * u, Color.WHITE, 1, 5 * u)
	# position
	var pr := Rect2(W - 122 * u, H - 88 * u, 104 * u, 70 * u)
	rbox(self, pr, Color(NAVY, 0.94), 8 * u, 0.12)
	var pc: Color = [Color("ffd23c"), Color("dfe8f0"), Color("ffab6b"), Color("c7c9f5")][r.place - 1]
	text(self, F, Vector2(pr.get_center().x - 2 * u, H - 34 * u), Race.ORD[r.place - 1], 52 * u, pc, 1)
	# points de style, et aide aux figures pendant les sauts
	if r.style > 0:
		var sr := Rect2(W - 122 * u, H - 122 * u, 104 * u, 28 * u)
		rbox(self, sr, GOLD, 7 * u, 0.12)
		text(self, FB, Vector2(sr.get_center().x, sr.position.y + 21 * u), "STYLE %d" % r.style, 19 * u, NAVY, 1)
	if r.is_human and race.inputs.has(r) and not r.grounded:
		var key: String = race.inputs[r].trick_key()
		if r.tricking and r._trick_hold and r.air_left() < 0.3 + SledModels.TURN[r.kind]:
			text(self, F, Vector2(W * 0.5, H * 0.74), "RELÂCHE !", 34 * u, Color("ff5a4a"), 1, 9 * u)
		elif r.can_trick():
			text(self, F, Vector2(W * 0.5, H * 0.74), "%s : FIGURE" % key, 26 * u, Color.WHITE, 1, 8 * u)
	# bonus en main
	var ib := Rect2(W - 84 * u, 20 * u, 64 * u, 64 * u)
	if r.item != "":
		rbox(self, ib, Color(NAVY, 0.85), 12 * u, 0.0, 3 * u, Color.WHITE)
		icon(self, r.item, ib.get_center(), 24 * u * (1.0 + 0.06 * sin(_t * 8.0)))
	_announce(u)

## Le nuage de poudreuse avale l'image quand la vague passe.
func _whiteout() -> void:
	if race.avalanche == null:
		return
	var a := 0.0
	if r.out:
		a = clampf(1.0 - absf(_gone - 0.25) / 1.0, 0.0, 1.0)
	elif not r.finished and race.avalanche.s > 0.0:
		a = 0.55 * clampf(1.0 - (r.s - race.avalanche.s) / 9.0, 0.0, 1.0)
	if a > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.95, 0.97, 1.0, a * 0.92))

## Petit rétroviseur sous le chrono ; l'image est inversée, comme dans un vrai miroir.
func _mirror(u: float) -> void:
	if race.looks_back(r):
		text(self, F, Vector2(size.x * 0.5, size.y * 0.24), "VUE ARRIÈRE", 26 * u, Color.WHITE, 1, 8 * u)
	if mirror == null or _open <= 0.0:
		return
	var w := minf(330 * u, size.x * 0.5) * _open
	var h := w * mirror.size.y / mirror.size.x
	var box := Rect2((size.x - w) * 0.5, 94 * u, w, h)
	rbox(self, box.grow(5 * u), NAVY, 9 * u, 0.0, 2.5 * u, Color("ff5a4a") if fmod(_t, 0.4) < 0.2 else Color.WHITE)
	draw_set_transform(Vector2(box.end.x, box.position.y), 0.0, Vector2(-1, 1))
	draw_texture_rect(mirror.get_texture(), Rect2(Vector2.ZERO, box.size), false)
	draw_set_transform(Vector2.ZERO)

const FAR := 120.0           # barre de proximité vide au-delà de cette distance, m
var _beat := 0.0             # battement de la barre, de plus en plus rapide

## Proximité de l'avalanche : 0 = loin, 1 = sur nous ; -1 = pas de barre (autre piste, arrivé, emporté).
func proximity() -> float:
	if race.avalanche == null or r.finished:
		return -1.0
	return clampf(1.0 - (r.s - race.avalanche.s) / FAR, 0.0, 1.0)

## Barre verticale à gauche : la vague monte vers le pilote, du blanc au rouge.
func _proximity(u: float) -> void:
	var k := proximity()
	if k < 0.0:
		return
	var hot := clampf((k - 0.4) / 0.5, 0.0, 1.0)   # rouge vif sous une douzaine de mètres
	var pulse := (0.5 + 0.5 * sin(_beat)) * hot
	var jolt := Vector2(sin(_t * 61.0), cos(_t * 53.0)) * 2.6 * u * hot * hot
	var top := size.y * 0.27
	var tall := size.y * 0.36
	var w := 20.0 * u
	var x := 38.0 * u
	var bar := Rect2(Vector2(x, top) + jolt, Vector2(w, tall))
	var col := Color("eef6ff").lerp(GOLD, clampf((k - 0.25) / 0.25, 0.0, 1.0)).lerp(Color("ff3b2e"), hot)
	rbox(self, bar.grow((4.0 + 5.0 * pulse) * u), Color(NAVY, 0.92), 9 * u, 0.0, (2.0 + 1.5 * pulse) * u, Color.WHITE.lerp(col, hot))
	if k > 0.0:
		var h := maxf(tall * k, w * 0.5)
		var y := bar.end.y - h
		rbox(self, Rect2(bar.position.x, y, w, h), col.lightened(0.25 * pulse), 5 * u)
		for i in 5:   # crête de la vague
			var a := _t * 7.0 + i * 1.9
			draw_circle(Vector2(bar.position.x + w * (0.06 + 0.22 * i), y + sin(a) * 2.5 * u), (5.0 + sin(a * 1.3)) * u, Color("f6faff"))
	for i: int in [1, 2, 3]:
		var ly := bar.position.y + tall * i / 4.0
		draw_line(Vector2(bar.position.x, ly), Vector2(bar.position.x + w * 0.35, ly), Color(NAVY, 0.55), 2 * u)
	var me := Vector2(bar.get_center().x, bar.position.y - 3 * u)
	draw_circle(me, 12 * u, Color.WHITE)
	draw_circle(me, 9 * u, r.color)
	var gap := maxi(0, int(r.s - race.avalanche.s))
	text(self, F, Vector2(bar.get_center().x, bar.end.y + 26 * u), "%d M" % gap if gap < FAR else "+%d M" % int(FAR), (17.0 + 6.0 * hot) * u, Color.WHITE.lerp(col, hot), 1, 6 * u)

## Avalanche sur les talons : bords blancs et distance.
func _danger(u: float) -> void:
	if race.avalanche == null or r.finished or race.avalanche.s <= 0.0:
		return
	var gap := r.s - race.avalanche.s
	if gap > 60.0:
		return
	var k := 1.0 - gap / 60.0
	var m := size.y * 0.22 * k   # bords blancs, en dégradé vers l'intérieur
	var o := [Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]
	var n := [Vector2(m, m), Vector2(size.x - m, m), size - Vector2(m, m), Vector2(m, size.y - m)]
	var full := Color(1, 1, 1, 0.75 * k)
	var none := Color(1, 1, 1, 0)
	for i in 4:
		var j := (i + 1) % 4
		draw_polygon(PackedVector2Array([o[i], o[j], n[j], n[i]]), PackedColorArray([full, full, none, none]))
	if gap < 45.0 and fmod(_t, 0.4) < 0.28 and not race.looks_back(r):
		text(self, F, Vector2(size.x * 0.5, 94 * u + minf(330 * u, size.x * 0.5) * 0.34 + 40 * u), "AVALANCHE À %d M" % maxi(1, int(gap)), 34 * u, Color("ff5a4a"), 1, 9 * u)

func _announce(u: float) -> void:
	var W := size.x
	var H := size.y
	for p in _pops:
		var q: float = p.t / p.dur
		var sc := 1.0 + 0.5 * maxf(0.0, 1.0 - p.t * 9.0)
		var al := clampf((1.0 - q) * 4.0, 0, 1)
		var sz: float = (110.0 if p.text.length() < 5 else 62.0) * u * sc if p.big else 36.0 * u * sc
		sz = maxf(sz, 1.0)
		var py := H * 0.40 if p.big else H * 0.84 - 14 * u * q
		var col := Color(p.col, al)
		var w := F.get_string_size(p.text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(sz)).x
		var o := Vector2(W * 0.5 - w * 0.5, py)
		draw_string_outline(F, o, p.text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(sz), int(sz * 0.26), Color(NAVY, al))
		draw_string(F, o, p.text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(sz), col)

## Filets de neige soufflée quand la vitesse devient folle.
func _wind(u: float) -> void:
	var k := clampf((r.speed() - 38.0) / 18.0, 0.0, 1.0)
	if k <= 0.0 or r.crashed:
		return
	var c := size * Vector2(0.5, 0.42)
	for i in 34:
		var h := fmod(sin(i * 91.7) * 4373.0, 1.0)
		var a := TAU * (i + absf(h)) / 34.0
		var ph := fmod(_t * (2.2 + absf(h)) + i * 0.37, 1.0)
		var dir := Vector2(cos(a) * size.x, sin(a) * size.y) * 0.5
		var r0 := 0.62 + ph * 0.6
		draw_line(c + dir * r0, c + dir * (r0 + 0.16 * k), Color(1, 1, 1, 0.5 * k * sin(ph * PI)), 3.0 * u, true)

func _flag(p: Vector2, u: float) -> void:
	draw_line(p, p + Vector2(-5, 36) * u, Color.WHITE, 3 * u, true)
	for i in 5:
		for j in 3:
			draw_rect(Rect2(p + Vector2(i * 6 - j * 0.8, j * 6) * u, Vector2(6, 6) * u), Color.WHITE if (i + j) % 2 == 0 else NAVY)

static func icon(ci: CanvasItem, it: String, c: Vector2, k: float) -> void:
	match it:
		"choco":
			for i in 2:
				var px := c.x + (-0.3 + i * 0.4) * k
				ci.draw_polyline([Vector2(px, c.y - 0.45 * k), Vector2(px + 0.12 * k, c.y - 0.65 * k), Vector2(px - 0.05 * k, c.y - 0.82 * k), Vector2(px + 0.08 * k, c.y - k)], Color(1, 1, 1, 0.8), 0.1 * k, true)
			ci.draw_arc(c + Vector2(0.55, 0.2) * k, 0.3 * k, -PI / 2, PI / 2, 12, Color("e5322d"), 0.17 * k, true)
			ci.draw_colored_polygon([c + Vector2(-0.75, -0.3) * k, c + Vector2(0.6, -0.3) * k, c + Vector2(0.45, 0.85) * k, c + Vector2(-0.6, 0.85) * k], Color("e5322d"))
			ci.draw_colored_polygon([c + Vector2(-0.68, -0.3) * k, c + Vector2(0.53, -0.3) * k, c + Vector2(0.50, -0.05) * k, c + Vector2(-0.65, -0.05) * k], Color("6b3a1e"))
			ci.draw_circle(c + Vector2(-0.25, -0.25) * k, 0.16 * k, Color.WHITE)
			ci.draw_circle(c + Vector2(0.15, -0.22) * k, 0.14 * k, Color.WHITE)
		"ball":
			ci.draw_circle(c, 0.85 * k, Color("a9cfe8"))
			ci.draw_circle(c + Vector2(-0.08, -0.08) * k, 0.74 * k, Color("f4faff"))
			ci.draw_circle(c + Vector2(0.25, 0.25) * k, 0.12 * k, Color("cfe4f2"))
			ci.draw_circle(c + Vector2(-0.3, 0.2) * k, 0.09 * k, Color("cfe4f2"))
		"cone":
			ci.draw_colored_polygon([c + Vector2(-0.14, -0.9) * k, c + Vector2(0.14, -0.9) * k, c + Vector2(0.6, 0.65) * k, c + Vector2(-0.6, 0.65) * k], Color("ff7a1f"))
			ci.draw_colored_polygon([c + Vector2(-0.26, -0.45) * k, c + Vector2(0.26, -0.45) * k, c + Vector2(0.37, -0.08) * k, c + Vector2(-0.37, -0.08) * k], Color.WHITE)
			ci.draw_rect(Rect2(c + Vector2(-0.85, 0.62) * k, Vector2(1.7, 0.25) * k), Color("ff7a1f"))
		"shield":
			ci.draw_circle(c + Vector2(0, -0.75) * k, 0.24 * k, Color.WHITE)
			var pts := PackedVector2Array()
			for i in 13:
				var a := PI + PI * i / 12.0
				pts.append(c + Vector2(cos(a) * 0.72, sin(a) * 0.95 + 0.35) * k)
			ci.draw_colored_polygon(pts, Color("2f7fe0"))
			ci.draw_rect(Rect2(c + Vector2(-0.8, 0.3) * k, Vector2(1.6, 0.42) * k), Color.WHITE)
			ci.draw_rect(Rect2(c + Vector2(-0.68, -0.05) * k, Vector2(1.36, 0.16) * k), Color("ffd23c"))
