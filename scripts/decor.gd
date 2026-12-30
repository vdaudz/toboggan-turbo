class_name Decor
extends RefCounted
## Pièces low-poly communes à toutes les pistes : objets de course, ciel, forêt, foule, arrivée.
## Les décors propres à chaque piste sont dans quebec.gd, montreal.gd, etc.

const SNOW := Color("f1f7fc")
const STONE := Color("8d939c")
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

static func obstacle(kind: String, sd := 0) -> Node3D:
	if kind == "snowman":
		return snowman()
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var k := MeshKit.new(0.05)
	match kind:
		"bin":   # bacs de recyclage et sac oublié
			for i in 2:
				var x := -0.45 + i * 0.95
				var c := Color("2f7d4f") if i == 0 else Color("2468c9")
				k.box(Vector3(x, 0.62, 0), Vector3(0.78, 1.15, 0.8), c, Vector2(1.12, 1.12))
				k.box(Vector3(x, 1.25, 0.03), Vector3(0.98, 0.12, 1.0), c.darkened(0.2), Vector2.ONE, SNOW)
				for z in [-0.3, 0.3]:
					k.cyl(Vector3(x + z - 0.05, 0.12, 0.42), Vector3(x + z + 0.05, 0.12, 0.42), 0.14, 0.14, 7, Color("20242b"))
		"fir":
			var m := MeshInstance3D.new()
			m.mesh = _fir_mesh(true)
			m.material_override = MeshKit.material()
			m.scale = Vector3.ONE * rng.randf_range(0.85, 1.15)
			return m
		"crag":   # îlot de roc : une dizaine de blocs serrés, neige sur les vires
			var c := Color("6b625c")
			for i in 11:
				var a := i * 2.4
				var far := 0.0 if i == 0 else rng.randf_range(1.6, 3.4)
				var p := Vector3(cos(a) * far, 0, sin(a) * far * 0.9)
				var h := rng.randf_range(6.0, 7.6) if i == 0 else rng.randf_range(1.6, 5.4) * (1.2 - far * 0.16)
				var r := rng.randf_range(1.9, 2.4) if i == 0 else rng.randf_range(1.0, 1.9)
				var tilt := Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.5, 0.5))
				k.loft([p - Vector3.UP * 3.0, p + Vector3.UP * h * 0.45, p + tilt + Vector3.UP * h * 0.85, p + tilt * 1.4 + Vector3.UP * h], [r * 1.25, r, r * 0.8, r * 0.4], 6, c.lerp(c.darkened(0.35), rng.randf()), Vector3.FORWARD, 0.8)
				k.ball(p + tilt * 1.3 + Vector3.UP * h * 0.95, Vector3(r * 0.66, r * 0.3, r * 0.66), SNOW, 3, 6)
			k.ball(Vector3(0, -0.5, 0.8), Vector3(5.2, 1.5, 5.0), SNOW, 4, 10)
			return k.fixed()
		_:   # rocher coiffé de neige
			var c := Color("6d7480").lerp(Color("59606d"), rng.randf())
			for i in 3:
				var a := i * 2.2 + rng.randf()
				var r := rng.randf_range(1.0, 1.35) if i == 0 else rng.randf_range(0.6, 0.95)
				var p := Vector3.ZERO if i == 0 else Vector3(cos(a), 0, sin(a) * 0.7) * 1.05
				var h := r * rng.randf_range(1.2, 1.6)
				k.ball(p, Vector3(r, h, r), c.lightened(rng.randf() * 0.08), 4, 6, -0.3)
				k.ball(p + Vector3(0, 0.1, 0), Vector3(r * 0.92, h * 0.98, r * 0.92), SNOW, 3, 6, 0.55)
			return k.fixed()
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


## Ciel et lumière. `look` remplace ce qu'il faut de l'ambiance par défaut (fin de journée rosée).
static func sky(root: Node3D, look := {}) -> void:
	var env := Environment.new()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/sky.gdshader")
	for q in ["zenith", "mid", "low", "below", "cloud_a", "cloud_b", "cloud", "glow"]:
		if look.has(q):
			sm.set_shader_parameter(q, look[q])
	var sky := Sky.new()
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = look.get("ambient", Color("c3bbe6"))
	env.ambient_light_energy = look.get("ambient_e", 0.84)
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.fog_enabled = true
	env.fog_light_color = look.get("fog", Color("e6b4ae"))
	env.fog_density = look.get("fog_d", 0.0007)
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = look.get("sun_rot", Vector3(-24, -118, 0))
	sun.light_color = look.get("sun", Color("ffc79a"))
	sun.light_energy = look.get("sun_e", 0.62)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 110.0
	sun.directional_shadow_split_1 = 0.22
	sun.shadow_blur = 0.8
	sun.shadow_bias = 0.06
	root.add_child(sun)


static func _frame(t: Track, s: float, d := 0.0) -> Transform3D:
	var c := t.center(s) + t.right(s) * d
	return Transform3D(Basis(Vector3.UP, t.yaw_at(s)), c)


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

## Forêt et rochers. Options : n, rocks (nombres), seed, snowy (part de sapins enneigés), out (zones
## interdites [centre, rayon]), back(s, side) recul supplémentaire en m, ok(s, side, far, p), rock_ok(s, p).
static func forest(root: Node3D, t: Track, o := {}) -> void:
	var out: Array = o.get("out", [])
	var back: Callable = o.get("back", func(_s, _side): return 0.0)
	var allowed: Callable = o.get("ok", func(_s, _side, _far, _p): return true)
	var rock_ok: Callable = o.get("rock_ok", func(_s, _p): return true)
	var snowy: float = o.get("snowy", 0.85)
	var size: float = o.get("size", 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = o.get("seed", 12)
	var groups := {}
	for i in int(o.get("n", 3300)):
		var s := rng.randf_range(0, t.length - 1)
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var far := rng.randf_range(20.0, 120.0) if rng.randf() < 0.6 else rng.randf_range(17.0, 34.0)
		far += back.call(s, side) + maxf(0.0, t.half_width(s) - 10.0)
		var p := t.center(s) + t.right(s) * side * far
		if _inside(p, out):
			continue
		var ok: bool = allowed.call(s, side, far, p)
		for j in range(0, t.length, 8):
			if Vector2(p.x - t.cx[j], p.z - t.cz[j]).length() < 16.5 + maxf(0.0, t.hw[j] - 10.0):
				ok = false
				break
		if not ok:
			continue
		p.y = t.terrain_y(p.x, p.z) - 0.6
		var sc := rng.randf_range(0.8, 1.75) * size
		var key := "%d_%d_%d" % [floori(p.x / 130.0), floori(p.z / 130.0), int(rng.randf() < snowy)]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * rng.randf_range(0.9, 1.25), sc)), p))
	var rocks := []
	for i in int(o.get("rocks", 260)):
		var s := rng.randf_range(0, t.length - 1)
		var p := t.center(s) + t.right(s) * (1.0 if rng.randf() < 0.5 else -1.0) * (rng.randf_range(19.0, 60.0) + maxf(0.0, t.half_width(s) - 10.0))
		var ok: bool = not _inside(p, out) and rock_ok.call(s, p)
		for j in range(0, t.length, 8):
			if Vector2(p.x - t.cx[j], p.z - t.cz[j]).length() < 18.5 + maxf(0.0, t.hw[j] - 10.0):
				ok = false
		if ok:
			p.y = t.terrain_y(p.x, p.z)
			rocks.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(rng.randf_range(1.5, 4.0), rng.randf_range(1.2, 4.0), rng.randf_range(1.5, 3.5))), p))
	var rk := MeshKit.new(0.05)
	rk.ball(Vector3.ZERO, Vector3.ONE, Color("77808c"), 4, 6, -0.4)
	rk.ball(Vector3(0, 0.12, 0), Vector3(0.93, 0.97, 0.93), SNOW, 3, 6, 0.42)
	_multi(root, rk.build(), rocks).material_override = MeshKit.DECOR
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

static func _inside(p: Vector3, out: Array) -> bool:
	for o in out:
		if Vector2(p.x - o[0].x, p.z - o[0].z).length() < o[1]:
			return true
	return false

## Passants : [transformations] -> deux multimeshes (vêtements teintés, visages).
static func people(root: Node3D, xfs: Array, rng: RandomNumberGenerator) -> Array:
	var cols := []
	for i in xfs.size():
		cols.append(PALETTE[rng.randi() % PALETTE.size()])
	var a := _multi(root, _body(), xfs, cols)
	var b := _multi(root, _face(), xfs)
	a.visibility_range_end = 330.0
	b.visibility_range_end = 220.0
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return [a, b]

static func _body() -> ArrayMesh:
	# corps teinté par instance (blanc -> couleur), tuque à pompon
	var k := MeshKit.new()
	k.cyl(Vector3(0, 0, 0), Vector3(0, 0.95, 0), 0.32, 0.22, 7, Color.WHITE)
	for x in [-1.0, 1.0]:
		k.tube([Vector3(x * 0.2, 0.85, 0), Vector3(x * 0.5, 1.25, 0.05)], 0.085, Color("e8e8e8"), 5)
	k.cyl(Vector3(0, 1.3, 0), Vector3(0, 1.62, 0), 0.24, 0.12, 7, Color.WHITE)
	k.ball(Vector3(0, 1.70, 0), Vector3.ONE * 0.10, Color.WHITE, 3, 6)
	return k.build()

static func _face() -> ArrayMesh:
	var f := MeshKit.new()
	f.ball(Vector3(0, 1.17, 0), Vector3.ONE * 0.21, SledModels.SKIN, 4, 7)
	return f.build()

const PALETTE := [Color("e5322d"), Color("2f7fe0"), Color("ffc93c"), Color("35b04a"), Color("ff7a1f"), Color("9a5fd0"), Color("26a5a5"), Color("f27aa8")]

## Spectateurs le long de la piste : zones [s0, s1, nombre] ; `folk` = promeneurs [position, cap].
static func crowd(root: Node3D, t: Track, folk: Array, zones: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var walk := []   # promeneurs
	for q in folk:
		walk.append(Transform3D(Basis(Vector3.UP, q[1]).scaled(Vector3.ONE * rng.randf_range(0.95, 1.3)), q[0]))
	people(root, walk, rng)
	for z in zones:
		var xfs := []   # une foule par zone : invisible et immobile quand elle est loin
		for i in z[2]:
			var s := rng.randf_range(z[0], z[1])
			var side := 1.0 if rng.randf() < 0.5 else -1.0
			var e := t.half_width(s) if side < 0 else t.right_edge(s)
			var off := rng.randf_range(1.2, 2.9)
			var p := t.center(s) + t.right(s) * side * (e + off)
			p.y = t.height(s, side * e) + 1.35
			var lip := smoothstep(0.15, 0.6, t.bank_at(s) * side)
			if lip > 0.0:   # derrière la lèvre d'une paroi : la foule recule et laisse la place aux sauts
				p += t.right(s) * side * 3.2 * lip
				p.y -= lip * (1.7 + 0.7 * off)
			var sc := rng.randf_range(0.95, 1.35)
			xfs.append(Transform3D(Basis(Vector3.UP, t.yaw_at(s) - side * PI / 2 + PI).scaled(Vector3.ONE * sc), p))
		var fans := Crowd.new()
		root.add_child(fans)
		var two := people(fans, xfs, rng)
		fans.a = two[0]
		fans.b = two[1]
		fans.base = xfs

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

## Plateforme de départ en bois, sur pilotis.
static func start_deck(root: Node3D, t: Track) -> void:
	var k := MeshKit.new()
	var wood := SledModels.WOOD
	# --- plateforme de départ en bois
	k.xf = _frame(t, 1.0)
	k.box(Vector3(0, 2.2, 2.5), Vector3(19, 5.5, 1.0), wood.darkened(0.15))
	k.box(Vector3(0, 5.2, 2.5), Vector3(19.6, 0.5, 1.8), SNOW)
	for x in [-9.6, 9.6]:
		k.cyl(Vector3(x, -14, 1.0), Vector3(x, 8, 1.0), 0.5, 0.4, 6, wood.darkened(0.2))
	# contreforts de la plateforme
	for i in 3:
		k.xf = _frame(t, 4.0 + i * 9.0)
		for x in [-10.6, 10.6]:
			k.cyl(Vector3(x, -12, 0), Vector3(x * 0.98, 0.2, 0), 0.35, 0.3, 5, wood.darkened(0.25))
	root.add_child(k.fixed())

## Arche d'arrivée gonflable et matelas de sécurité.
static func finish_arch(root: Node3D, t: Track, col := Color("2468c9")) -> void:
	var k := MeshKit.new()
	# --- Arche d'arrivée gonflable
	k.xf = _frame(t, t.course.finish_s)
	var fw := t.half_width(t.course.finish_s) + 1.0
	var pts := [Vector3(-fw - 0.6, -1, 0), Vector3(-fw - 0.6, 5.2, 0), Vector3(-fw + 2.6, 8.4, 0), Vector3(fw - 2.6, 8.4, 0), Vector3(fw + 0.6, 5.2, 0), Vector3(fw + 0.6, -1, 0)]
	k.tube(pts, 1.05, col, 8)
	k.box(Vector3(0, 8.5, 0), Vector3(fw * 1.55, 2.3, 2.3), Color.WHITE)
	for i in 12:
		for j in 2:
			k.box(Vector3((i - 5.5) * fw * 0.128, 6.95 - j * 0.55, 1.2), Vector3(fw * 0.128, 0.55, 0.12), Color("20242b") if (i + j) % 2 == 0 else Color.WHITE)
	# --- matelas de sécurité
	for i in 9:
		k.xf = _frame(t, t.length - 5.0, (i - 4) * 2.3)
		var y := t.height(t.length - 5.0, (i - 4) * 2.0) - t.cy[t.length - 5]
		k.box(Vector3(0, y + 0.9, 0), Vector3(2.2, 2.4, 0.9), Color("e5322d") if i % 2 == 0 else Color("2f7fe0"), Vector2(0.96, 0.85))
	root.add_child(k.node())
	_label(root, _frame(t, t.course.finish_s) * Transform3D(Basis(), Vector3(0, 8.5, 1.18)), "ARRIVÉE", 2.1, Color("1d2a3d"))

## Chevrons de virage : [s0, s1, côté]
static func chevrons(root: Node3D, t: Track, zones: Array) -> void:
	var c := MeshKit.new(0.0)
	for z in zones:
		var q: int = z[0]
		while q < z[1]:
			var side: float = z[2]
			var ss := float(q)
			c.xf = _frame(t, ss, side * (t.half_width(ss) + 6.0)) * Transform3D(Basis(Vector3.UP, -side * 0.9), Vector3(0, t.height(ss, side * t.half_width(ss)) - t.center_y(ss) + 0.9, 0))
			c.box(Vector3.ZERO, Vector3(2.4, 1.5, 0.12), Color("ffc93c"))
			for e in 2:
				var x := (e - 0.5) * 0.9
				var h := -side * -1.0
				for m in [-1.0, 1.0]:
					var o := c.xf
					c.xf = o * Transform3D(Basis(Vector3.BACK, m * h * 0.75), Vector3(x, m * 0.27, 0.09))
					c.box(Vector3.ZERO, Vector3(0.24, 0.80, 0.06), Color("1d2a3d"))
					c.xf = o
			q += 21
	root.add_child(c.node())
