extends SceneTree
# Converte a saída do sculpt.py em malhas do Godot (models/*.res).
func _initialize() -> void:
	var dir = OS.get_cmdline_user_args()[0]
	var index = JSON.parse_string(FileAccess.get_file_as_string(dir+"/index.json"))
	for name in index:
		var f = FileAccess.open(dir+"/"+name+".bin",FileAccess.READ)
		var n = int(index[name].verts)
		var arrays = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = f.get_buffer(n*12).to_vector3_array()
		arrays[Mesh.ARRAY_NORMAL] = f.get_buffer(n*12).to_vector3_array()
		arrays[Mesh.ARRAY_COLOR] = f.get_buffer(n*16).to_color_array()
		arrays[Mesh.ARRAY_INDEX] = f.get_buffer(int(index[name].tris)*12).to_int32_array()
		var mesh = ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		var meta: Dictionary = index[name].meta
		for key in meta:
			mesh.set_meta(key,Vector3(meta[key][0],meta[key][1],meta[key][2]))
		var error = ResourceSaver.save(mesh,"res://models/"+name+".res",ResourceSaver.FLAG_COMPRESS)
		if error != OK:
			printerr("Falhou: ",name)
	quit()
