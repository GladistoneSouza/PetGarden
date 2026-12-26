extends SceneTree
# Todos os desenhos pequenos da interface (glyph.gd), no tamanho grande e no de verdade.
const Glyph = preload("res://scripts/glyph.gd")
const ALL = ["food","ball","sleep","wake","day","night","rain","snow","heart","dice","eye","camera","back","book","close","up","down","egg moss","egg spore","egg ember","egg frost","home","star","idea","leaf","paw","all","effects","mute"]
func _initialize(): call_deferred("run")
func run():
	var back = ColorRect.new()
	back.color = Color("#f6f1ea")
	back.size = Vector2(2000,2000)
	root.add_child(back)
	for i in ALL.size():
		for big in 2:
			var g = Glyph.new(ALL[i],2.0 if big==0 else 0.8)
			root.add_child(g)
			g.size = Vector2(34,34)*g.zoom
			g.position = Vector2(20+(i%7)*66+(0 if big==0 else 20),20+(i/7)*120+(0 if big==0 else 74))
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("SAIDA")+"/icones.png")
	quit()
