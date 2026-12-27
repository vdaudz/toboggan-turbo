class_name Track
extends Node3D
## Piste « Vieux-Québec & Le Carnaval ».
## Tout est décrit en coordonnées de piste : s = distance parcourue, d = écart
## latéral (+ = droite). La surface est une fonction analytique height(s, d) :
## elle sert à la fois à la physique et au rendu, donc aucune collision à éditer.

## [longueur m, virage en degrés (+ = gauche), pente, demi-largeur, frein 0..1]
## Frein : neige foulée ou virages serrés. L'élan s'y perd vite, il faut relancer (drift, glace, figures).
const SECTIONS := [
	[60, 0, 0.30, 8.0, 0.0],     #    0 Haute-ville : départ entre les murs
	[55, 0, 0.62, 7.5, 0.0],     #   60 PLONGEON 1
	[35, 0, -0.10, 7.5, 0.0],    #  115 creux + remontée
	[95, -145, 0.17, 8.0, 0.0],  #  150 virage 1, paroi à gauche
	[25, 0, -0.16, 8.0, 0.0],    #  245 crête
	[50, 0, 0.60, 8.0, 0.0],     #  270 PLONGEON 2 sous les arches, vers la porte Saint-Louis
	[30, 0, -0.12, 8.0, 0.0],    #  320 creux + remontée
	[115, 180, 0.21, 8.0, 0.0],  #  350 virage de la Citadelle, paroi à droite
	[30, 0, 0.14, 8.0, 0.0],     #  465
	[115, -85, 0.18, 8.0, 0.0],  #  495 Remparts (raccourci à droite)
	[30, 0, -0.14, 8.0, 0.0],    #  610 crête + tremplin
	[55, 0, 0.60, 7.5, 0.0],     #  640 PLONGEON 3
	[40, 0, -0.06, 8.0, 0.0],    #  695 creux
	[110, -135, 0.20, 8.0, 0.0], #  735 grande épingle autour du bastion, paroi à gauche
	[45, 0, 0.10, 7.5, 0.0],     #  845 quai de départ de la glissade
	[170, 0, 0.42, 6.6, 0.0],    #  890 GLISSADE DE LA TERRASSE : quatre couloirs fermés
	[45, 0, 0.03, 9.0, 0.3],     # 1060 promenade Dufferin : le faux plat, au pied du Château
	[65, 24, 0.012, 10.0, 0.6],  # 1105
	[90, -48, 0.012, 10.0, 0.6], # 1170
	[65, 24, 0.012, 10.0, 0.5],  # 1260
	[30, 0, 0.08, 8.0, 0.2],     # 1325
	[46, -100, 0.15, 7.0, 0.6],  # 1355 Petit-Champlain : trois virages serrés
	[16, 0, 0.10, 7.0, 0.5],     # 1401
	[46, 105, 0.15, 7.0, 0.6],   # 1417
	[16, 0, 0.10, 7.0, 0.5],     # 1463
	[42, -80, 0.15, 7.0, 0.4],   # 1479
	[35, 0, -0.14, 8.0, 0.0],    # 1521 crête + tremplin, sortie du village
	[70, 0, 0.64, 8.0, 0.0],     # 1556 PLONGEON 4, le long du funiculaire
	[40, 0, -0.10, 8.0, 0.0],    # 1626 creux + remontée
	[62, 120, 0.16, 7.5, 0.6],   # 1666 tire-bouchon serré
	[62, -125, 0.16, 7.5, 0.6],  # 1728
	[40, 0, -0.14, 8.0, 0.0],    # 1790 crête + tremplin
	[95, 0, 0.70, 9.0, 0.0],     # 1830 CHUTE MONTMORENCY : le méga plongeon
	[50, 0, -0.10, 8.5, 0.0],    # 1925 creux
	[125, 170, 0.12, 8.0, 0.5],  # 1975 colimaçon, paroi à droite
	[60, 0, 0.06, 8.0, 0.3],     # 2100 tunnel de glace
	[60, -100, 0.13, 7.5, 0.5],  # 2160 dernier virage, Place Royale
	[34, 0, -0.08, 7.5, 0.0],    # 2220 crête + tremplin
	[60, 0, 0.46, 7.5, 0.0],     # 2254 PLONGEON final
	[50, 0, 0.06, 7.5, 0.0],     # 2314 arrivée
	[85, 0, 0.02, 9.0, 0.0],     # 2364 zone de freinage
]
const START_S := 12.0
const FINISH_S := 2354.0
const SLIDE_A := 890.0       # glissade de la Terrasse
const SLIDE_B := 1060.0
const LANE_A := 906.0        # couloirs fermés : on reste dans le sien jusqu'en bas
const LANE_B := 1046.0
const LANES := 4
const LANE_W := 3.3
const TERRACE_A := 1060.0    # promenade Dufferin
const TERRACE_B := 1350.0
const CHATEAU_S := 1215.0
const VILLAGE_A := 1355.0    # Petit-Champlain
const VILLAGE_B := 1521.0
const FALL_A := 1830.0       # chute Montmorency
const TUNNEL_A := 2102.0
const TUNNEL_B := 2158.0
const RAMP_A := 495.0        # entrée du raccourci
const RAMP_B := 610.0        # fin du rempart (chute)
const BANK_H := 11.0         # hauteur des parois de virage (style luge olympique)
const BANK_K := 0.021        # courbure donnant une paroi complète
const RAMP_H := 4.2
const RAMP_W := 5.4

## Tremplins : [s0, s1, hauteur, d0, d1]
## [s0, s1, hauteur de la lèvre, d0, d1] : posés au sommet, visibles de loin contre le ciel.
const KICKERS := [
	[254.0, 266.0, 2.0, -4.0, 4.0],    # plongeon 2, face à la porte
	[622.0, 634.0, 2.0, -4.0, 4.0],    # plongeon 3
	[1540.0, 1553.0, 2.2, -4.0, 4.0],  # plongeon 4
	[1810.0, 1824.0, 2.8, -4.5, 4.5],  # chute Montmorency : le plus gros
	[2238.0, 2250.0, 2.0, -4.0, 4.0],  # plongeon final
]
const KICK_POW := 1.5   # courbure : la lèvre se redresse de plus en plus
## Glace bleue, rare et puissante : [s0, s1, d au début, d à la fin, demi-largeur]
## Toujours hors de la trajectoire facile : il faut aller la chercher.
const ICE := [
	[112.0, 134.0, 4.6, 4.6, 1.5],     # creux du 1er plongeon, à droite
	[214.0, 240.0, -6.2, -6.2, 1.4],   # haut de la 1re paroi
	[566.0, 602.0, 10.8, 10.8, 1.5],   # sur les remparts
	[790.0, 822.0, -5.9, -5.9, 1.7],   # haut de la grande épingle
	[1000.0, 1036.0, -4.95, -4.95, 1.2], # glissade : un seul des quatre couloirs, tout à gauche
	[1934.0, 1960.0, 4.0, 4.0, 1.5],   # creux de la chute Montmorency
	[2316.0, 2348.0, -3.4, -3.4, 1.5], # dernier droit : le sprint se joue ici
]
## Un seul exemplaire de chaque bonus par descente, volontairement difficile à
## atteindre : [bonus, s, d, hauteur au-dessus de la piste]
const PICKUPS := [
	["ball", 298.0, -4.8, 3.8],    # en plein vol après la crête : arriver vite, tout à gauche
	["shield", 2037.0, 6.0, 1.0],  # tout en haut de la paroi du colimaçon
	["choco", 603.0, 10.7, 1.0],   # au bout des remparts, contre le parapet
	["cone", 756.0, 5.6, 1.9],     # poudreuse, entrée intérieure de la grande épingle (la glace est à l'opposé)
]
## Bonshommes de neige à éviter (s, d)
## Très peu nombreux sur cette première piste, toujours près du bord.
const SNOWMEN := [[482.0, -5.2], [1190.0, 5.6], [1642.0, 5.4], [2130.0, -5.2]]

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
var noise := FastNoiseLite.new()

func _init() -> void:
	noise.seed = 1608
	noise.frequency = 0.018
	_layout()

func _layout() -> void:
	var k0 := PackedFloat32Array()
	var sl0 := PackedFloat32Array()
	var w0 := PackedFloat32Array()
	var f0 := PackedFloat32Array()
	for sec in SECTIONS:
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
		var e := smoothstep(RAMP_A - 46, RAMP_A - 20, s) * (1.0 - smoothstep(RAMP_B + 14, RAMP_B + 42, s))
		ex.append(e * RAMP_W)
		el.append(smoothstep(RAMP_A + 4, RAMP_A + 38, s) * RAMP_H if s <= RAMP_B else 0.0)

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
	return BANK_H * absf(b) * 2.6 * pow(x, 1.6) / (1.35 * w)

## Écart latéral où la paroi équilibre la force centrifuge.
func balance_d(s: float, v: float) -> float:
	var b := bank_at(s)
	var w := half_width(s)
	if absf(b) < 0.05:
		return 0.0
	var need := minf(v * v * absf(curv_at(s)) / 28.0, 3.0)
	var x := pow(need / (BANK_H * absf(b) * 2.6 / (1.35 * w)), 1.0 / 1.6)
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
	return s > LANE_A and s < LANE_B

func on_shortcut(s: float, d: float) -> bool:
	return s > RAMP_A and s <= RAMP_B and d > half_width(s) + 0.05

func height(s: float, d: float) -> float:
	var w := half_width(s)
	var e := _at(ex, s)
	var y := center_y(s)
	var bk := bank_at(s)
	# paroi courbe côté extérieur du virage, façon piste de luge olympique
	var x := clampf((clampf(d, -w, w) * signf(bk) / w + 0.35) / 1.35, 0.0, 1.0)
	y += BANK_H * absf(bk) * pow(x, 2.6)
	var b := maxf(0.0, absf(d) - 0.6 * w)
	var lip := minf(b * b * 0.07, 2.0) * (1.0 - absf(bk))
	if d > 0.0:
		lip *= 1.0 - minf(1.0, e / 2.0)
	y += lip
	if d > w + 0.02 and s <= RAMP_B:
		y += _at(el, minf(s, RAMP_B - 0.001))
	for q in KICKERS:
		if s > q[0] and s < q[1] and d > q[3] and d < q[4]:
			y += q[2] * pow((s - q[0]) / (q[1] - q[0]), KICK_POW)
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
	for q in ICE:
		if s > q[0] - 1.0 and s < q[1] + 1.0:
			var t: float = clampf((s - q[0]) / (q[1] - q[0]), 0, 1)
			var c: float = lerpf(q[2], q[3], smoothstep(0.0, 1.0, t))
			var taper: float = clampf(minf(s - q[0], q[1] - s) / 6.0, 0.0, 1.0)
			m = maxf(m, clampf((q[4] * sqrt(taper) - absf(d - c)) / 1.0 + 0.5, 0.0, 1.0))
	return m

func powder(s: float, d: float) -> float:
	var w := half_width(s)
	var r := w + _at(ex, s)
	if on_shortcut(s, d) or (s > SLIDE_A - 10.0 and s < SLIDE_B):
		return 0.0
	var m := smoothstep(w - 2.6, w - 1.8, -d) if d < 0 else (smoothstep(r - 2.6, r - 1.8, d) if r < w + 2.0 else 0.0)
	m *= 1.0 - clampf(bank_at(s) * signf(d), 0.0, 1.0)   # paroi glacée : pas de poudreuse
	return maxf(m, smoothstep(length - 34.0, length - 24.0, s))

func is_wood(s: float, d: float) -> bool:
	for q in KICKERS:
		if s > q[0] - 0.1 and s < q[1] + 0.1 and d > q[3] - 0.1 and d < q[4] + 0.1:
			return true
	return s < 30.0 or (s > SLIDE_A - 24.0 and s < LANE_A - 3.0) or (s > RAMP_A and s < RAMP_A + 38.0 and d > half_width(s) + 0.02)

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
	var dist := sqrt(best)
	var hills := noise.get_noise_2d(x, z) * 9.0 * smoothstep(40.0, 120.0, dist) + noise.get_noise_2d(x * 4.0, z * 4.0) * 0.8
	var far := sy / sw + hills - maxf(0.0, dist - 95.0) * 0.45
	# cap Diamant : à gauche de la glissade et de la promenade, la falaise tombe vers le fleuve
	var cape := smoothstep(850.0, 960.0, bi) * (1.0 - smoothstep(1330.0, 1430.0, bi))
	if cape > 0.0 and (x - cx[bi]) * cos(yaw[bi]) - (z - cz[bi]) * sin(yaw[bi]) < 0.0:
		far = lerpf(far, minf(far, by - 5.0 - maxf(0.0, dist - 30.0) * 1.1), cape)
	return lerpf(by - 5.0, far, smoothstep(17.0, 58.0, dist))

# ---------------------------------------------------------------- rendu

func build_meshes() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/track.gdshader")
	for i in range(0, length - 1, 95):
		var hi := mini(i + 95, length - 1)
		add_child(_strip(i, hi, mat, false))
		if hi > RAMP_A - 47 and i < RAMP_B + 43:
			add_child(_strip(maxi(i, int(RAMP_A) - 47), mini(hi, int(RAMP_B) + 43), mat, true))
	for q in KICKERS:
		add_child(_kicker(q, mat))
	_walls()
	_terrain()

func _strip(i0: int, i1: int, mat: Material, extra: bool) -> MeshInstance3D:
	var cols := 9 if extra else 33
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
			st.set_color(Color(powder(s, d), 1.0 if (is_wood(s, d) and not _on_kicker(s, d)) else 0.0, absf(bank_at(s)), ice(s, d)))
			st.add_vertex(p)
	for i in i1 - i0:
		if extra and i + i0 == int(RAMP_B):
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
	for q in KICKERS:
		if s > q[0] - 0.1 and s < q[1] + 0.1 and d > q[3] - 0.1 and d < q[4] + 0.1:
			return true
	return false

func _kick_h(s: float, d: float) -> float:
	for q in KICKERS:
		if s > q[0] and s < q[1] and d > q[3] and d < q[4]:
			return q[2] * pow((s - q[0]) / (q[1] - q[0]), KICK_POW)
	return 0.0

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

func _walls() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var k := MeshKit.new(0.035)
	var deep := Color("4aaedb")
	var mid := Color("8fd6ee")
	var snow := Color("f2f8fd")
	var stone := Color("8d939c")
	var step := 3
	for side in [-1.0, 1.0]:
		var top_prev := 1.3
		for i in range(0, length - 1 - step, step):
			var s0 := float(i)
			var s1 := float(i + step)
			var open := smoothstep(0.15, 0.6, bank_at(s0) * side)   # paroi : lèvre de neige dégagée, comme un quarter-pipe
			var open1 := smoothstep(0.15, 0.6, bank_at(s1) * side)
			var top := lerpf(1.25 + rng.randf() * 0.35, 0.03, open1)
			var m0h := lerpf(0.62, 0.0, open)
			var m1h := lerpf(0.62, 0.0, open1)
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
			var rampart: bool = side > 0 and s0 >= RAMP_A - 2 and s1 <= RAMP_B + 1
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
				k.quad(P.call(s0, 0.0, -0.3), P.call(s1, 0.0, -0.3), P.call(s1, 0.12, m1h), P.call(s0, 0.12, m0h), deep, ref)
				k.quad(P.call(s0, 0.12, m0h), P.call(s1, 0.12, m1h), P.call(s1, 0.2, top), P.call(s0, 0.2, top_prev), mid, ref)
				k.quad(P.call(s0, 0.2, top_prev), P.call(s1, 0.2, top), P.call(s1, 0.9, top + cap1), P.call(s0, 0.9, top_prev + cap0), snow, ref)
				k.quad(P.call(s0, 0.9, top_prev + cap0), P.call(s1, 0.9, top + cap1), P.call(s1, 3.2, top - 0.3), P.call(s0, 3.2, top_prev - 0.3), snow, ref)
				k.quad(P.call(s0, 3.2, top_prev - 0.3), P.call(s1, 3.2, top - 0.3), P.call(s1, 9.5, -5.0), P.call(s0, 9.5, -5.0), snow.darkened(0.03), ref)
			top_prev = top
	# parement de pierre entre la piste et le raccourci
	for i in range(int(RAMP_A), int(RAMP_B)):
		var a := float(i)
		var b := a + 1.0
		var pa := center(a) + right(a) * (half_width(a) + 0.03)
		var pb := center(b) + right(b) * (half_width(b) + 0.03)
		var ya := height(a, half_width(a))
		var yb := height(b, half_width(b))
		var ta := height(a, half_width(a) + 0.1)
		var tb := height(minf(b, RAMP_B - 0.01), half_width(b) + 0.1)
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
	# bout du rempart
	var e := RAMP_B - 0.02
	var w := half_width(e)
	var l := point(e, w + 0.1)
	var r := point(e, w + RAMP_W)
	k.quad(l, r, r - Vector3(0, RAMP_H + 1, 0), l - Vector3(0, RAMP_H + 1, 0), stone, l - forward(e) * 4)
	k.tube([l, r], 0.12, Color("f2b52a"))
	add_child(k.node())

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
	var snow := Color("eaf3fa")
	var rock := Color("7d8590")
	for j in nz:
		for i in nx:
			var a := pts[j * (nx + 1) + i]
			var b := pts[j * (nx + 1) + i + 1]
			var d := pts[(j + 1) * (nx + 1) + i]
			var e := pts[(j + 1) * (nx + 1) + i + 1]
			for t in [[a, b, d], [b, e, d]]:
				var nn: Vector3 = (t[1] - t[0]).cross(t[2] - t[0]).normalized()
				k.tri(t[0], t[1], t[2], snow if absf(nn.y) > 0.80 else snow.lerp(rock, clampf((0.80 - absf(nn.y)) * 1.6, 0.0, 0.55)), (t[0] + t[1] + t[2]) / 3.0 - Vector3(0, 50, 0))
	add_child(k.node(false, false))
