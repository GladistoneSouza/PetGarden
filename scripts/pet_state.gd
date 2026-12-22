extends RefCounted

const SPECIES = ["spore", "ember", "moss"]
const DEFAULT_NAMES = ["Mochi", "Faísca", "Musgo"]
var species: String = "spore"
var pet_name: String = "Mochi"
var fullness: int = 70
var happiness: int = 75
var energy: int = 80
var bond: int = 0
var sleeping: bool = false
# Quanto gosta de cada objeto do seu mundo, e o que já fez crescer nele.
var likes: Dictionary = {}
var grown: Dictionary = {}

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
	if sleeping:
		energy = mini(100, energy + 4)
	else:
		fullness = maxi(30, fullness - 1) if fullness > 30 else fullness
		energy = maxi(25, energy - 1) if energy > 25 else energy
		happiness = maxi(40, happiness - 1) if happiness > 40 else happiness

func choose_species(id: String) -> bool:
	if not SPECIES.has(id):
		return false
	species = id
	return true

func default_name() -> String:
	return DEFAULT_NAMES[SPECIES.find(species)]

func rename(value: String) -> void:
	pet_name = value.strip_edges().left(20)
	if pet_name.is_empty():
		pet_name = default_name()

func snapshot() -> Dictionary:
	return {"version": 1, "species": species, "name": pet_name, "fullness": fullness, "happiness": happiness, "energy": energy, "bond": bond, "sleeping": sleeping, "likes": likes.duplicate(), "grown": grown.duplicate()}

func restore(data: Variant) -> bool:
	if not data is Dictionary or data.get("version") != 1:
		return false
	var id: Variant = data.get("species", "spore")
	species = id if id is String and SPECIES.has(id) else "spore"
	var stored_name: Variant = data.get("name", "")
	rename(stored_name if stored_name is String else "")
	fullness = safe_int(data.get("fullness"), 70, 100)
	happiness = safe_int(data.get("happiness"), 75, 100)
	energy = safe_int(data.get("energy"), 80, 100)
	bond = safe_int(data.get("bond"), 0, 1000000000)
	sleeping = data.get("sleeping", false) == true
	likes = safe_counts(data.get("likes"), 50)
	grown = safe_counts(data.get("grown"), 10)
	return true

func enjoy(key: String, amount: int) -> void:
	likes[key] = mini(50, int(likes.get(key, 0)) + amount)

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
