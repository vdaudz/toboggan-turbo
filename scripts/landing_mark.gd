class_name LandingMark
extends Node3D
## Repère du point de chute pendant un grand vol : un anneau sur la neige entre deux crochets qui se referment.
## L'ombre à la verticale sort de l'écran dès 7 m de haut ; ce point-là reste devant le joueur.
## Visible seulement dans la vue de son pilote. Réglages : materials/ancrage.tres, groupe « Repère de chute ».

const LAYER := 11         # calque du premier pilote ; un calque par pilote (voir Race.add_view)
const JUMP := 6.0         # m : si le calcul change plus que ça d'une image à l'autre, le repère s'efface
const NEAR := 0.22        # s avant la réception : l'ombre prend le relais

static var _quad: QuadMesh
var cfg: Grounding
var spot := Vector3.ZERO  # point de chute affiché
var shown := 0.0          # 0..1
var _ring: DropShadowProjector
var _sight := MeshInstance3D.new()
var _mat := ShaderMaterial.new()

func _init(index: int, col: Color, settings: Grounding = null) -> void:
	cfg = settings if settings else Grounding.settings()
	top_level = true
	_ring = DropShadowProjector.new(cfg)
	_ring._mat.set_shader_parameter("color", col.darkened(0.25))
	_ring._mat.set_shader_parameter("hole", 0.7)
	_ring._mat.set_shader_parameter("soft", 0.12)
	if _quad == null:
		_quad = QuadMesh.new()
		_quad.size = Vector2(2, 2)
	_sight.mesh = _quad
	_sight.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat.shader = load("res://shaders/landing_mark.gdshader")
	_mat.set_shader_parameter("color", col.lightened(0.25))
	_sight.material_override = _mat
	for n: MeshInstance3D in [_ring, _sight]:
		n.layers = 1 << (LAYER + index - 1)
		add_child(n)
	visible = false

## at : pilote ; to : point de chute calculé ; left : secondes avant la réception ; tall : hauteur au-dessus de la neige.
func aim(at: Vector3, to: Vector3, up: Vector3, ahead: Vector3, left: float, tall: float, dt: float) -> void:
	var on := cfg.mark_enabled and left > NEAR and (tall > cfg.mark_min_height or shown > 0.0)
	if on and shown > 0.0 and spot.distance_to(to) > JUMP:
		shown = 0.0   # mieux vaut rien qu'un point faux
	spot = to if shown <= 0.0 else spot.lerp(to, 1.0 - exp(-12.0 * dt))
	shown = move_toward(shown, 1.0 if on else 0.0, dt / 0.15)
	visible = shown > 0.0
	if not visible:
		return
	var far := at.distance_to(spot) + 6.0   # la caméra suit à 6 m
	var k := maxf(1.6, far * cfg.mark_size * lerpf(0.55, 1.0, clampf(left / 0.8, 0.0, 1.0)))
	_ring._mat.set_shader_parameter("opacity", cfg.mark_opacity * shown)
	_mat.set_shader_parameter("opacity", cfg.mark_opacity * shown)
	_ring.lay(spot, up, ahead, Vector2(maxf(2.4, k * 0.7), maxf(3.4, k * 1.6)), maxf(1.2, k * 0.6))
	_sight.global_transform = Transform3D(Basis().scaled(Vector3.ONE * k), spot + Vector3.UP * (0.2 + k * 0.3))

func clear() -> void:
	shown = 0.0
	visible = false
