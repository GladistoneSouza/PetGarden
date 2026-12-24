extends SceneTree
# Fotos paradas da galeria. Rodar com tela:
#   godot --path . --resolution 884x460 --script res://sculpt/cards.gd
const World = preload("res://scripts/world.gd")
const State = preload("res://scripts/pet_state.gd")
const SPOT = {"spore":Vector2(1.4,-1.7),"ember":Vector2(-2.9,-6.0),"moss":Vector2(0.2,1.7),"frost":Vector2(-1.2,-3.2)}

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	# Nomes depois de "--" refazem só essas fotos.
	var photos = OS.get_cmdline_user_args()
	if photos.is_empty():
		photos = ["spore","ember","moss","frost","spore0","ember0","moss0","frost0"]
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	for photo in photos:
		var id = photo.trim_suffix("0")
		var s = State.new()
		s.age = 0.0 if photo!=id else s.ADULT
		s.species = id
		var w = World.new()
		root.add_child(w)
		w.setup(id,s)
		w.wait = 9999.0
		for o in w.playthings.list:
			if o.kind=="hoop":
				o.root.hide()
		w.immerse()
		w.place = w.nav.free_spot(SPOT[id])
		w.height_now = w.surface(w.place)
		w.heading = 0.35
		for i in range(50):
			w.wait = 9999.0
			w.yaw = {"spore":0.12,"ember":1.5,"moss":0.35,"frost":0.15}[id]
			w.heading = w.yaw
			w.pitch = 0.20
			w.distance = 8.0
			w.camera.v_offset = 0.55 if id=="frost" else -0.18
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://cards/"+photo+".png")
		w.queue_free()
		await process_frame
	quit()
