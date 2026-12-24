extends SceneTree
# Experimento: numa vida comum, a Foxy junta "soprar faz gelo" com "a bola vai longe
# no gelo" e prepara a própria pista? E isso muda o jogo?
#   godot --headless --path . --script res://ferramentas/plano.gd -- <modo> <semente>
# completo    40 minutos de vida; nasce sem saber nada
# sem_juntar  mesma vida, mas esquece o que muda o chão, então nunca tem como planejar
# Uma bola a cada 45 segundos: metade na margem do lago, metade na neve perto de uma
# escultura longe do lago. Só estas últimas contam, nos 20 minutos finais.
const World = preload("res://scripts/world.gd")
const State = preload("res://scripts/pet_state.gd")
const Discovery = preload("res://scripts/discovery.gd")

class Life extends "res://scripts/world.gd":
	var kicks = []
	var plans = 0
	var counting = false
	func get_ready() -> bool:
		var yes = super.get_ready()
		plans += int(yes and counting)
		return yes
	func note_roll() -> void:
		if item.has("roll") and counting:
			kicks.append([item.roll.floor,item.roll.from.distance_to(Vector2(item.node.position.x,item.node.position.z))])
		super.note_roll()

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var a = OS.get_cmdline_user_args()
	var s = State.new()
	s.species = "frost"
	s.nature = State.BORN["frost"].duplicate()
	var w = Life.new()
	root.add_child(w)
	w.setup("frost",s)
	w.set_process(false)
	w.rng.seed = int(a[1])
	var throws = RandomNumberGenerator.new()
	throws.seed = 5000+int(a[1])
	var blocks = w.playthings.list.filter(func(o): return o.kind=="iceblock" and w.ice_in(o.p)<-1.8)
	var balls = 0
	var knew = {"bola":-1.0,"chao":-1.0}
	var turn = 0
	for i in range(40*60*10):
		w.step(0.1)
		s.energy = 90
		s.fullness = 80
		if a[0]=="sem_juntar":
			s.makes.clear()
		if knew.bola<0.0 and Discovery.best_floor(s)=="ice":
			knew.bola = i/600.0
		if knew.chao<0.0 and s.makes.get("iceblock",{}).get("n",0)>=2:
			knew.chao = i/600.0
		if i%450==449:
			var angle = throws.randf()*TAU
			var p = w.LAKE
			var by_block = turn%2==1
			turn += 1
			if by_block:
				p = blocks[throws.randi()%blocks.size()].p+Vector2.from_angle(angle)*throws.randf_range(2.0,4.0)
			else:
				while w.on_ice(p):
					p += Vector2.from_angle(angle)*0.1
			w.counting = by_block and i>=20*60*10
			if w.throw_item("ball",p):
				balls += int(w.counting)
	var ice = w.kicks.filter(func(k): return k[0]=="ice").size()
	print("PLANO "+JSON.stringify({"modo":a[0],"semente":int(a[1]),"bolas":balls,"planos":w.plans,"chutes":w.kicks.size(),"gelo":100.0*ice/maxi(1,w.kicks.size()),"longe":w.kicks.reduce(func(t,k): return t+k[1],0.0)/maxi(1,w.kicks.size()),"soube_bola":knew.bola,"soube_chao":knew.chao}))
	quit()
