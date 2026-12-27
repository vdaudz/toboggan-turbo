class_name CourseWhistler
extends Course
## Piste « Whistler » : haute montagne. Un bol immense, des falaises, un couloir en entonnoir, des
## rochers partout, et une avalanche aux trousses. Le décor est dans whistler.gd.

const SECTIONS := [
	[60, 0, 0.30, 11.0, 0.0],     #    0 la crête, près de l'inukshuk
	[70, 0, 0.62, 18.0, 0.0],     #   60 on bascule dans le bol
	[60, 0, 0.30, 26.0, 0.0],     #  130 LE BOL
	[150, 70, 0.34, 27.0, 0.0],   #  190
	[60, 0, 0.52, 26.0, 0.0],     #  340
	[150, -85, 0.34, 26.0, 0.0],  #  400
	[70, 0, 0.56, 24.0, 0.0],     #  550 première barre rocheuse
	[60, 0, 0.30, 22.0, 0.0],     #  620
	[70, 0, 0.58, 20.0, 0.0],     #  680 deuxième barre
	[50, 0, 0.22, 17.0, 0.0],     #  750
	[80, 45, 0.30, 12.0, 0.0],    #  800 l'entonnoir se referme
	[60, 0, 0.44, 7.0, 0.0],      #  880 COULOIR, exposé à gauche
	[60, -60, 0.40, 5.6, 0.0],    #  940
	[50, 0, 0.50, 5.2, 0.0],      # 1000
	[60, 65, 0.38, 5.6, 0.0],     # 1050
	[70, 0, 0.62, 6.0, 0.0],      # 1110 la sortie, à fond
	[60, 0, 0.10, 14.0, 0.0],     # 1180 cône de déjection
	[140, -110, 0.26, 19.0, 0.0], # 1240 glacier
	[60, 0, 0.36, 20.0, 0.0],     # 1380 champ de rochers
	[70, 40, 0.30, 20.0, 0.0],    # 1440
	[80, 0, 0.60, 20.0, 0.0],     # 1510 LA GRANDE FALAISE
	[60, 0, 0.16, 18.0, 0.0],     # 1590
	[130, 105, 0.26, 16.0, 0.0],  # 1650 premiers sapins
	[70, 0, 0.50, 15.0, 0.0],     # 1780 slalom entre les arbres
	[110, -80, 0.26, 14.0, 0.0],  # 1850
	[34, 0, -0.10, 13.0, 0.0],    # 1960 dernière crête
	[110, 0, 0.62, 13.0, 0.0],    # 1994 PLONGEON final
	[80, 0, 0.05, 11.0, 0.0],     # 2104 arrivée
	[85, 0, 0.02, 10.0, 0.0],     # 2184 zone de freinage
]
const BOWL_B := 800.0
const CHUTE_A := 830.0           # couloir entre les parois de roc
const CHUTE_B := 1185.0
const TREES_A := 1610.0

func _init() -> void:
	id = "whistler"
	title = "WHISTLER"
	place = "Whistler"
	blurb = "Bol alpin, falaises, couloir exposé... et l'avalanche derrière"
	stars = 5
	notes = ["Falaises et couloir exposé", "Rochers et poudreuse épaisse", "L'avalanche élimine les lents !"]
	noise_seed = 2010
	berm = "snow"
	trails = true
	crowded = true
	soft = 0.2
	dive = 0.85
	bank_h = 8.0
	sections = SECTIONS
	finish_s = 2172.0
	avalanche = {speed = 45.0, gap = 80.0, delay = 3.0}
	kickers = [
		[568.0, 596.0, 8.0, -24.0, -5.0, "cliff"], [576.0, 600.0, 6.0, 3.0, 13.0, "cliff"],
		[694.0, 726.0, 9.5, -9.0, 6.0, "cliff"], [700.0, 722.0, 5.5, 9.5, 20.0, "cliff"],
		[1160.0, 1176.0, 4.0, -7.0, 7.0, "cliff"],
		[1526.0, 1562.0, 12.0, -13.0, 8.0, "cliff"],
		[1974.0, 1988.0, 2.8, -5.0, 5.0],
	]
	ice = [
		[236.0, 272.0, 17.0, 17.0, 2.0],
		[470.0, 506.0, -17.0, -17.0, 2.0],
		[1006.0, 1034.0, 3.2, 3.2, 1.2],
		[1300.0, 1340.0, -14.0, -14.0, 2.0],
		[1700.0, 1736.0, 11.5, 11.5, 1.8],
		[2116.0, 2160.0, -5.0, -5.0, 1.7],
	]
	pickups = [
		["ball", 606.0, -14.0, 12.4],
		["shield", 850.0, -7.2, 1.0],
		["choco", 1553.0, 5.8, 1.0],
		["cone", 1420.0, 15.0, 1.0],
	]
	obstacles = []
	for q in [[168, 9], [176, -12], [206, 0], [226, -18], [252, 7], [286, -6], [300, 16], [322, 3], [352, -13], [366, 8], [420, 14], [436, -3], [462, 5], [488, -10], [520, 10], [534, -4],
			[640, 9], [648, -9], [664, 1], [752, -8], [764, 8], [786, 0], [905, -3.6], [962, 2.6], [1066, -2.6], [1128, 2.8],
			[1262, 7], [1280, -6], [1318, 2], [1346, -9], [1386, 6], [1396, -8], [1412, -1], [1430, 11], [1446, -13], [1458, 4], [1478, -5], [1492, 9], [1606, -4], [1624, 7]]:
		obstacles.append([float(q[0]), float(q[1]), "rock"])
	for q in [[1668, -4], [1684, 8], [1716, 0], [1738, -8], [1760, 5], [1788, -5], [1800, 6], [1816, 0], [1832, -9], [1840, 9], [1872, 3], [1896, -6], [1918, 6], [1938, -2]]:
		obstacles.append([float(q[0]), float(q[1]), "fir"])

## Trace damée qui serpente dans le bol ; ailleurs, poudreuse épaisse qui freine un peu.
func line(s: float) -> float:
	var w := smoothstep(110.0, 190.0, s) * (1.0 - smoothstep(780.0, 850.0, s)) + smoothstep(1200.0, 1260.0, s) * (1.0 - smoothstep(1880.0, 1960.0, s))
	return 5.0 * sin(s * 0.022) * w

func powder(t: Track, s: float, d: float, edge: float) -> float:
	var open := smoothstep(9.0, 14.0, t.half_width(s)) * smoothstep(40.0, 90.0, s)
	return maxf(edge, open * 0.75 * smoothstep(4.5, 7.0, absf(d - line(s))))

## Bol : le terrain remonte de chaque côté. Couloir : muraille à droite, vide à gauche.
func terrain(t: Track, x: float, z: float, i: int, dist: float, far: float) -> float:
	var side := signf((x - t.cx[i]) * cos(t.yaw[i]) - (z - t.cz[i]) * sin(t.yaw[i]))
	var by: float = t.cy[i]
	var up := by - 4.0 + 46.0 * (1.0 - exp(-maxf(0.0, dist - 24.0) / 85.0)) + (far - by) * 0.15
	var chute := smoothstep(CHUTE_A - 40.0, CHUTE_A + 40.0, i) * (1.0 - smoothstep(CHUTE_B - 40.0, CHUTE_B + 30.0, i))
	var edge := by + 14.0 + minf(dist * 0.6, 70.0) if side > 0.0 else by - 8.0 - maxf(0.0, dist - 18.0) * 1.3
	var wild := lerpf(up, far, smoothstep(1500.0, 1900.0, i))
	return lerpf(wild, edge, chute)

func ground() -> Array:
	return [Color("c6d5e9"), Color("5d6470")]

func build(root: Node3D, t: Track) -> void:
	Whistler.new(t, root).build()
