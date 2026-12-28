extends RefCounted
# Todas as criaturas da galeria, cada uma com o próprio progresso.

const State = preload("res://scripts/pet_state.gd")
const Storybook = preload("res://scripts/storybook.gd")
const SAVE_PATH = "user://pet_garden.json"
# O primeiro de cada mundo. Quem veio depois está em "kin", na ordem de chegada.
var pets: Dictionary = {}
var kin: Dictionary = {}
# O ovo no ninho de cada mundo; vazio quando não há.
var eggs: Dictionary = {}
# Quando você esteve em cada mundo pela última vez.
var visited: Dictionary = {}
# O livrinho de cada mundo (storybook.gd).
var books: Dictionary = {}
const ROOM = 3
# Ninguém chega no primeiro minuto de vida de um mundo novo.
const SETTLED = 1.0

func _init() -> void:
	reset()

func reset() -> void:
	pets.clear()
	kin.clear()
	eggs.clear()
	visited.clear()
	books.clear()
	for id in State.everyone():
		var pet = State.new()
		pet.species = id
		pet.nature = State.born_as(id).duplicate()
		pet.sex = State.sex_as(id)
		kin[id] = []
		eggs[id] = {}
		books[id] = []
		pet.origin.how = "fora"
		pet.rename("")
		pets[id] = pet

func family(id: String) -> Array:
	return [pets[id]]+kin[id]

func names(id: String) -> Array:
	return family(id).map(func(s): return s.pet_name)

# O par chega já com a idade de quem morava sozinho. Animal doméstico não ganha par.
func welcome(id: String, rng: RandomNumberGenerator) -> RefCounted:
	var first = pets[id]
	if not kin[id].is_empty() or first.age<SETTLED or State.Domestic.is_pet(id):
		return null
	var sex = "m" if first.sex=="f" else "f"
	var one = first.newcomer(rng,sex,State.Looks.companion(rng,sex),names(id))
	one.age = first.age
	one.ripe = first.ripe
	one.seen = first.seen
	one.origin = {"how":"fora","of":[],"when":int(Time.get_unix_time_from_system())}
	kin[id].append(one)
	return one

# O ovo não nasce de ninguém: o mundo o deixa no ninho quando há dois crescidos para
# cuidar dele. Quem vem dentro já está decidido, e a casca dá uma pista.
const HATCH = 24.0
const WARMTH = 12.0

# Horas desde a sua última visita. Zero na primeira, ou se o relógio voltou.
func away(id: String, now: float) -> float:
	return maxf(0.0,(now-visited[id])/3600.0) if visited.has(id) else 0.0

func can_lay(id: String) -> bool:
	return kin[id].size()==1 and eggs[id].is_empty() and family(id).all(func(s): return s.life_phase()>0)

func lay(id: String, rng: RandomNumberGenerator) -> Dictionary:
	var two = family(id)
	eggs[id] = {"look":State.Looks.newborn(rng,id,two[0].looks,two[1].looks),"sex":"f" if rng.randf()<0.5 else "m","age":0.0,"warm":0.0,"seen":Time.get_unix_time_from_system()}
	return eggs[id]

static func ready_part(egg: Dictionary) -> float:
	return clampf((egg.age+minf(egg.warm,WARMTH))/HATCH,0.0,1.0)

func grow_egg(id: String, now: float) -> void:
	var egg = eggs[id]
	if egg.is_empty():
		return
	if now>egg.seen:
		egg.age += (now-egg.seen)/3600.0
	egg.seen = now

func hatch(id: String, rng: RandomNumberGenerator) -> RefCounted:
	var egg = eggs[id]
	var one = pets[id].newcomer(rng,egg.sex,egg.look,names(id))
	one.parents = names(id).slice(0,2)
	one.origin = {"how":"cria","of":family(id).slice(0,2).map(func(s): return s.soul),"when":int(Time.get_unix_time_from_system())}
	one.seen = Time.get_unix_time_from_system()
	kin[id].append(one)
	eggs[id] = {}
	return one

# ---------------------------------------------------------------- a árvore

# Até a 0.27.0 o save não dizia de onde cada um veio. Os dois primeiros sempre vieram de
# fora, e só o terceiro pode ter nascido aqui. Qualquer coisa fora disso fica sem origem:
# é melhor dizer que não sabe do que inventar uma família.
func trace(id: String) -> void:
	var all = family(id)
	for i in range(all.size()):
		var one = all[i]
		if one.origin.how!="":
			continue
		if i<2 and one.parents.is_empty():
			one.origin = {"how":"fora","of":[],"when":0}
		elif i==2 and one.parents.size()==2 and all[0].parents.is_empty() and all[1].parents.is_empty():
			one.origin = {"how":"cria","of":[all[0].soul,all[1].soul],"when":0}

func origin_of(_id: String, one: RefCounted) -> String:
	return one.origin.how

# Só os pais que ainda moram aqui; de quem se foi resta o nome, em parents.
func parents_of(id: String, one: RefCounted) -> Array:
	var found = []
	for soul in one.origin.of:
		found.append_array(family(id).filter(func(s): return s!=one and s.soul==soul))
	return found

# 1 para quem veio de fora, e um a mais do que os pais para quem nasceu aqui. 0 é não sei.
func generation(id: String, one: RefCounted) -> int:
	if one.origin.how!="cria":
		return 1 if one.origin.how=="fora" else 0
	return 1+parents_of(id,one).reduce(func(top,s): return maxi(top,generation(id,s)),1)

func note(id: String, event: Dictionary) -> void:
	Storybook.add(books[id],event)

func tick() -> void:
	for id in pets:
		for one in family(id):
			one.tick()
		grow_egg(id,Time.get_unix_time_from_system())

func snapshot() -> Dictionary:
	var data = {}
	var more = {}
	var pages = {}
	for id in pets:
		pages[id] = Storybook.lean(books[id])
		data[id] = pets[id].snapshot()
		more[id] = kin[id].map(func(s): return s.snapshot())
	return {"version": 2, "pets": data, "kin": more, "eggs": eggs.duplicate(true), "visited": visited.duplicate(), "books": pages}

func restore(data: Variant) -> bool:
	if not data is Dictionary:
		return false
	# Saves da 0.1/0.2 tinham um único pet: ele vira o dono do habitat da sua espécie.
	if data.get("version") == 1:
		var old = State.new()
		if not old.restore(data):
			return false
		reset()
		if old.species != "spore" and old.pet_name == "Mochi":
			old.rename("")
		pets[old.species] = old
		trace(old.species)
		return true
	if data.get("version") != 2 or not data.get("pets") is Dictionary:
		return false
	reset()
	for id in pets:
		var entry: Variant = data["pets"].get(id)
		if entry is Dictionary:
			entry["species"] = id
			pets[id].restore(entry)
			# Quem é o primeiro do mundo veio de fora, mesmo num save estragado.
			pets[id].origin.how = "fora"
			pets[id].origin.of = []
		elif State.Domestic.is_pet(id):
			# Save de antes dela: chega hoje, e o livrinho conta.
			pets[id].origin.when = int(Time.get_unix_time_from_system())
		var more = data["kin"].get(id) if data.get("kin") is Dictionary else null
		if more is Array and not State.Domestic.is_pet(id):
			for one in more:
				if one is Dictionary and kin[id].size()<ROOM-1:
					one["species"] = id
					var relative = State.new()
					if relative.restore(one):
						kin[id].append(relative)
		if data.get("eggs") is Dictionary and kin[id].size()==1:
			eggs[id] = safe_egg(id,data["eggs"].get(id))
		var last = data["visited"].get(id) if data.get("visited") is Dictionary else null
		if last is float or last is int:
			visited[id] = maxf(0.0,float(last))
		books[id] = Storybook.safe(data["books"].get(id) if data.get("books") is Dictionary else null)
		trace(id)
	return true

func safe_egg(id: String, value: Variant) -> Dictionary:
	if not value is Dictionary or value.is_empty():
		return {}
	var egg = {"look":State.Looks.safe(id,value.get("look")),"sex":"m" if value.get("sex")=="m" else "f"}
	for key in ["age","warm","seen"]:
		var n = value.get(key)
		egg[key] = maxf(0.0,float(n)) if n is float or n is int else 0.0
	if egg.seen==0.0:
		egg.seen = Time.get_unix_time_from_system()
	return egg

func save(path: String = SAVE_PATH) -> bool:
	var file = FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(snapshot()))
	file.flush()
	file.close()
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(path + ".tmp"), ProjectSettings.globalize_path(path)) == OK

func load_save(path: String = SAVE_PATH) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var parser = JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK:
		return false
	return restore(parser.data)
