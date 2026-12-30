class_name Montreal
extends Scenery
## Montréal en fin d'après-midi : belvédère du mont Royal, tours du centre-ville, Grande Roue du
## Vieux-Port, ruelles et triplex de Rosemont, Stade olympique.

const CONC := Color("b9bcc6")
const PASTEL := [Color("a9b2c6"), Color("c3b7bf"), Color("8fa3bd"), Color("d6c4b4"), Color("9aa0b4"), Color("b48f86")]
const BRICKS := [Color("9c4a3a"), Color("8a4236"), Color("b0664c"), Color("7d4a3e"), Color("b98a68"), Color("94605a")]

func build() -> void:
	Decor.sky(root, {zenith = Color("6f8fcb"), mid = Color("b9c3e2"), low = Color("ffe0bd"), below = Color("c3c6da"), cloud_a = Vector3(0.80, 0.78, 0.88), cloud_b = Vector3(1.0, 0.95, 0.88), cloud = 0.75,
		glow = Vector3(1.0, 0.72, 0.42), ambient = Color("b9c6ea"), ambient_e = 0.72, fog = Color("d9d3df"), fog_d = 0.0011, sun_rot = Vector3(-26, 60, 0), sun = Color("ffd9ae"), sun_e = 0.64})
	var y := t.cy[t.length - 1] - 14.0
	_plain(y, Color("8f9fc0"))
	_hills(y, [[2600.0, 26, 60.0, 150.0, Color("8791b8")], [3100.0, 22, 110.0, 230.0, Color("a3a5c8")]])
	Decor.finish_arch(root, t, Color("2f7fe0"))
	_parts([_belvedere, _cross, _downtown, _landmarks, _old_port, _alleys, _wires, _masson, _stadium])
	_wheel()
	_city()
	_woods()
	_lit_firs()
	_halos()
	Decor.crowd(root, t, folk, [[8, 58, 70], [160, 250, 34], [268, 340, 36], [380, 478, 36], [500, 600, 40], [660, 780, 60], [800, 940, 50], [990, 1120, 50], [1560, 1680, 120], [1690, 1780, 40], [1830, 1980, 40], [2000, 2100, 44], [2110, 2260, 130]])
	Decor.chevrons(root, t, [[160, 250, 1.0], [380, 476, -1.0], [990, 1118, 1.0], [1830, 1900, -1.0], [1908, 1978, 1.0]])

# ------------------------------------------------------------ mont Royal

## Belvédère Kondiaronk : esplanade, balustrade de pierre, chalet derrière le départ.
func _belvedere() -> void:
	_use(_at(0.0))
	k.box(Vector3(0, -7.5, 16), Vector3(96, 15, 40), STONE, Vector2.ONE, SNOW)
	for side in [-1.0, 1.0]:   # balustrade
		for i in 13:
			var x: float = side * (11.0 + i * 3.0)
			k.box(Vector3(x, 0.55, -3.6), Vector3(0.55, 1.1, 0.55), Color("a9a296"))
			for j in 4:
				k.cyl(Vector3(x + side * (0.55 + j * 0.6), 0, -3.6), Vector3(x + side * (0.55 + j * 0.6), 0.95, -3.6), 0.13, 0.13, 5, Color("b9b2a6"))
		k.box(Vector3(side * 30.0, 1.15, -3.6), Vector3(39, 0.3, 0.8), Color("b9b2a6"), Vector2.ONE, SNOW)
		for x in [14.0, 26.0, 38.0]:
			_lamp(Vector3(side * x, 0, 2.0), 5.0)
			_fir(Vector3(side * (x + 5.0), 0, 6.0), 0.9)
	# chalet : grand toit, trois arches vitrées
	_roofed(Vector3(0, 0, 30), Vector3(46, 9, 14), 7.5, Color("c9bda6"), Color("7c8f86"), Vector2(0.86, 0.06))
	for i in 7:
		k.box(Vector3((i - 3) * 6.0, 4.0, 22.9), Vector3(4.0, 7.0, 0.3), TRIM, Vector2(0.8, 1.0))
		g.box(Vector3((i - 3) * 6.0, 3.8, 22.75), Vector3(3.0, 6.0, 0.3), LIT, Vector2(0.8, 1.0))
	for i in 46:   # promeneurs, comme sur la photo : luges, familles
		folk.append([_at(0.0) * Vector3(rng.randf_range(10.0, 46.0) * (1.0 if rng.randf() < 0.5 else -1.0), 0, rng.randf_range(-1.0, 16.0)), rng.randf() * TAU])
	k.box(Vector3(0, 3.0, 4.0), Vector3(20, 6.0, 0.8), SledModels.WOOD.darkened(0.15))
	k.box(Vector3(0, 6.2, 4.0), Vector3(20.6, 0.4, 1.4), SNOW)
	for x in [-10.5, 10.5]:
		k.box(Vector3(x, 1.5, -1.0), Vector3(0.9, 15, 0.9), SledModels.WOOD.darkened(0.2))
	k.box(Vector3(0, 9.2, -1.0), Vector3(22.4, 2.6, 0.6), Color("1f56b0"), Vector2.ONE, SNOW)
	Decor._label(root, k.xf * Transform3D(Basis(), Vector3(0, 9.2, -0.65)), "MONT ROYAL", 2.0, Color.WHITE)

## La croix illuminée du mont Royal, sur un sommet boisé que contourne le premier virage.
func _cross() -> void:
	var p := t.center(205.0) - t.right(205.0) * 46.0
	p.y = t.terrain_y(p.x, p.z)
	_use(Transform3D(Basis(Vector3.UP, t.yaw_at(80.0)), p))
	k.cyl(Vector3(0, -30, 0), Vector3(0, 3, 0), 34, 12, 12, SNOW)
	k.box(Vector3(0, 17, 0), Vector3(1.6, 28, 1.6), Color("8a93a3"))
	k.box(Vector3(0, 24, 0), Vector3(11, 1.6, 1.6), Color("8a93a3"))
	for i in 15:
		g.ball(Vector3(0, 4.0 + i * 1.95, 0.95), Vector3.ONE * 0.42, Color("fff4d8"), 3, 6)
	for i in 7:
		g.ball(Vector3((i - 3) * 1.7, 24, 0.95), Vector3.ONE * 0.42, Color("fff4d8"), 3, 6)
	_halo(Vector3(0, 22, 1), 13.0, Color("ffe9c0"))

func _woods() -> void:
	var out := [[t.center(205.0) - t.right(205.0) * 46.0, 15.0], [_wheel_at(), 60.0], [_at(0.0) * Vector3(0, 0, 24), 40.0]]
	Decor.forest(root, t, {n = 1300, rocks = 120, seed = 21, out = out, snowy = 0.8,
		ok = func(s: float, _side: float, _far: float, _p: Vector3) -> bool: return s > 12.0 and s < 585.0,
		rock_ok = func(s: float, _p: Vector3) -> bool: return s > 70.0 and s < 560.0})
	var trees := [[], [], []]
	for i in 1500:   # érablière dénudée, puis arbres de rue et de parc
		var s := rng.randf_range(20.0, t.length - 20.0)
		var wild := s < 600.0
		if not wild and rng.randf() < 0.55:
			continue
		if s > 600.0 and s < 1585.0:
			continue
		var d := (t.half_width(s) + rng.randf_range(10.0, 60.0 if wild else 40.0)) * (1.0 if rng.randf() < 0.5 else -1.0)
		var p := t.center(s) + t.right(s) * d
		if not _clear(p, 5.0) or Decor._inside(p, out):
			continue
		p.y = t.terrain_y(p.x, p.z) - 0.3
		var sc := rng.randf_range(1.0, 1.9)
		trees[i % 3].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sc), p))
	for i in 3:
		_scatter(bare_tree(i + 1), trees[i], [], 220.0)

# ------------------------------------------------------------ centre-ville

func _downtown() -> void:
	# rue commerciale : façades au bord, tours en retrait
	for side in [-1.0, 1.0]:
		var s := CourseMontreal.CITY_A + 6.0
		while s < CourseMontreal.CITY_B + (22.0 if side < 0.0 else 78.0):   # à gauche, la Grande Roue se dévoile
			var w := rng.randf_range(15.0, 23.0)
			var dep := 16.0
			var stretch := clampf(1.0 + t.curv_at(s) * (_edge(s, side) + 14.0) * side, 0.6, 1.8)
			var m := s + w * 0.5 / stretch
			var h := rng.randf_range(16.0, 58.0)
			var xf := _facing(_at(m, side * (_edge(m, side) + 6.5 + dep * 0.5), -1.0), -side * PI / 2)
			if _clear(xf.origin, 9.0) or true:
				_use(xf)
				var col: Color = PASTEL[rng.randi() % PASTEL.size()]
				_block(Vector3.ZERO, Vector3(w, h, dep), col, 6, int(h / 3.6), 0.38, Color("6d86a6").lerp(Color("4c6280"), rng.randf()), 14.0)
				# rez-de-chaussée vitré et marquise
				g.box(Vector3(0, 2.4, dep * 0.5 + 0.12), Vector3(w * 0.86, 3.0, 0.2), Color("ffd694"))
				k.box(Vector3(0, 4.5, dep * 0.5 + 0.9), Vector3(w * 0.94, 0.5, 1.9), [Color("c8322b"), Color("1f56b0"), Color("2f7d4f"), Color("26282e")][rng.randi() % 4], Vector2.ONE, SNOW)
				k.box(Vector3(w * 0.2, h + 1.6, 0), Vector3(5, 3.2, 5), col.darkened(0.15), Vector2.ONE, SNOW)
			s += (w + rng.randf_range(0.6, 2.4)) / stretch
		_flush()
	for i in 10:
		var s := CourseMontreal.CITY_A + 14.0 + i * 26.0
		for side in [-1.0, 1.0]:
			if t.bank_at(s) * side > 0.3:
				continue
			_use(_at(s, side * (_edge(s, side) + 2.6), _edge_y(s, side) + 0.4))
			_lamp(Vector3.ZERO, 5.4)
	for i in 9:   # cônes orange : on est bien à Montréal
		var s := CourseMontreal.CITY_A + 24.0 + i * 31.0
		var side := 1.0 if i % 2 == 0 else -1.0
		if t.bank_at(s) * side > 0.2:
			side = -side
		for j in 4:
			_use(_at(s + j * 2.6, side * (_edge(s, side) + 1.3), _edge_y(s, side) + 1.2))
			k.cyl(Vector3.ZERO, Vector3(0, 0.55, 0), 0.34, 0.24, 7, Color("ff7a1f"))
			k.cyl(Vector3(0, 0.55, 0), Vector3(0, 0.8, 0), 0.24, 0.18, 7, Color.WHITE)
			k.cyl(Vector3(0, 0.8, 0), Vector3(0, 1.25, 0), 0.18, 0.05, 7, Color("ff7a1f"))
	_banner(CourseMontreal.CITY_A + 4.0, "CENTRE-VILLE", Color("26282e"), Color("ffe6b0"))
	for z in [[690.0, 1.0], [835.0, -1.0]]:
		_use(_at(z[0], z[1] * (_edge(z[0], z[1]) + 3.0), _edge_y(z[0], z[1])))
		k.cyl(Vector3.ZERO, Vector3(0, 3.6, 0), 0.08, 0.08, 5, Color("9aa3ad"))
		k.box(Vector3(0, 3.4, 0.1), Vector3(2.6, 1.3, 0.12), Color("ff7a1f"))
		Decor._label(root, k.xf * Transform3D(Basis(), Vector3(0, 3.4, 0.18)), "DÉTOUR", 0.72, Color("20242b"))

## Silhouettes connues, à l'échelle du décor.
func _landmarks() -> void:
	# tour cruciforme
	_use(_facing(_ground_xf(720.0, -74.0, 660.0), 0.4))
	for i in 2:
		_block(Vector3.ZERO, Vector3(44, 98, 15) if i == 0 else Vector3(15, 98, 44), Color("b7bccb"), 14, 26, 0.3, Color("66799a"), 30.0)
	k.box(Vector3(0, 101, 0), Vector3(12, 6, 12), Color("8f96a8"), Vector2.ONE, SNOW)
	k.cyl(Vector3(0, 104, 0), Vector3(0, 120, 0), 0.5, 0.2, 5, Color("5c6570"))
	_flush()
	# tour au toit vert en pointe
	_use(_facing(_ground_xf(700.0, 72.0, 600.0), -0.3))
	_block(Vector3.ZERO, Vector3(26, 104, 26), Color("8fa7c4"), 9, 28, 0.25, Color("56779c"), 30.0)
	_block(Vector3(-17, 0, 0), Vector3(12, 88, 22), Color("9fb3cb"), 5, 24, 0.25, Color("56779c"), 30.0)
	k.box(Vector3(0, 115, 0), Vector3(26.4, 22, 26.4), Color("5f97a0"), Vector2(0.34, 1.0))
	k.box(Vector3(0, 126.6, 0), Vector3(9.5, 1.2, 26.8), SNOW)
	_flush()
	# grand édifice à gradins, pierre crème
	_use(_facing(_ground_xf(820.0, 66.0, 760.0), -0.2))
	for q in [[52, 0, 26, 40], [42, 26, 14, 32], [30, 40, 14, 24], [18, 54, 8, 15]]:
		_block(Vector3(0, q[1], 0), Vector3(q[0], q[2], q[3]), Color("dcc6a4"), 12, int(q[2] / 3.8), 0.5, Color("7d7f8e"), 20.0 if q[1] == 0 else 0.0)
	_flush()
	# tour noire et mât
	_use(_facing(_ground_xf(860.0, -66.0, 800.0), 0.2))
	_block(Vector3.ZERO, Vector3(20, 112, 20), Color("cfd2d9"), 7, 30, 0.3, Color("4a5a75"), 30.0)
	k.cyl(Vector3(0, 112, 0), Vector3(0, 140, 0), 0.7, 0.15, 5, Color("5c6570"))

func _ground_xf(s: float, d: float, look: float) -> Transform3D:
	var p := _ground(s, d)
	return Transform3D(Basis(Vector3.UP, t.yaw_at(look)), p)

## Tissu urbain : pâtés d'immeubles simples, à perte de vue.
func _city() -> void:
	var meshes := []
	for v in 4:
		var o := k
		var og := g
		k = MeshKit.new(0.03)
		g = MeshKit.new(0.0)
		var tall: float = [9.0, 14.0, 24.0, 44.0][v]
		k.box(Vector3(0, tall * 0.5 - 8.0, 0), Vector3(14, tall + 16.0, 12), Color.WHITE)
		k.box(Vector3(0, tall + 0.15, 0), Vector3(14.3, 0.3, 12.3), Color(1.0, 1.0, 1.0))
		for i in 4:
			var w := 14.0 if i % 2 == 0 else 12.0
			var z := (12.0 if i % 2 == 0 else 14.0) * 0.5 + 0.05
			k.xf = Transform3D(Basis(Vector3.UP, i * PI / 2), Vector3.ZERO)
			g.xf = k.xf
			_panes(Vector3(0, 1.0, z), w * 0.9, tall - 1.5, 5, int(tall / 3.4), 0.0, Color("67748c"))
		meshes.append(k.build())
		k = o
		g = og
	var xfs := [[], [], [], []]
	var cols := [[], [], [], []]
	var stadium := _stadium_at().origin
	for i in 1700:
		var s := rng.randf_range(585.0, t.length - 1.0)
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var p := t.center(s) + t.right(s) * side * rng.randf_range(34.0, 330.0)
		if not _clear(p, 21.0) or Vector2(p.x - stadium.x, p.z - stadium.z).length() < 215.0 or Vector2(p.x - _wheel_at().x, p.z - _wheel_at().z).length() < 105.0:
			continue
		if s > 1560.0 and s < 2240.0 and absf((p - t.center(1800.0)).dot(t.right(1700.0))) < 45.0:   # la vue sur le Stade reste dégagée
			continue
		var town := s < 960.0
		var v := rng.randi() % 4 if town else (0 if rng.randf() < 0.7 else 1)
		p.y = t.terrain_y(p.x, p.z)
		var b := Basis(Vector3.UP, t.yaw_at(s) + (PI / 2 if rng.randf() < 0.5 else 0.0)).scaled(Vector3(rng.randf_range(0.9, 1.6), rng.randf_range(0.8, 1.3), rng.randf_range(0.9, 1.3)))
		xfs[v].append(Transform3D(b, p))
		cols[v].append(PASTEL[rng.randi() % PASTEL.size()] if town else BRICKS[rng.randi() % BRICKS.size()].lerp(Color("c9b7ae"), 0.35))
	for v in 4:
		_scatter(meshes[v], xfs[v], cols[v], 0.0, false, MeshKit.DECOR)

# ------------------------------------------------------------ Vieux-Port

func _wheel_at() -> Vector3:
	var s := CourseMontreal.WHEEL_S
	return t.center(s) - t.right(s) * 43.5

func _old_port() -> void:
	var c := _wheel_at()
	var y := t.center_y(CourseMontreal.WHEEL_S) + 1.5
	_use(Transform3D(Basis(Vector3.UP, t.yaw_at(960.0)), Vector3(c.x, y, c.z)))
	k.cyl(Vector3(0, -16, 0), Vector3(0, 0, 0), 31.0, 29.5, 28, STONE.lightened(0.05))
	k.cyl(Vector3(0, 0, 0), Vector3(0, 0.12, 0), 29.5, 29.5, 28, SNOW)
	k.cyl(Vector3(0, 0.1, 9), Vector3(0, 0.2, 9), 12.5, 12.5, 24, Color("8ecbe6"))   # patinoire
	var cols := [Color("ffd23c"), Color("ff5a4a"), Color("5fd4ff"), Color("8be36b")]
	for i in 10:
		var a := TAU * i / 10.0
		var p := Vector3(cos(a), 0, sin(a)) * 26.5
		_lamp(p, 5.0)
		var b := TAU * (i + 1) / 10.0
		_string(p + Vector3.UP * 5.0, Vector3(cos(b), 0, sin(b)) * 26.5 + Vector3.UP * 5.0, 0.8, 8, cols)
	# tour de l'Horloge, du côté du fleuve
	var h := t.center(CourseMontreal.WHEEL_S) + t.right(CourseMontreal.WHEEL_S) * 44.0
	_use(Transform3D(Basis(Vector3.UP, t.yaw_at(970.0)), Vector3(h.x, y - 1.0, h.z)))
	var w := Color("efe9dc")
	k.box(Vector3(0, -8, 0), Vector3(22, 17, 22), STONE, Vector2.ONE, SNOW)
	k.box(Vector3(0, 14, 0), Vector3(8, 28, 8), w, Vector2(0.88, 0.88))
	k.box(Vector3(0, 29, 0), Vector3(9, 1.0, 9), TRIM, Vector2.ONE, SNOW)
	k.box(Vector3(0, 33, 0), Vector3(6.6, 7.5, 6.6), w)
	k.box(Vector3(0, 39, 0), Vector3(7.4, 4.5, 7.4), COPPER, Vector2(0.08, 0.08))
	for i in 4:
		_use(Transform3D(Basis(Vector3.UP, t.yaw_at(970.0) + i * PI / 2), Vector3(h.x, y - 1.0, h.z)))
		g.cyl(Vector3(0, 33.4, 3.3), Vector3(0, 33.4, 3.5), 2.3, 2.3, 16, Color("fff3d6"))
		k.box(Vector3(0, 34.2, 3.55), Vector3(0.22, 1.9, 0.1), Color("20242b"))
		k.box(Vector3(0.6, 33.4, 3.55), Vector3(1.4, 0.22, 0.1), Color("20242b"))
	_halo(Vector3(0, 33, 0), 8.0)
	# conteneurs et grues des quais
	for i in 14:
		var s := 1000.0 + i * 9.0
		var p := t.center(s) + t.right(s) * (t.half_width(s) + 24.0 + (i % 3) * 7.0)
		if Vector2(p.x - h.x, p.z - h.z).length() < 17.0:
			continue
		_use(Transform3D(Basis(Vector3.UP, t.yaw_at(s) + PI / 2), Vector3(p.x, t.terrain_y(p.x, p.z), p.z)))
		for j in 1 + i % 3:
			k.box(Vector3((j % 2) * 0.6, 1.5 + j * 2.8, 0), Vector3(11, 2.7, 3.2), [Color("c8322b"), Color("2468c9"), Color("2f7d4f"), Color("e08a2c")][(i + j) % 4], Vector2.ONE, SNOW)
	_banner(966.0, "VIEUX-PORT", Color("1f56b0"))

func _wheel() -> void:
	var c := _wheel_at()
	var w := Props.Wheel.new()
	var hub := 30.0
	w.position = Vector3(c.x, t.center_y(CourseMontreal.WHEEL_S) + 1.5 + hub, c.z)
	w.rotation.y = t.yaw_at(950.0) + 0.35
	root.add_child(w)
	var m := MeshKit.new(0.01)
	var l := MeshKit.new(0.0)
	var white := Color("f3f6fa")
	for z in [-1.4, 1.4]:
		var path := []
		for i in 41:
			path.append(Vector3(cos(TAU * i / 40.0) * w.r, sin(TAU * i / 40.0) * w.r, z))
		m.tube(path, 0.28, white, 5)
		var path2 := []
		for i in 31:
			path2.append(Vector3(cos(TAU * i / 30.0) * w.r * 0.86, sin(TAU * i / 30.0) * w.r * 0.86, z))
		m.tube(path2, 0.16, white, 4)
		for i in 20:
			var d := Vector3(cos(TAU * i / 20.0), sin(TAU * i / 20.0), 0)
			m.cyl(Vector3(0, 0, z * 0.6), d * w.r + Vector3(0, 0, z), 0.12, 0.10, 4, white)
			l.ball(d * w.r * 0.93 + Vector3(0, 0, z * 1.25), Vector3.ONE * 0.34, [Color("9fd8ff"), Color("ffffff"), Color("ff9ad0")][i % 3], 3, 6)
	m.cyl(Vector3(0, 0, -2.6), Vector3(0, 0, 2.6), 1.6, 1.6, 12, Color("c8d2de"))
	w.ring = Node3D.new()
	w.ring.add_child(m.node())
	w.ring.add_child(l.node(true, false))
	w.add_child(w.ring)
	var legs := MeshKit.new(0.01)
	for z in [-3.2, 3.2]:
		for x in [-13.0, 13.0]:
			legs.cyl(Vector3(x, -hub - 1.0, z * 2.0), Vector3(0, 0, z), 0.85, 0.55, 7, white)
	w.add_child(legs.node())
	var car := MeshKit.new(0.01)
	car.box(Vector3(0, 0, 0), Vector3(2.5, 2.2, 2.6), Color("7fb2dc"), Vector2(0.86, 0.86))
	car.box(Vector3(0, 1.25, 0), Vector3(2.4, 0.3, 2.4), white)
	car.box(Vector3(0, -1.1, 0), Vector3(2.6, 0.4, 2.7), white)
	car.cyl(Vector3(0, 1.3, 0), Vector3(0, 1.7, 0), 0.12, 0.12, 4, white)
	var xfs := []
	for i in w.n:
		xfs.append(Transform3D.IDENTITY)
	w.cars = Decor._multi(w, car.build(), xfs)
	w.cars.custom_aabb = AABB(Vector3(-30, -32, -4), Vector3(60, 64, 8))

# ------------------------------------------------------------ ruelles de Rosemont

func _alleys() -> void:
	for side in [-1.0, 1.0]:
		var s := CourseMontreal.LANE_WAY_A
		var i := 0
		while s < CourseMontreal.LANE_WAY_B - 4.0:
			var w := rng.randf_range(8.4, 10.6)
			var off := _edge(s, side) + 5.2
			var stretch := clampf(1.0 + t.curv_at(s) * (off + 4.0) * side, 0.5, 2.2)
			var m := s + w * 0.5 / stretch
			off = _edge(m, side) + 5.2
			_triplex(_facing(_at(m, side * (off + 5.0), maxf(0.0, _edge_y(m, side) - 1.2)), -side * PI / 2), w, i)
			s += (w + 0.12) / stretch
			i += 1
			if i % 12 == 0:
				_flush()
		_flush()
		var a := CourseMontreal.LANE_WAY_A + 4.0
		while a < CourseMontreal.LANE_WAY_B - 12.0:   # clôtures dépareillées, avec des trous
			var l := rng.randf_range(9.0, 20.0)
			var c: Color = [Color("a07d5c"), Color("8d7460"), Color("6e8f7c"), Color("b39a7c")][rng.randi() % 4]
			if t.bank_at(a + l * 0.5) * side < 0.45:
				_fence(a, minf(a + l, CourseMontreal.LANE_WAY_B - 10.0), side, 1.3, rng.randf_range(1.7, 2.3), c)
			a += l + rng.randf_range(1.0, 4.5)
	_flush()
	_banner(CourseMontreal.LANE_WAY_A - 8.0, "RUELLES DE ROSEMONT", Color("2f7d4f"), Color.WHITE, 7.8, 1.15)
	for z in [[1254.0, 1.0], [1346.0, 1.0], [1436.0, -1.0], [1530.0, 1.0]]:   # autos ensevelies, panier de basket
		_use(_at(z[0], z[1] * (_edge(z[0], z[1]) + 3.2), _edge_y(z[0], z[1]) + 0.3))
		var c: Color = [Color("c8322b"), Color("2468c9"), Color("8d939c"), Color("2f7d4f")][int(z[0]) % 4]
		k.box(Vector3(0, 0.75, 0), Vector3(1.9, 0.9, 4.4), c, Vector2(0.95, 0.96))
		k.box(Vector3(0, 1.45, 0.2), Vector3(1.7, 0.7, 2.4), Color("3d4c60"), Vector2(0.82, 0.7), SNOW)
		k.box(Vector3(0, 1.95, 0.2), Vector3(1.6, 0.35, 1.9), SNOW, Vector2(0.8, 0.8))
		k.box(Vector3(0, 1.3, -1.6), Vector3(1.8, 0.25, 1.1), SNOW, Vector2(0.9, 0.9))

## Triplex vu de la ruelle : brique, galeries de bois, escalier en colimaçon, hangar.
func _triplex(xf: Transform3D, w: float, n: int) -> void:
	_use(xf)
	var brick: Color = BRICKS[rng.randi() % BRICKS.size()]
	var paint: Color = [Color("2f6b52"), Color("26282e"), Color("e9ecef"), Color("7a2f2a"), Color("2b5c8a")][rng.randi() % 5]
	var floors := 3 if rng.randf() < 0.6 else 2
	var fh := 3.5
	var h := floors * fh + 1.0
	var z := 5.0
	k.box(Vector3(0, h * 0.5 - 6.0, 0), Vector3(w, h + 12.0, 10.0), brick, Vector2.ONE, SNOW)
	k.box(Vector3(0, h + 0.2, z - 0.1), Vector3(w, 0.55, 0.6), brick.darkened(0.25), Vector2.ONE, SNOW)
	if rng.randf() < 0.5:
		k.box(Vector3(w * 0.3, h + 0.9, -1.0), Vector3(0.9, 2.2, 0.9), brick.darkened(0.2), Vector2.ONE, SNOW)
	for f in floors:
		var y := f * fh
		for x in [-0.30, 0.02, 0.34]:
			var door: bool = x == 0.02
			var c := Vector3(x * w, y + (1.5 if door else 1.95), z + 0.04)
			k.box(c, Vector3(1.25, 2.5 if door else 1.75, 0.12), Color("ece7dc"))
			var sz := Vector3(0.95, 2.2 if door else 1.4, 0.12)
			if rng.randf() < 0.45:
				g.box(c + Vector3(0, 0, 0.05), sz, LIT.lerp(Color("ff9a4a"), rng.randf() * 0.4))
			else:
				k.box(c + Vector3(0, 0, 0.05), sz, paint if door else Color("46566e"))
		if f == 0:
			continue
		# galerie : plancher enneigé, garde-corps, poteaux
		k.box(Vector3(0, y + 0.05, z + 1.0), Vector3(w * 0.96, 0.2, 2.0), Color("8a6a4c"), Vector2.ONE, SNOW)
		k.box(Vector3(0, y + 1.05, z + 1.95), Vector3(w * 0.96, 0.10, 0.12), paint, Vector2.ONE, SNOW)
		for i in 9:
			k.box(Vector3((i - 4) * w * 0.117, y + 0.6, z + 1.95), Vector3(0.07, 0.9, 0.07), paint)
	for x in [-0.46, 0.46]:
		k.box(Vector3(x * w, h * 0.5 - 1.0, z + 1.9), Vector3(0.18, h + 0.6, 0.18), paint)
	k.box(Vector3(0, h - 0.5, z + 1.0), Vector3(w * 0.98, 0.18, 2.2), paint, Vector2.ONE, SNOW)
	if n % 3 == 0:   # escalier en colimaçon
		var c := Vector3(w * 0.28 * (1.0 if n % 2 == 0 else -1.0), 0, z + 2.6)
		var top := (floors - 1) * fh
		k.cyl(c, c + Vector3.UP * (top + 1.1), 0.09, 0.09, 5, paint)
		var steps := int(top / 0.32)
		var rail := []
		for i in steps:
			var a := i * 0.42
			var d := Vector3(cos(a), 0, sin(a))
			var y := (i + 1) * top / steps
			var o := k.xf
			k.xf = o * Transform3D(Basis(Vector3.UP, -a), c + Vector3.UP * y)
			k.box(Vector3(0.55, 0, 0), Vector3(1.0, 0.07, 0.42), paint, Vector2.ONE, SNOW)
			k.xf = o
			if i % 2 == 0:
				rail.append(c + d * 1.05 + Vector3.UP * (y + 0.95))
		k.tube(rail, 0.05, paint, 3)
	elif n % 3 == 1:   # hangar de tôle
		var hc: Color = [Color("8d939c"), Color("6e8f7c"), Color("a08a78")][n % 3]
		k.box(Vector3(w * 0.22, 1.3, z + 1.7), Vector3(w * 0.42, 4.2, 2.6), hc, Vector2.ONE, SNOW)
		k.box(Vector3(w * 0.22, 3.5, z + 1.7), Vector3(w * 0.42 + 0.4, 0.4, 3.0), SNOW)

## Poteaux de bois et fouillis de fils au-dessus de la ruelle.
func _wires() -> void:
	var prev := {}
	var i := 0
	var s := CourseMontreal.LANE_WAY_A + 2.0
	while s < CourseMontreal.LANE_WAY_B:
		var side := 1.0 if i % 2 == 0 else -1.0
		if t.bank_at(s) * side > 0.4:
			side = -side
		var y := _edge_y(s, side)
		_use(_at(s, side * (_edge(s, side) + 1.9), y))
		k.cyl(Vector3(0, -2, 0), Vector3(0, 9.6, 0), 0.22, 0.15, 6, Color("7a5a42"))
		k.box(Vector3(0, 8.7, 0), Vector3(2.6, 0.18, 0.18), Color("6b4a34"), Vector2.ONE, SNOW)
		k.box(Vector3(0, 7.6, 0), Vector3(1.8, 0.16, 0.16), Color("6b4a34"), Vector2.ONE, SNOW)
		if i % 3 == 1:
			k.cyl(Vector3(0.45, 6.4, 0), Vector3(0.45, 7.4, 0), 0.32, 0.32, 8, Color("8d939c"))
		var here := []
		for q in [Vector3(-1.2, 8.8, 0), Vector3(0, 9.4, 0), Vector3(1.2, 8.8, 0), Vector3(-0.8, 7.7, 0), Vector3(0.8, 7.7, 0)]:
			here.append(k.xf * q)
		var home := k.xf.basis.x * -side
		_use(Transform3D.IDENTITY)
		if prev.has(0):
			for j in here.size():
				_wire(prev[0][j], here[j], 0.7 + 0.2 * (j % 3))
		for j in 4:   # branchements vers les galeries d'en face et du même côté
			var w: float = _edge(s, -side) + _edge(s, side) + 7.0
			_wire(here[j], here[j] + home * (w if j < 3 else -3.4) + t.forward(s) * rng.randf_range(-9.0, 9.0) + Vector3.UP * rng.randf_range(-1.2, 0.8), 0.6, 0.03, 4)
		prev[0] = here
		i += 1
		s += 17.0

# ------------------------------------------------------------ faux plat et Stade

## Rue Masson : le faux plat où tout le monde repart à pied.
func _masson() -> void:
	_banner(CourseMontreal.PUSH_A + 4.0, "FAUX PLAT  •  POUSSE !", Color("ff7a1f"), Color.WHITE, 7.8, 1.35)
	for side in [-1.0, 1.0]:
		_row(1572.0, 1672.0, side, false, 7.0)
	var cols := [Color("ffd23c"), Color("ffb347"), Color("fff0c0")]
	for i in 5:
		var s := 1604.0 + i * 15.0
		_use(Transform3D.IDENTITY)
		_string(t.center(s) - t.right(s) * (_edge(s, -1.0) + 6.6) + Vector3.UP * 10.0, t.center(s) + t.right(s) * (_edge(s, 1.0) + 6.6) + Vector3.UP * 10.0, 1.2, 16, cols)
	for i in 8:
		for side in [-1.0, 1.0]:
			_use(_at(1580.0 + i * 13.0, side * (_edge(1580.0 + i * 13.0, side) + 5.0), 1.0))
			if i % 2 == 0:
				_lamp(Vector3.ZERO)
			else:
				_fir(Vector3.ZERO, 0.6)

func _stadium_at() -> Transform3D:
	var e := t.length - 1.0
	var p := t.center(e) + t.forward(e) * 150.0
	return Transform3D(Basis(Vector3.UP, t.yaw_at(e)).scaled(Vector3.ONE * 1.45), p)

## Stade olympique : vasque nervurée, toit bombé et mât incliné retenu par ses câbles.
func _stadium() -> void:
	_use(_stadium_at())
	var c := Color("a59e94")
	var rx := 96.0
	var rz := 72.0
	var n := 34
	k.cyl(Vector3(0, -30, 0), Vector3(0, -0.5, 0), 118, 104, 26, Color("aebcd6"))
	var P := func(i: float, f: float, y: float) -> Vector3:
		var a := TAU * i / n
		return Vector3(cos(a) * rx * f, y, sin(a) * rz * f)
	for i in n:
		var mid: Vector3 = P.call(i + 0.5, 0.5, 6.0)
		var glass := Color("55708f") if i % 2 == 0 else Color("6d89a8")
		k.quad(P.call(i, 0.88, -1), P.call(i + 1, 0.88, -1), P.call(i + 1, 0.97, 13), P.call(i, 0.97, 13), glass, mid)
		k.quad(P.call(i, 1.06, 13), P.call(i + 1, 1.06, 13), P.call(i + 1, 1.03, 19), P.call(i, 1.03, 19), c, mid)
		k.quad(P.call(i, 0.97, 13), P.call(i + 1, 0.97, 13), P.call(i + 1, 1.06, 13), P.call(i, 1.06, 13), c.darkened(0.3), Vector3(mid.x, 30, mid.z))
		k.quad(P.call(i, 1.03, 19), P.call(i + 1, 1.03, 19), P.call(i + 1, 0.80, 27), P.call(i, 0.80, 27), c.lightened(0.12), Vector3(0, -40, 0))
		k.quad(P.call(i, 0.80, 27), P.call(i + 1, 0.80, 27), P.call(i + 1, 0.46, 33), P.call(i, 0.46, 33), Color("c9d2e0") if i % 2 == 0 else Color("a7b2c6"), Vector3(0, -40, 0))
		k.tri(P.call(i, 0.46, 33), P.call(i + 1, 0.46, 33), Vector3(0, 35.5, 0), SNOW, Vector3(0, -40, 0))
		# console de béton entre deux travées
		var a: Vector3 = P.call(i, 1.12, -1)
		var b: Vector3 = P.call(i, 1.09, 14)
		var d: Vector3 = P.call(i, 0.82, 27.6)
		k.tube([a, b, d], 1.15, c.darkened(0.06), 5)
		if i % 2 == 0:
			g.box(P.call(i + 0.5, 0.955, 5.0), Vector3(3.0, 5.0, 3.0), LIT)
	# le mât : large pied, courbe qui surplombe le toit
	var pts := [Vector3(118, -3, -24), Vector3(104, 24, -24), Vector3(84, 58, -23), Vector3(64, 90, -22), Vector3(48, 116, -21)]
	k.loft(pts, [Vector2(20, 26), Vector2(15.5, 20), Vector2(11.5, 14), Vector2(8.6, 10.5), Vector2(7.6, 10)], 8, c.lightened(0.10), Vector3(0, 0, 1), 0.7)
	for i in 3:   # lames de verre bleu
		var a: Vector3 = pts[i + 1]
		var b: Vector3 = pts[i + 2]
		for z in [-5.0, 0.0, 5.0]:
			var w: float = [18.4, 12.6, 9.4][i]
			k.cyl(a.lerp(b, 0.1) + Vector3(-1.0, 0, z * w * 0.09 + w), a.lerp(b, 0.92) + Vector3(-1.0, 0, z * w * 0.075 + w * 0.80), 1.5, 1.2, 5, Color("3e618c"))
	k.box(Vector3(44, 119, -21), Vector3(20, 6, 20), c.lightened(0.15), Vector2(0.9, 0.9), SNOW)
	for x in [-6.0, 0.0, 6.0]:
		g.box(Vector3(44 + x, 119, -10.9), Vector3(4.4, 3.0, 0.4), LIT)
	k.cyl(Vector3(44, 122, -21), Vector3(44, 134, -21), 0.4, 0.15, 5, Color("e5322d"))
	for i in 13:   # câbles
		var a := lerpf(-2.5, 0.8, i / 12.0)
		k.tube([Vector3(46, 116, -18), Vector3(cos(a) * rx * 0.44, 33.4, -sin(a) * rz * 0.44)], 0.22, Color("eef2f6"), 3)
	_halo(Vector3(44, 119, -9), 12.0)
	for x in [-1.0, 1.0]:   # drapeaux de l'esplanade
		for i in 5:
			_flag(Vector3(x * (22.0 + i * 9.0), 0, 88.0), 9.0, "quebec" if i % 2 == 0 else "canada", 1.5)
