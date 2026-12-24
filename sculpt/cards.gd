extends SceneTree
# Fotos paradas da galeria. Rodar com tela:
#   godot --path . --resolution 884x460 --script res://sculpt/cards.gd
const World = preload("res://scripts/world.gd")
const State = preload("res://scripts/pet_state.gd")
const SPOT = {"spore":Vector2(1.2,6.4),"ember":Vector2(-3.0,7.3),"moss":Vector2(0.2,1.7)}

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	for id in SPOT:
		var s = State.new()
		s.species = id
		var w = World.new()
		root.add_child(w)
		w.setup(id,s)
		w.wait = 9999.0
		w.immerse()
		w.place = w.nav.free_spot(SPOT[id])
		w.height_now = w.surface(w.place)
		w.heading = 0.35
		for i in range(50):
			w.wait = 9999.0
			w.yaw = {"spore":0.1,"ember":0.4,"moss":0.35}[id]
			w.heading = w.yaw
			w.pitch = 0.20
			w.distance = 8.0
			w.camera.v_offset = 0.35
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://cards/"+id+".png")
		w.queue_free()
		await process_frame
	quit()
