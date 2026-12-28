class_name Trail
extends Node3D
## Sillon laissé dans la poudreuse épaisse : un creux bleuté entre deux bourrelets de neige.
## Découpé en tronçons : seul le dernier est reconstruit, les plus vieux s'effacent.

const STEP := 0.9          # m entre deux profils
const CHUNK := 26          # profils par tronçon
const KEEP := 16           # tronçons gardés (~370 m)
const HALF := 0.42
# profil : [écart latéral, hauteur, couleur]
const SHAPE := [[-1.6, -0.02, Color("c3d9f2")], [-1.1, 0.09, Color("e6f0fb")], [-0.8, 0.02, Color("a3c0e6")], [0.8, 0.02, Color("a3c0e6")], [1.1, 0.09, Color("e6f0fb")], [1.6, -0.02, Color("c3d9f2")]]

# hors-piste : tranchée plus large et plus profonde, à peine plus bleue que la neige autour
const DEEP := [[-1.8, -0.02, Color("d2deef")], [-1.2, 0.13, Color("dde7f4")], [-0.8, 0.03, Color("aec3e2")], [-0.3, 0.05, Color("bccde8")], [0.3, 0.03, Color("b2c6e4")], [0.8, 0.05, Color("aec3e2")], [1.2, 0.13, Color("dde7f4")], [1.8, -0.02, Color("d2deef")]]

static var _mat: StandardMaterial3D
var track: Track
var _rows := []            # profils du tronçon en cours
var _live: MeshInstance3D
var _old: Array[MeshInstance3D] = []
var _last := -99.0
var _shape := SHAPE

func setup(t: Track) -> void:
	track = t
	_shape = DEEP if t.course.wild_b > 0.0 else SHAPE
	if _mat == null:
		_mat = MeshKit.material().duplicate()
		_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

## À chaque image : ajoute un profil si le traîneau laboure la poudreuse, sinon ferme le tronçon.
func push(s: float, d: float, digging: bool) -> void:
	if not digging or s < _last - 1.0:
		_close()
		_last = s
		return
	if s - _last < STEP:
		return
	if s - _last > STEP * 5.0:
		_close()
	_last = s
	_add(s, d)
	if _rows.size() >= CHUNK:
		_close()
		_add(s, d)

func _add(s: float, d: float) -> void:
	var row := PackedVector3Array()
	for q: Array in _shape:
		row.append(track.point(s, d + q[0] * HALF, q[1] + 0.03))
	_rows.append(row)
	if _rows.size() < 2:
		return
	if _live == null:
		_live = MeshInstance3D.new()
		_live.material_override = _mat
		_live.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_live.visibility_range_end = 260.0
		add_child(_live)
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var n := PackedVector3Array()
	var up := track.normal(s, d)
	var side := track.right(s)
	for i in _rows.size() - 1:
		for j in _shape.size() - 1:
			var tilt: float = _shape[j + 1][1] - _shape[j][1]
			var nn := (up - side * tilt * (0.8 if _shape == DEEP else 2.0)).normalized()
			for q in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
				v.append(_rows[q[0]][q[1]])
				c.append(_shape[q[1]][2])
				n.append(nn)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_NORMAL] = n
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	_live.mesh = m

func _close() -> void:
	_rows.clear()
	if _live:
		_old.append(_live)
		_live = null
		if _old.size() > KEEP:
			_old.pop_front().queue_free()
