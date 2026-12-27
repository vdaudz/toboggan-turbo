class_name CourseQuebec
extends Course
## Piste « Vieux-Québec & Le Carnaval » : tracé et réglages. Le décor est dans quebec.gd.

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
const LANES := Track.LANES
const LANE_W := Track.LANE_W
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
const RAMP_W := Track.RAMP_W

## Tremplins : [s0, s1, hauteur, d0, d1]
## [s0, s1, hauteur de la lèvre, d0, d1] : posés au sommet, visibles de loin contre le ciel.
const KICKERS := [
	[254.0, 266.0, 2.0, -4.0, 4.0],    # plongeon 2, face à la porte
	[622.0, 634.0, 2.0, -4.0, 4.0],    # plongeon 3
	[1540.0, 1553.0, 2.2, -4.0, 4.0],  # plongeon 4
	[1810.0, 1824.0, 2.8, -4.5, 4.5],  # chute Montmorency : le plus gros
	[2238.0, 2250.0, 2.0, -4.0, 4.0],  # plongeon final
]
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

func _init() -> void:
	id = "quebec"
	title = "VIEUX-QUÉBEC"
	place = "Vieux-Québec"
	blurb = "Murs, glissade de la Terrasse, Petit-Champlain et chute Montmorency"
	stars = 2
	notes = ["Château, remparts et carnaval", "Tunnel et rampe secrète", "Chute Montmorency"]
	sections = SECTIONS
	finish_s = FINISH_S
	kickers = KICKERS
	ice = ICE
	pickups = PICKUPS
	for m in SNOWMEN:
		obstacles.append([m[0], m[1], "snowman"])
	slide_a = SLIDE_A
	slide_b = SLIDE_B
	lane_a = LANE_A
	lane_b = LANE_B
	ramp_a = RAMP_A
	ramp_b = RAMP_B
	noise_seed = 1608

func wood(t: Track, s: float, d: float) -> bool:
	return super(t, s, d) or (s > SLIDE_A - 24.0 and s < LANE_A - 3.0) or (s > RAMP_A and s < RAMP_A + 38.0 and d > t.half_width(s) + 0.02)

## Cap Diamant : à gauche de la glissade et de la promenade, la falaise tombe vers le fleuve.
func terrain(t: Track, x: float, z: float, i: int, dist: float, far: float) -> float:
	var cape := smoothstep(850.0, 960.0, i) * (1.0 - smoothstep(1330.0, 1430.0, i))
	if cape > 0.0 and (x - t.cx[i]) * cos(t.yaw[i]) - (z - t.cz[i]) * sin(t.yaw[i]) < 0.0:
		far = lerpf(far, minf(far, t.cy[i] - 5.0 - maxf(0.0, dist - 30.0) * 1.1), cape)
	return far

func build(root: Node3D, t: Track) -> void:
	Quebec.new(t, root).build()
