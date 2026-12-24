extends SceneTree
# Galeria, diário e modo contemplativo.
func _initialize(): call_deferred("run")
func shot(n):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("SAIDA")+"/f%d.png"%n)
func run():
	var app = load("res://main.tscn").instantiate() if ResourceLoader.exists("res://main.tscn") else load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(app)
	for i in 10: await process_frame
	app.collection.pets.ember.age=30.0
	app.collection.pets.moss.age=200.0
	app.collection.pets.spore.age=336.0
	await shot(0)
	app.enter("ember")
	while app.open_id=="": await process_frame
	for i in 20: await process_frame
	app.show_diary()
	for i in 5: await process_frame
	await shot(1)
	app.diary.pressed.emit()
	app.show_gallery()
	app.enter("spore")
	while app.open_id=="": await process_frame
	app.worlds.spore.weather="night"
	for i in 150: await process_frame
	app.watch(true)
	for i in 20: await process_frame
	await shot(2)
	quit()
