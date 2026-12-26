extends SceneTree
# A Pandora em fundo liso, de vários lados. Luz de corpos.gd, mais fraca: ela é branca.
#   ferramentas/ver.sh pandora.gd 1600 900      corpo inteiro, quatro lados (saida/pandora_corpo.png)
#                                               e o rosto de perto (saida/pandora_rosto.png)
const Pandora = preload("res://scripts/pandora.gd")
func _initialize(): call_deferred("run")
func run():
	var env = WorldEnvironment.new(); env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR; env.environment.background_color=Color("#8fa3a8")
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color=Color("#ffffff"); env.environment.ambient_light_energy=0.32
	root.add_child(env)
	var sun=DirectionalLight3D.new(); sun.rotation_degrees=Vector3(-50,-28,0); sun.light_energy=.32; sun.light_color=Color("#ffffff"); sun.shadow_enabled=true; sun.directional_shadow_max_distance=14; root.add_child(sun)
	var fill=DirectionalLight3D.new(); fill.rotation_degrees=Vector3(-20,130,0); fill.light_energy=.16; root.add_child(fill)
	var cam=Camera3D.new(); root.add_child(cam); cam.fov=16
	var dogs=[]
	for k in range(4):
		var m=Pandora.new(); root.add_child(m); m.build(); m.position=Vector3((k-1.5)*1.75,0,0); dogs.append(m)
	# CINZA=1: a mesma malha em cinza neutro, sem pintura, olho nem boca, para julgar só a escultura
	if OS.has_environment("CINZA"):
		var clay=StandardMaterial3D.new(); clay.albedo_color=Color("#8c8c8c"); clay.roughness=1.0
		for m in dogs:
			m.bones.get_child(0).material_override=clay; m.eyes[0].get_parent().hide(); m.eyes[1].get_parent().hide()
			for part in m.head.get_children(): if part is MeshInstance3D: part.hide()
	# corpo: de frente, de lado, de costas e três quartos, com luz neutra e a câmera na altura dela
	for shot in [["corpo",[0.0,PI/2,PI,0.65],[-1.0,-1.0,-1.0,.8],[0,0,0,0],Vector3(0,.70,11.6),Vector3(0,.70,0),1.0],["rosto",[1.45,0.0,0.6,-0.5],[.9,.9,.9,.9],[0,0,.25,0],Vector3(0,1.35,6.2),Vector3(0,1.0,.3),.74]]:
		for k in range(4):
			dogs[k].rotation.y=shot[1][k]; dogs[k].tail_up=shot[2][k]; dogs[k].tilt_goal=shot[3][k]; dogs[k].position.x=(k-1.5)*shot[6]
			if shot[0]=="corpo": dogs[k].position.x=[-1.98,-.78,.50,1.66][k]
			else: dogs[k].position.z=0.0; dogs[k].position-=Vector3(sin(shot[1][k]),0,cos(shot[1][k]))*.55; dogs[k].position.z+=.55
		# sem perspectiva, cada lado sai como numa folha de modelo
		cam.projection=Camera3D.PROJECTION_ORTHOGONAL if shot[0]=="corpo" else Camera3D.PROJECTION_PERSPECTIVE
		cam.size=4.75*root.size.y/root.size.x
		cam.fov=16.0
		cam.position=shot[4]; cam.look_at(shot[5])
		if shot[0]=="rosto": dogs[3].react("pet"); dogs[3].reaction=9.0      # recebendo carinho
		for f in range(40): await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_environment("SAIDA")+"/pandora_%s%s.png"%[shot[0],"_cinza" if OS.has_environment("CINZA") else ""])
	quit()
