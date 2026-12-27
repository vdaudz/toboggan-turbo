class_name RiderRig
extends Node3D
## Pilote articulé, affiché seulement pendant une figure : ses articulations passent
## de la pose assise (identique au modèle normal) à la pose de la figure.
## Les pièces viennent de RiderParts ; layout() dit où chacune se place pour une pose donnée.

## Pose assise : hip, neck, puis épaule, coude, main, hanche, genou, pied, botte (côté droit).
const BASE := [
	[Vector3(0, 0.62, 0.25), Vector3(0, 1.17, -0.02), [Vector3(0.22, 1.07, 0.0), Vector3(0.42, 0.90, -0.12), Vector3(0.38, 0.95, -0.42), Vector3(0.14, 0.62, 0.18), Vector3(0.28, 0.60, -0.28), Vector3(0.33, 0.24, -0.16)]],
	[Vector3(0, 0.22, 0.26), Vector3(0, 0.80, 0.20), [Vector3(0.23, 0.69, 0.2), Vector3(0.52, 0.55, 0.12), Vector3(0.82, 0.48, -0.02), Vector3(0.14, 0.20, 0.12), Vector3(0.26, 0.46, -0.22), Vector3(0.25, 0.43, -0.57)]],
	[Vector3(0, 0.30, 0.42), Vector3(0, 0.88, 0.32), [Vector3(0.24, 0.77, 0.32), Vector3(0.40, 0.55, 0.12), Vector3(0.28, 0.56, -0.38), Vector3(0.14, 0.28, 0.28), Vector3(0.23, 0.50, -0.14), Vector3(0.22, 0.26, -0.56)]],
	[Vector3(0, 0.27, 0.32), Vector3(0, 0.36, -0.36), [Vector3(0.24, 0.36, -0.28), Vector3(0.52, 0.32, -0.34), Vector3(0.40, 0.17, -0.66), Vector3(0.13, 0.26, 0.38), Vector3(0.19, 0.22, 0.85), Vector3(0.21, 0.36, 1.25)]],
	# Snowracer : assis dans le baquet, une main sur chaque levier de frein
	[Vector3(0, 0.30, 0.26), Vector3(0, 0.88, 0.32), [Vector3(0.24, 0.77, 0.30), Vector3(0.46, 0.57, 0.22), Vector3(0.47, 0.50, -0.08), Vector3(0.14, 0.28, 0.12), Vector3(0.20, 0.52, -0.24), Vector3(0.15, 0.40, -0.60)]],
	# Trottinette : debout, pied droit derrière (la jambe gauche est dans BASE_LEFT)
	[Vector3(0, 0.90, 0.24), Vector3(0, 1.45, 0.05), [Vector3(0.22, 1.34, 0.07), Vector3(0.42, 1.14, -0.08), Vector3(0.36, 1.13, -0.42), Vector3(0.13, 0.88, 0.24), Vector3(0.20, 0.60, 0.10), Vector3(0.09, 0.36, 0.42)]],
	# Tube : assis dans le trou, jambes par-dessus le boudin
	[Vector3(0, 0.36, 0.14), Vector3(0, 0.93, 0.28), [Vector3(0.24, 0.82, 0.25), Vector3(0.50, 0.68, 0.24), Vector3(0.62, 0.60, 0.00), Vector3(0.14, 0.38, 0.02), Vector3(0.20, 0.66, -0.28), Vector3(0.23, 0.72, -0.70)]],
	# Bobsleigh : pilote à l'avant, jambes sous le capot
	[Vector3(0, 0.30, 0.00), Vector3(0, 0.88, 0.04), [Vector3(0.23, 0.77, 0.03), Vector3(0.27, 0.57, -0.10), Vector3(0.14, 0.52, -0.36), Vector3(0.13, 0.28, -0.12), Vector3(0.16, 0.42, -0.48), Vector3(0.14, 0.30, -0.84)]],
	# Luge : couché sur le dos, pieds devant, mains aux patins
	[Vector3(0, 0.33, -0.05), Vector3(0, 0.50, 0.54), [Vector3(0.24, 0.48, 0.45), Vector3(0.44, 0.38, 0.22), Vector3(0.34, 0.26, -0.08), Vector3(0.13, 0.33, -0.14), Vector3(0.16, 0.46, -0.54), Vector3(0.13, 0.42, -0.98)]],
]
const BASE_LEFT := {5: [Vector3(-0.22, 1.34, 0.07), Vector3(-0.42, 1.14, -0.08), Vector3(-0.36, 1.13, -0.42), Vector3(-0.13, 0.88, 0.24), Vector3(-0.17, 0.66, -0.08), Vector3(-0.08, 0.36, -0.08)]}
const BOOT := [0.0, 1.1, 1.1, -1.9, 1.1, 0.0, 1.3, 1.1, 1.2]
const HEAD_ROT := [0.0, 0.0, 0.0, 0.12, 0.0, 0.0, 0.0, 0.0, 0.22]
const MATE := Vector3(0, 0.04, 0.80)   # place du freineur dans le bobsleigh
const HEAD := [Vector3(0, 0.31, -0.05), Vector3(0, 0.31, -0.03), Vector3(0, 0.33, -0.03), Vector3(0, 0.21, -0.27),
	Vector3(0, 0.31, -0.04), Vector3(0, 0.32, -0.05), Vector3(0, 0.31, -0.02), Vector3(0, 0.31, -0.05), Vector3(0, 0.28, 0.10)]
## Pose de la figure : hip, neck, tête (décalage), rotation de la tête, bras+jambe droits, bras+jambe gauches, bottes (droite, gauche).
const POSE := [
	# Superman seat grab Indian air : allongé derrière, une main au guidon, l'autre au siège, jambes en ciseaux
	# (tête près du guidon, bras droit comme un pilier sur le siège ; les jambes viennent de posed())
	[Vector3(0, 1.36, 1.04), Vector3(0, 1.18, 0.30), Vector3(0, 0.17, -0.24), 0.30,
		[Vector3(0.23, 1.15, 0.32), Vector3(0.44, 1.10, -0.06), Vector3(0.38, 0.95, -0.42), Vector3(0.12, 1.37, 1.10), Vector3(0.14, 1.60, 1.68), Vector3(0.16, 1.85, 2.26)],
		[Vector3(-0.23, 1.13, 0.36), Vector3(-0.26, 0.84, 0.47), Vector3(-0.18, 0.55, 0.57), Vector3(-0.12, 1.37, 1.10), Vector3(-0.14, 1.60, 1.68), Vector3(-0.16, 1.85, 2.26)], -2.9, -2.9],
	# Périlleux arrière dos arqué : poitrine ouverte, tête en arrière, jambes tendues
	[Vector3(0, 0.46, 0.04), Vector3(0, 0.80, 0.56), Vector3(0, 0.12, 0.25), 0.95,
		[Vector3(0.23, 0.78, 0.44), Vector3(0.60, 0.72, 0.28), Vector3(0.82, 0.48, 0.02), Vector3(0.12, 0.46, -0.08), Vector3(0.15, 0.66, -0.52), Vector3(0.13, 0.66, -0.98)],
		[Vector3(-0.23, 0.78, 0.44), Vector3(-0.60, 0.72, 0.28), Vector3(-0.82, 0.48, 0.02), Vector3(-0.12, 0.46, -0.08), Vector3(-0.15, 0.66, -0.52), Vector3(-0.13, 0.66, -0.98)], 0.5, 0.5],
	# Method, vu de derrière : on voit le dessus de la planche, poussée vers la piste ; une jambe
	# tendue vers l'arrière de la traîne, l'autre pliée, corps couché vers l'avant recourbé. Une main
	# agrippe le bord tout près de ce bout, l'autre bras est lancé.
	# Repère du pilote (tourné de STANCE) : -x = bout recourbé, y = dessus, z = bord des talons.
	[Vector3(-0.24, 0.62, 0.32), Vector3(-0.58, 0.72, 0.76), Vector3(-0.20, 0.03, 0.17), 0.0,
		[Vector3(-0.52, 0.52, 0.68), Vector3(-0.70, 0.38, 0.62), Vector3(-0.64, 0.20, 0.42), Vector3(-0.12, 0.57, 0.28), Vector3(0.17, 0.54, 0.03), Vector3(0.46, 0.25, 0.00)],
		[Vector3(-0.56, 0.92, 0.72), Vector3(-0.76, 1.00, 1.00), Vector3(-0.94, 1.02, 1.34), Vector3(-0.33, 0.65, 0.28), Vector3(-0.42, 0.62, -0.20), Vector3(-0.32, 0.25, -0.02)], 0.0, 0.0],
	# Kickflip à plat ventre : le pilote plane bras écartés pendant que la planche tourne dessous
	[Vector3(0, 0.30, 0.32), Vector3(0, 0.46, -0.34), Vector3(0, 0.22, -0.24), 0.30,
		[Vector3(0.24, 0.46, -0.26), Vector3(0.62, 0.54, -0.30), Vector3(1.00, 0.62, -0.46), Vector3(0.13, 0.30, 0.38), Vector3(0.24, 0.42, 0.84), Vector3(0.34, 0.66, 1.20)],
		[Vector3(-0.24, 0.46, -0.26), Vector3(-0.62, 0.54, -0.30), Vector3(-1.00, 0.62, -0.46), Vector3(-0.13, 0.30, 0.38), Vector3(-0.24, 0.42, 0.84), Vector3(-0.34, 0.66, 1.20)], -1.9, -1.9],
	# Trophée : toujours assis, jambes devant, le snowracer brandi au-dessus de la tête
	[Vector3(0, 0.34, 0.24), Vector3(0, 0.93, 0.24), Vector3(0, 0.30, -0.06), 0.10,
		[Vector3(0.24, 0.84, 0.22), Vector3(0.52, 1.13, 0.16), Vector3(0.47, 1.52, 0.20), Vector3(0.14, 0.32, 0.10), Vector3(0.21, 0.44, -0.30), Vector3(0.21, 0.42, -0.72)],
		[Vector3(-0.24, 0.84, 0.22), Vector3(-0.52, 1.13, 0.16), Vector3(-0.47, 1.52, 0.20), Vector3(-0.14, 0.32, 0.10), Vector3(-0.21, 0.44, -0.30), Vector3(-0.21, 0.42, -0.72)], 1.3, 1.3],
	# Tailwhip : mains au guidon, genoux remontés, le plateau tourne dessous
	[Vector3(0, 1.12, 0.26), Vector3(0, 1.60, -0.02), Vector3(0, 0.30, -0.09), -0.12,
		[Vector3(0.22, 1.50, 0.00), Vector3(0.46, 1.32, -0.14), Vector3(0.36, 1.13, -0.42), Vector3(0.13, 1.10, 0.24), Vector3(0.26, 1.10, -0.10), Vector3(0.20, 0.80, 0.14)],
		[Vector3(-0.22, 1.50, 0.00), Vector3(-0.46, 1.32, -0.14), Vector3(-0.36, 1.13, -0.42), Vector3(-0.13, 1.10, 0.24), Vector3(-0.26, 1.10, -0.10), Vector3(-0.20, 0.80, 0.14)], -0.35, -0.35],
	# Vrille : renversé dans le tube, jambes en V, un bras au ciel comme au rodéo
	[Vector3(0, 0.36, 0.12), Vector3(0, 0.90, 0.36), Vector3(0, 0.30, 0.04), 0.25,
		[Vector3(0.24, 0.80, 0.32), Vector3(0.50, 1.06, 0.36), Vector3(0.62, 1.44, 0.28), Vector3(0.14, 0.38, 0.00), Vector3(0.34, 0.66, -0.28), Vector3(0.58, 0.84, -0.62)],
		[Vector3(-0.24, 0.80, 0.32), Vector3(-0.50, 0.68, 0.26), Vector3(-0.62, 0.60, 0.00), Vector3(-0.14, 0.38, 0.00), Vector3(-0.34, 0.66, -0.28), Vector3(-0.58, 0.84, -0.62)], 1.3, 1.3],
	# Barrel roll : tout le monde rentre la tête
	[Vector3(0, 0.28, 0.02), Vector3(0, 0.80, -0.08), Vector3(0, 0.27, -0.13), -0.25,
		[Vector3(0.23, 0.70, -0.06), Vector3(0.27, 0.53, -0.14), Vector3(0.14, 0.52, -0.36), Vector3(0.13, 0.28, -0.12), Vector3(0.16, 0.42, -0.48), Vector3(0.14, 0.30, -0.84)],
		[Vector3(-0.23, 0.70, -0.06), Vector3(-0.27, 0.53, -0.14), Vector3(-0.14, 0.52, -0.36), Vector3(-0.13, 0.28, -0.12), Vector3(-0.16, 0.42, -0.48), Vector3(-0.14, 0.30, -0.84)], 1.1, 1.1],
	# Can can : les deux mains aux bouts des patins, bassin haut ; mains, bassin et jambes : voir posed()
	[Vector3(0, 1.10, 0.24), Vector3(0, 1.62, 0.02), Vector3(0, 0.31, -0.08), -0.20,
		[Vector3(0.22, 1.51, 0.02), Vector3(0.45, 1.32, -0.20), Vector3(0.235, 1.06, -0.50), Vector3(0.12, 1.08, 0.20), Vector3(0.14, 1.16, -0.22), Vector3(0.12, 0.84, -0.02)],
		[Vector3(-0.22, 1.51, 0.02), Vector3(-0.45, 1.32, -0.20), Vector3(-0.235, 1.06, -0.50), Vector3(-0.12, 1.08, 0.20), Vector3(-0.14, 1.16, -0.22), Vector3(-0.12, 0.84, -0.02)], -0.3, -0.3],
]

## Rotation du corps entier pendant la figure : de côté sur la planche pour le Method.
const SCISSOR := 0.8   # ciseaux de l'Indian air, cycles par seconde
const STANCE := [0.0, 0.0, -PI / 2.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]

# --- poses libres (culbutes), centrées sur le corps ; la neige est à y = -FLOOR
const FLOOR := 0.42
const FLY := [Vector3(0, -0.08, 0.20), Vector3(0, 0.14, -0.34), Vector3(0, 0.22, -0.18), 0.35,
	[Vector3(0.23, 0.12, -0.28), Vector3(0.50, 0.26, -0.50), Vector3(0.66, 0.42, -0.80), Vector3(0.13, -0.10, 0.26), Vector3(0.24, -0.16, 0.70), Vector3(0.34, 0.06, 1.05)],
	[Vector3(-0.23, 0.12, -0.28), Vector3(-0.54, 0.16, -0.44), Vector3(-0.78, 0.34, -0.66), Vector3(-0.13, -0.10, 0.26), Vector3(-0.30, -0.06, 0.68), Vector3(-0.28, 0.24, 0.98)], -1.2, -1.2]
const TUCK := [Vector3(0, -0.16, 0.18), Vector3(0, 0.27, -0.06), Vector3(0, 0.20, -0.15), -0.55,
	[Vector3(0.23, 0.18, -0.06), Vector3(0.42, -0.02, -0.22), Vector3(0.20, -0.12, -0.44), Vector3(0.13, -0.18, 0.10), Vector3(0.20, 0.10, -0.34), Vector3(0.16, -0.26, -0.32)],
	[Vector3(-0.23, 0.18, -0.06), Vector3(-0.42, -0.02, -0.22), Vector3(-0.20, -0.12, -0.44), Vector3(-0.13, -0.18, 0.10), Vector3(-0.20, 0.10, -0.34), Vector3(-0.16, -0.26, -0.32)], 0.3, 0.3]
## Assis dans la neige, bras écartés pour freiner.
const SIT := [Vector3(0, -0.17, 0.14), Vector3(0, 0.40, 0.24), Vector3(0, 0.27, -0.05), 0.0,
	[Vector3(0.24, 0.28, 0.22), Vector3(0.50, 0.12, 0.30), Vector3(0.70, -0.14, 0.34), Vector3(0.14, -0.19, 0.06), Vector3(0.24, 0.02, -0.34), Vector3(0.32, -0.30, -0.66)],
	[Vector3(-0.24, 0.28, 0.22), Vector3(-0.50, 0.12, 0.30), Vector3(-0.70, -0.14, 0.34), Vector3(-0.14, -0.19, 0.06), Vector3(-0.22, -0.04, -0.38), Vector3(-0.30, -0.32, -0.74)], 1.0, 1.0]
## Bras de fin : [coude, main] droite puis gauche. Vainqueur bras en l'air ; les autres, sonnés, une main sur le casque.
const CHEER := [Vector3(0.48, 0.52, 0.16), Vector3(0.54, 0.92, 0.10), Vector3(-0.48, 0.52, 0.16), Vector3(-0.54, 0.92, 0.10)]
const DIZZY := [Vector3(0.52, 0.46, 0.06), Vector3(0.29, 0.76, 0.10), Vector3(-0.46, 0.02, 0.36), Vector3(-0.54, -0.33, 0.42)]
## Vitesse à laquelle chaque articulation rejoint sa cible : le tronc mène, les extrémités traînent.
const CORE := 13.0
const LAG := [13.0, 10.0, 7.5, 13.0, 10.5, 8.5]

var kind := 0
var cur := []      # pose affichée, même format que POSE
var head_turn := Vector2.ZERO   # lacet et roulis de la tête
var head_aim := Quaternion.IDENTITY   # orientation de la tête quand le corps est couché
var _parts := []   # torse, tête, puis 8 pièces par côté (voir SIDE)

## Pièces d'un côté : [nom, articulation de départ, d'arrivée] ; égales = pièce posée sur l'articulation.
const SIDE := [["arm", 0, 1], ["fore", 1, 2], ["elbow", 1, 1], ["hand", 2, 2], ["thigh", 3, 4], ["shin", 4, 5], ["knee", 4, 4], ["boot", 5, 5]]

func setup(k: int, col: Color) -> void:
	kind = k
	for m in meshes(k, col):
		var mi := MeshKit.wrap_mesh(m)
		add_child(mi)
		_parts.append(mi)
	apply(0.0)

## Toutes les pièces d'un pilote, dans l'ordre de layout().
static func meshes(k: int, col: Color) -> Array:
	var b: Array = BASE[k]
	var o := [RiderParts.mesh("torso", k, col, false, (b[1] - b[0]).length()), RiderParts.mesh("head", k, col)]
	for side in 2:
		for q in SIDE:
			o.append(RiderParts.mesh(q[0], k, col, side == 1, maxf((b[2][q[2]] - b[2][q[1]]).length(), 0.01)))
	return o

## Pilote assis d'un seul bloc (un seul draw call) ; sans la tête, sauf pour le freineur.
static func seated_mesh(k: int, col: Color, mate := false) -> ArrayMesh:
	var key := [k, col, mate]
	if not _seated.has(key):
		var st := SurfaceTool.new()
		var ms := meshes(k, col)
		var at := layout(k, mate_pose() if mate else seated_pose(k))
		for i in ms.size():
			if i != 1 or mate:
				st.append_from(ms[i], 0, at[i])
		_seated[key] = st.commit()
	return _seated[key]

static var _seated := {}

## Pose assise normale au format de POSE.
func seated() -> Array:
	return seated_pose(kind)

static func seated_pose(kind: int) -> Array:
	var b: Array = BASE[kind]
	var l := []
	for v in b[2]:
		l.append(Vector3(-v.x, v.y, v.z))
	if BASE_LEFT.has(kind):
		l = BASE_LEFT[kind].duplicate()
	return [b[0], b[1], HEAD[kind], HEAD_ROT[kind], b[2].duplicate(), l, BOOT[kind], BOOT[kind]]

## Le freineur du bobsleigh : derrière le pilote, tête rentrée.
static func mate_pose() -> Array:
	var p := shifted(seated_pose(7), MATE)
	p[1] += Vector3(0, -0.03, -0.04)
	p[2] = Vector3(0, 0.29, -0.07)
	p[3] = -0.18
	for i in [4, 5]:
		p[i][0] += Vector3(0, -0.03, -0.04)
	return p

## Pose de la figure ; `t` = temps depuis le début (ciseaux de jambes, petits gestes).
func posed(t: float) -> Array:
	var p: Array = POSE[kind].duplicate(true)
	if kind == 0:   # grand V vertical : une jambe au ciel, l'autre à l'horizontale, puis l'inverse
		var f := t * TAU * SCISSOR + 0.4
		f += 0.32 * sin(2.0 * f)   # tient le V ouvert, puis échange vite
		for side in 2:
			var a := f + PI * side
			var rise := 0.42 + 0.56 * sin(a)          # élévation de la jambe : -8° à 56°
			var yaw := 0.30 * cos(a + 0.55)           # chevilles croisées quand le V est ouvert, écartées au passage
			var hip: Vector3 = p[4 + side][3]
			var knee := hip + _leg(rise - 0.05, yaw) * 0.62
			p[4 + side][4] = knee
			p[4 + side][5] = knee + _leg(rise + 0.10 + 0.10 * sin(a), yaw * 1.3) * 0.62
			p[6 + side] = -(PI + rise - 0.40)         # pied pointé dans l'axe de la jambe
	elif kind == 2:   # le bras libre accompagne le tweak
		p[4][2] += Vector3(0.05 * sin(t * 5.0), 0.0, 0.07 * sin(t * 4.0))
	elif kind == 4:   # il pompe avec le traîneau
		var up := SledModels.pump(t)
		for side in 2:
			p[4 + side][1].y += up * 0.5
			p[4 + side][2].y += up
	elif kind == 6:   # le bras libre fait tourner un lasso
		p[4][2] += Vector3(0.10 * cos(t * 9.0), 0.0, 0.10 * sin(t * 9.0))
	elif kind == 8:   # les jambes, parallèles, claquent d'un côté puis de l'autre ; genoux groupés pour passer au-dessus de la luge
		var k := SledModels.can_can(t)
		var out := smoothstep(0.15, 0.95, absf(k))
		var sled: Transform3D = SledModels.trick(8, 1.0, t, 0.0).sled
		var way := _can_way(k)
		p[0] += Vector3(0.12 * k, 0.03 * out, 0)
		p[1].x -= 0.10 * k
		for side in 2:
			var x := 1.0 - 2.0 * side
			var j: Array = p[4 + side]
			j[0] += Vector3(-0.10 * k, 0.05 * k * x, 0)
			j[1] += Vector3(-0.06 * k, 0.04 * k * x, 0)
			j[2] = sled * (SledModels.LUGE_GRIP + Vector3(0.235 * x, 0, 0))
			# bassin basculé : la jambe qui passe par-dessus est en haut, l'autre dessous
			j[3] += Vector3(0.12 * k, 0.03 * out - 0.09 * k * x, 0)
			var gap := Vector3(0, -0.02 * k * x, 0)
			var knee: Vector3 = j[3] + way * 0.46 + gap
			j[4] = j[4].lerp(knee, out)
			j[5] = j[5].lerp(knee + way * 0.50 + gap, out)
	return p

## Direction des jambes tendues du can can : sur le côté, un peu vers l'avant et vers le bas.
static func _can_way(k: float) -> Vector3:
	return Vector3(0.93 * signf(k), -0.12, -0.34).normalized()

static func _leg(rise: float, yaw: float) -> Vector3:
	return Vector3(sin(yaw) * cos(rise), sin(rise), cos(yaw) * cos(rise))

func apply(w: float, t := 0.0) -> void:
	rotation = Vector3(0, STANCE[kind] * w, 0)
	head_turn = Vector2.ZERO
	head_aim = Quaternion.IDENTITY
	if kind == 2:   # il regarde où il va atterrir, casque dans l'axe du corps
		var up := Vector3(-0.62, 0.45, 0.64).normalized()
		var side := Vector3(-0.75, -0.62, -0.25).cross(up).normalized()
		head_aim = Quaternion.IDENTITY.slerp(Basis(side, up, side.cross(up)).get_rotation_quaternion(), w)
	cur = _mix(seated(), posed(t), w)
	_show()
	if kind == 8:   # bottes dans l'axe des jambes, pointes en l'air
		var k := SledModels.can_can(t)
		var y := -_can_way(k)
		var z := -(Vector3.UP - y * y.y).normalized()
		var aim := Basis(y.cross(z), y, z).get_rotation_quaternion()
		for side in 2:
			var boot: MeshInstance3D = _parts[9 + 8 * side]
			boot.basis = Basis(boot.basis.get_rotation_quaternion().slerp(aim, w * smoothstep(0.15, 0.95, absf(k))))

static func _mix(a: Array, b: Array, w: float) -> Array:
	var o := []
	for i in 8:
		if i == 4 or i == 5:
			var l := []
			for k in 6:
				l.append(a[i][k].lerp(b[i][k], w))
			o.append(l)
		else:
			o.append(lerp(a[i], b[i], w))
	return o

## Rejoint une pose en souplesse, chaque articulation à son rythme.
func chase(p: Array, dt: float, speed := 1.0) -> void:
	for i in 8:
		if i == 4 or i == 5:
			for k in 6:
				cur[i][k] = cur[i][k].lerp(p[i][k], 1.0 - exp(-LAG[k] * speed * dt))
		else:
			cur[i] = lerp(cur[i], p[i], 1.0 - exp(-CORE * speed * dt))
	_show()

## Même pose exprimée autour d'un autre centre.
static func shifted(p: Array, v: Vector3) -> Array:
	var o: Array = p.duplicate(true)
	o[0] += v
	o[1] += v
	for i in [4, 5]:
		for k in 6:
			o[i][k] += v
	return o

func center() -> Vector3:
	return cur[0].lerp(cur[1], 0.4)

func _show() -> void:
	var at := layout(kind, cur)
	at[1].basis = Basis(head_aim) * Basis.from_euler(Vector3(cur[3], head_turn.x, head_turn.y))
	for i in at.size():
		_parts[i].transform = at[i]

## Place de chaque pièce pour la pose `p`.
static func layout(kind: int, p: Array) -> Array:
	var hip: Vector3 = p[0]
	var neck: Vector3 = p[1]
	var b: Array = BASE[kind]
	# le torse suit la colonne ET la ligne des épaules (il peut donc vriller)
	var long := clampf((neck - hip).length() / (b[1] - b[0]).length(), 1.0, 1.25) if kind == 0 else 1.0   # corps étiré
	var o := [Transform3D(_frame(neck - hip, p[4][0] - p[5][0]) * Basis.from_scale(Vector3(1, long, 1)), hip),
		Transform3D(Basis(Vector3.RIGHT, p[3]), neck + p[2])]
	for side in 2:
		var j: Array = p[4 + side]
		for q in SIDE:
			if q[0] == "boot":
				o.append(Transform3D(Basis(Vector3.RIGHT, p[6 + side]), j[5] + Vector3(0, -0.05, -0.05)))
			elif q[0] == "hand":
				o.append(Transform3D(_aim(kind, side, 1, 2, j[2] - j[1]), j[2]))
			elif q[1] == q[2]:
				o.append(Transform3D(Basis(), j[q[1]]))
			else:
				var v: Vector3 = j[q[2]] - j[q[1]]
				var rest: float = (b[2][q[2]] - b[2][q[1]]).length()
				o.append(Transform3D(_aim(kind, side, q[1], q[2], v) * Basis.from_scale(Vector3(1, maxf(v.length(), 0.01) / rest, 1)), j[q[1]]))
	return o

## Orientation d'un membre dirigé selon `v` : celle de la pose assise, basculée au plus court.
static func _aim(kind: int, side: int, a: int, e: int, v: Vector3) -> Basis:
	var r: Vector3 = BASE[kind][2][e] - BASE[kind][2][a]
	# ligne des jointures : le long du guidon, ou de la poignée de la soucoupe
	var f := _frame(r, Vector3.BACK if kind == 1 and e == 2 else Vector3.RIGHT)
	if side == 1:   # miroir
		var m := Basis.from_scale(Vector3(-1, 1, 1))
		f = m * f * m
	if v.length_squared() < 1e-6:
		return f
	return Basis(Quaternion(f.y, v.normalized())) * f

static func _frame(spine: Vector3, across: Vector3) -> Basis:
	var y := spine.normalized()
	var x := (across - y * across.dot(y)).normalized()
	return Basis(x, y, x.cross(y))

# ------------------------------------------------------------ départs
## Les deux premières secondes, purement visuelles : chacun lance son bolide à sa façon.
## `t` : temps depuis GO (0 = en position, pendant le décompte) ; `idle` : temps d'attente.
const START := 2.0

static func start_pose(kind: int, t: float, idle := 0.0, mate := false) -> Array:
	var sit := mate_pose() if mate else seated_pose(kind)
	var wait := 1.0 if t <= 0.0 else 0.0
	var b := 0.02 * sin(idle * 5.0) * wait   # il piaffe pendant le décompte
	var p := sit
	match kind:
		0:   # à califourchon, les bottes poussent la neige l'une après l'autre
			p = _rock(sit, 0.10 * sin(t * TAU * 1.9) + b)
			for side in 2:
				var f := _stride(t * 1.9 + 0.5 * side, 0.36, 0.20)
				_leg_to(p, side, Vector3((0.43 - 0.86 * side), 0.16 + f.y, 0.02 + f.z), 0.08)
				p[6 + side] = f.x
			return _into(p, sit, t, 1.45, 1.85, 0.05)
		1:   # il rame à deux mains dans la neige
			p = _paddle(sit, t * 1.95, b, Vector3(1.10, 0.13, 0.0), 0.42, 0.24)
			return _into(p, sit, t, 1.62, 1.95, 0.0)
		2:   # à genoux sur le coussin, une jambe pousse sur le côté
			p = _body(kind, Vector3(-0.06, 0.52 + b, 0.40), 0.42 + 0.12 * sin(t * TAU * 1.7), 0.0)
			for side in 2:
				_arm_to(p, side, Vector3(0.30 - 0.60 * side, 0.60, -0.62 + 0.20 * wait))
			p[5][4] = Vector3(-0.17, 0.30, 0.14)
			p[5][5] = Vector3(-0.17, 0.27, 0.56)
			p[7] = -1.3
			var f := _stride(t * 1.7, 0.46, 0.26)
			_leg_to(p, 0, Vector3(0.62, 0.16 + f.y, 0.36 + f.z), 0.10)
			p[6] = f.x
			return _into(p, sit, t, 1.35, 1.85, 0.12)
		3:   # sprint plié en deux à côté de la planche, puis plongeon tête première
			p = _run(kind, Vector3(0.60, 0, 0.42), t, 1.22, b)
			_arm_to(p, 0, Vector3(0.40, 0.19, -0.42))
			_arm_to(p, 1, Vector3(0.10, 0.20, -0.52))
			return _into(p, sit, t, 1.15, 1.65, 0.34)
		4:   # il court, le traîneau plaqué dans le dos, saute et tombe assis dedans
			p = _run(kind, Vector3(0, 0, -0.10), t, 0.36, b)
			var at := start_sled(4, t)
			for side in 2:
				_arm_to(p, side, at * Vector3(0.47 - 0.94 * side, 0.50, -0.08))
			return _into(p, sit, t, 1.15, 1.60, 0.42)
		5:   # poussée de skateboard : un pied sur le plateau, l'autre pousse
			p = seated_pose(kind)
			var f := _stride(t * 1.55 + 0.02, 0.50, 0.24)
			var dip := 0.07 * cos(t * TAU * 1.55) * (1.0 - wait) - 0.03 + b
			p[0] += Vector3(0.04, dip - 0.05, -0.08)
			p[1] += Vector3(0.03, dip - 0.08, -0.10)
			for side in 2:
				p[4 + side][0] += Vector3(0.03, dip - 0.08, -0.10)
				p[4 + side][1] += Vector3(0, dip * 0.5, 0)
				p[4 + side][3] = p[0] + Vector3(0.13 - 0.26 * side, -0.02, 0)
			_leg_to(p, 1, sit[5][5], 0.0)
			_leg_to(p, 0, Vector3(0.36, 0.16 + f.y, 0.10 + f.z), 0.03)
			p[6] = f.x
			return _into(p, sit, t, 1.55, 1.90, 0.04)
		6:   # il pousse le tube en courant, saute et retombe assis dans le trou
			p = _run(kind, Vector3(0, 0, 1.22), t, 0.80, b)
			for side in 2:
				_arm_to(p, side, Vector3(0.30 - 0.60 * side, 0.55, 0.62))
			return _into(p, sit, t, 0.98, 1.72, 0.58)
		7:
			if mate:   # freineur : pousse à l'arrière, embarque le dernier
				p = _run(kind, Vector3(0, 0, 1.88), t, 0.86, b)
				for side in 2:
					_arm_to(p, side, Vector3(0.30 - 0.60 * side, 0.62, 1.24))
				return _into(p, sit, t, 1.24, 1.90, 0.40)
			# pilote : pousse à gauche, embarque le premier
			p = _run(kind, Vector3(-0.74, 0, 0.42), t + 0.08 * (1.0 - wait), 0.80, b)
			_arm_to(p, 0, Vector3(-0.46, 0.63, -0.10))
			_arm_to(p, 1, Vector3(-0.68, 0.63, -0.16))
			return _into(p, sit, t, 0.75, 1.40, 0.42)
		8:   # assis bien droit : grand élan du bassin, puis coups de griffes sur la glace, et il se couche
			var up := _body(kind, Vector3(0, 0.36, -0.02), 0.05, 0.0)
			for side in 2:
				up[4 + side][3] = sit[4 + side][3]
				up[4 + side][4] = sit[4 + side][4]
				up[4 + side][5] = sit[4 + side][5]
				up[6 + side] = sit[6 + side]
			# décompte : il se balance d'avant en arrière, bras tendus
			var sway := (0.5 + 0.5 * sin(idle * 3.2)) if wait > 0.0 else 0.0
			var load := _rock(up, -0.34 * sway)
			for side in 2:
				_arm_to(load, side, Vector3(0.62 - 1.24 * side, 0.20, -0.20 - 0.10 * sway))
			p = _mix(load, _paddle(up, t * 2.6, 0.0, Vector3(0.58, 0.13, 0.0), 0.34, 0.16), smoothstep(0.0, 0.18, t))
			return _into(p, sit, t, 1.45, 1.95, 0.0)
	return p

## Le bolide pendant le départ (seul le snowracer est porté).
static func start_sled(kind: int, t: float) -> Transform3D:
	if kind != 4:
		return Transform3D.IDENTITY
	var w := smoothstep(1.12, 1.45, t)
	# debout contre le dos, baquet vers le pilote
	var back := Transform3D(Basis(Vector3.RIGHT, -1.45), Vector3(0, 1.00, 0.36 + 0.02 * sin(t * TAU * 3.0)))
	return back.interpolate_with(Transform3D.IDENTITY, w)

## Passe de la pose `a` à `b` entre t0 et t1, en sautant de `hop` mètres.
static func _into(a: Array, b: Array, t: float, t0: float, t1: float, hop: float) -> Array:
	if t <= t0:
		return a
	var u := clampf((t - t0) / (t1 - t0), 0.0, 1.0)
	var w := smoothstep(0.0, 1.0, u)
	return shifted(_mix(a, b, w), Vector3(0, hop * 4.0 * u * (1.0 - u), 0))

## Foulée au point `ph` du cycle : y, z du pied ; x = inclinaison de la botte. Le pied
## recule au sol, puis revient devant en l'air.
static func _stride(ph: float, reach: float, lift: float) -> Vector3:
	var a := ph * TAU
	var up := maxf(0.0, -sin(a))
	return Vector3(-0.9 * up * (0.5 + 0.5 * cos(a + 0.6)) - 0.25 * maxf(0.0, -cos(a)), lift * up, -reach * cos(a))

## Corps droit penché de `lean` vers l'avant, bras le long du corps, à compléter.
static func _body(kind: int, hip: Vector3, lean: float, look: float) -> Array:
	var long: float = (BASE[kind][1] - BASE[kind][0]).length()
	var up := Vector3(0, cos(lean), -sin(lean))
	var neck := hip + up * long
	var p := [hip, neck, Vector3(0, 0.31 * cos(lean * 0.6), -0.04 - 0.29 * sin(lean * 0.6)), look, [], [], 0.0, 0.0]
	for side in 2:
		var x := 1.0 - 2.0 * side
		var sh := neck - up * 0.11 + Vector3(0.23 * x, 0, 0)
		p[4 + side] = [sh, sh + Vector3(0.12 * x, -0.28, 0), sh + Vector3(0.10 * x, -0.50, -0.1), hip + Vector3(0.13 * x, -0.02, 0), hip, hip]
	return p

static func _run(kind: int, at: Vector3, t: float, lean: float, b: float) -> Array:
	var ph := t * 2.9
	var going := smoothstep(0.0, 0.15, t)
	var p := _body(kind, at + Vector3(0, 0.78 + b + 0.035 * sin(ph * TAU * 2.0) * going, 0), lean + 0.04 * sin(ph * TAU * 2.0) * going, 0.05)
	for side in 2:
		var f := _stride(ph + 0.5 * side, 0.42, 0.34)
		_leg_to(p, side, at + Vector3(0.14 - 0.28 * side, 0.16 + f.y, 0.06 + f.z), 0.02)
		p[6 + side] = f.x
	return p

## Les deux mains plongent devant, tirent la neige vers l'arrière et reviennent par le haut.
static func _paddle(sit: Array, ph: float, b: float, at: Vector3, reach: float, lift: float) -> Array:
	var f := _stride(ph, reach, lift)
	var p := _rock(sit, 0.20 * cos(ph * TAU) + b)
	for side in 2:
		_arm_to(p, side, Vector3(at.x * (1.0 - 2.0 * side), at.y + f.y + 0.25 * maxf(0.0, f.y), sit[4][0].z - 0.10 + f.z))
	return p

## Penche le buste vers l'avant autour des hanches (les bras restent à placer ou suivent).
static func _rock(sit: Array, a: float) -> Array:
	var p: Array = sit.duplicate(true)
	var r := Basis(Vector3.RIGHT, -a)
	p[1] = p[0] + r * (p[1] - p[0])
	for side in 2:
		p[4 + side][0] = p[0] + r * (p[4 + side][0] - p[0])
		p[4 + side][1] = p[0] + r * (p[4 + side][1] - p[0]).lerp(p[4 + side][1] - p[0], 0.5)
	return p

static func _leg_to(p: Array, side: int, foot: Vector3, out: float) -> void:
	p[4 + side][5] = foot
	p[4 + side][4] = _joint(p[4 + side][3], foot, 0.40, Vector3(out * (1.0 - 2.0 * side) * 6.0, 0.15, -1.0))

static func _arm_to(p: Array, side: int, hand: Vector3) -> void:
	p[4 + side][2] = hand
	p[4 + side][1] = _joint(p[4 + side][0], hand, 0.31, Vector3(0.9 * (1.0 - 2.0 * side), -0.7, 0.4))

## Coude ou genou : deux segments de longueur `l`, pliés du côté de `bend`.
static func _joint(a: Vector3, e: Vector3, l: float, bend: Vector3) -> Vector3:
	var v := e - a
	var h := sqrt(maxf(0.0, l * l - v.length_squared() * 0.25))
	var d := v.normalized()
	return a + v * 0.5 + (bend - d * bend.dot(d)).normalized() * h

## Affiche une pose toute faite, telle quelle.
func show_pose(p: Array) -> void:
	rotation = Vector3.ZERO
	head_turn = Vector2.ZERO
	head_aim = Quaternion.IDENTITY
	cur = p
	_show()
