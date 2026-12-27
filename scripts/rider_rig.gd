class_name RiderRig
extends Node3D
## Pilote articulé, affiché seulement pendant une figure : ses articulations passent
## de la pose assise (identique au modèle normal) à la pose de la figure.

## Pose assise : hip, neck, puis épaule, coude, main, hanche, genou, pied, botte (côté droit).
const BASE := [
	[Vector3(0, 0.62, 0.25), Vector3(0, 1.17, -0.02), [Vector3(0.22, 1.07, 0.0), Vector3(0.42, 0.90, -0.12), Vector3(0.38, 0.95, -0.42), Vector3(0.14, 0.62, 0.18), Vector3(0.28, 0.60, -0.28), Vector3(0.33, 0.24, -0.16)]],
	[Vector3(0, 0.22, 0.26), Vector3(0, 0.80, 0.20), [Vector3(0.23, 0.69, 0.2), Vector3(0.52, 0.55, 0.12), Vector3(0.82, 0.48, -0.02), Vector3(0.14, 0.20, 0.12), Vector3(0.24, 0.42, -0.26), Vector3(0.24, 0.30, -0.62)]],
	[Vector3(0, 0.30, 0.42), Vector3(0, 0.88, 0.32), [Vector3(0.24, 0.77, 0.32), Vector3(0.40, 0.55, 0.12), Vector3(0.28, 0.56, -0.38), Vector3(0.14, 0.28, 0.28), Vector3(0.23, 0.50, -0.14), Vector3(0.22, 0.26, -0.56)]],
	[Vector3(0, 0.27, 0.32), Vector3(0, 0.36, -0.36), [Vector3(0.24, 0.36, -0.28), Vector3(0.52, 0.32, -0.34), Vector3(0.40, 0.17, -0.66), Vector3(0.13, 0.26, 0.38), Vector3(0.19, 0.22, 0.85), Vector3(0.21, 0.36, 1.25)]],
]
const BOOT := [0.0, 1.1, 1.1, -1.9]
const HEAD := [Vector3(0, 0.27, -0.05), Vector3(0, 0.27, -0.03), Vector3(0, 0.29, -0.03), Vector3(0, 0.20, -0.26)]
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
]

## Rotation du corps entier pendant la figure : de côté sur la planche pour le Method.
const SCISSOR := 0.8   # ciseaux de l'Indian air, cycles par seconde
const STANCE := [0.0, 0.0, -PI / 2.0, 0.0]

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
var _torso: MeshInstance3D
var _head: MeshInstance3D
var _bars := []    # segments : [bras haut D, avant-bras D, cuisse D, tibia D, idem G]
var _balls := []   # coude, main, genou, pied (D puis G)
var _boots := []

func setup(k: int, col: Color) -> void:
	kind = k
	var limb: Array = [[col, SledModels.DARK, SledModels.DARK.lightened(0.1), 0.085, 0.10, 0.11], [col, Color("2f6fb5"), SledModels.DARK.lightened(0.1), 0.085, 0.10, 0.11],
		[col, Color("7a5230"), Color("6a5038"), 0.09, 0.11, 0.115], [col, SledModels.DARK, col.darkened(0.35), 0.085, 0.10, 0.11]][k]
	var t := MeshKit.new()
	SledModels._torso(t, BASE[k][0], BASE[k][1], col)
	SledModels.extras(k, t, BASE[k][1])
	_torso = _add(t)
	_head = _add(SledModels._helmet(k, col))
	for side in 2:
		for q in [[limb[0], limb[3]], [limb[2], limb[5]]]:
			for j in 2:
				var m := MeshKit.new()
				m.cyl(Vector3.ZERO, Vector3.UP, q[1] * (1.1 if j == 0 else 1.0), q[1] * (1.0 if j == 0 else 0.85), 6, q[0])
				_bars.append(_add(m))
		for q in [[limb[0], limb[3]], [limb[1], limb[4]], [limb[2], limb[5]], [SledModels.DARK, 0.09]]:
			var m := MeshKit.new()
			m.ball(Vector3.ZERO, Vector3.ONE * q[1], q[0], 4, 6)
			_balls.append(_add(m))
		var b := MeshKit.new()
		SledModels._boot(b, Vector3.ZERO, 0.0)
		_boots.append(_add(b))
	apply(0.0)

func _add(k: MeshKit) -> MeshInstance3D:
	var mi := k.node()
	add_child(mi)
	return mi

## Pose assise normale au format de POSE.
func seated() -> Array:
	var b: Array = BASE[kind]
	var l := []
	for v in b[2]:
		l.append(Vector3(-v.x, v.y, v.z))
	return [b[0], b[1], HEAD[kind], 0.12 if kind == 3 else 0.0, b[2].duplicate(), l, BOOT[kind], BOOT[kind]]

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
	return p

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
	var hip: Vector3 = cur[0]
	var neck: Vector3 = cur[1]
	var b: Array = BASE[kind]
	# le torse suit la colonne ET la ligne des épaules (il peut donc vriller)
	var long := clampf((neck - hip).length() / (b[1] - b[0]).length(), 1.0, 1.25) if kind == 0 else 1.0   # corps étiré
	var turn := _frame(neck - hip, cur[4][0] - cur[5][0]) * Basis.from_scale(Vector3(1, long, 1)) * _frame(b[1] - b[0], Vector3.RIGHT).transposed()
	_torso.transform = Transform3D(turn, hip) * Transform3D(Basis(), -b[0])
	_head.position = neck + cur[2]
	_head.basis = Basis(head_aim) * Basis.from_euler(Vector3(cur[3], head_turn.x, head_turn.y))
	for side in 2:
		var j: Array = cur[4 + side]
		for i in 4:
			var m: int = [0, 1, 3, 4][i]
			_bar(_bars[side * 4 + i], j[m], j[m + 1])
			_balls[side * 4 + i].position = j[m + 1]
		_boots[side].position = j[5] + Vector3(0, -0.05, -0.05)
		_boots[side].rotation.x = cur[6 + side]

static func _frame(spine: Vector3, across: Vector3) -> Basis:
	var y := spine.normalized()
	var x := (across - y * across.dot(y)).normalized()
	return Basis(x, y, x.cross(y))

func _bar(n: MeshInstance3D, a: Vector3, e: Vector3) -> void:
	var v := e - a
	var l := maxf(v.length(), 0.01)
	var y := v / l
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	n.transform = Transform3D(Basis(x, y * l, x.cross(y)), a)
