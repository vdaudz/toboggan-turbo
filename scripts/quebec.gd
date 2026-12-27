class_name Quebec
extends RefCounted
## Vieux-Québec, ambiance fin de journée : murs et porte de la haute-ville, glissade de la
## Terrasse, promenade Dufferin et Château, Petit-Champlain, funiculaire, Place Royale.
## Repère local des objets : x vers la droite de la piste, y en haut, +z vers le départ
## (une façade tournée vers +z regarde donc les pilotes qui arrivent).

const SNOW := Color("f1f7fc")
const STONE := Color("90929a")
const BRICK := Color("a0604a")
const COPPER := Color("5f9c86")
const IRON := Color("26332f")
const LIT := Color("ffce73")
const WARM := Color("ffb347")
const TRIM := Color("dccfb8")

var t: Track
var root: Node3D
var k: MeshKit      # matière
var g: MeshKit      # lumière
var halos := []     # [position, rayon, couleur]
var firs := []      # sapins illuminés
var folk := []      # promeneurs : [position, cap]
var rng := RandomNumberGenerator.new()

func _init(track: Track, to: Node3D) -> void:
	t = track
	root = to
	rng.seed = 1608

func build() -> void:
	for f in [_haute_ville, _bastion, _slide, _terrace, _chateau, _rink, _petit_champlain, _funicular, _place_royale]:
		k = MeshKit.new(0.03)
		g = MeshKit.new(0.0)
		f.call()
		root.add_child(k.node())
		if not g.v.is_empty():
			root.add_child(g.node(true, false))
	_lit_firs()
	_halos()

## Zones où la forêt et les rochers n'ont pas leur place.
static func keep_out(t: Track) -> Array:
	var out := []
	for z in [[Track.CHATEAU_S, -56.0, 74.0], [Track.CHATEAU_S, 30.0, 24.0], [2165.0, 0.0, 0.0]]:
		if z[2] > 0.0:
			out.append([t.center(z[0]) + t.right(z[0]) * z[1], z[2]])
	out.append([_ahead(t, 2166.0, 82.0), 34.0])
	out.append([_bastion_at(t), 24.0])
	for i in range(int(Track.TERRACE_A), int(Track.TERRACE_B), 14):
		out.append([t.center(i) + t.right(i) * -26.0, 17.0])
	return out

static func _ahead(t: Track, s: float, m: float) -> Vector3:
	return t.center(s) + t.forward(s) * m

static func _bastion_at(t: Track) -> Vector3:   # centre de la grande épingle
	var p := t.center(790.0) + t.right(790.0) * 38.0
	return p

func _at(s: float, d := 0.0, up := 0.0) -> Transform3D:
	var c := t.center(s) + t.right(s) * d
	return Transform3D(Basis(Vector3.UP, t.yaw_at(s)), c + Vector3.UP * up)

func _use(xf: Transform3D) -> void:
	k.xf = xf
	g.xf = xf

func _facing(xf: Transform3D, a: float) -> Transform3D:
	return xf * Transform3D(Basis(Vector3.UP, a), Vector3.ZERO)

func _halo(p: Vector3, r: float, c := WARM) -> void:
	halos.append([g.xf * p, r, c])

func _edge(s: float, side: float) -> float:
	return t.half_width(s) if side < 0.0 else t.right_edge(s)

func _edge_y(s: float, side: float) -> float:   # neige au bord de la piste, par rapport à l'axe
	return t.height(s, side * _edge(s, side)) - t.center_y(s)

# ------------------------------------------------------------ pièces détachées

## Mur de fortification qui suit la piste, avec créneaux et neige sur le dessus.
func _wall(s0: float, s1: float, side: float, off: float, h: float, deep := 12.0) -> void:
	_use(Transform3D.IDENTITY)
	var n := maxi(1, int((s1 - s0) / 5.0))
	var th := 2.4
	var P := func(s: float, o: float, y: float) -> Vector3:
		return t.center(s) + t.right(s) * side * (_edge(s, side) + off + o) + Vector3.UP * (_edge_y(s, side) + y)
	for i in n:
		var a := lerpf(s0, s1, float(i) / n)
		var b := lerpf(s0, s1, float(i + 1) / n)
		var mid: Vector3 = P.call((a + b) * 0.5, th * 0.5, h * 0.5)
		var rows := 5
		for r in rows:   # assises ; le pied du mur est un peu plus large
			var y0 := lerpf(-3.0, h, float(r) / rows)
			var y1 := lerpf(-3.0, h, float(r + 1) / rows)
			var o0 := -0.7 * (1.0 - float(r) / rows)
			var o1 := -0.7 * (1.0 - float(r + 1) / rows)
			var c := STONE.darkened(0.12).lerp(STONE.lightened(0.10), rng.randf())
			k.quad(P.call(a, o0, y0), P.call(b, o0, y0), P.call(b, o1, y1), P.call(a, o1, y1), c, mid)
		k.quad(P.call(a, -0.2, h), P.call(b, -0.2, h), P.call(b, th, h), P.call(a, th, h), SNOW, mid)
		k.quad(P.call(a, th, h), P.call(b, th, h), P.call(b, th + 1.0, -deep), P.call(a, th + 1.0, -deep), STONE.darkened(0.12), mid)
		for m in 2:   # créneaux
			var c0 := lerpf(a, b, 0.5 * m + 0.08)
			var c1 := lerpf(a, b, 0.5 * m + 0.36)
			var f0: Vector3 = P.call(c0, -0.2, h)
			var f1: Vector3 = P.call(c1, -0.2, h)
			var b0: Vector3 = P.call(c0, 0.7, h)
			var b1: Vector3 = P.call(c1, 0.7, h)
			var u := Vector3.UP * 1.25
			var q := (f0 + b1) * 0.5 + u * 0.5
			for e in [[f0, f1], [f1, b1], [b1, b0], [b0, f0]]:
				k.quad(e[0], e[1], e[1] + u, e[0] + u, STONE.lightened(0.06), q)
			k.quad(f0 + u, f1 + u, b1 + u, b0 + u, SNOW, q)
	for e in [[s0, s0 + 3.0], [s1, s1 - 3.0]]:   # bouts
		var q: Vector3 = P.call(e[1], th * 0.5, 0.0)
		k.quad(P.call(e[0], -0.7, -3.0), P.call(e[0], th + 1.0, -3.0), P.call(e[0], th, h), P.call(e[0], -0.2, h), STONE, q)

## Tour ronde en pierre, toit conique vert-de-gris enneigé.
func _tower(p: Vector3, r: float, h: float, roof: float, foot := 14.0) -> void:
	k.cyl(p - Vector3.UP * foot, p + Vector3.UP * h * 0.35, r * 1.10, r, 12, STONE.darkened(0.08))
	k.cyl(p + Vector3.UP * h * 0.35, p + Vector3.UP * h, r, r, 12, STONE)
	k.cyl(p + Vector3.UP * h, p + Vector3.UP * (h + 1.3), r * 1.16, r * 1.16, 12, STONE.lightened(0.08))
	k.cyl(p + Vector3.UP * (h + 1.3), p + Vector3.UP * (h + 1.3 + roof), r * 1.22, 0.05, 12, COPPER)
	k.cyl(p + Vector3.UP * (h + 1.25), p + Vector3.UP * (h + 1.3 + roof * 0.24), r * 1.26, r * 0.96, 12, SNOW)
	k.cyl(p + Vector3.UP * (h + roof), p + Vector3.UP * (h + roof + 3.4), 0.10, 0.06, 4, Color("e8c55a"))
	for a in 4:
		var d := Vector3(sin(a * TAU / 4 + 0.4), 0, cos(a * TAU / 4 + 0.4))
		g.xf = k.xf * Transform3D(Basis(Vector3.UP, a * TAU / 4 + 0.4), p + d * r * 1.0 + Vector3.UP * h * 0.62)
		g.box(Vector3.ZERO, Vector3(0.55, 1.7, 0.16), LIT)
	g.xf = k.xf

func _flag(p: Vector3, h: float, kind: String, s := 1.0) -> void:
	k.cyl(p, p + Vector3.UP * h, 0.09 * s, 0.06 * s, 5, Color("e8e8ea"))
	var w := 3.0 * s
	var hh := 1.8 * s
	var o := p + Vector3(w * 0.5, h - hh * 0.6, 0)
	if kind == "canada":
		k.box(o, Vector3(w, hh, 0.07), Color.WHITE)
		for x in [-0.375, 0.375]:
			k.box(o + Vector3(x * w, 0, 0), Vector3(w * 0.25, hh, 0.10), Color("d8262e"))
		k.box(o + Vector3(0, 0.05, 0), Vector3(w * 0.24, w * 0.24, 0.10), Color("d8262e"), Vector2(0.15, 1.0))
	else:   # fleurdelisé
		k.box(o, Vector3(w, hh, 0.07), Color("1f56b0"))
		k.box(o, Vector3(w, hh * 0.18, 0.10), Color.WHITE)
		k.box(o, Vector3(w * 0.12, hh, 0.10), Color.WHITE)
		for x in [-0.28, 0.28]:
			for y in [-0.3, 0.3]:
				k.box(o + Vector3(x * w, y * hh, 0), Vector3(0.22, 0.40, 0.11) * s, Color.WHITE, Vector2(0.2, 1.0))

func _lamp(p: Vector3, h := 4.6) -> void:   # lampadaire de fonte à trois globes
	k.cyl(p - Vector3.UP * 2.0, p + Vector3.UP * 0.7, 0.20, 0.15, 6, IRON)
	k.cyl(p + Vector3.UP * 0.7, p + Vector3.UP * h, 0.08, 0.06, 5, IRON)
	k.box(p + Vector3.UP * (h - 0.35), Vector3(1.3, 0.08, 0.08), IRON)
	for q in [Vector3(-0.62, h - 0.05, 0), Vector3(0.62, h - 0.05, 0), Vector3(0, h + 0.3, 0)]:
		g.ball(p + q, Vector3.ONE * 0.25, Color("ffe6b0"), 3, 7)
	_halo(p + Vector3.UP * h, 2.6)

func _fir(p: Vector3, s := 1.0) -> void:
	firs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), k.xf * p))

## Pavillon octogonal de la Terrasse, toit pointu.
func _kiosk(p: Vector3, col: Color, r := 3.4) -> void:
	k.cyl(p - Vector3.UP * 1.0, p + Vector3.UP * 0.5, r * 1.05, r * 1.05, 8, STONE)
	for i in 8:
		var a := TAU * i / 8.0
		var d := Vector3(cos(a), 0, sin(a)) * r * 0.92
		k.cyl(p + d + Vector3.UP * 0.5, p + d + Vector3.UP * 3.7, 0.13, 0.13, 5, Color("f4efe2"))
		var a1 := TAU * (i + 1) / 8.0
		var d1 := Vector3(cos(a1), 0, sin(a1)) * r * 0.92
		if i != 1:
			k.tube([p + d + Vector3.UP * 1.45, p + d1 + Vector3.UP * 1.45], 0.07, col, 4)
		k.tube([p + d + Vector3.UP * 3.45, p + d1 + Vector3.UP * 3.45], 0.12, col, 4)
	k.cyl(p + Vector3.UP * 3.65, p + Vector3.UP * 4.1, r * 1.22, r * 1.18, 8, col)
	k.cyl(p + Vector3.UP * 4.1, p + Vector3.UP * 5.3, r * 1.18, r * 0.52, 8, SNOW)
	k.cyl(p + Vector3.UP * 5.3, p + Vector3.UP * 7.9, r * 0.50, 0.05, 8, col)
	k.ball(p + Vector3.UP * 8.0, Vector3.ONE * 0.22, Color("e8c55a"), 3, 6)
	g.ball(p + Vector3.UP * 3.2, Vector3.ONE * 0.32, Color("ffe6b0"), 3, 7)
	_halo(p + Vector3.UP * 3.0, 3.6)

## Ampoules sur un fil entre deux points.
func _string(a: Vector3, b: Vector3, sag: float, n: int, cols: Array) -> void:
	var path := []
	for i in n + 1:
		var q := float(i) / n
		var p := a.lerp(b, q) - Vector3.UP * sag * 4.0 * q * (1.0 - q)
		path.append(p)
		if i > 0 and i < n:
			g.ball(p - Vector3.UP * 0.2, Vector3.ONE * 0.17, cols[i % cols.size()], 2, 5)
	k.tube(path, 0.03, Color("20242b"), 3)

func _roofed(p: Vector3, sz: Vector3, roof: float, wall: Color, rc: Color, top := Vector2(0.55, 0.12)) -> void:
	k.box(p + Vector3(0, sz.y * 0.5, 0), sz, wall)
	k.box(p + Vector3(0, sz.y + 0.35, 0), Vector3(sz.x + 1.0, 0.7, sz.z + 1.0), TRIM)
	k.box(p + Vector3(0, sz.y + 0.7 + roof * 0.5, 0), Vector3(sz.x + 0.6, roof, sz.z + 0.6), rc, top)
	k.box(p + Vector3(0, sz.y + 0.72 + roof, 0), Vector3((sz.x + 0.6) * top.x + 0.5, 0.4, (sz.z + 0.6) * top.y + 0.5), SNOW)

func _windows(p: Vector3, w: float, h: float, z: float, cols: int, rows: int, share := 0.55) -> void:
	for i in cols:
		for j in rows:
			var q := p + Vector3((i + 0.5) / cols * w - w * 0.5, (j + 0.6) / rows * h, z)
			k.box(q, Vector3(1.2, 2.0, 0.3), TRIM)
			if rng.randf() < share:
				g.box(q + Vector3(0, 0, 0.12), Vector3(0.8, 1.55, 0.2), LIT.lerp(Color("ff9a4a"), rng.randf() * 0.5))
			else:
				k.box(q + Vector3(0, 0, 0.12), Vector3(0.8, 1.55, 0.2), Color("39465f"))

# ------------------------------------------------------------ haute-ville

func _haute_ville() -> void:
	# les fortifications accompagnent le départ, puis longent le premier virage
	_wall(-0.0, 48.0, -1.0, 7.0, 6.0)
	_wall(0.0, 48.0, 1.0, 7.0, 6.0)
	_wall(57.0, 118.0, -1.0, 7.0, 6.0)
	_wall(57.0, 112.0, 1.0, 7.0, 6.0)
	_wall(150.0, 246.0, -1.0, 8.0, 3.4, 20.0)
	_wall(276.0, 338.0, 1.0, 7.5, 5.5, 26.0)
	for z in [[118.0, -1.0], [112.0, 1.0], [246.0, -1.0], [276.0, 1.0], [338.0, 1.0]]:
		_use(_at(z[0], z[1] * (_edge(z[0], z[1]) + 9.0)))
		_tower(Vector3.ZERO, 3.3, 11.5, 7.5)
	_gate(52.0)
	for z in [[8.0, 1.0], [30.0, 1.0], [8.0, -1.0], [30.0, -1.0], [78.0, 1.0], [78.0, -1.0], [98.0, 1.0], [98.0, -1.0]]:
		_use(_at(z[0], z[1] * (_edge(z[0], z[1]) + 4.4), _edge_y(z[0], z[1]) + 0.8))
		_lamp(Vector3.ZERO)
	for z in [[18.0, 1.0], [18.0, -1.0], [40.0, 1.0], [40.0, -1.0], [66.0, 1.0], [66.0, -1.0], [88.0, 1.0], [88.0, -1.0]]:
		_use(_at(z[0], z[1] * (_edge(z[0], z[1]) + 4.7), _edge_y(z[0], z[1]) + 0.2))
		_fir(Vector3.ZERO, 0.75)
	_use(_at(116.0, -(_edge(116.0, -1.0) + 14.0), 16.0))
	_flag(Vector3.ZERO, 8.0, "quebec", 1.5)

## Porte Saint-Louis : grande arche de pierre, créneaux, tour à toit conique.
func _gate(s: float) -> void:
	_use(_at(s))
	var a := t.half_width(s) + 1.5   # demi-ouverture
	var spring := 4.0
	var rise := 6.2
	var top := 13.6
	var zf := 3.6
	var out := a + 5.6
	var n := 12
	for z in [zf, -zf]:
		var ref := Vector3(0, 6, 0)
		for i in n:
			var p0 := PI * i / n
			var p1 := PI * (i + 1) / n
			var x0 := -cos(p0) * a
			var x1 := -cos(p1) * a
			var y0 := spring + sin(p0) * rise
			var y1 := spring + sin(p1) * rise
			var c := STONE.darkened(0.08).lerp(STONE.lightened(0.08), rng.randf())
			k.quad(Vector3(x0, y0, z), Vector3(x1, y1, z), Vector3(x1, top, z), Vector3(x0, top, z), c, Vector3((x0 + x1) * 0.5, top, 0))
			# claveaux clairs autour de l'arche
			var gr := 1.0 + 1.1 / a
			var gy := 1.0 + 1.1 / rise
			var o := Vector3(0, 0, signf(z) * 0.18)
			k.quad(Vector3(x0, y0, z) + o, Vector3(x1, y1, z) + o, Vector3(x1 * gr, spring + sin(p1) * rise * gy, z) + o, Vector3(x0 * gr, spring + sin(p0) * rise * gy, z) + o,
				STONE.lightened(0.22 if i % 2 == 0 else 0.12), ref)
	for i in n:   # voûte
		var p0 := PI * i / n
		var p1 := PI * (i + 1) / n
		var v0 := Vector3(-cos(p0) * a, spring + sin(p0) * rise, 0)
		var v1 := Vector3(-cos(p1) * a, spring + sin(p1) * rise, 0)
		k.quad(v0 + Vector3(0, 0, zf), v1 + Vector3(0, 0, zf), v1 - Vector3(0, 0, zf), v0 - Vector3(0, 0, zf), STONE.darkened(0.25), v0 * 3.0)
	for x in [-1.0, 1.0]:
		var cx: float = x * (a + out) * 0.5
		k.box(Vector3(cx, (top - 12.0) * 0.5, 0), Vector3(out - a, top + 12.0, zf * 2.0), STONE)
		k.box(Vector3(cx, 1.4, 0), Vector3(out - a + 0.5, 1.0, zf * 2.0 + 0.5), STONE.lightened(0.10))
		g.box(Vector3(cx, 8.2, zf + 0.04), Vector3(0.8, 2.4, 0.2), LIT)
		g.box(Vector3(x * (a + 0.9), 5.6, zf + 0.5), Vector3(0.5, 0.8, 0.5), Color("ffe6b0"))
		k.box(Vector3(x * (a + 0.9), 6.15, zf + 0.5), Vector3(0.7, 0.3, 0.7), IRON, Vector2(0.2, 0.2))
		_halo(Vector3(x * (a + 0.9), 5.6, zf + 0.6), 2.4)
	k.box(Vector3(0, top + 0.25, 0), Vector3(out * 2.0 + 0.8, 0.6, zf * 2.0 + 0.9), STONE.lightened(0.14))
	k.box(Vector3(0, top + 0.6, 0), Vector3(out * 2.0, 0.2, zf * 2.0), SNOW)
	for i in 13:
		for z in [zf, -zf]:
			k.box(Vector3((i - 6) * out / 6.4, top + 1.2, z), Vector3(1.35, 1.3, 0.7), STONE.lightened(0.05), Vector2.ONE, SNOW)
	# tour carrée d'un côté, tour ronde plus haute de l'autre
	_roofed(Vector3(-out - 2.4, -10, 0), Vector3(6.4, 28.5, 7.6), 6.5, STONE.lightened(0.03), COPPER, Vector2(0.05, 0.1))
	_tower(Vector3(out + 2.6, 0, 0.4), 3.7, 20.0, 10.0)
	for y in [6.0, 11.5]:
		g.box(Vector3(-out - 2.4, y, 3.84), Vector3(1.0, 2.2, 0.2), LIT)
	_flag(Vector3(-out - 2.4, 25.0, 0), 6.0, "quebec", 1.3)
	_flag(Vector3(0, top + 0.5, 0), 6.5, "canada", 1.3)
	# bannière de la course et fronton
	k.box(Vector3(0, top - 1.45, zf + 0.35), Vector3(a * 1.75, 2.3, 0.3), Color("b3262e"))
	Decor._label(root, k.xf * Transform3D(Basis(), Vector3(0, top - 1.45, zf + 0.54)), "VIEUX-QUÉBEC", 2.0, Color.WHITE)
	k.box(Vector3(0, top + 1.8, zf), Vector3(a * 1.25, 2.3, 1.0), STONE.lightened(0.16), Vector2(0.94, 1.0), SNOW)
	Decor._label(root, k.xf * Transform3D(Basis(), Vector3(0, top + 1.7, zf + 0.54)), "PORTE SAINT-LOUIS", 1.0, Color("2b2f36"))

## Bastion rond au cœur de la grande épingle, canons et drapeau.
func _bastion() -> void:
	var c := _bastion_at(t)
	_use(Transform3D(Basis(Vector3.UP, t.yaw_at(740.0)), c))
	var r := 13.0
	for i in 5:
		var y0 := lerpf(-9.0, 7.0, i / 5.0)
		var y1 := lerpf(-9.0, 7.0, (i + 1) / 5.0)
		k.cyl(Vector3(0, y0, 0), Vector3(0, y1, 0), r + 2.2 * (1.0 - i / 5.0), r + 2.2 * (1.0 - (i + 1) / 5.0), 20, STONE.darkened(0.10).lerp(STONE.lightened(0.10), rng.randf()))
	k.cyl(Vector3(0, 7.0, 0), Vector3(0, 7.25, 0), r + 0.3, r + 0.3, 20, SNOW)
	for i in 20:
		var a := TAU * (i + 0.5) / 20.0
		var o := k.xf
		k.xf = o * Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a), 0, sin(a)) * (r - 0.4))
		k.box(Vector3(0, 7.9, 0), Vector3(0.9, 1.4, 2.4), STONE.lightened(0.06), Vector2.ONE, SNOW)
		if i % 4 == 0:   # canon entre deux merlons
			k.xf = o * Transform3D(Basis(Vector3.UP, -a - TAU / 40.0), Vector3.ZERO)
			k.cyl(Vector3(r - 3.4, 8.0, 0), Vector3(r + 0.9, 8.3, 0), 0.42, 0.28, 8, Color("2a2e35"))
		k.xf = o
	_tower(Vector3(0, 7, 0), 4.0, 9.5, 8.5, 2.0)
	_flag(Vector3(0, 26, 0), 7.0, "canada", 2.0)
	for a in 6:
		var d := Vector3(cos(a * TAU / 6), 0, sin(a * TAU / 6)) * 9.0
		_lamp(d + Vector3.UP * 7.2, 3.6)

# ------------------------------------------------------------ glissade de la Terrasse

func _slide() -> void:
	_use(Transform3D.IDENTITY)
	var wood := SledModels.WOOD
	# bourrelets de neige entre les couloirs
	for l in Track.LANES - 1:
		var d := (l + 1 - Track.LANES * 0.5) * Track.LANE_W
		var s := Track.LANE_A
		while s < Track.LANE_B:
			var e := minf(s + 3.5, Track.LANE_B)
			var P := func(q: float, x: float, y: float) -> Vector3:
				var f := smoothstep(0.0, 6.0, q - Track.LANE_A) * smoothstep(0.0, 6.0, Track.LANE_B - q)
				return t.point(q, d + x, y * f + 0.01)
			var ref := t.point((s + e) * 0.5, d, -1.0)
			var prof := [Vector2(-0.42, 0.0), Vector2(-0.18, 0.46), Vector2(0.18, 0.46), Vector2(0.42, 0.0)]
			for i in 3:
				var a: Vector2 = prof[i]
				var b: Vector2 = prof[i + 1]
				k.quad(P.call(s, a.x, a.y), P.call(e, a.x, a.y), P.call(e, b.x, b.y), P.call(s, b.x, b.y), SNOW if i == 1 else Color("9fc4e4"), ref)
			s = e
	# clôtures de bois à trois lisses
	for side in [-1.0, 1.0]:
		var s := Track.SLIDE_A - 26.0
		while s < Track.TERRACE_B - 24.0:
			var n := s + 4.0
			var A: Vector3 = t.center(s) + t.right(s) * side * (_edge(s, side) + 1.5) + Vector3.UP * _edge_y(s, side)
			var B: Vector3 = t.center(n) + t.right(n) * side * (_edge(n, side) + 1.5) + Vector3.UP * _edge_y(n, side)
			k.cyl(A, A + Vector3.UP * 3.0, 0.16, 0.14, 5, wood.darkened(0.28))
			for y in [1.75, 2.25, 2.75]:
				k.tube([A + Vector3.UP * y, B + Vector3.UP * y], 0.10, wood.darkened(0.12 if y > 2.5 else 0.22), 4)
			s = n
	# grandes arches d'acier gris, une lampe rouge ou orange de chaque côté
	for i in 10:
		var s := Track.SLIDE_A + 14.0 + i * 17.0
		_use(_at(s))
		var w := t.half_width(s) + 1.7
		for z in [0.0, 1.5]:
			var path := []
			for j in 11:
				var q := PI * j / 10.0
				path.append(Vector3(-signf(cos(q)) * pow(absf(cos(q)), 0.7) * w, sin(q) * 8.0 - 0.4, -z))
			k.tube(path, 0.15, Color("9aa3ad"), 5)
		for j in range(1, 10, 2):
			var q := PI * j / 10.0
			var p := Vector3(-signf(cos(q)) * pow(absf(cos(q)), 0.7) * w, sin(q) * 8.0 - 0.4, 0)
			k.tube([p, p - Vector3(0, 0, 1.5)], 0.08, Color("9aa3ad"), 4)
			g.ball(p + Vector3(0, -0.32, -0.7), Vector3.ONE * 0.24, Color("ff5a3a") if (i + j / 2) % 2 == 0 else Color("ffb347"), 3, 6)
		_halo(Vector3(0, 7.2, -0.7), 3.0, Color("ff9a4a"))
	# cabane de départ, à cheval sur les quatre couloirs
	var s0 := Track.SLIDE_A - 4.0
	_use(_at(s0))
	var w0 := t.half_width(s0) + 2.4
	for x in [-w0, w0]:
		for z in [-3.0, 3.0]:
			k.box(Vector3(x, 0.0, z), Vector3(0.7, 17.0, 0.7), wood.darkened(0.2))
		k.box(Vector3(x + signf(x) * 1.6, 1.0, 0), Vector3(3.0, 15.0, 6.0), Color("3f7f6c"))
		g.box(Vector3(x + signf(x) * 1.6, 4.6, 3.05), Vector3(1.4, 1.5, 0.2), LIT)
	k.box(Vector3(0, 8.9, 0), Vector3(w0 * 2.0 + 7.4, 1.3, 7.2), TRIM)
	k.box(Vector3(0, 11.2, 0), Vector3(w0 * 2.0 + 8.0, 3.4, 8.0), COPPER, Vector2(0.86, 0.05))
	k.box(Vector3(0, 12.2, 0), Vector3((w0 * 2.0 + 8.0) * 0.94, 1.5, 4.0), SNOW, Vector2(0.94, 0.06))
	k.box(Vector3(0, 8.9, 3.7), Vector3(w0 * 1.72, 1.9, 0.3), Color("8c2f2a"))
	Decor._label(root, k.xf * Transform3D(Basis(), Vector3(0, 8.9, 3.9)), "GLISSADE DE LA TERRASSE", 1.25, Color("fff3d6"))
	for l in Track.LANES:   # numéro des couloirs
		var x := t.lane_center(l)
		k.box(Vector3(x, 7.35, 3.5), Vector3(1.5, 1.15, 0.2), Color("f6f3ec"))
		Decor._label(root, k.xf * Transform3D(Basis(), Vector3(x, 7.35, 3.64)), str(l + 1), 1.0, Color("8c2f2a"))
		g.ball(Vector3(x, 6.45, 3.3), Vector3.ONE * 0.2, Color("ffe6b0"), 3, 6)
	_flag(Vector3(-w0, 12.6, 0), 4.5, "quebec")
	_flag(Vector3(w0, 12.6, 0), 4.5, "canada")

# ------------------------------------------------------------ promenade Dufferin

func _terrace() -> void:
	_use(Transform3D.IDENTITY)
	var wood := Color("9a7a58")
	var s := Track.TERRACE_A + 2.0
	while s < Track.TERRACE_B - 10.0:
		var e := minf(s + 5.0, Track.TERRACE_B - 10.0)
		for q in [[-1.0, 3.4, 27.0], [1.0, 3.4, 14.0]]:   # tablier de bois : large côté Château, étroit côté ville
			var P := func(x: float, o: float, y: float) -> Vector3:
				return t.center(x) + t.right(x) * q[0] * (_edge(x, q[0]) + o) + Vector3.UP * (1.9 + y)
			var ref: Vector3 = P.call(s, 9.0, -20.0)
			var mid := lerpf(q[1], q[2], 0.45)
			k.quad(P.call(s, q[1], 0.0), P.call(e, q[1], 0.0), P.call(e, mid, 0.0), P.call(s, mid, 0.0), wood.lerp(SNOW, 0.55 + 0.2 * rng.randf()), ref)
			k.quad(P.call(s, mid, 0.0), P.call(e, mid, 0.0), P.call(e, q[2], 0.0), P.call(s, q[2], 0.0), SNOW, ref)
			k.quad(P.call(s, q[2], 0.0), P.call(e, q[2], 0.0), P.call(e, q[2] + 1.0, -16.0), P.call(s, q[2] + 1.0, -16.0), STONE.darkened(0.1), P.call(s, 0.0, -8.0))
		s = e
	# garde-corps de fonte côté ville
	s = Track.TERRACE_A + 4.0
	while s < Track.TERRACE_B - 16.0:
		if absf(s + 2.0 - Track.CHATEAU_S) > 20.0:
			var a := t.center(s) + t.right(s) * (_edge(s, 1.0) + 13.4) + Vector3.UP * 1.9
			var b := t.center(s + 4.0) + t.right(s + 4.0) * (_edge(s + 4.0, 1.0) + 13.4) + Vector3.UP * 1.9
			k.cyl(a, a + Vector3.UP * 1.3, 0.09, 0.09, 4, Color("3f7f6c"))
			k.tube([a + Vector3.UP * 1.2, b + Vector3.UP * 1.2], 0.07, Color("3f7f6c"), 4)
			k.tube([a + Vector3.UP * 0.6, b + Vector3.UP * 0.6], 0.05, Color("3f7f6c"), 4)
		s += 4.0
	for q in [[1092.0, -1.0, 0], [1150.0, -1.0, 1], [1272.0, -1.0, 0], [1318.0, -1.0, 1], [1112.0, 1.0, 1], [1300.0, 1.0, 0]]:
		_use(_at(q[0], q[1] * (_edge(q[0], q[1]) + 8.4), 1.9))
		_kiosk(Vector3.ZERO, [Color("3f8a6e"), Color("c23b30")][q[2]])
	for i in 11:
		var x := Track.TERRACE_A + 14.0 + i * 24.0
		for side in [-1.0, 1.0]:
			if side > 0.0 and absf(x - Track.CHATEAU_S) < 20.0:
				continue
			_use(_at(x, side * (_edge(x, side) + 4.2), 1.9))
			_lamp(Vector3.ZERO)
	for i in 12:
		var x := Track.TERRACE_A + 26.0 + i * 22.0
		_use(_at(x, -(_edge(x, -1.0) + 13.5 + (i % 2) * 5.0), 1.7))
		_fir(Vector3.ZERO, 0.9 + 0.3 * (i % 3) * 0.5)
	for i in 6:
		var x := Track.TERRACE_A + 30.0 + i * 40.0
		_use(_at(x, -(_edge(x, -1.0) + 6.2), 1.9))
		_flag(Vector3.ZERO, 7.5, "canada" if i % 2 == 0 else "quebec")
	for i in 90:   # promeneurs
		var x := rng.randf_range(Track.TERRACE_A + 10.0, Track.TERRACE_B - 16.0)
		var side := -1.0 if rng.randf() < 0.7 else 1.0
		if side > 0.0 and absf(x - Track.CHATEAU_S) < 20.0:
			continue
		var p := t.center(x) + t.right(x) * side * (_edge(x, side) + rng.randf_range(4.0, 12.0 if side > 0.0 else 22.0)) + Vector3.UP * 1.9
		folk.append([p, rng.randf() * TAU])

func _chateau() -> void:
	var s := Track.CHATEAU_S
	var xf := _facing(_at(s, -58.0, 1.4), PI / 2)   # façade vers la promenade
	_use(xf)
	var b := BRICK
	var c := COPPER
	var st := Color("cbbfa9")
	k.cyl(Vector3(0, -120, 0), Vector3(0, -5, 0), 130, 70, 14, SNOW.lerp(STONE, 0.35))   # cap Diamant
	k.box(Vector3(0, -5, 2), Vector3(122, 11, 50), STONE, Vector2(0.98, 0.96), SNOW)
	# ailes de longueur et de hauteur inégales, soubassement de pierre
	_wing(Vector3(-31, 0, 0), Vector3(40, 24, 16), 11)
	_wing(Vector3(30, 0, 0), Vector3(36, 20, 16), 10)
	_wing(Vector3(-52, 0, 5), Vector3(15, 31, 22), 14, Vector2(0.15, 0.35))
	_wing(Vector3(50, 0, 5), Vector3(15, 27, 22), 13, Vector2(0.15, 0.35))
	_windows(Vector3(-30, 4, 0), 28, 19, 8.1, 8, 5)
	_windows(Vector3(29, 4, 0), 24, 15, 8.1, 7, 4)
	_windows(Vector3(-52, 4, 0), 12, 26, 16.1, 3, 6)
	_windows(Vector3(50, 4, 0), 12, 22, 16.1, 3, 5)
	# donjon central : toit très haut et raide
	_wing(Vector3(0, 0, -1), Vector3(25, 50, 21), 24, Vector2(0.40, 0.10))
	_windows(Vector3(0, 4, 0), 19, 45, 9.6, 5, 11, 0.6)
	for y in [23.0, 41.0]:
		k.box(Vector3(0, y, 9.7), Vector3(25.6, 0.9, 1.0), TRIM)
	for x in [-12.5, 12.5]:
		_turret(Vector3(x, 0, 9.5), 2.9, 49, 14)
		_turret(Vector3(x, 30, -11), 2.5, 20, 13)
	for x in [-6.5, 0.0, 6.5]:
		_dormer(Vector3(x, 51, 8.2), 3.2, 5.0)
	for x in [-3.6, 3.6]:
		_dormer(Vector3(x, 59.5, 5.6), 2.2, 3.4)
	for x in [-46.0, -40.0, -34.0, -28.0, -22.0, -16.0]:
		_dormer(Vector3(x, 24.4, 6.6), 2.7, 3.8)
	for x in [16.0, 22.0, 28.0, 34.0, 40.0]:
		_dormer(Vector3(x, 20.4, 6.6), 2.7, 3.8)
	for z in [[-59.0, 30.0], [-45.0, 30.0], [43.0, 26.0], [57.0, 26.0]]:
		_turret(Vector3(z[0], 0, 15.5), 2.5, z[1], 12)
	for x in [-37.0, -25.0, 21.0, 35.0]:
		k.box(Vector3(x, 33, -3), Vector3(2.0, 9, 1.4), b.darkened(0.15), Vector2.ONE, SNOW)
	# corps avancé et porche illuminé
	_wing(Vector3(0, 0, 15), Vector3(19, 15, 13), 9, Vector2(0.5, 0.2))
	_windows(Vector3(0, 5, 7), 16, 9, 14.6, 5, 2, 0.8)
	for x in [-5.0, 0.0, 5.0]:
		g.box(Vector3(x, 2.4, 21.7), Vector3(2.6, 3.8, 0.2), Color("ffc26a"))
		k.box(Vector3(x, 4.6, 22.2), Vector3(3.4, 0.4, 1.6), c)
	for x in [-46.0, -22.0, -9.0, 9.0, 22.0, 46.0]:   # projecteurs au pied de la façade
		_halo(Vector3(x, 4.0, 18.0 if absf(x) < 30.0 else 20.0), 8.0, Color("ff9a4a"))
	_flag(Vector3(0, 74.0, -1), 11.0, "canada", 2.6)
	_flag(Vector3(-52, 45.0, 5), 7.0, "quebec", 1.8)
	k.box(Vector3(0, 1.6, 8.0), Vector3(118, 3.4, 1.2), st)

func _wing(p: Vector3, sz: Vector3, roof: float, top := Vector2(0.86, 0.10)) -> void:
	_roofed(p, sz, roof, BRICK.lightened(rng.randf() * 0.06), COPPER, top)
	k.box(p + Vector3(0, 2.0, 0), Vector3(sz.x + 0.5, 4.0, sz.z + 0.5), Color("cbbfa9"))
	for x in [-0.5, 0.5]:   # chaînes d'angle
		k.box(p + Vector3(x * sz.x, sz.y * 0.5, sz.z * 0.5), Vector3(0.9, sz.y, 0.5), TRIM)

func _turret(p: Vector3, r: float, h: float, roof: float) -> void:
	k.cyl(p, p + Vector3.UP * h, r, r, 9, BRICK.lightened(0.08))
	k.cyl(p + Vector3.UP * h, p + Vector3.UP * (h + 0.8), r * 1.18, r * 1.18, 9, TRIM)
	k.cyl(p + Vector3.UP * (h + 0.8), p + Vector3.UP * (h + roof), r * 1.14, 0.0, 9, COPPER)
	k.cyl(p + Vector3.UP * (h + 0.75), p + Vector3.UP * (h + 2.4), r * 1.17, r * 1.0, 9, SNOW)
	k.cyl(p + Vector3.UP * (h + roof * 0.93), p + Vector3.UP * (h + roof + 2.0), 0.12, 0.05, 4, Color("e8c55a"))
	for i in 3:
		var y := h * (0.35 + 0.22 * i)
		g.box(p + Vector3(0, y, r + 0.02), Vector3(0.6, 1.5, 0.2), LIT)

func _dormer(p: Vector3, w: float, h: float) -> void:
	_roofed(p, Vector3(w, h * 0.55, 3), h * 0.75, BRICK, COPPER, Vector2(0.0, 0.9))
	g.box(p + Vector3(0, h * 0.28, 1.52), Vector3(w * 0.42, h * 0.38, 0.12), LIT)

## Patinoire de la place, au bord du faux plat.
func _rink() -> void:
	var s := Track.CHATEAU_S
	var c := _at(s, t.half_width(s) + 20.0, 1.7)
	_use(c)
	k.cyl(Vector3(0, -22, 0), Vector3(0, -0.02, 0), 17.0, 15.6, 24, STONE.darkened(0.05))
	k.cyl(Vector3(0, -0.02, 0), Vector3(0, 0.06, 0), 15.6, 15.6, 24, SNOW)
	k.cyl(Vector3(0, 0.0, 0), Vector3(0, 0.12, 0), 11.6, 11.6, 24, Color("8ecbe6"))
	for i in 24:   # bande
		var a := TAU * i / 24.0
		var b := TAU * (i + 1) / 24.0
		var p := Vector3(cos(a), 0, sin(a)) * 11.8
		var q := Vector3(cos(b), 0, sin(b)) * 11.8
		k.quad(p, q, q + Vector3.UP * 0.75, p + Vector3.UP * 0.75, Color("f6f3ec") if i % 6 else Color("d8262e"), Vector3.ZERO)
		k.quad(p, q, q + Vector3.UP * 0.75, p + Vector3.UP * 0.75, Color("e4e9ee"), Vector3(cos(a), 0, sin(a)) * 40.0)
	var mast := Vector3(0, 9.5, 0)
	k.cyl(Vector3.ZERO, mast, 0.16, 0.10, 6, IRON)
	g.ball(mast + Vector3.UP * 0.4, Vector3.ONE * 0.6, Color("fff0c0"), 4, 8)
	_halo(mast, 5.0)
	var cols := [Color("ffd23c"), Color("ff5a4a"), Color("5fd4ff"), Color("8be36b")]
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		var p := Vector3(cos(a), 0, sin(a)) * 13.4
		k.cyl(p, p + Vector3.UP * 4.4, 0.08, 0.06, 5, IRON)
		_string(mast, p + Vector3.UP * 4.4, 0.9, 9, cols)
	var ring := []
	for i in 14:
		ring.append(Transform3D(Basis(Vector3.UP, -TAU * i / 14.0 + PI), Vector3(cos(TAU * i / 14.0), 0, sin(TAU * i / 14.0)) * (6.0 + 4.0 * float((i * 5) % 7) / 6.0)))
	var sk := Skaters.new()
	sk.transform = c.translated_local(Vector3(0, 0.12, 0))
	root.add_child(sk)
	Decor.people(sk, ring, rng)

class Skaters extends Node3D:
	func _process(dt: float) -> void:
		rotate_y(-dt * 0.45)

# ------------------------------------------------------------ basse-ville

## Rangée de maisons le long de la piste ; l'écart tient compte du rayon des virages.
func _row(s0: float, s1: float, side: float, old: bool, front := 4.4) -> void:
	var s := s0
	while s < s1:
		var w := rng.randf_range(7.0, 9.5)
		var dep := 8.0
		var off := _edge(s, side) + front
		var stretch := clampf(1.0 + t.curv_at(s) * off * side, 0.45, 2.0)
		var m := s + w * 0.5 / stretch
		off = _edge(m, side) + front
		_house(_facing(_at(m, side * (off + dep * 0.5), maxf(0.0, _edge_y(m, side) - 1.0)), -side * PI / 2), w, dep, old)
		s += (w + rng.randf_range(0.1, 0.9)) / stretch

func _house(xf: Transform3D, w: float, dep: float, old: bool) -> void:
	_use(xf)
	var walls := [Color("5f86ad"), Color("a8a49c"), Color("c86f4e"), Color("e6d6b4"), Color("b5523e"), Color("d9a94f"), Color("8b9a86")]
	var roofs := [Color("c23b30"), Color("3f7f6c"), Color("2f5f94"), Color("7a4a34"), Color("d1572f")]
	var paint := [Color("c8322b"), Color("1f56b0"), Color("2f7d4f"), Color("f0b429"), Color("26282e"), Color("7d3c98")]
	var h := rng.randf_range(7.5, 11.0)
	var wc: Color = STONE.lightened(rng.randf_range(0.05, 0.25)).lerp(Color("cbbfa9"), 0.35) if old else walls[rng.randi() % walls.size()]
	var rc: Color = roofs[rng.randi() % roofs.size()]
	var pc: Color = paint[rng.randi() % paint.size()]
	var z := dep * 0.5
	k.box(Vector3(0, h * 0.5 - 8, 0), Vector3(w, h + 16, dep), wc)
	var rh := rng.randf_range(3.8, 5.4)
	k.box(Vector3(0, h + rh * 0.5, 0), Vector3(w + 0.5, rh, dep + 1.1), rc, Vector2(0.97, 0.02))
	k.box(Vector3(0, h + rh * 0.76, 0), Vector3(w + 0.6, rh * 0.56, (dep + 1.1) * 0.6), SNOW, Vector2(0.97, 0.03))
	k.box(Vector3(w * 0.36, h + rh * 0.8, -1.2), Vector3(1.0, 3.6, 1.2), STONE, Vector2.ONE, SNOW)
	# vitrine éclairée, porte et auvent rayé
	k.box(Vector3(0, 1.8, z), Vector3(w * 0.9, 3.7, 0.25), pc.darkened(0.15))
	g.box(Vector3(-w * 0.17, 1.9, z + 0.1), Vector3(w * 0.44, 2.1, 0.2), Color("ffc873"))
	k.box(Vector3(-w * 0.17, 1.9, z + 0.16), Vector3(0.12, 2.1, 0.16), pc.darkened(0.15))
	k.box(Vector3(w * 0.27, 1.5, z + 0.12), Vector3(1.4, 2.9, 0.2), pc.darkened(0.45))
	g.box(Vector3(w * 0.27, 2.2, z + 0.2), Vector3(0.8, 1.0, 0.1), LIT)
	if rng.randf() < 0.65:
		for i in 6:
			var x0 := (i - 3) * w * 0.15
			var c := pc if i % 2 == 0 else Color("f6f3ec")
			k.quad(Vector3(x0, 4.2, z), Vector3(x0 + w * 0.15, 4.2, z), Vector3(x0 + w * 0.15, 3.4, z + 1.5), Vector3(x0, 3.4, z + 1.5), c, Vector3(x0, 0, z))
			k.quad(Vector3(x0, 3.4, z + 1.5), Vector3(x0 + w * 0.15, 3.4, z + 1.5), Vector3(x0 + w * 0.15, 3.05, z + 1.5), Vector3(x0, 3.05, z + 1.5), c, Vector3(x0, 3.2, z))
	# étages
	for i in 3:
		for j in 1 + int(h > 9.0):
			var p := Vector3((i - 1) * w * 0.29, 5.6 + j * 2.9, z)
			k.box(p, Vector3(1.4, 1.8, 0.18), Color.WHITE)
			if rng.randf() < 0.7:
				g.box(p + Vector3(0, 0, 0.06), Vector3(1.0, 1.4, 0.18), LIT.lerp(Color("ff9a4a"), rng.randf() * 0.4))
			else:
				k.box(p + Vector3(0, 0, 0.06), Vector3(1.0, 1.4, 0.18), Color("39465f"))
			for x in [-0.92, 0.92]:
				k.box(p + Vector3(x, 0, 0.02), Vector3(0.38, 1.8, 0.16), pc)
	if rng.randf() < 0.4:   # balcon de bois
		k.box(Vector3(0, 4.45, z + 0.8), Vector3(w * 0.86, 0.18, 1.6), Color("6b4a30"), Vector2.ONE, SNOW)
		k.tube([Vector3(-w * 0.42, 5.4, z + 1.5), Vector3(w * 0.42, 5.4, z + 1.5)], 0.07, Color("f6f3ec"), 4)
		for i in 7:
			k.box(Vector3((i - 3) * w * 0.14, 4.95, z + 1.5), Vector3(0.08, 0.9, 0.08), Color("f6f3ec"))
	else:   # enseigne suspendue, perpendiculaire à la façade
		var sx := w * 0.44 * (1.0 if rng.randf() < 0.5 else -1.0)
		var sc: Color = paint[rng.randi() % paint.size()]
		k.tube([Vector3(sx, 5.5, z), Vector3(sx, 5.5, z + 2.3)], 0.06, IRON, 4)
		k.tube([Vector3(sx, 6.4, z), Vector3(sx, 5.5, z + 1.6)], 0.04, IRON, 3)
		if rng.randf() < 0.5:
			k.box(Vector3(sx, 4.65, z + 1.4), Vector3(0.14, 1.3, 1.6), sc)
			for q in [-0.1, 0.1]:
				k.box(Vector3(sx + q, 4.65, z + 1.4), Vector3(0.05, 0.5, 1.1), Color("fff3d6"))
		else:
			k.cyl(Vector3(sx - 0.08, 4.6, z + 1.4), Vector3(sx + 0.08, 4.6, z + 1.4), 0.8, 0.8, 10, sc)
			k.cyl(Vector3(sx - 0.12, 4.6, z + 1.4), Vector3(sx + 0.12, 4.6, z + 1.4), 0.42, 0.42, 8, Color("fff3d6"))
	for x in [-1.0, 1.0]:   # lucarnes
		k.box(Vector3(x * w * 0.22, h + 1.3, z * 0.66), Vector3(1.5, 1.9, 2.2), wc)
		k.box(Vector3(x * w * 0.22, h + 2.7, z * 0.66), Vector3(1.9, 1.0, 2.5), SNOW, Vector2(0.0, 1.0))
		g.box(Vector3(x * w * 0.22, h + 1.3, z * 0.66 + 1.1), Vector3(0.8, 1.1, 0.12), LIT)
	# lanterne de façade
	var lx := w * 0.05
	k.box(Vector3(lx, 4.55, z + 0.3), Vector3(0.45, 0.2, 0.45), IRON, Vector2(0.2, 0.2))
	g.box(Vector3(lx, 4.15, z + 0.3), Vector3(0.32, 0.55, 0.32), Color("ffe6b0"))
	if rng.randf() < 0.6:
		_halo(Vector3(-w * 0.1, 2.4, z + 0.9), 3.4)

func _petit_champlain() -> void:
	for side in [-1.0, 1.0]:
		_row(Track.VILLAGE_A - 14.0, Track.VILLAGE_B - 4.0, side, false)
	var cols := [Color("ffd23c"), Color("ffb347"), Color("fff0c0")]
	for i in 11:   # guirlandes d'une façade à l'autre
		var s := Track.VILLAGE_A - 8.0 + i * 15.0
		_use(Transform3D.IDENTITY)
		var a := t.center(s) - t.right(s) * (_edge(s, -1.0) + 4.6) + Vector3.UP * (9.0 + maxf(0.0, _edge_y(s, -1.0) - 1.0))
		var b := t.center(s) + t.right(s) * (_edge(s, 1.0) + 4.6) + Vector3.UP * (9.0 + maxf(0.0, _edge_y(s, 1.0) - 1.0))
		_string(a, b, 1.0, 16, cols)
	for i in 14:   # petits sapins illuminés devant les boutiques
		var s := Track.VILLAGE_A - 6.0 + i * 12.0
		var side := -1.0 if i % 2 == 0 else 1.0
		if t.bank_at(s) * side > 0.12:
			side = -side
		_use(_at(s, side * (_edge(s, side) + 2.2), _edge_y(s, side) + 0.4))
		_fir(Vector3.ZERO, 0.55)
	# portail de la rue
	var s0 := Track.VILLAGE_A - 18.0
	_use(_at(s0))
	var w := t.half_width(s0) + 1.6
	for x in [-w, w]:
		k.box(Vector3(x, 1.5, 0), Vector3(1.5, 15.0, 1.5), STONE)
		k.box(Vector3(x, 9.3, 0), Vector3(2.0, 0.8, 2.0), SNOW, Vector2(0.5, 0.5))
		g.box(Vector3(x, 6.2, 1.0), Vector3(0.5, 0.8, 0.5), Color("ffe6b0"))
		_halo(Vector3(x, 6.2, 1.2), 2.4)
	k.box(Vector3(0, 8.0, 0), Vector3(w * 2.0, 1.9, 0.5), Color("1f4a3c"))
	k.box(Vector3(0, 9.05, 0), Vector3(w * 2.0, 0.25, 0.8), SNOW)
	Decor._label(root, k.xf * Transform3D(Basis(), Vector3(0, 8.0, 0.28)), "PETIT-CHAMPLAIN", 1.5, Color("ffe6b0"))

## Le funiculaire descend le long du plongeon 4.
func _funicular() -> void:
	_use(Transform3D.IDENTITY)
	var s0 := 1553.0
	var s1 := 1634.0
	var d := 15.0
	var A: Vector3 = t.center(s0) + t.right(s0) * d + Vector3.UP * 3.0
	var B: Vector3 = t.center(s1) + t.right(s1) * d + Vector3.UP * 3.0
	var r := t.right((s0 + s1) * 0.5)
	for x in [-1.3, 1.3]:
		k.tube([A + r * x, B + r * x], 0.16, Color("5c6570"), 5)
	for i in 21:
		var p := A.lerp(B, i / 20.0)
		k.tube([p - r * 1.7, p + r * 1.7], 0.10, Color("5a3b22"), 4)
		if i % 4 == 0:
			for x in [-1.3, 1.3]:
				k.cyl(p + r * x - Vector3.UP * 14.0, p + r * x, 0.26, 0.2, 5, Color("5c6570"))
	for q in [0.30, 0.72]:   # deux cabines vitrées
		var p := A.lerp(B, q)
		_use(Transform3D(Basis(Vector3.UP, t.yaw_at(s0)), p))
		k.box(Vector3(0, 0.6, 0), Vector3(3.2, 0.9, 5.0), Color("b3261e"))
		g.box(Vector3(0, 2.0, 0), Vector3(3.0, 1.9, 4.8), Color("ffd98a"))
		for x in [-1.5, 1.5]:
			for z in [-2.4, -0.8, 0.8, 2.4]:
				k.box(Vector3(x, 2.0, z), Vector3(0.18, 2.0, 0.18), Color("b3261e"))
		k.box(Vector3(0, 3.15, 0), Vector3(3.4, 0.4, 5.2), Color("b3261e"), Vector2.ONE, SNOW)
		_halo(Vector3(0, 2.0, 0), 4.5)
	for q in [[A, "FUNICULAIRE", 4.0], [B, "", -4.0]]:
		_use(Transform3D(Basis(Vector3.UP, t.yaw_at(s0)), q[0] + t.forward(s0) * -q[2]))
		_roofed(Vector3(0, -12, 0), Vector3(6.0, 17.5, 6.5), 3.6, Color("cbbfa9"), COPPER, Vector2(0.4, 0.1))
		g.box(Vector3(0, 2.4, 3.3), Vector3(3.6, 2.4, 0.2), LIT)
		if q[1] != "":
			k.box(Vector3(0, 4.7, 3.4), Vector3(6.4, 1.1, 0.25), Color("b3261e"))
			Decor._label(root, k.xf * Transform3D(Basis(), Vector3(0, 4.7, 3.56)), q[1], 0.85, Color.WHITE)

## Place Royale : maisons de pierre et église Notre-Dame-des-Victoires face au tunnel.
func _place_royale() -> void:
	_row(2260.0, 2340.0, -1.0, true, 5.0)
	_row(2260.0, 2340.0, 1.0, true, 5.0)
	var p := _ahead(t, 2166.0, 82.0)
	_use(Transform3D(Basis(Vector3.UP, t.yaw_at(2166.0)), Vector3(p.x, t.center_y(2190.0) + 12.0, p.z)))
	k.cyl(Vector3(0, -30, 0), Vector3(0, 0, 0), 40, 30, 14, SNOW)
	var st := STONE.lightened(0.18).lerp(Color("cbbfa9"), 0.4)
	k.box(Vector3(0, 7, -8), Vector3(17, 14, 30), st)
	k.box(Vector3(0, 19, -8), Vector3(18, 10, 31), COPPER, Vector2(0.02, 0.98))
	k.box(Vector3(0, 21.2, -8), Vector3(9.8, 5.6, 31.2), SNOW, Vector2(0.03, 0.98))
	k.box(Vector3(0, 19, 7.1), Vector3(17.0, 9.6, 0.8), st, Vector2(0.02, 1.0))
	k.box(Vector3(0, 27, 3), Vector3(5, 8, 5), st)
	k.box(Vector3(0, 31.3, 3), Vector3(5.8, 0.7, 5.8), TRIM)
	k.cyl(Vector3(0, 31.6, 3), Vector3(0, 35, 3), 2.0, 2.0, 8, Color("f6f3ec"))
	g.cyl(Vector3(0, 32.2, 3), Vector3(0, 34.4, 3), 2.08, 2.08, 8, LIT)
	k.cyl(Vector3(0, 35, 3), Vector3(0, 48, 3), 2.7, 0.1, 8, COPPER)
	k.box(Vector3(0, 49.5, 3), Vector3(0.25, 3.4, 0.25), Color("e8c55a"))
	k.box(Vector3(0, 50.0, 3), Vector3(1.6, 0.25, 0.25), Color("e8c55a"))
	g.box(Vector3(0, 2.6, 7.2), Vector3(3.4, 5.2, 0.4), Color("ffc26a"))
	g.cyl(Vector3(0, 11.5, 7.1), Vector3(0, 11.5, 7.6), 1.7, 1.7, 12, Color("ffd98a"))
	for x in [-5.2, 5.2]:
		g.box(Vector3(x, 6.5, 7.1), Vector3(1.5, 4.2, 0.3), LIT)
		_lamp(Vector3(x * 2.4, 0.4, 12.0))
		_fir(Vector3(x * 1.75, 0.2, 11.0), 1.2)
	_halo(Vector3(0, 6, 10), 9.0, Color("ff9a4a"))
	for i in 5:
		var s := 2268.0 + i * 16.0
		_use(Transform3D.IDENTITY)
		_string(t.center(s) - t.right(s) * (_edge(s, -1.0) + 5.2) + Vector3.UP * 10.0, t.center(s) + t.right(s) * (_edge(s, 1.0) + 5.2) + Vector3.UP * 10.0, 1.2, 14,
			[Color("ffd23c"), Color("5fd4ff"), Color("ffffff")])

# ------------------------------------------------------------ lumières

func _lit_firs() -> void:
	var m := Decor._fir_mesh(true)
	var b := MeshKit.new(0.0)
	for i in 34:   # ampoules en spirale
		var q := i / 34.0
		var y := lerpf(1.5, 6.9, q)
		var r := lerpf(2.0, 0.35, q)
		b.ball(Vector3(cos(i * 2.4) * r, y, sin(i * 2.4) * r), Vector3.ONE * 0.13, [Color("ffd98a"), Color("ffb347"), Color("ff6a4a")][i % 3], 2, 4)
	var a := Decor._multi(root, m, firs)
	a.visibility_range_end = 260.0
	var l := Decor._multi(root, b.build(), firs)
	l.material_override = MeshKit.glow_material()
	l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	l.visibility_range_end = 200.0
	for f in firs:
		halos.append([f * Vector3(0, 3.4, 0), 3.4 * f.basis.get_scale().x, WARM])

## Halos doux autour des lampes : de simples disques additifs tournés vers la caméra.
func _halos() -> void:
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 0.55))
	gr.set_color(1, Color(1, 1, 1, 0))
	gr.add_point(0.25, Color(1, 1, 1, 0.20))
	var tex := GradientTexture2D.new()
	tex.gradient = gr
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = tex
	mat.disable_fog = true
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	var groups := {}   # par quartier, pour ne dessiner que ce qui est proche
	for h in halos:
		var key := "%d_%d" % [floori(h[0].x / 160.0), floori(h[0].z / 160.0)]
		if not groups.has(key):
			groups[key] = [[], []]
		groups[key][0].append(Transform3D(Basis().scaled(Vector3.ONE * h[1]), h[0]))
		groups[key][1].append(h[2])
	for key in groups:
		var mi := Decor._multi(root, quad, groups[key][0], groups[key][1])
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 420.0
