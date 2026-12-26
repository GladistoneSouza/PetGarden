extends SceneTree
# Medida: peso de um, dois e três moradores. Precisa de tela (veja ver.sh); vale para comparar
# versões no mesmo computador, não para prever o celular.
#   ESPECIE=moss ferramentas/ver.sh custo.gd 540 1200
const World = preload("res://scripts/world.gd")
const Collection = preload("res://scripts/collection.gd")
func _initialize(): call_deferred("run")
func run():
	var id=OS.get_environment("ESPECIE"); if id=="": id="frost"
	var r=RandomNumberGenerator.new(); r.seed=5
	var c=Collection.new(); c.pets[id].age=330.0; var w=World.new(); root.add_child(w); w.setup(id,c.pets[id]); w.immerse(); w.set_process(false)
	for n in range(3):
		if n==1: w.join(c.welcome(id,r))
		if n==2: c.lay(id,r); w.join(c.hatch(id,r))
		for k in range(w.bodies.size()): w.of(k,&"model").set_process(false)
		w.wait=99; var best=1e9
		for t in range(5):
			var a=Time.get_ticks_usec()
			for i in range(300):
				w.step(.033)
				for k in range(w.bodies.size()): w.of(k,&"model")._process(.033)
			best=minf(best,(Time.get_ticks_usec()-a)/300000.0)
		w.update_camera(9.0)
		for k in range(w.bodies.size()): w.on_behalf(k,func(): w.place=w.nav.free_spot(Vector2(k*1.4-1,2.2)); w.mode="idle"; w.wait=9; w.step(0.001))
		w.choose(0); w.update_camera(9.0)
		for i in range(3): await process_frame
		await RenderingServer.frame_post_draw
		print("%s %d moradores: conta %.2f ms por quadro, %d mil triângulos, %d desenhos"%[id,n+1,best,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)/1000,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	quit()
