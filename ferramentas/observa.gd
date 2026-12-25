extends SceneTree
# Medida: 30 minutos só olhando. Quanto do tempo há algo interessante, e qual a maior espera?
#   godot --headless --path . --script res://ferramentas/observa.gd -- <espécie> <semente> [fixa]
# Interessante é world.interest() de 3 para cima: escala de quem programou, não do jogador.
# Com "fixa", a câmera não troca de morador: é o controle.
const World = preload("res://scripts/world.gd")
const Collection = preload("res://scripts/collection.gd")
func _initialize(): call_deferred("run")
func run():
	var id=OS.get_cmdline_user_args()[0]; var sd=int(OS.get_cmdline_user_args()[1]); var solo=OS.get_cmdline_user_args().size()>2
	var r=RandomNumberGenerator.new(); r.seed=sd
	var c=Collection.new(); c.pets[id].age=330.0
	var w=World.new(); root.add_child(w); w.set_process(false); w.setup(id,c.pets[id]); w.rng.seed=sd
	w.join(c.welcome(id,r)); await process_frame
	var good=0; var asleep=0; var n=0; var cuts=0; var was=0; var dull=0.0; var worst=0.0
	w.watching=true; w.touched=9.0
	for i in range(18000):
		w.step(.1)
		if not solo: w.film(.1,w.focus)
		if w.chosen!=was: cuts+=1; was=w.chosen
		var k=w.interest(w.chosen); n+=1; good+=int(k>=3.0); asleep+=int(w.mode=="sleep")
		dull=0.0 if k>=3.0 else dull+.1; worst=maxf(worst,dull)
		if i%250==249:
			for s in w.family(): s.tick()
	print("DADO %s %d %s interessante %d%% dormindo %d%% trocas %d maior espera %.0fs sons %s laco %.2f" % [id,sd,"fixa" if solo else "segue",100*good/n,100*asleep/n,cuts,worst,w.senses.tally,World.Company.tie(c.pets[id],c.kin[id][0])])
	quit()
