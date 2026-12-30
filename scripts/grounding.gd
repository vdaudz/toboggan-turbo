class_name Grounding
extends Resource
## Réglages de l'ancrage visuel, à modifier dans l'inspecteur : materials/ancrage.tres.
## Creux larges (bosses, virages relevés) : materials/piste.tres, groupe « creux ».

const PATH := "res://materials/ancrage.tres"
const CAM_NEAR := 0.15    # plan proche des caméras de course (Race.add_view)
const CAM_FOV := 72.0     # champ moyen en course, degrés

@export_group("SSAO", "ssao_")
@export var ssao_enabled := true
## Largeur de l'assombrissement au pied des tremplins, murets et rochers, en mètres.
## Au-delà de 0,5 m l'effet s'efface au lieu de s'étendre : c'est une limite du rendu Compatibility.
@export_range(0.05, 0.8, 0.01, "suffix:m") var ssao_radius := 0.4
@export_range(0.0, 8.0, 0.1) var ssao_intensity := 4.0

@export_group("Ombres du soleil", "sun_")
## Effet faible ici : c'est surtout le biais normal qui compte.
@export_range(0.0, 0.3, 0.005) var sun_bias := 0.06
## Décalage le long de la normale. Trop bas : stries sur la neige. Trop haut : l'ombre se décolle de l'objet.
@export_range(0.0, 6.0, 0.1) var sun_normal_bias := 4.0
@export_range(40.0, 300.0, 5.0, "suffix:m") var sun_distance := 110.0
## Part de la distance couverte par la cascade fine, près du joueur.
@export_range(0.05, 0.6, 0.01) var sun_split := 0.22

@export_group("Ombre de saut", "drop_")
## Hauteur au-dessus de la neige où l'atténuation atteint la fin de la courbe.
@export_range(2.0, 60.0, 0.5, "suffix:m") var drop_max_height := 24.0
## Force de l'ombre selon la hauteur : 0 = au sol, 1 = hauteur maximale. L'opacité et la netteté la suivent.
@export var drop_falloff: Curve
@export_range(0.0, 1.0, 0.01) var drop_opacity := 0.62
@export var drop_color := Color(0.07, 0.13, 0.27)
## Part floue du bord, au sol puis à force nulle. 1 = dégradé jusqu'au centre.
@export_range(0.0, 1.0, 0.01) var drop_soft_low := 0.35
@export_range(0.0, 1.0, 0.01) var drop_soft_high := 1.0
## Agrandissement de l'ombre à la hauteur maximale.
@export_range(1.0, 4.0, 0.05) var drop_grow := 1.7

@export_group("Repère de chute", "mark_")
@export var mark_enabled := true
## Le repère n'apparaît qu'au-dessus de cette hauteur : plus bas, l'ombre suffit.
@export_range(0.0, 30.0, 0.5, "suffix:m") var mark_min_height := 5.0
@export_range(0.0, 1.0, 0.01) var mark_opacity := 0.85
## Écart à l'écran entre le point de chute et chaque crochet, en part de la distance. Assez large pour dépasser du pilote.
@export_range(0.05, 0.4, 0.01) var mark_size := 0.22

static func settings() -> Grounding:
	return load(PATH)

## Force de l'ombre de saut, 0..1, à cette hauteur (m) au-dessus de la neige.
func strength(height: float) -> float:
	var u := clampf(height / drop_max_height, 0.0, 1.0)
	return clampf(drop_falloff.sample_baked(u) if drop_falloff else 1.0 - u, 0.0, 1.0)

func softness(height: float) -> float:
	return lerpf(drop_soft_high, drop_soft_low, strength(height))

func growth(height: float) -> float:
	return lerpf(1.0, drop_grow, clampf(height / drop_max_height, 0.0, 1.0))

## Le moteur attend un rayon qui dépend de la caméra ; on le donne en mètres.
func engine_radius() -> float:
	return ssao_radius / (CAM_NEAR * tan(deg_to_rad(CAM_FOV * 0.5)) * sqrt(16.0 / 9.0))

func light(env: Environment, sun: DirectionalLight3D) -> void:
	env.ssao_enabled = ssao_enabled
	env.ssao_radius = engine_radius()
	env.ssao_intensity = ssao_intensity
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = sun_distance
	sun.directional_shadow_split_1 = sun_split
	sun.shadow_bias = sun_bias
	sun.shadow_normal_bias = sun_normal_bias
