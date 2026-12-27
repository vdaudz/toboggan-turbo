extends Node3D
## Planche de contrôle des persos, même mise en page que la planche de concepts
## (3/4, profil, face), avec le dos vu en course et la figure en prime. À lancer avec un affichage :
##   godot --resolution 2000x1600 --windowed res://tools/planche.tscn -- --out=planche.png [--color=0..3] [--kind=N | --from=N] [--start | --tricks] [--yaw=180]

func _ready() -> void:
	var out := "planche.png"
	var color := -1
	var only := -1
	var first := 0
	var start := false
	var trick := false
	var yaw := -128.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--color="):
			color = int(a.get_slice("=", 1))
		elif a.begins_with("--kind="):
			only = int(a.get_slice("=", 1))
		elif a.begins_with("--from="):
			first = int(a.get_slice("=", 1))
		elif a == "--start":   # départs : une ligne par bolide, de l'attente à l'embarquement
			start = true
		elif a == "--tricks":   # figures : une ligne par bolide, image par image
			start = true
			trick = true
		elif a.begins_with("--yaw="):   # angle de vue des départs et figures : 180 = de face, 0 = de dos
			yaw = float(a.get_slice("=", 1))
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
	var kinds := range(first, first + 4) if only < 0 else [only]
	kinds = kinds.filter(func(k): return k < SledModels.NAMES.size())
	for row in kinds.size():
		var kind: int = kinds[row]
		var col: Color = Racer.COLORS[kind % 4 if kind != 3 else 2 if color < 0 else color]
		for view in 8 if start else 5:
			var cell := Vector2(win.x / (8.0 if start else 5.0), win.y / 4.0)
			var box := SubViewportContainer.new()
			box.position = Vector2(view * cell.x, row * cell.y)
			var vp := SubViewport.new()
			vp.size = Vector2i(cell)
			vp.own_world_3d = true
			vp.transparent_bg = true
			vp.msaa_3d = Viewport.MSAA_4X
			box.add_child(vp)
			ui.add_child(box)
			_stage(vp)
			var turn := Node3D.new()
			vp.add_child(turn)
			var m := SledModels.make(kind, col)
			turn.add_child(m)
			var sled := m.get_node("Sled") as Node3D
			turn.rotation.y = deg_to_rad(yaw) if start else [-PI * 0.71, -PI / 2.0, PI, -0.12, -PI * 0.71][view]
			var aim := Vector3(0, 0.78, 0)
			if trick:
				var t: float = [0.08, 0.16, 0.24, 0.32, 0.40, 0.50, 0.65, 0.85][view]
				_trick(m, kind, col, smoothstep(0.0, 1.0, minf(1.0, t / 0.2)), t)
				aim.y = 1.0
			elif start:
				var t: float = [0.0, 0.12, 0.35, 0.7, 1.1, 1.35, 1.6, 1.9][view]
				_rig(m, kind, col).show_pose(RiderRig.start_pose(kind, t, 1.0))
				sled.transform = RiderRig.start_sled(kind, t)
				if kind == 7:
					(sled.get_node("Mate") as Node3D).visible = false
					_rig(m, kind, col).show_pose(RiderRig.start_pose(kind, t, 1.4, true))
			elif view == 4:
				_trick(m, kind, col, 1.0, 0.3)
				aim.y = 1.0
			var cam := Camera3D.new()
			cam.fov = 24
			vp.add_child(cam)
			var from := Vector3(0, 1.9 if start else [1.9, 1.0, 1.1, 2.2, 1.7][view], 6.2)
			cam.look_at_from_position(from * Vector3(1, 1, 1.6 if start else (1.35 if view == 4 else 1.1)), aim)
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	for kind in kinds:
		var n := 0
		for mi in SledModels.make(kind, Color.RED).find_children("*", "MeshInstance3D", true, false):
			n += mi.mesh.surface_get_array_len(0) / 3
		print("%s : %d triangles" % [SledModels.NAMES[kind], n])
	get_tree().quit()

func _rig(m: Node3D, kind: int, col: Color) -> RiderRig:
	var rig := RiderRig.new()
	m.add_child(rig)
	rig.setup(kind, col)
	(m.get_node("Rider") as Node3D).visible = false
	return rig

func _trick(m: Node3D, kind: int, col: Color, w: float, t: float) -> void:
	var turn: float = SledModels.TURN[kind]
	var q := SledModels.trick(kind, w, t, t / turn if turn > 0.0 else 0.0)
	var sled := m.get_node("Sled") as Node3D
	m.transform = Transform3D(q.body, q.c - q.body * q.c)
	sled.transform = q.sled
	if kind == 5:
		(sled.get_node("Deck") as Node3D).transform = q.deck
	var rig := _rig(m, kind, col)
	rig.apply(w, t)
	rig.position.y = q.lift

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
