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
		if index[name].has("joints"):
			rig(mesh,arrays,f,n,index[name].joints)
		else:
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		var meta: Dictionary = index[name].meta
		for key in meta:
			mesh.set_meta(key,Vector3(meta[key][0],meta[key][1],meta[key][2]))
		var error = ResourceSaver.save(mesh,"res://models/"+name+".res",ResourceSaver.FLAG_COMPRESS)
		if error != OK:
			printerr("Falhou: ",name)
	quit()

# Peça com ossos: além dos pesos, guarda posição e normal de repouso, para o pelo não
# escorregar na pele quando ela se mexe, e a tangente que o relevo usa.
func rig(mesh: ArrayMesh, arrays: Array, f: FileAccess, n: int, joints: Dictionary) -> void:
	arrays[Mesh.ARRAY_BONES] = f.get_buffer(n*16).to_int32_array()
	arrays[Mesh.ARRAY_WEIGHTS] = f.get_buffer(n*16).to_float32_array()
	var still = PackedFloat32Array()
	var side = PackedFloat32Array()
	var facing = PackedFloat32Array()
	for i in range(n):
		var v: Vector3 = arrays[Mesh.ARRAY_VERTEX][i]
		var out: Vector3 = arrays[Mesh.ARRAY_NORMAL][i]
		var t = (Vector3(0,0,-1)*absf(out.x)+Vector3(1,0,0)*(absf(out.y)+absf(out.z)))
		t = (t-out*out.dot(t)).normalized()
		var b = Vector3(0,1,0)*(absf(out.x)+absf(out.z))+Vector3(0,0,-1)*absf(out.y)
		still.append_array([v.x,v.y,v.z])
		facing.append_array([out.x,out.y,out.z])
		side.append_array([t.x,t.y,t.z,1.0 if out.cross(t).dot(b)>=0.0 else -1.0])
	arrays[Mesh.ARRAY_TANGENT] = side
	arrays[Mesh.ARRAY_CUSTOM0] = still
	arrays[Mesh.ARRAY_CUSTOM1] = facing
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},(Mesh.ARRAY_CUSTOM_RGB_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)|(Mesh.ARRAY_CUSTOM_RGB_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	mesh.set_meta("bones",joints.keys())
	mesh.set_meta("joints",joints.values().map(func(p): return Vector3(p[0],p[1],p[2])))
