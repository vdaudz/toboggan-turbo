extends Node3D
## Photos de repérage de la piste, sans course. À lancer avec un affichage :
##   godot --resolution 960x540 --windowed res://tools/vues.tscn -- --out=dossier --at=20,300,900
## Chaque vue : s, ou s:d:hauteur:lacet°:site° pour une caméra libre (lacet 0 = vers l'aval).
## --piste=whistler : autre piste. --stats : affiche aussi le nombre de triangles et d'appels de dessin.

func _ready() -> void:
	var out := "."
	var at := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--at="):
			at = Array(a.trim_prefix("--at=").split(","))
	RenderingServer.render_loop_enabled = false
	var w := Node3D.new()
	add_child(w)
	var t := Track.new(Courses.make(maxi(0, Courses.from_args())))
	w.add_child(t)
	t.build_meshes()
	t.course.build(w, t)
	var cam := Camera3D.new()
	cam.far = 5000.0
	cam.near = Grounding.CAM_NEAR   # le SSAO en dépend
	add_child(cam)
	cam.current = true
	for v in at:
		var q: PackedFloat64Array = v.split_floats(":")
		var s := q[0]
		var d := q[1] if q.size() > 1 else 0.0
		var up := q[2] if q.size() > 2 else 3.2
		cam.fov = 78.0
		cam.global_position = t.point(s, clampf(d, -t.half_width(s), t.half_width(s)), up) + t.right(s) * (d - clampf(d, -t.half_width(s), t.half_width(s)))
		if q.size() > 3:
			cam.rotation = Vector3(deg_to_rad(q[4] if q.size() > 4 else 0.0), t.yaw_at(s) + deg_to_rad(q[3]), 0)
		else:
			cam.look_at(t.point(minf(s + 16.0, t.length - 2.0), d, 2.0))
		RenderingServer.render_loop_enabled = true
		for i in 2:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(out.path_join("vue_%s.jpg" % v.replace(":", "_")), 0.9)
		if "--stats" in OS.get_cmdline_user_args():
			print("%s : %d triangles, %d dessins" % [v, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		RenderingServer.render_loop_enabled = false
	get_tree().quit()
