extends SceneTree
# Experimento: a Foxy aprende sozinha que a bola desliza no gelo? Não precisa de tela.
#   godot --headless --path . --script res://ferramentas/bola.gd -- <modo> <semente>
# aprende     repara até onde a bola vai
# esquece     mesma vida, mas não guarda nada
# sem_gelo    repara, num mundo em que o gelo segura a bola igual à neve
# 60 bolas jogadas na margem do lago, nos mesmos pontos em todos os modos.
# "inicio" e "fim": quantos dos primeiros chutes, dados ainda na margem, foram para o gelo.
const World = preload("res://scripts/world.gd")
const State = preload("res://scripts/pet_state.gd")
const Discovery = preload("res://scripts/discovery.gd")

class Life extends "res://scripts/world.gd":
	var kicks = []
	func note_roll() -> void:
		if item.has("roll"):
			var ball = Vector2(item.node.position.x,item.node.position.z)
			kicks.append([item.roll.floor,item.roll.from.distance_to(ball),item.kicks==1])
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
	if a[0]=="sem_gelo":
		w.drag = w.drag.duplicate()
		w.drag.ice = w.drag.snow
	var throws = RandomNumberGenerator.new()
	throws.seed = 9000+int(a[1])
	var half = 0
	for n in range(60):
		if n==30:
			half = w.kicks.size()
		var angle = throws.randf()*TAU
		var p = w.LAKE
		while w.on_ice(p):
			p += Vector2.from_angle(angle)*0.1
		s.energy = 90
		w.place_left = 9.0
		w.throw_item("ball",p)
		var time = 0.0
		while not w.item.is_empty() and time<60.0:
			w.step(0.1)
			time += 0.1
			if a[0]=="esquece":
				s.rolls.clear()
	var out = {"modo":a[0],"semente":int(a[1]),"chutes":w.kicks.size(),"sabe":Discovery.best_floor(s)}
	for part in [["inicio",w.kicks.slice(0,half)],["fim",w.kicks.slice(half)]]:
		var edge = part[1].filter(func(k): return k[2])
		out[part[0]] = 100.0*edge.filter(func(k): return k[0]=="ice").size()/maxi(1,edge.size())
	for floor_kind in ["ice","snow"]:
		var some = w.kicks.filter(func(k): return k[0]==floor_kind)
		out["foi_"+floor_kind] = some.reduce(func(t,k): return t+k[1],0.0)/maxi(1,some.size())
	print("BOLA "+JSON.stringify(out))
	quit()
