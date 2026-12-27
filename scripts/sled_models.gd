class_name SledModels
extends RefCounted
## Les traîneaux, en facettes fines d'après la planche de concepts, et leur pilote (RiderParts).
## Avant du traîneau = -Z. Dimensions en mètres (légèrement exagérées, style chibi).

const NAMES := ["LE TROIS-SKIS", "LA SOUCOUPE", "LA TRAÎNE SAUVAGE", "LE SKELETON", "LE SNOWRACER", "LA TROTTINETTE", "LE TUBE", "LE BOBSLEIGH", "LA LUGE OLYMPIQUE"]
const TAGLINES := ["Précision & drift", "Agile & toupies", "Lourd & bulldozer", "Vitesse pure", "Polyvalent & solide", "Reine des sauts", "Rebonds & vrilles", "Fusée à deux", "Glace & belles lignes"]
const PLUS := ["Drift éclair, élan de virage doublé", "Démarre en flèche, saute haut", "Défonce tout, ignore la poudreuse", "Fusée sur glace et en plongeon",
	"Bon partout, encaisse les chocs", "Vole plus haut que tous", "Rebondit et repart aussitôt", "Puissant en plongeon, indélogeable", "Adore la glace et les belles lignes"]
const MINUS := ["Vitesse de pointe modeste", "Poids plume : se fait éjecter", "Lente à relancer, tourne peu", "Pénible dans la poudreuse",
	"N'excelle nulle part", "S'enlise dans la poudreuse", "Glisse large, tient mal sa ligne", "Très lent au départ, tourne peu", "Fragile au contact"]
## Barres de l'écran de sélection (sur 5) : vitesse, accélération, maniabilité, poids, drift.
const BARS := [[2, 3, 5, 3, 5], [3, 5, 4, 1, 3], [3, 1, 1, 5, 1], [5, 2, 2, 2, 2], [3, 3, 3, 3, 3], [2, 4, 4, 2, 4], [3, 4, 2, 2, 4], [4, 1, 1, 5, 1], [4, 2, 3, 2, 2]]

## Figures aériennes (bouton Y). TURN = durée d'un tour complet ; 0 = pose à tenir.
const TRICKS := ["SUPERMAN INDIAN AIR", "PÉRILLEUX ARQUÉ", "METHOD TWEAK", "KICKFLIP", "LE TROPHÉE", "TAILWHIP", "VRILLE", "BARREL ROLL", "CAN CAN"]
const TURN := [0.0, 0.72, 0.0, 0.52, 0.0, 0.50, 0.48, 0.62, 0.0]

## Nom affiché : la vrille annonce ses degrés, les autres tours multiples leur nombre.
static func trick_name(kind: int, turns: int) -> String:
	if kind == 6:
		return "VRILLE %d" % (360 * maxi(turns, 1))
	return TRICKS[kind] + (" x%d" % turns if TURN[kind] > 0.0 and turns > 1 else "")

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
	if kind == 5:   # plateau séparé du guidon, pour le tailwhip
		var d := MeshKit.wrap_mesh(sled_mesh(-1))
		d.name = "Deck"
		s.add_child(d)
	elif kind == 7:   # le freineur voyage avec le bobsleigh
		var m := MeshKit.wrap_mesh(RiderRig.seated_mesh(7, col, true))
		m.name = "Mate"
		s.add_child(m)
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

## Mouvement du bolide pendant sa figure : `body` = rotation de l'ensemble autour de `c`,
## `sled` = bolide par rapport au pilote, `deck` = plateau de la trottinette, `lift` = pilote soulevé.
## `w` = 0 assis .. 1 pose complète ; `t` = temps de pose ; `rot` = tours effectués.
static func trick(kind: int, w: float, t: float, rot: float) -> Dictionary:
	var o := {body = Basis.IDENTITY, c = Vector3(0, 0.5, 0), sled = Transform3D.IDENTITY, deck = Transform3D.IDENTITY, lift = 0.0}
	match kind:
		0: o.body = Basis.from_euler(Vector3(0.12, 0.55, 0.10) * w)
		1: o.body = Basis(Vector3.RIGHT, rot * TAU)
		2:   # bout recourbé à droite, du côté de la main qui agrippe ; dessus de la planche vers la caméra, semelle vers la piste ;
			# tenir plus longtemps accentue le tweak
			var tweak := smoothstep(0.2, 0.8, t)
			var top := Vector3(0.05, lerpf(0.62, 0.34, tweak), 0.85).normalized()
			var tail := Vector3(-0.99, lerpf(0.05, 0.20, tweak) + 0.03 * sin(t * 5.0), 0.0)
			tail = (tail - top * tail.dot(top)).normalized()
			o.body = Basis(Quaternion.IDENTITY.slerp(Basis(top.cross(tail), top, tail).get_rotation_quaternion(), w))
		3:
			var sb := Basis(Vector3.BACK, rot * TAU)
			o.sled = Transform3D(sb, Vector3(0, 0.06 - 0.10 * w, 0) - sb * Vector3(0, 0.06, 0))
			o.lift = 0.55 * w
		4:   # le traîneau passe derrière le dos et finit à l'envers à bout de bras
			var r := Basis(Vector3.RIGHT, -PI * w)
			var hub := Vector3(0, 1.01, 0.06)
			o.sled = Transform3D(r, hub - r * hub + Vector3(0, pump(t) * w, 0))
			o.body = Basis.from_euler(Vector3(0.10, 0.45, 0.0) * w)
		5:   # le plateau fait le tour de la colonne de direction
			var r := Basis(COLUMN_DIR, rot * TAU)
			o.deck = Transform3D(r, COLUMN - r * COLUMN)
			o.body = Basis.from_euler(Vector3(0.10, 0.25, 0.0) * w)
		6:   # vrille à plat, un peu penchée
			o.body = Basis(Vector3.RIGHT, 0.22 * w) * Basis(Vector3.UP, rot * TAU)
		7:
			o.body = Basis(Vector3.BACK, -rot * TAU)
		8:   # la luge pend nez en l'air, tenue par les deux bouts comme un guidon ; l'arrière suit les jambes
			var k := can_can(t)
			var r := Basis(Vector3.BACK, 0.42 * k) * Basis.from_euler(Vector3(0.98, 0.0, 0.0))
			o.sled = Transform3D.IDENTITY.interpolate_with(Transform3D(r, Vector3(0, 1.06, -0.50) - r * LUGE_GRIP), w)
			o.body = Basis(Vector3.BACK, 0.10 * k * w)
	return o

## Bras qui pompent pendant le Trophée.
static func pump(t: float) -> float:
	return 0.05 * sin(t * 8.0)

## Can can : côté où partent les deux jambes, +1 à droite, -1 à gauche ; elles marquent un temps de chaque côté.
static func can_can(t: float) -> float:
	return sin(PI / 2.0 * sin(t * TAU * 1.1))

const COLUMN := Vector3(0, 0.12, -0.68)                    # un point de la colonne de direction
const COLUMN_DIR := Vector3(0.0, 0.97817, 0.20781)         # et son axe
const LUGE_GRIP := Vector3(0, 0.36, -0.97)                 # entre les bouts des deux patins (x = ±0,235)

static var _sleds := {}

static func sled_mesh(kind: int) -> ArrayMesh:
	if not _sleds.has(kind):
		var k := MeshKit.new(0.018)
		match kind:
			0: _trois_skis(k)
			1: _soucoupe(k)
			2: _traine(k)
			3: _skeleton(k)
			4: _snowracer(k)
			5: _column(k)
			-1: _deck(k)
			6: _tube(k)
			7: _bobsleigh(k)
			8: _luge(k)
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

## Coque ouverte : pour chaque station z, une section en U (demi-largeur, fond, haut du bord, arrondi).
static func _hull(s: MeshKit, st: Array, th: float, col: Callable, under: Callable) -> void:
	var g := []
	for q in st:   # de l'arrière vers l'avant
		var row := []
		for j in 13:
			var a := (j / 6.0 - 1.0)
			var u := signf(a) * pow(absf(a), 0.75)
			var side := smoothstep(q[4], 1.0, absf(a))
			row.append(Vector3(u * q[1], lerpf(q[2], q[3], side), q[0]))
		g.append(row)
	s.sheet(g, 0.002, col)
	# dessous décalé vers l'extérieur : la paroi a une vraie épaisseur
	var h := []
	for i in g.size():
		var row := []
		for j in 13:
			var a := (j / 6.0 - 1.0)
			var side := smoothstep(st[i][4], 1.0, absf(a))
			row.append(g[i][j] + Vector3(signf(a) * th * side, -th * (1.0 - side), 0))
		h.append(row)
	for i in g.size() - 1:
		for j in 12:
			var c: Color = under.call(i, j)
			s.tri_raw(h[i][j], h[i + 1][j + 1], h[i + 1][j], c)
			s.tri_raw(h[i][j], h[i][j + 1], h[i + 1][j + 1], c)

static func _snowracer(s: MeshKit) -> void:
	var c := Color("19a9a3")
	var dark := c.darkened(0.30)
	#            z     larg.  fond   bord   début du bord
	var st := [[0.66, 0.30, 0.44, 0.52, 0.5], [0.62, 0.34, 0.26, 0.46, 0.5], [0.54, 0.38, 0.13, 0.38, 0.5], [0.40, 0.40, 0.10, 0.31, 0.55], [0.15, 0.41, 0.09, 0.27, 0.6], [-0.15, 0.40, 0.09, 0.24, 0.6],
		[-0.45, 0.37, 0.09, 0.22, 0.55], [-0.72, 0.32, 0.11, 0.24, 0.5], [-0.90, 0.26, 0.17, 0.29, 0.5], [-1.00, 0.19, 0.27, 0.34, 0.5]]
	_hull(s, st, 0.035, func(i: int, j: int) -> Color: return dark if j in [5, 6] and i > 3 and i < 8 else c, func(_i: int, j: int) -> Color: return dark if j % 3 == 1 else c.darkened(0.12))
	for x in [-1.0, 1.0]:
		var rim := []
		for q in st:
			rim.append(Vector3(x * (q[1] + 0.015), q[3], q[0]))
		s.sweep(rim, 0.026, c.lightened(0.14), 7, 2)
		s.sweep([Vector3(x * 0.24, 0.035, 0.50), Vector3(x * 0.24, 0.030, 0.0), Vector3(x * 0.22, 0.032, -0.55), Vector3(x * 0.18, 0.085, -0.82)], 0.024, dark, 6, 2)   # carres
		# levier de frein : pivot, tige, poignée rouge, griffe qui mord la neige
		s.loft([Vector3(x * 0.405, 0.20, 0.10), Vector3(x * 0.475, 0.20, 0.10)], [0.062, 0.055], 10, DARK, Vector3.UP)
		s.sweep([Vector3(x * 0.465, 0.20, 0.10), Vector3(x * 0.472, 0.34, 0.03), Vector3(x * 0.472, 0.46, -0.06)], 0.020, STEEL, 6, 2)
		s.loft([Vector3(x * 0.472, 0.435, -0.04), Vector3(x * 0.472, 0.45, -0.055), Vector3(x * 0.472, 0.545, -0.13), Vector3(x * 0.472, 0.555, -0.14)], [0.026, 0.034, 0.034, 0.022], 8, Color("d5292a"), Vector3.RIGHT)
		s.loft([Vector3(x * 0.465, 0.20, 0.12), Vector3(x * 0.468, 0.10, 0.25), Vector3(x * 0.468, 0.04, 0.33)], [Vector2(0.020, 0.038), Vector2(0.018, 0.046), Vector2(0.012, 0.030)], 6, STEEL.darkened(0.2), Vector3.RIGHT)
	s.sweep([Vector3(-0.31, 0.52, 0.665), Vector3(0, 0.455, 0.665), Vector3(0.31, 0.52, 0.665)], 0.026, c.lightened(0.14), 7, 3)
	s.sweep([Vector3(-0.20, 0.34, -1.0), Vector3(0, 0.29, -1.03), Vector3(0.20, 0.34, -1.0)], 0.026, c.lightened(0.14), 7, 3)
	s.soft_box(Vector3(0, 0.155, 0.24), Vector3(0.50, 0.08, 0.44), DARK, 0.55, 12)   # coussin et dossier
	s.loft([Vector3(0, 0.19, 0.46), Vector3(0, 0.30, 0.525), Vector3(0, 0.42, 0.575)], [Vector2(0.20, 0.03), Vector2(0.22, 0.036), Vector2(0.19, 0.03)], 12, DARK, Vector3.FORWARD, 0.6)
	for z in [-0.34, -0.46, -0.58]:   # cale-pieds
		s.soft_box(Vector3(0, 0.115, z), Vector3(0.40, 0.030, 0.045), dark, 0.5, 8)
	s.sweep([Vector3(-0.10, 0.30, -1.02), Vector3(-0.06, 0.18, -1.20), Vector3(0.06, 0.18, -1.20), Vector3(0.10, 0.30, -1.02)], 0.014, Color("f2b52a"), 5)   # corde

## Trottinette, partie qui tourne : plateau, ski long et col.
static func _deck(s: MeshKit) -> void:
	var pink := Color("e23b7a")
	_blade(s, [Vector2(0.090, 0.92), Vector2(0.045, 0.80), Vector2(0.045, 0.20), Vector2(0.045, -0.26), Vector2(0.075, -0.40)], 0.0, func(t: float) -> float: return 0.105 * (0.70 + 0.30 * smoothstep(0.0, 0.10, t)) * (1.0 - 0.3 * smoothstep(0.9, 1.0, t)), 0.035, Color("f4f6f8"), Color("2166c4"), 0.012)
	for z in [0.52, -0.16]:
		s.soft_box(Vector3(0, 0.105, z), Vector3(0.11, 0.090, 0.15), STEEL, 0.6, 8)
	s.loft([Vector3(0, 0.185, 0.80), Vector3(0, 0.178, 0.76), Vector3(0, 0.178, 0.55), Vector3(0, 0.178, -0.20), Vector3(0, 0.180, -0.36), Vector3(0, 0.196, -0.44)],
		[Vector2(0.07, 0.012), Vector2(0.125, 0.028), Vector2(0.145, 0.030), Vector2(0.145, 0.030), Vector2(0.105, 0.030), Vector2(0.050, 0.028)], 12,
		func(_i: int, j: int) -> Color: return DARK if j in [1, 2, 3, 4] else pink, Vector3.UP, 0.6)
	s.sweep([Vector3(0, 0.180, -0.36), Vector3(0, 0.225, -0.50), Vector3(0, 0.330, -0.625)], 0.038, pink, 8)
	s.loft([COLUMN + COLUMN_DIR * 0.13, COLUMN + COLUMN_DIR * 0.145, COLUMN + COLUMN_DIR * 0.29, COLUMN + COLUMN_DIR * 0.305], [0.042, 0.054, 0.054, 0.042], 10, pink)

## Trottinette, partie fixe : ski directeur, fourche, guidon.
static func _column(s: MeshKit) -> void:
	_blade(s, [Vector2(0.070, -0.47), Vector2(0.045, -0.54), Vector2(0.045, -0.82), Vector2(0.075, -0.98), Vector2(0.17, -1.12)], 0.0, func(t: float) -> float: return 0.095 * (1.0 - 0.45 * smoothstep(0.85, 1.0, t)), 0.035, Color("f4f6f8"), Color("2166c4"), 0.012)
	s.soft_box(Vector3(0, 0.080, -0.70), Vector3(0.10, 0.045, 0.16), STEEL, 0.6, 8)
	s.sweep([COLUMN + COLUMN_DIR * -0.03, COLUMN + COLUMN_DIR * 0.5, COLUMN + COLUMN_DIR * 1.02], 0.029, STEEL, 9)
	s.loft([COLUMN + COLUMN_DIR * 0.62, COLUMN + COLUMN_DIR * 0.63, COLUMN + COLUMN_DIR * 0.70, COLUMN + COLUMN_DIR * 0.71], [0.034, 0.044, 0.044, 0.034], 9, DARK)
	s.sweep([Vector3(-0.42, 1.125, -0.435), Vector3(-0.20, 1.115, -0.470), Vector3(0.20, 1.115, -0.470), Vector3(0.42, 1.125, -0.435)], 0.024, STEEL, 8)
	s.sweep([Vector3(-0.17, 1.105, -0.472), Vector3(0, 0.86, -0.523), Vector3(0.17, 1.105, -0.472)], 0.018, STEEL, 6, 1)
	for x in [-1.0, 1.0]:
		s.loft([Vector3(x * 0.24, 1.118, -0.462), Vector3(x * 0.255, 1.118, -0.460), Vector3(x * 0.27, 1.119, -0.458), Vector3(x * 0.46, 1.127, -0.427), Vector3(x * 0.475, 1.127, -0.425), Vector3(x * 0.49, 1.128, -0.422)], [0.044, 0.044, 0.032, 0.032, 0.042, 0.034], 8, Color("e23b7a"), Vector3.UP)

static func _tube(s: MeshKit) -> void:
	var cols := [Color("ffd23c"), Color("2f8fd8")]
	var pts := []
	var rad := []
	for i in 34:   # un segment de recouvrement ferme la boucle
		var a := TAU * i / 32.0
		pts.append(Vector3(cos(a) * 0.62, 0.275, sin(a) * 0.62))
		rad.append(Vector2(0.255, 0.240) * (0.965 if i % 4 == 0 else 1.0))   # coutures pincées
	s.loft(pts, rad, 14, func(i: int, j: int) -> Color:
		if j in [8, 9, 10, 11, 12]:
			return DARK
		return cols[((i % 32) / 4) % 2], Vector3.UP)
	s.loft([Vector3(0, 0.075, 0), Vector3(0, 0.120, 0), Vector3(0, 0.150, 0)], [0.50, 0.46, 0.40], 18, DARK, Vector3.FORWARD, 1.0, Vector3.UP)   # fond
	for x in [-1.0, 1.0]:
		s.sweep([Vector3(x * 0.625, 0.505, 0.19), Vector3(x * 0.625, 0.575, 0.13), Vector3(x * 0.625, 0.590, 0.0), Vector3(x * 0.625, 0.575, -0.13), Vector3(x * 0.625, 0.505, -0.19)], 0.027, Color("e8457a"), 8)
		for z in [0.18, -0.18]:
			s.soft_box(Vector3(x * 0.625, 0.510, z), Vector3(0.11, 0.030, 0.09), Color("e8457a").darkened(0.25), 0.6, 8)
	s.loft([Vector3(0.40, 0.44, 0.66), Vector3(0.43, 0.50, 0.70)], [0.030, 0.022], 8, STEEL)   # valve
	s.sweep([Vector3(-0.10, 0.28, -0.865), Vector3(-0.07, 0.20, -1.05), Vector3(0.07, 0.20, -1.05), Vector3(0.10, 0.28, -0.865)], 0.018, Color("e8457a"), 6)   # sangle

static func _bobsleigh(s: MeshKit) -> void:
	var navy := Color("1b4a9c")
	var white := Color("f4f6f8")
	var red := Color("d5292a")
	var st := [[1.16, 0.33, 0.24, 0.58, 0.45], [1.05, 0.38, 0.16, 0.64, 0.45], [0.75, 0.41, 0.13, 0.66, 0.45], [0.35, 0.42, 0.12, 0.64, 0.45], [0.0, 0.42, 0.12, 0.62, 0.45], [-0.30, 0.41, 0.12, 0.64, 0.45], [-0.46, 0.40, 0.12, 0.66, 0.45]]
	var paint := func(_i: int, j: int) -> Color:
		return white if j in [2, 9] else (red if j in [3, 8] else navy)
	_hull(s, st, 0.035, func(_i: int, _j: int) -> Color: return DARK.lightened(0.06), paint)
	# capot profilé : prolonge la coque jusqu'au nez
	s.loft([Vector3(0, 0.375, -0.40), Vector3(0, 0.395, -0.48), Vector3(0, 0.385, -0.70), Vector3(0, 0.350, -0.98), Vector3(0, 0.300, -1.22), Vector3(0, 0.265, -1.36), Vector3(0, 0.250, -1.43)],
		[Vector2(0.430, 0.270), Vector2(0.428, 0.290), Vector2(0.395, 0.275), Vector2(0.320, 0.225), Vector2(0.220, 0.155), Vector2(0.120, 0.090), Vector2(0.04, 0.03)], 20,
		func(i: int, j: int) -> Color:
			if i >= 4:
				return red
			return white if j in [4, 5] else (red if j in [1, 8] else navy), Vector3.UP, 0.78)
	# casse-vent, bourrelet du cockpit
	s.loft([Vector3(0, 0.63, -0.42), Vector3(0, 0.70, -0.40), Vector3(0, 0.755, -0.36)], [Vector2(0.30, 0.03), Vector2(0.25, 0.022), Vector2(0.15, 0.012)], 12, Color("6fb6de"), Vector3.FORWARD, 0.7)
	for x in [-1.0, 1.0]:
		var rim := []
		for q in st:
			rim.append(Vector3(x * (q[1] + 0.018), q[3], q[0]))
		s.sweep(rim, 0.032, DARK, 8, 2)
		# barre de poussée latérale et poignées arrière
		s.sweep([Vector3(x * 0.43, 0.56, 0.02), Vector3(x * 0.52, 0.62, -0.02), Vector3(x * 0.52, 0.63, -0.22), Vector3(x * 0.43, 0.56, -0.26)], 0.020, STEEL)
		s.sweep([Vector3(x * 0.34, 0.50, 1.14), Vector3(x * 0.32, 0.60, 1.24), Vector3(x * 0.22, 0.62, 1.25)], 0.022, STEEL)
		for z in [0.72, -0.82]:   # patins sur leurs essieux
			s.sweep([Vector3(x * 0.20, 0.17, z), Vector3(x * 0.38, 0.15, z), Vector3(x * 0.40, 0.08, z)], 0.028, STEEL.darkened(0.15))
			var p := [Vector2(0.085, z + 0.30), Vector2(0.030, z + 0.22), Vector2(0.026, z), Vector2(0.030, z - 0.24), Vector2(0.095, z - 0.36)]
			_blade(s, p, x * 0.40, func(_t: float) -> float: return 0.026, 0.050, STEEL.lightened(0.15), STEEL.darkened(0.25))
	s.sweep([Vector3(-0.34, 0.58, 1.17), Vector3(0, 0.46, 1.17), Vector3(0.34, 0.58, 1.17)], 0.030, DARK, 7, 3)
	s.sweep([Vector3(-0.14, 0.515, -0.37), Vector3(0, 0.50, -0.40), Vector3(0.14, 0.515, -0.37)], 0.016, STEEL, 6, 2)   # anneaux de direction

static func _luge(s: MeshKit) -> void:
	var ash := Color("d9a05c")
	var prof := [Vector2(0.115, 0.86), Vector2(0.085, 0.60), Vector2(0.080, 0.0), Vector2(0.090, -0.50), Vector2(0.160, -0.82), Vector2(0.300, -1.00), Vector2(0.420, -0.98), Vector2(0.445, -0.89)]
	var p := MeshKit.smooth(prof, 3)
	for x in [-0.235, 0.235]:
		for i in p.size() - 1:   # patin de bois lamellé, semelle d'acier
			_slat(s, p, i, x, 0.036, 0.075, ash if i % 5 != 2 else ash.darkened(0.06))
		var steel := []
		for i in p.size() - 6:
			var t: Vector2 = (p[i + 1] - p[maxi(i - 1, 0)]).normalized()
			steel.append(Vector3(x * 1.02, p[i].x, p[i].y) - Vector3(0, -t.y, t.x) * 0.045)
		s.sweep(steel, 0.014, STEEL.lightened(0.1), 5, 1)
		for z in [0.42, -0.34]:   # montants
			s.loft([Vector3(x * 0.98, 0.10, z), Vector3(x * 0.86, 0.23, z)], [Vector2(0.030, 0.050), Vector2(0.026, 0.040)], 8, ash.darkened(0.18), Vector3.FORWARD, 0.6)
			s.ball(Vector3(x * 0.86 + signf(x) * 0.030, 0.205, z), Vector3(0.012, 0.016, 0.016), Color("d8dde2"), 3, 6)
	for z in [0.42, -0.34]:   # ponts
		s.sweep([Vector3(-0.24, 0.225, z), Vector3(0, 0.250, z), Vector3(0.24, 0.225, z)], 0.030, ash.darkened(0.22), 7, 3)
	s.sweep([Vector3(-0.235, 0.440, -0.90), Vector3(0.235, 0.440, -0.90)], 0.020, ash.darkened(0.22), 7)
	# siège : lattes fines puis toile rouge et crème tendue, relevée sous les épaules
	for i in 5:
		var q := MeshKit.smooth([Vector2(0.345, 0.84), Vector2(0.275, 0.62), Vector2(0.245, 0.30), Vector2(0.245, -0.42)], 3)
		for j in q.size() - 1:
			_slat(s, q, j, -0.18 + i * 0.09, 0.036, 0.022, ash.lightened(0.10 if i % 2 == 0 else 0.02))
	var g := []
	for q in MeshKit.smooth([Vector2(0.330, 0.74), Vector2(0.285, 0.56), Vector2(0.268, 0.28), Vector2(0.266, -0.20)], 3):
		var row := []
		for j in 7:
			row.append(Vector3(-0.21 + j * 0.07, q.x + 0.020 * absf(j - 3.0) / 3.0, q.y))
		g.append(row)
	s.sheet(g, 0.018, func(i: int, j: int) -> Color: return Color("f3ead6") if j in [2, 3] else Color("c8262b").darkened(0.06 * (i % 2)), Color("7d1b22"))
	s.sweep([Vector3(-0.23, 0.43, -0.93), Vector3(-0.10, 0.36, -0.80), Vector3(0.10, 0.36, -0.80), Vector3(0.23, 0.43, -0.93)], 0.013, Color("d8c08a"), 5)
