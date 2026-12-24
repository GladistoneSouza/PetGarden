extends SceneTree
# Experimento: as criaturas criam de verdade ou só sorteiam? Não precisa de tela.
#   godot --headless --path . --script res://ferramentas/criatividade.gd
# Cada grupo tem 200 vidas iguais no começo, com 400 momentos de brincar cada uma.
#   sozinha      inventa, avalia, pratica e varia, sem ninguém olhando
#   cambalhota   igual, e ganha carinho sempre que brinca de algo com cambalhota
#   pose         igual, e ganha carinho sempre que brinca de algo com pose
#   acaso        controle: junta movimentos ao acaso e guarda os cinco últimos
const State = preload("res://scripts/pet_state.gd")
const Invention = preload("res://scripts/invention.gd")
const KINDS = ["drift","rink","chime","iceblock","dune"]
const LIVES = 200

func _initialize() -> void:
	print("grupo;cambalhota;pose;passos;semelhanca;proprias;variacoes")
	for group in ["sozinha","cambalhota","pose","acaso"]:
		var all = []
		for i in range(LIVES):
			all.append(live(group,i))
		report(group,all)
	quit()

func live(group: String, i: int) -> RefCounted:
	var rng = RandomNumberGenerator.new()
	rng.seed = hash(group)+i*7919
	var s = State.new()
	s.nature = State.BORN.frost.duplicate()
	for n in range(400):
		if group=="acaso":
			var g = {"moves":[],"at":KINDS[rng.randi()%KINDS.size()],"parent":"","joy":0.5,"skill":0.0,"times":1}
			for k in range(2):
				g.moves.append(Invention.MOVES.keys()[rng.randi()%Invention.MOVES.size()])
			s.games.append(g)
			if s.games.size()>Invention.KEEP:
				s.games.pop_front()
			continue
		var game = {}
		if rng.randf()<Invention.eagerness(s):
			game = Invention.imagine(rng,s,KINDS)
		if game.is_empty():
			game = Invention.recall(rng,s)
		if game.is_empty():
			continue
		Invention.finish(s,game)
		if group=="cambalhota" and game.moves.has("roll") or group=="pose" and game.moves.has("sit"):
			Invention.praise(s,game)
	return s

func report(group: String, all: Array) -> void:
	var roll = 0.0; var sit = 0.0; var steps = 0.0; var total = 0.0; var varied = 0.0
	var seen = {}
	for s in all:
		for g in s.games:
			total += 1
			roll += int(g.moves.has("roll"))
			sit += int(g.moves.has("sit"))
			steps += g.moves.size()
			varied += int(g.parent!="")
			var k = Invention.key_of(g)
			seen[k] = seen.get(k,0)+1
	# De duas vidas sorteadas, quanto do repertório é igual.
	var same = 0.0
	for i in range(all.size()):
		var other = all[(i+1)%all.size()].games.map(Invention.key_of)
		for g in all[i].games:
			same += float(other.has(Invention.key_of(g)))/all[i].games.size()/all.size()
	var own = 0.0
	for k in seen:
		own += int(seen[k]==1)
	print("%s;%.0f%%;%.0f%%;%.2f;%.1f%%;%.0f%%;%.0f%%" % [group,100*roll/total,100*sit/total,steps/total,100*same,100*own/total,100*varied/total])
