extends SceneTree
# Experimento: o que a Foxy aprendeu no lago serve para o gelo que ela mesma fez?
#   godot --headless --path . --script res://ferramentas/pista.gd -- <modo> <semente>
# aprende   aprende só no lago (30 bolas); depois joga ao lado de esculturas que soprou
# esquece   mesma vida, mas não guarda nada
# Conta o primeiro chute de 30 bolas jogadas na borda da pista, longe do lago.
const World = preload("res://scripts/world.gd")
const State = preload("res://scripts/pet_state.gd")

class Life extends "res://scripts/world.gd":
	var kicks = []
	func note_roll() -> void:
		if item.has("roll") and item.kicks==1:
			kicks.append(item.roll.floor)
		super.note_roll()

func _initialize() -> void:
	call_deferred("run")

func play(w: Node3D, s: RefCounted, p: Vector2, forget: bool) -> void:
	s.energy = 90
	w.throw_item("ball",p)
	var time = 0.0
	while not w.item.is_empty() and time<60.0:
		w.step(0.1)
		time += 0.1
		if forget:
			s.rolls.clear()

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
	throws.seed = 7000+int(a[1])
	for n in range(30):
		var angle = throws.randf()*TAU
		var p = w.LAKE
		while w.on_ice(p):
			p += Vector2.from_angle(angle)*0.1
		play(w,s,p,a[0]=="esquece")
	var learned = s.rolls.duplicate(true)
	w.kicks.clear()
	# As esculturas mais longe do lago, para o lago não entrar na escolha.
	var blocks = w.playthings.list.filter(func(o): return o.kind=="iceblock" and w.ice_in(o.p)<-1.8)
	for n in range(30):
		var o = blocks[n%blocks.size()]
		s.rolls = learned.duplicate(true)
		w.climate.glaze.fill(0.0)
		w.climate.breathe(o.p,"freeze")
		for i in range(150):
			w.climate.step(0.1)
		var angle = throws.randf()*TAU
		var p = o.p
		while w.slick(p) or p==o.p:
			p += Vector2.from_angle(angle)*0.1
		play(w,s,p,a[0]=="esquece")
	print("PISTA "+JSON.stringify({"modo":a[0],"semente":int(a[1]),"esculturas":blocks.size(),"chutes":w.kicks.size(),"gelo":100.0*w.kicks.count("ice")/maxi(1,w.kicks.size())}))
	quit()
