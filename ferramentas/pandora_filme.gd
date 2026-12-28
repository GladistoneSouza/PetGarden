extends SceneTree
# A Pandora viva no Quintal de Casa, em filme de 20 s, na proporção do celular:
#   ferramentas/ver.sh pandora_filme.gd 540 960 pandora.avi
#   ffmpeg -ss 1 -i saida/pandora.avi -c:v libx264 -crf 25 -pix_fmt yuv420p pandora.mp4
# QUADROS=1 (sem o .avi) guarda só alguns quadros. Aqui quem dirige é o roteiro; ela decidindo
# sozinha é pandora_vive.gd.
const STEP = 1.0/30.0
var w
var dog
var here: Vector2
var facing := 2.2
var going := 0.0
var shots := 0

func _initialize() -> void:
	call_deferred("run")

func frame(wish: float = 0.0, toward: Vector2 = Vector2.INF) -> void:
	if toward!=Vector2.INF:
		var way = toward-here
		facing += clampf(wrapf(atan2(way.x,way.y)-facing,-PI,PI),-2.4*STEP,2.4*STEP)
	going = move_toward(going,wish,3.0*STEP)
	here += Vector2(sin(facing),cos(facing))*going*STEP
	dog.gait = clampf(going/0.45,0.0,1.0)
	w.place = here
	w.height_now = w.surface(here)
	w.heading = facing
	dog.position = Vector3(here.x,w.height_now,here.y)
	dog.rotation.y = facing
	w.touched = 0.0
	w._process(STEP)
	await process_frame
	shots += 1
	if OS.has_environment("QUADROS") and shots%60==0:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_environment("SAIDA")+"/filme_%02d.png" % (shots/60))

func hold(seconds: float) -> void:
	for i in range(int(seconds/STEP)):
		await frame()

func walk(x: float, z: float, speed: float) -> void:
	var goal: Vector2 = w.at(x,z)
	while here.distance_to(goal)>0.12+going*0.10:
		await frame(speed,goal)

# Gira no lugar, andando de leve, até ficar de frente para um ponto.
func face(x: float, z: float) -> void:
	var goal: Vector2 = w.at(x,z)
	while absf(wrapf(atan2(goal.x-here.x,goal.y-here.y)-facing,-PI,PI))>0.08:
		await frame(0.30,goal)

func run() -> void:
	w = load("res://scripts/yard.gd").new()
	root.add_child(w)
	w.setup("yard",load("res://scripts/pet_state.gd").new())
	w.set_process(false)
	w.loose = false
	w.weather = "day"
	for i in range(60):          # o passo do mundo acende a luz do dia
		w.touched = 0.0
		w._process(0.1)
	dog = w.model
	dog.scale = Vector3.ONE*w.traits.scale*dog.stature()
	w.follow = 1.0
	w.camera.fov = 58
	w.yaw = 0.18
	w.pitch = 0.26
	w.distance = 3.9
	here = w.at(4.3,4.6)
	facing = -2.4
	for i in range(30):
		await frame()
	await walk(2.6,3.3,0.80)
	await face(3.0,-3.0)
	await hold(0.8)
	dog.tilt_goal = 0.34
	await hold(1.3)
	dog.tilt_goal = 0.0
	dog.rest_as = "sit"
	await hold(1.8)
	dog.react("pet")
	await hold(2.2)
	dog.rest_as = "lie"
	await hold(3.6)
	dog.rest_as = ""
	await hold(1.5)
	await walk(3.9,3.0,1.65)
	await face(3.2,-3.0)
	dog.do_trick("stretch",2.2)
	await hold(2.6)
	quit()
