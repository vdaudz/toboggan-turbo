class_name CourseCharlevoix
extends Course
## Piste « Charlevoix » : large, rapide, toujours face au fleuve, comme au Massif.
## Le décor est dans charlevoix.gd.

const SECTIONS := [
	[60, 0, 0.28, 11.0, 0.0],     #    0 sommet du Massif
	[95, 0, 0.56, 12.5, 0.0],     #   60 PLONGEON 1 : tout le fleuve d'un coup
	[45, 0, 0.02, 12.5, 0.0],     #  155
	[150, 95, 0.28, 13.0, 0.0],   #  200 grande courbe
	[32, 0, -0.12, 13.0, 0.0],    #  350 crête + tremplin
	[100, 0, 0.55, 13.0, 0.0],    #  382 PLONGEON 2
	[24, 0, 0.05, 13.0, 0.0],     #  482 bosses naturelles
	[22, 0, 0.42, 13.0, 0.0],     #  506
	[24, 0, 0.02, 13.0, 0.0],     #  528
	[22, 0, 0.42, 13.0, 0.0],     #  552
	[24, 0, 0.02, 13.0, 0.0],     #  574
	[175, -150, 0.26, 13.5, 0.0], #  598 grande courbe, paroi à gauche
	[34, 0, -0.13, 13.0, 0.0],    #  773 crête + tremplin
	[115, 0, 0.60, 13.0, 0.0],    #  807 PLONGEON 3, le long de la télécabine
	[45, 0, -0.04, 12.5, 0.0],    #  922
	[165, 135, 0.26, 13.0, 0.0],   #  967 grande courbe, paroi à droite
	[60, 0, 0.40, 12.5, 0.0],     # 1132 l'érablière
	[110, -85, 0.25, 12.5, 0.0],  # 1192 les S de l'érablière
	[110, 85, 0.25, 12.5, 0.0],   # 1302
	[30, 0, -0.12, 12.5, 0.0],    # 1412 crête + tremplin
	[110, 0, 0.58, 13.0, 0.0],    # 1442 PLONGEON 4
	[45, 0, 0.0, 13.0, 0.0],      # 1552
	[160, -115, 0.25, 13.5, 0.0],  # 1597
	[50, 0, 0.36, 13.0, 0.0],     # 1757
	[34, 0, -0.14, 13.0, 0.0],    # 1807 crête + gros tremplin
	[135, 0, 0.66, 13.5, 0.0],    # 1841 LE GRAND PLONGEON, droit sur le fleuve
	[55, 0, -0.06, 13.0, 0.0],    # 1976
	[150, 80, 0.22, 13.0, 0.0],   # 2031 dernière courbe, au ras de l'eau
	[34, 0, -0.10, 12.0, 0.0],    # 2181 crête + tremplin
	[80, 0, 0.48, 12.0, 0.0],     # 2215 PLONGEON final
	[130, 0, 0.045, 11.0, 0.0],   # 2295 le village : maisons à gauche, plage gelée à droite
	[85, 0, 0.02, 10.0, 0.0],     # 2425 zone de freinage, devant l'église
]

func _init() -> void:
	id = "charlevoix"
	title = "CHARLEVOIX"
	place = "Charlevoix"
	blurb = "Le Massif : large et très rapide, face au fleuve et à ses baleines"
	stars = 1
	notes = ["Quatre plongeons à fond", "Fleuve, baleines et traversier", "Arrivée au village, sur la plage gelée"]
	noise_seed = 1535
	dive = 0.35
	berm = "snow"
	sections = SECTIONS
	finish_s = 2406.0
	kickers = [
		[362.0, 375.0, 2.2, -5.0, 5.0],
		[786.0, 800.0, 2.4, -5.0, 5.0],
		[1422.0, 1435.0, 2.2, -5.0, 5.0],
		[1818.0, 1833.0, 3.0, -5.5, 5.5],
		[2194.0, 2207.0, 2.2, -5.0, 5.0],
		[1456.0, 1482.0, 5.0, 8.2, 13.6, "cliff"],   # saut secret, au ras des arbres
	]
	ice = [
		[160.0, 190.0, 8.2, 8.2, 1.7],
		[270.0, 304.0, 9.6, 9.6, 1.7],
		[690.0, 726.0, -10.0, -10.0, 1.8],
		[930.0, 956.0, -8.0, -8.0, 1.7],
		[1060.0, 1096.0, 9.8, 9.8, 1.8],
		[1490.0, 1520.0, 10.6, 10.6, 1.7],
		[1984.0, 2016.0, 8.4, 8.4, 1.8],
		[2314.0, 2348.0, -5.0, -5.0, 1.6],
	]
	pickups = [
		["ball", 540.0, -10.6, 1.0],
		["shield", 1690.0, -10.2, 1.0],
		["choco", 1476.0, 10.8, 1.0],
		["cone", 1000.0, -9.2, 1.0],
	]
	obstacles = [[182.0, -9.0, "snowman"], [945.0, 9.0, "snowman"], [1570.0, -9.4, "snowman"], [2000.0, -9.0, "snowman"]]

const VILLAGE_A := 2215.0        # sous le dernier plongeon : une terrasse au bord de l'eau

## La montagne plonge droit vers le fleuve. En bas : le village à gauche, la plage à droite.
func terrain(t: Track, x: float, z: float, i: int, dist: float, far: float) -> float:
	var end := t.cy[t.length - 1]
	var lat := (x - t.cx[i]) * cos(t.yaw[i]) - (z - t.cz[i]) * sin(t.yaw[i])
	var shore := smoothstep(2020.0, 2300.0, i) * maxf(0.0, dist - 24.0) * 0.40 * smoothstep(-10.0, 10.0, lat)
	var wild := maxf(far + maxf(0.0, dist - 95.0) * 0.30 - shore, end - 40.0)
	var coast := end + 3.0 - 0.05 * minf(lat, 0.0) + maxf(0.0, -lat - 128.0) * 0.55   # le village est en gradins
	if lat > 0.0:
		coast = end - 1.2 - 7.8 * smoothstep(16.0, 70.0, lat) - 0.12 * maxf(0.0, lat - 62.0)
	return lerpf(wild, coast, smoothstep(VILLAGE_A + 15.0, VILLAGE_A + 85.0, i))

func ground() -> Array:
	return [Color("b7cae4"), Color("7d8590")]

func build(root: Node3D, t: Track) -> void:
	Charlevoix.new(t, root).build()
