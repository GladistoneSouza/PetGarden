extends SceneTree
# A Pandora ao lado das quatro, no tamanho em que cada uma aparece no jogo e na mesma luz.
# Serve para ver se ela parece do mesmo universo.   ferramentas/ver.sh turma.gd 1920 900
# Sai também a silhueta (saida/turma_silhueta.png): dá para saber quem é quem sem cor?
const Model = preload("res://scripts/pet_model.gd")
const Pandora = preload("res://scripts/pandora.gd")
const World = preload("res://scripts/world.gd")
func _initialize(): call_deferred("run")
func run():
	var env = WorldEnvironment.new(); env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR; env.environment.background_color=Color("#9fb3b6")
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color=Color("#fff0e4"); env.environment.ambient_light_energy=0.43
	root.add_child(env)
	var sun=DirectionalLight3D.new(); sun.rotation_degrees=Vector3(-50,-28,0); sun.light_energy=.52; sun.light_color=Color("#fff3e0"); sun.shadow_enabled=true; sun.directional_shadow_max_distance=22; root.add_child(sun)
	var fill=DirectionalLight3D.new(); fill.rotation_degrees=Vector3(-20,130,0); fill.light_energy=.16; root.add_child(fill)
	var floor_of=MeshInstance3D.new(); floor_of.mesh=PlaneMesh.new(); floor_of.mesh.size=Vector2(40,40); floor_of.material_override=StandardMaterial3D.new(); floor_of.material_override.albedo_color=Color("#8fa6a8"); root.add_child(floor_of)
	var cam=Camera3D.new(); root.add_child(cam); cam.fov=22; cam.position=Vector3(0,3.0,16.5); cam.look_at(Vector3(0,.80,0))
	var all=[]
	var k=0
	for id in ["spore","ember","pandora","moss","frost"]:
		var m=(Pandora if id=="pandora" else Model).new(); root.add_child(m); m.build(id,1,1.0)
		m.scale=Vector3.ONE*m.stature()*(1.0 if id=="pandora" else World.TRAITS[id].scale)
		m.position=Vector3((k-2)*2.15,0,0); m.rotation.y=.45; k+=1; all.append(m)
		if id=="pandora": m.tilt=.18; m.tilt_goal=.18
	for f in range(40): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("SAIDA")+"/turma.png")
	var black=StandardMaterial3D.new(); black.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED; black.albedo_color=Color("#1d2526")
	floor_of.hide()
	cam.position.z=21.0; cam.look_at(Vector3(0,.80,0))
	for i in all.size():
		var m=all[i]
		m.rotation.y=1.25; m.position.x=(i-2)*2.95
		if m.tail_fire: m.tail_fire.hide()   # a chama é um retângulo com desenho; de preto, só o retângulo aparece
		for n in m.find_children("*","MeshInstance3D",true,false): n.material_override=black
		m.set_process(false)
	for f in range(3): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("SAIDA")+"/turma_silhueta.png")
	quit()
