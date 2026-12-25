extends RefCounted
# Criatividade: a criatura inventa brincadeiras juntando movimentos e lugares.
#
#   combinar     junta movimentos que já sabe com algo do mundo dela
#   variar       mexe em uma brincadeira que já domina: troca, ou acrescenta um passo
#   avaliar      cada uma tem o próprio gosto; o que não agrada é esquecido
#   praticar     repetir melhora; dominada, a brincadeira perde a graça e pede variação
#
# Só mexe em state.games, state.taste e state.tried. Nada aqui depende de tela, então
# o experimento em ferramentas/criatividade.gd roda centenas de vidas em segundos.

# duração, energia, quanto gira, nome no começo, nome no meio
const MOVES = {
	"hop": [1.4,0.9,0.0,"Pulo","pulo"],
	"roll": [1.7,0.8,0.8,"Cambalhota","cambalhota"],
	"dance": [2.4,0.7,0.4,"Dança","dança"],
	"tail": [2.2,1.0,1.0,"Rodopio","rodopio"],
	"shake": [1.1,0.6,0.2,"Tremelique","tremelique"],
	"stretch": [2.0,0.2,0.0,"Esticada","esticada"],
	"look": [2.0,0.1,0.3,"Espiada","espiada"],
	"sit": [2.2,0.0,0.0,"Pose","pose"],
}
# Onde acontece, pelo tipo de objeto.
const PLACES = {
	"drift":"na neve","rink":"na beira do gelo","chime":"dos cristais","iceblock":"da escultura","dune":"do montinho",
	"statue":"da estátua","torch":"da tocha","spring":"da fonte termal","geode":"da pedra brilhante","warmstone":"da pedra quente","bell":"do sino","hoop":"do arco",
	"sprout":"das flores","log":"do tronco","veggie":"da horta","leafpile":"das folhas","stump":"do toco","arch":"da trepadeira",
	"sporebed":"dos esporos","clam":"da concha","fountain":"do chafariz","drumcap":"do cogumelo"}
const KEEP = 5
const LONGEST = 4
const PLEASING = 0.52
const MASTERED = 0.8

static func key_of(game: Dictionary) -> String:
	return "-".join(game.moves)+"@"+game.at

static func title(game: Dictionary) -> String:
	var words = MOVES[game.moves[0]][3]
	if game.moves.size()>1:
		var rest = []
		for i in range(1,game.moves.size()):
			rest.append(MOVES[game.moves[i]][4])
		words += (", "+", ".join(rest.slice(0,-1)) if rest.size()>1 else "")+" e "+rest.back()
	return words+" "+PLACES.get(game.at,"do lugar")

# Uma ideia nova, ainda não experimentada. Vazia se não veio nenhuma.
static func imagine(rng: RandomNumberGenerator, state: RefCounted, kinds: Array) -> Dictionary:
	if kinds.is_empty():
		return {}
	var known = state.games.filter(func(g): return g.skill>=MASTERED)
	for attempt in range(12):
		var game: Dictionary
		if not known.is_empty() and rng.randf()<0.6:
			# Quem domina uma brincadeira mexe nela.
			var parent = known[rng.randi()%known.size()]
			game = {"moves":parent.moves.duplicate(),"at":parent.at,"parent":title(parent)}
			var change = rng.randf()
			if change<0.45 and game.moves.size()<LONGEST:
				game.moves.insert(rng.randi()%(game.moves.size()+1),pick_move(rng,state))
			elif change<0.80:
				game.moves[rng.randi()%game.moves.size()] = pick_move(rng,state)
			else:
				game.at = kinds[rng.randi()%kinds.size()]
		else:
			game = {"moves":[pick_move(rng,state),pick_move(rng,state)],"at":kinds[rng.randi()%kinds.size()],"parent":""}
		var twice = false
		for i in range(1,game.moves.size()):
			twice = twice or game.moves[i]==game.moves[i-1]
		if not twice and not state.tried.has(key_of(game)):
			game.merge({"joy":0.0,"skill":0.0,"times":0})
			return game
	return {}

# O gosto puxa, mas nunca proíbe: sempre pode sair algo inesperado.
static func pick_move(rng: RandomNumberGenerator, state: RefCounted) -> String:
	var total = 0.0
	for m in MOVES:
		total += 0.25+taste_for(state,m)
	var roll = rng.randf()*total
	for m in MOVES:
		roll -= 0.25+taste_for(state,m)
		if roll<=0.0:
			return m
	return "hop"

static func taste_for(state: RefCounted, move: String) -> float:
	return float(state.taste.get(move,0.5))

# Tenta repetir a brincadeira de outra. Nem sempre sai igual: às vezes um movimento vira
# outro, do jeito de quem imita. Vazia se não há nada novo para aprender.
static func imitate(rng: RandomNumberGenerator, state: RefCounted, other: RefCounted) -> Dictionary:
	if other.games.is_empty():
		return {}
	var seen = other.games[rng.randi()%other.games.size()]
	var game = {"moves":seen.moves.duplicate(),"at":seen.at,"parent":title(seen),"joy":0.0,"skill":0.0,"times":0}
	if rng.randf()<0.40:
		var i = rng.randi()%game.moves.size()
		var move = pick_move(rng,state)
		if (i==0 or game.moves[i-1]!=move) and (i==game.moves.size()-1 or game.moves[i+1]!=move):
			game.moves[i] = move
	if state.tried.has(key_of(game)) or state.games.any(func(g): return key_of(g)==key_of(game)):
		return {}
	return game

# Quanto agrada a esta criatura: energia que combina com ela, surpresa e gosto.
static func judge(state: RefCounted, game: Dictionary) -> float:
	var energy = 0.0
	var liked = 0.0
	for m in game.moves:
		energy += MOVES[m][1]/game.moves.size()
		liked += taste_for(state,m)/game.moves.size()
	var turn = 0.0
	for i in range(1,game.moves.size()):
		turn += absf(MOVES[game.moves[i]][1]-MOVES[game.moves[i-1]][1])/(game.moves.size()-1)
	var fits = 1.0-absf(energy-state.now_feels("playful"))
	var surprise = 1.0-absf(turn-state.now_feels("curious"))
	return clampf(0.30*fits+0.25*surprise+0.25*liked+0.20*newness(state,game),0.0,1.0)

# Distância até a brincadeira mais parecida que ela já guarda.
static func newness(state: RefCounted, game: Dictionary) -> float:
	var least = 1.0
	for g in state.games:
		if key_of(g)==key_of(game):
			continue
		var shared = 0
		for m in game.moves:
			shared += int(g.moves.has(m))
		least = minf(least,1.0-0.8*shared/game.moves.size()-(0.2 if g.at==game.at else 0.0))
	return least

# Terminou de brincar. Devolve "nova", "esquecida", "dominou" ou "".
static func finish(state: RefCounted, game: Dictionary) -> String:
	var first = game.times==0
	var before: float = game.skill
	game.times += 1
	game.skill = minf(1.0,game.skill+0.22*(1.0-game.skill))
	if first:
		game.joy = judge(state,game)
		state.tried.append(key_of(game))
		while state.tried.size()>60:
			state.tried.pop_front()
		if game.joy<PLEASING:
			return "esquecida"
		state.games.append(game)
		if state.games.size()>KEEP:
			# Sai a que menos agrada, nunca a que acabou de nascer.
			var least = 0
			for i in range(1,state.games.size()-1):
				if state.games[i].joy<state.games[least].joy:
					least = i
			state.games.remove_at(least)
		return "nova"
	# A graça vai passando devagar conforme fica fácil.
	game.joy = maxf(0.2,game.joy-0.02*game.skill)
	return "dominou" if before<MASTERED and game.skill>=MASTERED else ""

# Carinho logo depois ensina: gosta mais dela e dos movimentos que a formam.
static func praise(state: RefCounted, game: Dictionary) -> void:
	game.joy = minf(1.0,game.joy+0.20)
	for m in game.moves:
		state.taste[m] = minf(1.0,taste_for(state,m)+0.05)
	# Uma ideia que ela ia esquecer pode ser salva pelo seu carinho.
	if game.joy>=PLEASING and state.games.size()<KEEP and not state.games.any(func(g): return key_of(g)==key_of(game)):
		state.games.append(game)

# Vontade de repetir: o que agrada e ainda dá para melhorar.
static func recall(rng: RandomNumberGenerator, state: RefCounted) -> Dictionary:
	var total = 0.0
	for g in state.games:
		total += g.joy*(1.15-g.skill)
	var roll = rng.randf()*total
	for g in state.games:
		roll -= g.joy*(1.15-g.skill)
		if roll<=0.0:
			return g
	return {}

static func safe_games(value: Variant) -> Array:
	var clean = []
	if value is Array:
		for g in value:
			if clean.size()>=KEEP or not g is Dictionary or not g.get("moves") is Array or not PLACES.has(g.get("at")):
				continue
			var moves = g.moves.filter(func(m): return m is String and MOVES.has(m))
			if moves.size()<2 or moves.size()!=g.moves.size() or moves.size()>LONGEST:
				continue
			var fine = {"moves":moves,"at":g.at,"parent":str(g.get("parent","")).left(90)}
			for k in ["joy","skill"]:
				var n = g.get(k)
				fine[k] = clampf(float(n),0.0,1.0) if n is float or n is int else 0.5
			var times = g.get("times")
			fine.times = maxi(1,int(times)) if times is float or times is int else 1
			clean.append(fine)
	return clean

# De 0 a 1: quanto tem vontade de criar. Alta com pouco repertório; volta a subir
# quando o que ela sabe ficou fácil demais.
static func eagerness(state: RefCounted) -> float:
	if state.games.size()<KEEP:
		return 0.6
	var easy = 0.0
	for g in state.games:
		easy += float(g.skill>=MASTERED)/state.games.size()
	return 0.15+0.45*easy
