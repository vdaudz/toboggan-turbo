extends Node3D
## Planche de contrôle des persos, même mise en page que la planche de concepts
## (3/4, profil, face), avec le dos vu en course et la figure en prime. À lancer avec un affichage :
##   godot --resolution 2000x1600 --windowed res://tools/planche.tscn -- --out=planche.png [--color=0..3] [--kind=0..3]

func _ready() -> void:
	var out := "planche.png"
	var color := -1
	var only := -1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--color="):
			color = int(a)
		elif a.begins_with("--kind="):
			only = int(a)
	var bg := CanvasLayer.new()
	bg.layer = -1
	add_child(bg)
	var fill := ColorRect.new()
	fill.color = Color("f1f1ec")
	fill.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.add_child(fill)
	var ui := CanvasLayer.new()
	add_child(ui)
	var win := get_viewport().get_visible_rect().size
	var kinds := range(4) if only < 0 else [only]
	for row in kinds.size():
		var kind: int = kinds[row]
		var col: Color = Racer.COLORS[[0, 1, 2, 2][kind] if color < 0 else color]
		for view in 5:
			var cell := Vector2(win.x / 5.0, win.y / kinds.size())
			var box := SubViewportContainer.new()
			box.position = Vector2(view * cell.x, row * cell.y)
			var vp := SubViewport.new()
			vp.size = Vector2i(cell)
			vp.own_world_3d = true
			vp.transparent_bg = true
			vp.msaa_3d = Viewport.MSAA_8X
			box.add_child(vp)
			ui.add_child(box)
			_stage(vp)
			var m := SledModels.make(kind, col)
			vp.add_child(m)
			m.rotation.y = [-PI * 0.71, -PI / 2.0, PI, -0.12, -PI * 0.71][view]
			var aim := Vector3(0, 0.78, 0)
			if view == 4:
				var rig := RiderRig.new()
				m.add_child(rig)
				rig.setup(kind, col)
				rig.apply(1.0, 0.3)
				(m.get_node("Rider") as Node3D).visible = false
				aim.y = 1.0
			var cam := Camera3D.new()
			cam.fov = 24
			vp.add_child(cam)
			var from := Vector3(0, [1.9, 1.0, 1.1, 2.2, 1.7][view], 6.2)
			cam.look_at_from_position(from * Vector3(1, 1, 1.25 if view == 4 else 1.0), aim)
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	for kind in 4:
		var n := 0
		for mi in SledModels.make(kind, Color.RED).find_children("*", "MeshInstance3D", true, false):
			n += mi.mesh.surface_get_array_len(0) / 3
		print("%s : %d triangles" % [SledModels.NAMES[kind], n])
	get_tree().quit()

func _stage(vp: SubViewport) -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("b9d0ea")
	env.environment.ambient_light_energy = 0.75
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 35, 0)
	sun.light_energy = 0.95
	vp.add_child(sun)
