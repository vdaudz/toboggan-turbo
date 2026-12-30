class_name Tremblant
extends Scenery
## Tremblant : sommet venteux aux arbres givrés, forêt, snowpark, puis le village coloré
## au bord du lac gelé.

const WALLS := [Color("e8c06a"), Color("f0ead9"), Color("c25a3c"), Color("dfb05a"), Color("8f2f34"), Color("d9e2dc"), Color("e2a07a"), Color("6f9fa8")]
const ROOFS := [Color("c8322b"), Color("2f7d57"), Color("2f6d9a"), Color("b5423a"), Color("3d8f86")]
const SHOPS := ["CHOCOLAT CHAUD", "CRÊPES", "MAGASIN", "QUEUE DE CASTOR", "SKIS", "BISTRO", "FONDUE", "MITAINES", "CAFÉ"]

func build() -> void:
	Decor.sky(root, {zenith = Color("6f9ed0"), mid = Color("a9c6e2"), low = Color("dfe8f1"), below = Color("c3d2e2"), cloud_a = Vector3(0.80, 0.86, 0.93), cloud_b = Vector3(0.98, 0.98, 1.0), cloud = 0.95,
		glow = Vector3(0.9, 0.86, 0.75), ambient = Color("b8cfee"), ambient_e = 0.64, fog = Color("c9d8e7"), fog_d = 0.00055, sun_rot = Vector3(-38, -60, 0), sun = Color("fff1dc"), sun_e = 0.54})
	var y := t.cy[t.length - 1] - 7.0
	_plain(y, Color("a9bcd6"))
	_laurentians(y)
	Decor.finish_arch(root, t, Color("c8322b"))
	_parts([_summit, _lifts, _park, _village, _street, _square])
	_roofs()
	_forest()
	_lit_firs()
	_halos()
	_skiers(180.0, 1270.0, 10)
	Decor.crowd(root, t, folk, [[8, 58, 46], [170, 280, 20], [430, 536, 24], [1172, 1280, 30], [1286, 1440, 90], [1440, 1640, 90], [1680, 1788, 30], [2000, 2120, 80], [2120, 2235, 80], [2325, 2470, 130]])
	Decor.chevrons(root, t, [[170, 280, -1.0], [428, 536, 1.0], [1172, 1278, -1.0], [1680, 1788, 1.0]])

## Vieilles montagnes arrondies et boisées, avec leurs pistes de ski.
func _laurentians(y: float) -> void:
	var f := t.forward(1860.0)
	var mid := Vector3(t.bounds.get_center().x, y, t.bounds.get_center().y)
	var h := MeshKit.new(0.02)
	for i in 54:
		var a := TAU * (i + rng.randf() * 0.4) / 54.0
		var d := Vector3(cos(a), 0, sin(a))
		var up := smoothstep(0.2, -0.6, d.dot(f))
		var wide := rng.randf_range(280, 480)
		var r := lerpf(rng.randf_range(1900.0, 2700.0), rng.randf_range(1450.0, 1900.0), up)
		h.ball(mid + d * r, Vector3(wide, lerpf(rng.randf_range(90.0, 210.0), rng.randf_range(300.0, 520.0), up), wide), Color("48607c").lerp(Color("6a82a0"), rng.randf()), 8, 14)
	root.add_child(h.node(false, false))

func _summit() -> void:
	_use(_at(0.0))
	k.box(Vector3(0, -7.5, 13), Vector3(60, 15, 34), SNOW)
	k.box(Vector3(0, 2.6, 3.0), Vector3(21, 5.2, 0.9), SledModels.WOOD.darkened(0.2))
	k.box(Vector3(0, 5.4, 3.0), Vector3(21.6, 0.4, 1.5), SNOW)
	for x in [-11.2, 11.2]:
		k.box(Vector3(x, 1.5, -1.0), Vector3(0.9, 15, 0.9), SledModels.WOOD.darkened(0.2))
	k.box(Vector3(0, 9.0, -1.0), Vector3(23.6, 2.6, 0.6), Color("8f2f34"), Vector2.ONE, SNOW)
	Decor._label(root, k.xf * Transform3D(Basis(), Vector3(0, 9.0, -0.65)), "SOMMET  •  875 M", 1.7, Color.WHITE)
	# Grand Manitou : chalet de pierre, et la tour météo couverte de givre
	_roofed(Vector3(0, 0, 21), Vector3(32, 7, 11), 5.0, STONE, Color("2f7d57"), Vector2(0.9, 0.05))
	for i in 6:
		g.box(Vector3((i - 2.5) * 4.8, 3.4, 15.4), Vector3(3.2, 3.4, 0.2), LIT)
	var p := Vector3(-24, 0, 14)
	for x in [-1.6, 1.6]:
		for z in [-1.6, 1.6]:
			k.cyl(p + Vector3(x, -1, z), p + Vector3(x * 0.3, 24, z * 0.3), 0.3, 0.2, 4, Color("e4edf5"))
	for i in 5:
		k.box(p + Vector3(0, 3.0 + i * 4.4, 0), Vector3(3.0 - i * 0.45, 0.25, 3.0 - i * 0.45), Color("e4edf5"))
	k.ball(p + Vector3(0, 25.5, 0), Vector3.ONE * 2.0, Color("f1f6fb"), 5, 9)
	_flag(Vector3(20, 0, 2), 9.0, "quebec", 1.4)
	_flag(Vector3(25, 0, 2), 9.0, "canada", 1.4)

func _forest() -> void:
	var out := [[_at(0.0).origin, 32.0]]
	for s in range(int(CourseTremblant.VILLAGE_A) - 10, t.length, 24):
		out.append([t.center(s), 78.0])
	# sommet : arbres « fantômes », petits et tout blancs de givre
	var ghosts := [[], []]
	var r2 := RandomNumberGenerator.new()
	r2.seed = 9
	for i in 1500:
		var s := r2.randf_range(4.0, CourseTremblant.ALPINE_B + 50.0)
		var p := t.center(s) + t.right(s) * (1.0 if r2.randf() < 0.5 else -1.0) * (t.half_width(s) + 7.0 + pow(r2.randf(), 1.5) * 80.0)
		if r2.randf() < 0.45 * smoothstep(150.0, 0.0, s) or not _clear(p, 3.0) or Decor._inside(p, out):
			continue
		p.y = t.terrain_y(p.x, p.z) - 0.4
		var sc := r2.randf_range(0.5, 1.15) * lerpf(0.75, 1.2, s / 450.0)
		ghosts[i % 2].append(Transform3D(Basis(Vector3.UP, r2.randf() * TAU).scaled(Vector3(sc, sc * r2.randf_range(0.9, 1.4), sc)), p))
	for i in 2:
		_scatter(_ghost(i), ghosts[i], [], 300.0)
	Decor.forest(root, t, {n = 2250, rocks = 200, seed = 31, snowy = 0.8, size = 1.1, out = out, ok = func(s: float, _side: float, _far: float, _p: Vector3) -> bool: return s > 330.0 + rng.randf() * 130.0})
	var trees := [[], []]
	for i in 650:
		var s := rng.randf_range(540.0, 1980.0)
		var p := t.center(s) + t.right(s) * (1.0 if rng.randf() < 0.5 else -1.0) * (t.half_width(s) + rng.randf_range(9.0, 60.0))
		if not _clear(p, 5.0):
			continue
		p.y = t.terrain_y(p.x, p.z) - 0.3
		trees[i % 2].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(1.0, 1.9)), p))
	for i in 2:
		_scatter(bare_tree(i + 8, Color("8a7568")), trees[i], [], 210.0)

## Conifère enseveli sous le givre : une silhouette boursouflée.
static func _ghost(sd: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = sd + 4
	var m := MeshKit.new(0.05)
	for i in 5:
		var q := i / 4.0
		var w := lerpf(1.9, 0.5, q)
		m.ball(Vector3(r.randf_range(-0.3, 0.3), 0.8 + i * 1.35, r.randf_range(-0.3, 0.3)), Vector3(w, 1.15, w * r.randf_range(0.8, 1.1)), Color("e6eef7") if i % 2 == 0 else Color("d3e0ee"), 3, 6)
	m.cyl(Vector3(0, 6.0, 0), Vector3(r.randf_range(0.2, 0.7), 8.0, 0), 0.4, 0.05, 5, Color("eef4fa"))
	return m.build()

func _lifts() -> void:
	_lift(_ground(40.0, -34.0), _ground(290.0, 42.0), cabin(Color("c8322b"), 1.1), 6, 13.0, 70.0, 3.4, Color("3f5f57"))
	_lift(_ground(300.0, 40.0), _ground(1140.0, 40.0), cabin(Color("c8322b"), 1.1), 9, 13.0, 80.0, 3.4, Color("3f5f57"))
	_lift(_ground(1292.0, 36.0), _ground(1670.0, 38.0), chair(Color("d8262e")), 18, 10.0, 62.0, 2.6, Color("2b3f3a"), 3.0)

# ------------------------------------------------------------ snowpark

func _park() -> void:
	_banner(CourseTremblant.PARK_A + 6.0, "SNOWPARK", Color("d8262e"), Color.WHITE, 8.4, 2.0)
	var reds := [Color("d8262e"), Color("b51d26")]
	for q in t.course.kickers:   # panneaux rouges et fanions sur les côtés des modules
		if q[0] < CourseTremblant.PARK_A or q[0] > CourseTremblant.PARK_B:
			continue
		if t.genre(q) == "box":
			continue
		for x in [q[3] - 0.5, q[4] + 0.5]:
			if absf(x) > t.half_width(q[1]) - 0.8:
				continue
			_use(Transform3D(Basis(Vector3.UP, t.yaw_at(q[1])), t.point(q[1] + 0.6, x)))
			k.cyl(Vector3.ZERO, Vector3(0, q[2] + 2.6, 0), 0.07, 0.05, 5, Color("e8e8ea"))
			k.box(Vector3(0, q[2] + 1.8, 0.7), Vector3(0.06, 1.3, 1.4), Color("ff7a1f"))
	for i in 11:   # palissades de commanditaires
		for side in [-1.0, 1.0]:
			var s := CourseTremblant.PARK_A + 18.0 + i * 33.0
			_use(_at(s, side * (_edge(s, side) + 3.6), _edge_y(s, side) + 0.6))
			if i % 2 == 0:
				k.box(Vector3(0, 1.0, 0), Vector3(0.25, 2.4, 12.0), reds[i % 4 / 2], Vector2.ONE, SNOW)
				var text: String = ["TREMBLANT", "TOBOGGAN TURBO", "BIG AIR"][(i / 2 + (0 if side > 0 else 1)) % 3]
				Decor._label(root, k.xf * Transform3D(Basis(Vector3.UP, -side * PI / 2), Vector3(-side * 0.16, 1.0, 0)), text, 1.1, Color.WHITE)
			else:
				_flag(Vector3(0, -1, 0), 7.0, "quebec" if i % 4 == 1 else "canada", 1.1)
	for z in [[1370.0, 1.0], [1465.0, -1.0], [1570.0, 1.0]]:   # canons à neige
		_use(_facing(_at(z[0], z[1] * (_edge(z[0], z[1]) + 6.4), _edge_y(z[0], z[1])), z[1] * 0.7))
		k.cyl(Vector3(0, -3, 0), Vector3(0, 4.0, 0), 0.3, 0.22, 7, Color("ffd23c"))
		k.cyl(Vector3(0, 4.2, 1.1), Vector3(0, 4.9, -1.2), 1.0, 0.85, 12, Color("ffb800"))
		k.cyl(Vector3(0, 4.9, -1.2), Vector3(0, 4.95, -1.35), 0.75, 0.7, 12, Color("26282e"))
		var p := Fx.powder_trail()
		p.amount = 40
		p.lifetime = 2.4
		p.spread = 9
		p.direction = Vector3(0, 0.35, -1)
		p.initial_velocity_min = 10.0
		p.initial_velocity_max = 15.0
		p.gravity = Vector3(0, -5.0, 0)
		p.scale_amount_min = 1.5
		p.scale_amount_max = 4.0
		p.local_coords = true
		p.emitting = true
		p.visibility_range_end = 220.0
		p.transform = k.xf * Transform3D(Basis(), Vector3(0, 5.0, -1.5))
		root.add_child(p)
	# demi-lune géante au-dessus de la sortie du parc
	_banner(1674.0, "BRAVO !", Color("26282e"), Color("ffd23c"), 8.0, 1.8)

# ------------------------------------------------------------ village

## Maison de ville : murs vifs, balcons, lucarnes, toit très pentu sous la neige, boutique.
func _inn(xf: Transform3D, w: float, n: int) -> void:
	_use(xf)
	var wall: Color = WALLS[n % WALLS.size()]
	var roof: Color = ROOFS[(n * 3 + n / 5) % ROOFS.size()]
	var trim := Color("f6f2e8") if n % 3 != 1 else Color("26463d")
	var floors := 3 + (n * 7 % 3) % 2
	var fh := 3.3
	var h := 4.2 + floors * fh
	var z := 5.5
	k.box(Vector3(0, h * 0.5 - 6.0, 0), Vector3(w, h + 12.0, 11.0), wall)
	# rez-de-chaussée : vitrine, auvent, enseigne
	k.box(Vector3(0, 1.9, z + 0.05), Vector3(w * 0.96, 3.9, 0.3), trim)
	for x in [-0.28, 0.28]:
		g.box(Vector3(x * w, 1.9, z + 0.24), Vector3(w * 0.34, 2.5, 0.1), LIT)
	k.box(Vector3(0, 1.6, z + 0.24), Vector3(1.3, 3.0, 0.1), roof.darkened(0.2))
	k.quad(Vector3(-w * 0.47, 4.4, z + 0.2), Vector3(w * 0.47, 4.4, z + 0.2), Vector3(w * 0.47, 3.6, z + 1.8), Vector3(-w * 0.47, 3.6, z + 1.8), roof, Vector3(0, 0, z))
	k.box(Vector3(0, 4.45, z + 0.7), Vector3(w * 0.94, 0.2, 1.2), SNOW)
	if n % 2 == 0:
		k.box(Vector3(0, 5.15, z + 0.25), Vector3(w * 0.72, 1.0, 0.2), roof.darkened(0.45))
		Decor._label(root, k.xf * Transform3D(Basis(), Vector3(0, 5.15, z + 0.38)), SHOPS[n / 2 % SHOPS.size()], 0.62, Color("ffe6b0"))
	for f in floors:
		var y := 4.6 + f * fh
		for x in [-0.31, 0.0, 0.31]:
			var c := Vector3(x * w, y + 1.7, z + 0.05)
			k.box(c, Vector3(1.6, 2.2, 0.16), trim)
			if rng.randf() < 0.45:
				g.box(c + Vector3(0, 0, 0.07), Vector3(1.15, 1.75, 0.12), LIT)
			else:
				k.box(c + Vector3(0, 0, 0.07), Vector3(1.15, 1.75, 0.12), Color("4b637d"))
			k.box(c + Vector3(0, 0, 0.12), Vector3(0.1, 1.75, 0.12), trim)
		if (n + f) % 2 == 0:   # balcon de fer
			k.box(Vector3(0, y + 0.35, z + 0.8), Vector3(w * 0.62, 0.18, 1.5), trim, Vector2.ONE, SNOW)
			for i in 9:
				k.box(Vector3((i - 4) * w * 0.075, y + 0.95, z + 1.5), Vector3(0.06, 1.1, 0.06), Color("26282e"))
			k.box(Vector3(0, y + 1.5, z + 1.5), Vector3(w * 0.62, 0.09, 0.09), Color("26282e"), Vector2.ONE, SNOW)
	# toit : bas de versant coloré, neige au-dessus, lucarnes
	k.box(Vector3(0, h + 0.15, 0), Vector3(w + 0.3, 0.4, 12.0), trim)
	k.box(Vector3(0, h + 1.2, 0), Vector3(w, 1.9, 11.6), roof, Vector2(1.0, 0.76))
	k.box(Vector3(0, h + 4.1, 0), Vector3(w, 4.0, 9.0), SNOW, Vector2(1.0, 0.12))
	for x in ([-0.26, 0.26] if w > 10.0 else [0.0]):
		var c := Vector3(x * w, h + 2.0, z - 1.5)
		k.box(c, Vector3(1.9, 2.4, 2.4), wall.lightened(0.15))
		k.box(c + Vector3(0, 1.9, 0), Vector3(2.4, 1.5, 2.9), roof, Vector2(0.05, 1.0))
		k.box(c + Vector3(0, 2.15, -0.15), Vector3(2.0, 1.3, 2.7), SNOW, Vector2(0.05, 1.0))
		g.box(c + Vector3(0, 0, 1.24), Vector3(1.0, 1.4, 0.1), LIT if rng.randf() < 0.7 else Color("ffb870"))
	if n % 3 == 0:   # cheminée ou clocheton
		k.box(Vector3(w * 0.3, h + 5.5, -1.5), Vector3(1.3, 4.5, 1.3), STONE, Vector2.ONE, SNOW)
	elif n % 5 == 1:
		k.box(Vector3(0, h + 7.0, 0), Vector3(2.6, 2.6, 2.6), wall)
		k.box(Vector3(0, h + 10.0, 0), Vector3(3.2, 3.6, 3.2), roof, Vector2(0.03, 0.03))

func _village() -> void:
	for side in [-1.0, 1.0]:
		var s := CourseTremblant.VILLAGE_A + 14.0
		var i := 0 if side < 0.0 else 4
		while s < 2390.0:
			var w := rng.randf_range(9.5, 13.5)
			var off := _edge(s, side) + 6.0
			var stretch := clampf(1.0 + t.curv_at(s) * (off + 5.0) * side, 0.5, 2.0)
			var m := s + w * 0.5 / stretch
			off = _edge(m, side) + 6.0
			var gap: bool = (m > 2230.0 and m < 2252.0) or (side > 0.0 and m > 2316.0 and m < 2360.0)
			if not gap:
				_inn(_facing(_at(m, side * (off + 5.5), maxf(0.0, _edge_y(m, side) - 1.4)), -side * PI / 2), w, i)
			s += (w + 0.1) / stretch
			i += 1
			if i % 8 == 0:
				_flush()
		_flush()

## La rue piétonne : guirlandes, la fameuse tuque géante, lampadaires, sapins.
func _street() -> void:
	_banner(CourseTremblant.VILLAGE_A + 8.0, "VILLAGE", Color("2f7d57"), Color.WHITE, 8.0, 1.8)
	var i := 0
	for s in [2024.0, 2052.0, 2082.0, 2108.0, 2140.0, 2170.0, 2198.0, 2224.0, 2290.0, 2318.0]:
		var l := t.center(s) - t.right(s) * (_edge(s, -1.0) + 5.8) + Vector3.UP * 11.0
		var r := t.center(s) + t.right(s) * (_edge(s, 1.0) + 5.8) + Vector3.UP * 11.0
		_use(Transform3D.IDENTITY)
		var path := []
		for j in 13:
			var u := j / 12.0
			path.append(l.lerp(r, u) - Vector3.UP * 6.4 * u * (1.0 - u))
		k.tube(path, 0.32, Color("2c6b45"), 5)
		for j in range(1, 12):
			g.ball(path[j] + Vector3(0, -0.35, 0), Vector3.ONE * 0.2, [Color("ffd98a"), Color("ff5a4a"), Color("fff2d0")][j % 3], 3, 6)
			if j % 3 == 0:
				k.ball(path[j] + Vector3(0, 0.25, 0), Vector3(0.6, 0.16, 0.45), SNOW, 3, 6)
		if i % 3 == 0:   # tuque tricotée
			_use(_at(s, 0.0, 7.2))
			var red := Color("c8322b")
			k.cyl(Vector3(0, -0.9, 0), Vector3(0, 0.0, 0), 1.55, 1.55, 14, red)
			k.cyl(Vector3(0, 0.0, 0), Vector3(0, 0.55, 0), 1.45, 1.40, 14, Color("f6f2e8"))
			k.cyl(Vector3(0, 0.55, 0), Vector3(0, 1.0, 0), 1.40, 1.25, 14, Color("2c6b45"))
			k.cyl(Vector3(0, 1.0, 0), Vector3(0, 1.7, 0), 1.25, 0.75, 14, Color("f6f2e8"))
			k.cyl(Vector3(0, 1.7, 0), Vector3(0, 2.1, 0), 0.75, 0.2, 14, red)
			k.ball(Vector3(0, 2.45, 0), Vector3.ONE * 0.55, red, 5, 9)
		elif i % 3 == 1:   # flocon
			_use(_at(s, 0.0, 8.3))
			for a in 3:
				var d := Vector3(cos(a * PI / 3), sin(a * PI / 3), 0) * 1.4
				g.cyl(-d, d, 0.11, 0.11, 4, Color("e9f6ff"))
			_halo(Vector3.ZERO, 3.0, Color("bfe4ff"))
		i += 1
	var s := CourseTremblant.VILLAGE_A + 22.0
	var j := 0
	while s < 2390.0:
		for side in [-1.0, 1.0]:
			_use(_at(s, side * (_edge(s, side) + 3.9), _edge_y(s, side) + 0.5))
			if (j + int(side)) % 4 == 0:
				_lamp(Vector3.ZERO)
			elif (j + int(side)) % 4 == 2:
				_fir(Vector3.ZERO, 0.55)
		s += 13.0
		j += 1

## Place Saint-Bernard : tour de l'horloge, pavillon rond, chapelle au clocher blanc.
func _square() -> void:
	var p := t.center(2338.0) + t.right(2338.0) * 31.0
	_use(Transform3D(Basis(Vector3.UP, t.yaw_at(2338.0)), p))
	k.cyl(Vector3(0, -10, 0), Vector3(0, 6, 0), 9.5, 9.5, 10, WALLS[0])
	for i in 10:
		var a := TAU * (i + 0.5) / 10.0
		k.xf = Transform3D(Basis(Vector3.UP, t.yaw_at(2338.0) + a), p)
		g.xf = k.xf
		g.box(Vector3(0, 2.4, 9.1), Vector3(3.6, 3.2, 0.2), LIT)
	_use(Transform3D(Basis(Vector3.UP, t.yaw_at(2338.0)), p))
	k.cyl(Vector3(0, 6, 0), Vector3(0, 7.6, 0), 11.4, 9.0, 10, Color("4d5560"))
	k.cyl(Vector3(0, 7.6, 0), Vector3(0, 12.0, 0), 9.2, 3.0, 10, SNOW)
	k.cyl(Vector3(0, 12, 0), Vector3(0, 14, 0), 2.6, 2.6, 10, WALLS[0])
	k.cyl(Vector3(0, 14, 0), Vector3(0, 19, 0), 3.4, 0.05, 10, Color("4d5560"))
	# tour de l'horloge, au fond, dans l'axe de l'arrivée
	var e := t.length - 1.0
	_use(Transform3D(Basis(Vector3.UP, t.yaw_at(e)), t.center(e) + t.forward(e) * 34.0))
	var red := Color("a83a30")
	k.box(Vector3(0, -8, 0), Vector3(46, 15.6, 40), SNOW)
	k.box(Vector3(0, 11, 0), Vector3(7.5, 23, 7.5), red, Vector2(0.92, 0.92))
	k.box(Vector3(0, 23, 0), Vector3(8.6, 0.9, 8.6), Color("f6f2e8"), Vector2.ONE, SNOW)
	k.box(Vector3(0, 27.4, 0), Vector3(6.4, 8.0, 6.4), Color("f6f2e8"))
	k.box(Vector3(0, 32.0, 0), Vector3(8.0, 1.2, 8.0), red, Vector2.ONE, SNOW)
	k.box(Vector3(0, 38.4, 0), Vector3(6.6, 11.8, 6.6), red, Vector2(0.03, 0.03))
	k.cyl(Vector3(0, 43, 0), Vector3(0, 47, 0), 0.12, 0.06, 5, Color("e8c55a"))
	g.cyl(Vector3(0, 27.6, 3.22), Vector3(0, 27.6, 3.4), 2.4, 2.4, 18, Color("fff3d6"))
	k.box(Vector3(0, 28.4, 3.46), Vector3(0.24, 1.9, 0.1), Color("20242b"))
	k.box(Vector3(-0.6, 27.6, 3.46), Vector3(1.4, 0.24, 0.1), Color("20242b"))
	_halo(Vector3(0, 27.6, 5), 9.0)
	for x in [-1.0, 1.0]:
		for i in 3:
			_inn(Transform3D(Basis(Vector3.UP, t.yaw_at(e)), t.center(e) + t.forward(e) * 36.0 + t.right(e) * x * (11.0 + i * 11.6)), 11.4, 5 + i * 2 + int(x))
		_use(Transform3D(Basis(Vector3.UP, t.yaw_at(e)), t.center(e) + t.forward(e) * 22.0))
		_fir(Vector3(x * 9.0, 0, 0), 1.2)

## Toits du village vus d'en haut, autour de la rue.
func _roofs() -> void:
	var keep := k
	k = MeshKit.new(0.03)
	k.box(Vector3(0, 1.0, 0), Vector3(12, 14, 10), Color.WHITE)
	for z in [-5.05, 5.05]:
		for i in 4:
			for j in 2:
				k.box(Vector3((i - 1.5) * 2.7, 2.0 + j * 3.2, z), Vector3(1.2, 1.7, 0.1), Color("56697f"))
	var walls := k.build()
	k = MeshKit.new(0.03)
	k.box(Vector3(0, 9.0, 0), Vector3(12.8, 2.0, 11.4), Color.WHITE, Vector2(1.0, 0.76))
	for x in [-3.0, 3.0]:
		k.box(Vector3(x, 10.2, 3.4), Vector3(2.4, 2.8, 2.6), Color.WHITE, Vector2(0.1, 1.0))
	var low := k.build()
	k = MeshKit.new(0.03)
	k.box(Vector3(0, 11.9, 0), Vector3(12.6, 4.0, 8.8), SNOW, Vector2(1.0, 0.1))
	var top := k.build()
	k = keep
	var xfs := []
	var a := []
	var b := []
	var placed := []
	for i in 2600:
		var s := rng.randf_range(CourseTremblant.VILLAGE_A - 5.0, t.length + 0.0)
		var p := t.center(s) + t.right(s) * (1.0 if rng.randf() < 0.5 else -1.0) * rng.randf_range(38.0, 170.0)
		if s > t.length - 60.0 and rng.randf() < 0.5:
			p = t.center(t.length - 1) + t.forward(t.length - 1) * rng.randf_range(56.0, 190.0) + t.right(t.length - 1) * rng.randf_range(-150.0, 150.0)
		if not _clear(p, 24.0) or xfs.size() > 230:
			continue
		var ok := true
		for q in placed:
			if Vector2(q.x - p.x, q.z - p.z).length() < 14.5:
				ok = false
				break
		if not ok or t.terrain_y(p.x, p.z) > t.center_y(minf(s, t.length - 1.0)) + 6.0:
			continue
		placed.append(p)
		p.y = t.terrain_y(p.x, p.z)
		xfs.append(Transform3D(Basis(Vector3.UP, t.yaw_at(minf(s, t.length - 1.0)) + (PI / 2 if rng.randf() < 0.5 else 0.0) + rng.randf_range(-0.15, 0.15)).scaled(Vector3(rng.randf_range(0.9, 1.3), rng.randf_range(0.8, 1.25), 1.0)), p))
		a.append(WALLS[rng.randi() % WALLS.size()])
		b.append(ROOFS[rng.randi() % ROOFS.size()])
	_scatter(walls, xfs, a, 0.0, false, MeshKit.DECOR)
	_scatter(low, xfs, b, 0.0, false, MeshKit.DECOR)
	_scatter(top, xfs, [], 0.0, false, MeshKit.DECOR)
