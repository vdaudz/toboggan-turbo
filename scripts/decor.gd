class_name Decor
extends RefCounted
## Décor québécois low-poly : Château, remparts, porte, maisons, sapins, foule.

const SNOW := Color("f1f7fc")
const STONE := Color("8d939c")
const BRICK := Color("b0694a")
const COPPER := Color("5f9c86")
const FONT := "res://assets/fonts/Barlow-BlackItalic.ttf"

# ---------------------------------------------------------------- objets de course

static func snowman() -> Node3D:
	var k := MeshKit.new()
	k.ball(Vector3(0, 0.55, 0), Vector3.ONE * 0.72, SNOW, 5, 8)
	k.ball(Vector3(0, 1.45, 0), Vector3.ONE * 0.52, SNOW, 5, 8)
	k.ball(Vector3(0, 2.12, 0), Vector3.ONE * 0.38, SNOW, 5, 8)
	k.cyl(Vector3(0, 2.1, -0.34), Vector3(0, 2.06, -0.78), 0.07, 0.0, 5, Color("ff7a1f"))
	for x in [-0.14, 0.14]:
		k.box(Vector3(x, 2.24, -0.34), Vector3.ONE * 0.08, Color("20242b"))
	for y in [1.3, 1.5, 1.7]:
		k.box(Vector3(0, y, -0.51), Vector3.ONE * 0.08, Color("20242b"))
	k.cyl(Vector3(0, 1.78, 0), Vector3(0, 1.92, 0), 0.40, 0.34, 8, Color("e5322d"))
	k.ball(Vector3(0, 2.3, 0), Vector3(0.40, 0.42, 0.40), Color("e5322d"), 4, 8, 0.1)
	k.ball(Vector3(0, 2.76, 0), Vector3.ONE * 0.13, Color.WHITE, 3, 6)
	for x in [-1.0, 1.0]:
		k.tube([Vector3(x * 0.45, 1.5, 0), Vector3(x * 1.05, 1.9, 0)], 0.035, Color("5a3b22"), 4)
	return k.node()

## Bonus posé dans le décor : l'objet lui-même, dans un anneau de glace.
static func pickup(kind: String) -> Node3D:
	var root := Node3D.new()
	var n: Node3D
	match kind:
		"ball": n = snowball()
		"cone":
			n = cone()
			n.position.y = -0.55
		"shield":
			var k := MeshKit.new()
			k.ball(Vector3(0, 0.05, 0), Vector3(0.52, 0.62, 0.52), Color("2f7fe0"), 5, 10, 0.0)
			k.cyl(Vector3(0, -0.22, 0), Vector3(0, 0.12, 0), 0.58, 0.55, 10, Color.WHITE)
			k.cyl(Vector3(0, 0.24, 0), Vector3(0, 0.36, 0), 0.51, 0.46, 10, Color("ffd23c"))
			k.ball(Vector3(0, 0.76, 0), Vector3.ONE * 0.2, Color.WHITE, 4, 7)
			n = k.node()
		_:
			var k := MeshKit.new()
			k.cyl(Vector3(0, -0.5, 0), Vector3(0, 0.4, 0), 0.42, 0.52, 12, Color("e5322d"))
			k.cyl(Vector3(0, 0.38, 0), Vector3(0, 0.43, 0), 0.46, 0.46, 12, Color("6b3a1e"))
			k.tube([Vector3(0.48, 0.22, 0), Vector3(0.82, 0.16, 0), Vector3(0.82, -0.22, 0), Vector3(0.45, -0.3, 0)], 0.08, Color("e5322d"))
			for p in [Vector3(-0.15, 0.47, 0.1), Vector3(0.14, 0.48, -0.1), Vector3(0.05, 0.47, 0.22)]:
				k.box(p, Vector3.ONE * 0.2, Color.WHITE)
			n = k.node()
	root.add_child(n)
	var g := MeshKit.new(0.0)
	var ring := []
	for i in 17:
		var a := TAU * i / 16.0
		ring.append(Vector3(cos(a), sin(a), 0) * 1.05)
	g.tube(ring, 0.055, Color("8fe4ff"), 5)
	root.add_child(g.node(true, false))
	return root

static func cone() -> Node3D:
	var k := MeshKit.new()
	var o := Color("ff7a1f")
	k.box(Vector3(0, 0.05, 0), Vector3(1.0, 0.1, 1.0), o.darkened(0.1))
	k.cyl(Vector3(0, 0.1, 0), Vector3(0, 0.45, 0), 0.38, 0.29, 10, o)
	k.cyl(Vector3(0, 0.45, 0), Vector3(0, 0.75, 0), 0.29, 0.20, 10, Color.WHITE)
	k.cyl(Vector3(0, 0.75, 0), Vector3(0, 1.25, 0), 0.20, 0.07, 10, o)
	return k.node()

static func snowball() -> Node3D:
	var k := MeshKit.new(0.06)
	k.ball(Vector3.ZERO, Vector3.ONE * 0.55, Color("dcecf8"), 6, 8)
	return k.node()

# ---------------------------------------------------------------- monde

static func build_world(root: Node3D, t: Track) -> void:
	_sky(root)
	_river(root, t)
	var ch := _chateau_spot(t)
	root.add_child(_chateau(ch))
	root.add_child(_structures(t))
	root.add_child(_houses(t))
	_montmorency(root, t)
	_tunnel(root, t)
	_lights(root, t)
	_forest(root, t, ch.origin)
	_crowd(root, t)
	_signs(root, t)

static func _sky(root: Node3D) -> void:
	var env := Environment.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("4b9be0")
	sm.sky_horizon_color = Color("cfe6f6")
	sm.ground_horizon_color = Color("cfe6f6")
	sm.ground_bottom_color = Color("b8d4e8")
	sm.sky_curve = 0.12
	sm.sun_angle_max = 12.0
	var sky := Sky.new()
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("9dbfe6")
	env.ambient_light_energy = 0.72
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.fog_enabled = true
	env.fog_light_color = Color("c4def0")
	env.fog_density = 0.0007
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-36, -82, 0)
	sun.light_color = Color("fff1dc")
	sun.light_energy = 0.78
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 110.0
	sun.directional_shadow_split_1 = 0.22
	sun.shadow_blur = 0.8
	sun.shadow_bias = 0.06
	root.add_child(sun)

static func _river(root: Node3D, t: Track) -> void:
	var y := t.cy[t.length - 1] - 26.0
	var mid := Vector3(t.bounds.get_center().x, y, t.bounds.get_center().y)
	var pm := PlaneMesh.new()
	pm.size = Vector2(9000, 9000)
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("5b93b8")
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
	for ring in [[2300.0, 34, 90.0, 190.0, Color("b9cddd")], [2900.0, 30, 170.0, 300.0, Color("c9d9e6")]]:
		for i in ring[1]:
			var a: float = TAU * (i + rng.randf() * 0.5) / ring[1]
			var h := rng.randf_range(ring[2], ring[3])
			var p: Vector3 = mid + Vector3(cos(a), 0, sin(a)) * (ring[0] + rng.randf_range(-120, 120))
			var wide := rng.randf_range(330, 520)
			k.ball(p, Vector3(wide, h, wide), ring[4], 8, 16)
	root.add_child(k.node(false, false))

static func _chateau_spot(t: Track) -> Transform3D:
	# à l'extérieur du virage du Château, dans l'axe de la ligne des arches
	var s := 350.0
	var p := t.center(s) + t.forward(s) * 185.0 + t.right(s) * 26.0
	p.y = t.cy[350] + 2.0
	return Transform3D(Basis(Vector3.UP, t.yaw_at(s) + 0.22), p)

static func _roofed(k: MeshKit, p: Vector3, sz: Vector3, roof: float, wall: Color, rc: Color, top := Vector2(0.55, 0.12)) -> void:
	k.box(p + Vector3(0, sz.y * 0.5, 0), sz, wall)
	k.box(p + Vector3(0, sz.y + 0.35, 0), Vector3(sz.x + 1.0, 0.7, sz.z + 1.0), Color("d9cfc0"))
	k.box(p + Vector3(0, sz.y + 0.7 + roof * 0.5, 0), Vector3(sz.x + 0.6, roof, sz.z + 0.6), rc, top)
	k.box(p + Vector3(0, sz.y + 0.72 + roof, 0), Vector3((sz.x + 0.6) * top.x + 0.5, 0.5, (sz.z + 0.6) * top.y + 0.5), SNOW)

static func _turret(k: MeshKit, p: Vector3, r: float, h: float, roof: float, wall: Color, rc: Color) -> void:
	k.cyl(p, p + Vector3.UP * h, r, r, 9, wall)
	k.cyl(p + Vector3.UP * h, p + Vector3.UP * (h + 0.7), r * 1.18, r * 1.18, 9, Color("d9cfc0"))
	k.cyl(p + Vector3.UP * (h + 0.7), p + Vector3.UP * (h + roof), r * 1.12, 0.0, 9, rc)
	k.cyl(p + Vector3.UP * (h + roof * 0.93), p + Vector3.UP * (h + roof + 2.0), 0.12, 0.05, 4, Color("e8c55a"))

static func _windows(k: MeshKit, p: Vector3, w: float, h: float, z: float, cols: int, rows: int) -> void:
	for i in cols:
		for j in rows:
			var q := p + Vector3((i + 0.5) / cols * w - w * 0.5, (j + 0.6) / rows * h, z)
			k.box(q, Vector3(1.15, 1.9, 0.3), Color("e6ddcf"))
			k.box(q + Vector3(0, 0, 0.12), Vector3(0.8, 1.5, 0.2), Color("ffd98a") if (i * 7 + j * 3) % 4 == 0 else Color("3c5068"))

static func _chateau(xf: Transform3D) -> Node3D:
	var k := MeshKit.new(0.025)
	var b := BRICK
	var g := COPPER
	k.cyl(Vector3(0, -60, 0), Vector3(0, -7, 0), 118, 72, 14, SNOW)   # cap Diamant
	k.box(Vector3(0, -5, 2), Vector3(116, 10, 52), STONE, Vector2(0.97, 0.94), SNOW)
	# ailes
	_roofed(k, Vector3(-28, 0, 0), Vector3(36, 20, 15), 10, b, g)
	_roofed(k, Vector3(28, 0, 0), Vector3(36, 20, 15), 10, b, g)
	_roofed(k, Vector3(-46, 0, 4), Vector3(13, 26, 20), 12, b.lightened(0.05), g, Vector2(0.2, 0.4))
	_roofed(k, Vector3(46, 0, 4), Vector3(13, 24, 20), 12, b.lightened(0.05), g, Vector2(0.2, 0.4))
	_windows(k, Vector3(-27, 1, 0), 26, 18, 7.6, 7, 5)
	_windows(k, Vector3(27, 1, 0), 26, 18, 7.6, 7, 5)
	_windows(k, Vector3(-46, 1, 0), 11, 24, 14.1, 3, 6)
	_windows(k, Vector3(46, 1, 0), 11, 22, 14.1, 3, 6)
	# donjon central
	_roofed(k, Vector3(0, 0, -1), Vector3(24, 48, 20), 19, b, g, Vector2(0.42, 0.12))
	_windows(k, Vector3(0, 2, 0), 19, 45, 9.1, 5, 11)
	k.box(Vector3(0, 40, 9.3), Vector3(24.6, 1.0, 1.0), Color("d9cfc0"))
	k.box(Vector3(0, 22, 9.3), Vector3(24.6, 0.8, 0.9), Color("d9cfc0"))
	for x in [-12.0, 12.0]:
		_turret(k, Vector3(x, 0, 9), 2.7, 47, 13, b.lightened(0.08), g)
		_turret(k, Vector3(x, 30, -11), 2.4, 18, 12, b.lightened(0.08), g)
	for x in [-6.0, 0.0, 6.0]:
		_roofed(k, Vector3(x, 49, 7.2), Vector3(3, 4.5, 3), 4, b, g, Vector2(0.0, 0.9))
	# lucarnes et tourelles des ailes
	for x in [-40.0, -34.0, -28.0, -22.0, -16.0, 16.0, 22.0, 28.0, 34.0, 40.0]:
		_roofed(k, Vector3(x, 20, 6.0), Vector3(2.6, 3.6, 3), 3.4, b, g, Vector2(0.0, 0.9))
	for x in [-52.0, -40.0, 40.0, 52.0]:
		_turret(k, Vector3(x, 0, 14), 2.2, 25, 11, b.lightened(0.08), g)
	for x in [-24.0, -12.0, 14.0, 30.0]:
		k.box(Vector3(x, 31, -3), Vector3(2.0, 8, 1.4), b.darkened(0.15))
	# corps avancé
	_roofed(k, Vector3(0, 0, 15), Vector3(18, 14, 14), 9, b.lightened(0.04), g, Vector2(0.5, 0.2))
	_windows(k, Vector3(0, 1, 7), 15, 12, 15.1, 4, 3)
	var n := k.node()
	n.transform = xf.scaled_local(Vector3.ONE * 1.12)
	return n

static func _frame(t: Track, s: float, d := 0.0) -> Transform3D:
	var c := t.center(s) + t.right(s) * d
	return Transform3D(Basis(Vector3.UP, t.yaw_at(s)), c)

static func _structures(t: Track) -> Node3D:
	var root := Node3D.new()
	var k := MeshKit.new()
	var wood := SledModels.WOOD
	# --- plateforme de départ en bois
	k.xf = _frame(t, 1.0)
	k.box(Vector3(0, 2.2, 2.5), Vector3(19, 5.5, 1.0), wood.darkened(0.15))
	k.box(Vector3(0, 5.2, 2.5), Vector3(19.6, 0.5, 1.8), SNOW)
	for x in [-9.6, 9.6]:
		k.cyl(Vector3(x, -14, 1.0), Vector3(x, 8, 1.0), 0.5, 0.4, 6, wood.darkened(0.2))
	k.xf = _frame(t, 20.0)
	for x in [-9.3, 9.3]:
		k.box(Vector3(x, 1.5, 0), Vector3(1.3, 11, 1.3), wood.darkened(0.1))
		k.box(Vector3(x, 7.6, 0), Vector3(1.9, 1.6, 1.9), SNOW, Vector2(0.1, 0.1))
	k.box(Vector3(0, 6.2, 0), Vector3(18, 2.2, 0.8), Color("c4262e"))
	k.box(Vector3(0, 7.45, 0), Vector3(18.4, 0.4, 1.1), SNOW)
	# contreforts de la glissade
	for i in 6:
		k.xf = _frame(t, 4.0 + i * 9.0)
		for x in [-10.6, 10.6]:
			k.cyl(Vector3(x, -12, 0), Vector3(x * 0.98, 0.2, 0), 0.35, 0.3, 5, wood.darkened(0.25))
	# --- Porte fortifiée au-dessus de la piste
	k.xf = _frame(t, 565.0).translated(Vector3.UP * 4.5)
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
	# --- Arche d'arrivée gonflable
	k.xf = _frame(t, Track.FINISH_S)
	var fw := t.half_width(Track.FINISH_S) + 1.0
	var pts := [Vector3(-fw - 0.6, -1, 0), Vector3(-fw - 0.6, 5.2, 0), Vector3(-fw + 2.6, 8.4, 0), Vector3(fw - 2.6, 8.4, 0), Vector3(fw + 0.6, 5.2, 0), Vector3(fw + 0.6, -1, 0)]
	k.tube(pts, 1.05, Color("2468c9"), 8)
	k.box(Vector3(0, 8.5, 0), Vector3(fw * 1.55, 2.3, 2.3), Color.WHITE)
	for i in 12:
		for j in 2:
			k.box(Vector3((i - 5.5) * fw * 0.128, 6.95 - j * 0.55, 1.2), Vector3(fw * 0.128, 0.55, 0.12), Color("20242b") if (i + j) % 2 == 0 else Color.WHITE)
	# --- matelas de sécurité
	for i in 9:
		k.xf = _frame(t, t.length - 5.0, (i - 4) * 2.3)
		var y := t.height(t.length - 5.0, (i - 4) * 2.0) - t.cy[t.length - 5]
		k.box(Vector3(0, y + 0.9, 0), Vector3(2.2, 2.4, 0.9), Color("e5322d") if i % 2 == 0 else Color("2f7fe0"), Vector2(0.96, 0.85))
	# --- garde-neige orange dans la première berme
	for i in 26:
		var s := 160.0 + i * 3.0
		k.xf = _frame(t, s, -t.half_width(s) - 1.4)
		var y := t.height(s, -t.half_width(s)) - t.cy[int(s)] + 1.4
		k.cyl(Vector3(0, y - 0.6, 0), Vector3(0, y + 1.5, 0), 0.07, 0.07, 4, wood.darkened(0.2))
		k.box(Vector3(0, y + 0.8, -1.5), Vector3(0.05, 0.9, 2.9), Color("ff7a1f"))
	root.add_child(k.node())
	return root

## Chute Montmorency gelée : orgues de glace de chaque côté du méga plongeon.
static func _montmorency(root: Node3D, t: Track) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 83
	var k := MeshKit.new(0.05)
	var cols := [Color("7cc8ea"), Color("a5def3"), Color("5fb2de"), Color("cfeffa")]
	for i in 150:
		var s := rng.randf_range(Track.FALL_A + 4.0, Track.FALL_A + 104.0)
		var side := -1.0 if i % 2 == 0 else 1.0
		var off := t.half_width(s) + rng.randf_range(6.0, 34.0)
		var p := t.center(s) + t.right(s) * side * off
		var r := rng.randf_range(1.2, 3.4)
		var h := rng.randf_range(5.0, 13.0) + (off - 14.0) * 0.55
		var c: Color = cols[rng.randi() % 4]
		k.cyl(p + Vector3(0, -14, 0), p + Vector3(0, h * 0.55, 0), r * 1.25, r, 6, c)
		k.cyl(p + Vector3(0, h * 0.55, 0), p + Vector3(rng.randf_range(-0.6, 0.6), h, 0), r, r * 0.12, 6, c.lightened(0.25))
	# portique d'entrée
	k.xf = _frame(t, Track.FALL_A - 14.0)
	var w := t.half_width(Track.FALL_A - 14.0) + 1.6
	for x in [-w, w]:
		k.box(Vector3(x, 1.0, 0), Vector3(1.1, 16, 1.1), SledModels.WOOD.darkened(0.15))
	k.box(Vector3(0, 8.2, 0), Vector3(w * 2.0 + 1.6, 2.2, 0.7), Color("2468c9"))
	k.box(Vector3(0, 9.45, 0), Vector3(w * 2.0 + 2.0, 0.4, 1.0), SNOW)
	_label(root, k.xf * Transform3D(Basis(), Vector3(0, 8.2, 0.38)), "CHUTE MONTMORENCY", 1.55, Color.WHITE)
	root.add_child(k.node())

## Tunnel de glace, éclairé par des anneaux lumineux.
static func _tunnel(root: Node3D, t: Track) -> void:
	var k := MeshKit.new(0.06)
	var g := MeshKit.new(0.0)
	var n := 12
	var P := func(s: float, i: int, grow: float) -> Vector3:
		var a := PI * i / n
		var w := t.half_width(s) + 1.0 + grow
		return t.center(s) + t.right(s) * (-cos(a) * w) + Vector3.UP * (sin(a) * (9.0 + grow) - 1.0)
	var s := Track.TUNNEL_A
	while s < Track.TUNNEL_B - 0.1:
		var mid := t.center(s + 2.0)
		for i in n:
			var c := Color("6fc0e6").lerp(Color("b9e8f7"), float((i * 5 + int(s)) % 7) / 6.0)
			var a: Vector3 = P.call(s, i, 0.0)
			var b: Vector3 = P.call(s, i + 1, 0.0)
			var d: Vector3 = P.call(s + 4.0, i + 1, 0.0)
			var e: Vector3 = P.call(s + 4.0, i, 0.0)
			k.quad(a, b, d, e, c, (a + d) * 0.5 + ((a + d) * 0.5 - mid) * 2.0)
			k.quad(P.call(s, i, 1.6), P.call(s, i + 1, 1.6), P.call(s + 4.0, i + 1, 1.6), P.call(s + 4.0, i, 1.6), SNOW, mid)
			if s == Track.TUNNEL_A or s + 4.0 >= Track.TUNNEL_B:
				var q := s if s == Track.TUNNEL_A else s + 4.0
				var back := t.forward(s) * (6.0 if s == Track.TUNNEL_A else -6.0)
				k.quad(P.call(q, i, 0.0), P.call(q, i + 1, 0.0), P.call(q, i + 1, 1.6), P.call(q, i, 1.6), Color("d8f1fa"), t.center(q) + Vector3.UP * 4.0 + back)
		s += 4.0
	var cols := [Color("8fe4ff"), Color("ffd23c"), Color("ff8fd0"), Color("8be36b")]
	for q in 7:
		var ring := []
		for i in n + 1:
			ring.append(P.call(Track.TUNNEL_A + 4.0 + q * 8.0, i, -0.25))
		g.tube(ring, 0.13, cols[q % 4], 5)
	root.add_child(k.node())
	root.add_child(g.node(true, false))

static func _houses(t: Track) -> Node3D:
	var k := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var walls := [Color("d9cdb8"), Color("b9b3a8"), Color("c86f4e"), Color("e9dfc9"), Color("8fa9b8"), Color("e0b45c")]
	var roofs := [Color("c23b30"), Color("3f7f6c"), Color("2f5f94"), Color("7a4a34"), Color("d1572f")]
	for side in [-1.0, 1.0]:
		var s := 700.0
		while s < 838.0:
			var w := rng.randf_range(7.5, 10.5)
			var h := rng.randf_range(6.5, 10.0)
			var dep := 8.0
			var off := t.half_width(s) + 4.6 + dep * 0.5
			var lift := t.height(s, side * t.half_width(s)) - t.center_y(s)
			k.xf = _frame(t, s, side * off).translated(Vector3.UP * maxf(0.0, lift - 1.0)) * Transform3D(Basis(Vector3.UP, -side * PI / 2), Vector3.ZERO)
			var wc: Color = walls[rng.randi() % walls.size()]
			var rc: Color = roofs[rng.randi() % roofs.size()]
			k.box(Vector3(0, h * 0.5 - 8, 0), Vector3(w, h + 16, dep), wc)
			var rh := rng.randf_range(3.6, 5.0)
			k.box(Vector3(0, h + rh * 0.5, 0), Vector3(w + 0.7, rh, dep + 1.1), rc, Vector2(0.96, 0.02))
			k.box(Vector3(0, h + rh * 0.78, 0), Vector3(w + 0.8, rh * 0.52, (dep + 1.1) * 0.56), SNOW, Vector2(0.97, 0.03))
			k.box(Vector3(w * 0.36, h + rh * 0.8, -1.2), Vector3(1.0, 3.4, 1.2), STONE, Vector2.ONE, SNOW)
			for i in 3:
				for j in 2:
					var p := Vector3((i - 1) * w * 0.29, 2.2 + j * (h - 3.0) * 0.55, dep * 0.5)
					if i == 1 and j == 0:
						k.box(p - Vector3(0, 0.6, 0), Vector3(1.3, 2.8, 0.2), rc.darkened(0.2))
						continue
					k.box(p, Vector3(1.35, 1.7, 0.18), Color.WHITE)
					k.box(p + Vector3(0, 0, 0.06), Vector3(1.0, 1.35, 0.18), Color("ffd98a") if rng.randf() < 0.55 else Color("3c5068"))
					for x in [-0.88, 0.88]:
						k.box(p + Vector3(x, 0, 0.02), Vector3(0.36, 1.7, 0.16), rc)
			for x in [-1.0, 1.0]:   # lucarnes
				k.box(Vector3(x * w * 0.22, h + 1.3, dep * 0.33), Vector3(1.5, 1.9, 2.2), wc, Vector2.ONE)
				k.box(Vector3(x * w * 0.22, h + 2.7, dep * 0.33), Vector3(1.9, 1.0, 2.5), SNOW, Vector2(0.0, 1.0))
				k.box(Vector3(x * w * 0.22, h + 1.3, dep * 0.33 + 1.1), Vector3(0.8, 1.1, 0.12), Color("ffd98a"))
			s += w + rng.randf_range(0.6, 2.0)
	return k.node()

static func _lights(root: Node3D, t: Track) -> void:
	var g := MeshKit.new(0.0)
	var k := MeshKit.new()
	var cols := [Color("ffd23c"), Color("ff5a4a"), Color("5fd4ff"), Color("8be36b"), Color("ff8fd0")]
	# arches lumineuses du Carnaval
	for a in 6:
		var s := 256.0 + a * 13.0
		var w := t.half_width(s) + 1.2
		k.xf = _frame(t, s)
		g.xf = k.xf
		var path := []
		for i in 13:
			var q := PI * i / 12.0
			path.append(Vector3(-cos(q) * w, sin(q) * 8.2 - 0.5, 0))
		k.tube(path, 0.22, Color("e9f2fa"), 6)
		for i in 25:
			var q := PI * i / 24.0
			g.ball(Vector3(-cos(q) * (w - 0.35), sin(q) * 7.85 - 0.5, 0.0), Vector3.ONE * 0.24, cols[(i + a) % 5], 3, 6)
	# guirlandes entre les maisons
	for a in 8:
		var s := 704.0 + a * 17.0
		var w := t.half_width(s) + 4.8
		k.xf = _frame(t, s)
		g.xf = k.xf
		var path := []
		for i in 13:
			var x := i / 6.0 - 1.0
			path.append(Vector3(x * w, 12.0 + 3.0 * x * x, 0))
			if i > 0 and i < 12:
				g.ball(Vector3(x * w, 11.75 + 3.0 * x * x, 0), Vector3.ONE * 0.2, cols[(i + a) % 5], 3, 6)
		k.tube(path, 0.035, Color("20242b"), 3)
	root.add_child(g.node(true, false))
	root.add_child(k.node())

static func _fir_mesh(sn: bool, simple := false) -> ArrayMesh:
	var k := MeshKit.new(0.05)
	var gr := Color("2f6b52")
	k.cyl(Vector3(0, -1.5, 0), Vector3(0, 1.4, 0), 0.32, 0.26, 5, Color("5a3b22"))
	if simple:
		k = MeshKit.new(0.05)
		for i in 2:
			var y := 1.0 + i * 3.1
			var r := 2.0 - i * 0.92
			k.cyl(Vector3(0, y, 0), Vector3(0, y + 3.9, 0), r, 0.12, 5, gr.lightened(0.05).lerp(SNOW, 0.12 if sn else 0.0))
			if sn:
				k.cyl(Vector3(0, y + 1.3, 0), Vector3(0, y + 3.95, 0), r * 0.80, 0.10, 5, SNOW)
		return k.build()
	for i in 4:
		var y := 1.0 + i * 1.55
		var r := 2.15 - i * 0.46
		k.cyl(Vector3(0, y, 0), Vector3(0, y + 2.3, 0), r, 0.12, 7, gr.lightened(i * 0.04))
		if sn:
			k.cyl(Vector3(0.0, y + 0.62, 0), Vector3(0.0, y + 2.36, 0), r * 0.80, 0.10, 7, SNOW)
	return k.build()

static func _multi(root: Node3D, mesh: Mesh, xfs: Array, cols: Array = []) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not cols.is_empty()
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
		if not cols.is_empty():
			mm.set_instance_color(i, cols[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = MeshKit.material()
	root.add_child(mi)
	return mi

static func _forest(root: Node3D, t: Track, ch: Vector3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var groups := {}
	for i in 2900:
		var s := rng.randf_range(0, t.length - 1)
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var far := rng.randf_range(20.0, 120.0) if rng.randf() < 0.6 else rng.randf_range(17.0, 34.0)
		if s > 690 and s < 862:
			far += 14.0
		if side > 0 and s > Track.RAMP_A - 30 and s < Track.RAMP_B + 40:
			far += 6.0
		var p := t.center(s) + t.right(s) * side * far
		if Vector2(p.x - ch.x, p.z - ch.z).length() < 122.0:
			continue
		var ok := not (s > Track.FALL_A and s < Track.FALL_A + 110.0 and far < 46.0)
		for j in range(0, t.length, 8):
			if Vector2(p.x - t.cx[j], p.z - t.cz[j]).length() < 16.5:
				ok = false
				break
		if not ok:
			continue
		p.y = t.terrain_y(p.x, p.z) - 0.6
		var sc := rng.randf_range(0.8, 1.75)
		var key := "%d_%d_%d" % [floori(p.x / 130.0), floori(p.z / 130.0), int(rng.randf() < 0.85)]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * rng.randf_range(0.9, 1.25), sc)), p))
	var rocks := []
	for i in 260:
		var s := rng.randf_range(0, t.length - 1)
		var p := t.center(s) + t.right(s) * (1.0 if rng.randf() < 0.5 else -1.0) * rng.randf_range(19.0, 60.0)
		var ok := (s < 680.0 or s > 880.0)
		for j in range(0, t.length, 8):
			if Vector2(p.x - t.cx[j], p.z - t.cz[j]).length() < 18.5:
				ok = false
		if ok:
			p.y = t.terrain_y(p.x, p.z)
			rocks.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(rng.randf_range(1.5, 4.0), rng.randf_range(1.2, 4.0), rng.randf_range(1.5, 3.5))), p))
	var rk := MeshKit.new(0.05)
	rk.ball(Vector3.ZERO, Vector3.ONE, Color("77808c"), 4, 6, -0.4)
	rk.ball(Vector3(0, 0.12, 0), Vector3(0.93, 0.97, 0.93), SNOW, 3, 6, 0.42)
	_multi(root, rk.build(), rocks)
	var a := _fir_mesh(true)
	var b := _fir_mesh(false)
	# loin de la caméra : sapins simplifiés et sans ombre (4 vues à dessiner en écran partagé)
	var a2 := _fir_mesh(true, true)
	var b2 := _fir_mesh(false, true)
	for key in groups:
		var sn: bool = key.ends_with("1")
		_multi(root, a if sn else b, groups[key]).visibility_range_end = 165.0
		var lo := _multi(root, a2 if sn else b2, groups[key])
		lo.visibility_range_begin = 165.0
		lo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _crowd(root: Node3D, t: Track) -> void:
	# corps teinté par instance (blanc -> couleur), tuque à pompon
	var k := MeshKit.new()
	k.cyl(Vector3(0, 0, 0), Vector3(0, 0.95, 0), 0.32, 0.22, 7, Color.WHITE)
	for x in [-1.0, 1.0]:
		k.tube([Vector3(x * 0.2, 0.85, 0), Vector3(x * 0.5, 1.25, 0.05)], 0.085, Color("e8e8e8"), 5)
	k.cyl(Vector3(0, 1.3, 0), Vector3(0, 1.62, 0), 0.24, 0.12, 7, Color.WHITE)
	k.ball(Vector3(0, 1.70, 0), Vector3.ONE * 0.10, Color.WHITE, 3, 6)
	var body := k.build()
	var f := MeshKit.new()
	f.ball(Vector3(0, 1.17, 0), Vector3.ONE * 0.21, SledModels.SKIN, 4, 7)
	var face := f.build()
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var pal := [Color("e5322d"), Color("2f7fe0"), Color("ffc93c"), Color("35b04a"), Color("ff7a1f"), Color("9a5fd0"), Color("26a5a5"), Color("f27aa8")]
	for z in [[14, 58, 40], [120, 235, 60], [250, 345, 70], [355, 460, 40], [612, 690, 40], [700, 850, 80], [985, 1090, 34], [1288, 1370, 46], [1425, 1545, 34], [1690, 1845, 130]]:
		var xfs := []   # une foule par zone : invisible et immobile quand elle est loin
		var cols := []
		for i in z[2]:
			var s := rng.randf_range(z[0], z[1])
			var side := 1.0 if rng.randf() < 0.5 else -1.0
			var e := t.half_width(s) if side < 0 else t.right_edge(s)
			var off := rng.randf_range(1.2, 2.9)
			var p := t.center(s) + t.right(s) * side * (e + off)
			p.y = t.height(s, side * e) + 1.35
			var sc := rng.randf_range(0.95, 1.35)
			xfs.append(Transform3D(Basis(Vector3.UP, t.yaw_at(s) - side * PI / 2 + PI).scaled(Vector3.ONE * sc), p))
			cols.append(pal[rng.randi() % pal.size()])
		var crowd := Crowd.new()
		root.add_child(crowd)
		crowd.a = _multi(crowd, body, xfs, cols)
		crowd.b = _multi(crowd, face, xfs)
		crowd.a.visibility_range_end = 330.0
		crowd.b.visibility_range_end = 220.0
		crowd.b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		crowd.base = xfs

static func _label(root: Node3D, xf: Transform3D, text: String, size: float, col: Color) -> void:
	var l := Label3D.new()
	l.text = text
	l.font = load(FONT)
	l.font_size = 160
	l.pixel_size = size / 160.0
	l.outline_size = 0
	l.modulate = col
	l.transform = xf
	l.double_sided = false
	root.add_child(l)

static func _signs(root: Node3D, t: Track) -> void:
	_label(root, _frame(t, 20.0) * Transform3D(Basis(), Vector3(0, 6.2, 0.43)), "VIEUX-QUÉBEC", 1.9, Color.WHITE)
	_label(root, _frame(t, Track.FINISH_S) * Transform3D(Basis(), Vector3(0, 8.5, 1.18)), "ARRIVÉE", 2.1, Color("1d2a3d"))
	_label(root, _frame(t, 565.0) * Transform3D(Basis(), Vector3(0, 15.4, 2.85)), "PORTE SAINT-LOUIS", 1.3, Color("2b2f36"))
	# panneau du raccourci
	var k := MeshKit.new()
	var s := Track.RAMP_A - 6.0
	k.xf = _frame(t, s, t.right_edge(s) + 1.6)
	k.box(Vector3(0, 2.6, 0), Vector3(0.25, 5, 0.25), SledModels.WOOD.darkened(0.2))
	k.box(Vector3(0, 4.6, 0.15), Vector3(4.6, 1.5, 0.2), Color("ff7a1f"))
	root.add_child(k.node())
	_label(root, k.xf * Transform3D(Basis(), Vector3(0, 4.6, 0.28)), "REMPARTS", 0.95, Color.WHITE)
	# chevrons de virage
	var c := MeshKit.new(0.0)
	for z in [[156, 240, -1.0], [356, 462, 1.0], [700, 748, 1.0], [755, 802, -1.0], [990, 1092, -1.0], [1426, 1546, 1.0]]:
		var q: int = z[0]
		while q < z[1]:
			var side: float = z[2]
			var ss := float(q)
			c.xf = _frame(t, ss, side * (t.half_width(ss) + 1.6)) * Transform3D(Basis(Vector3.UP, -side * 0.9), Vector3(0, t.height(ss, side * t.half_width(ss)) - t.center_y(ss) + 2.2, 0))
			c.box(Vector3.ZERO, Vector3(2.4, 1.5, 0.12), Color("ffc93c"))
			for e in 2:
				var x := (e - 0.5) * 0.9
				var h := -side * -1.0
				for m in [-1.0, 1.0]:
					var o := c.xf
					c.xf = o * Transform3D(Basis(Vector3.BACK, m * h * 0.75), Vector3(x, m * 0.27, 0.09))
					c.box(Vector3.ZERO, Vector3(0.24, 0.80, 0.06), Color("1d2a3d"))
					c.xf = o
			q += 14
	root.add_child(c.node())
