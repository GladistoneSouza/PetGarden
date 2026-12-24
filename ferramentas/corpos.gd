extends SceneTree
# As criaturas em fundo liso. Acrescente 0 ao id para ver o filhote.
const Model = preload("res://scripts/pet_model.gd")
func _initialize(): call_deferred("run")
func run():
	var env = WorldEnvironment.new(); env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR; env.environment.background_color=Color("#cfe0e6")
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color=Color("#fff0e4"); env.environment.ambient_light_energy=0.46
	root.add_child(env)
	var sun=DirectionalLight3D.new(); sun.rotation_degrees=Vector3(-50,-28,0); sun.light_energy=.62; sun.light_color=Color("#fff3e0"); sun.shadow_enabled=true; sun.directional_shadow_max_distance=14; root.add_child(sun)
	var fill=DirectionalLight3D.new(); fill.rotation_degrees=Vector3(-20,130,0); fill.light_energy=.16; root.add_child(fill)
	var cam=Camera3D.new(); root.add_child(cam); cam.fov=24; cam.position=Vector3(0,3.4,17.5); cam.look_at(Vector3(0,.72,0))
	var list=[]
	var k=0
	for id in ["spore0","spore","ember0","ember","moss0","moss","frost0","frost"]:
		var m=Model.new(); root.add_child(m); m.build(id.trim_suffix("0"),0 if id.ends_with("0") else 1,1.0); m.scale=Vector3.ONE*m.stature(); m.position=Vector3((k-3.5)*2.5,0,0); k+=1; list.append(m)
	for pose in [[0.35,""],[1.5,""],[3.5,""],[-0.3,"pet"]]:
		for m in list:
			m.rotation.y=pose[0]
			if pose[1]!="": m.react(pose[1])
		for f in range(12): await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_environment("SAIDA")+"/p_%d.png"%int(pose[0]*10))
	quit()
