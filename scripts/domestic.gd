extends RefCounted
# Os animais domésticos: um lugar de verdade e quem mora nele. É a única porta entre eles e o
# resto do jogo, que só conhece o nome do lugar e pergunta aqui o que muda. Quem mora ali conta
# o que é dele em WHO, no próprio arquivo.
# Aqui não há fase, ovo, par nem raridade: é um indivíduo só, e ele já chega adulto.
const PETS = {"yard":preload("res://scripts/pandora.gd")}
const PLACES = {"yard":"res://scripts/yard.gd"}

static func is_pet(id: String) -> bool:
	return PETS.has(id)

static func who(id: String) -> Dictionary:
	return PETS[id].WHO

# Carregado só na hora de entrar: o lugar conhece o jogo inteiro, e não o contrário.
static func place(id: String) -> Node3D:
	return load(PLACES[id]).new()
