class_name Quebec
extends Scenery
## Vieux-Québec, ambiance fin de journée : murs et porte de la haute-ville, glissade de la
## Terrasse, promenade Dufferin et Château, Petit-Champlain, funiculaire, Place Royale.

func build() -> void:
	Decor.sky(root)
	_river(root, t)
	root.add_child(_structures(t))
	Decor.start_deck(root, t)
	Decor.finish_arch(root, t)
	for f in [_haute_ville, _bastion, _slide, _terrace, _chateau, _rink, _petit_champlain, _funicular, _place_royale]:
		k = MeshKit.new(0.03)
		g = MeshKit.new(0.0)
		f.call()
		root.add_child(k.fixed())
		if not g.v.is_empty():
			root.add_child(g.node(true, false))
	_lit_firs()
	_halos()
	_montmorency(root, t)
	_tunnel(root, t)
	_lights(root, t)
	_woods()
	Decor.crowd(root, t, folk, [[14, 58, 44], [120, 235, 50], [250, 345, 60], [355, 460, 40], [612, 690, 40], [735, 850, 40], [866, 960, 44], [1064, 1200, 50], [1210, 1330, 46],
			[1345, 1520, 90], [1536, 1660, 40], [1668, 1790, 44], [1838, 1920, 40], [1975, 2095, 34], [2162, 2222, 30], [2262, 2428, 130]])
	_signs(root, t)
	Decor.chevrons(root, t, [[156, 240, -1.0], [356, 462, 1.0], [740, 842, -1.0], [1670, 1724, 1.0], [1732, 1788, -1.0], [1980, 2096, 1.0], [2164, 2214, -1.0]])

func _woods() -> void:
	var va := CourseQuebec.VILLAGE_A - 20.0
	var vb := CourseQuebec.VILLAGE_B + 8.0
	Decor.forest(root, t, {
		out = keep_out(t),
		back = func(s: float, side: float) -> float:
			var b := 15.0 if s < 122.0 or (s > 145.0 and s < 345.0) or (s > va and s < vb) or s > 2246.0 else 0.0   # murs et maisons
			return b + (6.0 if side > 0 and s > CourseQuebec.RAMP_A - 30 and s < CourseQuebec.RAMP_B + 40 else 0.0),
		ok = func(s: float, _side: float, far: float, _p: Vector3) -> bool: return not (s > CourseQuebec.FALL_A and s < CourseQuebec.FALL_A + 110.0 and far < 46.0),
		rock_ok = func(s: float, _p: Vector3) -> bool: return s > 125.0 and (s < va or s > vb) and s < 2244.0,
	})

## Zones où la forêt et les rochers n'ont pas leur place.
static func keep_out(t: Track) -> Array:
	var out := []
	for z in [[CourseQuebec.CHATEAU_S, -56.0, 74.0], [CourseQuebec.CHATEAU_S, 30.0, 24.0], [2165.0, 0.0, 0.0]]:
		if z[2] > 0.0:
			out.append([t.center(z[0]) + t.right(z[0]) * z[1], z[2]])
	out.append([_ahead(t, 2166.0, 82.0), 34.0])
	out.append([_bastion_at(t), 24.0])
	for i in range(int(CourseQuebec.TERRACE_A), int(CourseQuebec.TERRACE_B), 14):
		out.append([t.center(i) + t.right(i) * -26.0, 17.0])
	return out

static func _bastion_at(t: Track) -> Vector3:   # centre de la grande épingle
	var p := t.center(790.0) + t.right(790.0) * 38.0
	return p

## Pavillon octogonal de la Terrasse, toit pointu.
func _kiosk(p: Vector3, col: Color, r := 3.4) -> void:
	k.cyl(p - Vector3.UP * 1.0, p + Vector3.UP * 0.5, r * 1.05, r * 1.05, 8, STONE)
	for i in 8:
		var a := TAU * i / 8.0
		var d := Vector3(cos(a), 0, sin(a)) * r * 0.92
		k.cyl(p + d + Vector3.UP * 0.5, p + d + Vector3.UP * 3.7, 0.13, 0.13, 5, Color("f4efe2"))
		var a1 := TAU * (i + 1) / 8.0
		var d1 := Vector3(cos(a1), 0, sin(a1)) * r * 0.92
		if i != 1:
			k.tube([p + d + Vector3.UP * 1.45, p + d1 + Vector3.UP * 1.45], 0.07, col, 4)
		k.tube([p + d + Vector3.UP * 3.45, p + d1 + Vector3.UP * 3.45], 0.12, col, 4)
	k.cyl(p + Vector3.UP * 3.65, p + Vector3.UP * 4.1, r * 1.22, r * 1.18, 8, col)
	k.cyl(p + Vector3.UP * 4.1, p + Vector3.UP * 5.3, r * 1.18, r * 0.52, 8, SNOW)
	k.cyl(p + Vector3.UP * 5.3, p + Vector3.UP * 7.9, r * 0.50, 0.05, 8, col)
	k.ball(p + Vector3.UP * 8.0, Vector3.ONE * 0.22, Color("e8c55a"), 3, 6)
	g.ball(p + Vector3.UP * 3.2, Vector3.ONE * 0.32, Color("ffe6b0"), 3, 7)
	_halo(p + Vector3.UP * 3.0, 3.6)

# ------------------------------------------------------------ haute-ville

func _haute_ville() -> void:
	# les fortifications accompagnent le départ, puis longent le premier virage
	_wall(-0.0, 48.0, -1.0, 7.0, 6.0)
	_wall(0.0, 48.0, 1.0, 7.0, 6.0)
	_wall(57.0, 118.0, -1.0, 7.0, 6.0)
	_wall(57.0, 112.0, 1.0, 7.0, 6.0)
	_wall(150.0, 246.0, -1.0, 8.0, 3.4, 20.0)
	_wall(276.0, 338.0, 1.0, 7.5, 5.5, 26.0)
	for z in [[118.0, -1.0], [112.0, 1.0], [246.0, -1.0], [276.0, 1.0], [338.0, 1.0]]:
		_use(_at(z[0], z[1] * (_edge(z[0], z[1]) + 9.0)))
		_tower(Vector3.ZERO, 3.3, 11.5, 7.5)
	_gate(52.0)
	for z in [[8.0, 1.0], [30.0, 1.0], [8.0, -1.0], [30.0, -1.0], [78.0, 1.0], [78.0, -1.0], [98.0, 1.0], [98.0, -1.0]]:
		_use(_at(z[0], z[1] * (_edge(z[0], z[1]) + 4.4), _edge_y(z[0], z[1]) + 0.8))
		_lamp(Vector3.ZERO)
	for z in [[18.0, 1.0], [18.0, -1.0], [40.0, 1.0], [40.0, -1.0], [66.0, 1.0], [66.0, -1.0], [88.0, 1.0], [88.0, -1.0]]:
		_use(_at(z[0], z[1] * (_edge(z[0], z[1]) + 4.7), _edge_y(z[0], z[1]) + 0.2))
		_fir(Vector3.ZERO, 0.75)
	_use(_at(116.0, -(_edge(116.0, -1.0) + 14.0), 16.0))
	_flag(Vector3.ZERO, 8.0, "quebec", 1.5)

## Porte Saint-Louis : grande arche de pierre, créneaux, tour à toit conique.
func _gate(s: float) -> void:
	_use(_at(s))
	var a := t.half_width(s) + 1.5   # demi-ouverture
	var spring := 4.0
	var rise := 6.2
	var top := 13.6
	var zf := 3.6
	var out := a + 5.6
	var n := 12
	for z in [zf, -zf]:
		var ref := Vector3(0, 6, 0)
		for i in n:
			var p0 := PI * i / n
			var p1 := PI * (i + 1) / n
			var x0 := -cos(p0) * a
			var x1 := -cos(p1) * a
			var y0 := spring + sin(p0) * rise
			var y1 := spring + sin(p1) * rise
			var c := STONE.darkened(0.08).lerp(STONE.lightened(0.08), rng.randf())
			k.quad(Vector3(x0, y0, z), Vector3(x1, y1, z), Vector3(x1, top, z), Vector3(x0, top, z), c, Vector3((x0 + x1) * 0.5, top, 0))
			# claveaux clairs autour de l'arche
			var gr := 1.0 + 1.1 / a
			var gy := 1.0 + 1.1 / rise
			var o := Vector3(0, 0, signf(z) * 0.18)
			k.quad(Vector3(x0, y0, z) + o, Vector3(x1, y1, z) + o, Vector3(x1 * gr, spring + sin(p1) * rise * gy, z) + o, Vector3(x0 * gr, spring + sin(p0) * rise * gy, z) + o,
				STONE.lightened(0.22 if i % 2 == 0 else 0.12), ref)
	for i in n:   # voûte
		var p0 := PI * i / n
		var p1 := PI * (i + 1) / n
		var v0 := Vector3(-cos(p0) * a, spring + sin(p0) * rise, 0)
		var v1 := Vector3(-cos(p1) * a, spring + sin(p1) * rise, 0)
		k.quad(v0 + Vector3(0, 0, zf), v1 + Vector3(0, 0, zf), v1 - Vector3(0, 0, zf), v0 - Vector3(0, 0, zf), STONE.darkened(0.25), v0 * 3.0)
	for x in [-1.0, 1.0]:
		var cx: float = x * (a + out) * 0.5
		k.box(Vector3(cx, (top - 12.0) * 0.5, 0), Vector3(out - a, top + 12.0, zf * 2.0), STONE)
		k.box(Vector3(cx, 1.4, 0), Vector3(out - a + 0.5, 1.0, zf * 2.0 + 0.5), STONE.lightened(0.10))
		g.box(Vector3(cx, 8.2, zf + 0.04), Vector3(0.8, 2.4, 0.2), LIT)
		g.box(Vector3(x * (a + 0.9), 5.6, zf + 0.5), Vector3(0.5, 0.8, 0.5), Color("ffe6b0"))
		k.box(Vector3(x * (a + 0.9), 6.15, zf + 0.5), Vector3(0.7, 0.3, 0.7), IRON, Vector2(0.2, 0.2))
		_halo(Vector3(x * (a + 0.9), 5.6, zf + 0.6), 2.4)
	k.box(Vector3(0, top + 0.25, 0), Vector3(out * 2.0 + 0.8, 0.6, zf * 2.0 + 0.9), STONE.lightened(0.14))
	k.box(Vector3(0, top + 0.6, 0), Vector3(out * 2.0, 0.2, zf * 2.0), SNOW)
	for i in 13:
		for z in [zf, -zf]:
			k.box(Vector3((i - 6) * out / 6.4, top + 1.2, z), Vector3(1.35, 1.3, 0.7), STONE.lightened(0.05), Vector2.ONE, SNOW)
	# tour carrée d'un côté, tour ronde plus haute de l'autre
	_roofed(Vector3(-out - 2.4, -10, 0), Vector3(6.4, 28.5, 7.6), 6.5, STONE.lightened(0.03), COPPER, Vector2(0.05, 0.1))
	_tower(Vector3(out + 2.6, 0, 0.4), 3.7, 20.0, 10.0)
	for y in [6.0, 11.5]:
		g.box(Vector3(-out - 2.4, y, 3.84), Vector3(1.0, 2.2, 0.2), LIT)
	_flag(Vector3(-out - 2.4, 25.0, 0), 6.0, "quebec", 1.3)
	_flag(Vector3(0, top + 0.5, 0), 6.5, "canada", 1.3)
	# bannière de la course et fronton
	k.box(Vector3(0, top - 1.45, zf + 0.35), Vector3(a * 1.75, 2.3, 0.3), Color("b3262e"))
	Decor._label(root, k.xf * Transform3D(Basis(), Vector3(0, top - 1.45, zf + 0.54)), "VIEUX-QUÉBEC", 2.0, Color.WHITE)
	k.box(Vector3(0, top + 1.8, zf), Vector3(a * 1.25, 2.3, 1.0), STONE.lightened(0.16), Vector2(0.94, 1.0), SNOW)
	Decor._label(root, k.xf * Transform3D(Basis(), Vector3(0, top + 1.7, zf + 0.54)), "PORTE SAINT-LOUIS", 1.0, Color("2b2f36"))

## Bastion rond au cœur de la grande épingle, canons et drapeau.
func _bastion() -> void:
	var c := _bastion_at(t)
	_use(Transform3D(Basis(Vector3.UP, t.yaw_at(740.0)), c))
	var r := 13.0
	for i in 5:
		var y0 := lerpf(-9.0, 7.0, i / 5.0)
		var y1 := lerpf(-9.0, 7.0, (i + 1) / 5.0)
		k.cyl(Vector3(0, y0, 0), Vector3(0, y1, 0), r + 2.2 * (1.0 - i / 5.0), r + 2.2 * (1.0 - (i + 1) / 5.0), 20, STONE.darkened(0.10).lerp(STONE.lightened(0.10), rng.randf()))
	k.cyl(Vector3(0, 7.0, 0), Vector3(0, 7.25, 0), r + 0.3, r + 0.3, 20, SNOW)
	for i in 20:
		var a := TAU * (i + 0.5) / 20.0
		var o := k.xf
		k.xf = o * Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a), 0, sin(a)) * (r - 0.4))
		k.box(Vector3(0, 7.9, 0), Vector3(0.9, 1.4, 2.4), STONE.lightened(0.06), Vector2.ONE, SNOW)
		if i % 4 == 0:   # canon entre deux merlons
			k.xf = o * Transform3D(Basis(Vector3.UP, -a - TAU / 40.0), Vector3.ZERO)
			k.cyl(Vector3(r - 3.4, 8.0, 0), Vector3(r + 0.9, 8.3, 0), 0.42, 0.28, 8, Color("2a2e35"))
		k.xf = o
	_tower(Vector3(0, 7, 0), 4.0, 9.5, 8.5, 2.0)
	_flag(Vector3(0, 26, 0), 7.0, "canada", 2.0)
	for a in 6:
		var d := Vector3(cos(a * TAU / 6), 0, sin(a * TAU / 6)) * 9.0
		_lamp(d + Vector3.UP * 7.2, 3.6)

# ------------------------------------------------------------ glissade de la Terrasse

func _slide() -> void:
	_use(Transform3D.IDENTITY)
	var wood := SledModels.WOOD
	# bourrelets de neige entre les couloirs
	for l in Track.LANES - 1:
		var d := (l + 1 - Track.LANES * 0.5) * Track.LANE_W
		var s := CourseQuebec.LANE_A
		while s < CourseQuebec.LANE_B:
			var e := minf(s + 3.5, CourseQuebec.LANE_B)
			var P := func(q: float, x: float, y: float) -> Vector3:
				var f := smoothstep(0.0, 6.0, q - CourseQuebec.LANE_A) * smoothstep(0.0, 6.0, CourseQuebec.LANE_B - q)
				return t.point(q, d + x, y * f + 0.01)
			var ref := t.point((s + e) * 0.5, d, -1.0)
			var prof := [Vector2(-0.42, 0.0), Vector2(-0.18, 0.46), Vector2(0.18, 0.46), Vector2(0.42, 0.0)]
			for i in 3:
				var a: Vector2 = prof[i]
				var b: Vector2 = prof[i + 1]
				k.quad(P.call(s, a.x, a.y), P.call(e, a.x, a.y), P.call(e, b.x, b.y), P.call(s, b.x, b.y), SNOW if i == 1 else Color("9fc4e4"), ref)
			s = e
	# clôtures de bois à trois lisses
	for side in [-1.0, 1.0]:
		var s := CourseQuebec.SLIDE_A - 26.0
		while s < CourseQuebec.TERRACE_B - 24.0:
			var n := s + 4.0
			var A: Vector3 = t.center(s) + t.right(s) * side * (_edge(s, side) + 1.5) + Vector3.UP * _edge_y(s, side)
			var B: Vector3 = t.center(n) + t.right(n) * side * (_edge(n, side) + 1.5) + Vector3.UP * _edge_y(n, side)
			k.cyl(A, A + Vector3.UP * 3.0, 0.16, 0.14, 5, wood.darkened(0.28))
			for y in [1.75, 2.25, 2.75]:
				k.tube([A + Vector3.UP * y, B + Vector3.UP * y], 0.10, wood.darkened(0.12 if y > 2.5 else 0.22), 4)
			s = n
	# grandes arches d'acier gris, une lampe rouge ou orange de chaque côté
	for i in 10:
		var s := CourseQuebec.SLIDE_A + 14.0 + i * 17.0
		_use(_at(s))
		var w := t.half_width(s) + 1.7
		for z in [0.0, 1.5]:
			var path := []
			for j in 11:
				var q := PI * j / 10.0
				path.append(Vector3(-signf(cos(q)) * pow(absf(cos(q)), 0.7) * w, sin(q) * 8.0 - 0.4, -z))
			k.tube(path, 0.15, Color("9aa3ad"), 5)
		for j in range(1, 10, 2):
			var q := PI * j / 10.0
			var p := Vector3(-signf(cos(q)) * pow(absf(cos(q)), 0.7) * w, sin(q) * 8.0 - 0.4, 0)
			k.tube([p, p - Vector3(0, 0, 1.5)], 0.08, Color("9aa3ad"), 4)
			g.ball(p + Vector3(0, -0.32, -0.7), Vector3.ONE * 0.24, Color("ff5a3a") if (i + j / 2) % 2 == 0 else Color("ffb347"), 3, 6)
		_halo(Vector3(0, 7.2, -0.7), 3.0, Color("ff9a4a"))
	# cabane de départ, à cheval sur les quatre couloirs
	var s0 := CourseQuebec.SLIDE_A - 4.0
	_use(_at(s0))
	var w0 := t.half_width(s0) + 2.4
	for x in [-w0, w0]:
		for z in [-3.0, 3.0]:
			k.box(Vector3(x, 0.0, z), Vector3(0.7, 17.0, 0.7), wood.darkened(0.2))
		k.box(Vector3(x + signf(x) * 1.6, 1.0, 0), Vector3(3.0, 15.0, 6.0), Color("3f7f6c"))
		g.box(Vector3(x + signf(x) * 1.6, 4.6, 3.05), Vector3(1.4, 1.5, 0.2), LIT)
	k.box(Vector3(0, 8.9, 0), Vector3(w0 * 2.0 + 7.4, 1.3, 7.2), TRIM)
	k.box(Vector3(0, 11.2, 0), Vector3(w0 * 2.0 + 8.0, 3.4, 8.0), COPPER, Vector2(0.86, 0.05))
	k.box(Vector3(0, 12.2, 0), Vector3((w0 * 2.0 + 8.0) * 0.94, 1.5, 4.0), SNOW, Vector2(0.94, 0.06))
	k.box(Vector3(0, 8.9, 3.7), Vector3(w0 * 1.72, 1.9, 0.3), Color("8c2f2a"))
	Decor._label(root, k.xf * Transform3D(Basis(), Vector3(0, 8.9, 3.9)), "GLISSADE DE LA TERRASSE", 1.25, Color("fff3d6"))
	for l in Track.LANES:   # numéro des couloirs
		var x := t.lane_center(l)
		k.box(Vector3(x, 7.35, 3.5), Vector3(1.5, 1.15, 0.2), Color("f6f3ec"))
		Decor._label(root, k.xf * Transform3D(Basis(), Vector3(x, 7.35, 3.64)), str(l + 1), 1.0, Color("8c2f2a"))
		g.ball(Vector3(x, 6.45, 3.3), Vector3.ONE * 0.2, Color("ffe6b0"), 3, 6)
	_flag(Vector3(-w0, 12.6, 0), 4.5, "quebec")
	_flag(Vector3(w0, 12.6, 0), 4.5, "canada")

# ------------------------------------------------------------ promenade Dufferin

func _terrace() -> void:
	_use(Transform3D.IDENTITY)
	var wood := Color("9a7a58")
	var s := CourseQuebec.TERRACE_A + 2.0
	while s < CourseQuebec.TERRACE_B - 10.0:
		var e := minf(s + 5.0, CourseQuebec.TERRACE_B - 10.0)
		for q in [[-1.0, 3.4, 27.0], [1.0, 3.4, 14.0]]:   # tablier de bois : large côté Château, étroit côté ville
			var P := func(x: float, o: float, y: float) -> Vector3:
				return t.center(x) + t.right(x) * q[0] * (_edge(x, q[0]) + o) + Vector3.UP * (1.9 + y)
			var ref: Vector3 = P.call(s, 9.0, -20.0)
			var mid := lerpf(q[1], q[2], 0.45)
			k.quad(P.call(s, q[1], 0.0), P.call(e, q[1], 0.0), P.call(e, mid, 0.0), P.call(s, mid, 0.0), wood.lerp(SNOW, 0.55 + 0.2 * rng.randf()), ref)
			k.quad(P.call(s, mid, 0.0), P.call(e, mid, 0.0), P.call(e, q[2], 0.0), P.call(s, q[2], 0.0), SNOW, ref)
			k.quad(P.call(s, q[2], 0.0), P.call(e, q[2], 0.0), P.call(e, q[2] + 1.0, -16.0), P.call(s, q[2] + 1.0, -16.0), STONE.darkened(0.1), P.call(s, 0.0, -8.0))
		s = e
	# garde-corps de fonte côté ville
	s = CourseQuebec.TERRACE_A + 4.0
	while s < CourseQuebec.TERRACE_B - 16.0:
		if absf(s + 2.0 - CourseQuebec.CHATEAU_S) > 20.0:
			var a := t.center(s) + t.right(s) * (_edge(s, 1.0) + 13.4) + Vector3.UP * 1.9
			var b := t.center(s + 4.0) + t.right(s + 4.0) * (_edge(s + 4.0, 1.0) + 13.4) + Vector3.UP * 1.9
			k.cyl(a, a + Vector3.UP * 1.3, 0.09, 0.09, 4, Color("3f7f6c"))
			k.tube([a + Vector3.UP * 1.2, b + Vector3.UP * 1.2], 0.07, Color("3f7f6c"), 4)
			k.tube([a + Vector3.UP * 0.6, b + Vector3.UP * 0.6], 0.05, Color("3f7f6c"), 4)
		s += 4.0
	for q in [[1092.0, -1.0, 0], [1150.0, -1.0, 1], [1272.0, -1.0, 0], [1318.0, -1.0, 1], [1112.0, 1.0, 1], [1300.0, 1.0, 0]]:
		_use(_at(q[0], q[1] * (_edge(q[0], q[1]) + 8.4), 1.9))
		_kiosk(Vector3.ZERO, [Color("3f8a6e"), Color("c23b30")][q[2]])
	for i in 11:
		var x := CourseQuebec.TERRACE_A + 14.0 + i * 24.0
		for side in [-1.0, 1.0]:
			if side > 0.0 and absf(x - CourseQuebec.CHATEAU_S) < 20.0:
				continue
			_use(_at(x, side * (_edge(x, side) + 4.2), 1.9))
			_lamp(Vector3.ZERO)
	for i in 12:
		var x := CourseQuebec.TERRACE_A + 26.0 + i * 22.0
		_use(_at(x, -(_edge(x, -1.0) + 13.5 + (i % 2) * 5.0), 1.7))
		_fir(Vector3.ZERO, 0.9 + 0.3 * (i % 3) * 0.5)
	for i in 6:
		var x := CourseQuebec.TERRACE_A + 30.0 + i * 40.0
		_use(_at(x, -(_edge(x, -1.0) + 6.2), 1.9))
		_flag(Vector3.ZERO, 7.5, "canada" if i % 2 == 0 else "quebec")
	for i in 90:   # promeneurs
		var x := rng.randf_range(CourseQuebec.TERRACE_A + 10.0, CourseQuebec.TERRACE_B - 16.0)
		var side := -1.0 if rng.randf() < 0.7 else 1.0
		if side > 0.0 and absf(x - CourseQuebec.CHATEAU_S) < 20.0:
			continue
		var p := t.center(x) + t.right(x) * side * (_edge(x, side) + rng.randf_range(4.0, 12.0 if side > 0.0 else 22.0)) + Vector3.UP * 1.9
		folk.append([p, rng.randf() * TAU])

func _chateau() -> void:
	var s := CourseQuebec.CHATEAU_S
	var xf := _facing(_at(s, -58.0, 1.4), PI / 2)   # façade vers la promenade
	_use(xf)
	var b := BRICK
	var c := COPPER
	var st := Color("cbbfa9")
	k.cyl(Vector3(0, -120, 0), Vector3(0, -5, 0), 130, 70, 14, SNOW.lerp(STONE, 0.35))   # cap Diamant
	k.box(Vector3(0, -5, 2), Vector3(122, 11, 50), STONE, Vector2(0.98, 0.96), SNOW)
	# ailes de longueur et de hauteur inégales, soubassement de pierre
	_wing(Vector3(-31, 0, 0), Vector3(40, 24, 16), 11)
	_wing(Vector3(30, 0, 0), Vector3(36, 20, 16), 10)
	_wing(Vector3(-52, 0, 5), Vector3(15, 31, 22), 14, Vector2(0.15, 0.35))
	_wing(Vector3(50, 0, 5), Vector3(15, 27, 22), 13, Vector2(0.15, 0.35))
	_windows(Vector3(-30, 4, 0), 28, 19, 8.1, 8, 5)
	_windows(Vector3(29, 4, 0), 24, 15, 8.1, 7, 4)
	_windows(Vector3(-52, 4, 0), 12, 26, 16.1, 3, 6)
	_windows(Vector3(50, 4, 0), 12, 22, 16.1, 3, 5)
	# donjon central : toit très haut et raide
	_wing(Vector3(0, 0, -1), Vector3(25, 50, 21), 24, Vector2(0.40, 0.10))
	_windows(Vector3(0, 4, 0), 19, 45, 9.6, 5, 11, 0.6)
	for y in [23.0, 41.0]:
		k.box(Vector3(0, y, 9.7), Vector3(25.6, 0.9, 1.0), TRIM)
	for x in [-12.5, 12.5]:
		_turret(Vector3(x, 0, 9.5), 2.9, 49, 14)
		_turret(Vector3(x, 30, -11), 2.5, 20, 13)
	for x in [-6.5, 0.0, 6.5]:
		_dormer(Vector3(x, 51, 8.2), 3.2, 5.0)
	for x in [-3.6, 3.6]:
		_dormer(Vector3(x, 59.5, 5.6), 2.2, 3.4)
	for x in [-46.0, -40.0, -34.0, -28.0, -22.0, -16.0]:
		_dormer(Vector3(x, 24.4, 6.6), 2.7, 3.8)
	for x in [16.0, 22.0, 28.0, 34.0, 40.0]:
		_dormer(Vector3(x, 20.4, 6.6), 2.7, 3.8)
	for z in [[-59.0, 30.0], [-45.0, 30.0], [43.0, 26.0], [57.0, 26.0]]:
		_turret(Vector3(z[0], 0, 15.5), 2.5, z[1], 12)
	for x in [-37.0, -25.0, 21.0, 35.0]:
		k.box(Vector3(x, 33, -3), Vector3(2.0, 9, 1.4), b.darkened(0.15), Vector2.ONE, SNOW)
	# corps avancé et porche illuminé
	_wing(Vector3(0, 0, 15), Vector3(19, 15, 13), 9, Vector2(0.5, 0.2))
	_windows(Vector3(0, 5, 7), 16, 9, 14.6, 5, 2, 0.8)
	for x in [-5.0, 0.0, 5.0]:
		g.box(Vector3(x, 2.4, 21.7), Vector3(2.6, 3.8, 0.2), Color("ffc26a"))
		k.box(Vector3(x, 4.6, 22.2), Vector3(3.4, 0.4, 1.6), c)
	for x in [-46.0, -22.0, -9.0, 9.0, 22.0, 46.0]:   # projecteurs au pied de la façade
		_halo(Vector3(x, 4.0, 18.0 if absf(x) < 30.0 else 20.0), 8.0, Color("ff9a4a"))
	_flag(Vector3(0, 74.0, -1), 11.0, "canada", 2.6)
	_flag(Vector3(-52, 45.0, 5), 7.0, "quebec", 1.8)
	k.box(Vector3(0, 1.6, 8.0), Vector3(118, 3.4, 1.2), st)

func _wing(p: Vector3, sz: Vector3, roof: float, top := Vector2(0.86, 0.10)) -> void:
	_roofed(p, sz, roof, BRICK.lightened(rng.randf() * 0.06), COPPER, top)
	k.box(p + Vector3(0, 2.0, 0), Vector3(sz.x + 0.5, 4.0, sz.z + 0.5), Color("cbbfa9"))
	for x in [-0.5, 0.5]:   # chaînes d'angle
		k.box(p + Vector3(x * sz.x, sz.y * 0.5, sz.z * 0.5), Vector3(0.9, sz.y, 0.5), TRIM)

func _turret(p: Vector3, r: float, h: float, roof: float) -> void:
	k.cyl(p, p + Vector3.UP * h, r, r, 9, BRICK.lightened(0.08))
	k.cyl(p + Vector3.UP * h, p + Vector3.UP * (h + 0.8), r * 1.18, r * 1.18, 9, TRIM)
	k.cyl(p + Vector3.UP * (h + 0.8), p + Vector3.UP * (h + roof), r * 1.14, 0.0, 9, COPPER)
	k.cyl(p + Vector3.UP * (h + 0.75), p + Vector3.UP * (h + 2.4), r * 1.17, r * 1.0, 9, SNOW)
	k.cyl(p + Vector3.UP * (h + roof * 0.93), p + Vector3.UP * (h + roof + 2.0), 0.12, 0.05, 4, Color("e8c55a"))
	for i in 3:
		var y := h * (0.35 + 0.22 * i)
		g.box(p + Vector3(0, y, r + 0.02), Vector3(0.6, 1.5, 0.2), LIT)

func _dormer(p: Vector3, w: float, h: float) -> void:
	_roofed(p, Vector3(w, h * 0.55, 3), h * 0.75, BRICK, COPPER, Vector2(0.0, 0.9))
	g.box(p + Vector3(0, h * 0.28, 1.52), Vector3(w * 0.42, h * 0.38, 0.12), LIT)

## Patinoire de la place, au bord du faux plat.
func _rink() -> void:
	var s := CourseQuebec.CHATEAU_S
	var c := _at(s, t.half_width(s) + 20.0, 1.7)
	_use(c)
	k.cyl(Vector3(0, -22, 0), Vector3(0, -0.02, 0), 17.0, 15.6, 24, STONE.darkened(0.05))
	k.cyl(Vector3(0, -0.02, 0), Vector3(0, 0.06, 0), 15.6, 15.6, 24, SNOW)
	k.cyl(Vector3(0, 0.0, 0), Vector3(0, 0.12, 0), 11.6, 11.6, 24, Color("8ecbe6"))
	for i in 24:   # bande
		var a := TAU * i / 24.0
		var b := TAU * (i + 1) / 24.0
		var p := Vector3(cos(a), 0, sin(a)) * 11.8
		var q := Vector3(cos(b), 0, sin(b)) * 11.8
		k.quad(p, q, q + Vector3.UP * 0.75, p + Vector3.UP * 0.75, Color("f6f3ec") if i % 6 else Color("d8262e"), Vector3.ZERO)
		k.quad(p, q, q + Vector3.UP * 0.75, p + Vector3.UP * 0.75, Color("e4e9ee"), Vector3(cos(a), 0, sin(a)) * 40.0)
	var mast := Vector3(0, 9.5, 0)
	k.cyl(Vector3.ZERO, mast, 0.16, 0.10, 6, IRON)
	g.ball(mast + Vector3.UP * 0.4, Vector3.ONE * 0.6, Color("fff0c0"), 4, 8)
	_halo(mast, 5.0)
	var cols := [Color("ffd23c"), Color("ff5a4a"), Color("5fd4ff"), Color("8be36b")]
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		var p := Vector3(cos(a), 0, sin(a)) * 13.4
		k.cyl(p, p + Vector3.UP * 4.4, 0.08, 0.06, 5, IRON)
		_string(mast, p + Vector3.UP * 4.4, 0.9, 9, cols)
	var ring := []
	for i in 14:
		ring.append(Transform3D(Basis(Vector3.UP, -TAU * i / 14.0 + PI), Vector3(cos(TAU * i / 14.0), 0, sin(TAU * i / 14.0)) * (6.0 + 4.0 * float((i * 5) % 7) / 6.0)))
	var sk := Skaters.new()
	sk.transform = c.translated_local(Vector3(0, 0.12, 0))
	root.add_child(sk)
	Decor.people(sk, ring, rng)

class Skaters extends Node3D:
	func _process(dt: float) -> void:
		rotate_y(-dt * 0.45)

func _petit_champlain() -> void:
	for side in [-1.0, 1.0]:
		_row(CourseQuebec.VILLAGE_A - 14.0, CourseQuebec.VILLAGE_B - 4.0, side, false)
	var cols := [Color("ffd23c"), Color("ffb347"), Color("fff0c0")]
	for i in 11:   # guirlandes d'une façade à l'autre
		var s := CourseQuebec.VILLAGE_A - 8.0 + i * 15.0
		_use(Transform3D.IDENTITY)
		var a := t.center(s) - t.right(s) * (_edge(s, -1.0) + 4.6) + Vector3.UP * (9.0 + maxf(0.0, _edge_y(s, -1.0) - 1.0))
		var b := t.center(s) + t.right(s) * (_edge(s, 1.0) + 4.6) + Vector3.UP * (9.0 + maxf(0.0, _edge_y(s, 1.0) - 1.0))
		_string(a, b, 1.0, 16, cols)
	for i in 14:   # petits sapins illuminés devant les boutiques
		var s := CourseQuebec.VILLAGE_A - 6.0 + i * 12.0
		var side := -1.0 if i % 2 == 0 else 1.0
		if t.bank_at(s) * side > 0.12:
			side = -side
		_use(_at(s, side * (_edge(s, side) + 2.2), _edge_y(s, side) + 0.4))
		_fir(Vector3.ZERO, 0.55)
	# portail de la rue
	var s0 := CourseQuebec.VILLAGE_A - 18.0
	_use(_at(s0))
	var w := t.half_width(s0) + 1.6
	for x in [-w, w]:
		k.box(Vector3(x, 1.5, 0), Vector3(1.5, 15.0, 1.5), STONE)
		k.box(Vector3(x, 9.3, 0), Vector3(2.0, 0.8, 2.0), SNOW, Vector2(0.5, 0.5))
		g.box(Vector3(x, 6.2, 1.0), Vector3(0.5, 0.8, 0.5), Color("ffe6b0"))
		_halo(Vector3(x, 6.2, 1.2), 2.4)
	k.box(Vector3(0, 8.0, 0), Vector3(w * 2.0, 1.9, 0.5), Color("1f4a3c"))
	k.box(Vector3(0, 9.05, 0), Vector3(w * 2.0, 0.25, 0.8), SNOW)
	Decor._label(root, k.xf * Transform3D(Basis(), Vector3(0, 8.0, 0.28)), "PETIT-CHAMPLAIN", 1.5, Color("ffe6b0"))

## Le funiculaire descend le long du plongeon 4.
func _funicular() -> void:
	_use(Transform3D.IDENTITY)
	var s0 := 1553.0
	var s1 := 1634.0
	var d := 15.0
	var A: Vector3 = t.center(s0) + t.right(s0) * d + Vector3.UP * 3.0
	var B: Vector3 = t.center(s1) + t.right(s1) * d + Vector3.UP * 3.0
	var r := t.right((s0 + s1) * 0.5)
	for x in [-1.3, 1.3]:
		k.tube([A + r * x, B + r * x], 0.16, Color("5c6570"), 5)
	for i in 21:
		var p := A.lerp(B, i / 20.0)
		k.tube([p - r * 1.7, p + r * 1.7], 0.10, Color("5a3b22"), 4)
		if i % 4 == 0:
			for x in [-1.3, 1.3]:
				k.cyl(p + r * x - Vector3.UP * 14.0, p + r * x, 0.26, 0.2, 5, Color("5c6570"))
	for q in [0.30, 0.72]:   # deux cabines vitrées
		var p := A.lerp(B, q)
		_use(Transform3D(Basis(Vector3.UP, t.yaw_at(s0)), p))
		k.box(Vector3(0, 0.6, 0), Vector3(3.2, 0.9, 5.0), Color("b3261e"))
		g.box(Vector3(0, 2.0, 0), Vector3(3.0, 1.9, 4.8), Color("ffd98a"))
		for x in [-1.5, 1.5]:
			for z in [-2.4, -0.8, 0.8, 2.4]:
				k.box(Vector3(x, 2.0, z), Vector3(0.18, 2.0, 0.18), Color("b3261e"))
		k.box(Vector3(0, 3.15, 0), Vector3(3.4, 0.4, 5.2), Color("b3261e"), Vector2.ONE, SNOW)
		_halo(Vector3(0, 2.0, 0), 4.5)
	for q in [[A, "FUNICULAIRE", 4.0], [B, "", -4.0]]:
		_use(Transform3D(Basis(Vector3.UP, t.yaw_at(s0)), q[0] + t.forward(s0) * -q[2]))
		_roofed(Vector3(0, -12, 0), Vector3(6.0, 17.5, 6.5), 3.6, Color("cbbfa9"), COPPER, Vector2(0.4, 0.1))
		g.box(Vector3(0, 2.4, 3.3), Vector3(3.6, 2.4, 0.2), LIT)
		if q[1] != "":
			k.box(Vector3(0, 4.7, 3.4), Vector3(6.4, 1.1, 0.25), Color("b3261e"))
			Decor._label(root, k.xf * Transform3D(Basis(), Vector3(0, 4.7, 3.56)), q[1], 0.85, Color.WHITE)

## Place Royale : maisons de pierre et église Notre-Dame-des-Victoires face au tunnel.
func _place_royale() -> void:
	_row(2260.0, 2340.0, -1.0, true, 5.0)
	_row(2260.0, 2340.0, 1.0, true, 5.0)
	var p := _ahead(t, 2166.0, 82.0)
	_use(Transform3D(Basis(Vector3.UP, t.yaw_at(2166.0)), Vector3(p.x, t.center_y(2190.0) + 12.0, p.z)))
	k.cyl(Vector3(0, -30, 0), Vector3(0, 0, 0), 40, 30, 14, SNOW)
	var st := STONE.lightened(0.18).lerp(Color("cbbfa9"), 0.4)
	k.box(Vector3(0, 7, -8), Vector3(17, 14, 30), st)
	k.box(Vector3(0, 19, -8), Vector3(18, 10, 31), COPPER, Vector2(0.02, 0.98))
	k.box(Vector3(0, 21.2, -8), Vector3(9.8, 5.6, 31.2), SNOW, Vector2(0.03, 0.98))
	k.box(Vector3(0, 19, 7.1), Vector3(17.0, 9.6, 0.8), st, Vector2(0.02, 1.0))
	k.box(Vector3(0, 27, 3), Vector3(5, 8, 5), st)
	k.box(Vector3(0, 31.3, 3), Vector3(5.8, 0.7, 5.8), TRIM)
	k.cyl(Vector3(0, 31.6, 3), Vector3(0, 35, 3), 2.0, 2.0, 8, Color("f6f3ec"))
	g.cyl(Vector3(0, 32.2, 3), Vector3(0, 34.4, 3), 2.08, 2.08, 8, LIT)
	k.cyl(Vector3(0, 35, 3), Vector3(0, 48, 3), 2.7, 0.1, 8, COPPER)
	k.box(Vector3(0, 49.5, 3), Vector3(0.25, 3.4, 0.25), Color("e8c55a"))
	k.box(Vector3(0, 50.0, 3), Vector3(1.6, 0.25, 0.25), Color("e8c55a"))
	g.box(Vector3(0, 2.6, 7.2), Vector3(3.4, 5.2, 0.4), Color("ffc26a"))
	g.cyl(Vector3(0, 11.5, 7.1), Vector3(0, 11.5, 7.6), 1.7, 1.7, 12, Color("ffd98a"))
	for x in [-5.2, 5.2]:
		g.box(Vector3(x, 6.5, 7.1), Vector3(1.5, 4.2, 0.3), LIT)
		_lamp(Vector3(x * 2.4, 0.4, 12.0))
		_fir(Vector3(x * 1.75, 0.2, 11.0), 1.2)
	_halo(Vector3(0, 6, 10), 9.0, Color("ff9a4a"))
	for i in 5:
		var s := 2268.0 + i * 16.0
		_use(Transform3D.IDENTITY)
		_string(t.center(s) - t.right(s) * (_edge(s, -1.0) + 5.2) + Vector3.UP * 10.0, t.center(s) + t.right(s) * (_edge(s, 1.0) + 5.2) + Vector3.UP * 10.0, 1.2, 14,
			[Color("ffd23c"), Color("5fd4ff"), Color("ffffff")])

# ------------------------------------------------------------ fleuve, porte, chute, tunnel, arches

static func _river(root: Node3D, t: Track) -> void:
	var y := t.cy[t.length - 1] - 26.0
	var mid := Vector3(t.bounds.get_center().x, y, t.bounds.get_center().y)
	var pm := PlaneMesh.new()
	pm.size = Vector2(9000, 9000)
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("8a86ad")
	m.roughness = 0.25
	mi.material_override = m
	mi.position = mid
	root.add_child(mi)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var k := MeshKit.new(0.02)
	for i in 260:   # glaces à la dérive
		var a := rng.randf() * TAU
		var r := rng.randf_range(620, 1500)
		var p := mid + Vector3(cos(a) * r, 0.3, sin(a) * r)
		k.cyl(p, p + Vector3.UP * 0.8, rng.randf_range(6, 26), 5.0, rng.randi_range(5, 7), SNOW)
	# Laurentides : longues collines arrondies, loin à l'horizon
	for ring in [[2300.0, 34, 90.0, 190.0, Color("a596bd")], [2900.0, 30, 170.0, 300.0, Color("c9a5b8")]]:
		for i in ring[1]:
			var a: float = TAU * (i + rng.randf() * 0.5) / ring[1]
			var h := rng.randf_range(ring[2], ring[3])
			var p: Vector3 = mid + Vector3(cos(a), 0, sin(a)) * (ring[0] + rng.randf_range(-120, 120))
			var wide := rng.randf_range(330, 520)
			k.ball(p, Vector3(wide, h, wide), ring[4], 8, 16)
	root.add_child(k.node(false, false))

static func _structures(t: Track) -> Node3D:
	var root := Node3D.new()
	var k := MeshKit.new()
	# --- Porte fortifiée au-dessus de la piste
	k.xf = Decor._frame(t, 565.0).translated(Vector3.UP * 4.5)
	var w := t.half_width(565.0)
	var rx := w + Track.RAMP_W + 3.4
	for q in [[-w - 3.4, 4.6], [rx, 4.0]]:
		k.box(Vector3(q[0], -3.0, 0), Vector3(q[1], 32, 7.5), STONE, Vector2(0.96, 0.96))
		k.box(Vector3(q[0], 13.3, 0), Vector3(q[1] + 0.9, 0.7, 8.4), STONE.lightened(0.15))
		k.box(Vector3(q[0], 17.2, 0), Vector3(q[1] + 0.7, 7.2, 8.2), COPPER, Vector2(0.05, 0.12))
		k.box(Vector3(q[0], 5.5, 3.72), Vector3(0.8, 2.2, 0.3), Color("ffd98a"))
	var span: float = rx + w + 3.4
	var mx: float = (rx - w - 3.4) * 0.5
	k.box(Vector3(mx, 10.9, 0), Vector3(span - 3, 2.6, 5.6), STONE.darkened(0.05))
	k.box(Vector3(mx, 12.3, 0), Vector3(span - 3, 0.3, 5.8), SNOW)
	for i in 9:
		k.box(Vector3(mx - span * 0.42 + i * span * 0.105, 12.9, 2.4), Vector3(1.3, 1.1, 0.8), STONE.lightened(0.08), Vector2.ONE, SNOW)
	for x in [-w - 1.0, rx - 2.0]:   # coins de l'arche
		k.box(Vector3(x + (0.9 if x < 0 else -0.9), 8.9, 0), Vector3(2.2, 1.6, 5.4), STONE.darkened(0.05), Vector2(1, 1))
	root.add_child(k.fixed())
	return root

## Chute Montmorency gelée : orgues de glace de chaque côté du méga plongeon.
static func _montmorency(root: Node3D, t: Track) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 83
	var k := MeshKit.new(0.05)
	var cols := [Color("7cc8ea"), Color("a5def3"), Color("5fb2de"), Color("cfeffa")]
	for i in 150:
		var s := rng.randf_range(CourseQuebec.FALL_A + 4.0, CourseQuebec.FALL_A + 104.0)
		var side := -1.0 if i % 2 == 0 else 1.0
		var off := t.half_width(s) + rng.randf_range(6.0, 34.0)
		var p := t.center(s) + t.right(s) * side * off
		var r := rng.randf_range(1.2, 3.4)
		var h := rng.randf_range(5.0, 13.0) + (off - 14.0) * 0.55
		var c: Color = cols[rng.randi() % 4]
		k.cyl(p + Vector3(0, -14, 0), p + Vector3(0, h * 0.55, 0), r * 1.25, r, 6, c)
		k.cyl(p + Vector3(0, h * 0.55, 0), p + Vector3(rng.randf_range(-0.6, 0.6), h, 0), r, r * 0.12, 6, c.lightened(0.25))
	# portique d'entrée
	k.xf = Decor._frame(t, CourseQuebec.FALL_A - 14.0)
	var w := t.half_width(CourseQuebec.FALL_A - 14.0) + 1.6
	for x in [-w, w]:
		k.box(Vector3(x, 1.0, 0), Vector3(1.1, 16, 1.1), SledModels.WOOD.darkened(0.15))
	k.box(Vector3(0, 8.2, 0), Vector3(w * 2.0 + 1.6, 2.2, 0.7), Color("2468c9"))
	k.box(Vector3(0, 9.45, 0), Vector3(w * 2.0 + 2.0, 0.4, 1.0), SNOW)
	Decor._label(root, k.xf * Transform3D(Basis(), Vector3(0, 8.2, 0.38)), "CHUTE MONTMORENCY", 1.55, Color.WHITE)
	root.add_child(k.fixed())

## Tunnel de glace, éclairé par des anneaux lumineux.
static func _tunnel(root: Node3D, t: Track) -> void:
	var k := MeshKit.new(0.06)
	var g := MeshKit.new(0.0)
	var n := 12
	var P := func(s: float, i: int, grow: float) -> Vector3:
		var a := PI * i / n
		var w := t.half_width(s) + 1.0 + grow
		return t.center(s) + t.right(s) * (-cos(a) * w) + Vector3.UP * (sin(a) * (9.0 + grow) - 1.0)
	var s := CourseQuebec.TUNNEL_A
	while s < CourseQuebec.TUNNEL_B - 0.1:
		var mid := t.center(s + 2.0)
		for i in n:
			var c := Color("6fc0e6").lerp(Color("b9e8f7"), float((i * 5 + int(s)) % 7) / 6.0)
			var a: Vector3 = P.call(s, i, 0.0)
			var b: Vector3 = P.call(s, i + 1, 0.0)
			var d: Vector3 = P.call(s + 4.0, i + 1, 0.0)
			var e: Vector3 = P.call(s + 4.0, i, 0.0)
			k.quad(a, b, d, e, c, (a + d) * 0.5 + ((a + d) * 0.5 - mid) * 2.0)
			k.quad(P.call(s, i, 1.6), P.call(s, i + 1, 1.6), P.call(s + 4.0, i + 1, 1.6), P.call(s + 4.0, i, 1.6), SNOW, mid)
			if s == CourseQuebec.TUNNEL_A or s + 4.0 >= CourseQuebec.TUNNEL_B:
				var q := s if s == CourseQuebec.TUNNEL_A else s + 4.0
				var back := t.forward(s) * (6.0 if s == CourseQuebec.TUNNEL_A else -6.0)
				k.quad(P.call(q, i, 0.0), P.call(q, i + 1, 0.0), P.call(q, i + 1, 1.6), P.call(q, i, 1.6), Color("d8f1fa"), t.center(q) + Vector3.UP * 4.0 + back)
		s += 4.0
	var cols := [Color("8fe4ff"), Color("ffd23c"), Color("ff8fd0"), Color("8be36b")]
	for q in 7:
		var ring := []
		for i in n + 1:
			ring.append(P.call(CourseQuebec.TUNNEL_A + 4.0 + q * 8.0, i, -0.25))
		g.tube(ring, 0.13, cols[q % 4], 5)
	root.add_child(k.fixed())
	root.add_child(g.node(true, false))

static func _lights(root: Node3D, t: Track) -> void:
	var g := MeshKit.new(0.0)
	var k := MeshKit.new()
	var cols := [Color("ffd23c"), Color("ff5a4a"), Color("5fd4ff"), Color("8be36b"), Color("ff8fd0")]
	# arches lumineuses du Carnaval
	for a in 6:
		var s := 256.0 + a * 13.0
		var w := t.half_width(s) + 1.2
		k.xf = Decor._frame(t, s)
		g.xf = k.xf
		var path := []
		for i in 13:
			var q := PI * i / 12.0
			path.append(Vector3(-cos(q) * w, sin(q) * 8.2 - 0.5, 0))
		k.tube(path, 0.22, Color("e9f2fa"), 6)
		for i in 25:
			var q := PI * i / 24.0
			g.ball(Vector3(-cos(q) * (w - 0.35), sin(q) * 7.85 - 0.5, 0.0), Vector3.ONE * 0.24, cols[(i + a) % 5], 3, 6)
	root.add_child(g.node(true, false))
	root.add_child(k.fixed())

static func _signs(root: Node3D, t: Track) -> void:
	Decor._label(root, Decor._frame(t, CourseQuebec.TUNNEL_A) * Transform3D(Basis(), Vector3(0, 9.35, 0.6)), "HÔTEL DE GLACE", 1.5, Color("1d3a63"))
	Decor._label(root, Decor._frame(t, 565.0) * Transform3D(Basis(), Vector3(0, 15.4, 2.85)), "PORTE SAINT-JEAN", 1.3, Color("2b2f36"))
	# panneau du raccourci
	var k := MeshKit.new()
	var s := CourseQuebec.RAMP_A - 6.0
	k.xf = Decor._frame(t, s, t.right_edge(s) + 1.6)
	k.box(Vector3(0, 2.6, 0), Vector3(0.25, 5, 0.25), SledModels.WOOD.darkened(0.2))
	k.box(Vector3(0, 4.6, 0.15), Vector3(4.6, 1.5, 0.2), Color("ff7a1f"))
	root.add_child(k.node())
	Decor._label(root, k.xf * Transform3D(Basis(), Vector3(0, 4.6, 0.28)), "REMPARTS", 0.95, Color.WHITE)
