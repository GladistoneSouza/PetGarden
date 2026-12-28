extends Node
# O rosto de cada um, para a tela: uma foto só por indivíduo e fase, tirada do próprio
# corpo numa sala à parte. Assim qualquer cor que nascer já tem o seu retrato.
signal drawn

const Model = preload("res://scripts/pet_model.gd")
const Domestic = preload("res://scripts/domestic.gd")
const SIZE = 144
const BACK = {"spore":Color("#cfe3f2"),"ember":Color("#f4d5bd"),"moss":Color("#d3e6c4"),"frost":Color("#d5e2f4")}
# De onde olhar em cada espécie e fase: altura e distância em relação à cabeça.
const VIEW = {"spore0":[0.10,3.3],"spore":[0.12,3.9],"ember0":[0.05,3.1],"ember":[0.14,3.6],"moss0":[0.08,3.2],"moss":[0.12,3.6],"frost0":[0.12,3.4],"frost":[0.16,3.7]}
var shots: Dictionary = {}
var queue: Array = []
var busy: bool = false

static func key_of(s: RefCounted) -> String:
	return "%s %d %s" % [s.species,s.life_phase(),JSON.stringify(s.looks)]

# A foto, ou null enquanto ela não fica pronta (e sempre, sem tela).
func of(s: RefCounted) -> Texture2D:
	var key = key_of(s)
	if not shots.has(key):
		shots[key] = null
		queue.append({"key":key,"id":s.species,"phase":s.life_phase(),"looks":s.looks.duplicate()})
		if not busy:
			work()
	return shots[key]

func work() -> void:
	busy = true
	while not queue.is_empty():
		var one = queue.pop_front()
		if DisplayServer.get_name()!="headless":
			shots[one.key] = await shoot(one)
			drawn.emit()
	busy = false

func shoot(one: Dictionary) -> Texture2D:
	var room = SubViewport.new()
	room.own_world_3d = true
	room.size = Vector2i(SIZE,SIZE)
	room.msaa_3d = Viewport.MSAA_4X
	room.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(room)
	var air = WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_COLOR
	air.environment.background_color = Domestic.who(one.id).back if Domestic.is_pet(one.id) else BACK[one.id]
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color("#fff0e4")
	air.environment.ambient_light_energy = 0.55
	room.add_child(air)
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42,-24,0)
	sun.light_energy = 0.62
	room.add_child(sun)
	var model = Domestic.PETS[one.id].new() if Domestic.is_pet(one.id) else Model.new()
	model.looks = one.looks
	room.add_child(model)
	model.build(one.id,one.phase,0.35 if one.phase==1 else 0.5)
	model.rotation.y = 0.30
	# Passa do primeiro piscar e para: ninguém sai na foto de olho fechado.
	model.elapsed = 1.0
	for i in range(8):
		model._process(0.1)
	model.process_mode = Node.PROCESS_MODE_DISABLED
	var view = Domestic.who(one.id).view if Domestic.is_pet(one.id) else VIEW[one.id+("0" if one.phase==0 else "")]
	var camera = Camera3D.new()
	room.add_child(camera)
	camera.fov = 22
	var at: Vector3 = model.head.global_position+Vector3(0,view[0],0)
	camera.position = at+Vector3(0,0.15,view[1])
	camera.look_at(at)
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var picture = room.get_texture().get_image()
	room.queue_free()
	return ImageTexture.create_from_image(picture) if picture and not picture.is_empty() else null
