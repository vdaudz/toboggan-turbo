class_name CourseTremblant
extends Course
## Piste « Tremblant » : sommet semi-alpin, forêt, snowpark, puis le village coloré.
## Le décor est dans tremblant.gd.

const SECTIONS := [
	[60, 0, 0.30, 10.0, 0.0],     #    0 sommet, à 875 m
	[70, 0, 0.60, 11.0, 0.0],     #   60 PLONGEON 1
	[40, 0, -0.06, 11.0, 0.0],    #  130
	[110, -115, 0.24, 10.5, 0.0], #  170 virage des sapins fantômes, paroi à gauche
	[32, 0, -0.14, 10.0, 0.0],    #  280 crête + tremplin
	[80, 0, 0.62, 10.0, 0.0],     #  312 PLONGEON 2
	[35, 0, -0.06, 9.5, 0.0],     #  392
	[110, 150, 0.24, 9.0, 0.0],   #  427 on entre dans la forêt, paroi à droite
	[40, 0, 0.42, 8.5, 0.0],      #  537
	[80, -95, 0.22, 8.0, 0.1],    #  577 sous-bois en lacets
	[25, 0, 0.30, 8.0, 0.0],      #  657
	[80, 100, 0.22, 8.0, 0.1],    #  682
	[100, -105, 0.22, 8.5, 0.0],  #  762 le grand S de la forêt
	[40, 0, 0.40, 8.5, 0.0],      #  862
	[100, 105, 0.22, 8.5, 0.0],   #  902
	[34, 0, -0.14, 8.5, 0.0],     # 1002 crête + tremplin
	[90, 0, 0.64, 9.0, 0.0],      # 1036 PLONGEON 3, à travers les arbres
	[45, 0, -0.04, 10.0, 0.0],    # 1126
	[110, -105, 0.20, 10.0, 0.0], # 1171 paroi à gauche
	[50, 0, 0.26, 11.0, 0.0],     # 1281 SNOWPARK
	[24, 0, 0.0, 11.0, 0.0],      # 1331
	[56, 0, 0.42, 11.0, 0.0],     # 1355 gros sauts, l'un derrière l'autre
	[28, 0, -0.04, 11.0, 0.0],    # 1411
	[60, 0, 0.44, 11.0, 0.0],     # 1439
	[28, 0, -0.04, 11.0, 0.0],    # 1499
	[62, 0, 0.44, 11.0, 0.0],     # 1527
	[50, 0, 0.20, 11.0, 0.0],     # 1589 boîtes
	[40, 0, 0.0, 10.0, 0.0],      # 1639 sortie du snowpark
	[110, 130, 0.20, 9.5, 0.0],   # 1679 paroi à droite
	[34, 0, -0.14, 9.0, 0.0],     # 1789 crête + tremplin : le village apparaît
	[125, 0, 0.60, 9.5, 0.0],     # 1823 GRAND PLONGEON, au-dessus des toits
	[45, 0, -0.06, 9.0, 0.0],     # 1948
	[80, -85, 0.13, 8.5, 0.3],    # 1993 entrée du village
	[40, 0, 0.16, 7.5, 0.1],      # 2073 rue des Remparts
	[60, 60, 0.13, 7.5, 0.4],     # 2113
	[60, 0, 0.22, 7.5, 0.1],      # 2173
	[30, 0, -0.10, 8.0, 0.0],     # 2233 crête + tremplin
	[60, 0, 0.46, 8.0, 0.0],      # 2263 PLONGEON final
	[70, 0, 0.05, 8.0, 0.0],      # 2323 place Saint-Bernard
	[85, 0, 0.02, 9.0, 0.0],      # 2393 zone de freinage
]
const ALPINE_B := 420.0          # au-dessus : sommet dégagé
const PARK_A := 1281.0
const PARK_B := 1679.0
const VILLAGE_A := 1985.0
const VILLAGE_B := 2385.0

func _init() -> void:
	id = "tremblant"
	title = "TREMBLANT"
	place = "Tremblant"
	blurb = "Sommet venteux, snowpark et village coloré au bas des pentes"
	stars = 3
	notes = ["Trois lignes dans le snowpark", "Boîtes à glisser : style et turbo", "Rue étroite du village"]
	noise_seed = 1939
	dive = 0.45
	crowded = true
	berm = "snow"
	sections = SECTIONS
	finish_s = 2380.0
	kickers = [
		[292.0, 304.0, 2.2, -4.5, 4.5],
		[1016.0, 1029.0, 2.4, -4.2, 4.2],
		# snowpark : trois lignes, le gros saut est au centre
		[1339.0, 1352.0, 3.0, -2.6, 2.6], [1342.0, 1352.0, 1.7, 5.0, 9.0], [1342.0, 1352.0, 1.7, -9.0, -5.0],
		[1423.0, 1437.0, 3.2, -8.6, -3.2], [1426.0, 1437.0, 1.8, 3.6, 8.4],
		[1510.0, 1525.0, 3.6, -2.8, 2.8], [1514.0, 1525.0, 1.8, 5.4, 9.2],
		[1592.0, 1618.0, 0.75, -7.4, -4.8, "box"], [1598.0, 1624.0, 0.75, -1.3, 1.3, "box"], [1592.0, 1618.0, 0.75, 4.8, 7.4, "box"],
		[1302.0, 1324.0, 0.75, 5.2, 7.6, "box"],
		[1802.0, 1816.0, 2.8, -4.5, 4.5],
		[2246.0, 2258.0, 2.1, -4.0, 4.0],
	]
	ice = [
		[136.0, 160.0, 6.8, 6.8, 1.6],
		[216.0, 246.0, -7.8, -7.8, 1.6],
		[470.0, 500.0, 6.7, 6.7, 1.6],
		[1132.0, 1158.0, -6.2, -6.2, 1.6],
		[1644.0, 1668.0, -7.0, -7.0, 1.6],
		[1740.0, 1770.0, 7.0, 7.0, 1.6],
		[1954.0, 1978.0, 5.4, 5.4, 1.5],
		[2340.0, 2372.0, 3.8, 3.8, 1.5],
	]
	pickups = [
		["ball", 1366.0, 0.6, 8.0],
		["shield", 1773.0, 7.2, 1.0],
		["choco", 1611.0, 0.0, 1.0],
		["cone", 562.0, 6.7, 1.0],
	]
	obstacles = [[122.0, -7.4, "snowman"], [412.0, 6.4, "rock"], [566.0, -6.2, "fir"], [668.0, 5.6, "fir"], [1152.0, 7.0, "snowman"],
		[1970.0, -6.2, "snowman"], [2102.0, 5.2, "snowman"]]

func terrain(t: Track, _x: float, _z: float, i: int, dist: float, far: float) -> float:
	var low := smoothstep(1880.0, 2020.0, i)   # le village est au bord d'un lac gelé
	return lerpf(far, t.cy[i] - 5.0 - maxf(0.0, dist - 90.0) * 0.10, low)

func ground() -> Array:
	return [Color("c8d8ec"), Color("7d8590")]

func build(root: Node3D, t: Track) -> void:
	Tremblant.new(t, root).build()
