extends SceneTree
# Cada mundo de noite, fora e dentro de casa.
const World = preload("res://scripts/world.gd")
const State = preload("res://scripts/pet_state.gd")
func _initialize(): call_deferred("run")
func snap(w,n,d,pt,y,frames):
	for i in range(frames):
		w.touched=0.0; w.distance=d; w.pitch=pt; w.yaw=y; w.wait=99
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("SAIDA")+"/z_%s.png"%n)
func run():
	for id in ["ember","moss","spore","frost"]:
		var s=State.new(); s.species=id; s.nature=State.BORN[id].duplicate(); s.fullness=80; s.energy=60; s.grown={"tesouros":5,"casa":8 if id=="moss" else 0,"jeito":2}
		var w=World.new(); root.add_child(w); w.setup(id,s); w.immerse(); w.wait=99; w.weather="night"; w.night=1.0
		w.place=w.nav.free_spot({"ember":Vector2(-1,4),"moss":Vector2(3,5),"spore":Vector2(-4.6,1.2),"frost":Vector2(-2.6,4.4)}[id]); w.height_now=w.height(w.place); w.focus=Vector3(w.place.x,w.height_now+.4,w.place.y); w.heading=.4
		await snap(w,id+"1",11.0,.36,.3,30)
		var y=atan2(w.home.plan.dir.x,w.home.plan.dir.y)+.35
		w.place=w.traits.bed; w.focus=Vector3(w.place.x,w.height(w.place)+.4,w.place.y); w.indoors=true; w.heading=y-.6; w.mode="sleep"; s.sleeping=true; w.refresh()
		if id=="moss": for v in w.visitors: v.calm=.6
		await snap(w,id+"2",4.6,.62,w.heading+{"ember":-1.3,"moss":2.3,"spore":.6,"frost":.4}[id],130)
		w.queue_free(); await process_frame
	quit()
