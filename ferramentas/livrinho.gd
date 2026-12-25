extends SceneTree
# O que o livrinho escreve numa vida de verdade: um mundo com casal e filhote, simulado.
#   godot --headless --path . --script res://ferramentas/livrinho.gd -- moss 40 7
# (mundo, minutos de vida, semente e, se quiser, um arquivo para os fatos crus). Imprime as linhas e quantas são de cada tipo.
const Collection = preload("res://scripts/collection.gd")
const World = preload("res://scripts/world.gd")
const Storybook = preload("res://scripts/storybook.gd")
func _initialize(): call_deferred("run")
func run():
	var args = OS.get_cmdline_user_args()
	var id = args[0]
	var dice = RandomNumberGenerator.new()
	dice.seed = int(args[2])
	seed(int(args[2]))
	var c = Collection.new()
	c.pets[id].age = 100.0
	c.welcome(id,dice)
	c.lay(id,dice)
	c.hatch(id,dice)
	var world = World.new()
	root.add_child(world)
	world.setup(id,c.pets[id])
	for one in c.kin[id]: world.join(one)
	world.rng.seed = int(args[2])
	world.process_mode = Node.PROCESS_MODE_DISABLED
	var total = [0]
	var now = int(Time.get_unix_time_from_system())
	var clock = [0.0]
	var raw = []
	world.noted.connect(func(e): total[0] += 1; e.when = now+int(clock[0]); raw.append(e.duplicate()); c.note(id,e))
	world.immerse()
	for i in range(int(float(args[1])*600)):
		clock[0] += 0.1
		world.step(0.1)
	var kinds = {}
	for e in c.books[id]:
		kinds[e.kind] = kinds.get(e.kind,0)+1
		print("%5.1f min  %-10s %s%s" % [(e.when-now)/60.0,e.kind,Storybook.line(e,c.family(id)),"  |  "+e.more if e.more!="" else ""])
	if args.size()>3:
		FileAccess.open(args[3],FileAccess.WRITE).store_string(JSON.stringify(raw))
	# Quantas linhas daria juntando só com a vizinha, para comparar as duas regras.
	var next_to = 0
	var last = {}
	for e in raw:
		if last.is_empty() or ["kind","text","more","who","with"].any(func(k): return e[k]!=last[k]):
			next_to += 1
		last = e
	print("LIVRINHO %s: %d fatos em %s min viraram %d linhas (só com a vizinha, %d) %s" % [id,total[0],args[1],c.books[id].size(),next_to,str(kinds)])
	quit()
