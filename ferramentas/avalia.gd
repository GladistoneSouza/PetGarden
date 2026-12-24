extends SceneTree
# Experimento: a Foxy avalia a própria ideia e passa a escolher o jeito que rende mais?
#   godot --headless --path . --script res://ferramentas/avalia.gd -- <modo> <semente>
# avalia    60 minutos de vida; nasce sem saber nada
# sorteia   mesma vida, mas esquece quanto cada jeito rendeu: escolhe ao acaso
# Uma bola a cada 45 segundos, metade na margem do lago e metade na neve longe dele.
# Só estas últimas contam, nos 20 minutos finais.
const World = preload("res://scripts/world.gd")
const State = preload("res://scripts/pet_state.gd")

class Life extends "res://scripts/world.gd":
	var kicks = []
	var used = {}
	var counting = false
	func get_ready() -> bool:
		var yes = super.get_ready()
		if counting:
			var way = item.get("way","preparar" if yes else "jogar")
			used[way] = used.get(way,0)+1
		return yes
	func note_roll() -> void:
		if item.has("roll") and counting:
			kicks.append(item.roll.from.distance_to(Vector2(item.node.position.x,item.node.position.z)))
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
	var turn = 0
	for i in range(60*60*10):
		w.step(0.1)
		s.energy = 90
		s.fullness = 80
		if a[0]=="sorteia":
			s.ways.clear()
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
			w.counting = by_block and i>=40*60*10
			if w.throw_item("ball",p):
				balls += int(w.counting)
	print("AVALIA "+JSON.stringify({"modo":a[0],"semente":int(a[1]),"bolas":balls,"usou":w.used,"chutes":w.kicks.size(),"longe":w.kicks.reduce(func(t,k): return t+k,0.0)/maxi(1,w.kicks.size()),"opiniao":s.get("ways")}))
	quit()
