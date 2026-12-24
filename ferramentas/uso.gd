extends SceneTree
# Experimento: por que saber que as coisas esquentam ajuda pouco? Não precisa de tela.
#   godot --headless --path . --script res://ferramentas/uso.gd -- <modo> <mundo> <semente>
#   completo    aprende coisas e lugares, como no jogo
# Os outros modos não têm memória de lugares. Todos com o Brasa, numa noite de 20 minutos.
#   esquece     nunca guarda nada
#   aprende     descobre sozinho o que as coisas fazem
#   nasce       já nasce sabendo, mas escolhe do jeito normal
#   competente  já nasce sabendo e segue regra fixa: com frio, vai à fonte forte mais
#               próxima; sem frio, fica onde está
# Mundos: normal | frio (sem lava nem casa quentes)
# O desenho veio de uma revisão feita por outro agente; veja docs/descoberta.md.
const State = preload("res://scripts/pet_state.gd")
const Discovery = preload("res://scripts/discovery.gd")
# Quanto cada fonte esquenta o ponto onde o Brasa fica parado, medido com ela acesa.
const TRUTH = {"torch":6.0,"statue":8.0,"spring":9.0,"warmstone":14.0}
const STRONG = ["statue","spring","warmstone"]

class Mind extends "res://scripts/behavior.gd":
	var able = false
	var cold = 0
	var acted = 0
	var total = 0
	var other = 0
	var kinds = {}
	func decide(world: Node3D) -> Dictionary:
		var need = Discovery.unease(world.id,world.skin)
		var idea = {}
		if able and need<0.0:
			idea = {"what":"comfort","need":need}
		elif able and need==0.0 and Discovery.unease(world.id,world.climate.air())<0.0:
			idea = {"what":"cozy"}
		else:
			idea = super.decide(world)
		total += 1
		if idea.what not in ["comfort","cozy"]:
			other += 1
			kinds[idea.what+(idea.object.kind if idea.has("object") else "")] = true
		if need<0.0:
			cold += 1
			acted += int(idea.what=="comfort")
		return idea

class Life extends "res://scripts/world.gd":
	var able = false
	var used = {}
	func seek_comfort(need: float) -> void:
		if able:
			var list = playthings.list.filter(func(o): return STRONG.has(o.kind))
			list.sort_custom(func(a,b): return place.distance_squared_to(a.p)<place.distance_squared_to(b.p))
			var o = list[0]
			used[o.kind] = used.get(o.kind,0)+1
			if o.stage>0:
				go_and(o.p+(place-o.p).normalized()*(o.r+traits.front),{"trick":"sit","seconds":5.0,"wait":9.0})
			else:
				visit(o)
			return
		var idea = Discovery.relief(state,need,playthings.list.filter(playthings.accepts),place)
		var kind = idea.object.kind if idea.has("object") else "procura"
		used[kind] = used.get(kind,0)+1
		super.seek_comfort(need)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var a = OS.get_cmdline_user_args()
	var s = State.new()
	s.species = "ember"
	s.nature = State.BORN["ember"].duplicate()
	var w = Life.new()
	var mind = Mind.new()
	w.able = a[0]=="competente"
	mind.able = w.able
	w.mind = mind
	root.add_child(w)
	w.setup("ember",s)
	w.set_process(false)
	w.rng.seed = int(a[2])
	w.weather = "night"
	if a[1]=="frio":
		w.climate.ground.fill(0.0)
		w.climate.watery.fill(0)
		w.climate.heat.fill(w.climate.air())
	var n = 0
	var good = 0
	var bad = 0.0
	var degrees = 0.0
	var first = -1.0
	for i in range(20*60*10):
		w.step(0.1)
		s.energy = 90
		if a[0]!="completo":
			s.places.clear()
		if a[0]=="esquece":
			s.effects.clear()
		elif a[0] in ["nasce","competente"]:
			for kind in TRUTH:
				s.effects[kind] = {"n":8,"change":TRUTH[kind]}
		if first<0.0 and not Discovery.sayings(s).is_empty():
			first = i/600.0
		if i%10==0 and i>=6000:
			var u = absf(Discovery.unease(w.id,w.skin))
			n += 1
			good += int(u<0.05)
			bad += u
			degrees += w.skin
	print("USO "+JSON.stringify({"modo":a[0],"mundo":a[1],"semente":int(a[2]),"bem":100.0*good/n,"desconforto":bad/n,"graus":degrees/n,"descobriu":first,"decisoes_frio":mind.cold,"agiu":mind.acted,"decisoes":mind.total,"outras":mind.other,"variedade":mind.kinds.size(),"usou":w.used}))
	quit()
