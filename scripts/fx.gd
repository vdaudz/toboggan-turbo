class_name Fx
extends RefCounted
## Effets naturels seulement : formes de la poudreuse et des éclats de glace, panaches du décor et de l'avalanche.
## La neige soulevée par les pilotes et le vent : snow_fx.gd.

static var _puff_mesh: QuadMesh
static var _chip_mesh: ArrayMesh
static var _fade: Gradient
static var _cloud: ImageTexture
static var _plumes := 0   # panaches déjà créés

static func puff_mesh() -> QuadMesh:
	if _puff_mesh == null:
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(1, 1, 1, 0.85), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
		g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(0.5, 0.0)
		t.width = 64
		t.height = 64
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.billboard_keep_scale = true
		m.vertex_color_use_as_albedo = true
		m.albedo_texture = t
		m.albedo_color = Color(0.97, 0.985, 1.0)
		_puff_mesh = QuadMesh.new()
		_puff_mesh.material = m
		_fade = Gradient.new()
		_fade.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.75), Color(0.93, 0.96, 1, 0)])
		_fade.offsets = PackedFloat32Array([0.0, 0.12, 1.0])
	return _puff_mesh

static func chip_mesh() -> ArrayMesh:
	if _chip_mesh == null:
		var k := MeshKit.new(0.1)
		k.cyl(Vector3(0, -0.09, 0), Vector3(0.02, 0.10, 0), 0.07, 0.0, 3, Color("a8e6f7"))
		_chip_mesh = k.build()
		_chip_mesh.surface_set_material(0, MeshKit.material())
	return _chip_mesh

static func powder_trail() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.mesh = puff_mesh()
	p.amount = 46
	p.lifetime = 0.75
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.45, 0.05, 0.3)
	p.position = Vector3(0, 0.1, 0.8)
	p.direction = Vector3(0, 1, 0.6)
	p.spread = 50
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 3.0
	p.gravity = Vector3(0, -2.5, 0)
	p.color_ramp = _fade
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = false
	_plumes += 1
	p.use_fixed_seed = true   # sinon deux tournages du même clip diffèrent (tools/clips.py)
	p.seed = _plumes
	return p

## Volute de poudreuse : une bouffée au bord irrégulier, pour que les grains se fondent en nuage.
static func cloud_texture() -> ImageTexture:
	if _cloud == null:
		var n := FastNoiseLite.new()
		n.seed = 4
		n.frequency = 0.045
		n.fractal_octaves = 3
		var im := Image.create(96, 96, true, Image.FORMAT_RGBA8)
		for y in 96:
			for x in 96:
				var p := Vector2(x - 47.5, y - 47.5) / 48.0
				var r := p.length() + n.get_noise_2d(x, y) * 0.38
				var a := smoothstep(0.92, 0.15, r) * smoothstep(1.0, 0.85, p.length())
				var lit := lerpf(0.90, 1.0, clampf(0.5 - p.y * 0.6 + n.get_noise_2d(x + 50, y) * 0.6, 0.0, 1.0))
				im.set_pixel(x, y, Color(lit * 0.98, lit * 0.99, 1.0, a))
		im.generate_mipmaps()
		_cloud = ImageTexture.create_from_image(im)
	return _cloud
