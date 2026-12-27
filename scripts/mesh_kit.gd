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
	var mi := MeshInstance3D.new()
	mi.mesh = build()
	mi.material_override = glow_material() if glow else material()
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
