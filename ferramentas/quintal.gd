extends SceneTree
# A maquete do Quintal de Casa vista de vários lados, com a Pandora parada nele.
#   ferramentas/ver.sh quintal.gd 1100 825                vistas gerais
#   VISTAS=celular ferramentas/ver.sh quintal.gd 540 1200  a câmera do jogo, na tela do celular
#   VISTAS=conceito ferramentas/ver.sh quintal.gd 540 960  o enquadramento do desenho aprovado
# x e z em metros, como em scripts/yard.gd. As imagens saem em saida/quintal_<nome>.png.
const Yard = preload("res://scripts/yard.gd")
const State = preload("res://scripts/pet_state.gd")

# nome, onde está a visita, para onde ela olha, ângulo, altura e distância da câmera, clima
const WIDE = [
	["planta",Vector2(3.1,5.0),0.0,0.0,1.55,42.0,"day"],
	["da_casa",Vector2(3.1,2.6),0.3,0.0,0.20,9.5,"day"],
	["do_portao",Vector2(3.1,6.9),3.0,PI,0.42,13.0,"day"],
	["da_direita",Vector2(3.1,5.0),1.2,1.25,0.50,17.0,"day"],
	["da_esquerda",Vector2(3.1,5.0),-1.2,-1.25,0.50,17.0,"day"],
	["ilha",Vector2(3.1,6.7),0.4,2.50,0.62,35.0,"day"],
	["noite",Vector2(3.1,6.7),0.4,2.50,0.62,35.0,"night"],
]
const PHONE = [
	["cel_sofa",Vector2(1.6,1.9),0.5,0.35,0.46,8.6,"day"],
	["cel_ceramica",Vector2(3.1,2.9),0.2,0.0,0.26,8.6,"day"],
	["cel_puxadinho",Vector2(3.0,5.1),0.4,0.35,0.46,8.6,"day"],
	["cel_carros",Vector2(3.1,9.0),0.2,0.35,0.60,8.6,"day"],
	["cel_portao",Vector2(3.1,11.1),2.8,2.6,0.46,8.6,"day"],
	["cel_muro",Vector2(0.55,8.0),1.4,-1.4,0.46,8.6,"day"],
	["cel_noite",Vector2(1.9,2.1),0.3,0.10,0.30,8.6,"night"],
	["cel_chuva",Vector2(3.0,5.1),0.4,0.35,0.46,8.6,"rain"],
]
# O enquadramento do desenho aprovado, para comparar.
const DRAWING = [
	["conceito",Vector2(3.0,1.55),-0.5,-0.06,0.27,8.4,"day"],
	["conceito_perto",Vector2(3.0,1.9),-0.42,-0.06,0.27,3.4,"day"],
	["perto_sofa",Vector2(1.55,2.0),0.15,0.42,0.30,3.6,"day"],
	["perto_carro",Vector2(3.0,6.9),-0.5,0.10,0.28,4.6,"day"],
]

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var s = State.new()
	var w = Yard.new()
	root.add_child(w)
	w.setup("yard",s)
	w.set_process(false)
	w.loose = false
	w.model.scale = Vector3.ONE*w.traits.scale*w.model.stature()
	var which = OS.get_environment("VISTAS")
	var phone = which=="celular"
	if phone:
		w.immerse()
	else:
		w.follow = 1.0
		w.camera.fov = 74 if which=="conceito" else 34
	for v in PHONE if phone else DRAWING if which=="conceito" else WIDE:
		w.place = w.nav.free_spot(w.at(v[1].x,v[1].y))
		w.height_now = w.surface(w.place)
		w.heading = v[2]
		w.model.position = Vector3(w.place.x,w.height_now,w.place.y)
		w.model.rotation.y = v[2]
		w.weather = v[6]
		w.yaw = v[3]
		w.pitch = v[4]
		w.distance = v[5]
		w.all_shown = v[0] in ["planta","ilha","noite","do_portao"]
		w.model.tilt = 0.22 if which=="conceito" else 0.0
		w.model.tilt_goal = w.model.tilt
		w.model.look_goal = Vector2(0.14,-0.10) if which=="conceito" else Vector2.ZERO
		w.model.look = w.model.look_goal
		w.model.elapsed = 1.0
		for i in range(90):
			w.touched = 0.0
			w._process(0.1)
		for i in range(12):
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_environment("SAIDA")+"/quintal_"+v[0]+".png")
		print("ok %s: %d chamadas de desenho, %d mil triângulos" % [v[0],Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)/1000])
	quit()
