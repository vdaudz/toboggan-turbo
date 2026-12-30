class_name Scenery
extends RefCounted
## Boîte à outils des décors : repères le long de la piste et pièces réutilisables.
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

static func _ahead(t: Track, s: float, m: float) -> Vector3:
	return t.center(s) + t.forward(s) * m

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

# ------------------------------------------------------------ outils des nouvelles pistes

## Construit une liste de quartiers, chacun dans son propre mesh (rien n'est dessiné hors champ).
func _parts(list: Array) -> void:
	for f in list:
		k = MeshKit.new(0.03)
		g = MeshKit.new(0.0)
		f.call()
		_flush()

func _flush() -> void:
	if not k.v.is_empty():
		root.add_child(k.fixed())
	if not g.v.is_empty():
		root.add_child(g.node(true, false))
	k = MeshKit.new(0.03)
	g = MeshKit.new(0.0)

## Loin de toute la piste ? (r = rayon de l'objet)
func _clear(p: Vector3, r: float) -> bool:
	for j in range(0, t.length, 6):
		if Vector2(p.x - t.cx[j], p.z - t.cz[j]).length() < r + t.hw[j] + 4.0:
			return false
	return true

## Point du terrain à `d` mètres de l'axe.
func _ground(s: float, d: float) -> Vector3:
	var p := t.center(s) + t.right(s) * d
	p.y = t.terrain_y(p.x, p.z)
	return p

## Grande plaine ou étendue d'eau à l'altitude y.
func _plain(y: float, col: Color, rough := 0.9) -> void:
	var pm := PlaneMesh.new()
	pm.size = Vector2(9000, 9000)
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	mi.material_override = m
	mi.position = Vector3(t.bounds.get_center().x, y, t.bounds.get_center().y)
	root.add_child(mi)

## Collines arrondies à l'horizon : anneaux [distance, nombre, hauteur min, max, couleur]
func _hills(y: float, rings: Array) -> void:
	var h := MeshKit.new(0.02)
	var mid := Vector3(t.bounds.get_center().x, y, t.bounds.get_center().y)
	for q in rings:
		for i in q[1]:
			var a: float = TAU * (i + rng.randf() * 0.5) / q[1]
			var p: Vector3 = mid + Vector3(cos(a), 0, sin(a)) * (q[0] + rng.randf_range(-120, 120))
			var wide := rng.randf_range(330, 520)
			h.ball(p, Vector3(wide, rng.randf_range(q[2], q[3]), wide), q[4], 8, 16)
	root.add_child(h.node(false, false))

## Montagne facettée : arêtes continues du pied au sommet, roc sur les crêtes, neige dans les couloirs.
func _mountain(p: Vector3, r: float, h: float, rock: Color, snow: Color, sharp := 1.35, segs := 14) -> void:
	var rings := 6
	var pts := []
	var ph := rng.randf() * TAU
	var tip := Vector3(rng.randf_range(-0.06, 0.06), 0, rng.randf_range(-0.06, 0.06)) * r
	var out := []    # arête (1) ou couloir (0)
	for j in segs:
		out.append(clampf((0.85 if j % 2 == 0 else 0.15) + rng.randf_range(-0.25, 0.25), 0.0, 1.0))
	for i in rings + 1:
		var u := float(i) / rings
		var row := []
		for j in segs:
			var a := TAU * j / segs + ph
			var rr: float = r * (1.0 - u) * lerpf(0.74, 1.0, out[j]) * rng.randf_range(0.97, 1.03) + r * 0.012
			var y: float = h * (pow(u, sharp) + 0.05 * sin(u * PI) * out[j]) if i < rings else h * rng.randf_range(0.97, 1.01)
			row.append(p + tip * u + Vector3(cos(a) * rr, y, sin(a) * rr))
		pts.append(row)
	for i in rings:
		for j in segs:
			var q := (j + 1) % segs
			var a: Vector3 = pts[i][j]
			var b: Vector3 = pts[i][q]
			var c: Vector3 = pts[i + 1][q]
			var d: Vector3 = pts[i + 1][j]
			for tr in ([[a, b, c], [a, c, d]] if j % 2 == 0 else [[a, b, d], [b, c, d]]):
				var bare := rng.randf() < (0.16 + 0.6 * smoothstep(0.5, 4.5, i))
				k.tri(tr[0], tr[1], tr[2], rock.lerp(snow, rng.randf() * 0.35) if bare else snow.darkened(rng.randf() * 0.14), p + Vector3(0, h * 0.2, 0))

## Fenêtres en grille sur une façade tournée vers +z ; simples panneaux, donc légers.
func _panes(p: Vector3, w: float, h: float, cols: int, rows: int, share := 0.4, dark := Color("5b7390"), fill := 0.62) -> void:
	var cw := w / cols
	var rh := h / rows
	for i in cols:
		for j in rows:
			var c := p + Vector3((i + 0.5) * cw - w * 0.5, (j + 0.5) * rh, 0)
			var x := Vector3(cw * fill * 0.5, 0, 0)
			var y := Vector3(0, rh * fill * 0.5, 0)
			if rng.randf() < share:
				g.quad(c - x - y, c + x - y, c + x + y, c - x + y, LIT.lerp(Color("fff0cf"), rng.randf() * 0.6), c - Vector3(0, 0, 1))
			else:
				k.quad(c - x - y, c + x - y, c + x + y, c - x + y, dark.lightened(rng.randf() * 0.14), c - Vector3(0, 0, 1))

## Immeuble vitré sur ses quatre faces, toit enneigé.
func _block(p: Vector3, sz: Vector3, col: Color, cols: int, rows: int, share := 0.35, dark := Color("5b7390"), foot := 12.0) -> void:
	k.box(p + Vector3(0, (sz.y - foot) * 0.5, 0), Vector3(sz.x, sz.y + foot, sz.z), col, Vector2.ONE, SNOW)
	var o := k.xf
	for i in 4:
		var w := sz.x if i % 2 == 0 else sz.z
		var z := (sz.z if i % 2 == 0 else sz.x) * 0.5 + 0.06
		k.xf = o * Transform3D(Basis(Vector3.UP, i * PI / 2), p)
		g.xf = k.xf
		_panes(Vector3(0, sz.y * 0.05, z), w * 0.92, sz.y * 0.90, maxi(2, int(cols * w / maxf(sz.x, sz.z))), rows, share, dark)
	k.xf = o
	g.xf = o

## Rangée d'objets multiples avec teinte.
func _scatter(mesh: Mesh, xfs: Array, cols := [], far := 0.0, shadow := true, mat: Material = null) -> MultiMeshInstance3D:
	if xfs.is_empty():
		return null
	var m := Decor._multi(root, mesh, xfs, cols)
	if mat:
		m.material_override = mat
	if far > 0.0:
		m.visibility_range_end = far
	if not shadow:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m

## Feuillu dénudé, branches rousses et neige aux fourches.
static func bare_tree(sd: int, col := Color("9a6647")) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = sd
	var m := MeshKit.new(0.05)
	var bark := Color("6b5243")
	m.cyl(Vector3(0, -2.0, 0), Vector3(0.1, 2.6, 0), 0.34, 0.24, 5, bark)
	for i in 6:
		var a := TAU * i / 6.0 + r.randf() * 0.7
		var from := Vector3(0.1, r.randf_range(1.9, 2.8), 0)
		var to := from + Vector3(cos(a) * r.randf_range(1.2, 2.0), r.randf_range(2.0, 3.6), sin(a) * r.randf_range(1.2, 2.0))
		m.cyl(from, to, 0.14, 0.07, 4, bark)
		m.box(from.lerp(to, 0.35) + Vector3(0, 0.12, 0), Vector3(0.3, 0.1, 0.3), SNOW)
		for q in 4:
			var b := a + r.randf_range(-1.0, 1.0)
			var tip := to + Vector3(cos(b) * r.randf_range(0.5, 1.4), r.randf_range(0.7, 2.0), sin(b) * r.randf_range(0.5, 1.4))
			m.cyl(to.lerp(from, r.randf() * 0.4), tip, 0.06, 0.01, 3, col.lerp(bark, r.randf() * 0.5))
	return m.build()

## Clôture de planches qui suit la piste.
func _fence(s0: float, s1: float, side: float, off: float, h: float, col: Color, gaps := 0.06) -> void:
	_use(Transform3D.IDENTITY)
	var s := s0
	while s < s1:
		var e := s + 1.05
		var a: Vector3 = t.center(s) + t.right(s) * side * (_edge(s, side) + off) + Vector3.UP * _edge_y(s, side)
		var b: Vector3 = t.center(e) + t.right(e) * side * (_edge(e, side) + off) + Vector3.UP * _edge_y(e, side)
		var c := col.lerp(col.darkened(0.3), rng.randf())
		var top := h + rng.randf_range(-0.08, 0.10)
		var u := (b - a) * (1.0 - gaps)
		var out := t.right(s) * side * 0.12
		k.quad(a - Vector3.UP, a + u - Vector3.UP, a + u + Vector3.UP * top, a + Vector3.UP * top, c, a + out)
		k.quad(a + out - Vector3.UP, a + u + out - Vector3.UP, a + u + out + Vector3.UP * top, a + out + Vector3.UP * top, c, a)
		k.quad(a + Vector3.UP * top, a + u + Vector3.UP * top, a + u + out * 2.0 + Vector3.UP * top, a + out * 2.0 + Vector3.UP * top, SNOW, a)
		s = e

## Fil tendu, un peu lâche.
func _wire(a: Vector3, b: Vector3, sag: float, r := 0.035, n := 5) -> void:
	var path := []
	for i in n + 1:
		var q := float(i) / n
		path.append(a.lerp(b, q) - Vector3.UP * sag * 4.0 * q * (1.0 - q))
	k.tube(path, r, Color("2a2d33"), 3)

## Banderole au-dessus de la piste.
func _banner(s: float, text: String, col: Color, ink := Color.WHITE, h := 7.6, size := 1.6) -> void:
	_use(_at(s))
	var w := t.half_width(s) + 1.8
	for x in [-w, w]:
		k.box(Vector3(x, h * 0.5 - 1.5, 0), Vector3(0.7, h + 5.0, 0.7), SledModels.WOOD.darkened(0.15))
		k.box(Vector3(x, h + 1.2, 0), Vector3(1.0, 0.4, 1.0), SNOW)
	k.box(Vector3(0, h - 0.2, 0), Vector3(w * 2.0, 2.1, 0.4), col, Vector2.ONE, SNOW)
	Decor._label(root, k.xf * Transform3D(Basis(), Vector3(0, h - 0.2, 0.24)), text, size, ink)

## Remontée mécanique en ligne droite de a vers b (points au sol) : pylônes, câbles, cabines.
func _lift(a: Vector3, b: Vector3, car: ArrayMesh, count: int, h := 13.0, step := 120.0, wide := 3.2, col := Color("5d6873"), rate := 5.0) -> void:
	var flat := Vector2(b.x - a.x, b.z - a.z)
	var n := maxi(2, roundi(flat.length() / step))
	var tops := []
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		p.y = t.terrain_y(p.x, p.z)
		tops.append([p, p.y + h])
	var most := 0.0
	for pass_ in 3:   # garde au sol suffisante partout, surtout au-dessus de la piste
		for i in n:
			for j in range(1, 8):
				var u := j / 8.0
				var p: Vector3 = tops[i][0].lerp(tops[i + 1][0], u)
				var need: float = t.terrain_y(p.x, p.z) + h * 0.8 - (lerpf(tops[i][1], tops[i + 1][1], u) - 10.0 * u * (1.0 - u))
				if need > 0.0:
					tops[i][1] += need * (1.0 - u)
					tops[i + 1][1] += need * u
	for q in tops:
		most = maxf(most, q[1] - q[0].y)
	if "--stats" in OS.get_cmdline_user_args():
		print("remontée : %d pylônes, le plus haut %.0f m" % [n + 1, most])
	var dir := Vector3(flat.x, 0, flat.y).normalized()
	var side := Vector3(-dir.z, 0, dir.x)
	_use(Transform3D.IDENTITY)
	for q in tops:
		var p: Vector3 = q[0]
		if not _clear(p, 1.5):
			continue
		var top := Vector3(p.x, q[1], p.z)
		k.cyl(p - Vector3.UP * 3.0, top, 0.75, 0.45, 8, col)
		k.tube([top - side * (wide + 0.8), top + side * (wide + 0.8)], 0.3, col, 5)
		k.tube([top - side * wide * 0.5 - Vector3.UP * 0.2, top - Vector3.UP * 2.6, top + side * wide * 0.5 - Vector3.UP * 0.2], 0.16, col, 4)
		for e in [-1.0, 1.0]:
			k.tube([top + side * wide * e - dir * 1.8, top + side * wide * e + dir * 1.8], 0.26, col.darkened(0.3), 5)
	var up := PackedVector3Array()
	var down := PackedVector3Array()
	for i in n:
		for j in 6:
			var u := j / 6.0
			var p: Vector3 = tops[i][0].lerp(tops[i + 1][0], u)
			p.y = lerpf(tops[i][1], tops[i + 1][1], u) - 10.0 * u * (1.0 - u)
			up.append(p + side * wide)
			down.append(p - side * wide)
	var line := MeshKit.new(0.0)
	for q in [up, down]:
		line.tube(Array(q), 0.07, Color("2a2d33"), 3)
	root.add_child(line.node(false, false))
	var c := Props.Cable.new()
	var path := up.duplicate()
	down.reverse()
	path.append_array(down)
	path.append(up[0])
	c.setup(path)
	c.rate = rate
	for i in count:
		var m := MeshKit.wrap_mesh(car)
		m.visibility_range_end = 900.0
		c.add_child(m)
		c.items.append(m)
	root.add_child(c)

## Cabine suspendue ; le câble passe à l'origine.
static func cabin(col: Color, s := 1.0) -> ArrayMesh:
	var m := MeshKit.new(0.01)
	m.cyl(Vector3.ZERO, Vector3(0, -1.6, 0) * s, 0.10 * s, 0.10 * s, 5, Color("3a4048"))
	m.box(Vector3(0, -2.0, 0) * s, Vector3(2.0, 0.5, 2.4) * s, col, Vector2(0.8, 0.8), SNOW)
	m.box(Vector3(0, -2.9, 0) * s, Vector3(2.3, 1.4, 2.7) * s, Color("31414f"), Vector2(0.9, 0.9))
	m.box(Vector3(0, -3.95, 0) * s, Vector3(2.0, 0.9, 2.4) * s, col, Vector2(1.14, 1.12))
	return m.build()

## Télésiège quadruple, avec des skieurs.
static func chair(col: Color) -> ArrayMesh:
	var m := MeshKit.new(0.01)
	m.cyl(Vector3.ZERO, Vector3(0, -2.6, 0.2), 0.08, 0.08, 5, Color("3a4048"))
	m.box(Vector3(0, -2.7, 0.3), Vector3(3.4, 0.12, 0.7), Color("26282e"))
	m.box(Vector3(0, -2.2, 0.65), Vector3(3.4, 0.9, 0.12), Color("26282e"))
	for x in [-1.0, 0.1, 1.0]:
		m.box(Vector3(x, -2.2, 0.3), Vector3(0.6, 0.9, 0.45), col if x < 0.0 else Color("2468c9"), Vector2(0.8, 0.8))
		m.ball(Vector3(x, -1.55, 0.25), Vector3.ONE * 0.24, Color("26282e"), 4, 6)
		m.box(Vector3(x, -3.2, -0.2), Vector3(0.4, 0.8, 0.3), Color("2b3140"))
		m.box(Vector3(x, -3.65, -0.4), Vector3(0.35, 0.06, 1.7), Color("ffd23c"))
	return m.build()

## Skieur en godille (l'origine est sous les skis ; il descend vers -z).
static func skier(coat: Color, pants: Color, hat: Color) -> ArrayMesh:
	var m := MeshKit.new(0.01)
	for x in [-0.16, 0.16]:
		m.box(Vector3(x, 0.05, -0.1), Vector3(0.12, 0.05, 1.8), hat.darkened(0.1))
		m.loft([Vector3(x, 0.10, 0.02), Vector3(x, 0.50, -0.20), Vector3(x * 0.8, 0.88, 0.05)], [0.11, 0.12, 0.15], 6, pants)
	m.loft([Vector3(0, 0.82, 0.08), Vector3(0, 1.15, -0.04), Vector3(0, 1.45, -0.16)], [0.21, 0.26, 0.20], 8, coat)
	m.ball(Vector3(0, 1.66, -0.24), Vector3.ONE * 0.16, hat, 5, 8)
	m.box(Vector3(0, 1.65, -0.38), Vector3(0.22, 0.10, 0.08), Color("20242b"))
	for x in [-1.0, 1.0]:
		var hand := Vector3(x * 0.48, 1.02, -0.42)
		m.tube([Vector3(x * 0.22, 1.38, -0.12), Vector3(x * 0.42, 1.12, -0.10), hand], 0.075, coat, 5)
		m.cyl(hand, Vector3(x * 0.62, 0.08, 0.45), 0.02, 0.015, 4, Color("20242b"))
	return m.build()

func _skiers(s0: float, s1: float, n: int, slow := 9.0, fast := 15.0) -> void:
	var q := Props.Skiers.new()
	q.track = t
	q.s0 = s0
	q.s1 = s1
	var coats := [Color("d8262e"), Color("26282e"), Color("2468c9"), Color("ff8a2b"), Color("2f9d5f"), Color("8a4fd0"), Color("ffd23c")]
	for i in n:
		var m := MeshKit.wrap_mesh(skier(coats[i % 7], [Color("26282e"), Color("3c4658"), Color("8d7460")][i % 3], coats[(i * 3 + 2) % 7]))
		m.scale = Vector3.ONE * 1.25
		m.visibility_range_end = 260.0
		q.add_child(m)
		q.base.append([lerpf(s0, s1, (i + rng.randf()) / n), 1.0 if i % 2 == 0 else -1.0, rng.randf_range(0.72, 0.86), rng.randf_range(slow, fast), rng.randf() * TAU, m, 0.0])
	root.add_child(q)

## Muraille de roc qui suit la piste : colonnes irrégulières, corniches de neige.
func _crag(s0: float, s1: float, side: float, off: float, lo: float, hi: float, col: Color, deep := 14.0) -> void:
	_use(Transform3D.IDENTITY)
	var s := s0
	while s < s1:
		var w := rng.randf_range(4.0, 8.5)
		var u := clampf(minf(s - s0, s1 - s) / 45.0, 0.12, 1.0)   # la muraille s'élève aux extrémités
		var h := lerpf(lo, hi, rng.randf()) * u
		var r := rng.randf_range(3.6, 6.0)
		var m := s + w * 0.5
		var base := t.center(m) + t.right(m) * side * (_edge(m, side) + off + r) + Vector3.UP * _edge_y(m, side)
		var lean := t.right(m) * side * h * rng.randf_range(0.10, 0.26)
		var c := col.lerp(col.lightened(0.22), rng.randf())
		var pts := [base - Vector3.UP * deep, base + Vector3.UP * h * 0.35 + lean * 0.3, base + Vector3.UP * h * 0.72 + lean * 0.7, base + Vector3.UP * h + lean]
		k.loft(pts, [r * 1.15, r * rng.randf_range(0.92, 1.05), r * rng.randf_range(0.72, 0.9), r * rng.randf_range(0.35, 0.6)], 6, c, t.forward(m), 0.6)
		k.ball(pts[3] - Vector3.UP * 0.3, Vector3(r * 0.62, r * 0.30, r * 0.62), SNOW, 4, 6)
		k.ball(pts[2] - lean * 0.12 - t.right(m) * side * r * 0.55, Vector3(r * 0.55, r * 0.22, r * 0.55), SNOW, 3, 6)   # vire enneigée
		s += w
