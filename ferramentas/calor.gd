extends SceneTree
# Experimento: aprender o que esquenta melhora a vida? Não precisa de tela.
#   godot --headless --path . --script res://ferramentas/calor.gd -- ember 1 aprende
#   godot --headless --path . --script res://ferramentas/calor.gd -- ember 1 esquece
# Uma noite inteira. "esquece" é o controle: sente frio igual, mas nunca guarda o que descobriu.
# "so_coisas" e "so_lugares" guardam só metade, para saber de onde vem o ganho.
const World = preload("res://scripts/world.gd")
const State = preload("res://scripts/pet_state.gd")
const Discovery = preload("res://scripts/discovery.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var a = OS.get_cmdline_user_args()
	var s = State.new()
	s.species = a[0]
	s.nature = State.BORN[a[0]].duplicate()
	var w = World.new()
	root.add_child(w)
	w.setup(a[0],s)
	w.set_process(false)
	w.rng.seed = int(a[1])
	w.weather = "night"
	var good = [0,0]
	var bad = [0.0,0.0]
	var n = [0,0]
	var first = -1.0
	for i in range(20*60*10):
		w.step(0.1)
		s.energy = 90
		if a[2] in ["esquece","so_lugares"]:
			s.effects.clear()
		if a[2] in ["esquece","so_coisas"]:
			s.places.clear()
		if first<0.0 and not Discovery.sayings(s).is_empty():
			first = i*0.1/60.0
		if i%10==0:
			var half = int(i>=10*60*10)
			var u = absf(Discovery.unease(w.id,w.skin))
			n[half] += 1
			good[half] += int(u<0.05)
			bad[half] += u
	print("CALOR %s %s %s: bem %.0f%% -> %.0f%% do tempo; desconforto %.2f -> %.2f; primeira descoberta %.1f min; %s" % [a[0],a[1],a[2],100.0*good[0]/n[0],100.0*good[1]/n[1],bad[0]/n[0],bad[1]/n[1],first,str(Discovery.sayings(s))])
	quit()
