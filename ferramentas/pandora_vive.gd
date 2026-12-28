extends SceneTree
# A Pandora solta no Quintal de Casa: ninguém dirige, é a mente dela (companion.gd) que decide.
#   SORTE=4 SEGUNDOS=40 ferramentas/ver.sh pandora_vive.gd 540 960 vive.avi
#   ffmpeg -ss 1 -i saida/vive.avi -c:v libx264 -crf 25 -pix_fmt yuv420p vive.mp4
# PULA=120 começa depois de tantos segundos de vida. Sem o .avi, guarda um quadro a cada dois
# segundos em saida/vive_*.png. O que ela fez, com a hora, sai em saida/vive.txt; só o texto, para
# escolher a sorte:   SAIDA=/tmp SORTE=4 godot --headless --path . --script res://ferramentas/pandora_vive.gd
const STEP = 1.0/30.0

func _initialize() -> void:
	call_deferred("run")

func setting(what: String, usual: float) -> float:
	return float(OS.get_environment(what)) if OS.has_environment(what) else usual

func run() -> void:
	var filming = "--write-movie" in OS.get_cmdline_args()
	var s = load("res://scripts/pet_state.gd").new()
	s.pet_name = "Pandora"
	var w = load("res://scripts/yard.gd").new()
	root.add_child(w)
	w.setup("yard",s)
	w.set_process(false)
	w.weather = "day"
	w.rng.seed = int(setting("SORTE",1))
	var clock = [0.0]
	var log = FileAccess.open(OS.get_environment("SAIDA")+"/vive.txt",FileAccess.WRITE)
	w.happened.connect(func(text): log.store_line("%6.1f  %s" % [clock[0],text]))
	w.loose = false
	for i in range(60):          # o passo do mundo acende a luz do dia
		w.touched = 0.0
		w._process(0.1)
	w.loose = true
	for i in range(int(setting("PULA",0)/0.05)):
		w.mind.live(w,0.05)
		w.model._process(0.05)
	w.follow = 1.0
	w.camera.fov = 58
	w.pitch = 0.34
	w.distance = 4.4
	w.yaw = w.heading+0.8
	w.focus = Vector3(w.place.x,w.height_now+0.4,w.place.y)
	for i in range(int(setting("SEGUNDOS",40)/STEP)):
		clock[0] = i*STEP
		# A câmera acompanha de longe e, devagar, procura o lado do rosto.
		var side = wrapf(w.heading-w.yaw,-PI,PI)
		w.yaw += clampf(side-signf(side)*0.8,-1.0,1.0)*STEP*0.30
		w.touched = 1.3
		w._process(STEP)
		await process_frame
		if not filming and i%60==0 and DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(OS.get_environment("SAIDA")+"/vive_%03d.png" % (i/30))
	quit()
