extends SceneTree
# Medida: uma hora de casal no ciclo de plantar e cuidar, sem jogador. Não precisa de tela.
#   godot --headless --path . --script res://ferramentas/ciclo.gd -- <espécie> <semente> [fala]
# Conta plantios, cuidados, ciclos completos, visitas e quanto do tempo isso ocupa.
const World = preload("res://scripts/world.gd")
const Collection = preload("res://scripts/collection.gd")
func _initialize(): call_deferred("run")
func run():
	var id=OS.get_cmdline_user_args()[0]; var sd=int(OS.get_cmdline_user_args()[1]); var talk=OS.get_cmdline_user_args().size()>2
	var r=RandomNumberGenerator.new(); r.seed=sd
	var c=Collection.new(); c.pets[id].age=330.0
	var w=World.new(); root.add_child(w); w.set_process(false); w.setup(id,c.pets[id]); w.rng.seed=sd
	w.join(c.welcome(id,r)); await process_frame
	var fit=0
	for i in range(3000):
		if w.cycles.fits(Vector2.from_angle(w.rng.randf()*TAU)*11.0*sqrt(w.rng.randf())): fit+=1
	var t=w.cycles.text(); var n={"plantou":0,"cuidou":0,"pronto":0,"fim":0,"nada":0,"bicho":0,"correu":0,"olhou":0,"pegou":0,"ninho":0,"raio":0,"ovos":0}
	w.happened.connect(func(s):
		var clock_now=w.clock
		var hit=true
		if s.contains(t.plant): n.plantou+=1
		elif s.contains(" "+t.give.trim_suffix(" de").trim_suffix(" em")+" "): n.cuidou+=1
		elif s.begins_with(w.cycles.upper(t.ready)): n.pronto+=1
		elif s.contains(t.end): n.fim+=1
		elif s.contains("cavou, cavou"): n.nada+=1
		elif s.contains("correu atrás!"): n.correu+=1
		elif s.contains("Apareceu"): n.bicho+=1
		elif s.contains("parou para olhar"): n.olhou+=1
		elif s.contains("quase pegou"): n.pegou+=1
		elif s.contains("raio"): n.raio+=1
		elif s.contains("nasceram"): n.ninho+=1
		elif s.contains("ovinhos"): n.ovos+=1
		else: hit=false
		if talk and (hit or s.contains("estátua")): print("%5d %s"%[clock_now,s]))
	var busy=0; var k=0; var lost=0; var pop={}; var sleepy=0
	for i in range(36000):
		w.step(.1)
		for b in range(2):
			k+=1; busy+=int(not w.of(b,&"cargo").is_empty()); sleepy+=int(w.of(b,&"mode")=="sleep")
		if i%250==249:
			for s in w.family(): s.tick()
		if i%600==0:
			var q=w.cycles.planted().size(); pop[q]=pop.get(q,0)+1
	print("DADO %s %d lugares %d%% fontes %s cuidando %d%% dormindo %d%% pes %s geracao %d %s" % [id,sd,fit/30,w.cycles.source(),100*busy/k,100*sleepy/k,pop,w.cycles.garden().map(func(e): return e.gen).max() if w.cycles.garden() else 0,n])
	quit()
