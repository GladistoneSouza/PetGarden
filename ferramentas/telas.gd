extends SceneTree
# As telas da interface: galeria, mundo com as ações fechadas e abertas, as três páginas
# do livrinho, o nascimento e o modo de observar. Precisa abrir em pé (540 x 1200).
func _initialize(): call_deferred("run")
func shot(n):
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("SAIDA")+"/tela-%s.png"%n)
func run():
	var app = load("res://main.tscn").instantiate()
	root.add_child(app)
	for i in 10: await process_frame
	# O casal da floresta, com um ovo quase pronto, como num save de verdade.
	app.collection.load_save("res://tests/saves/0.27.0-casal.json")
	for one in app.collection.family("moss"): one.age = 100.0
	app.refresh()
	await shot("galeria")
	app.enter("moss")
	while app.open_id=="": await process_frame
	for i in 40: await process_frame
	await shot("mundo")
	app.set_dock(true)
	app.on_happened("moss","Você passou o dia fora, e a família aproveitou: eles voltaram para o cantinho deles, entre as raízes da árvore mais velha da floresta.",9.0,app.worlds.moss.state)
	for i in 10: await process_frame
	app.lay_egg("moss")
	await shot("acoes")
	var w = app.worlds.moss
	var two = w.family()
	var now = int(Time.get_unix_time_from_system())
	var Book = app.Storybook
	app.collection.books.moss.clear()
	for e in [["chegou","chegou para morar com {com}",1,0,90000,""],["plantar","plantou um girassol",0,-1,80000,""],["inventou","inventou uma brincadeira",1,-1,70000,"Pular e girar perto do sino"],["brincar","tocou o sino",1,-1,9000,""],["laço","e {com} agora são amigos",0,1,7000,""],["descoberta","descobriu que o cogumelo grande faz pular",0,-1,5000,""],["bicho","correu atrás de um ouriço",1,-1,900,""]]:
		app.write("moss",Book.event(e[0],e[1],"",two[e[2]],two[e[3]] if e[3]>=0 else null,now-e[4],e[5]))
	for i in 10: app.write("moss",Book.event("brincar","tocou o sino","bell",two[1],null,now-600+i))
	app.write("moss",Book.event("ovo","Um ovo apareceu no ninho","",null,null,now-300))
	app.show_diary()
	await shot("historico")
	app.diary.turn("family")
	await shot("ovo")
	app.close_diary()
	# Nasce pelo caminho de verdade: a casca abre no ninho.
	w.nest.egg.age = 100.0
	for i in 900:
		await process_frame
		if app.birth: break
	for i in 40: await process_frame
	await shot("nascimento")
	app.birth.get_meta("sheet").pressed.emit()
	for i in 5: await process_frame
	await shot("familia")
	app.diary.turn("ways")
	await shot("jeito")
	app.diary.pressed.emit()
	for i in 40: await process_frame
	await shot("trio")
	app.watch(true)
	for i in 20: await process_frame
	await shot("observar")
	quit()
