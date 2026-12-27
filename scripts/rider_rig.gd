class_name RiderRig
extends Node3D
## Pilote articulé, affiché seulement pendant une figure : ses articulations passent
## de la pose assise (identique au modèle normal) à la pose de la figure.

## Pose assise : hip, neck, puis épaule, coude, main, hanche, genou, pied, botte (côté droit).
const BASE := [
	[Vector3(0, 0.62, 0.25), Vector3(0, 1.17, -0.02), [Vector3(0.22, 1.07, 0.0), Vector3(0.42, 0.90, -0.12), Vector3(0.38, 0.95, -0.42), Vector3(0.14, 0.62, 0.18), Vector3(0.28, 0.60, -0.28), Vector3(0.33, 0.24, -0.16)]],
	[Vector3(0, 0.22, 0.26), Vector3(0, 0.80, 0.20), [Vector3(0.23, 0.69, 0.2), Vector3(0.52, 0.55, 0.12), Vector3(0.82, 0.48, -0.02), Vector3(0.14, 0.20, 0.12), Vector3(0.24, 0.42, -0.26), Vector3(0.24, 0.30, -0.62)]],
	[Vector3(0, 0.30, 0.42), Vector3(0, 0.88, 0.32), [Vector3(0.24, 0.77, 0.32), Vector3(0.40, 0.55, 0.12), Vector3(0.28, 0.56, -0.38), Vector3(0.14, 0.28, 0.28), Vector3(0.23, 0.50, -0.14), Vector3(0.22, 0.26, -0.56)]],
	[Vector3(0, 0.27, 0.32), Vector3(0, 0.36, -0.36), [Vector3(0.24, 0.36, -0.28), Vector3(0.52, 0.32, -0.34), Vector3(0.40, 0.17, -0.66), Vector3(0.13, 0.26, 0.38), Vector3(0.19, 0.22, 0.85), Vector3(0.21, 0.36, 1.25)]],
]
const BOOT := [0.0, 1.1, 1.1, -1.9]
const HEAD := [Vector3(0, 0.27, -0.05), Vector3(0, 0.27, -0.03), Vector3(0, 0.29, -0.03), Vector3(0, 0.20, -0.26)]
## Pose de la figure : hip, neck, tête (décalage), rotation de la tête, bras+jambe droits, bras+jambe gauches, bottes (droite, gauche).
const POSE := [
	# Superman seat grab Indian air : allongé derrière, une main au guidon, l'autre au siège, jambes en ciseaux
	[Vector3(0, 1.30, 1.00), Vector3(0, 1.22, 0.36), Vector3(0, 0.17, -0.24), 0.25,
		[Vector3(0.22, 1.18, 0.40), Vector3(0.42, 1.12, 0.02), Vector3(0.38, 0.95, -0.42), Vector3(0.12, 1.32, 1.05), Vector3(-0.02, 1.62, 1.46), Vector3(-0.46, 1.78, 1.86)],
		[Vector3(-0.22, 1.16, 0.40), Vector3(-0.44, 0.84, 0.36), Vector3(-0.22, 0.52, 0.42), Vector3(-0.12, 1.28, 1.05), Vector3(0.06, 1.12, 1.52), Vector3(0.50, 1.02, 1.92)], -1.6, -1.6],
	# Périlleux arrière dos arqué : poitrine ouverte, tête en arrière, jambes tendues
	[Vector3(0, 0.46, 0.04), Vector3(0, 0.80, 0.56), Vector3(0, 0.12, 0.25), 0.95,
		[Vector3(0.23, 0.78, 0.44), Vector3(0.60, 0.72, 0.28), Vector3(0.82, 0.48, 0.02), Vector3(0.12, 0.46, -0.08), Vector3(0.15, 0.66, -0.52), Vector3(0.13, 0.66, -0.98)],
		[Vector3(-0.23, 0.78, 0.44), Vector3(-0.60, 0.72, 0.28), Vector3(-0.82, 0.48, 0.02), Vector3(-0.12, 0.46, -0.08), Vector3(-0.15, 0.66, -0.52), Vector3(-0.13, 0.66, -0.98)], 0.5, 0.5],
	# Method tweak : accroupi, une main sur le bord, l'autre bras lancé en l'air, dos creusé
	[Vector3(0.04, 0.58, 0.16), Vector3(0.16, 1.12, 0.34), Vector3(0.05, 0.27, 0.02), 0.35,
		[Vector3(0.36, 1.06, 0.34), Vector3(0.70, 1.34, 0.46), Vector3(0.86, 1.72, 0.62), Vector3(0.16, 0.56, 0.12), Vector3(0.34, 0.66, -0.32), Vector3(0.24, 0.24, -0.50)],
		[Vector3(-0.08, 1.02, 0.28), Vector3(-0.36, 0.66, 0.16), Vector3(-0.44, 0.18, 0.06), Vector3(-0.10, 0.54, 0.18), Vector3(-0.20, 0.62, 0.62), Vector3(-0.18, 0.24, 0.70)], 0.0, 0.0],
	# Kickflip à plat ventre : le pilote plane bras écartés pendant que la planche tourne dessous
	[Vector3(0, 0.30, 0.32), Vector3(0, 0.46, -0.34), Vector3(0, 0.22, -0.24), 0.30,
		[Vector3(0.24, 0.46, -0.26), Vector3(0.62, 0.54, -0.30), Vector3(1.00, 0.62, -0.46), Vector3(0.13, 0.30, 0.38), Vector3(0.24, 0.42, 0.84), Vector3(0.34, 0.66, 1.20)],
		[Vector3(-0.24, 0.46, -0.26), Vector3(-0.62, 0.54, -0.30), Vector3(-1.00, 0.62, -0.46), Vector3(-0.13, 0.30, 0.38), Vector3(-0.24, 0.42, 0.84), Vector3(-0.34, 0.66, 1.20)], -1.9, -1.9],
]

var kind := 0
var _torso: MeshInstance3D
var _head: MeshInstance3D
var _bars := []    # segments : [bras haut D, avant-bras D, cuisse D, tibia D, idem G]
var _balls := []   # coude, main, genou, pied (D puis G)
var _boots := []

func setup(k: int, col: Color) -> void:
	kind = k
	var limb: Array = [[col, SledModels.DARK, SledModels.DARK.lightened(0.1), 0.085, 0.10, 0.11], [col, Color("2f6fb5"), SledModels.DARK.lightened(0.1), 0.085, 0.10, 0.11],
		[col, Color("7a5230"), Color("6a5038"), 0.09, 0.11, 0.115], [col, SledModels.DARK, col.darkened(0.35), 0.085, 0.10, 0.11]][k]
	var t := MeshKit.new()
	SledModels._torso(t, BASE[k][0], BASE[k][1], col)
	SledModels.extras(k, t, BASE[k][1])
	_torso = _add(t)
	_head = _add(SledModels._helmet(k, col))
	for side in 2:
		for q in [[limb[0], limb[3]], [limb[2], limb[5]]]:
			for j in 2:
				var m := MeshKit.new()
				m.cyl(Vector3.ZERO, Vector3.UP, q[1] * (1.1 if j == 0 else 1.0), q[1] * (1.0 if j == 0 else 0.85), 6, q[0])
				_bars.append(_add(m))
		for q in [[limb[0], limb[3]], [limb[1], limb[4]], [limb[2], limb[5]], [SledModels.DARK, 0.09]]:
			var m := MeshKit.new()
			m.ball(Vector3.ZERO, Vector3.ONE * q[1], q[0], 4, 6)
			_balls.append(_add(m))
		var b := MeshKit.new()
		SledModels._boot(b, Vector3.ZERO, 0.0)
		_boots.append(_add(b))
	apply(0.0)

func _add(k: MeshKit) -> MeshInstance3D:
	var mi := k.node()
	add_child(mi)
	return mi

func apply(w: float) -> void:
	var b: Array = BASE[kind]
	var p: Array = POSE[kind]
	var hip: Vector3 = b[0].lerp(p[0], w)
	var neck: Vector3 = b[1].lerp(p[1], w)
	var d0: Vector3 = b[1] - b[0]
	var q := Quaternion(d0.normalized(), (neck - hip).normalized())
	_torso.transform = Transform3D(Basis(q), hip) * Transform3D(Basis(), -b[0])
	_head.position = neck + HEAD[kind].lerp(p[2], w)
	_head.rotation.x = lerpf(0.12 if kind == 3 else 0.0, p[3], w)
	for side in 2:
		var j := []
		for i in 6:
			var a: Vector3 = b[2][i]
			if side == 1:
				a.x = -a.x
			j.append(a.lerp(p[4 + side][i], w))
		for i in 4:
			var m: int = [0, 1, 3, 4][i]
			_bar(_bars[side * 4 + i], j[m], j[m + 1])
			_balls[side * 4 + i].position = j[m + 1]
		_boots[side].position = j[5] + Vector3(0, -0.08 if kind == 0 and w < 0.5 else 0.03, -0.05)
		_boots[side].rotation.x = lerpf(BOOT[kind], p[6 + side], w)

func _bar(n: MeshInstance3D, a: Vector3, e: Vector3) -> void:
	var v := e - a
	var l := maxf(v.length(), 0.01)
	var y := v / l
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	n.transform = Transform3D(Basis(x, y * l, x.cross(y)), a)
