class_name CourseMontreal
extends Course
## Piste « Montréal » : du belvédère du mont Royal au Stade olympique, par le centre-ville, la
## Grande Roue du Vieux-Port et les ruelles de Rosemont. Le décor est dans montreal.gd.

const SECTIONS := [
	[60, 0, 0.26, 9.0, 0.0],      #    0 belvédère Kondiaronk
	[60, 0, 0.60, 8.0, 0.0],      #   60 PLONGEON 1, sous le belvédère
	[35, 0, -0.10, 8.0, 0.0],     #  120 creux
	[100, 130, 0.19, 8.0, 0.0],   #  155 chemin Olmsted, paroi à droite
	[30, 0, -0.15, 8.0, 0.0],     #  255 crête + tremplin
	[60, 0, 0.58, 8.0, 0.0],      #  285 PLONGEON 2, dans l'érablière
	[30, 0, -0.08, 8.0, 0.0],     #  345
	[105, -145, 0.19, 8.0, 0.0],  #  375 grand virage du monument, paroi à gauche
	[34, 0, -0.14, 8.0, 0.0],     #  480 crête + tremplin : le centre-ville d'un coup
	[95, 0, 0.56, 8.5, 0.0],      #  514 PLONGEON 3, vers les tours
	[45, 0, 0.04, 8.5, 0.0],      #  609
	[70, 50, 0.13, 8.5, 0.1],     #  654 centre-ville : entre les gratte-ciels
	[70, -50, 0.13, 8.5, 0.1],    #  724
	[50, 0, 0.12, 8.5, 0.0],      #  794
	[30, 0, -0.12, 8.0, 0.0],     #  844 crête + tremplin
	[70, 0, 0.54, 8.0, 0.0],      #  874 PLONGEON 4, côte du Beaver Hall
	[40, 0, 0.0, 8.5, 0.0],       #  944 quais du Vieux-Port
	[140, 185, 0.12, 8.5, 0.0],   #  984 autour de la Grande Roue, paroi à droite
	[60, 0, 0.16, 7.5, 0.0],      # 1124
	[55, -40, 0.22, 6.5, 0.1],    # 1184 entrée de Rosemont
	[50, 0, 0.20, 5.4, 0.1],      # 1239 RUELLES
	[36, -88, 0.13, 5.8, 0.4],    # 1289
	[52, 0, 0.20, 5.0, 0.1],      # 1325
	[36, 88, 0.13, 5.8, 0.4],     # 1377
	[60, 0, 0.22, 5.0, 0.1],      # 1413
	[34, -70, 0.13, 5.8, 0.4],    # 1473
	[50, 0, 0.17, 5.2, 0.1],      # 1507
	[25, 0, 0.02, 7.0, 0.6],      # 1557 sortie des ruelles
	[80, 0, -0.012, 9.0, 1.0],    # 1582 FAUX PLAT : on repart en poussant
	[24, 0, 0.06, 9.0, 0.2],      # 1662
	[95, 0, 0.64, 9.0, 0.0],      # 1686 PLONGEON 5, face au Stade
	[45, 0, -0.10, 8.5, 0.0],     # 1781 creux
	[78, -76, 0.17, 8.5, 0.0],    # 1826 lacets du parc Maisonneuve
	[78, 76, 0.17, 8.5, 0.0],     # 1904
	[34, 0, -0.14, 8.0, 0.0],     # 1982 crête + tremplin
	[90, 0, 0.60, 8.5, 0.0],      # 2016 PLONGEON final, au pied du mât
	[80, 0, 0.05, 8.5, 0.0],      # 2106 arrivée
	[85, 0, 0.02, 9.0, 0.0],      # 2186 zone de freinage
]
const CITY_A := 609.0
const CITY_B := 874.0
const WHEEL_S := 1054.0
const LANE_WAY_A := 1225.0       # ruelles
const LANE_WAY_B := 1557.0
const PUSH_A := 1590.0
const PUSH_B := 1668.0

func _init() -> void:
	id = "montreal"
	title = "MONTRÉAL"
	place = "Montréal"
	blurb = "Mont Royal, centre-ville, ruelles de Rosemont et Stade olympique"
	stars = 3
	notes = ["Ruelles étroites de Rosemont", "Faux plat : on repart à pied !", "Plongeon vers le Stade olympique"]
	noise_seed = 1642
	sections = SECTIONS
	finish_s = 2174.0
	push_a = PUSH_A
	push_b = PUSH_B
	kickers = [
		[262.0, 274.0, 2.0, -4.0, 4.0],
		[496.0, 509.0, 2.4, -4.5, 4.5],
		[856.0, 868.0, 2.1, -4.0, 4.0],
		[1998.0, 2011.0, 2.6, -4.5, 4.5],
	]
	ice = [
		[126.0, 146.0, -4.8, -4.8, 1.5],
		[196.0, 226.0, 6.1, 6.1, 1.5],
		[440.0, 468.0, -6.1, -6.1, 1.6],
		[1040.0, 1072.0, 6.4, 6.4, 1.6],
		[1432.0, 1458.0, 3.0, 3.0, 1.2],
		[1790.0, 1814.0, 4.2, 4.2, 1.5],
		[2138.0, 2168.0, -4.0, -4.0, 1.5],
	]
	pickups = [
		["ball", 300.0, 4.8, 3.6],
		["shield", 1076.0, 6.3, 1.0],
		["choco", 1545.0, -3.4, 1.0],
		["cone", 700.0, -6.2, 1.0],
	]
	obstacles = [[470.0, 5.4, "snowman"], [640.0, -5.8, "snowman"], [1262.0, 3.4, "bin"], [1340.0, -3.1, "bin"], [1396.0, 3.8, "bin"],
		[1420.0, -3.2, "bin"], [1486.0, -3.9, "bin"], [1528.0, 3.0, "bin"], [1850.0, 5.8, "snowman"]]

## Ville : terrain presque plat autour de la piste, sauf sur la montagne.
func terrain(t: Track, _x: float, _z: float, i: int, dist: float, far: float) -> float:
	var town := smoothstep(560.0, 680.0, i)
	return lerpf(far, t.cy[i] - 5.0 - maxf(0.0, dist - 120.0) * 0.06, town)

func ground() -> Array:
	return [Color("b4c2dc"), Color("7d8590")]

func build(root: Node3D, t: Track) -> void:
	Montreal.new(t, root).build()
