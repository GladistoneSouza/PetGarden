extends RefCounted
# Comportamento: decide o que fazer a seguir. Só escolhe; quem anda é a
# navegação e quem muda o cenário são os objetos vivos.
#
# Ordem das vontades: descansar, cuidar do que precisa dela, pedir comida,
# reagir ao clima, procurar você, e então brincar, explorar ou fazer graça.

const SLEEPY = 30
const RESTED = 90
const HUNGRY = 45

# Quanto cada criatura puxa para cada lado. Os números são pesos do sorteio.
const TEMPER = {
	"spore": {"play":3.0,"explore":3.0,"chase":1.6,"quirk":1.6,"wander":1.4,"seek":0.8},
	"ember": {"play":4.0,"explore":2.4,"chase":0.0,"quirk":2.4,"wander":1.8,"seek":1.0},
	"moss": {"play":2.6,"explore":1.8,"chase":1.2,"quirk":3.0,"wander":1.0,"seek":1.2},
}
# Manias: [truque, duração, frase, balão]
const QUIRKS = {
	"spore": [["stretch",2.2,"está se espreguiçando.",""],["roll",1.6,"deu uma cambalhota!","star"],["sniff",2.0,"está cheirando a grama.","curious"],["dance",2.6,"está dançando sozinho.","note"],["look",2.4,"está olhando em volta.",""]],
	"ember": [["sneeze",1.8,"espirrou uma faísca!","bang"],["tail",2.6,"está correndo atrás do rabo!","star"],["shake",1.1,"se sacudiu todo.",""],["sit",3.0,"está de guarda na montanha.",""],["hop",1.4,"está cheio de energia!","star"],["stretch",2.0,"esticou as asas.",""]],
	"moss": [["sniff",2.4,"está cheirando uma flor.","heart"],["sit",4.0,"está ouvindo a floresta.","note"],["stretch",2.6,"bocejou bem devagar.","sleepy"],["roll",1.8,"rolou na grama!","star"],["look",2.6,"escutou alguma coisa...","curious"]],
}
var recent: Array[String] = []

func decide(world: Node3D) -> Dictionary:
	var rng: RandomNumberGenerator = world.rng
	var state = world.state
	if state.energy<=SLEEPY:
		return {"what":"nap"}
	var needy = world.playthings.needing_care(world.place)
	if not needy.is_empty() and rng.randf()<0.75:
		return {"what":"care","object":needy}
	if state.fullness<HUNGRY and fresh("beg") and rng.randf()<0.7:
		return remember("beg",{"what":"beg"})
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
	if world.swimming:
		pull.quirk = 0.0
	for key in pull:
		if not fresh(key):
			pull[key] *= 0.35
	var choice = draw(rng,pull)
	remember(choice,{})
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
		"chase", "seek":
			return {"what":choice}
	return {"what":"wander"}

func draw(rng: RandomNumberGenerator, pull: Dictionary) -> String:
	var total = 0.0
	for key in pull:
		total += pull[key]
	var roll = rng.randf()*total
	for key in pull:
		roll -= pull[key]
		if roll<=0:
			return key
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
	return world.napping and world.state.energy>=RESTED
