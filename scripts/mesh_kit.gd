class_name MeshKit
extends RefCounted
## Petit atelier low-poly : accumule des formes facettées colorées par sommet
## et les fusionne en un seul mesh (un seul draw call).

var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var xf := Transform3D.IDENTITY
var jitter := 0.03
var _rng := RandomNumberGenerator.new()

# décor fixe : grain et relief, réglables dans l'inspecteur (materials/)
const DECOR: ShaderMaterial = preload("res://materials/decor.tres")
const MURET: ShaderMaterial = preload("res://materials/muret.tres")
const TERRAIN: ShaderMaterial = preload("res://materials/terrain.tres")

static var _mat: StandardMaterial3D
static var _glow: StandardMaterial3D

func _init(j := 0.03) -> void:
	jitter = j
	_rng.seed = 7

static func material() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.vertex_color_is_srgb = true
		_mat.roughness = 0.8
		_mat.metallic_specular = 0.3
	return _mat

static func glow_material() -> StandardMaterial3D:
	if _glow == null:
		_glow = StandardMaterial3D.new()
		_glow.vertex_color_use_as_albedo = true
		_glow.vertex_color_is_srgb = true
		_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return _glow

const RIDER_STENCIL := 1   # même valeur dans shaders/drop_shadow.gdshader
static var _worn := {}     # matière d'origine -> la même, qui marque aussi les pixels au pochoir

## Pilotes et bolides : leurs pixels sont marqués, les ombres peintes sur la neige les évitent.
static func mask(root: Node) -> void:
	for n: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		var m := n.material_override as StandardMaterial3D
		if m != material() and m != glow_material():
			continue
		if not _worn.has(m):
			var w: StandardMaterial3D = m.duplicate()
			w.stencil_mode = BaseMaterial3D.STENCIL_MODE_CUSTOM
			w.stencil_flags = BaseMaterial3D.STENCIL_FLAG_WRITE
			w.stencil_compare = BaseMaterial3D.STENCIL_COMPARE_ALWAYS
			w.stencil_reference = RIDER_STENCIL
			w.render_priority = 1   # après la piste : un pilote caché par une bosse ne marque rien
			_worn[m] = w
		n.material_override = _worn[m]

## Triangle orienté vers l'extérieur par rapport à `ref` (espace local).
func tri(a: Vector3, b: Vector3, d: Vector3, col: Color, ref: Vector3) -> void:
	a = xf * a
	b = xf * b
	d = xf * d
	var nn := (a - d).cross(a - b)
	if nn.length_squared() < 1e-12:
		return
	nn = nn.normalized()
	if nn.dot((a + b + d) / 3.0 - xf * ref) < 0.0:
		var t := b
		b = d
		d = t
		nn = -nn
	var k := _rng.randf_range(-jitter, jitter)
	var cc := Color(clampf(col.r + k, 0, 1), clampf(col.g + k, 0, 1), clampf(col.b + k, 0, 1))
	v.append(a); v.append(b); v.append(d)
	for i in 3:
		n.append(nn)
		c.append(cc)

func quad(a: Vector3, b: Vector3, d: Vector3, e: Vector3, col: Color, ref: Vector3) -> void:
	tri(a, b, d, col, ref)
	tri(a, d, e, col, ref)

## Boîte centrée ; `top` rétrécit la face du haut (0 sur un axe = toit à pignon).
func box(p: Vector3, size: Vector3, col: Color, top := Vector2.ONE, top_col = null) -> void:
	var h := size * 0.5
	var b: Array[Vector3] = []
	var t: Array[Vector3] = []
	for s in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		b.append(p + Vector3(s.x * h.x, -h.y, s.y * h.z))
		t.append(p + Vector3(s.x * h.x * top.x, h.y, s.y * h.z * top.y))
	for i in 4:
		var j := (i + 1) % 4
		quad(b[i], b[j], t[j], t[i], col, p)
	quad(t[0], t[1], t[2], t[3], col if top_col == null else top_col, p)
	quad(b[0], b[1], b[2], b[3], col, p)

func cyl(a: Vector3, b: Vector3, r1: float, r2: float, sides: int, col: Color) -> void:
	var ax := (b - a).normalized()
	var u := ax.cross(Vector3.RIGHT if absf(ax.x) < 0.8 else Vector3.UP).normalized()
	var w := ax.cross(u)
	var mid := (a + b) * 0.5
	for i in sides:
		var a0 := TAU * i / sides
		var a1 := TAU * (i + 1) / sides
		var d0 := u * cos(a0) + w * sin(a0)
		var d1 := u * cos(a1) + w * sin(a1)
		quad(a + d0 * r1, a + d1 * r1, b + d1 * r2, b + d0 * r2, col, mid)
		tri(a, a + d0 * r1, a + d1 * r1, col, mid)
		tri(b, b + d0 * r2, b + d1 * r2, col, mid)

func tube(path: Array, r: float, col: Color, sides := 5) -> void:
	for i in path.size() - 1:
		cyl(path[i], path[i + 1], r, r, sides, col)

## Ellipsoïde ; `cut` conserve seulement la partie au-dessus de cette latitude [-1..1].
func ball(p: Vector3, r: Vector3, col: Color, rings := 5, segs := 8, cut := -1.0) -> void:
	var lo := asin(clampf(cut, -1, 1))
	for i in rings:
		var t0 := lerpf(lo, PI / 2, float(i) / rings)
		var t1 := lerpf(lo, PI / 2, float(i + 1) / rings)
		for j in segs:
			var a0 := TAU * j / segs
			var a1 := TAU * (j + 1) / segs
			quad(p + _sp(t0, a0) * r, p + _sp(t0, a1) * r, p + _sp(t1, a1) * r, p + _sp(t1, a0) * r, col, p)

func _sp(t: float, a: float) -> Vector3:
	return Vector3(cos(t) * cos(a), sin(t), cos(t) * sin(a))

## Ruban épais suivant un profil dans le plan YZ (skis, planches, tapis).
func ribbon(path: Array, x: float, width: float, th: float, col: Color) -> void:
	for i in path.size() - 1:
		var a := Vector3(x, path[i].x, path[i].y)
		var b := Vector3(x, path[i + 1].x, path[i + 1].y)
		var dir := (b - a).normalized()
		var up := dir.cross(Vector3.RIGHT).normalized() * th * 0.5
		var w := Vector3(width * 0.5, 0, 0)
		var m := (a + b) * 0.5
		quad(a - w + up, a + w + up, b + w + up, b - w + up, col, m)
		quad(a - w - up, a + w - up, b + w - up, b - w - up, col, m)
		quad(a - w + up, a - w - up, b - w - up, b - w + up, col, m)
		quad(a + w + up, a + w - up, b + w - up, b + w + up, col, m)
		if i == 0:
			quad(a - w + up, a + w + up, a + w - up, a - w - up, col, m)
		if i == path.size() - 2:
			quad(b - w + up, b + w + up, b + w - up, b - w - up, col, m)

# --- formes fines (pilotes et traîneaux) : l'orientation des faces vient du parcours, pas d'un point de référence

## Triangle dont le sens est déjà connu ; suit les miroirs de `xf`.
func tri_raw(a: Vector3, b: Vector3, d: Vector3, col: Color) -> void:
	a = xf * a
	b = xf * b
	d = xf * d
	if xf.basis.determinant() < 0.0:
		var t := b
		b = d
		d = t
	var nn := (a - d).cross(a - b)
	if nn.length_squared() < 1e-13:
		return
	nn = nn.normalized()
	var k := _rng.randf_range(-jitter, jitter)
	var cc := Color(clampf(col.r + k, 0, 1), clampf(col.g + k, 0, 1), clampf(col.b + k, 0, 1))
	v.append(a); v.append(b); v.append(d)
	for i in 3:
		n.append(nn)
		c.append(cc)

## Volume tendu entre des anneaux elliptiques. `rad[i]` = demi-largeurs (côté, dessus) ;
## `up` = direction du dessus ; `axis` impose l'axe (bols, rebords repliés).
## `col` : une couleur, une par bande, ou Callable(bande, segment). `sq` < 1 = section plus carrée.
func loft(pts: Array, rad: Array, segs: int, col, up := Vector3.FORWARD, sq := 1.0, axis := Vector3.ZERO) -> void:
	var rings := []
	for i in pts.size():
		var t := axis
		if t == Vector3.ZERO:
			var a: Vector3 = pts[maxi(i - 1, 0)]
			var b: Vector3 = pts[mini(i + 1, pts.size() - 1)]
			t = b - a
		t = t.normalized()
		var side := up.cross(t).normalized()
		var top := t.cross(side)
		var r: Vector2 = rad[i] if rad[i] is Vector2 else Vector2.ONE * float(rad[i])
		var ring := PackedVector3Array()
		for j in segs + 1:
			var g := TAU * (j % segs + 0.5) / segs
			var x := signf(cos(g)) * pow(absf(cos(g)), sq)
			var y := signf(sin(g)) * pow(absf(sin(g)), sq)
			ring.append(pts[i] + side * x * r.x + top * y * r.y)
		rings.append(ring)
	for i in pts.size() - 1:
		for j in segs:
			var cc: Color = col if col is Color else (col.call(i, j) if col is Callable else col[mini(i, col.size() - 1)])
			var p: PackedVector3Array = rings[i]
			var q: PackedVector3Array = rings[i + 1]
			tri_raw(p[j], q[j], q[j + 1], cc)
			tri_raw(p[j], q[j + 1], p[j + 1], cc)
	var l := pts.size() - 1
	for j in segs:
		var c0: Color = col if col is Color else (col.call(0, j) if col is Callable else col[0])
		var c1: Color = col if col is Color else (col.call(l - 1, j) if col is Callable else col[mini(l - 1, col.size() - 1)])
		tri_raw(pts[0], rings[0][j], rings[0][j + 1], c0)
		tri_raw(pts[l], rings[l][j + 1], rings[l][j], c1)

## Tube continu, adouci aux coudes.
func sweep(path: Array, r: float, col: Color, sides := 7, steps := 3) -> void:
	var p := smooth(path, steps)
	var d: Vector3 = p[p.size() - 1] - p[0]
	for i in p.size() - 1:   # un « dessus » jamais parallèle au tube
		if absf((p[i + 1] - p[i]).normalized().x) > 0.75:
			d = Vector3.RIGHT
	var up := Vector3.RIGHT if absf(d.normalized().x) < 0.5 else Vector3(0, 0.6, 0.8)
	var rad := []
	rad.resize(p.size())
	rad.fill(r)
	loft(p, rad, sides, col, up)

## Courbe passant par tous les points donnés.
static func smooth(path: Array, steps := 3) -> Array:
	if steps < 2 or path.size() < 3:
		return path
	var o := []
	for i in path.size() - 1:
		var a = path[maxi(i - 1, 0)]
		var d = path[mini(i + 2, path.size() - 1)]
		for k in steps:
			o.append(path[i].cubic_interpolate(path[i + 1], a, d, float(k) / steps))
	o.append(path[path.size() - 1])
	return o

## Coque de casque : ellipsoïde dont les pôles sont aux oreilles, donc les bandes de latitude
## courent du front à la nuque. `lon` : 0 = devant, 90 = dessus, 180 = nuque, 270 = menton (degrés).
## `shape(dir)` place le point ; `col` = couleur ou Callable(lat, lon) renvoyant null pour un trou.
func shell(lats: Array, lons: Array, shape: Callable, col) -> void:
	var g := []
	for a in lats:
		var row := []
		for o in lons:
			var u := deg_to_rad(a)
			var w := deg_to_rad(o)
			row.append(shape.call(Vector3(sin(u), cos(u) * sin(w), -cos(u) * cos(w))))
		g.append(row)
	for i in lats.size() - 1:
		for j in lons.size() - 1:
			var a0: float = lats[i]
			var a1: float = lats[i + 1]
			var o0: float = lons[j]
			var o1: float = lons[j + 1]
			var c0 = col if col is Color else col.call((a0 + 2.0 * a1) / 3.0, (2.0 * o0 + o1) / 3.0)
			var c1 = col if col is Color else col.call((2.0 * a0 + a1) / 3.0, (o0 + 2.0 * o1) / 3.0)
			if c0 != null:
				tri_raw(g[i][j], g[i + 1][j], g[i + 1][j + 1], c0)
			if c1 != null:
				tri_raw(g[i][j], g[i + 1][j + 1], g[i][j + 1], c1)

## Plaque épaisse tendue sur une grille de points [ligne][colonne] : colonnes vers +X, lignes vers -Z.
func sheet(g: Array, th: float, col, under = null) -> void:
	var dn := Vector3(0, -th, 0)
	var rows := g.size() - 1
	var cols: int = g[0].size() - 1
	for i in rows:
		for j in cols:
			var cc: Color = col if col is Color else col.call(i, j)
			var uc: Color = under if under != null else cc
			var a: Vector3 = g[i][j]
			var b: Vector3 = g[i][j + 1]
			var d: Vector3 = g[i + 1][j + 1]
			var e: Vector3 = g[i + 1][j]
			tri_raw(a, e, d, cc)
			tri_raw(a, d, b, cc)
			tri_raw(a + dn, d + dn, e + dn, uc)
			tri_raw(a + dn, b + dn, d + dn, uc)
			if j == 0:
				_side(e, a, dn, uc)
			if j == cols - 1:
				_side(b, d, dn, uc)
			if i == 0:
				_side(a, b, dn, uc)
			if i == rows - 1:
				_side(d, e, dn, uc)

func _side(a: Vector3, b: Vector3, dn: Vector3, col: Color) -> void:
	tri_raw(a, b, b + dn, col)
	tri_raw(a, b + dn, a + dn, col)

## Boîte aux arêtes adoucies, allongée selon Z.
func soft_box(p: Vector3, size: Vector3, col: Color, sq := 0.45, segs := 12) -> void:
	var h := size * 0.5
	var b := minf(h.x, minf(h.y, h.z)) * 0.6
	loft([p + Vector3(0, 0, h.z), p + Vector3(0, 0, h.z - b), p + Vector3(0, 0, b - h.z), p + Vector3(0, 0, -h.z)],
		[Vector2(h.x - b, h.y - b), Vector2(h.x, h.y), Vector2(h.x, h.y), Vector2(h.x - b, h.y - b)], segs, col, Vector3.UP, sq)

func build() -> ArrayMesh:
	var m := ArrayMesh.new()
	if v.is_empty():
		return m
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

func node(glow := false, shadow := true) -> MeshInstance3D:
	return wrap_mesh(build(), glow, shadow)

## Pièce qui ne bougera jamais : matière avec grain et relief (projetée depuis le monde, elle glisserait sur un objet mobile).
func fixed(mat: Material = DECOR, shadow := true) -> MeshInstance3D:
	var mi := node(false, shadow)
	mi.material_override = mat
	return mi

static func wrap_mesh(mesh: Mesh, glow := false, shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = glow_material() if glow else material()
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
