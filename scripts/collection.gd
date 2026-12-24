extends RefCounted
# Todas as criaturas da galeria, cada uma com o próprio progresso.

const State = preload("res://scripts/pet_state.gd")
const SAVE_PATH = "user://pet_garden.json"
var pets: Dictionary = {}

func _init() -> void:
	reset()

func reset() -> void:
	pets.clear()
	for id in State.SPECIES:
		var pet = State.new()
		pet.species = id
		pet.nature = State.BORN[id].duplicate()
		pet.rename("")
		pets[id] = pet

func tick() -> void:
	for id in pets:
		pets[id].tick()

func snapshot() -> Dictionary:
	var data = {}
	for id in pets:
		data[id] = pets[id].snapshot()
	return {"version": 2, "pets": data}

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
		return true
	if data.get("version") != 2 or not data.get("pets") is Dictionary:
		return false
	reset()
	for id in pets:
		var entry: Variant = data["pets"].get(id)
		if entry is Dictionary:
			entry["species"] = id
			pets[id].restore(entry)
	return true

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
