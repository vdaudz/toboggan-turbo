class_name SnowSettings
extends Resource
## Réglages de la neige qui vole, à modifier dans l'inspecteur : materials/particules.tres.
## Les effectifs (`*_amount`) sont réservés avant la course : leur somme est le plafond, voir SnowFx.ceiling().

const PATH := "res://materials/particules.tres"

@export_group("Vent", "wind_")
## Flocons au total, partagés entre les vues.
@export_range(0, 1200, 4) var wind_amount := 416
@export_range(0.01, 0.1, 0.001, "suffix:m") var wind_flake := 0.035
@export_range(0.0, 1.0, 0.01) var wind_opacity := 0.8
## Vitesse de la caméra où les flocons commencent à s'étirer, puis où la traînée est la plus longue.
@export_range(0.0, 40.0, 0.5, "suffix:m/s") var wind_from := 12.0
@export_range(20.0, 100.0, 1.0, "suffix:m/s") var wind_full := 62.0
@export_range(0.0, 4.0, 0.05, "suffix:m") var wind_streak := 1.1

@export_group("Gerbes", "spray_")
## Par côté et par traîneau (huit gerbes).
@export_range(4, 120, 1) var spray_amount := 48
@export_range(0.0, 20.0, 0.5, "suffix:m/s") var spray_from := 6.0
@export_range(20.0, 100.0, 1.0, "suffix:m/s") var spray_full := 55.0
## Part du débit gardée en ligne droite, puis ajoutée par la poudreuse ou un élan.
@export_range(0.0, 1.0, 0.01) var spray_idle := 0.22
@export_range(0.0, 1.0, 0.01) var spray_deep := 0.35
@export_range(0.05, 2.0, 0.05, "suffix:m") var spray_small := 0.4
@export_range(0.05, 4.0, 0.05, "suffix:m") var spray_large := 1.1
## Vitesse du jet : vers l'extérieur du virage, et vers le haut.
@export_range(0.0, 20.0, 0.5, "suffix:m/s") var spray_side := 9.0
@export_range(0.0, 10.0, 0.25, "suffix:m/s") var spray_up := 3.0
## Part de la vitesse du traîneau gardée par la neige soulevée : plus haut, la gerbe l'accompagne plus longtemps.
@export_range(0.0, 0.9, 0.01) var spray_follow := 0.8

@export_group("Glace", "ice_")
## Nuage de poudreuse soulevé sur la glace, par traîneau.
@export_range(4, 120, 1) var ice_amount := 36
@export_range(0.05, 4.0, 0.05, "suffix:m") var ice_size := 1.3
## Force du nuage en entrant sur la plaque (0 = aucun, 1 = comme la plus grosse réception).
@export_range(0.0, 1.0, 0.01) var ice_entry := 0.6
@export var ice_tint := Color(0.86, 0.95, 1.0)

@export_group("Impacts", "burst_")
## Nuages de poudreuse prêts à partir, et grains de chacun.
@export_range(1, 16, 1) var burst_slots := 8
@export_range(4, 80, 1) var burst_amount := 36
@export_range(1, 16, 1) var burst_chip_slots := 6
@export_range(4, 40, 1) var burst_chip_amount := 16
## Réception : temps en l'air et choc qui donnent chacun la moitié de la force maximale.
@export_range(0.5, 3.0, 0.05, "suffix:s") var burst_air := 1.5
@export_range(10.0, 100.0, 1.0, "suffix:m/s") var burst_shock := 55.0
@export_range(0.1, 3.0, 0.05, "suffix:m") var burst_small := 0.6
@export_range(0.1, 5.0, 0.05, "suffix:m") var burst_large := 1.6
@export_range(0.0, 20.0, 0.5, "suffix:m/s") var burst_ring := 11.0
@export_range(0.0, 0.95, 0.01) var burst_follow := 0.92
## Figure réussie : le nuage de la réception grossit d'autant.
@export_range(1.0, 3.0, 0.05) var burst_trick := 1.5

static func settings() -> SnowSettings:
	return load(PATH)

## Demi-longueur de la traînée d'un flocon, m, à cette vitesse de caméra.
func streak(speed: float) -> float:
	return wind_streak * smoothstep(wind_from, wind_full, speed)

func _pace(speed: float) -> float:
	return smoothstep(spray_from, spray_full, speed)

## Débit d'une gerbe, 0..1. lean : inclinaison, -1..1 (+ = virage à droite) ; side : côté de la gerbe (-1 gauche, 1 droite) ;
## deep : 0..1, poudreuse ou élan. En virage, presque toute la neige part du côté extérieur.
func spray_rate(speed: float, lean: float, side: float, deep: float) -> float:
	if speed <= spray_from:
		return 0.0
	var out := clampf(-lean * side, -1.0, 1.0)   # 1 = côté extérieur, à fond
	var share := spray_idle + (1.0 - spray_idle) * out if out > 0.0 else spray_idle * (1.0 + out)
	share = minf(1.0, share + spray_deep * deep * (1.0 if out > -0.2 else 0.4))
	return share * lerpf(0.3, 1.0, _pace(speed))

func spray_size(speed: float, lean: float, deep: float) -> float:
	return lerpf(spray_small, spray_large, clampf(absf(lean) * 0.8 + deep * 0.45, 0.0, 1.0) * lerpf(0.35, 1.0, _pace(speed)))

## Vitesse propre du jet dans le repère du traîneau (x = droite, y = haut), m/s. Plus il penche, plus le jet se couche.
func spray_jet(speed: float, lean: float, side: float) -> Vector3:
	var k := lerpf(0.35, 1.0, _pace(speed))
	var out := maxf(0.0, -lean * side)
	return Vector3(side * (0.06 + 0.94 * out) * spray_side, (0.45 + 0.55 * out) * spray_up, 0.0) * k

## Force d'une réception, 0..1 : moitié temps en l'air, moitié vitesse d'impact.
func landing(air: float, shock: float) -> float:
	return 0.5 * clampf(air / burst_air, 0.0, 1.0) + 0.5 * clampf(shock / burst_shock, 0.0, 1.0)
