class_name Course
extends RefCounted
## Données d'une piste : tracé, bonus, obstacles, règles spéciales, décor.
## Chaque piste est une sous-classe (course_*.gd) ; la liste est dans courses.gd.

const NONE := -1000.0        # zone absente de cette piste

var id := ""
var title := ""              # grand titre, écran de choix
var place := ""              # nom court, tableau des scores
var blurb := ""              # une ligne de description
var dive := 1.0             # poids des écarts de plongée entre traîneaux (moins sur une piste très pentue)
var soft := 1.0             # poids des écarts entre traîneaux dans la poudreuse (moins là où elle est partout)
## Part de la vitesse gardée dans la poudreuse, par bolide (ordre de SledModels.NAMES). Vide = réglage commun.
var floats := []
var crowded := false        # beaucoup d'obstacles : les CPU cherchent le meilleur passage
var notes := []           # points forts, pour l'écran de choix
var stars := 1               # difficulté affichée, 1 à 5

## [longueur m, virage en degrés (+ = gauche), pente, demi-largeur, frein 0..1]
var sections := []
var start_s := 12.0
var finish_s := 0.0
## [s0, s1, hauteur de la lèvre, d0, d1, genre] ; genre (facultatif) :
## "kick" tremplin, "cliff" saut de neige et de roc,
## "box" module sur lequel on glisse, "drop" falaise naturelle : le sol se dérobe
## d'un coup au bord d'une barre rocheuse, sans rampe pour y monter.
var kickers := []
## [s0, s1, d au début, d à la fin, demi-largeur]
var ice := []
## [bonus, s, d, hauteur au-dessus de la piste] : un seul exemplaire de chaque
var pickups := []
## [s, d, genre] : voir Race.OBSTACLES
var obstacles := []

# zones facultatives
var slide_a := NONE          # glissade : le traîneau reste collé à la neige
var slide_b := NONE
var lane_a := NONE           # quatre couloirs fermés
var lane_b := NONE
var ramp_a := NONE           # raccourci surélevé à droite
var ramp_b := NONE
var push_a := NONE           # faux plat : l'élan s'épuise, chacun repart en poussant
var push_b := NONE

var bank_h := 11.0           # hauteur des parois de virage (style luge olympique)
var berm := "ice"            # bords : "ice" muret de glace bleue, "snow" bourrelet de neige
var noise_seed := 1
var wild_b := 0.0            # hors-piste jusqu'ici : ni bourrelet ni trace damée, relief naturel
var trails := false          # les traîneaux creusent leur trace dans la poudreuse
## Avalanche : {speed m/s, gap distance maximale derrière le dernier, delay s, surge m/s de plus
## quand une vague charge}. Vide = aucune.
var avalanche := {}

## Surfaces en bois (plateforme de départ).
func wood(_t: Track, s: float, _d: float) -> bool:
	return s < 30.0

## Poudreuse 0..1 : `edge` est la bande laissée près des bords.
func powder(_t: Track, _s: float, _d: float, edge: float) -> float:
	return edge

## Ligne idéale hors des virages relevés (trace damée), pour les CPU.
func line(_s: float) -> float:
	return 0.0

## Relief naturel ajouté à la piste : bosses, creux, arêtes.
func relief(_t: Track, _s: float, _d: float) -> float:
	return 0.0

## Altitude du terrain au loin ; `i` = point de piste le plus proche, à `dist` mètres.
func terrain(_t: Track, _x: float, _z: float, _i: int, _dist: float, far: float) -> float:
	return far

## Largeur en mots, pour l'écran de choix.
func size_note() -> String:
	var lo := 99.0
	var hi := 0.0
	for q in sections:
		lo = minf(lo, q[3])
		hi = maxf(hi, q[3])
	return "%d à %d m" % [roundi(lo * 2.0), roundi(hi * 2.0)]

## Couleurs du terrain : [neige, roche]
func ground() -> Array:
	return [Color("eaf3fa"), Color("7d8590")]

func build(_root: Node3D, _t: Track) -> void:
	pass
