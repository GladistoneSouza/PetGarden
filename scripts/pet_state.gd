extends RefCounted

const Invention = preload("res://scripts/invention.gd")
const Discovery = preload("res://scripts/discovery.gd")
const Looks = preload("res://scripts/looks.gd")
const Keepsakes = preload("res://scripts/keepsakes.gd")
const Cycles = preload("res://scripts/cycles.gd")
const Domestic = preload("res://scripts/domestic.gd")

const SPECIES = ["spore", "ember", "moss", "frost"]
const DEFAULT_NAMES = ["Mochi", "Brasa", "Musgo", "Foxy"]

# As espécies daqui e, depois, os animais domésticos (domestic.gd), que respondem por si.
static func everyone() -> Array:
	return SPECIES+Domestic.PETS.keys()

static func born_as(id: String) -> Dictionary:
	return Domestic.who(id).born if Domestic.is_pet(id) else BORN[id]

static func sex_as(id: String) -> String:
	return Domestic.who(id).sex if Domestic.is_pet(id) else SEXES[id]

var species: String = "spore"
var pet_name: String = "Mochi"
# O indivíduo dentro da espécie: aparência (looks.gd), sexo, jeito de nascença e pais.
var looks: Dictionary = {}
var sex: String = "f"
var cradle: Dictionary = {}
# parents: os nomes no dia do nascimento. origin: como veio parar aqui ("fora", "cria" ou
# "", que é não sei), os identificadores dos pais, que não mudam com o nome, e quando (0 é
# não sei).
var parents: Array = []
var origin: Dictionary = {"how":"","of":[],"when":0}
# Quem é, para os outros moradores: não muda quando troca de nome.
var soul: String = "%08x%08x" % [randi(),randi()]
# Laço com cada um dos outros, de 0 a 1 (company.gd), e o cantinho de dormir da família.
var ties: Dictionary = {}
var nook: String = ""
# O que descobriu que gosta de fazer, de -1 (não liga) a 1 (adora), e quantas vezes fez.
# A primeira impressão pesa muito; depois cada vez conta menos, mas nunca deixa de contar.
var habits: Dictionary = {}
const HABITS = ["play","explore","tour","hunt","chase","perch","quirk","invent","game","home","seek","build","watch","company","tag","call","grow"]
const FIRST_MARK = 0.65
const LAST_MARK = 0.06
const KNOWN = 4
const SEXES = {"spore":"f","ember":"m","moss":"m","frost":"f"}
var fullness: int = 70
var happiness: int = 75
var energy: int = 80
var bond: int = 0
var sleeping: bool = false
# Quanto gosta de cada objeto do seu mundo, e o que já fez crescer nele.
var likes: Dictionary = {}
var grown: Dictionary = {}
# O que a família guardou em casa, cada coisa com a sua história (keepsakes.gd).
var keepsakes: Array = []
# O que a família plantou e as sementes soltas (cycles.gd).
var garden: Array = []
# O que inventou, o gosto por cada movimento e o que já experimentou (invention.gd).
var games: Array = []
var taste: Dictionary = {}
var tried: Array = []
# O que descobriu que esquenta ou esfria: coisas e cantos do mundo (discovery.gd).
var effects: Dictionary = {}
var places: Dictionary = {}
# Até onde a bola costuma ir em cada chão.
var rolls: Dictionary = {}
# Que chão aparece depois de mexer em cada coisa.
var makes: Dictionary = {}
# Quanto rendeu cada jeito de jogar bola, e o lugar onde ela foi mais longe.
var ways: Dictionary = {}
var spot: Dictionary = {}
# Quatro camadas, da mais rápida para a mais lenta:
#   emoção         segundos   balões e caretas (world.gd)
#   humor          minutos    mood: some pela metade a cada 5 min
#   hábitos        horas      likes: o que aprendeu a gostar
#   personalidade  dias       nature: muda um tiquinho por experiência
# A primeira vez de cada coisa marca muito mais do que as repetições, então uma
# experiência excepcional ainda consegue mudar alguém.
const BORN = {
	"spore": {"curious":0.60,"brave":0.45,"social":0.50,"playful":0.50},
	"ember": {"curious":0.55,"brave":0.70,"social":0.40,"playful":0.60},
	"moss": {"curious":0.45,"brave":0.35,"social":0.55,"playful":0.45},
	"frost": {"curious":0.65,"brave":0.50,"social":0.45,"playful":0.60},
}
const MOOD_HALF = 300.0
const MOOD_GAIN = 4.0
const MOOD_LIMIT = 0.30
const NATURE_GAIN = 0.1
const FIRST_TIME = 20.0
var nature: Dictionary = BORN.spore.duplicate()
var mood: Dictionary = {"curious":0.0,"brave":0.0,"social":0.0,"playful":0.0}
# Diário: para cada motivo, quantas vezes aconteceu e quanto mudou o traço.
var diary: Dictionary = {}

# Cinco coisas separadas: idade (age, horas de verdade, contam com o jogo fechado),
# maturidade do corpo (maturity), experiência (diary), personalidade (nature) e,
# no futuro, genética.
# Experiência inédita ajuda a amadurecer, mas com teto: no máximo um quarto da idade.
# Atenção demais não envelhece ninguém; de 72 horas, o mais precoce cai para 58.
const PHASES = ["Filhote","Adolescente"]
const TEEN = 72.0
const ADULT = 336.0
const LESSON = 6.0
const PRECOCIOUS = 0.25
var age: float = 0.0
var seen: float = 0.0
# Maturidade já alcançada antes de existir o teto: ninguém encolhe ao atualizar.
var ripe: float = 0.0

func grow_older(now: float) -> void:
	# Relógio que volta para trás não rejuvenesce ninguém.
	if seen>0.0 and now>seen:
		age += (now-seen)/3600.0
	seen = now

func maturity() -> float:
	return maxf(ripe,age+minf(LESSON*diary.size(),age*PRECOCIOUS))

# Animal doméstico não tem fase: chega adulto e fica assim.
func life_phase() -> int:
	return 1 if maturity()>=TEEN or Domestic.is_pet(species) else 0

func phase_name() -> String:
	return ("Adulta" if sex=="f" else "Adulto") if Domestic.is_pet(species) else PHASES[life_phase()]

func growth() -> float:
	var m = maturity()
	return clampf(m/TEEN if m<TEEN else (m-TEEN)/(ADULT-TEEN),0.0,1.0)

const NAMES = {
	"spore": ["Mochi","Pérola","Coral","Maré","Jujuba","Búzio","Garoa","Lótus","Alga","Bolha","Ametista","Riacho"],
	"ember": ["Brasa","Âmbar","Centelha","Magma","Fagulha","Rubi","Carvão","Cinábrio","Pimenta","Vesúvio","Fênix","Canela"],
	"moss": ["Musgo","Avelã","Broto","Samambaia","Jacarandá","Hera","Sálvia","Ipê","Trevo","Oliva","Cedro","Jade"],
	"frost": ["Foxy","Neve","Aurora","Floco","Geada","Cristal","Nevasca","Luna","Boreal","Opala","Safira","Bruma"]}

func random_name(taken: Array = []) -> String:
	var all: Array = Domestic.who(species).names if Domestic.is_pet(species) else NAMES[species]
	var others = all.filter(func(n): return n!=pet_name and not taken.has(n))
	if others.is_empty():
		others = all
	return others[randi()%others.size()]

# Como nasceu cada traço. Quem veio antes da família nasceu com o jeito da espécie.
func born(trait_name: String) -> float:
	return cradle.get(trait_name,born_as(species)[trait_name])

# Alguém novo da mesma espécie, com jeito próprio desde o berço.
func newcomer(rng: RandomNumberGenerator, his_sex: String, look: Dictionary, taken: Array) -> RefCounted:
	var one = get_script().new()
	one.species = species
	one.sex = his_sex
	one.looks = look
	for key in BORN[species]:
		one.cradle[key] = clampf(BORN[species][key]+rng.randf_range(-0.16,0.16),0.10,0.90)
	one.nature = one.cradle.duplicate()
	one.pet_name = ""
	one.pet_name = one.random_name(taken)
	return one

func live_through(why: String, trait_name: String, amount: float) -> void:
	mood[trait_name] = clampf(mood[trait_name]+amount*MOOD_GAIN,-MOOD_LIMIT,MOOD_LIMIT)
	if not diary.has(why):
		if diary.size()>=60:
			return
		diary[why] = {"trait":trait_name,"times":0,"change":0.0,"last":0}
	var page: Dictionary = diary[why]
	var weight = FIRST_TIME if page.times==0 else 1.0
	var push = amount*NATURE_GAIN*weight
	var now: float = nature[trait_name]
	# Quanto mais perto do extremo, menos muda.
	nature[trait_name] = clampf(now+(push*(1.0-now) if push>0.0 else push*now),0.05,0.95)
	page.times += 1
	page.change += nature[trait_name]-now
	page.last = int(Time.get_unix_time_from_system())

# Como foi fazer aquilo desta vez, de -1 a 1.
func impress(what: String, how: float) -> void:
	if not what in HABITS:
		return
	var h: Dictionary = habits.get(what,{"like":0.0,"times":0})
	var mark = maxf(LAST_MARK,FIRST_MARK/(1.0+0.6*h.times))
	h.like = clampf(h.like+how*mark,-1.0,1.0)
	h.times += 1
	habits[what] = h

# Quanto o gosto multiplica a vontade: de um terço a três vezes. Nada some de vez.
func fondness(what: String) -> float:
	return pow(3.0,habits[what].like) if habits.has(what) else 1.0

# O que mais gosta e o que menos liga, só entre o que já fez bastante.
func leanings() -> Dictionary:
	var known = habits.keys().filter(func(k): return habits[k].times>=KNOWN)
	known.sort_custom(func(a,b): return habits[a].like>habits[b].like)
	return {"loves":known.filter(func(k): return habits[k].like>0.25).slice(0,2),"shrugs":known.filter(func(k): return habits[k].like<-0.25).slice(-1)}

func calm_down(delta: float) -> void:
	var keep = pow(0.5,delta/MOOD_HALF)
	for key in mood:
		mood[key] *= keep

# Como está agora: a personalidade com o humor do momento por cima.
func now_feels(trait_name: String) -> float:
	return clampf(nature[trait_name]+mood[trait_name],0.05,0.95)

func interact(action: String) -> bool:
	if action == "sleep":
		sleeping = not sleeping
		return true
	if sleeping:
		return false
	match action:
		"feed":
			if fullness == 100:
				return false
			fullness = mini(100, fullness + 12)
		"pet":
			happiness = mini(100, happiness + 6)
		"play":
			if energy < 10:
				return false
			energy -= 10
			fullness = maxi(30, fullness - 3)
			happiness = mini(100, happiness + 12)
		_:
			return false
	bond += 1
	return true

func tick() -> void:
	grow_older(Time.get_unix_time_from_system())
	if sleeping:
		energy = mini(100, energy + 8)
	else:
		fullness = maxi(30, fullness - 1) if fullness > 30 else fullness
		energy = maxi(25, energy - 1) if energy > 25 else energy
		happiness = maxi(40, happiness - 1) if happiness > 40 else happiness

func choose_species(id: String) -> bool:
	if not id in everyone():
		return false
	species = id
	return true

func default_name() -> String:
	return Domestic.who(species).name if Domestic.is_pet(species) else DEFAULT_NAMES[SPECIES.find(species)]

func rename(value: String) -> void:
	pet_name = value.strip_edges().left(20)
	if pet_name.is_empty():
		pet_name = default_name()

func snapshot() -> Dictionary:
	return {"version": 1, "renamed": true, "looks": looks.duplicate(), "sex": sex, "cradle": cradle.duplicate(), "parents": parents.duplicate(), "origin": origin.duplicate(true), "soul": soul, "ties": ties.duplicate(), "nook": nook, "habits": habits.duplicate(true), "age": age, "seen": seen, "ripe": ripe, "species": species, "name": pet_name, "fullness": fullness, "happiness": happiness, "energy": energy, "bond": bond, "sleeping": sleeping, "likes": likes.duplicate(), "grown": grown.duplicate(), "keepsakes": keepsakes.duplicate(true), "garden": garden.duplicate(true), "nature": nature.duplicate(), "mood": mood.duplicate(), "diary": diary.duplicate(true), "games": games.duplicate(true), "taste": taste.duplicate(), "tried": tried.duplicate(), "effects": effects.duplicate(true), "places": places.duplicate(), "rolls": rolls.duplicate(true), "makes": makes.duplicate(true), "ways": ways.duplicate(true), "spot": spot.duplicate()}

func restore(data: Variant) -> bool:
	if not data is Dictionary or data.get("version") != 1:
		return false
	var id: Variant = data.get("species", "spore")
	species = id if id is String and id in everyone() else "spore"
	looks = {} if Domestic.is_pet(species) else Looks.safe(species,data.get("looks"))
	sex = data.get("sex") if data.get("sex") in ["f","m"] else sex_as(species)
	cradle = safe_traits(data.get("cradle"),born_as(species),0.05,0.95) if data.get("cradle") is Dictionary and not data["cradle"].is_empty() else {}
	parents = data["parents"].filter(func(n): return n is String and n.length()<=20).slice(0,2) if data.get("parents") is Array else []
	origin = safe_origin(data.get("origin"))
	if data.get("soul") is String and data["soul"].length() in range(4,33):
		soul = data["soul"]
	ties = {}
	if data.get("ties") is Dictionary:
		for who in data["ties"]:
			var much = data["ties"][who]
			if who is String and who.length()<=32 and ties.size()<8 and (much is float or much is int):
				ties[who] = clampf(float(much),0.0,1.0)
	habits = {}
	if data.get("habits") is Dictionary:
		for what in data["habits"]:
			var h = data["habits"][what]
			if what in HABITS and h is Dictionary and (h.get("like") is float or h.get("like") is int):
				habits[what] = {"like":clampf(float(h["like"]),-1.0,1.0),"times":safe_int(h.get("times"),1,1000000000)}
	nook = data["nook"] if data.get("nook") is String and data["nook"].length()<40 else ""
	var stored_name: Variant = data.get("name", "")
	# Faísca agora é o nome guardado para a criatura de trovão.
	if species=="ember" and stored_name is String and stored_name=="Faísca" and not data.has("renamed"):
		stored_name = ""
	rename(stored_name if stored_name is String else "")
	fullness = safe_int(data.get("fullness"), 70, 100)
	happiness = safe_int(data.get("happiness"), 75, 100)
	energy = safe_int(data.get("energy"), 80, 100)
	bond = safe_int(data.get("bond"), 0, 1000000000)
	sleeping = data.get("sleeping", false) == true
	# Quem já vivia aqui antes de existir idade chega adolescente.
	var years = data.get("age",TEEN)
	age = clampf(float(years),0.0,1000000.0) if years is float or years is int else TEEN
	var last = data.get("seen",0.0)
	seen = maxf(0.0,float(last)) if last is float or last is int else 0.0
	likes = safe_counts(data.get("likes"), 50)
	grown = safe_counts(data.get("grown"), 10)
	keepsakes = [] if Domestic.is_pet(species) else Keepsakes.safe(species,data.get("keepsakes"),grown.get("tesouros",0))
	garden = Cycles.safe(data.get("garden"))
	nature = safe_traits(data.get("nature"),born_as(species),0.05,0.95)
	mood = safe_traits(data.get("mood"),{"curious":0.0,"brave":0.0,"social":0.0,"playful":0.0},-MOOD_LIMIT,MOOD_LIMIT)
	effects = Discovery.safe_effects(data.get("effects"))
	places = Discovery.safe_places(data.get("places"))
	rolls = Discovery.safe_rolls(data.get("rolls"))
	makes = Discovery.safe_makes(data.get("makes"))
	ways = Discovery.safe_ways(data.get("ways"))
	spot = Discovery.safe_spot(data.get("spot"))
	games = Invention.safe_games(data.get("games"))
	taste = {}
	if data.get("taste") is Dictionary:
		for m in Invention.MOVES:
			var much = data["taste"].get(m)
			if much is float or much is int:
				taste[m] = clampf(float(much),0.0,1.0)
	tried = data["tried"].filter(func(k): return k is String and k.length()<80).slice(-60) if data.get("tried") is Array else []
	diary = {}
	if data.get("diary") is Dictionary:
		for why in data["diary"]:
			var page = data["diary"][why]
			if why is String and why.length()<60 and diary.size()<60 and page is Dictionary and nature.has(page.get("trait")):
				var change = page.get("change")
				diary[why] = {"trait":page["trait"],"times":safe_int(page.get("times"),1,1000000000),"change":clampf(float(change),-1.0,1.0) if change is float or change is int else 0.0,"last":safe_int(page.get("last"),0,100000000000)}
	# Até a 0.10.0 não havia teto: guarda a maturidade que o save já tinha.
	var before = data.get("ripe",age+LESSON*diary.size())
	ripe = clampf(float(before),0.0,1000000.0) if before is float or before is int else 0.0
	return true

# Onde mais gosta de deitar, quando a diferença já é clara (companion.gd). Vazio: nenhum ainda.
func favorite_corner() -> String:
	var best = ""
	var next = 0
	for key in likes:
		if key.begins_with("canto:"):
			if likes[key]>int(likes.get(best,0)):
				next = int(likes.get(best,0))
				best = key
			else:
				next = maxi(next,likes[key])
	return best.trim_prefix("canto:") if best!="" and likes[best]>=6 and likes[best]>=next+3 else ""

func enjoy(key: String, amount: int) -> void:
	likes[key] = mini(50, int(likes.get(key, 0)) + amount)

static func safe_origin(value: Variant) -> Dictionary:
	if not value is Dictionary or not value.get("how") in ["fora","cria"]:
		return {"how":"","of":[],"when":0}
	var of = value["of"].filter(func(s): return s is String and s.length() in range(4,33)) if value.get("of") is Array else []
	var when = value.get("when")
	return {"how":value["how"],"of":of if of.size()==2 and value["how"]=="cria" else [],"when":int(clampf(float(when),0.0,1e11)) if when is float or when is int else 0}

func safe_counts(value: Variant, maximum: int) -> Dictionary:
	var clean = {}
	if value is Dictionary:
		for key in value:
			if key is String and clean.size() < 64:
				clean[key] = safe_int(value[key], 0, maximum)
	return clean

func safe_int(value: Variant, fallback: int, maximum: int) -> int:
	if not (value is int or value is float):
		return fallback
	return int(clampf(float(value), 0, maximum))

func safe_traits(value: Variant, base: Dictionary, low: float, high: float) -> Dictionary:
	var clean = base.duplicate()
	if value is Dictionary:
		for key in clean:
			var number = value.get(key)
			if number is float or number is int:
				clean[key] = clampf(float(number),low,high)
	return clean
