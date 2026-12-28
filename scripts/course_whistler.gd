class_name CourseWhistler
extends Course
## Piste « Whistler » : hors-piste de haute montagne. Un bol de poudreuse vierge, des barres rocheuses,
## un couloir entre deux murailles, et une avalanche aux trousses. Le décor est dans whistler.gd.

const SECTIONS := [
	[60, 0, 0.30, 13.0, 0.0],     #    0 la crête, près de l'inukshuk
	[70, 0, 0.60, 24.0, 0.0],     #   60 on bascule dans le bol
	[60, 0, 0.32, 32.0, 0.0],     #  130 LE BOL
	[150, 70, 0.34, 33.0, 0.0],   #  190
	[60, 0, 0.50, 32.0, 0.0],     #  340
	[150, -85, 0.36, 32.0, 0.0],  #  400
	[70, 0, 0.54, 32.0, 0.0],     #  550 première barre rocheuse
	[60, 0, 0.32, 32.0, 0.0],     #  620
	[70, 0, 0.58, 30.0, 0.0],     #  680 deuxième barre
	[50, 0, 0.24, 24.0, 0.0],     #  750
	[80, 45, 0.30, 13.0, 0.0],    #  800 l'entonnoir se referme
	[60, 0, 0.44, 7.6, 0.0],      #  880 COULOIR entre ses murailles
	[60, -60, 0.40, 6.4, 0.0],    #  940
	[50, 0, 0.50, 6.0, 0.0],      # 1000
	[60, 65, 0.38, 6.4, 0.0],     # 1050
	[70, 0, 0.62, 7.0, 0.0],      # 1110 la sortie, à fond
	[60, 0, 0.16, 18.0, 0.0],     # 1180 cône de déjection
	[140, -110, 0.27, 30.0, 0.0], # 1240 GLACIER
	[60, 0, 0.36, 31.0, 0.0],     # 1380
	[70, 40, 0.32, 31.0, 0.0],    # 1440
	[80, 0, 0.60, 30.0, 0.0],     # 1510 LA GRANDE FALAISE
	[60, 0, 0.18, 27.0, 0.0],     # 1590
	[130, 105, 0.27, 23.0, 0.0],  # 1650 premiers sapins
	[70, 0, 0.50, 22.0, 0.0],     # 1780 entre les arbres
	[110, -80, 0.27, 19.0, 0.0],  # 1850
	[34, 0, -0.10, 14.0, 0.0],    # 1960 dernière crête
	[110, 0, 0.62, 13.0, 0.0],    # 1994 PLONGEON final, on rejoint la station
	[80, 0, 0.05, 11.0, 0.0],     # 2104 arrivée
	[85, 0, 0.02, 10.0, 0.0],     # 2184 zone de freinage
]
const CHUTE_A := 830.0           # couloir entre les parois de roc
const CHUTE_B := 1185.0
const TREES_A := 1610.0
## [s, d, genre] : îlots de roc qui séparent les passages, rochers, premiers sapins.
const OBSTACLES := [
	[259.0, -14.8, "rock"], [294.0, -11.9, "rock"], [310.0, 26.7, "rock"], [317.0, 4.3, "crag"], [329.0, -15.7, "crag"],
	[364.0, 15.6, "rock"], [373.0, -17.5, "rock"], [404.0, 13.0, "crag"], [433.0, 22.4, "rock"], [443.0, -19.1, "rock"],
	[466.0, 5.6, "rock"], [475.0, -17.8, "rock"], [503.0, 14.3, "rock"], [508.0, -19.0, "rock"], [535.0, 4.3, "rock"],
	[538.0, 25.6, "rock"], [662.0, -6.1, "rock"], [664.0, -20.1, "rock"], [738.0, -21.7, "rock"], [905.0, -4.0, "rock"],
	[962.0, 3.6, "rock"], [1066.0, -3.6, "rock"], [1251.0, -21.4, "rock"], [1252.0, -5.3, "rock"], [1287.0, 19.1, "crag"],
	[1329.0, 19.8, "crag"], [1334.0, -20.0, "crag"], [1343.0, 1.5, "rock"], [1394.0, -2.5, "rock"], [1408.0, -21.1, "rock"],
	[1447.0, 2.9, "rock"], [1479.0, -19.4, "rock"], [1498.0, -0.6, "rock"], [1629.0, -15.2, "crag"], [1637.0, 20.5, "rock"],
	[1657.0, -3.9, "fir"], [1658.0, -17.3, "fir"], [1665.0, 17.9, "fir"], [1685.0, 0.7, "rock"], [1690.0, -16.4, "fir"],
	[1704.0, 16.8, "fir"], [1713.0, 3.8, "fir"], [1718.0, -10.6, "fir"], [1734.0, 9.1, "fir"], [1741.0, -5.4, "fir"],
	[1749.0, -17.2, "fir"], [1756.0, 10.8, "fir"], [1780.0, 13.7, "fir"], [1818.0, 13.0, "fir"], [1858.0, 8.7, "fir"],
	[1879.0, -2.9, "fir"], [1883.0, -14.1, "fir"], [1888.0, 9.4, "fir"], [1918.0, 7.9, "fir"], [1922.0, -3.5, "fir"],
	[1945.0, 8.6, "fir"],
]

func _init() -> void:
	id = "whistler"
	title = "WHISTLER"
	place = "Whistler"
	blurb = "Hors-piste, grosse poudreuse, falaises... et l'avalanche derrière"
	stars = 5
	notes = ["Terrain libre, poudreuse profonde", "Falaises naturelles et couloir", "L'avalanche emporte les lents !"]
	noise_seed = 2010
	berm = "snow"
	wild_b = 1986.0
	trails = true
	crowded = true
	floats = [0.953, 0.95, 0.922, 0.847, 0.955, 0.972, 0.909, 0.906, 0.927]   # réglé avec tools/balance.sh
	dive = 0.85
	bank_h = 8.0
	sections = SECTIONS
	finish_s = 2172.0
	avalanche = {speed = 50.0, gap = 60.0, delay = 3.0, surge = 12.0}
	kickers = [
		[165.0, 236.0, 6.5, 5.0, 28.0, "drop"],
		[486.0, 575.0, 9.0, -40.0, -5.0, "drop"], [512.0, 594.0, 7.0, 3.0, 24.0, "drop"],
		[632.0, 716.0, 11.0, -17.0, 12.0, "drop"], [646.0, 706.0, 7.5, 14.0, 40.0, "drop"],
		[1116.0, 1172.0, 8.0, -20.0, 20.0, "drop"],
		[1448.0, 1550.0, 14.0, -27.0, 12.0, "drop"], [1462.0, 1530.0, 8.0, 14.0, 40.0, "drop"],
		[1738.0, 1796.0, 6.0, -19.0, 0.0, "drop"],
	]
	ice = [[2116.0, 2160.0, -5.0, -5.0, 1.7]]
	pickups = [
		["ball", 455.0, -8.0, 1.0],
		["shield", 850.0, -5.0, 1.0],
		["choco", 1420.0, 22.0, 1.0],
		["cone", 1706.0, 7.0, 1.0],
	]
	obstacles = OBSTACLES

## Neige vierge partout ; elle ne s'arrête qu'au dernier plongeon, où l'on rejoint la station.
func powder(_t: Track, s: float, _d: float, edge: float) -> float:
	return maxf(edge, smoothstep(28.0, 36.0, s) * (1.0 - smoothstep(wild_b - 16.0, wild_b, s)))

## Épaules et combes dans le sens de la pente, longues bosses, bords qui remontent comme un bol.
func relief(t: Track, s: float, d: float) -> float:
	if s <= 60.0 or s >= wild_b:
		return 0.0
	var w := t.half_width(s)
	var open := smoothstep(9.0, 18.0, w) * smoothstep(60.0, 130.0, s) * (1.0 - smoothstep(wild_b - 70.0, wild_b, s))
	if open <= 0.0:
		return 0.0
	var y := 1.5 * sin(d * 0.21 + 1.6 * sin(s * 0.012)) + 0.7 * sin(d * 0.43 - s * 0.021) + 0.45 * sin(s * 0.105 + d * 0.13) + 0.8 * sin(s * 0.047 - d * 0.09)
	var x := maxf(0.0, absf(d) / w - 0.72) / 0.28
	return (y + 4.5 * x * x) * open

## Bol : le terrain remonte de chaque côté. Couloir : muraille de part et d'autre.
func terrain(t: Track, x: float, z: float, i: int, dist: float, far: float) -> float:
	var side := signf((x - t.cx[i]) * cos(t.yaw[i]) - (z - t.cz[i]) * sin(t.yaw[i]))
	var by: float = t.cy[i]
	var up := by + 4.0 + 46.0 * (1.0 - exp(-maxf(0.0, dist - 14.0) / 80.0)) + (far - by) * 0.25
	var chute := smoothstep(CHUTE_A - 40.0, CHUTE_A + 40.0, i) * (1.0 - smoothstep(CHUTE_B - 40.0, CHUTE_B + 30.0, i))
	var edge := by + 12.0 + minf(dist * 0.6, 70.0) * (1.0 if side > 0.0 else 0.45)
	var wild := lerpf(up, far, smoothstep(1500.0, 1900.0, i))
	return lerpf(wild, edge, chute)

func ground() -> Array:
	return [Color("e2e9f3"), Color("6b625c")]

func build(root: Node3D, t: Track) -> void:
	Whistler.new(t, root).build()
