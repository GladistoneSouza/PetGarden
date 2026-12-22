extends RefCounted
# Comportamento: decide o que fazer a seguir. Só escolhe; quem anda é a
# navegação e quem muda o cenário são os objetos vivos.
#
# Ordem das vontades: descansar, cuidar do que precisa dela, brincar com o que
# gosta, visitar um lugar favorito, passear.

const SLEEPY = 30
const RESTED = 90

func decide(world: Node3D) -> Dictionary:
	var rng: RandomNumberGenerator = world.rng
	if world.state.energy<=SLEEPY:
		return {"what":"nap"}
	var needy = world.playthings.needing_care(world.place)
	if not needy.is_empty() and rng.randf()<0.75:
		return {"what":"care","object":needy}
	var roll = rng.randf()
	if roll<0.42:
		var o = world.playthings.pick(rng)
		if not o.is_empty():
			return {"what":"play","object":o}
	if roll<0.72:
		return {"what":"explore","spot":world.spots[rng.randi()%world.spots.size()]}
	return {"what":"wander"}

# Só acorda sozinha de uma soneca; se foi você que a pôs na cama, ela espera.
func wants_to_wake(world: Node3D) -> bool:
	return world.napping and world.state.energy>=RESTED
