class_name Whistler
extends Scenery
## Whistler-Blackcomb : l'inukshuk du sommet, un cirque de pics rocheux, la dent noire au loin,
## le couloir entre ses murailles, les cabines rouges, et enfin les premiers sapins.

const ROCK := Color("5f6068")
const DARK := Color("45454d")
const GRANITE := Color("7d6a57")   # parois du couloir : granit brun

func build() -> void:
	Decor.sky(root, {zenith = Color("1f5cab"), mid = Color("6fa5d8"), low = Color("f6e2d2"), below = Color("cdd6e4"), cloud_a = Vector3(0.78, 0.83, 0.92), cloud_b = Vector3(1.0, 0.97, 0.94), cloud = 0.45,
		glow = Vector3(1.0, 0.80, 0.62), ambient = Color("a9c4ec"), ambient_e = 0.56, fog = Color("d3dbe8"), fog_d = 0.00034, sun_rot = Vector3(-30, 150, 0), sun = Color("ffecd2"), sun_e = 0.54})
	var y := t.cy[t.length - 1] - 16.0
	_plain(y - 60.0, Color("6d86a8"))
	Decor.finish_arch(root, t, Color("d8262e"))
	_parts([_summit, _peaks, _tusk, _chute, _boulders, _bands, _pinnacles, _gondolas, _base])
	_tracks()
	_trees()
	_lit_firs()
	_halos()
	Decor.crowd(root, t, folk, [[8, 58, 26], [2110, 2265, 110]])

## Inukshuk géant sur son socle, au bord de la crête.
func _summit() -> void:
	_use(_at(0.0))
	k.box(Vector3(0, -7.5, 13), Vector3(58, 15, 34), SNOW)
	k.box(Vector3(0, 2.6, 3.0), Vector3(23, 5.2, 0.9), SledModels.WOOD.darkened(0.25))
	k.box(Vector3(0, 5.4, 3.0), Vector3(23.6, 0.4, 1.5), SNOW)
	for x in [-12.2, 12.2]:
		k.box(Vector3(x, 1.5, -1.0), Vector3(0.9, 15, 0.9), SledModels.WOOD.darkened(0.25))
	k.box(Vector3(0, 9.0, -1.0), Vector3(25.6, 2.6, 0.6), Color("26282e"), Vector2.ONE, SNOW)
	Decor._label(root, k.xf * Transform3D(Basis(), Vector3(0, 9.0, -0.65)), "HORS-PISTE", 1.8, Color("ffd23c"))
	for q in [[16.0, -17.0, 1.25], [-19.0, 9.0, 0.8]]:
		var o := _at(0.0) * Transform3D(Basis(Vector3.UP, -0.35 * signf(q[0])).scaled(Vector3.ONE * q[2]), Vector3(q[0], 0.4, q[1]))
		if q[1] < 0.0:
			o.origin.y = t.height(-q[1], q[0] * 0.7) + 0.4
		_use(o)
		var st := Color("a7a59f")
		k.box(Vector3(0, -2.4, 0), Vector3(9.6, 6.0, 4.4), st.darkened(0.12), Vector2(0.94, 0.9), SNOW)
		k.box(Vector3(-2.3, 3.2, 0), Vector3(1.9, 5.4, 1.9), st, Vector2(0.92, 0.9))
		k.box(Vector3(2.3, 3.2, 0), Vector3(2.1, 5.4, 1.9), st.darkened(0.06), Vector2(0.86, 0.9))
		k.box(Vector3(0.1, 7.0, 0), Vector3(6.6, 2.3, 2.3), st.lightened(0.05), Vector2(0.96, 0.9))
		k.xf = o * Transform3D(Basis(Vector3.BACK, 0.07), Vector3(0.2, 9.2, 0))
		k.box(Vector3.ZERO, Vector3(10.4, 1.9, 2.3), st.darkened(0.04), Vector2(1.02, 0.92), SNOW)
		k.xf = o
		k.box(Vector3(0.1, 11.4, 0), Vector3(2.4, 2.4, 2.0), st.lightened(0.08), Vector2(0.86, 0.9), SNOW)
		for i in 14:
			var a := rng.randf() * TAU
			k.ball(Vector3(cos(a) * rng.randf_range(4.6, 7.0), 0.3, sin(a) * rng.randf_range(2.4, 4.0)), Vector3.ONE * rng.randf_range(0.5, 1.1), Color("b08a5c").lerp(st, rng.randf()), 3, 5)

## Cirque de hauts sommets : proches et rocheux d'abord, chaînes bleutées ensuite.
func _peaks() -> void:
	var c := Vector3(t.bounds.get_center().x, 0, t.bounds.get_center().y)
	var low := t.cy[t.length - 1] - 90.0
	var top := t.cy[0]
	var rx := t.bounds.size.x * 0.5
	var rz := t.bounds.size.y * 0.5
	for i in 22:
		var a := TAU * (i + rng.randf_range(-0.25, 0.25)) / 22.0
		var d := Vector3(cos(a), 0, sin(a))
		if d.dot(t.forward(95.0)) > 0.93:   # la dent noire garde sa place
			continue
		var r := Vector2(d.x * rx, d.z * rz).length() + rng.randf_range(1150.0, 1450.0)
		var high := (top - low) * rng.randf_range(0.72, 1.18)
		var foot := Vector3(c.x, low, c.z) + d * r
		var col := ROCK.lerp(Color("76839a"), rng.randf() * 0.5)
		_mountain(foot, rng.randf_range(900, 1100), high * 0.86, col, Color("e6eef8"), rng.randf_range(1.0, 1.2), 17)
		for z in [-1.0, 1.0]:   # épaules : de vrais massifs, pas des cônes isolés
			_mountain(foot + d.cross(Vector3.UP) * z * rng.randf_range(330.0, 560.0) - d * rng.randf_range(0.0, 160.0), rng.randf_range(480, 700), high * rng.randf_range(0.5, 0.72), col, Color("e6eef8"), rng.randf_range(0.9, 1.15), 13)
	_flush()
	for i in 34:
		var a := TAU * (i + rng.randf()) / 34.0
		var d := Vector3(cos(a), 0, sin(a))
		_mountain(Vector3(c.x, low, c.z) + d * rng.randf_range(2700.0, 3200.0), rng.randf_range(620, 860), (top - low) * rng.randf_range(0.80, 1.20), Color("8da0bd"), Color("c9d7ea"), 1.35, 9)

## La dent noire : un donjon de lave sur un grand dôme de neige, dans l'axe du premier plongeon.
## Son dôme doit rester au-delà de l'arrivée : plus près, sa paroi coupait le bas de la piste.
func _tusk() -> void:
	var f := t.forward(95.0)
	var p := t.center(95.0) + f * 2900.0
	var low := t.cy[t.length - 1] - 90.0
	var h := (t.cy[0] - low) * 1.14
	_use(Transform3D(Basis(), Vector3(p.x, low, p.z)))
	_mountain(Vector3.ZERO, 1040.0, h * 1.02, ROCK, Color("e6eef8"), 1.15, 18)
	k.loft([Vector3(-20, h * 0.86, 0), Vector3(-10, h * 1.02, 0), Vector3(6, h * 1.16, 0), Vector3(14, h * 1.27, 0)], [Vector2(240, 176), Vector2(154, 118), Vector2(106, 83), Vector2(42, 38)], 7, DARK.darkened(0.15), Vector3.FORWARD, 0.7)
	k.loft([Vector3(-144, h * 0.86, 32), Vector3(-128, h * 1.0, 26), Vector3(-115, h * 1.09, 19)], [Vector2(112, 96), Vector2(70, 64), Vector2(22, 22)], 6, DARK, Vector3.FORWARD, 0.7)
	k.ball(Vector3(-2, h * 1.165, 0), Vector3(96, 16, 74), SNOW, 4, 8)

## Le couloir : l'entonnoir se referme entre deux murailles de granit ; celle de droite est immense.
func _chute() -> void:
	_crag(815.0, 1186.0, -1.0, 0.6, 9.0, 22.0, GRANITE.darkened(0.12), 18.0)
	_flush()
	_crag(808.0, 1190.0, 1.0, 0.8, 24.0, 46.0, GRANITE, 18.0)
	_flush()
	_crag(816.0, 1184.0, 1.0, 9.0, 40.0, 64.0, GRANITE.darkened(0.2), 24.0)
	_flush()
	_crag(824.0, 1180.0, -1.0, 9.0, 18.0, 34.0, GRANITE.darkened(0.25), 24.0)
	_flush()
	_use(Transform3D.IDENTITY)   # cailloux tombés des parois, au pied
	for i in 90:
		var s := rng.randf_range(820.0, 1185.0)
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var p := t.center(s) + t.right(s) * side * (_edge(s, side) + rng.randf_range(-0.4, 1.0)) + Vector3.UP * _edge_y(s, side)
		k.ball(p, Vector3.ONE * rng.randf_range(0.25, 0.8), GRANITE.darkened(rng.randf() * 0.3), 3, 5)

## Barres rocheuses qui percent la neige, en longues strates sur les pentes autour.
func _bands() -> void:
	_use(Transform3D.IDENTITY)
	for i in 90:
		var s := rng.randf_range(90.0, 1850.0)
		if s > 780.0 and s < 1215.0:
			continue
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var off := t.half_width(s) + 16.0 + pow(rng.randf(), 1.4) * 110.0
		var n := rng.randi_range(4, 11)
		for j in n:
			var m := s + (j - n * 0.5) * 3.4
			var p := t.center(m) + t.right(m) * side * (off + rng.randf_range(-1.6, 1.6))
			if not _clear(p, 9.0):
				continue
			p.y = t.terrain_y(p.x, p.z)
			var u := sin(PI * (j + 0.5) / n)
			var r := rng.randf_range(1.6, 2.8)
			var h := (0.8 + rng.randf_range(1.6, 4.4) * u)
			k.loft([p - Vector3.UP * 4.0, p + Vector3.UP * h * 0.5, p + Vector3.UP * h], [r * 1.2, r, r * 0.75], 5, DARK.lerp(ROCK, rng.randf()), t.forward(m), 0.6)
			k.ball(p + Vector3.UP * h + t.right(m) * side * r * 0.5, Vector3(r * 1.1, 0.45, r * 1.1), SNOW, 3, 6)

## Affleurements rocheux coiffés de neige sur les pentes.
func _boulders() -> void:
	_use(Transform3D.IDENTITY)
	for i in 420:
		var s := rng.randf_range(20.0, 1950.0)
		var p := t.center(s) + t.right(s) * (1.0 if rng.randf() < 0.5 else -1.0) * (t.half_width(s) + 9.0 + pow(rng.randf(), 1.6) * 120.0)
		var r := rng.randf_range(1.4, 6.5)
		if not _clear(p, r + 3.0) or (s > 790.0 and s < 1200.0):
			continue
		p.y = t.terrain_y(p.x, p.z)
		var up := r * rng.randf_range(0.7, 1.7)
		var tilt := Vector3(rng.randf_range(-0.4, 0.4), 0, rng.randf_range(-0.4, 0.4)) * r
		k.loft([p - Vector3.UP * r, p + Vector3.UP * up * 0.45 + tilt * 0.4, p + Vector3.UP * up + tilt], [r * 1.1, r * 0.85, r * 0.4], 6, DARK.lerp(ROCK.lightened(0.15), rng.randf()), Vector3.FORWARD, 0.6)
		k.ball(p + Vector3.UP * up + tilt, Vector3(r * 0.44, r * 0.2, r * 0.44), SNOW, 3, 6)

## Aiguilles et crêtes rocheuses qui bordent le bol et le glacier.
func _pinnacles() -> void:
	_use(Transform3D.IDENTITY)
	for i in 46:
		var s := rng.randf_range(130.0, 800.0) if i < 30 else rng.randf_range(1210.0, 1600.0)
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var p := t.center(s) + t.right(s) * side * (t.half_width(s) + rng.randf_range(75.0, 170.0))
		if not _clear(p, 45.0):
			continue
		p.y = t.terrain_y(p.x, p.z)
		_mountain(p - Vector3.UP * 14.0, rng.randf_range(34.0, 70.0), rng.randf_range(45.0, 110.0), ROCK, Color("e6eef8"), 1.2, 9)

## Les cabines rouges tendues d'un sommet à l'autre : seul signe de la station, très haut au-dessus du glacier.
func _gondolas() -> void:
	for q in [[1300.0, 120.0, 0.9]]:
		var c := t.center(q[0])
		var d := t.forward(q[0]).rotated(Vector3.UP, q[2])
		var path := PackedVector3Array()
		var back := PackedVector3Array()
		var n := d.cross(Vector3.UP) * 7.0
		for i in 17:
			var u := i / 8.0 - 1.0
			var p := c + d * u * 950.0 + Vector3.UP * (float(q[1]) + u * u * 130.0)
			path.append(p + n)
			back.append(p - n)
		var line := MeshKit.new(0.0)
		for e in [path, back]:
			line.tube(Array(e), 0.16, Color("2a2d33"), 3)
			line.tube(Array(e).map(func(v: Vector3) -> Vector3: return v + Vector3(0, 1.2, 0)), 0.10, Color("2a2d33"), 3)
		root.add_child(line.node(false, false))
		var cable := Props.Cable.new()
		var loop := path.duplicate()
		back.reverse()
		loop.append_array(back)
		loop.append(path[0])
		cable.setup(loop)
		cable.rate = 8.0
		for i in 8:
			var m := MeshKit.wrap_mesh(cabin(Color("d8262e"), 2.6), false, false)
			cable.add_child(m)
			cable.items.append(m)
		cable._t = 30.0
		root.add_child(cable)

## Quelques longues traces de skieurs partis avant nous.
func _tracks() -> void:
	var m := MeshKit.new(0.0)
	var col := Color("b3c8e2")
	for i in 9:
		var a := rng.randf_range(90.0, 480.0) if i < 6 else rng.randf_range(1230.0, 1480.0)
		var l := rng.randf_range(90.0, 230.0)
		var hw := t.half_width(a + l * 0.5)
		var d0 := rng.randf_range(-0.86, 0.86) * hw
		var amp := rng.randf_range(1.8, 4.2)
		var freq := rng.randf_range(0.07, 0.12)
		var prev := []
		var s := a
		while s < minf(a + l, 1500.0):
			var row := []
			for e in [-0.28, 0.28]:
				var d := clampf(d0 + sin(s * freq + i) * amp, -t.half_width(s) + 1.0, t.half_width(s) - 1.0)
				for x in [-0.11, 0.11]:
					row.append(t.point(s, d + e + x) + Vector3(0, 0.05, 0))
			if not prev.is_empty() and absf(prev[0].y - row[0].y) < 2.0:
				for j in [0, 2]:
					m.quad(prev[j], prev[j + 1], row[j + 1], row[j], col, prev[j] - Vector3(0, 9, 0))
			prev = row
			s += 1.5
	var n := m.node(false, false)
	root.add_child(n)

func _trees() -> void:
	Decor.forest(root, t, {n = 2600, rocks = 0, seed = 8, snowy = 0.7, size = 1.25,
		ok = func(s: float, _side: float, _far: float, _p: Vector3) -> bool: return s > 1600.0 + 260.0 * pow(rng.randf(), 2.0)})

## Bas de la montagne : gros chalets de rondins et télésiège.
func _base() -> void:
	# tout droit le long du dernier plongeon : plus haut, la ligne couperait les virages au ras des têtes
	_lift(_ground(1985.0, 46.0), _ground(2225.0, 44.0), chair(Color("d8262e")), 10, 11.0, 80.0, 2.6, Color("2b3f3a"), 3.0)
	var e := t.length - 1.0
	for q in [[-26.0, 30.0, 0.35], [24.0, 32.0, -0.3], [0.0, 44.0, 0.0]]:
		_use(Transform3D(Basis(Vector3.UP, t.yaw_at(e) + q[2]), t.center(e) + t.forward(e) * q[1] + t.right(e) * q[0]))
		k.box(Vector3(0, -7, 0), Vector3(36, 13.6, 26), SNOW)
		_roofed(Vector3.ZERO, Vector3(24, 9, 13), 8.0, SledModels.WOOD.darkened(0.1), Color("3c4a44"), Vector2(0.94, 0.05))
		for i in 5:
			for j in 2:
				g.box(Vector3((i - 2) * 4.3, 2.6 + j * 3.8, 6.6), Vector3(2.4, 2.4, 0.2), LIT)
		for x in [-12.0, -4.0, 4.0, 12.0]:
			k.cyl(Vector3(x, -1, 8.2), Vector3(x, 7.6, 8.2), 0.45, 0.4, 7, SledModels.WOOD)
		_halo(Vector3(0, 5, 8), 11.0)
