extends SceneTree
# Os movimentos da Pandora, em fundo liso. Em imagem (uma folha de quadros por movimento):
#   ferramentas/ver.sh pandora_move.gd 1920 1080
# Em filme:   FILME=andar ferramentas/ver.sh pandora_move.gd 540 960 andar.avi
# O filme sai deitado, porque o gravador usa sempre a tela do celular; desvire ao converter:
#   ffmpeg -ss 2.2 -i saida/andar.avi -vf transpose=2 -c:v libx264 -crf 24 -pix_fmt yuv420p andar.mp4
# Movimentos: andar trotar sentar deitar dormir parada convite farejar seguir girar. OSSO=1 pinta de cinza.
const Pandora = preload("res://scripts/pandora.gd")
const ALL = {"andar":[1.35,1.5],"trotar":[2.7,1.1],"sentar":[0.0,1.6],"deitar":[0.0,2.6],"dormir":[0.0,5.0],"parada":[0.0,6.0],"convite":[0.0,2.4],"farejar":[0.0,2.0],"seguir":[0.7,1.6],"girar":[0.3,1.8]}
var dog; var cam; var going=0.0; var turning=0.0; var filming=false
func _initialize(): call_deferred("run")
func stage():
	var env = WorldEnvironment.new(); env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR; env.environment.background_color=Color("#8fa3a8")
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color=Color("#ffffff"); env.environment.ambient_light_energy=0.32
	root.add_child(env)
	var sun=DirectionalLight3D.new(); sun.rotation_degrees=Vector3(-50,-28,0); sun.light_energy=.32; sun.shadow_enabled=true; sun.directional_shadow_max_distance=14; root.add_child(sun)
	var fill=DirectionalLight3D.new(); fill.rotation_degrees=Vector3(-20,130,0); fill.light_energy=.16; root.add_child(fill)
	var ground=MeshInstance3D.new(); ground.mesh=PlaneMesh.new(); ground.mesh.size=Vector2(60,60); ground.material_override=StandardMaterial3D.new(); ground.material_override.albedo_color=Color("#7d9095"); root.add_child(ground)
	for i in range(-40,41):
		var line=MeshInstance3D.new(); line.mesh=PlaneMesh.new(); line.mesh.size=Vector2(.015,8); line.position=Vector3(i*.5,.002,0); line.material_override=StandardMaterial3D.new(); line.material_override.albedo_color=Color("#6d8086"); root.add_child(line)
	cam=Camera3D.new(); root.add_child(cam); cam.fov=16
	dog=Pandora.new(); root.add_child(dog); dog.build()
	if OS.has_environment("OSSO"):
		var clay=StandardMaterial3D.new(); clay.albedo_color=Color("#8c8c8c"); dog.bones.get_child(0).material_override=clay
func follow(turn,far=7.6):
	var c=dog.position; cam.position=c+Vector3(sin(turn)*far,1.25,cos(turn)*far); cam.look_at(c+Vector3(0,.72 if filming else .62,0))
	if filming: cam.rotate_object_local(Vector3.BACK,PI/2)
func frame(turn):
	dog.rotation.y+=turning/30.0
	dog.position+=Vector3(sin(dog.rotation.y),0,cos(dog.rotation.y))*going/30.0; dog.gait=lerpf(dog.gait,1.0 if going>0 else 0.0,.2); follow(turn); await process_frame
func begin(what):
	going=ALL[what][0]; turning=2.2 if what=="girar" else 0.0; dog.nose_goal=float(what=="seguir"); dog.sleeping=false; dog.rest_as=""; dog.trick_left=0.0; dog.rotation.y=PI/2
	for f in range(70): await frame(0.0)
	match what:
		"sentar": dog.rest_as="sit"
		"deitar": dog.rest_as="lie"
		"dormir": dog.sleeping=true
		"convite": dog.do_trick("stretch",2.4)
		"farejar": dog.nose_goal=1.0
func run():
	stage()
	var film=OS.get_environment("FILME")
	if film!="":
		filming=true; cam.keep_aspect=Camera3D.KEEP_WIDTH; cam.fov=15
		var turn={"parada":.85}.get(film,0.0)
		for what in film.split("+"):
			await begin(what)
			for f in range(int({"andar":4.5,"trotar":3.0,"sentar":3.5,"deitar":4.5,"dormir":8.0,"parada":9.0,"convite":3.2,"farejar":4.0,"seguir":4.0,"girar":3.0}[what]*30)): await frame(turn)
			dog.rest_as=""; dog.sleeping=false
			if what in ["sentar","deitar","dormir"]:
				for f in range(75): await frame(turn)
		quit(); return
	var cell=Vector2i(480,360)
	for what in ALL:
		if OS.has_environment("SO") and not what in OS.get_environment("SO").split(","): continue
		await begin(what)
		var sheet=Image.create(cell.x*4,cell.y*3,false,Image.FORMAT_RGB8)
		var n=int(ALL[what][1]*30/8.0) if what!="andar" else 3
		for k in range(12):
			for f in range(n if k<8 else 0): await frame(0.0)
			if k>=8: follow([-.9,PI/2,-PI/2,2.4][k-8]); await process_frame
			await RenderingServer.frame_post_draw
			var pic=root.get_texture().get_image(); pic.resize(cell.x,cell.y,Image.INTERPOLATE_LANCZOS); pic.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(pic,Rect2i(Vector2i.ZERO,cell),Vector2i(k%4,k/4)*cell)
		sheet.save_png(OS.get_environment("SAIDA")+"/move_"+what+".png")
	quit()
