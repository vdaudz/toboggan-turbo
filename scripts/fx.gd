class_name Fx
extends RefCounted
## Effets naturels seulement : poudreuse et éclats de glace.

static var _puff_mesh: QuadMesh
static var _chip_mesh: ArrayMesh
static var _fade: Gradient

static func _puff() -> QuadMesh:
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

static func _chip() -> ArrayMesh:
	if _chip_mesh == null:
		var k := MeshKit.new(0.1)
		k.cyl(Vector3(0, -0.09, 0), Vector3(0.02, 0.10, 0), 0.07, 0.0, 3, Color("a8e6f7"))
		_chip_mesh = k.build()
		_chip_mesh.surface_set_material(0, MeshKit.material())
	return _chip_mesh

static func powder_trail() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.mesh = _puff()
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
	return p

static func ice_chips() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.mesh = _chip()
	p.amount = 18
	p.lifetime = 0.5
	p.local_coords = false
	p.position = Vector3(0, 0.1, 0.6)
	p.direction = Vector3(0, 1, 0.5)
	p.spread = 55
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 6.0
	p.gravity = Vector3(0, -16, 0)
	p.angular_velocity_max = 600
	p.angle_max = 360
	p.scale_amount_min = 0.4
	p.scale_amount_max = 0.95
	p.emitting = false
	return p

## Explosion ponctuelle ; se détruit seule.
static func burst(parent: Node, at: Vector3, puffs: int, chips: int, size := 1.0) -> void:
	for kind in 2:
		var amount: int = puffs if kind == 0 else chips
		if amount <= 0:
			continue
		var p := powder_trail() if kind == 0 else ice_chips()
		p.amount = amount
		p.one_shot = true
		p.explosiveness = 0.95
		p.lifetime = 0.9
		p.emission_box_extents = Vector3.ONE * 0.4 * size
		p.direction = Vector3.UP
		p.spread = 80
		p.initial_velocity_min = 2.0 * size
		p.initial_velocity_max = 6.0 * size
		if kind == 0:
			p.scale_amount_min = 0.8 * size
			p.scale_amount_max = 2.0 * size
		parent.add_child(p)
		p.global_position = at
		p.emitting = true
		p.finished.connect(p.queue_free)

static func snowfall() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.mesh = _puff()
	p.amount = 160
	p.lifetime = 2.2
	p.preprocess = 2.0
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(18, 8, 18)
	p.direction = Vector3(0.3, -1, 0)
	p.spread = 20
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 2.5
	p.gravity = Vector3.ZERO
	p.scale_amount_min = 0.06
	p.scale_amount_max = 0.14
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p
