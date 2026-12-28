class_name Charlevoix
extends Scenery
## Le Massif de Charlevoix : grand ciel bleu, sapins serrés, télécabine et, partout en contrebas,
## le Saint-Laurent chargé de glaces, ses baleines, ses traversiers et ses cargos.

var water := 0.0

func build() -> void:
	Decor.sky(root, {zenith = Color("1d6fc4"), mid = Color("6fb2e6"), low = Color("cfe4f2"), below = Color("b9d4e8"), cloud_a = Vector3(0.62, 0.74, 0.88), cloud_b = Vector3(1.0, 1.0, 1.0), cloud = 0.55,
		glow = Vector3(1.0, 0.90, 0.70), ambient = Color("a9cdf2"), ambient_e = 0.60, fog = Color("b9d4e8"), fog_d = 0.0006, sun_rot = Vector3(-34, 125, 0), sun = Color("fff0d8"), sun_e = 0.50})
	water = t.cy[t.length - 1] - 9.0
	_river()
	Decor.finish_arch(root, t, Color("1668b8"))
	_parts([_summit, _beach, _far_shore, _gondola, _massif, _village, _church, _fields])
	_boats()
	_whales()
	_skiers(150.0, 2170.0, 22)
	var dry := func(s: float, side: float, far: float, p: Vector3) -> bool:
		if s > CourseCharlevoix.VILLAGE_A - 5.0 and (side > 0.0 or far < 150.0):   # village et plage dégagés
			return false
		return t.terrain_y(p.x, p.z) > water + 2.0
	Decor.forest(root, t, {n = 3500, rocks = 130, seed = 4, snowy = 0.55, size = 1.15, out = [[_at(0.0).origin, 34.0], [_end(90.0) - t.right(t.length - 1) * 50.0, 120.0]], ok = dry})
	_birches()
	_slope()
	_lit_firs()
	_halos()
	Decor.crowd(root, t, folk, [[8, 58, 50], [205, 345, 22], [600, 770, 26], [970, 1130, 26], [1820, 1845, 14], [2035, 2175, 26], [2230, 2290, 30], [2330, 2500, 120]])
	Decor.chevrons(root, t, [[600, 770, -1.0], [970, 1128, 1.0], [1600, 1754, -1.0]])

func _end(m: float) -> Vector3:
	var e := t.length - 1.0
	return t.center(e) + t.forward(e) * m

func _river() -> void:
	_plain(water, Color.WHITE)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/floes.gdshader")
	(root.get_child(root.get_child_count() - 1) as MeshInstance3D).material_override = m

## Rive sud, très loin, et le reste du massif derrière le sommet.
func _far_shore() -> void:
	var f := t.forward(1920.0)
	var mid := Vector3(t.bounds.get_center().x, water, t.bounds.get_center().y)
	var h := MeshKit.new(0.02)
	for i in 46:
		var a := TAU * (i + rng.randf() * 0.4) / 46.0
		var d := Vector3(cos(a), 0, sin(a))
		var up := smoothstep(0.35, -0.5, d.dot(f))   # derrière nous : la montagne ; devant : le fleuve
		var wide := rng.randf_range(300, 460)
		h.ball(mid + d * lerpf(3000.0, 1750.0, up), Vector3(wide, lerpf(rng.randf_range(35.0, 85.0), rng.randf_range(260.0, 560.0), up), wide), Color("7390b4").lerp(Color("5d7a92"), up), 8, 14)
	root.add_child(h.node(false, false))

func _summit() -> void:
	_use(_at(0.0))
	k.box(Vector3(0, -7.5, 13), Vector3(60, 15, 34), SNOW)
	k.box(Vector3(0, 2.6, 3.0), Vector3(23, 5.2, 0.9), SledModels.WOOD.darkened(0.2))
	k.box(Vector3(0, 5.4, 3.0), Vector3(23.6, 0.4, 1.5), SNOW)
	for x in [-12.2, 12.2]:
		k.box(Vector3(x, 1.5, -1.0), Vector3(0.9, 15, 0.9), SledModels.WOOD.darkened(0.2))
	k.box(Vector3(0, 9.0, -1.0), Vector3(25.6, 2.6, 0.6), Color("1668b8"), Vector2.ONE, SNOW)
	Decor._label(root, k.xf * Transform3D(Basis(), Vector3(0, 9.0, -0.65)), "LE MASSIF  •  770 M", 1.7, Color.WHITE)
	# chalet du sommet
	_roofed(Vector3(0, 0, 21), Vector3(34, 7, 11), 6.0, SledModels.WOOD.lightened(0.05), Color("8a3a30"), Vector2(0.9, 0.05))
	for i in 7:
		g.box(Vector3((i - 3) * 4.3, 3.4, 15.4), Vector3(2.7, 3.4, 0.2), LIT)
	k.box(Vector3(9, 13, 21), Vector3(1.8, 5, 1.8), STONE, Vector2.ONE, SNOW)
	for x in [-20.0, 20.0]:
		_flag(Vector3(x, 0, 2), 9.0, "quebec", 1.4)
		_fir(Vector3(x * 0.82, 0, 5.0), 1.0)
	for i in 5:   # râteliers à skis
		for j in 5:
			var p := Vector3(-27.0 + i * 2.6 + (32.0 if i > 2 else 0.0), 0, 6.0 + j * 0.5)
			k.box(p + Vector3(0, 0.9, 0), Vector3(0.12, 1.9, 0.05), [Color("d8262e"), Color("ffd23c"), Color("2468c9"), Color("2f9d5f")][(i + j) % 4])

## Repère du village : `along` m après le début de l'arrivée (ça continue après la piste), `side` m à droite.
func _town(along: float, side: float) -> Transform3D:
	var s := CourseCharlevoix.VILLAGE_A + 80.0 + along
	var e := t.length - 1.0
	var p := t.center(minf(s, e)) + t.forward(e) * maxf(0.0, s - e) + t.right(e) * side
	p.y = t.terrain_y(p.x, p.z)
	return Transform3D(Basis(Vector3.UP, t.yaw_at(e)), p)

const HOUSES := [Color("f3efe4"), Color("8fb4d6"), Color("e9d9a6"), Color("8a6a52"), Color("f3efe4"), Color("b9c4c9"), Color("a8483a"), Color("d7dfe2"), Color("6f8f86")]
const TINS := [Color("9aa7b5"), Color("a8483a"), Color("6f7f92"), Color("3f6f62")]

## Maison de village : un étage, galerie, toit de tôle bien enneigé, cheminée qui fume.
func _home(xf: Transform3D, n: int) -> void:
	_use(xf)
	var wall: Color = HOUSES[n % HOUSES.size()]
	var tin: Color = TINS[(n * 5 + n / 3) % TINS.size()]
	var trim := Color("ffffff") if n % 4 != 0 else Color("7a2f2a")
	var w := rng.randf_range(8.5, 12.0)
	var d := rng.randf_range(7.5, 9.0)
	var h := 5.6 if n % 3 != 1 else 3.6
	var z := d * 0.5
	k.box(Vector3(0, h * 0.5 - 2.0, 0), Vector3(w, h + 4.0, d), wall)
	k.box(Vector3(0, -2.0, 0.6), Vector3(w + 3.0, 4.2, d + 6.0), SNOW.darkened(0.06), Vector2(0.86, 0.86))
	if n % 3 == 0:   # quatre versants
		k.box(Vector3(0, h + 0.2, 0), Vector3(w + 1.2, 0.4, d + 1.2), tin)
		k.box(Vector3(0, h + 1.7, 0), Vector3(w + 0.9, 2.7, d + 0.9), SNOW, Vector2(0.25, 0.05))
	else:   # deux versants, pignon de bois
		k.box(Vector3(0, h + 1.5, 0), Vector3(w * 0.98, 3.0, d), wall.darkened(0.06), Vector2(1.0, 0.02))
		k.box(Vector3(0, h + 1.55, 0), Vector3(w + 1.0, 3.2, d + 1.5), tin, Vector2(1.0, 0.02))
		k.box(Vector3(0, h + 2.05, 0), Vector3(w + 1.1, 2.6, d + 0.9), SNOW, Vector2(1.0, 0.03))
	k.box(Vector3(w * 0.28, h + 2.9, -0.6), Vector3(0.9, 2.6, 0.9), Color("9c4a3a"), Vector2.ONE, SNOW)
	if n % 3 == 0:   # fumée
		var p := Fx.powder_trail()
		p.amount = 14
		p.lifetime = 4.5
		p.spread = 8
		p.direction = Vector3(0.35, 1, 0)
		p.gravity = Vector3(0.3, 0.2, 0)
		p.initial_velocity_min = 1.2
		p.initial_velocity_max = 1.8
		p.scale_amount_min = 1.0
		p.scale_amount_max = 3.2
		p.emission_box_extents = Vector3(0.2, 0.1, 0.2)
		p.emitting = true
		p.visibility_range_end = 240.0
		p.transform = k.xf * Transform3D(Basis(), Vector3(w * 0.28, h + 4.3, -0.6))
		root.add_child(p)
	# galerie couverte
	k.box(Vector3(0, 0.45, z + 1.0), Vector3(w * 0.96, 0.3, 2.0), Color("8a6a4c"), Vector2.ONE, SNOW)
	k.box(Vector3(0, 3.0, z + 1.0), Vector3(w * 1.02, 0.25, 2.3), tin, Vector2.ONE, SNOW)
	for i in 4:
		k.box(Vector3((i - 1.5) * w * 0.31, 1.7, z + 1.85), Vector3(0.16, 2.6, 0.16), trim)
	k.box(Vector3(0, 1.3, z + 1.88), Vector3(w * 0.94, 0.1, 0.1), trim, Vector2.ONE, SNOW)
	for f in (2 if h > 5.0 else 1):
		for x in [-0.30, 0.0, 0.30]:
			var door: bool = f == 0 and x == 0.0
			var c := Vector3(x * w, (1.6 if door else 1.9) + f * 2.6, z + 0.04)
			k.box(c, Vector3(1.4, 2.4 if door else 1.7, 0.12), trim)
			if rng.randf() < 0.5 and not door:
				g.box(c + Vector3(0, 0, 0.05), Vector3(1.0, 1.3, 0.12), LIT)
			else:
				k.box(c + Vector3(0, 0, 0.05), Vector3(1.0, 2.1 if door else 1.3, 0.12), tin.darkened(0.3) if door else Color("4b6078"))
	for x in [-1.0, 1.0]:   # fenêtres de pignon, vues par ceux qui arrivent
		for f in (2 if h > 5.0 else 1):
			k.box(Vector3(x * (w * 0.5 + 0.04), 1.9 + f * 2.6, 0), Vector3(0.12, 1.7, 1.4), trim)
			g.box(Vector3(x * (w * 0.5 + 0.09), 1.9 + f * 2.6, 0), Vector3(0.12, 1.3, 1.0), LIT)

func _village() -> void:
	# rue du village, à gauche ; quelques chalets côté plage, plus espacés
	var n := 0
	for row in [[-33.0, -36.0, 13.6], [-60.0, -30.0, 15.0], [-86.0, -14.0, 16.0], [-111.0, 10.0, 17.0]]:
		var a: float = row[1]
		while a < 300.0:
			var at := _town(a, row[0] + rng.randf_range(-2.0, 2.0))
			var church: bool = absf(a - 214.0) < 30.0 and row[0] > -70.0
			if not church and _clear(at.origin, 12.0) and rng.randf() < 0.9:
				_home(_facing(at, PI / 2 + rng.randf_range(-0.10, 0.10)), n)
			n += 1
			a += row[2] + rng.randf_range(0.0, 3.5)
			if n % 9 == 0:
				_flush()
	for a in [26.0, 70.0, 118.0, 262.0]:
		_home(_facing(_town(a, 34.0), -PI / 2 + 0.1), n)
		n += 1
	_flush()
	# lampadaires, poteaux et fils le long de la rue
	_use(Transform3D.IDENTITY)
	var prev := Vector3.ZERO
	for i in 9:
		var p := _town(-30.0 + i * 33.0, -22.5).origin
		k.cyl(p - Vector3.UP, p + Vector3.UP * 8.5, 0.17, 0.12, 5, Color("7a5a42"))
		k.box(p + Vector3.UP * 7.9, Vector3(0.3, 0.16, 0.3) + (t.right(t.length - 1) * 1.6).abs(), Color("6b4a34"), Vector2.ONE, SNOW)
		if i > 0:
			for h in [7.4, 8.1]:
				_wire(prev + Vector3.UP * h, p + Vector3.UP * h, 0.7, 0.03)
		prev = p
	for i in 7:
		_use(_town(-10.0 + i * 36.0, -19.5))
		if i % 2 == 0:
			_lamp(Vector3.ZERO, 4.4)
		else:
			_fir(Vector3.ZERO, 0.7)
	_banner(2302.0, "PETITE-RIVIÈRE-SAINT-FRANÇOIS", Color("1668b8"), Color.WHITE, 8.0, 1.15)
	for a in [6.0, 96.0]:   # autos enneigées dans les entrées
		_use(_town(a, -21.0))
		k.box(Vector3(0, 0.75, 0), Vector3(1.9, 0.9, 4.3), Color("a8483a") if a < 50.0 else Color("2f6d9a"), Vector2(0.95, 0.96))
		k.box(Vector3(0, 1.45, 0.2), Vector3(1.7, 0.7, 2.3), Color("3d4c60"), Vector2(0.82, 0.7), SNOW)

## L'église blanche au long toit enneigé et au clocher argenté, face à la zone de freinage.
func _church() -> void:
	var at := _facing(_town(214.0, -46.0), 0.55)
	_use(at)
	var w := Color("f7f5ee")
	var tin := Color("b9c6d3")
	k.box(Vector3(0, -3, -14), Vector3(26, 6.2, 50), SNOW)
	k.box(Vector3(0, 5.0, -15), Vector3(14, 10, 30), w)
	k.box(Vector3(0, 13.2, -15), Vector3(15.4, 6.6, 31), tin, Vector2(0.02, 1.0))
	k.box(Vector3(0, 13.7, -15), Vector3(14.4, 6.2, 31.4), SNOW, Vector2(0.03, 1.0))
	k.box(Vector3(0, 13.0, 0.35), Vector3(13.6, 6.0, 0.4), w, Vector2(0.02, 1.0))
	for x in [-1.0, 1.0]:
		for i in 5:
			g.box(Vector3(x * 7.05, 5.2, -4.5 - i * 5.2), Vector3(0.16, 4.6, 1.7), LIT, Vector2(1.0, 0.7))
	# tour en façade, chambre des cloches et flèche
	k.box(Vector3(0, 9.0, 2.2), Vector3(5.6, 20, 5.0), w)
	k.box(Vector3(0, 19.2, 2.2), Vector3(6.4, 0.7, 5.8), tin, Vector2.ONE, SNOW)
	for x in [-1.8, 1.8]:
		for z in [0.6, 3.8]:
			k.box(Vector3(x, 21.6, z), Vector3(0.8, 4.4, 0.8), w)
	k.box(Vector3(0, 21.4, 2.2), Vector3(2.4, 3.4, 2.4), Color("6b5a3c"))
	k.box(Vector3(0, 24.1, 2.2), Vector3(5.2, 0.7, 5.2), tin, Vector2.ONE, SNOW)
	k.cyl(Vector3(0, 24.4, 2.2), Vector3(0, 27.0, 2.2), 2.1, 1.9, 8, w)
	k.cyl(Vector3(0, 27.0, 2.2), Vector3(0, 38.5, 2.2), 2.3, 0.08, 8, Color("d5dee6"))
	k.box(Vector3(0, 39.6, 2.2), Vector3(0.16, 2.6, 0.16), Color("e8c55a"))
	k.box(Vector3(0, 39.9, 2.2), Vector3(1.3, 0.16, 0.16), Color("e8c55a"))
	k.box(Vector3(0, 2.0, 4.8), Vector3(2.8, 4.2, 0.3), Color("7a2f2a"))
	g.cyl(Vector3(0, 12.5, 4.7), Vector3(0, 12.5, 4.9), 1.2, 1.2, 14, Color("ffe6b0"))
	for x in [-5.0, 5.0]:
		g.box(Vector3(x, 5.0, 0.62), Vector3(1.4, 3.4, 0.16), LIT, Vector2(0.7, 1.0))
	_halo(Vector3(0, 12.5, 6), 6.0)

## Clôtures de perches et de broche, foin qui dépasse de la neige.
func _fields() -> void:
	_use(Transform3D.IDENTITY)
	for side in [-15.5, 17.5]:
		var prev := Vector3.ZERO
		for i in 62:
			var p := _town(-24.0 + i * 5.2, side + 0.4 * sin(i * 1.7)).origin
			if i * 5.2 - 24.0 > 208.0:
				break
			var lean := Vector3(rng.randf_range(-0.12, 0.12), 0, rng.randf_range(-0.12, 0.12))
			k.cyl(p - Vector3.UP, p + Vector3.UP * 1.5 + lean, 0.13, 0.11, 5, Color("6b5a4c"))
			k.ball(p + Vector3.UP * 1.5 + lean, Vector3(0.18, 0.10, 0.18), SNOW, 3, 5)
			if i > 0:
				for h in [0.6, 1.0, 1.35]:
					_wire(prev + Vector3.UP * h, p + Vector3.UP * h, 0.03, 0.018, 1)
			prev = p
	for i in 420:   # foin
		var p := _town(rng.randf_range(-20.0, 300.0), rng.randf_range(17.0, 34.0) if rng.randf() < 0.6 else rng.randf_range(-20.0, -15.0)).origin
		if not _clear(p, 1.0):
			continue
		for j in 3:
			var d := Vector3(rng.randf_range(-0.4, 0.4), 0, rng.randf_range(-0.4, 0.4))
			k.cyl(p + d * 0.5, p + d + Vector3.UP * rng.randf_range(0.5, 1.1), 0.045, 0.01, 3, Color("c9a76a"))

## Plage gelée : glaces poussées par la marée, cabanes de pêche, canots à glace, promeneurs.
func _beach() -> void:
	_use(Transform3D.IDENTITY)
	for i in 330:
		var p := _town(rng.randf_range(-60.0, 330.0), rng.randf_range(44.0, 105.0)).origin
		p.y = maxf(water, p.y)
		if not _clear(p, 6.0):
			continue
		var r := rng.randf_range(0.8, 3.6)
		k.cyl(p - Vector3.UP, p + Vector3(rng.randf_range(-1, 1), r * rng.randf_range(0.25, 0.6), rng.randf_range(-1, 1)), r, r * 0.75, rng.randi_range(4, 7), Color("cfe6f5").lerp(Color.WHITE, rng.randf()))
	for i in 26:   # blocs erratiques
		var p := _town(rng.randf_range(-40.0, 320.0), rng.randf_range(40.0, 76.0)).origin
		if _clear(p, 6.0):
			k.ball(p, Vector3.ONE * rng.randf_range(0.7, 1.9), Color("7c8794"), 4, 6)
	for i in 7:   # cabanes de pêche blanche sur la glace de rive
		_use(_facing(_town(20.0 + i * 31.0, 84.0 + 9.0 * sin(i * 2.1)), rng.randf() * TAU))
		k.xf.origin.y = maxf(k.xf.origin.y, water)
		g.xf = k.xf
		var c: Color = [Color("c8322b"), Color("2f6d9a"), Color("e0b13c"), Color("3f8f6a")][i % 4]
		k.cyl(Vector3(0, -1.0, 0), Vector3(0, 0.3, 0), 5.5, 4.8, 9, Color("e6f1fa"))
		k.box(Vector3(0, 1.6, 0), Vector3(2.6, 2.7, 3.2), c)
		k.box(Vector3(0, 3.3, 0), Vector3(3.0, 0.8, 3.7), SNOW, Vector2(0.1, 1.0))
		k.box(Vector3(0.6, 3.7, -0.8), Vector3(0.3, 1.6, 0.3), IRON)
		g.box(Vector3(0, 1.8, 1.62), Vector3(0.9, 0.8, 0.1), LIT)
	for i in 3:   # canots à glace retournés sur la grève
		_use(_facing(_town(46.0 + i * 5.0, 42.0), 1.2 + i * 0.15))
		k.loft([Vector3(0, 0.2, -3.8), Vector3(0, 0.55, -2.2), Vector3(0, 0.65, 0), Vector3(0, 0.55, 2.2), Vector3(0, 0.2, 3.8)], [Vector2(0.1, 0.1), Vector2(0.75, 0.55), Vector2(0.95, 0.65), Vector2(0.75, 0.55), Vector2(0.1, 0.1)], 7, [Color("c8322b"), Color("2468c9"), Color("ffd23c")][i], Vector3.UP)
	for i in 26:
		folk.append([_town(rng.randf_range(0.0, 200.0), rng.randf_range(36.0, 60.0)).origin + Vector3.UP * 0.1, rng.randf() * TAU])

## Le Massif vu du village : grands versants boisés, avec ses pistes de ski tracées dans la forêt.
func _massif() -> void:
	var e := t.length - 1.0
	var f := t.forward(e)
	var r := t.right(e)
	for q in [[620.0, -520.0, 420.0, 330.0], [60.0, -760.0, 520.0, 420.0], [1250.0, -420.0, 460.0, 250.0]]:
		var c: Vector3 = t.center(e) + f * q[0] + r * q[1]
		c.y = water - 6.0
		var size := Vector3(q[2], q[3], q[2])
		k.ball(c, size, Color("7f93a6"), 9, 22)
		var P := func(a: float, u: float) -> Vector3:   # point à la surface : azimut, 0 = sommet, 1 = pied
			var b := lerpf(PI * 0.5, 0.0, u)
			return c + Vector3(cos(b) * cos(a), sin(b), cos(b) * sin(a)) * size * 1.012
		var face := atan2(-(f * q[0] + r * q[1]).z, -(f * q[0] + r * q[1]).x)   # côté tourné vers l'arrivée
		for j in 5:
			var a0 := face + (j - 2) * 0.17
			var a1 := a0
			for m in 9:
				var u0 := 0.10 + m * 0.075
				var w := 0.018 + 0.008 * sin(m * 1.7 + j)
				var w1 := 0.018 + 0.008 * sin((m + 1) * 1.7 + j)
				var s0 := lerpf(a0, a1, m / 9.0) + 0.03 * sin(m * 0.9 + j)
				var s1 := lerpf(a0, a1, (m + 1) / 9.0) + 0.03 * sin((m + 1) * 0.9 + j)
				k.quad(P.call(s0 - w, u0), P.call(s0 + w, u0), P.call(s1 + w1, u0 + 0.075), P.call(s1 - w1, u0 + 0.075), Color("eef4fa"), c)
		# forêt serrée, sauf dans les pistes
		var wood := []
		for i in 520:
			var a := face + rng.randf_range(-1.25, 1.25)
			var u := sqrt(rng.randf_range(0.02, 1.0))
			var clear := true
			for j in 5:
				var m := (u - 0.10) / 0.675
				if m > -0.05 and m < 1.05 and absf(a - (face + (j - 2) * 0.17) - 0.03 * sin(m * 8.1 + j)) < 0.055:
					clear = false
			if clear:
				wood.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(3.4, 5.6)), P.call(a, u) - Vector3.UP * 3.0))
		_scatter(Decor._fir_mesh(false, true), wood, [], 0.0, false)

## Télécabine : elle longe et survole la piste, du bas jusqu'au sommet.
func _gondola() -> void:
	_lift(_ground(90.0, 46.0), _ground(590.0, 52.0), cabin(Color("26282e"), 1.25), 9, 15.0, 130.0, 3.6)
	_lift(_ground(810.0, 48.0), _ground(1190.0, -46.0), cabin(Color("26282e"), 1.25), 9, 15.0, 130.0, 3.6)

## Versant boisé qui domine le village.
func _slope() -> void:
	var a := []
	var b := []
	var c := []
	for i in 1500:
		var p := _town(rng.randf_range(-190.0, 340.0), -rng.randf_range(126.0, 285.0)).origin
		if not _clear(p, 14.0):
			continue
		var sc := rng.randf_range(0.9, 1.8)
		var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sc), p - Vector3.UP * 0.5)
		[a, b, c][i % 3].append(xf)
	_scatter(Decor._fir_mesh(true, true), a, [], 0.0, false)
	_scatter(Decor._fir_mesh(false, true), b, [], 0.0, false)
	_scatter(bare_tree(17, Color("8f7a6c")), c, [], 260.0, false)

func _birches() -> void:
	var trees := [[], []]
	for i in 600:
		var s := rng.randf_range(900.0, t.length - 40.0)
		var p := t.center(s) + t.right(s) * (1.0 if rng.randf() < 0.5 else -1.0) * (t.half_width(s) + rng.randf_range(9.0, 60.0))
		if not _clear(p, 5.0):
			continue
		p.y = t.terrain_y(p.x, p.z) - 0.3
		if p.y < water + 2.0 or (s > CourseCharlevoix.VILLAGE_A and rng.randf() < 0.8):
			continue
		trees[i % 2].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(1.0, 1.8)), p))
	for i in 2:
		_scatter(bare_tree(i + 5, Color("8f7a6c")), trees[i], [], 210.0)

## Premier point de l'eau droit devant la piste en s.
func _sea(s: float, more: float, turn := 0.0) -> Vector3:
	var f := t.forward(s).rotated(Vector3.UP, turn)
	var p := t.center(s)
	for i in 160:
		p += f * 12.0
		if t.terrain_y(p.x, p.z) < water - 3.0 and _clear(p, 60.0):
			break
	p += f * more
	p.y = water
	return p

func _whales() -> void:
	var body := whale()
	var i := 0
	for q in [[70.0, 160.0, 0.15], [400.0, 130.0, -0.2], [815.0, 120.0, 0.2], [1450.0, 120.0, -0.15], [1850.0, 90.0, 0.10], [1860.0, 210.0, -0.25], [2240.0, 110.0, -0.9], [2330.0, 100.0, -0.75], [2400.0, 130.0, -0.9]]:
		var w := Props.Whale.new()
		w.scale = Vector3.ONE * (1.5 if q[0] > 2120.0 else 3.0)
		w.reach = 35.0 if q[0] > 2120.0 else 70.0
		w.period = 7.5 + (i % 3) * 1.7
		root.add_child(w)
		w.setup(MeshKit.wrap_mesh(body, false, false), _sea(q[0], q[1], q[2]), i + 3)
		i += 1

## Rorqual à bosse : dos sombre, gorge striée, nageoires blanches, large queue. Nage vers -z.
static func whale() -> ArrayMesh:
	var m := MeshKit.new(0.02)
	var skin := Color("33404f")
	var belly := Color("d5dde4")
	m.loft([Vector3(0, 0.0, -7.4), Vector3(0, 0.1, -6.2), Vector3(0, 0.2, -3.8), Vector3(0, 0.3, -0.6), Vector3(0, 0.25, 2.6), Vector3(0, 0.35, 5.2), Vector3(0, 0.6, 7.2)],
		[Vector2(0.5, 0.35), Vector2(1.35, 0.95), Vector2(1.9, 1.55), Vector2(2.0, 1.75), Vector2(1.45, 1.35), Vector2(0.75, 0.8), Vector2(0.35, 0.4)], 10, skin, Vector3.UP)
	m.loft([Vector3(0, -0.55, -6.8), Vector3(0, -0.75, -4.0), Vector3(0, -0.65, -0.4), Vector3(0, -0.35, 2.4)], [Vector2(0.7, 0.3), Vector2(1.55, 1.0), Vector2(1.55, 1.1), Vector2(0.8, 0.8)], 8, belly, Vector3.UP)
	m.box(Vector3(0, 2.0, 1.6), Vector3(0.35, 0.8, 1.3), skin, Vector2(0.3, 0.4))
	for x in [-1.0, 1.0]:
		m.loft([Vector3(x * 1.6, -0.3, -3.4), Vector3(x * 3.6, -0.6, -2.4), Vector3(x * 5.2, -0.5, -1.0)], [Vector2(0.75, 0.22), Vector2(0.6, 0.16), Vector2(0.15, 0.08)], 6, belly, Vector3.UP)
		m.loft([Vector3(0, 0.62, 7.0), Vector3(x * 1.5, 0.75, 7.6), Vector3(x * 3.2, 0.95, 8.9)], [Vector2(0.75, 0.2), Vector2(0.85, 0.16), Vector2(0.12, 0.06)], 6, skin, Vector3.UP)
	return m.build()

func _boats() -> void:
	# le traversier fait la navette au pied de la montagne
	var a := _sea(1860.0, 60.0, 0.45)
	var b := _sea(1860.0, 260.0, -0.4)
	var ferry := Props.Cable.new()
	ferry.rate = 9.0
	ferry.setup(PackedVector3Array([a, b, b + Vector3(30, 0, 30), a + Vector3(30, 0, 30), a]))
	var m := MeshKit.wrap_mesh(_ferry())
	m.scale = Vector3.ONE * 1.5
	ferry.add_child(m)
	ferry.items.append(m)
	root.add_child(ferry)
	# cargos au large
	for q in [[90.0, 620.0, 0.1, Color("8a3a30")], [1870.0, 900.0, 0.3, Color("26425f")]]:
		var c := _sea(q[0], q[1], q[2])
		var side := t.right(q[0])
		var ship := Props.Cable.new()
		ship.rate = 6.0
		ship.setup(PackedVector3Array([c - side * 700.0, c + side * 700.0, c + side * 700.0 + t.forward(q[0]) * 90.0, c - side * 700.0 + t.forward(q[0]) * 90.0, c - side * 700.0]))
		var n := MeshKit.wrap_mesh(_cargo(q[3]), false, false)
		n.scale = Vector3.ONE * 1.7
		ship.add_child(n)
		ship.items.append(n)
		ship._t = 400.0 if q[0] < 200.0 else 700.0
		root.add_child(ship)

static func _ferry() -> ArrayMesh:
	var m := MeshKit.new(0.01)
	var white := Color("f4f7fa")
	var blue := Color("1c4f96")
	m.box(Vector3(0, 0.6, 0), Vector3(13, 4.2, 58), blue, Vector2(1.06, 1.03))
	for z in [-31.0, 31.0]:
		m.box(Vector3(0, 0.9, z), Vector3(9.5, 3.4, 6.0), blue, Vector2(1.1, 1.0))
	m.box(Vector3(0, 4.4, 0), Vector3(13.2, 3.6, 50), white)
	for z in 9:
		for x in [-6.65, 6.65]:
			m.box(Vector3(x, 4.5, (z - 4) * 5.2), Vector3(0.1, 1.6, 3.6), Color("4a6079"))
	m.box(Vector3(0, 7.6, 0), Vector3(12, 2.8, 36), white, Vector2.ONE, Color("dbe5ee"))
	for x in [-6.05, 6.05]:
		m.box(Vector3(x, 7.8, 0), Vector3(0.1, 1.1, 32), Color("3a5674"))
	m.box(Vector3(0, 10.2, 0), Vector3(14, 2.4, 6.5), white, Vector2(0.95, 0.9))
	m.box(Vector3(0, 10.4, 0), Vector3(14.1, 1.0, 6.3), Color("31414f"))
	for x in [-3.4, 3.4]:
		m.box(Vector3(x, 10.8, 9.0), Vector3(2.2, 4.2, 3.4), blue, Vector2(0.9, 0.8))
		m.box(Vector3(x, 11.2, 9.0), Vector3(2.3, 0.9, 3.5), white)
	m.cyl(Vector3(0, 11, 0), Vector3(0, 16, 0), 0.2, 0.1, 5, white)
	return m.build()

static func _cargo(col: Color) -> ArrayMesh:
	var m := MeshKit.new(0.01)
	m.box(Vector3(0, 1.4, 0), Vector3(14, 6.4, 92), col, Vector2(1.04, 1.02))
	m.box(Vector3(0, 1.6, -48), Vector3(8, 6.6, 9), col, Vector2(1.1, 1.1))
	m.box(Vector3(0, 8.6, 38), Vector3(13, 9, 10), Color("f1f4f7"), Vector2(0.9, 0.9))
	m.box(Vector3(0, 11.6, 32.9), Vector3(12, 1.2, 0.3), Color("31414f"))
	m.box(Vector3(0, 14.6, 40), Vector3(3, 4, 3), col)
	for i in 6:
		m.box(Vector3(0, 6.0, -34.0 + i * 11.4), Vector3(11, 2.8, 9.4), [Color("c8562b"), Color("3d6f9c"), Color("8d939c")][i % 3], Vector2.ONE, SNOW)
	return m.build()
