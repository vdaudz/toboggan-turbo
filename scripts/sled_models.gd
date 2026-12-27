class_name SledModels
extends RefCounted
## Les 4 traîneaux, en facettes fines d'après la planche de concepts, et leur pilote (RiderParts).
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
const DARK := RiderParts.DARK
const YELLOW := RiderParts.YELLOW
const WOOD := Color("c98a45")
const SKIN := RiderParts.SKIN

## Retourne un Node3D avec enfants nommés "Sled", "Rider" (contient "Head").
static func make(kind: int, col: Color) -> Node3D:
	var root := Node3D.new()
	var s := MeshKit.wrap_mesh(sled_mesh(kind))
	s.name = "Sled"
	root.add_child(s)
	var r := MeshKit.wrap_mesh(RiderRig.seated_mesh(kind, col))
	r.name = "Rider"
	root.add_child(r)
	var pose := RiderRig.seated_pose(kind)
	var h := MeshKit.wrap_mesh(RiderParts.mesh("head", kind, col))
	h.name = "Head"
	h.position = pose[1] + pose[2]
	h.rotation.x = pose[3]
	r.add_child(h)
	return root

static var _sleds := {}

static func sled_mesh(kind: int) -> ArrayMesh:
	if not _sleds.has(kind):
		var k := MeshKit.new(0.018)
		match kind:
			0: _trois_skis(k)
			1: _soucoupe(k)
			2: _traine(k)
			3: _skeleton(k)
		_sleds[kind] = k.build()
	return _sleds[kind]

## Lame suivant un profil (hauteur, z) de l'arrière vers l'avant ; `wide(t)` = demi-largeur.
static func _blade(k: MeshKit, prof: Array, x: float, wide: Callable, th: float, col: Color, under: Color, crown := 0.0) -> void:
	var p := MeshKit.smooth(prof, 3)
	var g := []
	for i in p.size():
		var w: float = wide.call(float(i) / (p.size() - 1))
		var a: Vector2 = p[maxi(i - 1, 0)]
		var b: Vector2 = p[mini(i + 1, p.size() - 1)]
		var t := (b - a).normalized()
		var up := Vector3(0, -t.y, t.x) * crown   # nervure centrale
		var c := Vector3(x, p[i].x, p[i].y)
		g.append([c + Vector3(-w, 0, 0), c + Vector3(-w * 0.3, 0, 0) + up, c + Vector3(w * 0.3, 0, 0) + up, c + Vector3(w, 0, 0)])
	k.sheet(g, th, func(_i: int, j: int) -> Color: return col.lightened(0.12) if j == 1 else col, under)

static func _trois_skis(s: MeshKit) -> void:
	var gold := YELLOW
	var shade := YELLOW.darkened(0.30)
	var ski := func(t: float) -> float: return 0.082 * (0.72 + 0.28 * smoothstep(0.0, 0.12, t)) * (1.0 - 0.45 * smoothstep(0.86, 1.0, t))
	for x in [-0.36, 0.36]:
		_blade(s, [Vector2(0.075, 0.90), Vector2(0.045, 0.80), Vector2(0.045, 0.30), Vector2(0.045, -0.25), Vector2(0.10, -0.46), Vector2(0.22, -0.60)], x, ski, 0.035, gold, shade, 0.014)
		for z in [[0.62, 0.50], [0.02, 0.12]]:   # jambes et leurs platines
			s.sweep([Vector3(x, 0.06, z[0]), Vector3(x * 0.92, 0.16, z[0] - 0.01), Vector3(x * 0.52, 0.40, z[1]), Vector3(x * 0.30, 0.43, z[1])], 0.027, STEEL)
			s.soft_box(Vector3(x, 0.068, z[0]), Vector3(0.10, 0.030, 0.15), STEEL.darkened(0.2), 0.5, 8)
			for dz in [-0.05, 0.05]:
				s.ball(Vector3(x, 0.088, z[0] + dz), Vector3(0.014, 0.010, 0.014), DARK, 3, 6)
		# longerons dorés, de l'arrière du siège à la colonne
		s.sweep([Vector3(x * 0.50, 0.42, 0.70), Vector3(x * 0.52, 0.405, 0.30), Vector3(x * 0.46, 0.385, -0.12), Vector3(x * 0.22, 0.43, -0.48), Vector3(0, 0.50, -0.68)], 0.030, gold)
		# repose-pied
		s.sweep([Vector3(x * 0.46, 0.385, -0.10), Vector3(x * 0.78, 0.22, -0.16), Vector3(x * 0.98, 0.125, -0.18)], 0.022, STEEL)
		s.soft_box(Vector3(x * 0.95, 0.095, -0.21), Vector3(0.17, 0.030, 0.26), DARK, 0.5, 8)
	for z in [0.56, 0.12]:
		s.sweep([Vector3(-0.19, 0.41, z), Vector3(0.19, 0.41, z)], 0.024, STEEL)
	# ski directeur, fourche et colonne
	_blade(s, [Vector2(0.075, -0.56), Vector2(0.045, -0.64), Vector2(0.045, -0.92), Vector2(0.06, -1.10), Vector2(0.13, -1.26), Vector2(0.25, -1.38)], 0.0, ski, 0.035, gold, shade, 0.014)
	for x in [-1.0, 1.0]:
		s.sweep([Vector3(x * 0.052, 0.07, -0.93), Vector3(x * 0.052, 0.17, -0.89), Vector3(x * 0.020, 0.26, -0.84)], 0.018, STEEL)
		s.ball(Vector3(x * 0.062, 0.10, -0.92), Vector3(0.014, 0.024, 0.024), DARK, 4, 8)
	s.soft_box(Vector3(0, 0.072, -0.92), Vector3(0.13, 0.035, 0.20), STEEL.darkened(0.2), 0.5, 8)
	s.sweep([Vector3(0, 0.22, -0.86), Vector3(0, 0.50, -0.70), Vector3(0, 0.84, -0.53)], 0.030, STEEL, 9)
	s.loft([Vector3(0, 0.40, -0.76), Vector3(0, 0.42, -0.75), Vector3(0, 0.60, -0.65), Vector3(0, 0.62, -0.64)], [0.036, 0.050, 0.050, 0.036], 10, gold)   # douille
	s.sweep([Vector3(0, 0.30, -0.81), Vector3(0, 0.36, -0.62), Vector3(0, 0.385, -0.36), Vector3(0, 0.395, 0.10)], 0.028, gold)
	# guidon cintré, barre de renfort, potence et mousse
	s.sweep([Vector3(-0.50, 0.955, -0.40), Vector3(-0.38, 0.95, -0.42), Vector3(-0.24, 0.93, -0.46), Vector3(-0.12, 0.83, -0.53), Vector3(0.12, 0.83, -0.53), Vector3(0.24, 0.93, -0.46), Vector3(0.38, 0.95, -0.42), Vector3(0.50, 0.955, -0.40)], 0.024, STEEL, 8)
	s.sweep([Vector3(-0.225, 0.915, -0.47), Vector3(0.225, 0.915, -0.47)], 0.016, gold)
	s.soft_box(Vector3(0, 0.835, -0.53), Vector3(0.11, 0.075, 0.10), DARK, 0.6, 8)
	for x in [-1.0, 1.0]:   # poignées à collerettes
		s.loft([Vector3(x * 0.29, 0.943, -0.442), Vector3(x * 0.31, 0.945, -0.438), Vector3(x * 0.325, 0.947, -0.434), Vector3(x * 0.49, 0.955, -0.402), Vector3(x * 0.51, 0.956, -0.398), Vector3(x * 0.535, 0.957, -0.394)],
			[0.044, 0.044, 0.032, 0.032, 0.044, 0.036], 8, DARK, Vector3.UP)
	s.sweep([Vector3(0.28, 0.925, -0.48), Vector3(0.22, 0.80, -0.66), Vector3(0.10, 0.50, -0.80), Vector3(0.05, 0.24, -0.87)], 0.009, DARK, 5)   # câble de frein
	s.sweep([Vector3(0.30, 0.935, -0.475), Vector3(0.38, 0.915, -0.525), Vector3(0.47, 0.915, -0.510)], 0.011, STEEL, 5)
	# selle rembourrée, relevée à l'arrière
	s.loft([Vector3(0, 0.555, 0.83), Vector3(0, 0.548, 0.79), Vector3(0, 0.515, 0.62), Vector3(0, 0.495, 0.40), Vector3(0, 0.490, 0.10), Vector3(0, 0.485, -0.10), Vector3(0, 0.478, -0.20), Vector3(0, 0.472, -0.225)],
		[Vector2(0.12, 0.035), Vector2(0.185, 0.066), Vector2(0.215, 0.078), Vector2(0.205, 0.074), Vector2(0.180, 0.072), Vector2(0.140, 0.064), Vector2(0.095, 0.050), Vector2(0.05, 0.026)], 14,
		func(i: int, j: int) -> Color: return DARK.lightened(0.10) if j in [2, 3, 4] and i in [1, 2, 3, 4] else DARK, Vector3.UP, 0.62)
	s.sweep([Vector3(-0.15, 0.44, 0.74), Vector3(-0.15, 0.50, 0.90), Vector3(0.15, 0.50, 0.90), Vector3(0.15, 0.44, 0.74)], 0.018, STEEL)   # poignée arrière

static func _soucoupe(s: MeshKit) -> void:
	var o := Color("f07a24")
	# profil dessous puis dessus : l'épaisseur et le rebord roulé sont d'un seul tenant
	var prof := [[0.03, 0.30, 0.10], [0.035, 0.46, 0.10], [0.085, 0.63, 0.06], [0.165, 0.76, 0.04], [0.265, 0.855, 0.0], [0.310, 0.885, -0.06], [0.305, 0.945, -0.10], [0.335, 0.965, -0.12], [0.365, 0.945, -0.08],
		[0.368, 0.885, 0.0], [0.335, 0.845, 0.05], [0.260, 0.795, 0.08], [0.165, 0.700, 0.10], [0.105, 0.575, 0.08], [0.085, 0.42, 0.14], [0.078, 0.38, 0.05], [0.078, 0.18, 0.10], [0.090, 0.15, 0.10], [0.090, 0.02, 0.0]]
	var pts := []
	var rad := []
	for q in prof:
		pts.append(Vector3(0, q[0], 0))
		rad.append(q[1])
	s.loft(pts, rad, 28, func(i: int, _j: int) -> Color:
		var t: float = prof[i][2]
		return o.darkened(t) if t > 0.0 else o.lightened(-t), Vector3.FORWARD, 1.0, Vector3.UP)
	for a in 8:   # nervures moulées sous la coque
		var g := TAU * (a + 0.5) / 8.0
		var d := Vector3(cos(g), 0, sin(g))
		s.sweep([d * 0.44 + Vector3(0, 0.030, 0), d * 0.63 + Vector3(0, 0.080, 0), d * 0.765 + Vector3(0, 0.160, 0), d * 0.86 + Vector3(0, 0.265, 0)], 0.014, o.darkened(0.16), 5, 1)
	var blue := Color("2f6fb5")
	for x in [-1.0, 1.0]:   # poignées souples et leurs attaches
		s.sweep([Vector3(x * 0.885, 0.36, 0.17), Vector3(x * 0.865, 0.45, 0.13), Vector3(x * 0.840, 0.480, 0.04), Vector3(x * 0.840, 0.480, -0.10), Vector3(x * 0.865, 0.45, -0.19), Vector3(x * 0.885, 0.36, -0.23)], 0.028, blue, 8)
		for z in [0.17, -0.23]:
			s.loft([Vector3(x * 0.892, 0.362, z), Vector3(x * 0.892, 0.385, z), Vector3(x * 0.890, 0.394, z)], [0.050, 0.046, 0.032], 8, blue.darkened(0.25), Vector3.FORWARD)

static func _traine(s: MeshKit) -> void:
	var prof := [Vector2(0.075, 0.98), Vector2(0.075, 0.30), Vector2(0.075, -0.70), Vector2(0.115, -0.96), Vector2(0.25, -1.13), Vector2(0.42, -1.17), Vector2(0.565, -1.09), Vector2(0.62, -0.95), Vector2(0.585, -0.82)]
	var tones := [WOOD, WOOD.lightened(0.10), WOOD.darkened(0.06), WOOD.lightened(0.14), WOOD.darkened(0.03), WOOD.lightened(0.07)]
	var p := MeshKit.smooth(prof, 3)
	for i in 6:   # lattes jointives, épaisseur suivant la courbe
		var x := -0.35 + i * 0.14
		for k in p.size() - 1:
			var c: Color = tones[i]
			if (k + i * 2) % 7 == 0:
				c = c.darkened(0.07)   # veines du bois
			_slat(s, p, k, x, 0.0685, 0.042, c)
	for z in [0.86, 0.46, 0.06, -0.34, -0.72]:   # traverses vissées
		s.soft_box(Vector3(0, 0.108, z), Vector3(0.90, 0.045, 0.075), WOOD.darkened(0.30), 0.5, 8)
		for x in [-0.40, 0.40]:
			s.ball(Vector3(x, 0.132, z), Vector3(0.015, 0.009, 0.015), Color("d8dde2"), 3, 6)
	s.sweep([Vector3(-0.44, 0.60, -0.815), Vector3(0.44, 0.60, -0.815)], 0.026, WOOD.darkened(0.25))
	# coussin à carreaux, matelassé
	var red := Color("c4262e")
	var g := []
	for i in 15:
		var row := []
		var ez := smoothstep(0.0, 0.10, minf(i, 14 - i) / 14.0)
		for j in 13:
			var ex := smoothstep(0.0, 0.12, minf(j, 12 - j) / 12.0)
			var puff := 0.012 * (sin(PI * (i % 4) / 4.0) + sin(PI * (j % 4) / 4.0))
			row.append(Vector3(-0.335 + j * 0.67 / 12.0, 0.150 + (0.045 + puff) * ex * ez, 0.90 - i * 1.34 / 14.0))
		g.append(row)
	s.sheet(g, 0.040, func(i: int, j: int) -> Color:
		var a := (i / 2) % 2 == 0
		var b := (j / 2) % 2 == 0
		return red if a and b else (Color("2a1215") if not a and not b else Color("7d1b22")), Color("5d141a"))
	var rope := Color("d8c08a")
	for x in [-1.0, 1.0]:
		# rênes : du bout recourbé aux mitaines, puis une boucle qui pend
		s.sweep([Vector3(x * 0.34, 0.60, -0.84), Vector3(x * 0.32, 0.585, -0.62), Vector3(x * 0.285, 0.57, -0.38), Vector3(x * 0.25, 0.50, -0.27)], 0.017, rope, 6)
		s.ball(Vector3(x * 0.34, 0.605, -0.835), Vector3(0.036, 0.036, 0.036), rope.darkened(0.12), 5, 8)
		s.sweep([Vector3(x * 0.415, 0.150, 0.86), Vector3(x * 0.415, 0.172, 0.66), Vector3(x * 0.415, 0.150, 0.46), Vector3(x * 0.415, 0.172, 0.26), Vector3(x * 0.415, 0.150, 0.06), Vector3(x * 0.415, 0.172, -0.14), Vector3(x * 0.415, 0.150, -0.34), Vector3(x * 0.415, 0.172, -0.53), Vector3(x * 0.415, 0.150, -0.72)], 0.014, rope, 5, 2)
		s.sweep([Vector3(x * 0.415, 0.150, -0.72), Vector3(x * 0.42, 0.33, -0.78), Vector3(x * 0.42, 0.585, -0.82)], 0.013, rope, 5)   # tendeur de la courbe

## Un tronçon de latte : dessus et dessous parallèles à la courbe.
static func _slat(s: MeshKit, p: Array, i: int, x: float, w: float, th: float, col: Color) -> void:
	var c := []
	for k in [i, i + 1]:
		var t: Vector2 = (p[mini(k + 1, p.size() - 1)] - p[maxi(k - 1, 0)]).normalized()
		var up := Vector3(0, -t.y, t.x) * th * 0.5
		var m := Vector3(x, p[k].x, p[k].y)
		c.append([m - Vector3(w, 0, 0) - up, m + Vector3(w, 0, 0) - up, m + Vector3(w, 0, 0) + up, m - Vector3(w, 0, 0) + up])
	var ref: Vector3 = (c[0][0] + c[0][2] + c[1][0] + c[1][2]) * 0.25
	for j in 4:
		s.quad(c[0][j], c[0][(j + 1) % 4], c[1][(j + 1) % 4], c[1][j], col.lightened(0.06) if j == 2 else col, ref)
	if i == 0:
		s.quad(c[0][0], c[0][1], c[0][2], c[0][3], col.lightened(0.16), ref)
	if i == p.size() - 2:
		s.quad(c[1][0], c[1][1], c[1][2], c[1][3], col.lightened(0.16), ref)

static func _skeleton(s: MeshKit) -> void:
	var navy := Color("1f4f96")
	var ink := [Color("f6c73a"), Color("35b7c9"), Color("ef5a7a"), Color("fff0cc"), Color("ef5a7a"), Color("f6c73a")]
	var prof := [Vector2(0.115, 1.02), Vector2(0.092, 0.90), Vector2(0.092, 0.45), Vector2(0.092, -0.20), Vector2(0.096, -0.58), Vector2(0.135, -0.84), Vector2(0.225, -1.05)]
	var p := MeshKit.smooth(prof, 3)
	var n := p.size() - 1
	# éclats de peinture : les limites entre couleurs zigzaguent d'une rangée à l'autre
	var g := []
	for i in n + 1:
		var t := float(i) / n
		var w := 0.41 * (1.0 - 0.22 * pow(absf(t * 2.0 - 1.0), 7.0))
		var row := [Vector3(-w, p[i].x, p[i].y), Vector3(-w + 0.035, p[i].x + 0.012, p[i].y)]
		for j in range(1, 7):
			var zig := 0.075 * sin(i * 1.7 + j * 2.3) + 0.045 * sin(i * 0.9 - j * 1.4)
			row.append(Vector3((-1.0 + j / 3.5) * (w - 0.05) + zig, p[i].x + 0.012, p[i].y))
		row.append(Vector3(w - 0.035, p[i].x + 0.012, p[i].y))
		row.append(Vector3(w, p[i].x, p[i].y))
		g.append(row)
	s.sheet(g, 0.062, func(i: int, j: int) -> Color:
		if j == 0 or j == 8 or i == 0 or i == n - 1:
			return navy
		return ink[((i + j) / 3 * 2 + j * 5 + (i / 4) * 3) % 6], navy)
	var hold := Color("22262d")
	for x in [-1.0, 1.0]:   # poignées avant et patins de genoux
		s.sweep([Vector3(x * 0.345, 0.105, -0.50), Vector3(x * 0.375, 0.175, -0.545), Vector3(x * 0.385, 0.185, -0.66), Vector3(x * 0.375, 0.185, -0.76), Vector3(x * 0.340, 0.150, -0.83)], 0.024, hold, 8)
		s.sweep([Vector3(x * 0.20, 0.028, 0.92), Vector3(x * 0.20, 0.028, -0.60)], 0.012, navy.darkened(0.3), 5)
