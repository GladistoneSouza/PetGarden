extends RefCounted
# Descoberta: a criatura aprende, pela própria pele, o que muda o conforto dela.
#
#   coisas    depois de mexer em algo, ela repara se o lugar esquentou ou esfriou
#   lugares   por onde passa, guarda quanto cada canto é mais quente ou mais frio que o ar
#   uso       com frio ou calor, faz o que já descobriu que funciona, ou sai procurando
#
# Ninguém diz a ela que a pedra quente esquenta. Se a lei em climate.gd mudar, o que
# ela aprende muda junto. Tudo fica em state.effects e state.places.

# Faixa em que cada uma se sente bem, em graus.
const COMFORT = {"spore":[20.0,28.0],"ember":[31.0,48.0],"moss":[12.0,25.0],"frost":[-18.0,-6.5]}
const NOTICE = 2.0
const SURE = 2
const CORNERS = 90
const CELL = 2.0
# Nome da coisa na frase "descobriu que ... esquenta".
const THINGS = {"warmstone":"a pedra","spring":"a piscininha","torch":"a tocha","statue":"a estátua","iceblock":"soprar o gelo"}

# Negativo: frio. Positivo: calor. Zero: bem. Um é muito desconforto.
static func unease(species: String, degrees: float) -> float:
	var band = COMFORT[species]
	if degrees<band[0]:
		return maxf(-1.0,(degrees-band[0])/8.0)
	return minf(1.0,maxf(0.0,degrees-band[1])/8.0)

# Média do que sentiu. Devolve true na hora em que a descoberta fica firme.
static func learn(state: RefCounted, kind: String, change: float) -> bool:
	var e: Dictionary = state.effects.get(kind,{"n":0,"change":0.0})
	var knew = knows(state,kind)
	e.n += 1
	# As primeiras vezes pesam mais, e o que muda no mundo ainda pode ser reaprendido.
	e.change += (change-e.change)/minf(e.n,8.0)
	state.effects[kind] = e
	return not knew and knows(state,kind)

static func knows(state: RefCounted, kind: String) -> bool:
	var e = state.effects.get(kind,{})
	return not e.is_empty() and e.n>=SURE and absf(e.change)>=NOTICE

static func corner(p: Vector2) -> String:
	return "%d,%d" % [roundi(p.x/CELL),roundi(p.y/CELL)]

static func remember_place(state: RefCounted, p: Vector2, offset: float) -> void:
	var key = corner(p)
	if absf(offset)<NOTICE:
		# O que voltou ao normal deixa de ser lembrado.
		state.places.erase(key)
		return
	if not state.places.has(key) and state.places.size()>=CORNERS:
		return
	state.places[key] = lerpf(state.places.get(key,offset),offset,0.5)

# O que fazer com frio ou calor. {} quer dizer: não sabe, vai procurar.
static func relief(state: RefCounted, need: float, things: Array, here: Vector2) -> Dictionary:
	var best = {}
	var score = NOTICE
	var wish = -signf(need)
	for o in things:
		if knows(state,o.kind):
			var gain = state.effects[o.kind].change*wish-here.distance_to(o.p)*0.25
			if gain>score:
				score = gain
				best = {"object":o}
	for key in state.places:
		var xy = key.split(",")
		var p = Vector2(int(xy[0]),int(xy[1]))*CELL
		var gain = state.places[key]*wish-here.distance_to(p)*0.25
		if gain>score:
			score = gain
			best = {"place":p}
	return best

# ---------------------------------------------------------------- a bola e o chão
# Ela repara até onde a bola foi em cada tipo de chão e passa a chutar para onde é
# mais divertido. Quanto cada chão segura a bola está em DRAG; ela não lê esta tabela.
const DRAG = {"ice":0.3,"stone":1.6,"water":2.2,"grass":3.0,"sand":6.0,"snow":6.0}
const FLOORS = {"ice":"no gelo","stone":"na pedra","water":"na água","grass":"na grama","sand":"na areia","snow":"na neve"}
const TRIES = 3
const GUESS = 1.2

static func watch_roll(state: RefCounted, floor_kind: String, far: float) -> String:
	var before = best_floor(state)
	var e: Dictionary = state.rolls.get(floor_kind,{"n":0,"far":0.0})
	e.n += 1
	e.far += (far-e.far)/minf(e.n,8.0)
	state.rolls[floor_kind] = e
	var after = best_floor(state)
	return after if after!=before else ""

# O chão onde a bola vai bem mais longe do que em outro que ela também conhece.
static func best_floor(state: RefCounted) -> String:
	var known = state.rolls.keys().filter(func(k): return state.rolls[k].n>=TRIES)
	if known.size()<2:
		return ""
	known.sort_custom(func(a,b): return state.rolls[a].far>state.rolls[b].far)
	return known[0] if state.rolls[known[0]].far>state.rolls[known[-1]].far*1.5 else ""

# Vontade de chutar para um chão. O que não conhece vale um palpite médio.
static func lure(state: RefCounted, floor_kind: String) -> float:
	var e = state.rolls.get(floor_kind,{})
	return exp(minf(4.0,e.far if not e.is_empty() and e.n>=TRIES else GUESS))

# Mexeu em algo e o chão mudou de tipo. Se já era daquele tipo, não dá para concluir nada.
static func watch_floor(state: RefCounted, kind: String, before: String, after: String) -> bool:
	if before==after:
		return false
	var e: Dictionary = state.makes.get(kind,{"floor":after,"n":0})
	if e.floor!=after:
		e = {"floor":after,"n":0}
	e.n += 1
	state.makes[kind] = e
	return e.n==SURE

# Junta duas coisas que descobriu em momentos separados: onde a bola vai longe, e o
# que faz um chão assim. Devolve o objeto que serve, ou {} se falta alguma das duas.
static func prepare(state: RefCounted, things: Array, here: Vector2, reach: float) -> Dictionary:
	var wish = best_floor(state)
	var best = {}
	if wish=="":
		return best
	for o in things:
		var e = state.makes.get(o.kind,{})
		if not e.is_empty() and e.n>=SURE and e.floor==wish and here.distance_to(o.p)<reach:
			reach = here.distance_to(o.p)
			best = o
	return best

# Avaliar a própria ideia: cada jeito de jogar guarda quanto a bola foi longe nele.
const WAYS = {"jogar":"jogar onde a bola caiu","preparar":"fazer a própria pista","levar":"levar a bola ao lugar de sempre"}
const JUDGE = 3

static func judge_way(state: RefCounted, way: String, far: float) -> void:
	var e: Dictionary = state.ways.get(way,{"n":0,"far":0.0})
	e.n += 1
	# Lembra mais dos últimos jogos: se o mundo mudar, a opinião muda junto.
	e.far += (far-e.far)/minf(e.n,10.0)
	state.ways[way] = e

# Sorteia um jeito. O que rende mais pesa mais; o pouco testado ainda ganha chance.
static func choose_way(state: RefCounted, rng: RandomNumberGenerator, options: Array) -> String:
	var top = GUESS
	for way in options:
		if state.ways.get(way,{}).get("n",0)>=JUDGE:
			top = maxf(top,state.ways[way].far)
	var pulls = []
	var total = 0.0
	for way in options:
		var e = state.ways.get(way,{"n":0,"far":0.0})
		var pull = exp(3.0*((e.far if e.n>=JUDGE else top)-top))+0.05
		pulls.append(pull)
		total += pull
	var roll = rng.randf()*total
	for i in range(options.size()):
		roll -= pulls[i]
		if roll<=0.0:
			return options[i]
	return options.back()

# O jeito que rendeu claramente mais do que outro que ela também conhece.
static func best_way(state: RefCounted) -> String:
	var known = state.ways.keys().filter(func(w): return state.ways[w].n>=JUDGE)
	if known.size()<2:
		return ""
	known.sort_custom(func(a,b): return state.ways[a].far>state.ways[b].far)
	return known[0] if state.ways[known[0]].far>state.ways[known[1]].far*1.2 else ""

static func safe_ways(value: Variant) -> Dictionary:
	var clean = {}
	if value is Dictionary:
		for way in value:
			var e = value[way]
			if WAYS.has(way) and e is Dictionary and (e.get("n") is float or e.get("n") is int) and (e.get("far") is float or e.get("far") is int):
				clean[way] = {"n":clampi(int(e.n),0,1000000),"far":clampf(float(e.far),0.0,30.0)}
	return clean

# Onde a bola foi mais longe, para voltar lá.
static func safe_spot(value: Variant) -> Dictionary:
	if value is Dictionary:
		for k in ["x","y","far"]:
			if not (value.get(k) is float or value.get(k) is int) or absf(value[k])>30.0:
				return {}
		return {"x":float(value.x),"y":float(value.y),"far":float(value.far)}
	return {}

static func safe_makes(value: Variant) -> Dictionary:
	var clean = {}
	if value is Dictionary:
		for kind in value:
			var e = value[kind]
			if THINGS.has(kind) and e is Dictionary and FLOORS.has(e.get("floor")) and (e.get("n") is float or e.get("n") is int):
				clean[kind] = {"floor":e.floor,"n":clampi(int(e.n),0,1000000)}
	return clean

static func safe_rolls(value: Variant) -> Dictionary:
	var clean = {}
	if value is Dictionary:
		for kind in value:
			var e = value[kind]
			if FLOORS.has(kind) and e is Dictionary and (e.get("n") is float or e.get("n") is int) and (e.get("far") is float or e.get("far") is int):
				clean[kind] = {"n":clampi(int(e.n),0,1000000),"far":clampf(float(e.far),0.0,30.0)}
	return clean

static func sayings(state: RefCounted) -> Array:
	var list = []
	var floor_kind = best_floor(state)
	if floor_kind!="":
		list.append("a bola vai longe "+FLOORS[floor_kind])
	var way = best_way(state)
	if way!="":
		list.append(WAYS[way]+" rende mais")
	for kind in state.makes:
		if state.makes[kind].n>=SURE and THINGS.has(kind):
			list.append(THINGS[kind]+" muda o chão")
	for kind in state.effects:
		if knows(state,kind) and THINGS.has(kind):
			list.append(THINGS[kind]+(" esquenta" if state.effects[kind].change>0.0 else " esfria"))
	return list

static func safe_effects(value: Variant) -> Dictionary:
	var clean = {}
	if value is Dictionary:
		for kind in value:
			var e = value[kind]
			if THINGS.has(kind) and e is Dictionary and (e.get("n") is float or e.get("n") is int) and (e.get("change") is float or e.get("change") is int):
				clean[kind] = {"n":clampi(int(e.n),0,1000000),"change":clampf(float(e.change),-60.0,60.0)}
	return clean

static func safe_places(value: Variant) -> Dictionary:
	var clean = {}
	if value is Dictionary:
		for key in value:
			var n = value[key]
			var xy = key.split(",") if key is String else []
			if clean.size()<CORNERS and xy.size()==2 and xy[0].is_valid_int() and xy[1].is_valid_int() and absi(int(xy[0]))<8 and absi(int(xy[1]))<8 and (n is float or n is int):
				clean[key] = clampf(float(n),-60.0,60.0)
	return clean
