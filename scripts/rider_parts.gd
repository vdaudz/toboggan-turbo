class_name RiderParts
extends RefCounted
## Pièces des pilotes, d'après la planche de concepts : facettes fines, détails modelés.
## Chaque pièce est construite une seule fois par traîneau et couleur, puis réutilisée par le
## pilote assis (tout fusionné) et par le pilote articulé des figures (RiderRig).
##
## Le manteau prend la couleur du joueur ; casque, gants, pantalon et bottes suivent la planche.
## Repères : membres le long de +Y (0 = attache) ; +X = extérieur ; torse : Y = colonne, -Z = poitrine.

const DARK := Color("2b2f36")
## Coupe du vêtement : 0 = manteau à capuche, 1 = doudoune, 2 = manteau de laine, 3 = combinaison.
const STYLE := [0, 1, 2, 3, 1, 0, 1, 3, 3]
const PANTS := [Color("353941"), Color("353941"), Color("6a5038"), Color("24508f"), Color("45397a"), Color("4d6a8c"), Color("3d4a3f"), Color("24508f"), Color("24508f")]
const GLOVES := [Color("d5292a"), Color("2f6fb5"), Color("8a5a33"), Color("2c4f86"), Color("f2b52a"), Color("2b2f36"), Color("e8457a"), Color("f4f6f8"), Color("2b2f36")]
const BOOTS := [Color("2b2f36"), Color("7a5232"), Color("2f3238"), Color("2b2f36"), Color("2f6fb5"), Color("e23b7a"), Color("5a3a28"), Color("f4f6f8"), Color("e9e2d2")]
const SOLES := [Color("4a4f58"), Color("c79a62"), Color("565b64"), Color("4a4f58"), Color("dfe6ec"), Color("f4f6f8"), Color("e6d6b8"), Color("4a4f58"), Color("8a5a33")]
const YELLOW := Color("f2b52a")
const ORANGE := Color("ff8a2a")
const SKIN := Color("f1c39c")
const STEEL := Color("dfe6ec")
const HEAD_SIZE := 1.16

## Bras et jambes : [rayon au départ, au milieu, à l'arrivée].
const ARM := [[0.115, 0.108, 0.096], [0.120, 0.120, 0.106], [0.120, 0.112, 0.100], [0.098, 0.094, 0.084]]
const FORE := [[0.098, 0.096, 0.080], [0.108, 0.112, 0.088], [0.102, 0.100, 0.092], [0.085, 0.084, 0.066]]
const THIGH := [[0.142, 0.138, 0.112], [0.142, 0.138, 0.112], [0.146, 0.140, 0.116], [0.134, 0.126, 0.100]]
const SHIN := [[0.114, 0.114, 0.102], [0.114, 0.114, 0.100], [0.116, 0.114, 0.100], [0.102, 0.104, 0.080]]

static var _cache := {}

## Pièce `id` : torso, head, arm, fore, thigh, shin, elbow, knee, hand, boot. `left` = version miroir.
static func mesh(id: String, kind: int, col: Color, left := false, length := 0.4) -> ArrayMesh:
	var key := [id, kind, col, left]
	if not _cache.has(key):
		var k := MeshKit.new(0.014)
		if left:
			k.xf = Transform3D(Basis.from_scale(Vector3(-1, 1, 1)))
		match id:
			"torso": _torso(k, kind, col, length)
			"head": _head(k, kind, col)
			"arm": _arm(k, kind, col, length, true)
			"fore": _arm(k, kind, col, length, false)
			"thigh": _leg(k, kind, col, length, true)
			"shin": _leg(k, kind, col, length, false)
			"elbow": k.ball(Vector3.ZERO, Vector3.ONE * (ARM[STYLE[kind]][2] + 0.002), col, 6, 10)
			"knee": k.ball(Vector3.ZERO, Vector3.ONE * (THIGH[STYLE[kind]][2] + 0.003), _pants(kind, col), 6, 10)
			"hand": _hand(k, kind)
			"boot": _boot(k, kind)
		_cache[key] = k.build()
	return _cache[key]

## Le Skeleton porte une combinaison : le bas est de la couleur du joueur, assombrie.
static func _pants(kind: int, col: Color) -> Color:
	return col.darkened(0.28) if STYLE[kind] == 3 else PANTS[kind]

## Bandes de la combinaison : orange comme sur la planche, sauf sur un joueur déjà rouge ou orange.
static func _stripe(kind: int, col: Color) -> Color:
	if kind == 8:
		return Color("f4f6f8")
	return Color("2166c4") if col.r > 0.8 else (YELLOW if kind == 7 else ORANGE)

# --- torse

static func _torso(k: MeshKit, kind: int, col: Color, l: float) -> void:
	var cut: int = STYLE[kind]
	var dark := col.darkened(0.28)
	var prof: Array   # [hauteur, largeur, profondeur, couleur de la bande au-dessus]
	match cut:
		0: prof = [[-0.12, 0.23, 0.19, dark], [-0.09, 0.262, 0.215, dark], [0.02, 0.268, 0.222, col], [0.05, 0.285, 0.236, col], [0.24, 0.282, 0.236, col],
			[0.34, 0.272, 0.226, col], [0.44, 0.284, 0.232, col], [0.64, 0.292, 0.226, col], [0.80, 0.272, 0.204, col], [0.92, 0.212, 0.172, col], [1.02, 0.145, 0.140, dark], [1.10, 0.135, 0.130, dark]]
		1: # doudoune : boudins cousus
			prof = [[-0.12, 0.23, 0.19, dark], [-0.08, 0.258, 0.212, dark]]
			for i in 5:
				var y := -0.02 + i * 0.185
				var w: float = [0.292, 0.300, 0.302, 0.292, 0.246][i]
				prof.append([y, w - 0.028, w * 0.80 - 0.028, col.darkened(0.12)])
				prof.append([y + 0.035, w, w * 0.82, col])
				prof.append([y + 0.140, w, w * 0.82, col])
			prof.append([0.93, 0.185, 0.165, col.darkened(0.12)])
			prof.append([0.98, 0.178, 0.168, col])
			prof.append([1.10, 0.150, 0.145, dark])
		2: # manteau de laine évasé
			prof = [[-0.20, 0.285, 0.240, dark], [-0.16, 0.312, 0.262, dark], [-0.12, 0.312, 0.262, col], [0.10, 0.292, 0.244, col], [0.34, 0.272, 0.226, col],
				[0.44, 0.280, 0.230, col], [0.64, 0.288, 0.224, col], [0.80, 0.270, 0.204, col], [0.92, 0.212, 0.176, col], [1.04, 0.150, 0.145, dark]]
		3: # combinaison ajustée, ceinture blanche
			prof = [[-0.10, 0.205, 0.140, dark], [-0.02, 0.232, 0.168, dark], [0.14, 0.238, 0.176, dark], [0.24, 0.236, 0.176, Color.WHITE], [0.34, 0.240, 0.178, col],
				[0.54, 0.262, 0.186, col], [0.74, 0.272, 0.180, col], [0.88, 0.232, 0.160, col], [0.98, 0.155, 0.135, dark], [1.06, 0.130, 0.122, dark]]
	var pts := []
	var rad := []
	var bands := []
	for q in prof:
		pts.append(Vector3(0, q[0] * l, 0))
		rad.append(Vector2(q[1], q[2]))
		bands.append(q[3])
	var st := _stripe(kind, col)
	var paint := func(i: int, j: int) -> Color:
		if cut == 3 and (j % 8 == 0 or j % 8 == 7) and i > 0 and i < 7 and bands[i] != Color.WHITE:
			return st   # bandes le long des flancs
		return bands[i]
	k.loft(pts, rad, 16, paint, Vector3.FORWARD, 0.86)
	var front := func(y: float, x: float, out := 0.004) -> Vector3:   # point posé sur la poitrine
		for i in prof.size() - 1:
			if y <= prof[i + 1][0]:
				var t: float = (y - prof[i][0]) / (prof[i + 1][0] - prof[i][0])
				var w := lerpf(prof[i][1], prof[i + 1][1], t)
				var h := lerpf(prof[i][2], prof[i + 1][2], t)
				return Vector3(x, y * l, -h * pow(1.0 - pow(minf(absf(x) / w, 1.0), 2.2), 0.46) - out)
		return Vector3(x, y * l, -0.15)
	if cut != 3:
		var zip := []
		for y in [-0.06, 0.04, 0.16, 0.28, 0.40, 0.52, 0.64, 0.76, 0.86, 0.94]:
			zip.append(front.call(y, 0.0, 0.002))
		if cut == 2:
			for y in [0.02, 0.24, 0.46, 0.68]:
				var p: Vector3 = front.call(y, 0.045)
				k.loft([p + Vector3(0, 0, 0.01), p + Vector3(0, 0, -0.014)], [0.024, 0.020], 8, Color("e9d9b0"), Vector3.UP)
			k.loft(zip, _fill(zip.size(), Vector2(0.007, 0.007)), 4, dark)
		else:
			k.loft(zip, _fill(zip.size(), Vector2(0.013, 0.008)), 4, Color("8d959e"))
	for x in [-1.0, 1.0]:
		match cut:
			0, 1:   # poches fendues en biais
				var a: Vector3 = front.call(0.30, x * 0.13, 0.002)
				var b: Vector3 = front.call(0.10, x * 0.19, 0.002)
				k.loft([a, a.lerp(b, 0.5) + Vector3(0, 0, -0.006), b], [Vector2(0.010, 0.008), Vector2(0.012, 0.008), Vector2(0.010, 0.008)], 4, col.darkened(0.45))
			2:   # poches plaquées à rabat
				var p: Vector3 = front.call(0.16, x * 0.15, 0.0)
				k.soft_box(p, Vector3(0.13, 0.05, 0.035), dark, 0.4, 8)
	match cut:
		0, 1: _hood(k, col, l, 0.072 if cut == 0 else 0.084)
		2: _scarf(k, l)
		3:   # empiècement blanc entre les omoplates
			k.loft([Vector3(0, 0.62 * l, 0.176), Vector3(0, 0.72 * l, 0.180), Vector3(0, 0.84 * l, 0.166)], [Vector2(0.03, 0.012), Vector2(0.10, 0.014), Vector2(0.13, 0.012)], 8, Color.WHITE, Vector3.BACK)

static func _fill(n: int, r) -> Array:
	var a := []
	a.resize(n)
	a.fill(r)
	return a

## Capuche rabattue : bourrelet autour du cou et poche dans le dos.
static func _hood(k: MeshKit, col: Color, l: float, r: float) -> void:
	var pts := []
	var rad := []
	for i in 13:
		var a := deg_to_rad(lerpf(-62.0, 242.0, i / 12.0))
		var back := maxf(0.0, sin(a))
		pts.append(Vector3(cos(a) * 0.165, (0.93 + 0.07 * back) * l, sin(a) * 0.150 + 0.015))
		rad.append(Vector2.ONE * r * (0.45 + 0.65 * smoothstep(-0.9, 0.6, sin(a))))
	k.loft(pts, rad, 8, col.darkened(0.06), Vector3.UP)
	k.loft([Vector3(0, 0.99 * l, 0.17), Vector3(0, 0.90 * l, 0.225), Vector3(0, 0.76 * l, 0.235), Vector3(0, 0.62 * l, 0.225), Vector3(0, 0.55 * l, 0.205)],
		[Vector2(0.12, 0.03), Vector2(0.165, 0.065), Vector2(0.150, 0.070), Vector2(0.090, 0.050), Vector2(0.025, 0.02)], 10, [col.darkened(0.30), col.darkened(0.04), col, col.darkened(0.04)], Vector3.BACK)

## Foulard noué, deux pans au vent avec franges.
static func _scarf(k: MeshKit, l: float) -> void:
	for q in [[0.96, 0.222, 0.052, 0.0], [1.08, 0.200, 0.050, 0.25]]:
		var pts := []
		for i in 15:
			var a: float = TAU * i / 14.0 + q[3]
			pts.append(Vector3(cos(a) * q[1], q[0] * l + 0.018 * sin(a * 2.0), sin(a) * q[1] * 0.92))
		k.loft(pts, _fill(15, Vector2(0.050, q[2])), 7, YELLOW if q[3] == 0.0 else YELLOW.darkened(0.08), Vector3.UP)
	k.ball(Vector3(0.09, 0.96 * l, 0.225), Vector3(0.062, 0.058, 0.05), YELLOW.darkened(0.12), 5, 8)
	for q in [[0.12, 0.10, 0.52, 0.0], [0.05, -0.05, 0.42, 0.8]]:
		var g := []
		for i in 8:
			var t := i / 7.0
			var c := Vector3(lerpf(0.09, q[0], t) + 0.03 * sin(t * 5.0 + q[3]), 0.96 * l + q[1] * t + 0.045 * sin(t * 6.5 + q[3]), 0.24 + q[2] * t)
			var w := 0.058 + 0.018 * t
			g.push_front([c + Vector3(-w, 0.02, 0), c, c + Vector3(w, -0.01, 0)])   # de l'arrière vers l'avant
		k.sheet(g, 0.026, func(i: int, _j: int) -> Color: return YELLOW.darkened(0.16) if i == 1 or i == 3 else YELLOW)
		for j in 4:   # franges
			var p: Vector3 = g[0][0].lerp(g[0][2], (j + 0.5) / 4.0) + Vector3(0, -0.012, 0)
			k.loft([p, p + Vector3(0, -0.012, 0.07)], [0.014, 0.008], 4, YELLOW.darkened(0.10), Vector3.UP)

# --- membres

static func _arm(k: MeshKit, kind: int, col: Color, l: float, upper: bool) -> void:
	var cut: int = STYLE[kind]
	var r: Array = ARM[cut] if upper else FORE[cut]
	var pts := []
	var rad := []
	var cols := []
	if upper:   # épaule arrondie
		for q in [[-0.80, 0.42], [-0.48, 0.82]]:
			pts.append(Vector3(0, q[0] * r[0], 0))
			rad.append(q[1] * r[0])
			cols.append(col)
	var n := 3
	for i in n + 1:
		var t := i / float(n)
		var w := lerpf(r[0], r[1], t * 2.0) if t < 0.5 else lerpf(r[1], r[2], t * 2.0 - 1.0)
		if cut == 1 and i > 0:   # couture entre deux boudins
			pts.append(Vector3(0, (t - 0.07) * l, 0))
			rad.append(w)
			cols.append(col.darkened(0.10))
			w -= 0.018
		elif cut != 3 and i > 0 and i < n:   # plis du tissu
			pts.append(Vector3(0, (t - 0.05) * l, 0))
			rad.append(w + 0.006)
			cols.append(col.darkened(0.05))
			w -= 0.007
		pts.append(Vector3(0, t * l, 0))
		rad.append(w)
		cols.append(col)
	var st := _stripe(kind, col)
	k.loft(pts, rad, 10, func(i: int, j: int) -> Color:
		return st if cut == 3 and (j == 0 or j == 9) else cols[mini(i, cols.size() - 1)])
	if cut == 3 and upper:   # brassard
		k.loft([Vector3(0, 0.55 * l, 0), Vector3(0, 0.72 * l, 0)], [r[1] + 0.006, r[1] + 0.003], 10, Color.WHITE)
	if not upper:   # poignet
		k.loft([Vector3(0, 0.76 * l, 0), Vector3(0, 0.80 * l, 0), Vector3(0, 0.90 * l, 0)], [r[2] * 0.9, r[2] + 0.010, r[2] + 0.006], 10, col.darkened(0.28))

static func _leg(k: MeshKit, kind: int, col: Color, l: float, upper: bool) -> void:
	var c := _pants(kind, col)
	var cut: int = STYLE[kind]
	var r: Array = THIGH[cut] if upper else SHIN[cut]
	var pts := []
	var rad := []
	var cols := []
	for q in ([[-0.18, 0.62, 0], [-0.08, 0.92, 0], [0.12, 1.0, 0], [0.40, 1.0, 1], [0.46, 0.95, 0], [0.78, 0.92, 1], [0.84, 0.83, 0], [1.0, 0.80, 0]] if upper
			else [[0.0, 0.98, 0], [0.16, 1.02, 1], [0.22, 0.95, 0], [0.55, 1.0, 1], [0.61, 0.93, 0], [0.84, 0.98, 0]]):
		pts.append(Vector3(0, q[0] * l, 0))
		rad.append(r[0] * q[1])
		cols.append(c.darkened(0.14) if q[2] == 1 else c)
	var st := _stripe(kind, col)
	k.loft(pts, rad, 10, func(i: int, j: int) -> Color:
		return st if cut == 3 and (j == 0 or j == 9) else cols[i])
	if upper and cut == 3:   # genouillère
		k.loft([Vector3(0, 0.80 * l, 0), Vector3(0, 0.88 * l, 0), Vector3(0, 0.99 * l, 0)], [0.09, r[2] + 0.014, r[2] + 0.012], 10, DARK)
	if not upper:   # revers sur la botte
		k.loft([Vector3(0, 0.80 * l, 0), Vector3(0, 0.84 * l, 0), Vector3(0, 0.95 * l, 0)], [r[2] * 0.9, r[2] + 0.012, r[2] + 0.008], 10, c.darkened(0.25))

## Poing fermé sur la poignée, centré sur l'origine ; +Y = prolongement de l'avant-bras, +Z = dos de la main.
static func _hand(k: MeshKit, kind: int) -> void:
	var c: Color = GLOVES[kind]
	var d := c.darkened(0.25)
	k.loft([Vector3(0, -0.150, 0.01), Vector3(0, -0.135, 0.01), Vector3(0, -0.075, 0.01), Vector3(0, -0.062, 0.01)], [0.066, 0.088, 0.080, 0.062], 10, d)
	k.loft([Vector3(0, -0.075, 0.012), Vector3(0, -0.035, 0.018), Vector3(0, 0.025, 0.026), Vector3(0, 0.065, 0.020), Vector3(0, 0.085, 0.012)],
		[Vector2(0.060, 0.052), Vector2(0.082, 0.058), Vector2(0.094, 0.056), Vector2(0.088, 0.046), Vector2(0.060, 0.026)], 10, c, Vector3.BACK, 0.8)
	if kind == 2:   # mitaines de cuir : un seul volume pour les doigts
		k.loft([Vector3(0, 0.050, 0.034), Vector3(0, 0.094, 0.004), Vector3(0, 0.080, -0.050), Vector3(0, 0.030, -0.066)],
			[Vector2(0.084, 0.030), Vector2(0.086, 0.036), Vector2(0.080, 0.032), Vector2(0.06, 0.02)], 10, c, Vector3.UP, 0.8)
	else:
		for i in 4:   # doigts repliés
			var x := 0.066 - i * 0.044
			var o := 0.0 if i in [1, 2] else -0.008
			k.loft([Vector3(x, 0.052 + o, 0.036), Vector3(x, 0.092 + o, 0.012), Vector3(x, 0.088 + o, -0.036), Vector3(x, 0.040, -0.058)], [0.021, 0.024, 0.023, 0.016], 6, c if i % 2 == 0 else c.darkened(0.07), Vector3.RIGHT)
		k.soft_box(Vector3(0, 0.012, 0.074), Vector3(0.12, 0.022, 0.07), d, 0.5, 8)   # protège-jointures
	k.loft([Vector3(-0.060, -0.030, 0.0), Vector3(-0.100, 0.010, -0.012), Vector3(-0.094, 0.055, -0.034), Vector3(-0.070, 0.076, -0.046)], [0.026, 0.030, 0.026, 0.014], 7, c.darkened(0.05), Vector3.BACK)

## Botte : l'origine est au creux du pied, pointe vers -Z, tige vers +Y.
static func _boot(k: MeshKit, kind: int) -> void:
	var c: Color = BOOTS[kind]
	var s: Color = SOLES[kind]
	k.loft([Vector3(0, -0.02, 0.035), Vector3(0, 0.08, 0.032), Vector3(0, 0.15, 0.032), Vector3(0, 0.165, 0.032), Vector3(0, 0.19, 0.032)],
		[Vector2(0.080, 0.090), Vector2(0.080, 0.086), Vector2(0.084, 0.088), Vector2(0.098, 0.100), Vector2(0.092, 0.094)], 10, [c, c, c.lightened(0.14), c.lightened(0.10)], Vector3.BACK)
	k.loft([Vector3(0, -0.005, 0.135), Vector3(0, 0.002, 0.110), Vector3(0, 0.012, 0.02), Vector3(0, 0.004, -0.08), Vector3(0, -0.014, -0.16), Vector3(0, -0.024, -0.215), Vector3(0, -0.032, -0.238)],
		[Vector2(0.050, 0.042), Vector2(0.080, 0.062), Vector2(0.084, 0.076), Vector2(0.090, 0.068), Vector2(0.094, 0.052), Vector2(0.076, 0.040), Vector2(0.040, 0.024)], 12, [c, c, c, c, c.lightened(0.08), c.lightened(0.08)], Vector3.UP, 0.75)
	var out := []   # semelle crantée
	for q in [[0.145, 0.050], [0.120, 0.086], [0.02, 0.086], [-0.08, 0.098], [-0.17, 0.100], [-0.235, 0.078], [-0.258, 0.040]]:
		out.append([Vector3(-q[1], -0.052, q[0]), Vector3(0, -0.052, q[0]), Vector3(q[1], -0.052, q[0])])
	k.sheet(out, 0.030, s)
	for z in [0.09, 0.02, -0.06, -0.13, -0.195]:
		k.box(Vector3(0, -0.090, z), Vector3(0.150, 0.020, 0.040), s.darkened(0.25))
	for i in 3:   # lacets ou sangles
		var z := -0.045 - i * 0.042
		k.loft([Vector3(-0.055, 0.052 - i * 0.012, z), Vector3(0, 0.082 - i * 0.012, z), Vector3(0.055, 0.052 - i * 0.012, z)], [0.008, 0.009, 0.008], 4, s.lightened(0.25), Vector3.FORWARD)

# --- têtes

static func _head(k: MeshKit, kind: int, col: Color) -> void:
	k.xf = Transform3D(Basis.from_scale(Vector3.ONE * HEAD_SIZE))
	match kind:
		0: _motocross(k)
		1: _snowboard(k)
		2: _hockey(k)
		3: _integral(k, Color("245fae") if col.b > 0.6 and col.r < 0.4 else Color("2f74c9"), ORANGE, true)
		4: _knit(k)
		5: _skate(k)
		6: _aviator(k)
		7: _integral(k, Color("eef1f5"), Color("d5292a"), false)
		8: _luge(k)

static func _ell(r: Vector3, c := Vector3.ZERO) -> Callable:
	return func(d: Vector3) -> Vector3: return c + d * r

static func _steps(a: float, b: float, n: int) -> Array:
	var o := []
	for i in n + 1:
		o.append(lerpf(a, b, float(i) / n))
	return o

## Verre de lunettes ou visière : cadre, verre et deux reflets en biais.
static func _lens(k: MeshKit, half: float, lo: float, hi: float, shape: Callable, frame: Color, glass: Color, rim := 0.0) -> void:
	if rim > 0.0:
		k.shell(_steps(-half, half, 12), _steps(lo, hi, 5), shape, frame)
		var edge := []   # jupe de mousse : ferme l'espace entre le cadre et le visage
		for q in [[-half, half, lo, lo], [half, half, lo, hi], [half, -half, hi, hi], [-half, -half, hi, lo]]:
			for i in 10:
				var a := deg_to_rad(lerpf(q[0], q[1], i / 10.0))
				var o := deg_to_rad(lerpf(q[2], q[3], i / 10.0))
				edge.append(shape.call(Vector3(sin(a), cos(a) * sin(o), -cos(a) * cos(o))))
		for i in edge.size():
			var a: Vector3 = edge[i]
			var b: Vector3 = edge[(i + 1) % edge.size()]
			k.quad(a, b, b * 0.80, a * 0.80, frame.darkened(0.25), Vector3(0, 0, -0.24))
		half -= rim
		lo += rim * 0.75
		hi -= rim * 0.75
	# les colonnes penchent au milieu : les bords des reflets restent nets
	var mid := (lo + hi) * 0.5
	var tilt := func(d: Vector3) -> Vector3:
		var a := rad_to_deg(asin(clampf(d.x, -1.0, 1.0)))
		var o := atan2(d.y, -d.z)
		a = deg_to_rad(a + 0.75 * (rad_to_deg(o) - mid) * maxf(0.0, 1.0 - pow(absf(a) / half, 2.0)))
		return shape.call(Vector3(sin(a), cos(a) * sin(o), -cos(a) * cos(o))) * (1.025 if rim > 0.0 else 1.0)
	var lat := []
	for t in [-1.0, -0.86, -0.7, -0.52, -0.34, -0.16, 0.0, 0.14, 0.34, 0.42, 0.52, 0.7, 0.86, 1.0]:
		lat.append(t * half)
	k.shell(lat, _steps(lo, hi, 4), tilt, func(a: float, o: float) -> Color:
		var u := a / half
		if (u > 0.14 and u < 0.34) or (u > 0.42 and u < 0.52):
			return glass.lightened(0.42)
		return glass.lerp(glass.lightened(0.16), clampf((o - lo) / (hi - lo), 0.0, 1.0)))

static func _face(k: MeshKit, eyes: bool) -> void:
	k.ball(Vector3(0, -0.045, -0.02), Vector3(0.222, 0.245, 0.238), SKIN, 10, 16)
	k.ball(Vector3(0, -0.075, -0.262), Vector3(0.030, 0.026, 0.030), SKIN.darkened(0.06), 5, 8)
	for x in [-1.0, 1.0]:
		k.ball(Vector3(x * 0.112, -0.105, -0.208), Vector3(0.040, 0.030, 0.022), Color("ee9c86"), 4, 8)
	k.sweep([Vector3(-0.055, -0.150, -0.224), Vector3(0.0, -0.166, -0.231), Vector3(0.060, -0.146, -0.224)], 0.008, Color("8c3f36"), 4, 2)
	if not eyes:
		return
	for x in [-1.0, 1.0]:
		k.ball(Vector3(x * 0.086, -0.010, -0.228), Vector3(0.044, 0.052, 0.024), Color("fdfdfb"), 6, 10)
		k.ball(Vector3(x * 0.080, -0.014, -0.244), Vector3(0.027, 0.036, 0.018), Color("4a2d1a"), 6, 8)
		k.ball(Vector3(x * 0.080 + 0.010, 0.002, -0.260), Vector3(0.008, 0.010, 0.005), Color.WHITE, 3, 6)
		k.sweep([Vector3(x * 0.045, 0.062, -0.244), Vector3(x * 0.085, 0.074, -0.238), Vector3(x * 0.130, 0.060, -0.216)], 0.011, Color("6b4226"), 5, 2)

## Motocross : flammes, casquette, mentonnière avancée et lunettes orange.
static func _motocross(k: MeshKit) -> void:
	var red := Color("d92a22")
	var org := Color("f47b20")
	k.ball(Vector3(0, -0.02, 0.01), Vector3(0.245, 0.265, 0.265), DARK, 8, 12)
	var paint := func(a: float, o: float):
		var s := absf(a)
		if s < 60.0 and (o < 24.0 or o > 318.0):
			return null   # ouverture des lunettes
		if s < 6.0 and o < 205.0:
			return YELLOW
		var fl := (o - 30.0) * 0.36   # flammes : pointes vers la nuque
		if s > 16.0 and s < 56.0 and o > 30.0 and o < 175.0:
			var tip := absf(s - 36.0) * 5.0 + fl * 1.4
			if tip < 42.0:
				return YELLOW
			if tip < 80.0:
				return org
		if s >= 60.0 and (o < 95.0 or o > 300.0):
			return org if fposmod(o, 60.0) < 34.0 else YELLOW
		return red
	k.shell([-90, -74, -60, -48, -36, -26, -16, -6, 6, 16, 26, 36, 48, 60, 74, 90],
		[-42, -30, -18, -6, 8, 24, 38, 52, 66, 80, 94, 108, 122, 136, 150, 164, 178, 192, 206, 220, 236], _ell(Vector3(0.290, 0.305, 0.325)), 
		func(a: float, o: float): return paint.call(a, o if o >= 0.0 else o + 360.0))
	# mentonnière
	k.loft([Vector3(0, -0.150, 0.03), Vector3(0, -0.158, -0.10), Vector3(0, -0.168, -0.22), Vector3(0, -0.174, -0.32), Vector3(0, -0.170, -0.385), Vector3(0, -0.166, -0.405)],
		[Vector2(0.272, 0.095), Vector2(0.276, 0.094), Vector2(0.232, 0.090), Vector2(0.158, 0.078), Vector2(0.100, 0.060), Vector2(0.066, 0.040)], 16,
		func(i: int, j: int) -> Color: return [red, [red, org][j % 2], [org, YELLOW][int(j % 8 in [1, 2, 5, 6])], YELLOW, org][i], Vector3.UP, 0.72)
	k.loft([Vector3(0, -0.166, -0.395), Vector3(0, -0.166, -0.418)], [Vector2(0.050, 0.030), Vector2(0.040, 0.022)], 8, DARK, Vector3.UP, 0.6)
	for x in [-1.0, 1.0]:
		for i in 2:   # évents latéraux
			k.soft_box(Vector3(x * (0.186 - i * 0.034), -0.175, -0.290 - i * 0.034), Vector3(0.050, 0.040, 0.020), DARK, 0.5, 8)
		k.loft([Vector3(x * 0.27, -0.01, 0.03), Vector3(x * 0.305, -0.01, 0.03)], [0.040, 0.030], 10, Color("c9ced4"), Vector3.UP)
	_lens(k, 61.0, -31.0, 25.0, _ell(Vector3(0.282, 0.292, 0.318)), DARK, Color("ff9a26"), 11.0)
	# casquette
	var g := []
	for i in 6:
		var t := i / 5.0
		var row := []
		for j in 9:
			var x := (j / 4.0 - 1.0) * lerpf(0.245, 0.185, t * t)
			row.append(Vector3(x, 0.240 + 0.034 * sin(t * 2.7) - 1.7 * x * x * (1.0 - 0.35 * t), lerpf(-0.115, -0.545, t) + 1.4 * x * x * t))
		g.append(row)
	k.sheet(g, 0.024, func(i: int, j: int) -> Color:
		if j == 3 or j == 4:
			return YELLOW if i < 4 else org
		return org if (j in [1, 6]) and i > 1 else red, red.darkened(0.35))
	for x in [-1.0, 1.0]:
		k.ball(Vector3(x * 0.205, 0.150, -0.165), Vector3(0.022, 0.022, 0.022), Color("c9ced4"), 4, 6)
	k.loft([Vector3(0, 0.300, -0.12), Vector3(0, 0.322, 0.0), Vector3(0, 0.292, 0.14), Vector3(0, 0.22, 0.24)], [Vector2(0.030, 0.012), Vector2(0.046, 0.022), Vector2(0.042, 0.020), Vector2(0.022, 0.010)], 8, org, Vector3.UP)

## Planche à neige : coque brune, bandeau tricoté, lunettes jaunes, bas du visage à découvert.
static func _snowboard(k: MeshKit) -> void:
	var br := Color("8a6239")
	_face(k, false)
	k.ball(Vector3(0, -0.02, 0.03), Vector3(0.250, 0.262, 0.255), DARK, 8, 12)
	k.shell([-90, -76, -62, -48, -36, -24, -12, 0, 12, 24, 36, 48, 62, 76, 90], _steps(26, 212, 14), _ell(Vector3(0.292, 0.300, 0.318), Vector3(0, 0.012, 0.012)),
		func(a: float, o: float) -> Color: return br.lightened(0.10) if absf(a) > 24.0 and absf(a) < 36.0 and o > 60.0 else (br.darkened(0.14) if o > 196.0 else br))
	k.shell([-90, -76, -62, -48, -24, 0, 24, 48, 62, 76, 90], [26, 212], _ell(Vector3(0.262, 0.270, 0.286), Vector3(0, 0.012, 0.012)), br.darkened(0.4))
	for x in [-1.0, 1.0]:   # oreillettes
		k.loft([Vector3(x * 0.225, -0.09, 0.055), Vector3(x * 0.278, -0.09, 0.055), Vector3(x * 0.298, -0.09, 0.055)], [Vector2(0.115, 0.150), Vector2(0.110, 0.145), Vector2(0.075, 0.105)], 12, Color("4a3527"), Vector3.UP, 0.85)
		k.sweep([Vector3(x * 0.255, -0.20, 0.02), Vector3(x * 0.17, -0.275, -0.09), Vector3(0, -0.300, -0.13)], 0.013, DARK, 5, 2)
		for z in [-0.07, 0.10]:   # aérations
			k.xf = k.xf * Transform3D(Basis(Vector3.BACK, -x * 0.42), Vector3(x * 0.125, 0.282, z))
			k.soft_box(Vector3.ZERO, Vector3(0.040, 0.022, 0.115), Color("3a281b"), 0.5, 8)
			k.xf = Transform3D(Basis.from_scale(Vector3.ONE * HEAD_SIZE))
	# bandeau côtelé au-dessus des lunettes, puis l'élastique jusqu'à la nuque
	k.shell(_steps(-78, 78, 26), [22, 27, 40, 45], func(d: Vector3) -> Vector3: return Vector3(0, 0.012, 0.012) + d * (Vector3(0.312, 0.322, 0.340) if d.y > 0.0 else Vector3(0.300, 0.300, 0.330)),
		func(a: float, _o: float) -> Color: return YELLOW if int(floorf((a + 78.0) / 6.0)) % 2 == 0 else YELLOW.darkened(0.14))
	for x in [-1.0, 1.0]:
		k.sweep([Vector3(x * 0.245, 0.020, -0.165), Vector3(x * 0.305, 0.035, -0.02), Vector3(x * 0.285, 0.040, 0.14), Vector3(x * 0.170, 0.040, 0.282), Vector3(0, 0.040, 0.338)], 0.022, YELLOW.darkened(0.10), 6, 2)
	_lens(k, 60.0, -20.0, 28.0, _ell(Vector3(0.288, 0.300, 0.318), Vector3(0, 0.0, -0.012)), YELLOW, Color("6b3f26"), 10.0)

## Hockey : coque blanche à panneaux, oreilles ajourées, visage visible derrière la grille.
static func _hockey(k: MeshKit) -> void:
	var w := Color("f4f6f8")
	var g := Color("c4ccd4")
	_face(k, true)
	k.ball(Vector3(0, 0.0, 0.035), Vector3(0.252, 0.262, 0.255), DARK, 8, 12)
	for x in [-0.12, -0.04, 0.05, 0.13]:   # mèches
		k.loft([Vector3(x, 0.150, -0.205), Vector3(x + 0.02, 0.095, -0.248), Vector3(x + 0.035, 0.055, -0.240)], [Vector2(0.050, 0.03), Vector2(0.036, 0.022), Vector2(0.006, 0.006)], 6, Color("6b4226"), Vector3.FORWARD)
	k.shell([-90, -76, -62, -50, -38, -26, -13, 0, 13, 26, 38, 50, 62, 76, 90], _steps(30, 216, 14), func(d: Vector3) -> Vector3:
		return Vector3(0, 0.012, 0.012) + d * Vector3(0.290, 0.302, 0.322) * (1.045 if absf(d.x) < 0.24 and d.y > 0.0 else 1.0),
		func(a: float, o: float) -> Color:
			if absf(a) > 26.0 and absf(a) < 38.0 and ((o > 62.0 and o < 86.0) or (o > 102.0 and o < 126.0)):
				return DARK   # aérations
			return g if absf(a) > 13.0 and absf(a) < 26.0 or o > 202.0 else w)
	k.shell([-90, -62, -38, -13, 13, 38, 62, 90], [30, 216], _ell(Vector3(0.262, 0.272, 0.288), Vector3(0, 0.012, 0.012)), Color("5b626b"))
	k.shell(_steps(-76, 76, 12), [26, 31, 36], _ell(Vector3(0.302, 0.314, 0.342), Vector3(0, 0.012, 0.010)), g)   # rebord du front
	for x in [-1.0, 1.0]:
		k.loft([Vector3(x * 0.215, -0.085, 0.045), Vector3(x * 0.278, -0.085, 0.045), Vector3(x * 0.296, -0.085, 0.045)], [Vector2(0.125, 0.150), Vector2(0.120, 0.145), Vector2(0.092, 0.115)], 12, w, Vector3.UP, 0.7)
		k.loft([Vector3(x * 0.28, -0.075, 0.05), Vector3(x * 0.302, -0.075, 0.05)], [0.052, 0.046], 10, DARK, Vector3.UP)
		k.loft([Vector3(x * 0.30, -0.075, 0.05), Vector3(x * 0.309, -0.075, 0.05)], [0.020, 0.018], 8, Color("d5292a"), Vector3.UP)
		k.ball(Vector3(x * 0.276, 0.075, -0.105), Vector3(0.020, 0.020, 0.020), Color("8d959e"), 4, 6)
	# grille bombée
	var wire := func(a: float, y: float) -> Vector3:
		var pinch := 1.0 - 0.9 * pow(maxf(0.0, -y - 0.06), 1.0)
		return Vector3(sin(a) * 0.278 * pinch, y, -cos(a) * (0.345 - 0.25 * maxf(0.0, y)) * (1.0 - 0.35 * maxf(0.0, -y - 0.18)) - 0.005)
	for y in [0.115, 0.045, -0.030, -0.105, -0.180, -0.250]:
		var p := []
		for i in 9:
			p.append(wire.call(deg_to_rad(lerpf(-74, 74, i / 8.0)), y))
		k.sweep(p, 0.0125 if y in [0.115, -0.250] else 0.0085, STEEL, 5, 1)
	for i in 8:
		var a := deg_to_rad(lerpf(-74, 74, i / 7.0))
		var p := []
		for y in [0.115, 0.03, -0.06, -0.15, -0.250]:
			p.append(wire.call(a, y))
		k.sweep(p, 0.0125 if i in [0, 7] else 0.0085, STEEL, 5, 1)
	k.loft([Vector3(-0.10, -0.262, -0.24), Vector3(0, -0.285, -0.285), Vector3(0.10, -0.262, -0.24)], [Vector2(0.03, 0.02), Vector2(0.045, 0.026), Vector2(0.03, 0.02)], 8, g, Vector3.UP)

## Moto intégral : bandes de course, visière fumée, aileron.
static func _integral(k: MeshKit, base: Color, trim: Color, wing: bool) -> void:
	var line := Color.WHITE if wing else Color("1f3f86")
	var form := func(d: Vector3) -> Vector3:   # menton avancé, nuque plongeante
		var chin := smoothstep(0.05, 0.75, -d.y) * smoothstep(-0.2, 0.8, -d.z)
		return Vector3(d.x * (0.288 - 0.030 * chin), d.y * 0.308 - 0.010 * chin, d.z * 0.330 - 0.060 * chin)
	k.shell([-90, -76, -64, -52, -42, -32, -22, -14, -7, 7, 14, 22, 32, 42, 52, 64, 76, 90], _steps(-90, 270, 26), form, func(a: float, o: float):
		var s := absf(a)
		if s < 64.0 and o > -16.0 and o < 26.0:
			return null
		if o < -34.0 or o > 214.0:   # mentonnière
			return line if s > 22.0 and s < 42.0 and o < 0.0 and o > -62.0 else (trim if s >= 42.0 and s < 64.0 and o < 0.0 and o > -62.0 else (DARK if s < 52.0 and (o < -76.0 or o > 238.0) else base))
		if s < 7.0:
			return line
		if s > 14.0 and s < 32.0 and o > 26.0:
			return trim
		if s > 32.0 and s < 42.0 and o > 90.0:
			return line
		return base)
	k.ball(Vector3(0, 0, 0.01), Vector3(0.262, 0.280, 0.296), DARK, 8, 12)
	_lens(k, 66.0, -19.0, 29.0, func(d: Vector3) -> Vector3: return form.call(d) * 1.018, DARK, Color("29323d"))
	for q in [-19.0, 29.0]:   # joint de visière
		var p := []
		for i in 11:
			var u := deg_to_rad(lerpf(-66, 66, i / 10.0))
			var o := deg_to_rad(q)
			p.append(form.call(Vector3(sin(u), cos(u) * sin(o), -cos(u) * cos(o))) * 1.02)
		k.sweep(p, 0.011, Color("171b21"), 5, 1)
	for x in [-1.0, 1.0]:
		k.loft([Vector3(x * 0.262, 0.025, -0.075), Vector3(x * 0.300, 0.025, -0.075)], [0.046, 0.034], 10, Color("171b21"), Vector3.UP)
	k.soft_box(Vector3(0, -0.215, -0.296), Vector3(0.13, 0.036, 0.05), DARK, 0.5, 8)   # prise d'air
	if not wing:
		return
	var g := []
	for i in 4:   # aileron arrière
		var row := []
		for j in 7:
			var x := (j / 3.0 - 1.0) * (0.13 + 0.012 * i)
			row.append(Vector3(x, 0.245 + 0.018 * i - 2.2 * x * x, lerpf(0.330, 0.130, i / 3.0)))
		g.append(row)
	k.sheet(g, 0.020, func(_i: int, j: int) -> Color: return Color.WHITE if j in [2, 3] else base.darkened(0.12), base.darkened(0.4))

## Snowracer : tuque rayée à pompon enfilée sur le casque, cache-oreilles à tresses, lunettes blanches.
static func _knit(k: MeshKit) -> void:
	var red := Color("d8322f")
	var cream := Color("f6efe0")
	var teal := Color("1b8f8a")
	_face(k, false)
	k.ball(Vector3(0, -0.02, 0.03), Vector3(0.250, 0.262, 0.255), DARK, 8, 12)
	var old := k.xf
	k.xf = old * Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3.ZERO)
	var prof := [[0.075, 0.300], [0.085, 0.322], [0.150, 0.318], [0.160, 0.290], [0.195, 0.272], [0.232, 0.242], [0.268, 0.198], [0.298, 0.138], [0.315, 0.070]]
	var pts := []
	var rad := []
	for q in prof:
		pts.append(Vector3(0, q[0], 0.012))
		rad.append(Vector2(q[1] * 0.985, q[1] * 1.05))
	k.loft(pts, rad, 24, func(i: int, j: int) -> Color:
		var c: Color = [cream, cream, cream, red, red, teal, red, red][i]
		return c.darkened(0.10) if j % 2 == 0 else c)
	for q in [[Vector3.ZERO, 0.092], [Vector3(0.045, 0.020, 0.02), 0.062], [Vector3(-0.045, 0.012, -0.02), 0.062], [Vector3(0.0, 0.045, -0.035), 0.060], [Vector3(-0.01, 0.035, 0.05), 0.060]]:
		k.ball(Vector3(0, 0.372, 0.012) + q[0], Vector3.ONE * q[1], cream, 5, 8)
	k.xf = old
	# arrière du casque et cache-oreilles
	k.shell(_steps(-90, 90, 14), _steps(104, 214, 8), _ell(Vector3(0.288, 0.296, 0.308), Vector3(0, 0.012, 0.012)), func(a: float, _o: float) -> Color: return red if int(absf(a) / 13.0) % 2 == 0 else red.darkened(0.10))
	for x in [-1.0, 1.0]:
		k.loft([Vector3(x * 0.230, -0.06, 0.045), Vector3(x * 0.285, -0.06, 0.045), Vector3(x * 0.302, -0.06, 0.045)], [Vector2(0.125, 0.170), Vector2(0.120, 0.165), Vector2(0.085, 0.125)], 12, red, Vector3.UP, 0.85)
		for i in 5:   # tresse
			k.ball(Vector3(x * (0.262 + 0.012 * (i % 2)), -0.225 - i * 0.042, -0.01 - 0.010 * i), Vector3(0.026, 0.028, 0.026), [cream, teal, red][i % 3], 4, 7)
	_goggles(k, Color("f4f6f8"), Color("3b8fd6"), teal)

static func _goggles(k: MeshKit, frame: Color, glass: Color, strap: Color) -> void:
	for x in [-1.0, 1.0]:
		k.sweep([Vector3(x * 0.245, 0.010, -0.165), Vector3(x * 0.315, 0.020, -0.02), Vector3(x * 0.300, 0.030, 0.14), Vector3(x * 0.170, 0.030, 0.290), Vector3(0, 0.030, 0.336)], 0.022, strap, 6, 2)
	_lens(k, 60.0, -22.0, 24.0, _ell(Vector3(0.288, 0.300, 0.318), Vector3(0, 0.0, -0.012)), frame, glass, 10.0)

## Trottinette : bol de skate turquoise, visage à découvert, mèches qui dépassent.
static func _skate(k: MeshKit) -> void:
	var c := Color("16a7a0")
	_face(k, true)
	k.ball(Vector3(0, -0.01, 0.03), Vector3(0.248, 0.258, 0.252), DARK, 8, 12)
	for x in [-0.15, -0.07, 0.02, 0.10, 0.17]:
		k.loft([Vector3(x, 0.135, -0.205), Vector3(x + 0.015, 0.085, -0.245), Vector3(x + 0.035, 0.040, -0.232)], [Vector2(0.050, 0.03), Vector2(0.038, 0.024), Vector2(0.006, 0.006)], 6, Color("d9822b"), Vector3.FORWARD)
	for x in [-0.14, -0.05, 0.05, 0.14]:   # nuque
		k.loft([Vector3(x, -0.06, 0.245), Vector3(x * 1.1, -0.17, 0.262), Vector3(x * 1.2, -0.27, 0.300)], [Vector2(0.060, 0.035), Vector2(0.050, 0.030), Vector2(0.010, 0.010)], 6, Color("d9822b"), Vector3.BACK)
	k.shell([-90, -76, -62, -50, -38, -26, -13, 0, 13, 26, 38, 50, 62, 76, 90], _steps(28, 196, 14), _ell(Vector3(0.294, 0.310, 0.322), Vector3(0, 0.012, 0.012)), func(a: float, o: float) -> Color:
		var s := absf(a)
		if s > 13.0 and s < 26.0 and ((o > 64.0 and o < 88.0) or (o > 112.0 and o < 136.0)):
			return DARK
		if s > 38.0 and s < 50.0 and o > 88.0 and o < 124.0:
			return DARK
		return Color("f4f6f8") if s < 13.0 else c)
	k.shell([-90, -62, -38, -13, 13, 38, 62, 90], [28, 196], _ell(Vector3(0.258, 0.270, 0.284), Vector3(0, 0.012, 0.012)), Color("20252c"))
	var rim := []
	for i in 13:
		var a := deg_to_rad(lerpf(-90, 90, i / 12.0))
		rim.append(Vector3(sin(a) * 0.298, 0.012 + cos(a) * 0.146, 0.012 - cos(a) * 0.286))
	k.sweep(rim, 0.014, c.darkened(0.3), 5, 1)
	for x in [-1.0, 1.0]:
		k.loft([Vector3(x * 0.235, -0.045, 0.05), Vector3(x * 0.285, -0.045, 0.05), Vector3(x * 0.298, -0.045, 0.05)], [Vector2(0.085, 0.120), Vector2(0.080, 0.115), Vector2(0.055, 0.085)], 12, c.darkened(0.08), Vector3.UP, 0.8)
		k.sweep([Vector3(x * 0.262, -0.13, 0.02), Vector3(x * 0.19, -0.245, -0.10), Vector3(0, -0.292, -0.15)], 0.014, DARK, 5, 2)

## Tube : casque d'aviateur en cuir doublé de mouton, grosses lunettes rondes.
static func _aviator(k: MeshKit) -> void:
	var hide := Color("7a4a2a")
	var wool := Color("f1e6cf")
	_face(k, false)
	k.ball(Vector3(0, -0.02, 0.03), Vector3(0.250, 0.262, 0.255), hide.darkened(0.4), 8, 12)
	k.shell([-90, -76, -62, -48, -34, -20, -7, 7, 20, 34, 48, 62, 76, 90], _steps(34, 212, 14), _ell(Vector3(0.290, 0.302, 0.314), Vector3(0, 0.012, 0.012)),
		func(a: float, _o: float) -> Color: return hide.darkened(0.28) if absf(a) < 7.0 else (hide.lightened(0.05) if absf(a) < 34.0 else hide))
	for i in 13:   # bourrelet de mouton au front
		var a := deg_to_rad(lerpf(-82, 82, i / 12.0))
		k.ball(Vector3(sin(a) * 0.270, 0.165 + 0.03 * cos(a), -cos(a) * 0.262), Vector3(0.064, 0.050, 0.050), wool if i % 2 == 0 else wool.darkened(0.05), 5, 8)
	for x in [-1.0, 1.0]:
		k.loft([Vector3(x * 0.225, -0.10, 0.03), Vector3(x * 0.276, -0.10, 0.03), Vector3(x * 0.292, -0.10, 0.03)], [Vector2(0.115, 0.185), Vector2(0.110, 0.180), Vector2(0.080, 0.145)], 12, hide, Vector3.UP, 0.85)
		for i in 9:   # laine autour des oreilles
			var a := TAU * i / 9.0
			k.ball(Vector3(x * 0.268, -0.10 + 0.180 * sin(a), 0.03 + 0.112 * cos(a)), Vector3(0.036, 0.060, 0.056), wool, 4, 7)
		k.sweep([Vector3(x * 0.262, -0.27, 0.0), Vector3(x * 0.18, -0.300, -0.09), Vector3(0, -0.312, -0.13)], 0.014, hide.darkened(0.3), 5, 2)
		# lunettes : un hublot par œil
		var at := Vector3(x * 0.112, 0.010, -0.225)
		var out := Vector3(x * 0.32, 0.02, -1.0).normalized()
		k.loft([at, at + out * 0.060, at + out * 0.075, at + out * 0.070], [0.108, 0.108, 0.094, 0.080], 14, Color("c98a45"), Vector3.UP)
		k.loft([at + out * 0.050, at + out * 0.072, at + out * 0.082], [0.084, 0.080, 0.045], 14, func(i: int, j: int) -> Color: return Color("ffd98a") if i == 1 and j in [2, 3, 4] else Color("f0a53a"), Vector3.UP)
		k.sweep([Vector3(x * 0.205, 0.015, -0.225), Vector3(x * 0.305, 0.030, -0.06), Vector3(x * 0.305, 0.040, 0.12), Vector3(x * 0.170, 0.045, 0.286), Vector3(0, 0.045, 0.332)], 0.020, Color("3a281b"), 6, 2)
	k.sweep([Vector3(-0.035, 0.015, -0.268), Vector3(0, 0.022, -0.276), Vector3(0.035, 0.015, -0.268)], 0.014, Color("c98a45"), 5, 2)

## Luge : casque rétro crème, longue visière bulle qui descend jusqu'au menton.
static func _luge(k: MeshKit) -> void:
	var cream := Color("f3ead6")
	var red := Color("c8262b")
	k.ball(Vector3(0, -0.02, 0.01), Vector3(0.250, 0.275, 0.270), DARK, 8, 12)
	k.shell([-90, -76, -64, -50, -38, -26, -17, -8, 8, 17, 26, 38, 50, 64, 76, 90], _steps(24, 226, 16), _ell(Vector3(0.288, 0.306, 0.322)), func(a: float, _o: float) -> Color:
		var s := absf(a)
		return red if s < 8.0 or (s > 17.0 and s < 26.0) else cream)
	for x in [-1.0, 1.0]:
		k.loft([Vector3(x * 0.215, -0.075, 0.035), Vector3(x * 0.276, -0.075, 0.035), Vector3(x * 0.294, -0.075, 0.035)], [Vector2(0.150, 0.170), Vector2(0.145, 0.165), Vector2(0.105, 0.120)], 12, cream, Vector3.UP, 0.8)
		k.loft([Vector3(x * 0.285, 0.030, -0.045), Vector3(x * 0.312, 0.030, -0.045)], [0.040, 0.030], 10, Color("c9ced4"), Vector3.UP)
	_lens(k, 70.0, -52.0, 30.0, func(d: Vector3) -> Vector3: return d * Vector3(0.296, 0.310, 0.345), Color("c9ced4"), Color("6fb6de"))
