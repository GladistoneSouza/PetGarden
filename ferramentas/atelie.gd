extends SceneTree
# Ateliê: o estudo visual dos lugares e o antes e depois de cada objeto do quintal.
#   ferramentas/ver.sh atelie.gd 900 900                 os objetos do quintal, sempre nas mesmas câmeras e luz
#   LUGAR=moss ferramentas/ver.sh atelie.gd 540 1200     um dos quatro mundos, na câmera do jogo, mais objetos de perto
# Sai em saida/atelie_<nome>.png. Para comparar, guarde as imagens de antes noutra pasta: nada
# aqui sorteia, então só o que mudou no código muda na imagem.
const Yard = preload("res://scripts/yard.gd")
const World = preload("res://scripts/world.gd")
const State = preload("res://scripts/pet_state.gd")

# nome, para onde a câmera olha (metros da planta, altura em metros), giro, altura, distância, lente, clima
const YARD = [
	["carro_frente",Vector3(1.84,0.60,9.2),0.62,0.30,8.6,34.0,"day"],
	["carro_lado",Vector3(1.84,0.60,9.2),1.571,0.16,9.0,34.0,"day"],
	["carro_tras",Vector3(1.84,0.60,9.2),2.55,0.36,8.6,34.0,"day"],
	["carro_noite",Vector3(1.84,0.60,9.2),0.62,0.30,8.6,34.0,"night"],
	["sofa_frente",Vector3(0.50,0.42,1.95),1.05,0.36,4.6,34.0,"day"],
	["sofa_cima",Vector3(0.50,0.42,1.95),0.75,0.75,4.8,34.0,"day"],
	["piso_perto",Vector3(3.1,0.0,2.3),0.35,0.62,5.0,34.0,"day"],
	["piso_jogo",Vector3(3.1,0.3,2.3),0.25,0.46,8.6,42.0,"day"],
	["conjunto",Vector3(2.0,0.5,2.2),0.62,0.50,10.5,42.0,"day"],
	["branco_frente",Vector3(4.36,0.65,8.9),-0.55,0.36,8.6,34.0,"day"],
	["poltrona",Vector3(0.55,0.36,3.32),0.95,0.42,4.0,34.0,"day"],
	["bicicleta",Vector3(0.36,0.50,5.05),1.15,0.24,4.6,34.0,"day"],
	["mesa",Vector3(5.76,0.45,1.95),-0.95,0.42,4.6,34.0,"day"],
	["portao",Vector3(3.1,0.95,11.8),2.72,0.14,7.6,42.0,"day"],
	["muro",Vector3(0.0,1.45,4.3),1.10,0.06,7.4,42.0,"day"],
	["telhado",Vector3(3.1,2.45,3.6),0.20,-0.24,4.4,60.0,"day"],
	["casa",Vector3(3.1,1.35,0.0),3.00,0.10,7.0,42.0,"day"],
	["casa_noite",Vector3(3.1,1.35,0.0),3.00,0.10,7.0,42.0,"night"],
]
# Nestas, a casa aparece inteira.
const WHOLE = ["portao","muro","telhado","casa","casa_noite"]
# Em cada mundo, objetos vistos de perto: o tipo em playthings.gd, ou uma posição.
const NEAR = {"moss":["log","veggie","stump"],"spore":["clam","drumcap","fountain"],"ember":["statue","bell","spring"],"frost":["iceblock","chime","rink"]}

func _initialize(): call_deferred("run")

func shot(name: String) -> void:
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("SAIDA")+"/atelie_"+name+".png")

func look(w: Node3D, at: Vector3, yaw: float, pitch: float, far: float, lens: float, weather: String) -> void:
	w.weather = weather
	w.night = 1.0 if weather=="night" else 0.0
	w.update_sky(9.0)
	w.camera.fov = lens
	w.camera.v_offset = 0.0
	w.camera.keep_aspect = Camera3D.KEEP_HEIGHT
	w.camera.position = at+w.aim(yaw,pitch)*far
	w.camera.look_at(at)
	w.sun.directional_shadow_max_distance = far+7.0

func run() -> void:
	var id = OS.get_environment("LUGAR")
	if id=="":
		await yard()
	else:
		await place(id)
	quit()

func yard() -> void:
	var w = Yard.new()
	root.add_child(w)
	# Sem fundir as peças: só assim o carro branco pode sair da frente.
	for step in w.prepare("yard",State.new()):
		if step.get_method()!="bake_static":
			step.call()
	w.set_process(false)
	w.model.hide()
	w.loose = false
	w.all_shown = true
	w._process(0.1)
	# Sem bicho na foto, sem sombra de bicho no piso.
	w.floor_mat.set_shader_parameter("bodies_face",PackedVector3Array([Vector3.ZERO,Vector3.ZERO,Vector3.ZERO]))
	var white = w.get_children().filter(func(n): return n.get_meta("kind","")=="car")[1]
	var boxes = w.boxes      # o carro branco é a última caixa: sem ele, some também a sombra de contato
	for v in YARD:
		# O carro branco e as árvores tapariam o carro prateado visto de lado.
		white.visible = not v[0].begins_with("carro")
		if w.has_method("press"):
			w.boxes = boxes if white.visible else boxes.filter(func(b): return not is_same(b,boxes[-1]))
			w.press()
		for n in w.get_children():
			if n is MultiMeshInstance3D:
				n.visible = not v[0].begins_with("carro")
		look(w,w.spot(v[1].x,v[1].y,v[1].z),v[2],v[3],v[4],v[5],v[6])
		w.glow_indoors()
		# Telhados e muros saem da frente, iguais nas duas versões.
		for c in w.covers:
			c.node.material_override.set_shader_parameter("open",0.0 if v[0] in WHOLE else 1.0)
		await shot(v[0])

func place(id: String) -> void:
	var s = State.new()
	s.species = id
	s.age = 330.0
	var w = World.new()
	root.add_child(w)
	w.setup(id,s)
	w.immerse()
	w.set_process(false)
	w.wait = 99.0
	for i in 40:
		w.step(0.05)
		w.update_camera(0.1)
	await shot(id+"_jogo")
	w.model.hide()
	for kind in NEAR[id]:
		for o in w.playthings.list:
			if o.kind==kind:
				look(w,o.root.position+Vector3(0,0.35,0),0.6,0.42,5.0,34.0,"day")
				w.veil.step(9.0,Vector3(0,300,0),Vector3(0,300,0))
				await shot(id+"_"+kind)
				break
	look(w,w.home.position+Vector3(0,1.2,0),atan2(w.home.plan.dir.x,w.home.plan.dir.y)+0.45,0.32,11.0,42.0,"day")
	await shot(id+"_casa")
	look(w,Vector3(0,-0.5,0),0.6,0.42,46.0,34.0,"day")
	await shot(id+"_ilha")
