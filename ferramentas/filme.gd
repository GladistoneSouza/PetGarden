extends SceneTree
# Passeio pelos três mundos à noite, para gravar em vídeo.
func _initialize(): call_deferred("run")
var app
func wait(n):
	for f in range(n): await process_frame
func run():
	app=load("res://main.tscn").instantiate(); root.add_child(app)
	await wait(3); app.set_quality(0); app.quality=3; await wait(20)
	for id in ["spore","moss","ember","frost"]:
		if app.open_id!="": app.show_gallery(); await wait(6)
		app.collection.pets[id].grown.merge({"casa":8,"tesouros":6} if id=="moss" else {"tesouros":6})
		app.enter(id)
		while app.open_id=="": await process_frame
		var w=app.worlds[id]
		w.wait=99; w.weather="night"; app.refresh()
		w.place=w.home.porch()+w.home.plan.dir*{"spore":2.6,"moss":1.2,"ember":1.4,"frost":2.0}[id]; w.height_now=w.surface(w.place); w.focus=Vector3(w.place.x,w.height_now+.4,w.place.y); w.heading=atan2(w.home.plan.dir.x,w.home.plan.dir.y); w.yaw=w.heading+.4; w.distance=9.0; w.pitch=.34
		await wait(80)
		app.watch(true); await wait(20); w.toggle_sleep()
		for i in range(400):
			await process_frame
			if w.mode=="sleep": break
		w.distance=6.0; w.touched=4.0
		for v in w.visitors: v.calm=.45
		await wait(190)
		app.watch(false)
	print("CENA FIM"); quit()
