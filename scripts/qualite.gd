class_name Qualite
extends Resource
## Profil graphique : ce que la carte dessine, jamais ce que la course calcule.
## Valeurs à modifier dans l'inspecteur : materials/qualite_*.tres. Spec : docs/specs/profils-graphiques.md.

const IDS := ["beau", "equilibre", "fluide"]
const DEFAULT := "equilibre"
const BLOCK := 90.0      # m : côté des bosquets, une fois les grands groupes découpés
const LONG := 300.0      # m : plus étendu, un groupe apparaît et disparaît d'un bloc, car sa distance se mesure en son centre

static var now: Qualite:   # outils, clips et tests : l'image de référence, sauf avis contraire de main.gd
	get:
		if now == null:
			now = load(path("beau"))
		return now

@export var title := "Beau"
## Finesse de l'image avant agrandissement. L'affichage (jauges, textes) reste toujours net.
@export_range(0.5, 1.0, 0.05) var scale := 1.0
## Bords lissés à une ou deux vues, puis à trois ou quatre.
@export_enum("non:0", "×2:1", "×4:2") var msaa := 2
@export_enum("non:0", "×2:1", "×4:2") var msaa_split := 1

@export_group("Ombres", "shadow_")
@export_enum("2048:2048", "4096:4096") var shadow_size := 4096
## Portée des ombres du soleil. 0 = celle de materials/ancrage.tres.
@export_range(0.0, 300.0, 5.0, "suffix:m") var shadow_distance := 0.0
## Deux cascades : ombres fines près du pilote. Une seule : moitié moins de décor à redessiner.
@export_range(1, 2) var shadow_cascades := 2
@export_range(0, 5) var shadow_softness := 4

@export_group("")
## Ombres de contact (SSAO). Ne fait que les couper : leur réglage est dans materials/ancrage.tres.
@export var contact := true
## Finesse du relief de la neige, au plus.
@export_range(1, 4) var octaves := 4
## Part de la distance à laquelle le décor disparaît ou se simplifie.
@export_range(0.3, 1.0, 0.05) var decor := 1.0
## Le miroir de Whistler se redessine une image sur...
@export_range(1, 4) var mirror_every := 1

static func path(id: String) -> String:
	return "res://materials/qualite_%s.tres" % id

## Profil du lancement : --qualite=, sinon « Beau » pour les clips, captures et simulations, sinon celui par défaut.
static func choice(args: PackedStringArray, headless := false) -> String:
	for a in args:
		if a.begins_with("--qualite="):
			var id := a.get_slice("=", 1)
			if id in IDS:
				return id
			push_warning("Profil inconnu : %s. Choix : %s" % [id, ", ".join(IDS)])
	return "beau" if for_tool(args, headless) else DEFAULT

## Clip, capture, simulation ou test : même image à chaque fois, sans les choix du joueur.
static func for_tool(args: PackedStringArray, headless := false) -> bool:
	return headless or Array(args).any(func(a): return a.get_slice("=", 0) in ["--auto", "--shots", "--from", "--sim", "--page"])

## Change de profil, même en pleine course.
static func use(q: Qualite, main: Node) -> void:
	now = q
	now.shadows()
	for i in main.sets:
		now.dress(main.sets[i].root)
	var boxes: Array = main.grid.get_children()
	for box in boxes:
		for vp in box.get_children():
			if vp is SubViewport:
				now.view(vp, boxes.size())

func shadows() -> void:
	RenderingServer.directional_shadow_atlas_set_size(shadow_size, ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/16_bits", true))
	RenderingServer.directional_soft_shadow_filter_set_quality(shadow_softness as RenderingServer.ShadowQuality)

## Une vue de course, sur `n` à l'écran.
func view(vp: SubViewport, n: int) -> void:
	vp.scaling_3d_scale = scale
	vp.msaa_3d = (msaa if n < 3 else msaa_split) as Viewport.MSAA

## Une piste construite : lumière, relief et distances du décor.
func dress(root: Node3D) -> void:
	var cfg := Grounding.settings()
	for we: WorldEnvironment in root.find_children("*", "WorldEnvironment", true, false):
		we.environment.ssao_enabled = cfg.ssao_enabled and contact
	for sun: DirectionalLight3D in root.find_children("*", "DirectionalLight3D", true, false):
		sun.directional_shadow_max_distance = minf(cfg.sun_distance, shadow_distance) if shadow_distance > 0.0 else cfg.sun_distance
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if shadow_cascades > 1 else DirectionalLight3D.SHADOW_ORTHOGONAL
	for g: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		if g.has_meta("piece"):
			continue
		var fine: float = g.get_meta("range_end") if g.has_meta("range_end") else g.visibility_range_end
		if g.visibility_range_end > 0.0 or g.visibility_range_begin > 0.0:
			if not g.has_meta("range_end"):   # distances voulues par le décor, à la première visite
				g.set_meta("range_end", g.visibility_range_end)
				g.set_meta("range_begin", g.visibility_range_begin)
			g.visibility_range_end = fine * decor
			g.visibility_range_begin = float(g.get_meta("range_begin")) * decor
			if g is MultiMeshInstance3D and fine > 0.0:
				_pieces(g, fine * decor)
		relief(g.material_override as ShaderMaterial)
		if g is MeshInstance3D and g.mesh:
			for i in g.mesh.get_surface_count():
				relief(g.mesh.surface_get_material(i) as ShaderMaterial)

func relief(m: ShaderMaterial) -> void:
	if m == null or m.get_shader_parameter("octaves") == null:
		return
	if not m.has_meta("octaves"):
		m.set_meta("octaves", m.get_shader_parameter("octaves"))
	m.set_shader_parameter("octaves", mini(m.get_meta("octaves"), octaves))

## Groupe d'arbres étalé sur toute la piste : dès que le décor est raccourci, on le remplace par des bosquets, chacun
## à sa propre distance. « Beau » garde le groupe entier, donc l'image d'aujourd'hui.
func _pieces(g: MultiMeshInstance3D, far: float) -> void:
	var box: Node3D = g.get_meta("pieces") if g.has_meta("pieces") else null
	if box == null and decor < 1.0 and g.has_meta("xfs"):
		box = _split(g)
	if box == null:
		return
	g.visible = decor >= 1.0
	box.visible = decor < 1.0
	for q: GeometryInstance3D in box.get_children():
		q.visibility_range_end = far

static func _split(g: MultiMeshInstance3D) -> Node3D:
	var xfs: Array = g.get_meta("xfs")
	var cols: Array = g.get_meta("cols")
	if xfs.is_empty():
		return null
	var area := AABB(xfs[0].origin, Vector3.ZERO)
	for x in xfs:
		area = area.expand(x.origin)
	if maxf(area.size.x, area.size.z) < LONG:
		return null
	var groups := {}
	for i in xfs.size():
		var key := Vector2i(floori(xfs[i].origin.x / BLOCK), floori(xfs[i].origin.z / BLOCK))
		if not groups.has(key):
			groups[key] = [[], []]
		groups[key][0].append(xfs[i])
		if not cols.is_empty():
			groups[key][1].append(cols[i])
	var box := Node3D.new()
	g.add_sibling(box)
	box.transform = g.transform
	for key in groups:
		var q := Decor._multi(box, g.multimesh.mesh, groups[key][0], groups[key][1])
		q.material_override = g.material_override
		q.cast_shadow = g.cast_shadow
		q.set_meta("piece", true)
	g.set_meta("pieces", box)
	return box
