extends SceneTree
# Corpos dormindo, em fundo liso.
const Model = preload("res://scripts/pet_model.gd")
func _initialize(): call_deferred("run")
func run():
	var env = WorldEnvironment.new(); env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR; env.environment.background_color=Color("#8fb0c4")
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color=Color("#fff0e4"); env.environment.ambient_light_energy=0.5
	root.add_child(env)
	var sun=DirectionalLight3D.new(); sun.rotation_degrees=Vector3(-50,-28,0); sun.light_energy=.6; root.add_child(sun)
	var cam=Camera3D.new(); root.add_child(cam); cam.fov=22; cam.position=Vector3(0,6,14); cam.look_at(Vector3(0,.5,0))
	var x=-5.0
	for id in ["spore","ember","moss","frost"]:
		for a in [0.5,2.2]:
			var m=Model.new(); root.add_child(m); m.build(id); m.sleeping=true; m.position=Vector3(x,0,0); m.rotation.y=a; x+=2.0
	for f in range(80): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("SAIDA")+"/sono.png"); quit()
