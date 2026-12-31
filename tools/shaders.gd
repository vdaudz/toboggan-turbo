extends Node3D
## Rend chaque shader de res://shaders une fois, pour que le moteur le compile vraiment. Lancé par check.sh :
## en --headless rien n'est compilé, et Godot sort avec 0 même quand un shader est cassé. C'est le journal qui parle.
## -- --temoin : rend à la place un shader cassé exprès, pour prouver que l'erreur se voit encore dans le journal.

const DIR := "res://shaders/"

func _ready() -> void:
	var cam := Camera3D.new()
	cam.position.z = 4.0
	add_child(cam)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	add_child(sun)
	var names := []
	if "--temoin" in OS.get_cmdline_user_args():
		var broken := Shader.new()
		broken.code = "shader_type spatial;\nvoid fragment() { ALBEDO = temoin_inconnu; }"
		_show(broken)
		names.append("témoin")
	else:
		for f in DirAccess.get_files_at(DIR):
			if f.ends_with(".gdshader"):
				_show(load(DIR + f))
				names.append(f.get_basename())
	for i in 3:
		await RenderingServer.frame_post_draw
	print("SHADERS RENDUS : %d (%s)" % [names.size(), ", ".join(names)])
	get_tree().quit()

## Pose le shader sur un support de son type, dans le champ de la caméra.
func _show(shader: Shader) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = shader
	match shader.get_mode():
		Shader.MODE_SPATIAL:
			var mi := MeshInstance3D.new()
			mi.mesh = BoxMesh.new()
			mi.material_override = mat
			add_child(mi)
		Shader.MODE_SKY:
			var we := WorldEnvironment.new()
			we.environment = Environment.new()
			we.environment.background_mode = Environment.BG_SKY
			we.environment.sky = Sky.new()
			we.environment.sky.sky_material = mat
			add_child(we)
		Shader.MODE_CANVAS_ITEM:
			var r := ColorRect.new()
			r.size = Vector2(64, 64)
			r.material = mat
			add_child(r)
		Shader.MODE_PARTICLES:
			var p := GPUParticles3D.new()
			p.process_material = mat
			p.draw_pass_1 = QuadMesh.new()
			add_child(p)
		_:
			push_error("type de shader inconnu : " + shader.resource_path)
