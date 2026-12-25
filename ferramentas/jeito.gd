extends SceneTree
# Experimento: irmãos com o mesmo nascimento ficam com jeito próprio? Não precisa de tela.
#   godot --headless --path . --script res://ferramentas/jeito.gd -- <espécie> <semente> [modo]
# completo    o jogo como é
# sem_gosto   controle: tudo igual, mas o hábito não muda a vontade
# so_vivido   o hábito só aprende com o que aconteceu, sem a impressão sorteada de decide()
# 45 minutos de vida; o primeiro quinto não conta, e o resto é partido em duas metades.
# Junte as linhas DADO num arquivo e leia com ferramentas/jeito.py.
const World = preload("res://scripts/world.gd")
const State = preload("res://scripts/pet_state.gd")
# Tudo o que o jogo passa a impress() por acontecimento, e não por sorteio.
const LIVED = [0.35,0.5,0.3,0.6,1.0,0.12,-0.3]
class Twin extends "res://scripts/pet_state.gd":
	var way = "completo"
	func fondness(what: String) -> float:
		return 1.0 if way=="sem_gosto" else super(what)
	func impress(what: String, how: float) -> void:
		if way!="so_vivido" or how in LIVED:
			super(what,how)
func _initialize(): call_deferred("run")
func run():
	var id=OS.get_cmdline_user_args()[0]; var seed_of=int(OS.get_cmdline_user_args()[1])
	var s=Twin.new(); if OS.get_cmdline_user_args().size()>2: s.way=OS.get_cmdline_user_args()[2]
	s.species=id; s.nature=State.BORN[id].duplicate(); s.rename(""); s.age=200
	var w=World.new(); root.add_child(w); w.set_process(false); w.setup(id,s); w.rng.seed=seed_of*977+1
	await process_frame
	var half=[{},{}]; var ideas=[{},{}]; var was=""; var last=null; var n=27000
	var t0=Time.get_ticks_msec()
	for i in range(n):
		w.step(.1)
		if i%100==0: s.tick(); s.fullness=maxi(s.fullness,60)
		var h=-1 if i<n/5 else (0 if i<n*3/5 else 1)
		if h>=0:
			if w.mode=="perform" and was!="perform": half[h][w.subject.key]=half[h].get(w.subject.key,0)+1
			if not is_same(w.mind.chances,last): ideas[h][w.mind.last_choice]=ideas[h].get(w.mind.last_choice,0)+1
		last=w.mind.chances; was=w.mode
	print("DADO ",JSON.stringify({"id":id,"seed":seed_of,"obj":half,"ideas":ideas,"nature":s.nature,"habits":s.habits,"likes":s.likes,"games":s.games.map(func(g): return "-".join(g.moves)+"@"+g.at),"ms":Time.get_ticks_msec()-t0}))
	quit()
