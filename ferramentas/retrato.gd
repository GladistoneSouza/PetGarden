extends SceneTree
# Retrato e vista da ilha com a mesma câmera em qualquer versão, da 0.4.0 em diante (docs/legado/atlas.md).
# Extraia a versão com "git archive <commit> | tar x -C <pasta>", copie este arquivo para lá, rode
# "godot --headless --path <pasta> --import" e depois, com xvfb-run e --resolution 884x620:
#   godot --path <pasta> --rendering-driver opengl3 --script res://retrato.gd -- <prefixo das imagens> spore ember moss
const World = preload("res://scripts/world.gd")
const State = preload("res://scripts/pet_state.gd")
const SPOT = {"spore":Vector2(1.4,-1.7),"ember":Vector2(-2.9,-6.0),"moss":Vector2(0.2,1.7),"frost":Vector2(-1.2,-3.2)}
func _initialize(): call_deferred("run")
func run():
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	for id in OS.get_cmdline_user_args().slice(1):
		var s=State.new()
		if "age" in s: s.age=330.0
		s.species=id
		var w=World.new(); root.add_child(w); w.setup(id,s); w.wait=9999.0
		if w.has_method("immerse"): w.immerse()
		w.place=w.nav.free_spot(SPOT[id])
		for shot in [["perto",0.20,8.0,16],["ilha",0.62,26.0,16]]:
			for i in range(shot[3]):
				w.wait=9999.0; w.yaw={"spore":0.12,"ember":1.5,"moss":0.35,"frost":0.15}[id]; w.heading=w.yaw
				w.pitch=shot[1]; w.distance=shot[2]
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s_%s_%s.png"%[OS.get_cmdline_user_args()[0],id,shot[0]])
		w.queue_free(); await process_frame
	quit()
