extends RefCounted
# Ouvidos. Quem faz barulho só solta o som no mundo: não sabe quem ouviu nem o que vai
# acontecer. Cada um que está ao alcance decide por si se ignora, se presta atenção, se
# responde ou se vai ver. Objeto novo entra na conversa com uma linha em LOUD.

const Keepsakes = preload("res://scripts/keepsakes.gd")
# Até quantos metros cada som chega.
const LOUD = {"bell":17.0,"chime":13.0,"roar":18.0,"answer":12.0,"drumcap":8.0,"fountain":12.0,"hoop":8.0,"rink":7.0,"stump":7.0,"leafpile":6.0}
const NAMES = {"bell":"o sino","chime":"os cristais cantando","roar":"o rugido","answer":"a resposta","drumcap":"os pulos no cogumelão","fountain":"o chafariz","hoop":"o bater de asas no arco","rink":"o escorregão no gelo","stump":"a dança no toco","leafpile":"o barulho das folhas"}
# Segundos por metro: quem está longe ouve um pouquinho depois.
const LAG = 0.07
# O mesmo som muitas vezes perde a graça; metade do cansaço some neste tempo.
const REST = 90.0

var world: Node3D
var waves: Array = []
var tired: Dictionary = {}
# Quantas vezes cada reação aconteceu, para os testes e as medições.
var tally: Dictionary = {"ignore":0,"busy":0,"look":0,"answer":0,"come":0}

func setup(owner_world: Node3D) -> void:
	world = owner_world

# O que serve para chamar alguém: alto o bastante para atravessar a ilha.
func callers() -> Array:
	return world.playthings.list.filter(func(o): return LOUD.get(o.kind,0.0)>=12.0 and world.playthings.accepts(o) and not world.taken(o))

func make(what: String, from: Vector2, o: Dictionary = {}) -> void:
	if not LOUD.has(what):
		return
	for i in range(world.bodies.size()):
		if i==world.now or world.of(i,&"mode") in ["sleep","bed"]:
			continue
		var far: float = from.distance_to(world.of(i,&"place"))
		var reach: float = LOUD[what]*(0.6 if world.of(i,&"indoors") else 1.0)
		if far<reach:
			waves.append({"to":i,"by":world.now,"what":what,"from":from,"object":o,"near":1.0-far/reach,"left":0.25+far*LAG})

func step(delta: float) -> void:
	for key in tired:
		tired[key] *= pow(0.5,delta/REST)
	for w in waves:
		w.left -= delta
	var here = waves.filter(func(w): return w.left<=0.0)
	if here.is_empty():
		return
	waves = waves.filter(func(w): return w.left>0.0)
	for w in here:
		world.on_behalf(w.to,func(): hear(w))

func hear(w: Dictionary) -> void:
	if world.mode in ["sleep","bed"]:
		return
	# A orelha levanta sozinha, mesmo de quem não vai parar o que está fazendo.
	world.model.alert = 1.0
	world.heard_at = w.from
	world.heard_left = 2.6
	if not world.company.at_leisure(world.now) or world.state.energy<30:
		tally.busy += 1
		return
	react(w,choose(w))

func wishes(w: Dictionary) -> Dictionary:
	var s = world.state
	var tie: float = world.Company.tie(s,world.company.state_of(w.by))
	var fresh = pow(0.5,tired.get(str(w.to)+w.what,0.0))
	var pull = {"ignore":0.7,"look":(0.3+s.now_feels("curious"))*fresh,"come":(0.4*s.now_feels("curious")+1.5*tie*s.now_feels("social")+0.2)*(0.5+w.near)*fresh*2.0}
	# Resposta não pede outra resposta, senão a conversa não acaba.
	pull["answer"] = 0.0 if w.what=="answer" else 0.9*s.now_feels("social")*fresh
	return pull

func choose(w: Dictionary) -> String:
	var pull = wishes(w)
	return Keepsakes.draw(world.rng,pull.keys(),func(k): return pull[k])

func react(w: Dictionary, how: String) -> void:
	tally[how] += 1
	var key = str(w.to)+w.what
	tired[key] = tired.get(key,0.0)+1.0
	var me: String = world.state.pet_name
	if how=="ignore":
		return
	world.mode = "idle"
	world.route = []
	world.plan = {}
	match how:
		"look":
			world.wait = maxf(world.wait,2.8)
			world.feel("curious")
			world.say(me+" escutou "+NAMES[w.what]+".")
		"answer":
			world.wait = maxf(world.wait,2.6)
			world.feel("note",2.4)
			if world.id=="ember":
				world.roar_left = 1.9
			else:
				world.model.do_trick("hop",1.2)
			world.say(me+" escutou "+NAMES[w.what]+" e respondeu de longe!")
			make("answer",world.place)
		"come":
			world.feel("bang")
			world.say(me+" escutou "+NAMES[w.what]+" e foi ver.")
			world.company.approach(w.by,"call",0.25)
			world.plan["object"] = w.object
			world.plan["what"] = w.what

# Chegou onde o som nasceu. Se quem chamou ainda está ali, os dois se encontram.
func came(plan: Dictionary) -> void:
	var by: int = plan.pal
	var me: String = world.state.pet_name
	var o: Dictionary = plan.get("object",{})
	var there: bool = by<world.bodies.size() and not world.of(by,&"indoors") and world.place.distance_to(world.of(by,&"place"))<world.company.room_for(by)+1.6
	if there:
		world.company.face(by)
		world.company.look_at_pal(by,4.0)
		world.wait = 3.0
		world.feel("heart",2.4)
		var visitor: int = world.now
		world.on_behalf(by,func():
			if world.mode=="idle":
				world.company.look_at_pal(visitor,4.0)
			# Quem chamou descobre que aquilo traz companhia, e passa a usar mais.
			if not o.is_empty():
				world.state.enjoy(o.key,3)
			world.feel("heart",2.4))
		world.company.closer(world.now,by,0.012,"atendeu um chamado")
	var can: bool = not o.is_empty() and world.playthings.accepts(o) and not world.taken(o)
	if can and world.rng.randf()<0.35+0.5*world.state.now_feels("curious"):
		# Aprendeu de onde vem o som: quer fazer também.
		world.state.enjoy(o.key,2)
		if world.visit(o):
			world.say(me+(" quis fazer igual a "+world.company.name_of(by)+"." if there else " descobriu de onde vinha o som."))
	elif there and world.company.tag.is_empty() and world.company.at_leisure(by) and world.state.energy>=35 and world.company.state_of(by).energy>=35 and world.rng.randf()<0.2+0.6*world.state.now_feels("playful"):
		world.company.start_tag(by)
	elif there:
		world.say(me+" veio ao encontro de "+world.company.name_of(by)+".")
	else:
		world.feel("curious")
		world.model.do_trick("look",2.0)
		world.say(me+" chegou, mas não tinha mais ninguém.")
