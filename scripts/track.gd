class_name Track
extends Node3D
## Surface d'une piste, construite à partir des données d'une Course.
## Tout est décrit en coordonnées de piste : s = distance parcourue, d = écart
## latéral (+ = droite). La surface est une fonction analytique height(s, d) :
## elle sert à la fois à la physique et au rendu, donc aucune collision à éditer.

const LANES := 4             # couloirs fermés
const LANE_W := 3.3
const BANK_K := 0.021        # courbure donnant une paroi complète
const RAMP_H := 4.2          # raccourci surélevé
const RAMP_W := 5.4
const DIP_COLS := 17
const DIP_STEP := 2
const DIP_R := 4.0           # m : rayon où l'on cherche un creux
const DIP_LOW := 0.05        # courbure (1/m) où la teinte commence, puis où elle est complète
const DIP_HIGH := 0.32
const KICK_POW := 1.5        # tremplins : la lèvre se redresse de plus en plus

var course: Course
var length := 0
var cx := PackedFloat32Array()
var cy := PackedFloat32Array()
var cz := PackedFloat32Array()
var yaw := PackedFloat32Array()
var curv := PackedFloat32Array()
var hw := PackedFloat32Array()
var drag := PackedFloat32Array()  # frein de la neige, 0..1
var grade := PackedFloat32Array()  # pente (+ = descend)
var bank := PackedFloat32Array()   # paroi : -1 (à gauche) .. +1 (à droite)
var ex := PackedFloat32Array()   # largeur supplémentaire à droite (raccourci)
var el := PackedFloat32Array()   # élévation du raccourci
var bounds := Rect2()
var _dip := PackedFloat32Array()   # creux de la neige, 0..1 : DIP_COLS valeurs tous les DIP_STEP mètres
var noise := FastNoiseLite.new()

func _init(c: Course = null) -> void:
	course = c if c else CourseQuebec.new()
	noise.seed = course.noise_seed
	noise.frequency = 0.018
	_layout()

func _layout() -> void:
	var k0 := PackedFloat32Array()
	var sl0 := PackedFloat32Array()
	var w0 := PackedFloat32Array()
	var f0 := PackedFloat32Array()
	for sec in course.sections:
		for i in int(sec[0]):
			k0.append(deg_to_rad(sec[1]) / sec[0])
			sl0.append(sec[2])
			w0.append(sec[3])
			f0.append(sec[4])
	length = k0.size()
	curv = _blur(k0, 13)
	grade = _blur(_blur(sl0, 9), 7)
	for x in _blur(_blur(k0, 10), 6):
		bank.append(clampf(x / BANK_K, -1.0, 1.0))
	hw = _blur(w0, 11)
	drag = _blur(f0, 8)
	var p := Vector3.ZERO
	var a := 0.0
	for i in length:
		cx.append(p.x); cy.append(p.y); cz.append(p.z)
		yaw.append(a)
		p += Vector3(-sin(a), -grade[i], -cos(a))
		a += curv[i]
		var s := float(i)
		var e := smoothstep(course.ramp_a - 46, course.ramp_a - 20, s) * (1.0 - smoothstep(course.ramp_b + 14, course.ramp_b + 42, s))
		ex.append(e * RAMP_W)
		el.append(smoothstep(course.ramp_a + 4, course.ramp_a + 38, s) * RAMP_H if s <= course.ramp_b else 0.0)

func _blur(src: PackedFloat32Array, r: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for i in src.size():
		var t := 0.0
		for j in range(-r, r + 1):
			t += src[clampi(i + j, 0, src.size() - 1)]
		out.append(t / (2 * r + 1))
	return out

func _at(arr: PackedFloat32Array, s: float) -> float:
	s = clampf(s, 0.0, length - 1.001)
	var i := int(s)
	return lerpf(arr[i], arr[i + 1], s - i)

func yaw_at(s: float) -> float: return _at(yaw, s)
func curv_at(s: float) -> float: return _at(curv, s)
func grade_at(s: float) -> float: return _at(grade, s)
func drag_at(s: float) -> float: return _at(drag, s)
func bank_at(s: float) -> float: return _at(bank, s)
## Courbure verticale (négative = crête, positive = creux).
func vcurv_at(s: float) -> float: return (grade_at(s - 3.0) - grade_at(s + 3.0)) / 6.0

## Altitude du centre, lissée (Hermite) pour éviter tout à-coup à haute vitesse.
func center_y(s: float) -> float:
	s = clampf(s, 0.0, length - 1.001)
	var i := int(s)
	var t := s - i
	var m0 := -0.5 * (grade[maxi(i - 1, 0)] + grade[i])
	var m1 := -0.5 * (grade[i] + grade[i + 1])
	var t2 := t * t
	var t3 := t2 * t
	return cy[i] * (2 * t3 - 3 * t2 + 1) + m0 * (t3 - 2 * t2 + t) + cy[i + 1] * (3 * t2 - 2 * t3) + m1 * (t3 - t2)

## Pente de la paroi vers l'extérieur du virage, au point (s, d).
func bank_slope(s: float, d: float) -> float:
	var b := bank_at(s)
	var w := half_width(s)
	var x := clampf((d * signf(b) / w + 0.35) / 1.35, 0.0, 1.0)
	return course.bank_h * absf(b) * 2.6 * pow(x, 1.6) / (1.35 * w)

## Écart latéral où la paroi équilibre la force centrifuge.
func balance_d(s: float, v: float) -> float:
	var b := bank_at(s)
	var w := half_width(s)
	if absf(b) < 0.05:
		return 0.0
	var need := minf(v * v * absf(curv_at(s)) / 28.0, 3.0)
	var x := pow(need / (course.bank_h * absf(b) * 2.6 / (1.35 * w)), 1.0 / 1.6)
	return signf(b) * clampf(x * 1.35 - 0.35, -0.2, 0.84) * w

func half_width(s: float) -> float: return _at(hw, s)
func right_edge(s: float) -> float: return _at(hw, s) + _at(ex, s)
func forward(s: float) -> Vector3:
	var a := yaw_at(s)
	return Vector3(-sin(a), 0, -cos(a))
func right(s: float) -> Vector3:
	var a := yaw_at(s)
	return Vector3(cos(a), 0, -sin(a))
func center(s: float) -> Vector3:
	return Vector3(_at(cx, s), center_y(s), _at(cz, s))

## Position monde sur la surface.
func point(s: float, d: float, up := 0.0) -> Vector3:
	var p := center(s) + right(s) * d
	p.y = height(s, d) + up
	return p

## Position monde -> (s, d), à partir d'une estimation de s.
func locate(p: Vector3, hint: float) -> Vector2:
	var s := hint
	var lat := 0.0
	for i in 3:
		var rel := p - center(s)
		lat = rel.dot(right(s))
		s = clampf(s + rel.dot(forward(s)) / maxf(0.35, 1.0 + curv_at(s) * lat), 0.0, length - 1.01)
	return Vector2(s, (p - center(s)).dot(right(s)))

## Couloirs de la glissade : numéro 0..3 de gauche à droite, et axe d'un couloir.
func lane_of(d: float) -> int:
	return clampi(floori(d / LANE_W + LANES * 0.5), 0, LANES - 1)
func lane_center(i: int) -> float:
	return (i - (LANES - 1) * 0.5) * LANE_W
func in_lanes(s: float) -> bool:
	return s > course.lane_a and s < course.lane_b

func on_shortcut(s: float, d: float) -> bool:
	return s > course.ramp_a and s <= course.ramp_b and d > half_width(s) + 0.05

func height(s: float, d: float) -> float:
	var w := half_width(s)
	var e := _at(ex, s)
	var y := center_y(s)
	var bk := bank_at(s)
	# paroi courbe côté extérieur du virage, façon piste de luge olympique
	var x := clampf((clampf(d, -w, w) * signf(bk) / w + 0.35) / 1.35, 0.0, 1.0)
	y += course.bank_h * absf(bk) * pow(x, 2.6)
	var b := maxf(0.0, absf(d) - 0.6 * w)
	var lip := minf(b * b * 0.07, 2.0) * (1.0 - absf(bk))
	if d > 0.0:
		lip *= 1.0 - minf(1.0, e / 2.0)
	y += lip
	if d > w + 0.02 and s <= course.ramp_b:
		y += _at(el, minf(s, course.ramp_b - 0.001))
	y += _kick_h(s, d) + course.relief(self, s, d)
	if s > length - 26.0:
		var t := (s - (length - 26.0)) / 26.0
		y += t * t * 5.0
	return y

func normal(s: float, d: float) -> Vector3:
	var w := right_edge(s)
	var a := point(s - 0.6, d)
	var b := point(s + 0.6, d)
	var l := point(s, maxf(d - 0.5, -half_width(s)))
	var r := point(s, minf(d + 0.5, w))
	var nn := (b - a).cross(l - r)
	nn = nn if nn.y > 0 else -nn
	nn = nn.normalized()
	return nn if nn.y > 0.28 else Vector3.UP

var ice_on := true   # coupé par les tests pour comparer avec et sans glace
func ice(s: float, d: float) -> float:
	if not ice_on:
		return 0.0
	var m := 0.0
	for q in course.ice:
		if s > q[0] - 1.0 and s < q[1] + 1.0:
			var t: float = clampf((s - q[0]) / (q[1] - q[0]), 0, 1)
			var c: float = lerpf(q[2], q[3], smoothstep(0.0, 1.0, t))
			var taper: float = clampf(minf(s - q[0], q[1] - s) / 6.0, 0.0, 1.0)
			m = maxf(m, clampf((q[4] * sqrt(taper) - absf(d - c)) / 1.0 + 0.5, 0.0, 1.0))
	return m

func powder(s: float, d: float) -> float:
	var w := half_width(s)
	var r := w + _at(ex, s)
	if on_shortcut(s, d) or (s > course.slide_a - 10.0 and s < course.slide_b):
		return 0.0
	var m := smoothstep(w - 2.6, w - 1.8, -d) if d < 0 else (smoothstep(r - 2.6, r - 1.8, d) if r < w + 2.0 else 0.0)
	m *= 1.0 - clampf(bank_at(s) * signf(d), 0.0, 1.0)   # paroi glacée : pas de poudreuse
	m = course.powder(self, s, d, m)
	return maxf(m, smoothstep(length - 34.0, length - 24.0, s))

func is_wood(s: float, d: float) -> bool:
	for q in course.kickers:
		if s > q[0] - 0.1 and s < q[1] + 0.1 and d > q[3] - 0.1 and d < q[4] + 0.1 and genre(q) == "kick":
			return true
	return course.wood(self, s, d)

# ---------------------------------------------------------------- terrain

## Hauteur du terrain environnant (hors piste).
func terrain_y(x: float, z: float) -> float:
	var best := 1e12
	var bi := 0
	var sw := 0.0
	var sy := 0.0
	for i in range(0, length, 12):
		var dx := x - cx[i]
		var dz := z - cz[i]
		var q := dx * dx + dz * dz
		if q < best:
			best = q
			bi = i
		var w := 1.0 / ((q + 900.0) * (q + 900.0))   # pentes larges et arrondies
		sw += w
		sy += w * cy[i]
	for i in range(maxi(0, bi - 11), mini(length, bi + 12)):
		var q := (x - cx[i]) * (x - cx[i]) + (z - cz[i]) * (z - cz[i])
		if q < best:
			best = q
			bi = i
	var by := cy[bi]
	var dist := maxf(0.0, sqrt(best) - maxf(0.0, hw[bi] - 10.0))   # une piste large repousse le terrain
	var hills := noise.get_noise_2d(x, z) * 9.0 * smoothstep(40.0, 120.0, dist) + noise.get_noise_2d(x * 4.0, z * 4.0) * 0.8
	var far := sy / sw + hills - maxf(0.0, dist - 95.0) * 0.45
	far = course.terrain(self, x, z, bi, dist, far)
	if bi < course.wild_b:   # hors-piste : le terrain rejoint la neige presque tout de suite
		return lerpf(by - 5.0, far, smoothstep(12.0, 32.0, dist))
	return lerpf(by - 5.0, far, smoothstep(17.0, 58.0, dist))

# ---------------------------------------------------------------- rendu

## Courbure de la neige (1/m, + = creux) sur une grille de DIP_COLS points tous les DIP_STEP mètres.
func _curvatures() -> PackedFloat32Array:
	var rows := (length - 1) / DIP_STEP + 1
	var y := PackedFloat32Array()
	for i in rows:
		var s := float(i * DIP_STEP)
		var w := half_width(s)
		for j in DIP_COLS:
			y.append(_flat_height(s, lerpf(-w, w, float(j) / (DIP_COLS - 1))))
	var out := PackedFloat32Array()
	var di := int(DIP_R) / DIP_STEP
	for i in rows:
		var gap := 2.0 * half_width(i * DIP_STEP) / (DIP_COLS - 1)
		var dj := clampi(roundi(DIP_R / gap), 1, DIP_COLS / 2)
		for j in DIP_COLS:
			var a := clampi(j, dj, DIP_COLS - 1 - dj)   # au bord : courbure du profil voisin
			var k := i * DIP_COLS
			var bend := (y[k + a - dj] + y[k + a + dj] - 2.0 * y[k + a]) / pow(dj * gap, 2.0)
			if i >= di and i < rows - di:
				var n := di * DIP_COLS
				bend += (y[k + j - n] + y[k + j + n] - 2.0 * y[k + j]) / pow(di * DIP_STEP, 2.0)
			out.append(bend)
	return out

## Creux de la neige en ce point, 0..1.
func dip(s: float, d: float) -> float:
	if _dip.is_empty():
		for k in _curvatures():
			_dip.append(smoothstep(DIP_LOW, DIP_HIGH, k))
	var rows := _dip.size() / DIP_COLS
	var x := clampf(s / DIP_STEP, 0.0, rows - 1.001)
	var z := clampf((d / half_width(s) + 1.0) * 0.5, 0.0, 1.0) * (DIP_COLS - 1.001)
	var i := int(x)
	var j := int(z)
	var a := lerpf(_dip[i * DIP_COLS + j], _dip[i * DIP_COLS + j + 1], z - j)
	var b := lerpf(_dip[(i + 1) * DIP_COLS + j], _dip[(i + 1) * DIP_COLS + j + 1], z - j)
	return lerpf(a, b, x - i)

func build_meshes() -> void:
	var mat: ShaderMaterial = preload("res://materials/piste.tres").duplicate()   # wild_b change d'une piste à l'autre
	mat.set_shader_parameter("wild_b", course.wild_b)
	for i in range(0, length - 1, 95):
		var hi := mini(i + 95, length - 1)
		add_child(_strip(i, hi, mat, false))
		if hi > course.ramp_a - 47 and i < course.ramp_b + 43:
			add_child(_strip(maxi(i, int(course.ramp_a) - 47), mini(hi, int(course.ramp_b) + 43), mat, true))
	for q in course.kickers:
		add_child(_kicker(q, mat) if genre(q) == "kick" else (_drop(q, mat) if genre(q) == "drop" else (_cliff(q, mat) if genre(q) == "cliff" else _box(q))))
	if course.wild_b > 0.0:
		_apron(mat)
	_walls()
	_terrain()

func _strip(i0: int, i1: int, mat: Material, extra: bool) -> MeshInstance3D:
	var most := 0.0
	for i in range(i0, i1 + 1):
		most = maxf(most, hw[i])
	var cols := 9 if extra else maxi(33, mini(61, int(most * 2.2) / 2 * 2 + 1))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(i0, i1 + 1):
		var s := float(i)
		var w := half_width(s)
		var c := center(s)
		var r := right(s)
		for j in cols:
			var t := float(j) / (cols - 1)
			var d := lerpf(w + 0.03, w + maxf(ex[i], 0.04), t) if extra else lerpf(-w, w, t)
			var p := c + r * d
			p.y = _flat_height(s, d)
			st.set_uv(Vector2(d, s))
			st.set_uv2(Vector2(0.0 if extra else dip(s, d), 0))
			st.set_color(Color(powder(s, d), 1.0 if (is_wood(s, d) and not _on_kicker(s, d)) else 0.0, 0.0 if s < course.wild_b else absf(bank_at(s)), ice(s, d)))
			st.add_vertex(p)
	for i in i1 - i0:
		if extra and i + i0 == int(course.ramp_b):
			continue
		for j in cols - 1:
			var a := i * cols + j
			for q in [a, a + cols, a + 1, a + 1, a + cols, a + cols + 1]:
				st.add_index(q)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	return mi

func _on_kicker(s: float, d: float) -> bool:
	for q in course.kickers:
		if s > q[0] - 0.1 and s < q[1] + 0.1 and d > q[3] - 0.1 and d < q[4] + 0.1:
			return true
	return false

func _kick_h(s: float, d: float) -> float:
	for q in course.kickers:
		if s > q[0] and s < q[1] and d > q[3] and d < q[4]:
			return _drop_h(q, s, d) if genre(q) == "drop" else rise(q, (s - q[0]) / (q[1] - q[0]))
	return 0.0

## Bord irrégulier d'une falaise naturelle : la barre rocheuse avance et recule de quelques mètres.
func lip(q: Array, d: float) -> float:
	return q[1] - 2.2 * (2.0 + sin(d * 0.41 + q[0]) + sin(d * 0.97 + q[1]) * 0.6 + 0.4 * sin(d * 2.3)) * 0.5

## Falaise naturelle : la pente s'adoucit jusqu'à une vire presque plate, puis le sol manque. Les bouts s'effacent en épaules.
func _drop_h(q: Array, s: float, d: float) -> float:
	var e := lip(q, d)
	if s >= e:
		return 0.0
	var side := clampf(q[2] * 0.8, 5.0, (q[4] - q[3]) * 0.33)
	var m := smoothstep(q[3], q[3] + side, d) * (1.0 - smoothstep(q[4] - side, q[4], d))
	var u := clampf((s - q[0]) / (e - q[0]), 0.0, 1.0)
	return q[2] * m * u * u

static func genre(q: Array) -> String:
	return q[5] if q.size() > 5 else "kick"

## Profil d'un tremplin, d'un saut de neige et de roc ou d'un module, u = 0..1 du pied à la lèvre.
static func rise(q: Array, u: float) -> float:
	match genre(q):
		"cliff": return q[2] * pow(u, 1.2)
		"box": return q[2] * smoothstep(0.0, 0.28, u)
	return q[2] * pow(u, KICK_POW)

## Sur le dessus d'un module de snowpark ?
func on_box(s: float, d: float) -> bool:
	for q in course.kickers:
		if s > q[0] and s < q[1] and d > q[3] and d < q[4] and genre(q) == "box":
			return true
	return false

func _flat_height(s: float, d: float) -> float:
	return height(s, d) - _kick_h(s, d)

func _kicker(q: Array, mat: Material) -> Node3D:
	var root := Node3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 18
	var cols := 8
	var kit := MeshKit.new()
	for i in rows + 1:
		var s := lerpf(q[0], q[1] - 0.01, float(i) / rows)
		for j in cols + 1:
			var d := lerpf(q[3] + 0.01, q[4] - 0.01, float(j) / cols)
			st.set_uv(Vector2(d, s))
			st.set_uv2(Vector2.ZERO)
			st.set_color(Color(0, 1, 0, 0))
			st.add_vertex(point(s, d, 0.05))
	for i in rows:
		for j in cols:
			var a := i * (cols + 1) + j
			for v in [a, a + cols + 1, a + 1, a + 1, a + cols + 1, a + cols + 2]:
				st.add_index(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	root.add_child(mi)
	var wood := SledModels.WOOD
	for d in [q[3], (q[3] + q[4]) * 0.5, q[4]]:
		for t in [0.45, 0.72, 0.98]:
			var s := lerpf(q[0], q[1], t)
			var dd: float = clampf(d, q[3] + 0.05, q[4] - 0.05)
			var top := point(s - 0.02, dd)
			var bot := top
			bot.y = _flat_height(s, dd) - 0.3
			kit.cyl(bot, top, 0.12, 0.12, 5, wood.darkened(0.25))
	# flancs pleins : le tremplin se lit de loin comme une vraie rampe
	for d in [q[3] + 0.03, q[4] - 0.03]:
		for i in 12:
			var sa := lerpf(q[0] + 0.02, q[1] - 0.02, i / 12.0)
			var sb := lerpf(q[0] + 0.02, q[1] - 0.02, (i + 1) / 12.0)
			var ta := point(sa, d, 0.04)
			var tb := point(sb, d, 0.04)
			var ga := ta
			var gb := tb
			ga.y = _flat_height(sa, d) - 0.4
			gb.y = _flat_height(sb, d) - 0.4
			kit.quad(ga, gb, tb, ta, Color("f07a24") if i % 2 == 0 else Color("f6f3ec"), (ga + tb) * 0.5 - right(sa) * signf(d))
	# fanions aux coins de la lèvre
	for d in [q[3] + 0.1, q[4] - 0.1]:
		var f0 := point(q[1] - 0.1, d)
		kit.cyl(f0, f0 + Vector3(0, 2.6, 0), 0.06, 0.05, 5, Color("f6f3ec"))
		var fl := f0 + Vector3(0, 2.2, 0)
		kit.tri(fl + Vector3(0, 0.38, 0), fl - Vector3(0, 0.38, 0), fl + right(q[1]) * signf(d) * 1.1, Color("e5322d"), fl - forward(q[1]))
		kit.tri(fl + Vector3(0, 0.38, 0), fl - Vector3(0, 0.38, 0), fl + right(q[1]) * signf(d) * 1.1, Color("e5322d"), fl + forward(q[1]))
	# bordures orangées bien visibles
	for d in [q[3] + 0.08, q[4] - 0.08]:
		var path := []
		for i in 6:
			path.append(point(lerpf(q[0] + 0.05, q[1] - 0.02, i / 5.0), d, 0.10))
		kit.tube(path, 0.09, Color("f07a24"))
	kit.tube([point(q[1] - 0.02, q[3] + 0.05, 0.06), point(q[1] - 0.02, q[4] - 0.05, 0.06)], 0.09, Color("f2b52a"))
	root.add_child(kit.node())
	return root

## Falaise : dessus en neige comme la piste, front et flancs de roc, corniche au bord du vide.
func _cliff(q: Array, mat: Material) -> Node3D:
	var root := Node3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(q[0])
	var rows := maxi(8, int((q[1] - q[0]) / 1.5))
	var cols := maxi(6, int((q[4] - q[3]) / 1.2))
	for i in rows + 1:
		var s := lerpf(q[0], q[1] - 0.01, float(i) / rows)
		for j in cols + 1:
			var d := lerpf(q[3] + 0.01, q[4] - 0.01, float(j) / cols)
			st.set_uv(Vector2(d, s))
			st.set_uv2(Vector2(dip(s, d), 0))
			st.set_color(Color(maxf(powder(s, d), smoothstep(q[1] - 4.0, q[1], s) * 0.9), 0, 0, ice(s, d)))
			st.add_vertex(point(s, d, 0.04 if i > 0 else -0.08))
	for i in rows:
		for j in cols:
			var a := i * (cols + 1) + j
			for v in [a, a + cols + 1, a + 1, a + 1, a + cols + 1, a + cols + 2]:
				st.add_index(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	root.add_child(mi)
	var k := MeshKit.new(0.05)
	var rock: Color = course.ground()[1]
	var snow := Color("f2f8fd")
	# front : colonnes de roc irrégulières, sous une corniche de neige
	var e: float = q[1] - 0.02
	var f := forward(e)
	var n := maxi(4, int((q[4] - q[3]) / 1.7))
	var foot := PackedVector3Array()
	var mid := PackedVector3Array()
	var top := PackedVector3Array()
	for j in n + 1:
		var d := lerpf(q[3] + 0.02, q[4] - 0.02, float(j) / n)
		var t := point(e, d, 0.02)
		var b := Vector3(t.x, _flat_height(minf(e + 1.5, length - 2.0), d) - 0.6, t.z)
		var out := rng.randf_range(0.1, 0.9)
		foot.append(b + f * (out + rng.randf_range(0.2, 0.9)))
		mid.append(b.lerp(t, rng.randf_range(0.4, 0.65)) + f * out)
		top.append(t)
	var back := -f * 6.0
	for j in n:
		var c := rock.darkened(rng.randf_range(0.0, 0.25))
		k.quad(foot[j], foot[j + 1], mid[j + 1], mid[j], c, (foot[j] + mid[j + 1]) * 0.5 + back)
		k.quad(mid[j], mid[j + 1], top[j + 1], top[j], c.lightened(0.08), (mid[j] + top[j + 1]) * 0.5 + back)
	for j in n:   # corniche
		var a: Vector3 = top[j] + f * 0.45
		var b: Vector3 = top[j + 1] + f * 0.45
		var dn := Vector3(0, -rng.randf_range(0.4, 0.8), 0)
		k.quad(top[j], top[j + 1], b, a, snow, (a + b) * 0.5 - Vector3.UP)
		k.quad(a, b, b + dn, a + dn, snow.darkened(0.05), (a + b) * 0.5 + back)
	for d in [q[3] + 0.03, q[4] - 0.03]:   # flancs
		if absf(d) > half_width(e) - 0.3:
			continue
		for i in rows:
			var sa := lerpf(q[0] + 0.02, e, float(i) / rows)
			var sb := lerpf(q[0] + 0.02, e, float(i + 1) / rows)
			var ta := point(sa, d, 0.03)
			var tb := point(sb, d, 0.03)
			var ga := Vector3(ta.x, _flat_height(sa, d) - 0.4, ta.z)
			var gb := Vector3(tb.x, _flat_height(sb, d) - 0.4, tb.z)
			k.quad(ga, gb, tb, ta, snow if ta.y - ga.y < 1.6 else rock.darkened(rng.randf_range(0.0, 0.2)), (ga + tb) * 0.5 - right(sa) * (1.0 if d > (q[3] + q[4]) * 0.5 else -1.0))
	# fanions rouges : le bord du vide se voit de loin
	for d in [q[3] + 0.4, q[4] - 0.4]:
		var p := point(e, d)
		k.cyl(p, p + Vector3(0, 2.6, 0), 0.06, 0.05, 5, Color("f07a24"))
		for z in [-1.0, 1.0]:
			k.tri(p + Vector3(0, 2.6, 0), p + Vector3(0, 1.8, 0), p + Vector3(0, 2.2, 0) + right(e) * 1.1, Color("e5322d"), p + f * z + Vector3(0, 2.2, 0))
	root.add_child(k.fixed())
	return root

## Falaise naturelle : la neige file jusqu'au bord irrégulier d'une barre rocheuse, puis plus rien.
func _drop(q: Array, mat: Material) -> Node3D:
	var root := Node3D.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(q[0])
	var lo := maxf(q[3], -half_width(q[1]))
	var hi := minf(q[4], half_width(q[1]))
	var cols := maxi(10, int(hi - lo))
	var rows := maxi(10, int((q[1] - q[0]) / 1.5))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in rows + 1:
		for j in cols + 1:
			var d := lerpf(lo + 0.01, hi - 0.01, float(j) / cols)
			var s := lerpf(q[0], lip(q, d) - 0.01, float(i) / rows)
			var dd := clampf(d, -half_width(s), half_width(s))
			st.set_uv(Vector2(dd, s))
			st.set_uv2(Vector2(dip(s, dd), 0))
			st.set_color(Color(powder(s, dd), 0, 0, 0))
			st.add_vertex(point(s, dd, 0.03 if i > 0 else -0.05))
	for i in rows:
		for j in cols:
			var a := i * (cols + 1) + j
			for v in [a, a + cols + 1, a + 1, a + 1, a + cols + 1, a + cols + 2]:
				st.add_index(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	root.add_child(mi)
	# la barre : blocs et piliers de granit, vires enneigées, lèvre de neige soufflée
	var k := MeshKit.new(0.07)
	var rock: Color = course.ground()[1]
	var snow := Color("eef3f9")
	var n := maxi(6, int((hi - lo) / 1.3))
	var top := PackedVector3Array()
	var mid := PackedVector3Array()
	var foot := PackedVector3Array()
	var tall := PackedFloat32Array()
	for j in n + 1:
		var d := lerpf(lo + 0.02, hi - 0.02, float(j) / n)
		var e := lip(q, d) - 0.02
		var f := forward(e)
		var t := point(e, d, 0.03)
		var b := Vector3(t.x, _flat_height(e + 1.0, d) - 0.5, t.z)
		var h := t.y - b.y - 0.5
		var out := rng.randf_range(0.0, 0.16) * h
		top.append(t)
		tall.append(h)
		mid.append(b.lerp(t, rng.randf_range(0.4, 0.7)) + f * out)
		foot.append(b + f * (out + rng.randf_range(0.05, 0.22) * h))
		if h > 2.5 and rng.randf() < 0.3:   # roches qui affleurent au bord : on devine le vide d'en haut
			k.ball(t - f * rng.randf_range(0.3, 1.6), Vector3(rng.randf_range(0.5, 1.1), rng.randf_range(0.3, 0.7), rng.randf_range(0.4, 0.8)), rock.darkened(rng.randf() * 0.3), 3, 6)
		if h > 2.5 and rng.randf() < 0.45:   # pilier détaché de la paroi
			var r := rng.randf_range(0.7, 1.5)
			var g := b + f * r * 0.7
			k.loft([g - Vector3.UP, g.lerp(t, 0.5) + f * r * 0.3, b.lerp(t, rng.randf_range(0.6, 0.86)) + f * r * 0.3], [r * 1.25, r, r * 0.55], 5, rock.lerp(rock.darkened(0.35), rng.randf()), f, 0.7)
			k.ball(b.lerp(t, 0.72) + f * r * 0.4, Vector3(r * 0.7, 0.3, r * 0.6), snow, 3, 6)
	var into := -forward(q[1]) * 8.0
	for j in n:
		if maxf(tall[j], tall[j + 1]) < 0.15:
			continue
		var low := maxf(tall[j], tall[j + 1]) < 1.3   # la barre s'éteint sous la neige, aux deux bouts
		var c: Color = snow if low else rock.lerp(rock.darkened(0.3), rng.randf())
		k.quad(foot[j], foot[j + 1], mid[j + 1], mid[j], c, (foot[j] + mid[j + 1]) * 0.5 + into)
		k.quad(mid[j], mid[j + 1], top[j + 1], top[j], c if low else c.lightened(0.10), (mid[j] + top[j + 1]) * 0.5 + into)
		var out := forward(q[1]) * 0.35 - Vector3.UP * 0.35   # neige soufflée qui déborde à peine
		k.quad(top[j], top[j + 1], top[j + 1] + out, top[j] + out, snow, (top[j] + top[j + 1]) * 0.5 + into)
	root.add_child(k.fixed())
	return root

## Module de snowpark : longue boîte colorée, entrée en pente douce, dessus lisse.
func _box(q: Array) -> Node3D:
	var k := MeshKit.new(0.02)
	var cols := [Color("d8322c"), Color("2f7fe0"), Color("ffb01f"), Color("7a45b8")]
	var col: Color = cols[int(q[0]) % 4]
	var n := maxi(8, int((q[1] - q[0]) / 1.5))
	for i in n:
		var sa := lerpf(q[0] + 0.02, q[1] - 0.02, float(i) / n)
		var sb := lerpf(q[0] + 0.02, q[1] - 0.02, float(i + 1) / n)
		var a := point(sa, q[3] + 0.02, 0.05)
		var b := point(sb, q[3] + 0.02, 0.05)
		var c := point(sb, q[4] - 0.02, 0.05)
		var d := point(sa, q[4] - 0.02, 0.05)
		var m := (a + c) * 0.5 - Vector3.UP
		k.quad(a, b, c, d, Color("eef3f8") if i % 4 < 2 else Color("dfe8f0"), m)
		for z in [[a, b, q[3] + 0.02], [d, c, q[4] - 0.02]]:
			var g0 := Vector3(z[0].x, _flat_height(sa, z[2]) - 0.3, z[0].z)
			var g1 := Vector3(z[1].x, _flat_height(sb, z[2]) - 0.3, z[1].z)
			k.quad(g0, g1, z[1], z[0], col, m)
	for d in [q[3] + 0.06, q[4] - 0.06]:   # rives d'acier
		var path := []
		for i in n + 1:
			path.append(point(lerpf(q[0] + 0.05, q[1] - 0.05, float(i) / n), d, 0.08))
		k.tube(path, 0.07, col.lightened(0.3), 4)
	var e: float = q[1] - 0.03
	var l := point(e, q[3] + 0.02, 0.05)
	var r := point(e, q[4] - 0.02, 0.05)
	k.quad(l, r, Vector3(r.x, _flat_height(e, q[4]) - 0.3, r.z), Vector3(l.x, _flat_height(e, q[3]) - 0.3, l.z), col.darkened(0.2), l - forward(e) * 4.0)
	return k.node()

## Hors-piste : la neige continue au-delà de la zone skiable et se fond dans la montagne.
func _apron(mat: Material) -> void:
	var offs := [0.0, 2.0, 5.0, 9.0, 14.0, 20.0, 27.0]
	var step := 3
	for side in [-1.0, 1.0]:
		for i0 in range(0, int(course.wild_b), 96):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var rows := 0
			for i in range(i0, mini(i0 + 96, int(course.wild_b)) + 1, step):
				var s := float(i)
				var w := half_width(s) if side < 0 else right_edge(s)
				var y0 := height(s, side * w)
				var rise0 := clampf((y0 - height(s, side * (w - 1.5))) / 1.5, -0.4, 0.8)
				for off: float in offs:
					var p: Vector3 = center(s) + right(s) * side * (w + off)
					var far: float = terrain_y(p.x, p.z) + 0.5
					p.y = lerpf(y0 + rise0 * off * (1.0 - off / 40.0), far, smoothstep(0.0, 18.0, off)) - (0.02 if off == 0.0 else 0.0) - (4.0 if off > 25.0 else 0.0)
					st.set_uv(Vector2(side * (w + off), s))
					st.set_uv2(Vector2(dip(s, side * w) * (1.0 - smoothstep(0.0, 9.0, off)), 0))
					st.set_color(Color(powder(s, side * w), 0, 0, 0))
					st.add_vertex(p)
				rows += 1
			var m := offs.size()
			for i in rows - 1:
				for j in m - 1:
					var a := i * m + j
					for v in ([a, a + m, a + 1, a + 1, a + m, a + m + 1] if side > 0.0 else [a, a + 1, a + m, a + 1, a + m + 1, a + m]):
						st.add_index(v)
			st.generate_normals()
			var mi := MeshInstance3D.new()
			mi.mesh = st.commit()
			mi.material_override = mat
			add_child(mi)

func _walls() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var k := MeshKit.new(0.035)      # pierre
	var berm := MeshKit.new(0.035)   # murets de neige ou de glace
	var icy := course.berm == "ice"
	var deep := Color("4aaedb") if icy else Color("c3d8ea")
	var mid := Color("8fd6ee") if icy else Color("dbe8f3")
	var snow := Color("f2f8fd")
	var tall := 1.25 if icy else 0.75
	var stone := Color("8d939c")
	var step := 3
	for side in [-1.0, 1.0]:
		var top_prev := 1.3
		for i in range(int(course.wild_b), length - 1 - step, step):
			var s0 := float(i)
			var s1 := float(i + step)
			var open := smoothstep(0.15, 0.6, bank_at(s0) * side)   # paroi : lèvre de neige dégagée, comme un quarter-pipe
			var open1 := smoothstep(0.15, 0.6, bank_at(s1) * side)
			var top := lerpf(tall + rng.randf() * 0.35, 0.03, open1)
			var m0h := lerpf(tall * 0.5, 0.0, open)
			var m1h := lerpf(tall * 0.5, 0.0, open1)
			var cap0 := lerpf(0.28, 0.02, open)
			var cap1 := lerpf(0.28, 0.02, open1)
			var P := func(s: float, off: float, up: float) -> Vector3:
				var w := half_width(s) if side < 0 else right_edge(s)
				var p: Vector3 = center(s) + right(s) * float(side) * (w + off)
				p.y = height(s, side * w) + up
				if off > 9.0:   # le talus rejoint toujours le terrain, même derrière une paroi haute
					p.y = center_y(s) - 8.0
				return p
			var ref: Vector3 = P.call((s0 + s1) * 0.5, 0.9, -2.0)
			var rampart: bool = side > 0 and s0 >= course.ramp_a - 2 and s1 <= course.ramp_b + 1
			if rampart:
				# parapet de pierre crénelé
				k.quad(P.call(s0, 0.0, -0.2), P.call(s1, 0.0, -0.2), P.call(s1, 0.0, 1.0), P.call(s0, 0.0, 1.0), stone, ref)
				k.quad(P.call(s0, 0.0, 1.0), P.call(s1, 0.0, 1.0), P.call(s1, 0.9, 1.0), P.call(s0, 0.9, 1.0), snow, ref)
				k.quad(P.call(s0, 0.9, 1.0), P.call(s1, 0.9, 1.0), P.call(s1, 1.3, -11.0), P.call(s0, 1.3, -11.0), stone.darkened(0.08), ref)
				var m0: Vector3 = P.call(s0 + 0.2, 0.05, 1.0)
				var m1: Vector3 = P.call(s0 + 1.8, 0.05, 1.0)
				var o0: Vector3 = P.call(s0 + 0.2, 0.85, 1.0)
				var o1: Vector3 = P.call(s0 + 1.8, 0.85, 1.0)
				var u := Vector3(0, 0.75, 0)
				var rr := (m0 + o1) * 0.5
				k.quad(m0, m1, m1 + u, m0 + u, stone.lightened(0.08), rr)
				k.quad(o0, o1, o1 + u, o0 + u, stone, rr)
				k.quad(m0, o0, o0 + u, m0 + u, stone, rr)
				k.quad(m1, o1, o1 + u, m1 + u, stone, rr)
				k.quad(m0 + u, m1 + u, o1 + u, o0 + u, snow, rr)
			else:
				berm.quad(P.call(s0, 0.0, -0.3), P.call(s1, 0.0, -0.3), P.call(s1, 0.12, m1h), P.call(s0, 0.12, m0h), deep, ref)
				berm.quad(P.call(s0, 0.12, m0h), P.call(s1, 0.12, m1h), P.call(s1, 0.2, top), P.call(s0, 0.2, top_prev), mid, ref)
				berm.quad(P.call(s0, 0.2, top_prev), P.call(s1, 0.2, top), P.call(s1, 0.9, top + cap1), P.call(s0, 0.9, top_prev + cap0), snow, ref)
				berm.quad(P.call(s0, 0.9, top_prev + cap0), P.call(s1, 0.9, top + cap1), P.call(s1, 3.2, top - 0.3), P.call(s0, 3.2, top_prev - 0.3), snow, ref)
				berm.quad(P.call(s0, 3.2, top_prev - 0.3), P.call(s1, 3.2, top - 0.3), P.call(s1, 9.5, -5.0), P.call(s0, 9.5, -5.0), snow.darkened(0.03), ref)
			top_prev = top
	add_child(berm.fixed(MeshKit.MURET))
	# parement de pierre entre la piste et le raccourci
	for i in range(int(course.ramp_a), int(course.ramp_b)):
		var a := float(i)
		var b := a + 1.0
		var pa := center(a) + right(a) * (half_width(a) + 0.03)
		var pb := center(b) + right(b) * (half_width(b) + 0.03)
		var ya := height(a, half_width(a))
		var yb := height(b, half_width(b))
		var ta := height(a, half_width(a) + 0.1)
		var tb := height(minf(b, course.ramp_b - 0.01), half_width(b) + 0.1)
		var ref := (pa + pb) * 0.5 + right(a) * 3.0
		ref.y = ya
		for row in 5:   # assises de pierre
			var f0 := row / 5.0
			var f1 := (row + 1) / 5.0
			var col := stone.darkened(0.10).lerp(stone.lightened(0.12), rng.randf())
			k.quad(Vector3(pa.x, lerpf(ya - 0.3, ta, f0), pa.z), Vector3(pb.x, lerpf(yb - 0.3, tb, f0), pb.z),
				Vector3(pb.x, lerpf(yb - 0.3, tb, f1), pb.z), Vector3(pa.x, lerpf(ya - 0.3, ta, f1), pa.z), col, ref)
		if ta - ya > 0.8 and i % 2 == 0:
			var m := Transform3D(Basis(Vector3.UP, yaw_at(a)), Vector3(pa.x, ta + 0.12, pa.z) + right(a) * 0.15)
			k.xf = m
			k.box(Vector3.ZERO, Vector3(0.35, 0.35, 1.3), Color("eef5fb"))
			k.xf = Transform3D.IDENTITY
	if course.ramp_b < 0.0:
		if not k.v.is_empty():
			add_child(k.fixed())
		return
	# bout du rempart
	var e := course.ramp_b - 0.02
	var w := half_width(e)
	var l := point(e, w + 0.1)
	var r := point(e, w + RAMP_W)
	k.quad(l, r, r - Vector3(0, RAMP_H + 1, 0), l - Vector3(0, RAMP_H + 1, 0), stone, l - forward(e) * 4)
	k.tube([l, r], 0.12, Color("f2b52a"))
	add_child(k.fixed())

func _terrain() -> void:
	var lo := Vector2(1e9, 1e9)
	var hi := -lo
	for i in length:
		lo = lo.min(Vector2(cx[i], cz[i]))
		hi = hi.max(Vector2(cx[i], cz[i]))
	bounds = Rect2(lo, hi - lo)
	lo -= Vector2(230, 230)
	hi += Vector2(230, 230)
	var g := 10.0
	var nx := int((hi.x - lo.x) / g)
	var nz := int((hi.y - lo.y) / g)
	var pts := PackedVector3Array()
	for j in nz + 1:
		for i in nx + 1:
			var x := lo.x + i * g + (sin(i * 12.9 + j * 78.2) * 2.0)
			var z := lo.y + j * g + (sin(i * 39.3 + j * 11.1) * 2.0)
			pts.append(Vector3(x, terrain_y(x, z), z))
	var k := MeshKit.new(0.012)
	var snow: Color = course.ground()[0]
	var rock: Color = course.ground()[1]
	for j in nz:
		for i in nx:
			var a := pts[j * (nx + 1) + i]
			var b := pts[j * (nx + 1) + i + 1]
			var d := pts[(j + 1) * (nx + 1) + i]
			var e := pts[(j + 1) * (nx + 1) + i + 1]
			for t in [[a, b, d], [b, e, d]]:
				var nn: Vector3 = (t[1] - t[0]).cross(t[2] - t[0]).normalized()
				k.tri(t[0], t[1], t[2], snow if absf(nn.y) > 0.80 else snow.lerp(rock, clampf((0.80 - absf(nn.y)) * 1.6, 0.0, 0.55)), (t[0] + t[1] + t[2]) / 3.0 - Vector3(0, 50, 0))
	add_child(k.fixed(MeshKit.TERRAIN, false))
