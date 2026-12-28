extends SceneTree
# As telas do quintal, como no celular: galeria, mundo, ações, petisco, bola, chuva, noite, as três
# páginas do livrinho e o modo de observar.   ferramentas/ver.sh telas_quintal.gd 540 1200
# METADE=1 faz até a bola; METADE=2, da chuva em diante. Dá para rodar as duas ao mesmo tempo.
func _initialize(): call_deferred("run")
func shot(n):
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("SAIDA")+"/quintal-tela-%s.png"%n)
func wait_for(done: Callable, most: int):
	for i in most:
		await process_frame
		if done.call(): return
func run():
	seed(5)
	var app = load("res://main.tscn").instantiate()
	root.add_child(app)
	var half = OS.get_environment("METADE")
	for i in 10: await process_frame
	if half!="2": await shot("1-galeria")
	app.enter("yard")
	while app.open_id=="": await process_frame
	var w = app.worlds.yard
	w.rng.seed = 4
	for i in 90: await process_frame
	if half!="2": await gifts(app,w)
	if half!="1": await days(app,w)
	quit()

func gifts(app, w):
	await shot("2-mundo")
	app.set_dock(true)
	for i in 20: await process_frame
	await shot("3-acoes")
	app.set_dock(false)
	w.state.fullness = 60
	w.throw_item("food",w.at(3.6,3.0))
	await wait_for(func(): return w.model.nose_low>0.9 and not w.item.is_empty(),600)
	await shot("4-petisco")
	await wait_for(func(): return w.item.is_empty(),300)
	w.state.nature.playful = 0.95
	# Às vezes ela só cheira a bola e a deixa ali. Joga de novo até ela trazer.
	for again in 6:
		w.throw_item("ball",w.at(3.1,5.2))
		await wait_for(func(): return w.item.get("held",false) and w.mind.going>0.8,420)
		if w.item.get("held",false): break
	for i in 8: await process_frame
	await shot("5-bola")
	await wait_for(func(): return w.item.is_empty() or not w.item.get("held",false),600)
	for i in 60: await process_frame
	await shot("6-devolveu")

func days(app, w):
	w.weather = "rain"
	w.call_to(w.at(3.1,6.6))
	for i in 260: await process_frame
	await shot("7-chuva")
	w.weather = "night"
	w.mind.lying(w,w.corners[0],60.0)
	for i in 120: await process_frame
	await shot("8-noite")
	w.weather = "day"
	var pet = w.state
	for one in [["descoberta","cheirou o sofá pela primeira vez"],["casa","descansou ao lado do sofá"],["brincar","trouxe a bola de volta"],["marco","escolheu um canto preferido: ao lado do sofá"]]:
		app.write("yard",app.Storybook.event(one[0],one[1],"",pet))
	pet.enjoy("canto:ao lado do sofá",8)
	for i in 6: pet.impress("explore",0.8)
	for tab in ["history","family","ways"]:
		app.show_diary(tab)
		for i in 5: await process_frame
		await shot("9-"+tab)
		app.close_diary()
	app.watch(true)
	for i in 200: await process_frame
	await shot("observar")
