extends RefCounted
# Comportamento: decide o que fazer a seguir. Só escolhe; quem anda é a
# navegação e quem muda o cenário são os objetos vivos.
#
# Ordem das vontades: descansar, cuidar do que precisa dela, pedir comida,
# reagir ao clima, procurar você, e então brincar, explorar ou fazer graça.

const Invention = preload("res://scripts/invention.gd")
const Discovery = preload("res://scripts/discovery.gd")
const SLEEPY = 30
# Soneca curta: dois ou três minutos. Com seis, quem parava para olhar só via os dois dormindo.
const RESTED = 78
const HUNGRY = 45

# Quanto cada criatura puxa para cada lado. Os números são pesos do sorteio.
const TEMPER = {
	"spore": {"play":2.4,"explore":1.4,"tour":3.4,"hunt":2.8,"chase":1.0,"quirk":1.3,"wander":0.7,"invent":2.6,"game":1.5,"home":1.0,"seek":0.8},
	"ember": {"play":3.4,"explore":1.4,"tour":2.8,"perch":2.2,"quirk":1.9,"wander":0.8,"invent":2.6,"game":1.5,"home":1.0,"seek":0.9},
	"moss": {"build":3.6,"play":5.0,"explore":1.4,"tour":1.3,"chase":1.0,"quirk":2.2,"wander":0.6,"invent":2.6,"game":1.5,"home":1.0,"seek":1.1},
	"frost": {"play":4.4,"explore":1.6,"tour":2.2,"quirk":2.0,"wander":0.8,"invent":2.6,"game":1.5,"home":1.0,"seek":1.0},
}
# Manias: [truque, duração, frase, balão]
const QUIRKS = {
	"spore": [["stretch",2.2,"está se espreguiçando.",""],["roll",1.6,"deu uma cambalhota!","star"],["sniff",2.0,"está cheirando a grama.","curious"],["dance",2.6,"está dançando sozinho.","note"],["look",2.4,"está olhando em volta.",""]],
	"ember": [["sneeze",1.8,"espirrou uma faísca!",""],["tail",2.6,"está correndo atrás do rabo!","star"],["shake",1.1,"se sacudiu todo.",""],["sit",3.0,"está de guarda na montanha.",""],["hop",1.4,"está cheio de energia!","star"],["stretch",2.0,"esticou as asas.",""]],
	"moss": [["sniff",2.4,"está cheirando uma flor.","heart"],["sit",4.0,"está ouvindo a floresta.","note"],["stretch",2.6,"bocejou bem devagar.","sleepy"],["roll",1.8,"rolou na grama!","star"],["look",2.6,"escutou alguma coisa...","curious"]],
	"frost": [["tail",2.4,"está correndo atrás da própria cauda!","star"],["look",2.4,"escutou a neve estalar...","curious"],["sit",3.2,"está sentada, escutando o vento.","note"],["stretch",2.2,"se espreguiçou toda.",""],["roll",1.7,"rolou na neve!","star"],["hop",1.4,"está saltitando na neve fofa!","star"]],
}
# Que traço da personalidade puxa cada vontade.
const LEANING = {"explore":"curious","tour":"curious","hunt":"brave","perch":"brave","chase":"curious","seek":"social","play":"playful","quirk":"playful","invent":"curious","game":"playful"}
var recent: Array[String] = []
# O último sorteio, para o diário mostrar quanto foi vontade e quanto foi acaso.
var chances: Dictionary = {}
var last_choice: String = ""
# Há quanto tempo escolheu: o seu carinho logo depois ensina o que vale a pena.
var since: float = 99.0

func decide(world: Node3D) -> Dictionary:
	var rng: RandomNumberGenerator = world.rng
	var state = world.state
	if state.energy<=SLEEPY:
		return {"what":"nap"}
	var needy = world.playthings.needing_care(world.place)
	if not needy.is_empty() and rng.randf()<0.75:
		return {"what":"care","object":needy}
	# Com fome, quase sempre se vira sozinho; mas a sua fruta ainda é a preferida, e às
	# vezes ele vem pedir.
	if state.fullness<world.pantry.PECKISH and fresh("beg") and rng.randf()<0.14:
		return remember("beg",{"what":"beg"})
	if not world.meal and not world.treasure and fresh("forage") and rng.randf()<(0.55 if state.fullness<world.pantry.PECKISH else 0.05):
		var food = world.pantry.idea() if state.fullness<world.pantry.PECKISH else {}
		if food.is_empty() and state.fullness>=world.pantry.PECKISH and world.pantry.stock()<world.pantry.ROOM:
			# Sem fome, de vez em quando colhe para guardar.
			var ripe = world.pantry.source()
			food = {} if ripe.is_empty() else {"what":"forage","object":ripe}
		if not food.is_empty():
			return remember("forage",food)
	if state.fullness<HUNGRY and fresh("beg") and rng.randf()<0.7:
		return remember("beg",{"what":"beg"})
	# Frio ou calor: quanto mais incomoda, mais ela faz alguma coisa a respeito.
	var need = Discovery.unease(world.id,world.skin)
	if fresh("comfort") and rng.randf()<absf(need)*0.9:
		return remember("comfort",{"what":"comfort","need":need})
	# Está bem aqui, e lá fora não: dá vontade de ficar mais um pouco.
	if need==0.0 and absf(Discovery.unease(world.id,world.climate.air()))>0.3 and rng.randf()<0.45:
		return remember("cozy",{"what":"cozy"})
	if world.weather=="rain" and rng.randf()<0.40:
		return {"what":"rain"}
	if world.weather=="night" and fresh("stars") and rng.randf()<0.5:
		return remember("stars",{"what":"stars"})
	var pull: Dictionary = TEMPER[world.id].duplicate()
	# Quem é mais apegado procura mais a sua companhia; borboleta não sai na
	# chuva nem à noite.
	pull.seek *= 1.0+minf(state.bond,40)/20.0
	if world.weather!="day" or world.swimming:
		pull.chase = 0.0
	# Com fome, o peixinho fica bem mais interessante.
	if pull.has("hunt"):
		pull.hunt *= 1.0+clampf((85.0-state.fullness)/40.0,0.0,1.2)
	# As experiências mexem no jeito de cada um (veja pet_state.gd).
	for key in LEANING:
		if pull.has(key):
			pull[key] *= 0.4+1.2*state.now_feels(LEANING[key])
	# Inventar puxa mais quem tem pouco repertório ou já domina tudo o que sabe.
	pull.invent *= Invention.eagerness(state)
	if state.games.is_empty():
		pull.game = 0.0
	if world.swimming:
		pull.quirk = 0.0
		pull.invent = 0.0
		pull.game = 0.0
	if world.indoors:
		pull.home = 0.0
	if pull.has("build") and (not world.home.unfinished() or world.anyone(&"carrying") or not world.home.laying.is_empty()):
		pull.build = 0.0
	# Com um ovo no ninho, os dois se revezam para esquentar.
	if world.nest and world.nest.waiting() and not world.swimming:
		pull["nest"] = 2.2*(0.4+1.2*state.now_feels("social"))
	# O ciclo do mundo: plantar e cuidar puxa tanto quanto houver o que fazer.
	pull["grow"] = 0.0 if world.indoors or state.fullness<HUNGRY else world.cycles.pull()*(0.4+1.2*state.now_feels("curious"))
	# E o que dá vontade de fazer com os outros.
	if world.bodies.size()>1:
		world.company.wishes(pull)
	# O gosto de cada um, formado pelo que viveu.
	for key in pull:
		pull[key] *= state.fondness(key)
	for key in pull:
		if not fresh(key):
			pull[key] *= 0.35
	var choice = draw(rng,pull)
	remember(choice,{})
	# Cada vez é uma vez: pode ter sido ótima ou sem graça.
	state.impress(choice,rng.randf_range(-1.0,1.0))
	since = 0.0
	match choice:
		"play":
			var o = world.playthings.pick(rng,recent)
			if not o.is_empty():
				return remember(o.key,{"what":"play","object":o})
		"explore":
			var spots = world.spots.filter(func(s): return fresh(s[0]))
			var spot = spots[rng.randi()%spots.size()]
			return remember(spot[0],{"what":"explore","spot":spot})
		"quirk":
			var list = QUIRKS[world.id].filter(func(q): return fresh(q[0]))
			var quirk = list[rng.randi()%list.size()]
			return remember(quirk[0],{"what":"quirk","quirk":quirk})
		"invent":
			var idea = Invention.imagine(rng,state,world.game_kinds())
			if not idea.is_empty():
				return {"what":"invent","game":idea}
		"game":
			var known = Invention.recall(rng,state)
			if world.game_kinds().has(known.get("at","")):
				return {"what":"game","game":known}
		"chase", "seek", "tour", "hunt", "perch", "home", "build", "nest", "watch", "company", "tag", "call", "grow":
			return {"what":choice}
	return {"what":"wander"}

func draw(rng: RandomNumberGenerator, pull: Dictionary) -> String:
	var total = 0.0
	for key in pull:
		total += pull[key]
	var roll = rng.randf()*total
	chances = {}
	for key in pull:
		chances[key] = pull[key]/total
	for key in pull:
		roll -= pull[key]
		if roll<=0:
			last_choice = key
			return key
	last_choice = "wander"
	return "wander"

# Memória curta: o que acabou de fazer perde a graça por um tempo.
func fresh(what: String) -> bool:
	return not recent.has(what)

func remember(what: String, idea: Dictionary) -> Dictionary:
	recent.append(what)
	while recent.size()>4:
		recent.pop_front()
	return idea

# Só acorda sozinha de uma soneca; se foi você que a pôs na cama, ela espera.
func wants_to_wake(world: Node3D) -> bool:
	return world.napping and world.nap_left<=0.0 and world.state.energy>=RESTED
