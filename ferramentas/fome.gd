extends SceneTree
# Medida: 30 minutos de casal sem jogador. Passam fome? Quantas vezes pedem, colhem, dividem?
#   godot --headless --path . --script res://ferramentas/fome.gd -- <espécie> <semente>
const World = preload("res://scripts/world.gd")
const Collection = preload("res://scripts/collection.gd")
func _initialize(): call_deferred("run")
func run():
	var id=OS.get_cmdline_user_args()[0]; var sd=int(OS.get_cmdline_user_args()[1])
	var r=RandomNumberGenerator.new(); r.seed=sd
	var c=Collection.new(); c.pets[id].age=330.0
	var w=World.new(); root.add_child(w); w.set_process(false); w.setup(id,c.pets[id]); w.rng.seed=sd
	w.join(c.welcome(id,r)); await process_frame
	var n={"pediu":0,"comeu":0,"dividiu":0,"guardou":0,"despensa":0,"colheu":0}
	w.happened.connect(func(t):
		if t.contains("frutinha?"): n.pediu+=1
		if t.contains("Nhac"): n.comeu+=1
		if t.contains(" dividiu ") or t.contains(" deu "): n.dividiu+=1
		if t.contains("na despensa."): n.guardou+=1
		if t.contains("da despensa."): n.despensa+=1
		if "pantry" in w and t.contains(w.pantry.food().got): n.colheu+=1)
	var low=100; var sum=0.0; var k=0
	for i in range(18000):
		w.step(.1)
		if i%250==249:
			for s in w.family(): s.tick(); low=mini(low,s.fullness); sum+=s.fullness; k+=1
	print("DADO %s %d media %.0f minimo %d %s" % [id,sd,sum/k,low,n])
	quit()
