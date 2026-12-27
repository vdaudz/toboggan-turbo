class_name SledModels
extends RefCounted
## Les 4 traîneaux + pilotes, construits en low-poly d'après la planche de concepts.
## Avant du traîneau = -Z. Dimensions en mètres (légèrement exagérées, style chibi).

const NAMES := ["LE TROIS-SKIS", "LA SOUCOUPE", "LA TRAÎNE SAUVAGE", "LE SKELETON"]
const TAGLINES := ["Précision & drift", "Agile & toupies", "Lourd & bulldozer", "Vitesse pure"]
const PLUS := ["Drift éclair, élan de virage doublé", "Démarre en flèche, saute haut", "Défonce tout, ignore la poudreuse", "Fusée sur glace et en plongeon"]
const MINUS := ["Vitesse de pointe modeste", "Poids plume : se fait éjecter", "Lente à relancer, tourne peu", "Pénible dans la poudreuse"]
## Barres de l'écran de sélection (sur 5) : vitesse, accélération, maniabilité, poids, drift.
const BARS := [[2, 3, 5, 3, 5], [3, 5, 4, 1, 3], [3, 1, 1, 5, 1], [5, 2, 2, 2, 2]]

## Figures aériennes (bouton Y). TURN = durée d'un tour complet ; 0 = pose à tenir.
const TRICKS := ["SUPERMAN INDIAN AIR", "PÉRILLEUX ARQUÉ", "METHOD TWEAK", "KICKFLIP"]
const TURN := [0.0, 0.72, 0.0, 0.52]

const STEEL := Color("9aa4ad")
const DARK := Color("2b2f36")
const YELLOW := Color("f2b52a")
const WOOD := Color("c98a45")
const SKIN := Color("f1c39c")

## Retourne un Node3D avec enfants nommés "Sled", "Rider" (contient "Head").
static func make(kind: int, col: Color) -> Node3D:
	var root := Node3D.new()
	var sled := MeshKit.new()
	var body := MeshKit.new()
	var head_pos := Vector3.ZERO
	var head_rot := 0.0
	match kind:
		0: head_pos = _trois_skis(sled, body, col)
		1: head_pos = _soucoupe(sled, body, col)
		2: head_pos = _traine(sled, body, col)
		3:
			head_pos = _skeleton(sled, body, col)
			head_rot = 0.12
	var s := sled.node()
	s.name = "Sled"
	root.add_child(s)
	var r := body.node()
	r.name = "Rider"
	root.add_child(r)
	var h := _helmet(kind, col).node()
	h.name = "Head"
	h.position = head_pos
	h.rotation.x = head_rot
	r.add_child(h)
	return root

static func _limb(k: MeshKit, a: Vector3, m: Vector3, b: Vector3, r: float, col: Color, end_col: Color, end_r: float) -> void:
	k.cyl(a, m, r * 1.1, r, 6, col)
	k.cyl(m, b, r, r * 0.85, 6, col)
	k.ball(m, Vector3.ONE * r, col, 4, 6)
	k.ball(b, Vector3.ONE * end_r, end_col, 4, 6)

static func _boot(k: MeshKit, p: Vector3, tilt: float) -> void:
	var old := k.xf
	k.xf = old * Transform3D(Basis(Vector3.RIGHT, tilt), p)
	k.box(Vector3(0, 0, -0.07), Vector3(0.17, 0.15, 0.34), DARK, Vector2(0.85, 0.75))
	k.xf = old

static func _torso(k: MeshKit, hip: Vector3, neck: Vector3, col: Color) -> void:
	k.cyl(hip, hip.lerp(neck, 0.55), 0.24, 0.30, 8, col)
	k.cyl(hip.lerp(neck, 0.55), neck, 0.30, 0.15, 8, col)
	k.cyl(hip.lerp(neck, -0.04), hip.lerp(neck, 0.08), 0.255, 0.255, 8, col.darkened(0.3))
	k.ball(neck, Vector3(0.21, 0.10, 0.21), col.darkened(0.15), 4, 8)

## Détails portés par le torse : foulard de la Traîne, bande du Skeleton.
static func extras(kind: int, b: MeshKit, neck: Vector3) -> void:
	if kind == 2:
		var y := YELLOW
		b.cyl(neck + Vector3(0, -0.01, 0), neck + Vector3(0, 0.11, 0), 0.23, 0.21, 8, y)
		b.ribbon([Vector2(0.92, 0.50), Vector2(0.95, 0.75), Vector2(0.88, 1.0)], 0.10, 0.13, 0.04, y)
		b.ribbon([Vector2(0.90, 0.50), Vector2(0.84, 0.72), Vector2(0.86, 0.92)], -0.05, 0.13, 0.04, y.darkened(0.12))
	elif kind == 3:
		b.box(Vector3(0, 0.50, 0.02), Vector3(0.13, 0.08, 0.5), Color.WHITE, Vector2(0.7, 0.9))

static func _trois_skis(s: MeshKit, b: MeshKit, col: Color) -> Vector3:
	for x in [-0.36, 0.36]:
		s.ribbon([Vector2(0.03, 0.85), Vector2(0.03, -0.25), Vector2(0.09, -0.45), Vector2(0.20, -0.58)], x, 0.15, 0.04, YELLOW)
		s.tube([Vector3(x, 0.05, 0.6), Vector3(x * 0.45, 0.42, 0.5)], 0.03, STEEL)
		s.tube([Vector3(x, 0.05, 0.0), Vector3(x * 0.45, 0.42, 0.12)], 0.03, STEEL)
	s.ribbon([Vector2(0.03, -0.62), Vector2(0.03, -1.05), Vector2(0.10, -1.22), Vector2(0.22, -1.34)], 0.0, 0.17, 0.04, YELLOW)
	s.tube([Vector3(0, 0.40, 0.6), Vector3(0, 0.38, -0.2), Vector3(0, 0.50, -0.68)], 0.045, YELLOW)
	s.tube([Vector3(0, 0.05, -0.92), Vector3(0, 0.50, -0.70), Vector3(0, 0.84, -0.54)], 0.045, STEEL)
	s.tube([Vector3(-0.40, 0.93, -0.42), Vector3(-0.16, 0.84, -0.54), Vector3(0.16, 0.84, -0.54), Vector3(0.40, 0.93, -0.42)], 0.032, STEEL)
	s.box(Vector3(0, 0.49, 0.28), Vector3(0.40, 0.13, 0.90), DARK, Vector2(0.8, 0.92))
	var hip := Vector3(0, 0.62, 0.25)
	var neck := Vector3(0, 1.17, -0.02)
	_torso(b, hip, neck, col)
	for x in [-1.0, 1.0]:
		_limb(b, Vector3(x * 0.22, 1.07, 0.0), Vector3(x * 0.42, 0.90, -0.12), Vector3(x * 0.38, 0.95, -0.42), 0.085, col, DARK, 0.10)
		_limb(b, Vector3(x * 0.14, 0.62, 0.18), Vector3(x * 0.28, 0.60, -0.28), Vector3(x * 0.33, 0.24, -0.16), 0.11, DARK.lightened(0.1), DARK, 0.09)
		_boot(b, Vector3(x * 0.34, 0.15, -0.18), 0.0)
	return neck + Vector3(0, 0.27, -0.05)

static func _soucoupe(s: MeshKit, b: MeshKit, col: Color) -> Vector3:
	var o := Color("f07a24")
	var prof := [Vector2(0.0, 0.03), Vector2(0.45, 0.04), Vector2(0.72, 0.16), Vector2(0.86, 0.34), Vector2(0.93, 0.34)]
	for i in prof.size() - 1:
		for j in 14:
			var a0 := TAU * j / 14.0
			var a1 := TAU * (j + 1) / 14.0
			var p0: Vector2 = prof[i]
			var p1: Vector2 = prof[i + 1]
			var q := [Vector3(cos(a0) * p0.x, p0.y, sin(a0) * p0.x), Vector3(cos(a1) * p0.x, p0.y, sin(a1) * p0.x),
				Vector3(cos(a1) * p1.x, p1.y, sin(a1) * p1.x), Vector3(cos(a0) * p1.x, p1.y, sin(a0) * p1.x)]
			s.quad(q[0], q[1], q[2], q[3], o.darkened(0.12 if j % 2 == 0 else 0.05), Vector3(0, -3, 0))
			s.quad(q[0], q[1], q[2], q[3], o, Vector3(0, 3, 0))
	for x in [-1.0, 1.0]:
		s.tube([Vector3(x * 0.86, 0.36, 0.14), Vector3(x * 0.84, 0.47, 0.06), Vector3(x * 0.84, 0.47, -0.10), Vector3(x * 0.86, 0.36, -0.18)], 0.03, Color("2f6fb5"))
	# tri() oriente vers l'extérieur : l'intérieur du bol doit regarder vers le haut
	var hip := Vector3(0, 0.22, 0.26)
	var neck := Vector3(0, 0.80, 0.20)
	_torso(b, hip, neck, col)
	for x in [-1.0, 1.0]:
		_limb(b, Vector3(x * 0.23, 0.69, 0.2), Vector3(x * 0.52, 0.55, 0.12), Vector3(x * 0.82, 0.48, -0.02), 0.085, col, Color("2f6fb5"), 0.10)
		_limb(b, Vector3(x * 0.14, 0.20, 0.12), Vector3(x * 0.24, 0.42, -0.26), Vector3(x * 0.24, 0.30, -0.62), 0.11, DARK.lightened(0.1), DARK, 0.09)
		_boot(b, Vector3(x * 0.24, 0.34, -0.70), 1.1)
	return neck + Vector3(0, 0.27, -0.03)

static func _traine(s: MeshKit, b: MeshKit, col: Color) -> Vector3:
	var prof := [Vector2(0.05, 0.95), Vector2(0.05, -0.75), Vector2(0.10, -0.98), Vector2(0.24, -1.14), Vector2(0.42, -1.17), Vector2(0.56, -1.06), Vector2(0.60, -0.90), Vector2(0.54, -0.79)]
	for i in 5:
		s.ribbon(prof, -0.32 + i * 0.16, 0.15, 0.045, WOOD if i % 2 == 0 else WOOD.lightened(0.1))
	for z in [0.8, 0.25, -0.3, -0.7]:
		s.box(Vector3(0, 0.095, z), Vector3(0.80, 0.05, 0.07), WOOD.darkened(0.3))
	for i in 4:
		for j in 7:
			s.box(Vector3(-0.24 + i * 0.16, 0.13, 0.80 - j * 0.18), Vector3(0.16, 0.07, 0.18), Color("c4262e") if (i + j) % 2 == 0 else Color("4a1418"))
	for x in [-0.30, 0.30]:
		s.tube([Vector3(x, 0.55, -0.84), Vector3(x * 0.95, 0.55, -0.42)], 0.018, Color("d8c08a"), 4)
		s.tube([Vector3(x * 1.2, 0.16, 0.8), Vector3(x * 1.2, 0.16, -0.7)], 0.018, Color("d8c08a"), 4)
	var hip := Vector3(0, 0.30, 0.42)
	var neck := Vector3(0, 0.88, 0.32)
	_torso(b, hip, neck, col)
	for x in [-1.0, 1.0]:
		_limb(b, Vector3(x * 0.24, 0.77, 0.32), Vector3(x * 0.40, 0.55, 0.12), Vector3(x * 0.28, 0.56, -0.38), 0.09, col, Color("7a5230"), 0.11)
		_limb(b, Vector3(x * 0.14, 0.28, 0.28), Vector3(x * 0.23, 0.50, -0.14), Vector3(x * 0.22, 0.26, -0.56), 0.115, Color("6a5038"), DARK, 0.09)
		_boot(b, Vector3(x * 0.22, 0.29, -0.64), 1.1)
	extras(2, b, neck)
	return neck + Vector3(0, 0.29, -0.03)

static func _skeleton(s: MeshKit, b: MeshKit, col: Color) -> Vector3:
	var cols := [Color("f4c93c"), Color("e8517a"), Color("35b7c9"), Color("8b5fd0")]
	var prof := [Vector2(0.06, 1.0), Vector2(0.06, 0.6), Vector2(0.06, 0.2), Vector2(0.06, -0.2), Vector2(0.06, -0.62), Vector2(0.11, -0.86), Vector2(0.20, -1.02)]
	for i in 5:
		for j in prof.size() - 1:
			s.ribbon([prof[j], prof[j + 1]], -0.32 + i * 0.16, 0.16, 0.07, cols[(i + j) % 4])
	var hip := Vector3(0, 0.27, 0.32)
	var neck := Vector3(0, 0.36, -0.36)
	_torso(b, hip, neck, col)
	extras(3, b, neck)
	for x in [-1.0, 1.0]:
		_limb(b, Vector3(x * 0.24, 0.36, -0.28), Vector3(x * 0.52, 0.32, -0.34), Vector3(x * 0.40, 0.17, -0.66), 0.085, col, DARK, 0.10)
		_limb(b, Vector3(x * 0.13, 0.26, 0.38), Vector3(x * 0.19, 0.22, 0.85), Vector3(x * 0.21, 0.36, 1.25), 0.11, col.darkened(0.35), DARK, 0.09)
		_boot(b, Vector3(x * 0.21, 0.42, 1.34), -1.9)
	return neck + Vector3(0, 0.20, -0.26)

static func _helmet(kind: int, col: Color) -> MeshKit:
	var k := MeshKit.new()
	var acc := col.lightened(0.45)
	match kind:
		0: # Motocross + lunettes
			k.ball(Vector3.ZERO, Vector3(0.27, 0.29, 0.30), col, 6, 10, -0.55)
			k.box(Vector3(0, -0.15, -0.25), Vector3(0.28, 0.17, 0.26), acc, Vector2(0.95, 0.9))
			k.box(Vector3(0, -0.15, -0.385), Vector3(0.13, 0.08, 0.03), DARK)
			k.box(Vector3(0, 0.03, -0.24), Vector3(0.44, 0.17, 0.16), DARK, Vector2(0.92, 0.9))
			k.box(Vector3(0, 0.03, -0.315), Vector3(0.34, 0.11, 0.05), Color("ff9d2e"), Vector2(0.9, 0.9))
			var o := k.xf
			k.xf = Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0, 0.19, -0.33))
			k.box(Vector3.ZERO, Vector3(0.40, 0.035, 0.36), col.darkened(0.1), Vector2(0.9, 1))
			k.xf = o
			k.box(Vector3(0, 0.25, 0.0), Vector3(0.10, 0.10, 0.44), acc, Vector2(0.7, 0.6))
		1: # Snowboard + lunettes, visage visible
			k.ball(Vector3(0, -0.06, -0.03), Vector3(0.23, 0.25, 0.24), SKIN, 6, 9)
			k.ball(Vector3(0, 0.02, 0.02), Vector3(0.29, 0.28, 0.30), col, 5, 10, -0.05)
			k.box(Vector3(0, -0.02, 0.14), Vector3(0.54, 0.26, 0.26), col, Vector2(0.95, 0.95))
			k.box(Vector3(0, 0.10, -0.235), Vector3(0.48, 0.07, 0.14), YELLOW, Vector2(0.95, 0.9))
			k.box(Vector3(0, -0.01, -0.245), Vector3(0.42, 0.17, 0.12), YELLOW, Vector2(0.95, 0.9))
			k.box(Vector3(0, -0.01, -0.305), Vector3(0.36, 0.12, 0.04), Color("5b3a2a"), Vector2(0.92, 0.9))
			for x in [-0.12, 0.0, 0.12]:
				k.box(Vector3(x, 0.27, 0.02), Vector3(0.04, 0.04, 0.16), DARK)
		2: # Hockey avec grille
			k.ball(Vector3(0, -0.05, -0.02), Vector3(0.23, 0.25, 0.24), SKIN, 6, 9)
			for x in [-0.09, 0.09]:
				k.box(Vector3(x, -0.02, -0.245), Vector3(0.05, 0.07, 0.03), DARK)
			k.ball(Vector3(0, 0.02, 0.02), Vector3(0.29, 0.29, 0.31), col, 5, 10, 0.05)
			k.box(Vector3(0, -0.04, 0.13), Vector3(0.55, 0.28, 0.28), col, Vector2(0.97, 0.97))
			k.box(Vector3(0, 0.24, 0.02), Vector3(0.20, 0.09, 0.42), Color.WHITE, Vector2(0.8, 0.8))
			for y in [0.05, -0.05, -0.15, -0.24]:
				var w := 0.25 if y > -0.2 else 0.16
				k.tube([Vector3(-w, y, -0.12), Vector3(-w * 0.65, y, -0.32), Vector3(w * 0.65, y, -0.32), Vector3(w, y, -0.12)], 0.011, Color("dfe6ec"), 4)
			for x in [-0.15, -0.05, 0.05, 0.15]:
				k.tube([Vector3(x, 0.09, -0.29), Vector3(x, -0.24, -0.31)], 0.011, Color("dfe6ec"), 4)
		3: # Moto intégral
			k.ball(Vector3(0, 0, 0), Vector3(0.28, 0.30, 0.32), col, 7, 10)
			k.box(Vector3(0, -0.15, -0.17), Vector3(0.40, 0.18, 0.28), col.darkened(0.1), Vector2(1, 0.95))
			k.box(Vector3(0, 0.03, -0.215), Vector3(0.45, 0.19, 0.20), Color("1c222b"), Vector2(0.88, 0.72))
			k.box(Vector3(0, 0.27, 0.03), Vector3(0.12, 0.09, 0.46), Color.WHITE, Vector2(0.7, 0.6))
			for x in [-0.12, 0.12]:
				k.box(Vector3(x, 0.235, 0.05), Vector3(0.05, 0.09, 0.40), Color("ff8a2a"), Vector2(0.7, 0.6))
	return k
