class_name DropShadowProjector
extends MeshInstance3D
## Ombre peinte à la verticale d'une entité. Indépendante du soleil, du pilote et de la piste :
## à chaque image, on lui donne la position de l'entité, la hauteur du sol dessous et sa normale.
## Réglages : materials/ancrage.tres, groupe « Ombre de saut ».

const THICK := 0.7        # épaisseur de neige touchée, m
static var _box: BoxMesh

var cfg: Grounding
var size := Vector2(1.7, 2.7)   # largeur, longueur au sol, m
var height := 0.0               # dernière hauteur au-dessus de la neige, m
var _drawn := -1.0              # hauteur des derniers réglages envoyés
var _print := Vector2.ONE       # taille de l'ellipse à cette hauteur, m
var _mat := ShaderMaterial.new()

func _init(settings: Grounding = null, footprint := Vector2(1.7, 2.7)) -> void:
	cfg = settings if settings else Grounding.settings()
	size = footprint
	top_level = true
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	if _box == null:
		_box = BoxMesh.new()
	mesh = _box
	_mat.shader = load("res://shaders/drop_shadow.gdshader")
	_mat.set_shader_parameter("color", cfg.drop_color)
	material_override = _mat

func project(at: Vector3, floor_y: float, up: Vector3, ahead: Vector3) -> void:
	height = maxf(0.0, at.y - floor_y)
	if absf(height - _drawn) > 0.005:   # au sol, rien ne change d'une image à l'autre
		_drawn = height
		_print = size * cfg.growth(height)
		_mat.set_shader_parameter("opacity", cfg.drop_opacity * cfg.strength(height))
		_mat.set_shader_parameter("soft", cfg.softness(height))
	lay(Vector3(at.x, floor_y, at.z), up, ahead, _print, THICK)

## Pose la boîte à plat sur le sol.
func lay(at: Vector3, up: Vector3, ahead: Vector3, footprint: Vector2, thick: float) -> void:
	var r := ahead.cross(up).normalized()
	global_transform = Transform3D(Basis(r * footprint.x, up * thick, r.cross(up) * footprint.y), at)

func opacity() -> float:
	return _mat.get_shader_parameter("opacity")

func soft() -> float:
	return _mat.get_shader_parameter("soft")
