extends SceneTree

const State = preload("res://scripts/pet_state.gd")
const Collection = preload("res://scripts/collection.gd")
const World = preload("res://scripts/world.gd")
const Invention = preload("res://scripts/invention.gd")
const Discovery = preload("res://scripts/discovery.gd")
var failures := 0
var checks := 0

func check(condition: bool, description: String) -> void:
	checks += 1
	if condition:
		print("PASS: "+description)
	else:
		failures += 1
		printerr("FAIL: "+description)

func _initialize() -> void:
	call_deferred("run")

func until(world: Node, seconds: float, done: Callable) -> bool:
	for i in range(int(seconds/0.05)):
		world.step(0.05)
		if done.call():
			return true
	return false

const PARTS = ["base","company","spore","ember","moss","frost","app","family_spore","family_ember","family_moss","family_frost","yard","pandora","companion","domestic"]

func run() -> void:
	# Sem argumentos, roda tudo. Com partes (base, spore, ember, moss, frost, app), só elas:
	# assim tests/rodar.sh roda uma parte por processo.
	var parts = OS.get_cmdline_user_args()
	if parts.is_empty():
		parts = PARTS
	for part in parts:
		if not part in PARTS:
			check(false,"unknown test part "+part)
		if part=="base":
			test_state()
			test_nature()
			test_collection()
			test_relatives()
			test_habits()
			test_keepsakes()
			test_book()
			test_origins()
			test_old_saves()
			test_horns()
			test_skins()
			test_sprouts()
			test_heritage()
			test_invention()
			test_discovery()
		elif part=="company":
			await test_company()
		elif part=="app":
			await test_app()
		elif part=="yard":
			test_yard()
		elif part=="companion":
			test_companion()
		elif part=="domestic":
			test_guest()
			await test_doorstep()
		elif part=="pandora":
			await test_pandora()
		elif part.begins_with("family_"):
			await test_family(part.trim_prefix("family_"))
		elif part in PARTS:
			await test_world(part)
	print("CHECKS: %d; FAILURES: %d" % [checks,failures])
	quit(1 if failures else 0)

# Da base do chifre até a ponta mais distante. No filhote, o chifre faz parte da
# malha da cabeça: conta só o que fica acima dela e fora da crista central.
func horn_reach(mesh: Mesh, base: Vector3, cub: bool) -> float:
	var far = 0.0
	for v in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if not cub or (v.y>0.60 and v.x>0.12):
			far = maxf(far,v.distance_to(base))
	return far

# O que cada uma já sabe fazer. Só cresce: mexer no visual não autoriza tirar nada
# daqui (docs/patrimonio.md). Capacidade nova entra na lista; nenhuma sai sem o dono pedir.
const HERITAGE = {
	"spore":{"can":["swim","spores","bounce","dig"],"objects":["sporebed","clam","fountain","drumcap","dune"],"habits":["stretch","roll","sniff","dance","look"]},
	"ember":{"can":["fire","claw","ring","dig","loop"],"objects":["statue","warmstone","torch","spring","geode","bell","dune","hoop"],"habits":["sneeze","tail","shake","sit","hop","stretch"]},
	"moss":{"can":["growth","bounce","ring","spin"],"objects":["sprout","log","veggie","arch","leafpile","stump","bell"],"habits":["sniff","sit","stretch","roll","look"]},
	"frost":{"can":["pounce","dig","slide","ring","freeze"],"objects":["rink","drift","dune","chime","iceblock"],"habits":["tail","look","sit","stretch","roll","hop"]},
}
const MOVES_KNOWN = ["hop","roll","dance","tail","shake","stretch","look","sit"]

func test_heritage() -> void:
	var toys = load("res://scripts/playthings.gd")
	var habits = load("res://scripts/behavior.gd")
	for id in HERITAGE:
		var has = {"can":toys.CAN[id],"objects":toys.LAYOUT[id].map(func(d): return d[0]),"habits":habits.QUIRKS[id].map(func(q): return q[0])}
		for what in has:
			var lost = HERITAGE[id][what].filter(func(x): return not x in has[what])
			check(lost.is_empty(),"%s keeps all its %s %s" % [id,what,lost if lost else ""])
	# Cada bioma tem o seu: comida, transformação do lugar, achados, brinquedos e abrigo.
	var World_ = load("res://scripts/world.gd")
	for id in HERITAGE:
		var mine = HERITAGE[id].objects
		var others = HERITAGE.keys().filter(func(x): return x!=id)
		var only = mine.filter(func(o): return others.all(func(x): return not o in HERITAGE[x].objects))
		var lasting = mine.filter(func(o): return toys.KINDS[o].lasts<=0.0)
		check(World_.Pantry.FOOD[id].from in only and only.size()>=3 and lasting.size()>=1 and World_.Keepsakes.KINDS[id].size()==5 and World_.Home.PLANS.has(id),"%s has a world of its own (only there: %s)" % [id,only])
	check(MOVES_KNOWN.all(func(m): return Invention.MOVES.has(m)),"every move for inventing games is still there")

func test_skins() -> void:
	var m = load("res://scripts/pet_model.gd").new()
	for name in ["ember_head","ember0_body","spore_head","moss_body","frost0_head","ember_horn","spore_shell"]:
		var mat = m.skin(name)
		check(["base","cover"].all(func(p): return mat.get_shader_parameter(p).get_image().has_mipmaps()),name+" has fine relief that stays calm from afar")
	check(m.skin("ember_leg")==m.skin("ember0_leg") and m.skin("ember_leg")!=m.skin("ember_body"),"each region has its own skin, the same in both phases")
	check(["ember","moss","frost","spore"].all(func(id): return m.SKIN[id].get("base","escama")=="escama"),"every species has scales underneath")
	check(load("res://models/statue.res").surface_get_array_index_len(0)/3<26000,"the statue is light enough to repeat")
	m.free()

# Cogumelos, rochas, ramos e cristais: quase nada no recém-nascido, todos no crescido,
# sem encolher nem sumir, nem na troca de corpo.
func test_sprouts() -> void:
	var m = load("res://scripts/pet_model.gd").new()
	root.add_child(m)
	m.set_process(false)
	for id in ["spore","ember","moss","frost"]:
		var last = []
		var steady = true
		var counts = []
		for age in [[0,0.0],[0,0.5],[0,1.0],[1,0.0],[1,0.4],[1,1.0]]:
			m.build(id,age[0],age[1])
			var sizes = m.sprouts.map(func(s): return s.node.scale.y if s.node.visible else 0.0)
			for i in range(last.size()):
				steady = steady and sizes[i]>=last[i]-0.0001
			last = sizes
			counts.append(sizes.count(0.0))
		check(counts[0]==m.SPROUTS[id].size() and counts[-1]==0 and steady,id+" sprouts little by little and never shrinks (%s hidden)" % [counts])
		check(m.sprouts.all(func(s): return is_equal_approx(s.node.scale.y,s.size)),id+" ends with everything full size")
	m.queue_free()

func test_horns() -> void:
	var cub_base = {"ember":Vector3(0.27,0.40,-0.10),"moss":Vector3(0.13,0.45,-0.06)}
	for id in cub_base:
		var m = preload("res://scripts/pet_model.gd").new()
		root.add_child(m)
		m.build(id,0,1.0)
		var before = horn_reach(load("res://models/"+id+"0_head.res"),cub_base[id],true)*m.stature()
		m.build(id,1,0.0)
		var horn = m.horns[1]
		var after = horn_reach(load("res://models/"+id+"_horn.res"),horn.position,false)*horn.scale.x*m.stature()
		print("INFO: %s horns, cub %.3f, new teenager %.3f" % [id,before,after])
		check(before>0.3 and after>=before,id+" horns do not shrink when the cub becomes a teenager")
		m.free()

func test_discovery() -> void:
	var s = State.new()
	s.species = "ember"
	var stone = {"kind":"warmstone","p":Vector2(3,0)}
	check(Discovery.relief(s,-1.0,[stone],Vector2.ZERO).is_empty(),"nobody is born knowing what warms")
	check(not Discovery.learn(s,"warmstone",9.0) and Discovery.learn(s,"warmstone",8.0) and not Discovery.learn(s,"warmstone",9.0),"a discovery takes more than one try and happens once")
	check(Discovery.relief(s,-1.0,[stone],Vector2.ZERO).get("object")==stone and Discovery.relief(s,1.0,[stone],Vector2.ZERO).is_empty(),"what warms is used against cold, never against heat")
	Discovery.remember_place(s,Vector2(2,2),12.0)
	check(Discovery.relief(s,-1.0,[],Vector2.ZERO).get("place")==Vector2(2,2),"a warm corner is remembered")
	var told = []
	for i in range(3):
		told.append(Discovery.watch_roll(s,"snow",0.5))
		told.append(Discovery.watch_roll(s,"ice",3.0))
	check(told.count("ice")==1 and Discovery.lure(s,"ice")>Discovery.lure(s,"sand") and Discovery.lure(s,"sand")>Discovery.lure(s,"snow"),"she notices once where the ball rolls far, and aims there")
	var block = {"kind":"iceblock","p":Vector2(2,0)}
	check(Discovery.prepare(s,[block],Vector2.ZERO,8.0).is_empty(),"knowing where the ball rolls is not enough to prepare the ground")
	check(not Discovery.watch_floor(s,"iceblock","ice","ice") and not Discovery.watch_floor(s,"iceblock","snow","ice") and Discovery.watch_floor(s,"iceblock","snow","ice"),"she learns what changes the ground only when it changes")
	check(Discovery.prepare(s,[block],Vector2.ZERO,8.0)==block and Discovery.prepare(State.new(),[block],Vector2.ZERO,8.0).is_empty(),"two discoveries together make a plan")
	var back = State.new()
	check(back.restore(JSON.parse_string(JSON.stringify(s.snapshot()))) and Discovery.knows(back,"warmstone") and back.places.size()==1 and Discovery.best_floor(back)=="ice","discoveries survive saving")
	var other = State.new()
	check(other.restore({"version":1,"rolls":{"ice":4,"moon":{"n":3,"far":2},"snow":{"n":"x","far":1}}}) and other.rolls.is_empty(),"broken ball memories are ignored")
	check(other.restore({"version":1,"makes":{"iceblock":{"floor":"moon","n":3},"torch":7}}) and other.makes.is_empty(),"broken ground memories are ignored")
	var dice = RandomNumberGenerator.new()
	dice.seed = 3
	for i in range(3):
		Discovery.judge_way(s,"jogar",1.0)
		Discovery.judge_way(s,"levar",2.0)
	var picks = {"jogar":0,"levar":0,"preparar":0}
	for i in range(300):
		picks[Discovery.choose_way(s,dice,["jogar","preparar","levar"])] += 1
	check(Discovery.best_way(s)=="levar" and picks.levar>picks.jogar*4 and picks.jogar>0 and picks.preparar>60,"she repeats what paid off, still tries the unknown and never rules anything out "+str(picks))
	for i in range(30):
		Discovery.judge_way(s,"levar",0.4)
	check(Discovery.best_way(s)=="jogar","she changes her mind when an idea stops paying off")
	s.spot = {"x":1.5,"y":-2.0,"far":2.5}
	check(back.restore(JSON.parse_string(JSON.stringify(s.snapshot()))) and Discovery.best_way(back)=="jogar" and back.spot.x==1.5 and back.spot.y==-2.0,"her opinions and the good spot survive saving")
	check(other.restore({"version":1,"ways":{"levar":3,"voar":{"n":3,"far":2}},"spot":{"x":"a","y":1,"far":2}}) and other.ways.is_empty() and other.spot.is_empty() and other.restore({"version":1}) and other.ways.is_empty(),"broken or missing opinions are ignored")
	check(back.restore({"version":1,"effects":{"warmstone":3,"moon":{"n":2,"change":9}},"places":{"a,b":3,"99,1":2,"1,1":"x"}}) and back.effects.is_empty() and back.places.is_empty(),"broken discoveries are ignored")
	for i in range(20):
		Discovery.learn(s,"warmstone",0.0)
	check(not Discovery.knows(s,"warmstone"),"if the world changes, the lesson is unlearned")

func test_invention() -> void:
	var rng = RandomNumberGenerator.new()
	rng.seed = 5
	var s = State.new()
	var praised = State.new()
	for one in [s,praised]:
		for n in range(400):
			var game = Invention.imagine(rng,one,["drift","chime"]) if rng.randf()<Invention.eagerness(one) else {}
			if game.is_empty():
				game = Invention.recall(rng,one)
			if not game.is_empty():
				Invention.finish(one,game)
				if one==praised and game.moves.has("sit"):
					Invention.praise(one,game)
	check(s.games.size()==Invention.KEEP and s.tried.size()<=60,"inventions stay within the repertoire")
	check(s.games.any(func(g): return g.parent!=""),"mastered games give rise to variations")
	check(praised.games.filter(func(g): return g.moves.has("sit")).size()>=3 and Invention.taste_for(praised,"sit")>0.8,"praise shapes what gets invented")
	var back = State.new()
	check(back.restore(JSON.parse_string(JSON.stringify(s.snapshot()))) and back.games.size()==s.games.size() and back.tried==s.tried and Invention.title(back.games[0])==Invention.title(s.games[0]),"inventions survive saving")
	check(back.restore({"version":1,"games":[{"moves":["fly"],"at":"moon"},3,{"moves":["hop","roll"],"at":"drift","joy":"x"}],"taste":{"hop":9,"x":1},"tried":7}) and back.games.size()==1 and back.taste.hop==1.0 and back.tried.is_empty(),"broken inventions are ignored")
	check(back.restore({"version":1}) and back.games.is_empty(),"old saves start without inventions")

func test_state() -> void:
	var s = State.new()
	check(s.interact("feed") and s.fullness==82,"feeding increases fullness")
	check(s.interact("pet") and s.happiness==81,"petting increases happiness")
	check(s.interact("play") and s.energy==70 and s.bond==3,"playing uses energy, bond grows")
	s.fullness = 100
	check(not s.interact("feed"),"full pet rejects food")
	s.interact("sleep")
	check(not s.interact("pet"),"sleep blocks petting")
	s.tick()
	check(s.energy==78,"sleep recovers energy")
	s.interact("sleep")
	for i in range(500):
		s.tick()
	check(s.fullness>=30 and s.happiness>=40 and s.energy>=25,"no suffering below floors")
	check(s.restore({"version":1,"species":"ember","name":" ","fullness":-20,"energy":"wrong","likes":{"a":99,"b":"x"},"grown":[1]}),"malformed fields handled")
	check(s.pet_name=="Brasa" and s.fullness==0 and s.energy==80 and s.likes=={"a":50,"b":0} and s.grown.is_empty(),"invalid values normalized")

func test_nature() -> void:
	var old = State.new()
	check(old.restore({"version":1,"species":"ember","name":"Faísca"}) and old.pet_name=="Brasa","the old fire dragon name moves to Brasa")
	old.rename("Faísca")
	var again = State.new()
	check(again.restore(old.snapshot()) and again.pet_name=="Faísca","a name chosen by the player is kept")
	var a = State.new()
	a.live_through("susto","brave",-0.02)
	var first = State.BORN.spore.brave-a.nature.brave
	var after = a.nature.brave
	a.live_through("susto","brave",-0.02)
	check(first>(after-a.nature.brave)*10.0,"a first experience marks much more than a repeated one")
	check(a.mood.brave<-0.1,"mood reacts at once")
	a.calm_down(1800.0)
	check(absf(a.mood.brave)<0.01 and a.nature.brave==a.now_feels("brave")-a.mood.brave,"mood fades in half an hour, nature stays")
	var b = State.new()
	for i in range(3000):
		a.live_through("susto","brave",-0.01)
		b.live_through("vitória","brave",0.01)
	check(a.nature.brave<0.2 and b.nature.brave>0.7,"same species, different lives, different nature")
	var c = State.new()
	check(c.restore(JSON.parse_string(JSON.stringify(a.snapshot()))) and is_equal_approx(c.nature.brave,a.nature.brave) and c.diary.susto.times==3002,"nature and diary are saved")
	check(c.restore({"version":1,"species":"moss","nature":{"brave":"x"},"diary":{"a":3,"b":{"trait":"zzz"}}}) and c.nature==State.BORN.moss and c.diary.is_empty(),"broken diary handled")

func test_collection() -> void:
	var path = "user://test_collection.json"
	var c = Collection.new()
	c.pets.ember.bond = 9
	c.pets.moss.rename("Broto")
	c.pets.moss.grown["sprout0"] = 2
	check(c.save(path),"collection saved")
	var d = Collection.new()
	check(d.load_save(path) and d.snapshot()==c.snapshot(),"collection round trip keeps pets separate")
	# Save da 0.10.x, sem a Foxy: os três ficam como estavam e ela nasce filhote.
	var before = c.snapshot()
	before.pets.erase("frost")
	before.pets.ember.age = 400.0
	var after = Collection.new()
	check(after.restore(JSON.parse_string(JSON.stringify(before))) and after.pets.ember.bond==9 and after.pets.ember.life_phase()==1 and after.pets.moss.pet_name=="Broto","old saves keep their creatures when Foxy arrives")
	check(after.pets.frost.pet_name=="Foxy" and after.pets.frost.life_phase()==0 and after.pets.frost.age==0.0,"Foxy arrives as a cub in old saves")
	var old = Collection.new()
	check(old.restore({"version":1,"species":"spore","name":"Pipoca","fullness":55,"happiness":66,"energy":77,"bond":12,"sleeping":false}),"0.2 save accepted")
	check(old.pets.spore.pet_name=="Pipoca" and old.pets.spore.bond==12 and old.pets.ember.bond==0,"0.2 progress goes to its own species")
	check(not old.restore({"version":7}) and not old.restore([]),"unknown saves rejected")
	var f = FileAccess.open(path,FileAccess.WRITE)
	f.store_string("bad")
	f.close()
	check(not d.load_save(path),"broken file rejected")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

# O que a câmera atravessa some inteiro: nada de tronco sem copa, nem de pontinhos.
func test_veil(w: Node3D) -> void:
	var v = w.veil
	var away = Vector3(0,200,0)
	var dots = 0
	for item in w.find_children("*","GeometryInstance3D",true,false):
		var mat = item.material_override
		if mat is BaseMaterial3D and mat.distance_fade_mode!=BaseMaterial3D.DISTANCE_FADE_DISABLED:
			dots += 1
	check(dots==0,w.id+" nothing dissolves in dots")
	v.wait = 0.0
	v.step(9.0,away,away)
	check(v.things.size()>10 and v.things.all(func(t): return t.seen==1.0 and t.parts.all(func(p): return not p.has("ghost"))),w.id+" far scenery is whole")
	# A triagem de cinco vezes por segundo não esquece ninguém, nem com a câmera andando.
	var missed = 0
	for i in range(160):
		var on = Vector2.from_angle(i*0.7)*(1.0+i%9)
		var to = Vector3(on.x,w.height(on)+0.55,on.y)
		var from = to+w.aim(i*1.3,0.3+0.1*(i%6))*(5.0+i%7)
		v.eye = from
		v.pet = to
		v.gather()
		v.eye += Vector3(sin(i),0,cos(i))*1.2
		for t in v.things:
			missed += int(not v.close.has(t) and v.measure(t)<0.9)
	check(missed==0,w.id+" the short list forgets nobody ("+str(missed)+")")
	v.wait = 0.0
	v.step(9.0,away,away)
	var pairs = v.things.filter(func(t): return t.parts.size()>1)
	check(pairs.is_empty()==(w.id in ["ember","frost"]),w.id+" trees fade as one thing")
	var kinds = {}
	for t in v.things:
		kinds[str(t.parts.size())+t.parts[0].kind] = t
	for key in kinds:
		var t = kinds[key]
		if t.parts.any(func(p): return p.has("node") and not p.node.is_visible_in_tree()):
			continue
		var at: Vector3 = v.place_of(t.parts[0])*t.parts[0].spots[-1][0]
		var size: float = v.place_of(t.parts[0]).basis.x.length()*t.parts[0].spots[-1][1]
		# Sobe a lente até a coisa estar no meio do caminho.
		var up = size+1.6
		var half = 0.0
		while half<0.05 and up<12.0:
			up += 0.2
			v.wait = 0.0
			v.step(9.0,at+Vector3(0,up,0),at+Vector3(0,up+1.0,0))
			half = t.seen
		check(half>0.0 and half<0.7 and t.parts.all(func(p): return p.has("ghost") and is_equal_approx(p.paint.albedo_color.a,half)),w.id+" "+key+" fades all together")
		check(t.parts.all(func(p): return (p.stand if p.has("stand") else p.node).cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY),w.id+" "+key+" keeps its shadow while it fades")
		v.step(9.0,at,at+Vector3(0,3,0))
		check(t.seen==0.0 and t.parts.all(func(p): return not p.ghost.visible),w.id+" "+key+" is gone at the lens")
		v.wait = 0.0
		v.step(9.0,away,away)
		var back = t.parts.all(func(p):
			return not p.has("ghost") and (p.node.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_ON if p.has("node") else not p.has("stand")))
		check(t.seen==1.0 and back,w.id+" "+key+" comes back whole")

func test_world(id: String) -> void:
	var s = State.new()
	s.species = id
	s.nature = State.BORN[id].duplicate()
	s.rename("")
	var w = World.new()
	var started = Time.get_ticks_msec()
	root.add_child(w)
	w.set_process(false)
	w.setup(id,s)
	# Bichinhos de passagem distraem de verdade; aqui só entram no teste deles.
	w.wildlife.ahead = 99999.0
	print("INFO: %s world built in %d ms" % [id,Time.get_ticks_msec()-started])
	await process_frame
	test_veil(w)
	w.wait = 999
	check(w.call_to(Vector2(1.2,2.6)) and until(w,40,func(): return w.mode=="idle"),id+" walks where it is called")
	w.wait = 999
	s.fullness = 50
	check(w.throw_item("food",Vector2(-0.6,2.9)) and until(w,50,func(): return w.item.is_empty()) and s.fullness==62,id+" fetches and eats food")
	w.wait = 999
	s.energy = 80
	check(w.throw_item("ball",Vector2(0,2.4)) and until(w,80,func(): return w.item.is_empty()) and s.energy==70,id+" chases the ball")
	for o in w.playthings.list:
		w.wait = 999
		if o.kind=="tree":
			continue
		var before = o.stage
		w.visit(o)
		var ok = until(w,120,func(): return o.stage>before)
		check(ok,id+" uses "+o.key)
	# O chão guarda por onde ela passou, e o tempo apaga.
	w.weather = "day"
	var trail = w.nav.free_spot(Vector2(-3.0,4.5))
	for i in range(20):
		w.tracks.press(trail,0.1)
	var fresh_wear = w.tracks.wear(trail)
	w.tracks.step(120.0)
	var later = w.tracks.wear(trail)
	check(fresh_wear>0.8 and later<fresh_wear and later>0.5,id+" tracks fade slowly (%.2f to %.2f)" % [fresh_wear,later])
	w.weather = "rain"
	w.tracks.step(120.0)
	check(w.tracks.wear(trail)/later<later/fresh_wear,id+" rain or snow wipes tracks faster")
	w.weather = "day"
	if id=="frost":
		var before_paws = w.tracks.turn
		w.tracks.leave_paw(trail,0.0,1.0,1.0)
		check((w.tracks.turn-before_paws+160)%160==2 and w.tracks.paws[before_paws].p.distance_to(w.on_ground(trail,0.0))<0.5,"Foxy leaves paw prints in the snow")
	if id=="frost":
		var block = w.playthings.list.filter(func(x): return x.kind=="iceblock")[0]
		var beside = block.p+Vector2(0.9,0)
		# Na vida simulada acima ela já pode ter soprado aqui.
		w.climate.puffs.clear()
		w.climate.glaze.fill(0.0)
		for i in range(900):
			w.climate.step(0.1)
		w.climate.glaze.fill(0.0)
		check(w.floor_at(beside)=="snow","there is snow around the ice block before the breath")
		w.climate.breathe(block.p,"freeze")
		for i in range(300):
			w.climate.step(0.1)
		check(w.floor_at(beside)=="ice" and w.floor_at(block.p+Vector2(4,0))=="snow","a cold breath turns snow into slippery ice")
		w.climate.puffs.clear()
		for i in range(600):
			w.climate.step(0.1)
		check(w.floor_at(beside)=="ice","the ice outlasts the cold")
		w.weather = "rain"
		for i in range(900):
			w.climate.step(0.1)
		check(w.floor_at(beside)=="snow","falling snow covers the ice again")
		w.weather = "day"
		var near_block = block.p+Vector2(1.3,0)
		check(w.clear_way(near_block,Vector2.LEFT)<0.4 and w.clear_way(block.p+Vector2(0.8,0),Vector2.RIGHT)>0.4,"she sees what is in the way of the ball, not what is behind it")
		# Sabe as duas coisas: leva a bola, sopra e joga na pista que fez.
		s.rolls = {"ice":{"n":5,"far":2.2},"snow":{"n":5,"far":0.9}}
		s.makes = {"iceblock":{"floor":"ice","n":2}}
		var made = false
		# Jogar logo ou levar a bola a um lugar de que se lembra também valem; aqui
		# interessa a vez em que ela escolhe preparar.
		s.spot = {}
		for time in range(12):
			w.drop_item()
			w.climate.glaze.fill(0.0)
			s.energy = 90
			w.throw_item("ball",block.p+Vector2(2.4,0.6))
			made = until(w,90,func(): return w.item.is_empty() or w.item.get("held",false)) and w.item.get("way","")=="preparar"
			if made:
				break
		check(made and until(w,60,func(): return not w.item.is_empty() and not w.item.held and w.item.kicks>0) and w.floor_at(block.p+Vector2(0.9,0))=="ice",id+" prepares the ice before playing")
		check(until(w,90,func(): return w.item.is_empty()),id+" finishes the game on her own ice")
		s.rolls.clear()
		s.makes.clear()
	# Fogo, sopro e bola saem da boca, em qualquer idade e com a cabeça virada.
	w.model.head.rotation.y = 0.5
	var lips = w.model.muzzle.global_position-w.global_position
	# Na ladeira o corpo inclina: a altura da boca se mede a partir dele.
	var above = w.model.to_local(w.model.muzzle.global_position).y*w.model.scale.y
	check(w.mouth().distance_to(lips)<0.001 and above>0.35 and Vector2(lips.x,lips.z).distance_to(w.place)>0.4,id+" has its mouth on its face (%.2f high)" % above)
	# O calor é de verdade: soprar fogo ou gelo muda o lugar, e a criatura descobre.
	if id in ["ember","frost"]:
		var kind = "torch" if id=="ember" else "iceblock"
		w.weather = "day"
		until(w,60,func(): return false)
		var o = w.playthings.list.filter(func(x): return x.kind==kind and w.climate.at(x.p)-w.climate.air()<0.5 and absf(w.climate.at(x.p)-w.climate.air())<1.0)[0]
		o.stage = 0
		s.effects.clear()
		for time in [0,1]:
			w.mode = "idle"
			w.wait = 999
			until(w,130,func(): return w.wait<900)
			w.wait = 999
			w.visit(o)
			until(w,60,func(): return w.mode=="perform")
			until(w,6,func(): return w.mode!="perform")
			w.wait = 999
			until(w,12,func(): return w.noticing.is_empty())
			if time==0:
				var off = w.climate.at(o.p)-w.climate.air()
				check(off>4.0 if id=="ember" else off<-4.0,"%s changes the temperature around %s (%.1f)" % [id,kind,off])
		check(Discovery.knows(s,kind),id+" finds out what it did "+str(s.effects))
	# Inventa, pratica e aprende com o carinho, de verdade no mundo.
	w.weather = "day"
	w.mode = "idle"
	s.energy = 90
	var idea = {"moves":["hop","roll"],"at":w.game_kinds()[0],"parent":"","joy":0.0,"skill":0.0,"times":0}
	w.start_game(idea)
	check(until(w,90,func(): return idea.times==1),id+" performs an invention next to "+idea.at)
	var joy = idea.joy
	w.caress()
	check(idea.joy>joy and Invention.taste_for(s,"roll")>0.5,id+" learns from praise after an invention")
	test_home(w,s)
	if id=="moss":
		test_forest(w)
	if id=="spore":
		test_fish(w,s)
	if id=="frost":
		test_snow(w,s)
	var lost = []
	for o in w.playthings.list:
		w.visit(o)
		if w.target.distance_to(o.p)>o.r+w.traits.front+0.5:
			lost.append(o.key)
	for spot in w.spots:
		if w.nav.free_spot(spot[1]).distance_to(spot[1])>1.2:
			lost.append(spot[0])
	check(lost.is_empty(),id+" can reach everything in its world "+str(lost))
	w.mode = "idle"
	var fav = w.playthings.list[0]
	w.last_subject = {}
	w.visit(fav)
	until(w,60,func(): return w.last_subject==fav and w.mode=="idle")
	var liked = s.likes.get(fav.key,0)
	w.caress()
	check(s.likes[fav.key]==liked+3,id+" learns from praise")
	w.toggle_sleep()
	check(until(w,120,func(): return w.mode=="sleep") and s.sleeping and w.place.distance_to(w.traits.bed)<0.3,id+" goes to bed")
	check(not w.call_to(Vector2.ZERO) and w.night>=0.0,id+" is not disturbed asleep")
	until(w,5,func(): return false)
	check(w.night>0.95 and w.model.sleeping,id+" sleeps at night")
	w.toggle_sleep()
	check(w.mode=="idle" and not s.sleeping,id+" wakes up")
	# Meia hora de vida própria: nunca sai da ilha nem fica preso.
	var safe = true
	var modes = {}
	var swam = false
	var flew = false
	var dived = false
	var longest = 0.0
	var born = s.nature.duplicate()
	var long_way = ""
	var buried = 0
	var tight = ""
	var fish = 0
	var perched = false
	var visited = {}
	var slips = 0
	var on_lake = 0
	var homes = 0
	var births = w.forest.born if w.forest else 0
	var pierced = 0
	var worst = ""
	for i in range(36000):
		w.step(0.05)
		modes[w.mode] = true
		swam = swam or w.swimming
		flew = flew or w.soar>0.9
		dived = dived or w.diving>0
		homes += int(w.indoors)
		slips += int(w.slip>1.05)
		on_lake += int(w.on_ice(w.place))
		perched = perched or w.roar_left>0.0
		if i%20==0:
			visited[Vector2i(floori(w.place.x/3.0),floori(w.place.y/3.0))] = true
		if id=="ember" and not w.indoors and w.height_now<w.footing(w.place,0.30)-0.22:
			buried += 1
			tight = "%s em %s, altura %.2f, chão %.2f" % [w.mode,w.place,w.height_now,w.footing(w.place,0.30)]
		if w.mode=="hunt":
			fish += 1
		if w.mode in ["walk","visit"] and w.stuck>longest:
			longest = w.stuck
			long_way = "%s de %s para %s" % [w.mode,w.place,w.target]
		if w.mode in ["walk","visit","fetch","chase","idle"] and not w.indoors:
			for o in w.obstacles:
				if w.place.distance_to(o.p)<o.r+w.traits.body*0.85 and w.height_now<w.height(o.p)+o.get("h",0.7)-0.1:
					pierced += 1
					worst = "%s em %s perto de %s r %.2f, voo %.2f altura %.2f alvo %s" % [w.mode,w.place,o.p,o.r,w.soar,w.height_now-w.height(o.p),w.target]
		if not w.inside(w.place,0.92) or is_nan(w.height_now) or w.height_now<w.height(w.place)-0.35:
			safe = false
			tight = "%s em %s dentro %s altura %.2f chão %.2f" % [w.mode,w.place,w.inside(w.place,0.92),w.height_now,w.height(w.place)]
	# Parado mesmo: sem andar, sem brincar e sem nenhum truque.
	var still = 0
	var awake = 0
	var did = {}
	var noises = {}
	w.sound.connect(func(what,_p): noises[what] = noises.get(what,0)+1)
	w.voice.connect(func(feeling): noises["voz "+feeling] = noises.get("voz "+feeling,0)+1)
	w.happened.connect(func(text): did[text] = true)
	for i in range(12000):
		w.step(0.05)
		w.model._process(0.05)
		s.energy = 80
		if w.mode!="sleep":
			awake += 1
			if w.mode=="idle" and w.model.trick_left<=0.0 and w.model.reaction<=0.0 and w.spin_left<=0.0:
				still += 1
	print("INFO: %s idle %d%% of the time, %d different moments in 10 min" % [id,100*still/maxi(awake,1),did.size()])
	print("INFO: sounds in 10 min ",id," ",noises)
	check(noises.size()>=8,id+" makes many sounds")
	check(awake>6000 and still<awake*0.35 and did.size()>=20,id+" keeps busy")
	check(pierced==0,id+" never walks through scenery (%d, %s)" % [pierced,worst])
	check(safe,id+" stays on its island for 30 minutes "+tight)
	check(modes.has("walk") and modes.has("perform") and modes.has("idle"),id+" explores and plays on its own")
	check(longest<39.0,id+" never gets stuck (longest trip %.1fs, %s)" % [longest,long_way])
	print("INFO: %s visited %d areas of 3 m in 30 min; nature %s" % [id,visited.size(),s.nature])
	check(visited.size()>=20,id+" explores most of the island on its own")
	var drift = 0.0
	for key in s.nature:
		drift = maxf(drift,absf(s.nature[key]-born[key]))
	print("INFO: %s drift %.3f, mood %s" % [id,drift,s.mood])
	check(drift>0.0 and drift<0.05,id+" keeps its identity after 30 minutes (%.3f)" % drift)
	print("INFO: %s indoors %d%% of the time, %d treasures, home stage %d" % [id,100*homes/36000,w.home.treasures(),w.home.stage()])
	check(homes>0 and homes<36000*0.4,id+" uses its home without living there")
	check(w.home.treasures()>0,id+" brings treasures home")
	if id=="spore":
		check(swam and dived and fish>0,"Mochi swims, dives and hunts on its own")
	if id=="frost":
		check(on_lake>0 and slips>0,"Foxy walks on the ice and slips now and then (%d)" % slips)
		check(not swam,"Foxy never swims: the lake is solid")
	if id=="ember":
		check(flew and perched,"dragon flies and roars from the heights")
		check(buried==0,"dragon never enters the rock (%d, %s)" % [buried,tight])
	if id=="moss":
		check(w.forest.born>births and w.forest.fallen>0,"trees die and are born (%d births)" % (w.forest.born-births))
	var plant = null
	for o in w.playthings.list:
		if w.playthings.KINDS[o.kind].has("fresh"):
			plant = o
	if plant:
		s.energy = 80
		w.mode = "idle"
		w.weather = "day"
		w.wait = 0.1
		for o in w.playthings.list:
			o.thirst = 0.0
			o.wilted = false
		plant.wilted = true
		var stage = plant.stage
		check(until(w,90,func(): return not plant.wilted) and plant.stage==stage,id+" notices a wilted plant and heals it on its own")
		until(w,8,func(): return false)
		w.mode = "idle"
		w.wait = 999
		plant.wilted = true
		w.weather = "rain"
		w.step(0.05)
		check(not plant.wilted,"rain waters plants")
	w.mode = "idle"
	w.weather = "day"
	w.wait = 0.05
	s.energy = 80
	s.fullness = 35
	w.mind.recent.clear()
	var asked = {}
	w.happened.connect(func(text): asked["beg"] = asked.get("beg",false) or text.contains("fome"))
	# Cuidar de planta murcha vem antes da fome: dá tempo para um socorro no caminho.
	check(until(w,240,func():
		s.fullness = 35
		return asked.get("beg",false)),id+" still asks you for food when hungry")
	test_pantry(w,s)
	test_cycles(w,s)
	test_wildlife(w,s)
	s.fullness = 80
	w.mode = "idle"
	w.place = w.nav.free_spot(Vector2(-4.4,1.6))
	w.step(0.05)
	for i in range(4):
		w.caress()
	check(w.model.trick=="roll",id+" rolls over after lots of petting")
	w.model.trick_left = 0.0
	w.mode = "idle"
	w.wait = 0.1
	s.energy = 28
	check(until(w,120,func(): return w.mode=="sleep"),id+" naps when tired")
	s.energy = 95
	w.step(0.05)
	check(w.mode=="idle" and not s.sleeping,id+" wakes from a nap by itself")
	test_ground(w,id)
	w.queue_free()
	await process_frame

# Ninguém depende só de você para comer: cada mundo dá a sua comida.
func test_pantry(w: Node, s: RefCounted) -> void:
	var P = w.pantry
	w.drop_item()
	P.clear()
	w.treasure = {}
	w.hold(null)
	s.energy = 90
	w.weather = "day"
	for o in P.plants():
		o.stage = w.playthings.KINDS[o.kind].steps
		o.thirst = 0.0
		o.wilted = false
	P.store(-9)
	s.fullness = 40
	var love = s.bond
	w.mode = "idle"
	w.wait = 0.1
	var o = P.source()
	var before = o.stage
	check(w.visit(o),w.id+" knows where its food comes from")
	w.foraging = true
	check(until(w,60,func(): return not w.meal.is_empty()) and w.model.muzzle.get_children().any(func(x): return x.has_meta("held")) and (not P.food().ripe or o.stage==before-1 and s.grown[o.key]==o.stage),w.id+" gathers its own food, and the plant stays")
	check(until(w,30,func(): return w.meal.is_empty()) and s.fullness>=60 and s.bond==love and not w.model.muzzle.get_children().any(func(x): return x.has_meta("held")),w.id+" eats it (%d), without counting as your affection" % s.fullness)
	# De barriga cheia, guarda; com fome, come da despensa.
	s.fullness = 100
	w.mode = "idle"
	P.harvest(P.source())
	w.wait = 0.1
	check(until(w,90,func(): return P.stock()==1) and w.home.larder.size()==1 and w.home.larder[0].global_position.y>w.water_level() and w.indoors,w.id+" stores what is left over")
	w.go_home({"snack":true})
	s.fullness = 50
	check(until(w,60,func(): return P.stock()==0) and s.fullness>=70 and w.home.larder.is_empty(),w.id+" eats from the pantry")
	s.fullness = 80

# O ciclo: cavar, plantar, levar o cuidado na boca, crescer, envelhecer e virar semente.
func test_cycles(w: Node, s: RefCounted) -> void:
	var C = w.cycles
	var id: String = w.id
	w.drop_item()
	w.weather = "day"
	s.energy = 95
	s.fullness = 95
	w.wildlife.ahead = 9999.0
	for e in C.garden().duplicate():
		C.remove(e)
	w.cargo = {}
	w.treasure = {}
	w.meal = {}
	w.hold(null)
	w.mode = "idle"
	w.wait = 0.1
	var held = func(): return w.model.muzzle.get_children().any(func(x): return x.has_meta("held"))
	check(C.idea().get("phase","")=="dig",id+" sees free ground as an opportunity to dig")
	# Cavar pode não dar em nada; tenta de novo como faria sozinho.
	var got = false
	for i in range(8):
		s.energy = 95
		w.mode = "idle"
		C.begin()
		if until(w,40,func(): return w.cargo.is_empty() or w.cargo.phase=="plant") and w.cargo.get("phase","")=="plant":
			got = true
			break
	check(got and held.call() and not w.model.digging,id+" digs up a seed and carries it in the mouth")
	# Você chama no meio do caminho: ele atende e depois volta a plantar.
	w.call_to(w.nav.free_spot(w.place+Vector2(1.0,0.4)))
	check(until(w,60,func(): return C.planted().size()==1) and not held.call() and w.cargo.is_empty(),id+" plants it even after you interrupt")
	if C.planted().is_empty():
		return
	var e = C.planted()[0]
	check(e.by==s.soul and C.fits(Vector2(99,99))==false and (id!="spore" or w.height(C.at(e))<w.water_level()),id+" remembers who planted it, in a fitting place")
	e.age = 20.0
	w.mode = "idle"
	w.wait = 0.1
	check(C.idea().get("phase","")=="take" and C.begin(),id+" notices what it needs")
	check(until(w,60,func(): return not w.cargo.is_empty() and w.cargo.phase=="give") and held.call(),id+" fetches the care in the mouth")
	check(until(w,60,func(): return e.cared) and e.cares==1 and e.last==s.pet_name and not held.call(),id+" gives it")
	C.step(C.CARED)
	check(e.stage==1 and not e.cared,id+" makes it grow with care")
	C.step(C.CARED+1)
	check(e.stage==1,id+": without care it grows slower")
	e.stage = 2
	e.age = C.ALONE
	C.step(0.1)
	check(e.stage==C.READY and C.story(e).contains(s.pet_name) and not C.thirsty(e),id+" sees it ready, with a story: "+C.story(e))
	# Vai e volta do save sem perder nada.
	var copy = State.new()
	copy.restore(JSON.parse_string(JSON.stringify(s.snapshot())))
	check(copy.garden.size()==C.garden().size() and copy.garden[C.garden().find(e)].form==e.form and copy.garden[C.garden().find(e)].by==s.soul,id+" keeps the garden in the save")
	# Fora do jogo nada morre nem envelhece.
	var count = C.planted().size()
	C.away(500.0)
	check(C.planted().size()==count and C.planted().all(func(x): return x.stage==C.READY),id+": being away never kills what grows")
	e.age = C.PRIME
	C.step(0.1)
	e.age = C.FADE
	C.step(0.1)
	check(not C.garden().any(func(x): return is_same(x,e)) and C.loose().size()>=1 and C.loose().any(func(x): return x.gen==2),id+": the old one ends and leaves a seed of the next generation")
	# Cheio até o limite, ninguém planta mais.
	for i in range(20):
		var p = C.spot(Vector2.ZERO,9.0)
		if p!=null and C.planted().size()<C.ROOM:
			C.add(C.entry(p,C.READY,i%5,1))
	check(C.planted().size()==C.ROOM and C.idea().is_empty() and C.pull()==0.0 and C.plots.size()==C.garden().size(),id+" respects the limit of the place (%d)" % C.planted().size())
	for x in C.garden().duplicate():
		C.remove(x)

func test_wildlife(w: Node, s: RefCounted) -> void:
	var W = w.wildlife
	var id: String = w.id
	W.ahead = 0.0
	w.mode = "idle"
	w.wait = 30.0
	w.step(0.05)
	check(not W.walkers.is_empty(),id+" gets a visitor")
	if id=="spore":
		check(until(w,60,func(): return W.eggs!=null) and s.grown["ninhada"]==1,"a turtle lays eggs on the beach")
		check(until(w,60,func(): return W.walkers.is_empty()),"and goes back to the water")
		W.eggs_age = W.HATCH
		w.step(0.05)
		check(W.eggs==null and W.walkers.size()==W.BABIES and s.grown["ninhada"]==0,"the babies hatch")
		check(until(w,60,func(): return W.walkers.is_empty()) ,"and reach the water")
	else:
		var node = W.walkers[0].node
		w.go(W.walkers[0].p,"chase")
		w.chased = node
		w.chase_left = 60.0
		check(until(w,60,func(): return W.walkers.is_empty()) and w.mode!="chase",id+": the visitor always gets away, and nobody chases nothing")
		until(w,0.2,func(): return false)
	if id=="ember":
		var statues = w.playthings.list.filter(func(o): return o.kind=="statue")
		W.last_fire = {"by":"outro","key":statues[0].key,"when":w.clock,"name":"Vesúvio"}
		check(W.kindled(statues[1])=="raio" and not W.lights.is_empty() and W.last_fire.is_empty(),"two dragons waking different statues call the lightning")
		check(w.cycles.planted().size()==1 and until(w,3,func(): return W.lights.is_empty()),"the lightning leaves a crystal and fades")
		for what in W.SIGNS:
			W.omen(what,statues[2])
		check(until(w,5,func(): return W.lights.is_empty()),"every sign plays and goes away")
		check(W.kindled(statues[1]) in W.SIGNS and W.kindled(statues[2]) in W.SIGNS and W.last_fire.by==s.soul,"alone, it is a matter of luck")
	w.mode = "idle"
	w.wait = 0.0
	W.ahead = 9999.0

func test_home(w: Node, s: RefCounted) -> void:
	w.mode = "idle"
	w.wait = 999
	check(w.visit_home() and until(w,120,func(): return w.indoors and w.mode=="idle") and w.place.distance_to(w.traits.bed)<0.3,w.id+" walks into its home")
	until(w,2,func(): return false)
	check(w.home.opened>0.95 and absf(w.height_now-w.height(w.place))<0.6,w.id+" is visible inside, on the floor")
	w.wait = 999
	w.call_to(Vector2(1.2,2.6))
	var through = true
	check(until(w,60,func():
		through = through and (not w.home.holds(w.place) or w.indoors)
		return w.mode=="idle") and not w.indoors and through,w.id+" leaves through the door")
	if w.id=="moss":
		s.grown.erase("casa")
		var trips = 0
		for i in range(8):
			w.mode = "idle"
			var b = w.home.nearest_bamboo(w.place)
			if b.is_empty():
				until(w,95,func(): return not w.home.nearest_bamboo(w.place).is_empty())
				b = w.home.nearest_bamboo(w.place)
			w.go(b.p+(w.place-b.p).normalized()*0.85)
			w.plan = {"cut":b}
			trips += int(until(w,60,func(): return w.carrying) and until(w,60,func(): return not w.carrying))
		var floating = 0.0
		for i in range(4):
			for cane in w.home.pieces[i]:
				for tip in cane.get_meta("tips"):
					var at = w.home.transform*tip
					floating = maxf(floating,absf(at.y-w.height(Vector2(at.x,at.z))))
		check(floating<0.08,"the bamboo canes stand on the ground (%.2f)" % floating)
		w.home.carry(true)
		check(w.home.stick.get_parent()==w.model.muzzle,"the bamboo is held in the mouth")
		w.home.place_stick()
		w.home.carry(true)
		w.home.carry(false)
		check(until(w,3,func(): return w.home.laying.is_empty()),"a new pole does not disturb the one being placed")
		check(trips==8 and until(w,3,func(): return not w.home.unfinished()),"Musgo builds its own bamboo home (%d trips)" % trips)
		s.grown.erase("casa")

func test_forest(w: Node) -> void:
	var o = w.forest.list[0]
	var seen = {}
	for i in range(7):
		o.age = 999.0
		w.forest.step(0.05)
		seen[o.phase] = true
	check(seen.size()==7,"a tree goes through its whole life and starts again")
	o.phase = w.forest.DRY
	w.wait = 999
	w.visit(o)
	check(until(w,120,func(): return o.phase!=w.forest.DRY),"Musgo returns a dry tree to the earth")

func test_snow(w: Node, s: RefCounted) -> void:
	# O gelo é liso e no mesmo nível em todo o lago, e nada fica em cima dele.
	var flat_ice = true
	var clear = true
	for x in range(-40,41):
		for y in range(-40,41):
			var p = Vector2(x,y)*0.2
			if w.ice_in(p)>0.25 and w.inside(p,0.85):
				flat_ice = flat_ice and absf(w.height(p)-w.ICE)<0.03
				clear = clear and (w.nav.open_at(p) or w.ice_in(p)<0.9)
	check(flat_ice,"the frozen lake is level")
	check(clear,"nothing blocks the middle of the ice")
	# Atravessa o lago deslizando, sempre sobre o gelo depois do embalo.
	for o in w.playthings.list:
		if o.kind=="rink":
			w.mode = "idle"
			w.wait = 999
			w.visit(o)
			check(until(w,60,func(): return w.mode=="perform"),"Foxy reaches "+o.key)
			var from = w.place
			var solid = true
			until(w,5,func():
				solid = solid and w.ice_in(w.place)>-0.35
				return w.mode!="perform")
			check(solid and from.distance_to(w.place)>4.0 and not w.nav.blocked(w.place),"Foxy slides across the lake from "+o.key)
	# Neve cai, junta no pelo, e ela sacode.
	w.mode = "idle"
	w.wait = 999
	w.weather = "rain"
	w.snowy = 0.0
	until(w,30,func(): return false)
	check(w.snowy>=1.0,"snow gathers on the fur")
	w.wait = 0.0
	w.step(0.05)
	check(w.snowy<0.1 and w.model.trick=="shake","Foxy shakes the snow off")
	w.weather = "day"
	# Dormindo, a cauda sai de trás e chega à frente do corpo.
	for phase in [0,1]:
		w.model.build("frost",phase,1.0)
		var tips = []
		for asleep in [false,true]:
			w.model.sleeping = asleep
			for i in range(80):
				w.model._process(0.05)
			var tip = -9.0
			for item in w.model.tail.find_children("*","MeshInstance3D",true,false):
				if item.mesh is ArrayMesh:
					var to_body = w.model.tail.get_parent().global_transform.affine_inverse()*item.global_transform
					for v in item.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
						tip = maxf(tip,(to_body*v).z)
			tips.append(tip)
		# Zero é o meio do corpo: a ponta tem de passar dele, vindo de trás.
		check(tips[0]<0.0 and tips[1]>0.1,"Foxy curls its tail around the body in phase %d (%.2f to %.2f)" % [phase,tips[0],tips[1]])
		w.model.sleeping = false
	w.grow_model()

func test_fish(w: Node, s: RefCounted) -> void:
	var wet = true
	for i in range(1200):
		w.shoal.step(0.05)
		for f in w.shoal.list:
			wet = wet and w.shoal.deep(f.p)
	check(wet,"fish stay in deep water")
	var caught = 0
	for i in range(6):
		s.fullness = 50
		w.wait = 999
		w.hunt(w.shoal.near(w.place,99.0))
		until(w,20,func(): return w.mode!="hunt")
		caught += int(s.fullness>50)
	check(caught>=2 and caught<=6,"Mochi catches fish (%d of 6)" % caught)
	s.fullness = 80

func test_app() -> void:
	var app = load("res://main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	# Todo som pedido no código precisa existir.
	var missing = []
	for id in ["spore","ember","moss","frost"]:
		for feeling in ["happy","happy2","excited","curious","ask","yawn","hum","grumble","snore"]:
			if app.sounds.stream(id+"_"+feeling)==null:
				missing.append(id+"_"+feeling)
	for what in ["step_grass1","step_grass3","step_stone2","splash3","swim","plunge","bubbles","flap","fire","shake","boing","dig","grow","puff","bell","crack","sparkle","party","munch","kick","throw","tap","open","ember_sneeze","step_snow1","step_snow3","step_ice2","slide_ice","freeze"]:
		if app.sounds.stream(what)==null:
			missing.append(what)
	check(missing.is_empty(),"every sound exists "+str(missing))
	var before_mute = app.sounds.level
	while app.sounds.level!="mute":
		app.sounds.next_level()
	var count = app.sounds.played
	app.sounds.play("tap")
	check(app.sounds.played==count,"mute silences everything")
	app.sounds.next_level()
	app.sounds.play("tap")
	check(app.sounds.played==count+1 and app.sounds.level=="all","sound comes back")
	check(app.worlds.is_empty() and app.gallery.visible and not app.habitat.visible,"opens on the gallery")
	app.cards.ember.button.pressed.emit()
	while app.open_id=="":
		await process_frame
	check(app.worlds.size()==1 and app.open_id=="ember" and app.habitat.visible and app.name_edit.text=="Brasa","card opens its world")
	check(app.dock_button.visible and not app.dock.visible,"actions start folded")
	app.dock_button.pressed.emit()
	check(app.dock.visible and not app.dock_button.visible,"one tap opens the actions")
	app.use_tool("weather")
	app.use_tool("weather")
	app.use_tool("weather")
	check(app.dock.visible and app.worlds.ember.weather=="day","using an action keeps them open")
	check(app.collection.books.ember.size()==1 and app.collection.books.ember[0].kind=="chegou" and app.collection.pets.ember.origin.when>0,"the first day of a new world is written down")
	await test_toast(app)
	app.name_edit.text = "Brasinha"
	app.show_gallery()
	app.enter("ember")
	check(app.dock_button.visible and not app.dock.visible,"actions fold again every time a world opens")
	check(app.collection.books.ember.size()==1,"nobody arrives twice")
	app.show_gallery()
	check(app.collection.pets.ember.pet_name=="Brasinha" and app.cards.ember.name.text=="Brasinha","rename reaches the gallery")
	check(app.collection.pets.spore.pet_name=="Mochi","other pets keep their names")
	check(app.worlds.ember.process_mode==Node.PROCESS_MODE_DISABLED,"closed worlds are still")
	app.enter("spore")
	while app.open_id=="":
		await process_frame
	await process_frame
	await process_frame
	var elder = app.State.new() if "State" in app else preload("res://scripts/pet_state.gd").new()
	check(elder.life_phase()==0 and elder.growth()==0.0,"newborns are cubs")
	elder.grow_older(1000.0)
	elder.grow_older(1000.0+36.0*3600.0)
	check(absf(elder.age-36.0)<0.01 and elder.life_phase()==0,"age counts real hours, even with the game closed")
	elder.grow_older(500.0)
	check(absf(elder.age-36.0)<0.01,"a clock set back does not rejuvenate")
	var slow_growth = elder.growth()
	elder.live_through("teste","curious",0.001)
	check(elder.growth()>slow_growth,"new experiences speed up growing")
	for i in range(30):
		elder.live_through("novidade %d" % i,"curious",0.001)
	check(elder.life_phase()==0 and absf(elder.maturity()-45.0)<0.1,"a flood of experiences cannot rush growing past its ceiling")
	elder.grow_older(500.0+40.0*3600.0)
	check(elder.life_phase()==1,"cubs become teenagers")
	var copy = preload("res://scripts/pet_state.gd").new()
	copy.restore(JSON.parse_string(JSON.stringify(elder.snapshot())))
	check(absf(copy.age-elder.age)<0.01 and copy.life_phase()==1,"age survives saving")
	var veteran = elder.snapshot()
	var from_first_teen = elder.snapshot()
	from_first_teen.erase("ripe")
	copy.restore(from_first_teen)
	check(copy.maturity()>=elder.age+copy.LESSON*elder.diary.size()-0.01,"nobody shrinks when updating from 0.10.0")
	veteran.erase("ripe")
	veteran.erase("age")
	veteran.erase("seen")
	copy.restore(veteran)
	check(copy.life_phase()==1,"pets from before 0.10 arrive as teenagers")
	var kid = app.worlds.spore
	check(kid.model.phase_now==0 and kid.model.runes.is_empty(),"cubs have no runes")
	kid.state.age = 80.0
	kid.check_growth()
	check(kid.model.phase_now==0,"nobody changes body while awake")
	kid.model.sleeping = true
	kid.model.tuck = 1.0
	kid.check_growth()
	check(kid.model.phase_now==1 and kid.model.runes[0].mesh!=null and kid.state.diary.has("virou adolescente"),"falls asleep a cub, wakes up a teenager")
	var lit = kid.model.runes.filter(func(r): return r.visible).size()
	kid.state.age = 336.0
	kid.check_growth()
	check(lit<kid.model.runes.size() and kid.model.runes.all(func(r): return r.visible),"runes appear one by one")
	var stubs = kid.model.horns[0].scale.x
	kid.model.growth = 0.0
	kid.model.grow_parts()
	check(kid.model.horns[0].scale.x<stubs*0.6,"horns grow little by little")
	kid.model.build("moss",1,0.0)
	var low = kid.model.tall
	kid.model.build("moss",1,1.0)
	check(kid.model.tall>low,"each species grows in its own way")
	kid.model.build("frost",0)
	kid.model.build("frost",1)
	check(kid.model.ears.size()==2 and kid.model.horns.size()==2,"the fox has cub and teenage bodies")
	kid.preview(0)
	check(kid.model.phase_now==0 and kid.state.life_phase()==1,"previewing a phase does not change the age")
	kid.model.sleeping = false
	kid.grow_model()
	app.roll_name()
	check(app.collection.pets.spore.pet_name!="Mochi" and app.collection.pets.spore.pet_name in kid.state.NAMES.spore,"dice draws another name")
	app.name_edit.text = "Mochi"
	app.commit_name()
	app.show_diary()
	check(app.diary!=null,"diary opens")
	app.diary.pressed.emit()
	check(app.diary==null,"diary closes")
	test_ways(app)
	var far_spot = Vector2(20,app.stage.size.y*0.30)
	app.press(far_spot)
	app.press(far_spot)
	check(app.worlds.spore.watching and not app.habitat_margin.visible,"double tap hides the interface")
	app.press(far_spot)
	app._process(0.4)
	check(app.worlds.spore.watching and app.quiet.text!="","a single tap while watching only whispers the way back")
	app.press(far_spot)
	app.press(far_spot)
	check(not app.worlds.spore.watching and app.habitat_margin.visible,"double tap brings the interface back")
	# Foto: numa pasta de teste, nunca na galeria de verdade.
	app.watch(true)
	app._process(0.05)
	check(app.shutter.visible and app.photo_dir.ends_with("PetGarden"),"watching offers a camera")
	app.photo_dir = ""
	app.photo()
	check(app.quiet.text.begins_with("Não consegui"),"a photo that cannot be saved says so")
	app.watch(false)
	app._process(0.05)
	check(not app.shutter.visible,"the camera leaves with the watching mode")
	app.use_tool("weather")
	check(app.worlds.spore.weather=="night" and app.tools.weather.label.text=="Noite","weather button cycles")
	var w = app.worlds.spore
	w.wait = 999
	w.update_camera(10.0)
	var before = app.collection.pets.spore.bond
	var at = w.camera.unproject_position(w.model.global_position+Vector3(0,0.42,0))
	app.tap(at*app.stage.size/Vector2(app.views.spore.size))
	check(app.collection.pets.spore.bond==before+1,"tapping the pet caresses it")
	check(app.unsaved>0.0,"a change waits a moment before it is saved")
	app._process(2.5)
	var saved = Collection.new()
	saved.load_save()
	check(app.unsaved==0.0 and saved.pets.spore.bond==before+1,"and then it is saved")
	var spot = w.camera.unproject_position(w.on_ground(Vector2(-4.4,1.8)))
	var found = w.ground_at(spot)
	check(found!=null and found.distance_to(Vector2(-4.4,1.8))<0.15,"tap finds the ground under the finger")
	# Família na tela: chegada do par, troca de quem você cuida, ovo e nascimento.
	app.show_gallery()
	app.collection.pets.frost.age = 100.0
	app.enter("frost")
	while app.open_id=="":
		await process_frame
	var snow = app.worlds.frost
	check(app.collection.kin.frost.size()==1 and snow.bodies.size()==2 and app.members.get_child_count()==2 and app.toast.text.contains("chegou"),"the partner arrives and shows up on the screen")
	var she = app.collection.kin.frost[0]
	check(app.toast_face.who==she and app.collection.books.frost.map(func(e): return [e.kind,e.who,e.with])==[["chegou",app.collection.pets.frost.soul,""],["chegou",she.soul,app.collection.pets.frost.soul]],"the arrival goes to the book, with the face of who arrived")
	app.name_edit.text = "Lua"
	app.pick(1)
	check(app.collection.pets.frost.pet_name=="Lua" and app.name_edit.text==app.collection.kin.frost[0].pet_name,"changing who you care for keeps both names")
	app.roll_name()
	check(app.collection.pets.frost.pet_name=="Lua" and app.collection.kin.frost[0].pet_name==app.name_edit.text,"the dice renames only the chosen one")
	snow.update_camera(10.0)
	snow.turn(0)
	var first_at = snow.camera.unproject_position(snow.model.global_position+Vector3(0,0.42,0))
	snow.turn(1)
	if snow.who_hit(first_at)==0:
		app.tap(first_at*app.stage.size/Vector2(app.views.frost.size))
		check(snow.chosen==0 and app.name_edit.text=="Lua","tapping someone chooses them")
	app.lay_egg("frost")
	check(app.members.get_child_count()==3 and snow.nest.waiting(),"the egg shows up on the screen")
	check(app.toast_face.who==null and app.toast_face.glyph.shape=="egg frost" and app.collection.books.frost[-1].kind=="ovo" and app.collection.books.frost[-1].who=="","an egg has no author, and wears its own shell")
	app.show_diary("family")
	var tree = texts(app.diary)
	check("Geração 1" in tree and "Geração 2" in tree and "Ovo" in tree and "Lua" in tree and "Chegou de fora" in tree,"the tree shows the couple and the egg")
	app.diary.pressed.emit()
	app.hatch_egg("frost")
	check(app.birth!=null and snow.chosen==2 and app.collection.kin.frost.size()==2,"a birth is celebrated")
	app.birth.get_meta("edit").text = "Pipoca"
	app.birth.get_meta("ok").pressed.emit()
	check(app.birth==null and app.collection.kin.frost[1].pet_name=="Pipoca" and app.name_edit.text=="Pipoca","the cub gets the name you choose")
	test_pages(app)
	app.show_diary()
	app.diary.pressed.emit()
	app.show_gallery()
	check(app.cards.frost.name.text.begins_with("Lua, ") and app.cards.frost.name.text.ends_with(" e Pipoca"),"the gallery lists the family")
	# Um save de verdade da 0.27.0, até a tela: entrar no mundo e ler a família.
	app.collection.load_save("res://tests/saves/0.27.0-filhote.json")
	app.enter("moss")
	while app.open_id=="":
		await process_frame
	app.show_diary("family")
	app.diary.shown = app.collection.kin.moss[1].soul
	app.diary.turn("family")
	var old = texts(app.diary)
	check("Broto" in old and "Musguinho e Jacarandá" in old and "Sem registro do dia" in old and "Geração 2" in old,"a family from 0.27.0 shows up whole, without invented dates")
	check(app.collection.books.moss.all(func(e): return not e.kind in ["chegou","nasceu","ovo"]),"the past of an old save is not made up")
	app.queue_free()
	await process_frame

func texts(node: Node) -> Array:
	var all = []
	for one in node.find_children("*","",true,false):
		if (one is Label or one is Button or one is LineEdit) and one.text!="":
			all.append(one.text)
	return all

# O aviso: mesma caixa e mesmo lugar para qualquer frase, e a frase inteira cabe.
func test_toast(app: Node) -> void:
	var long_name = "Bartolomeu Cerejeira"
	var phrases = ["Oi!","Brasa tocou o sino."]
	var Keepsakes = World.Keepsakes
	var far = Keepsakes.FOUND.keys().reduce(func(x,y): return x if Keepsakes.FOUND[x].length()>=Keepsakes.FOUND[y].length() else y)
	for id in State.SPECIES:
		for kind in Keepsakes.KINDS[id]:
			phrases.append(Keepsakes.story(id,{"kind":kind,"hue":0,"when":1000,"by":"a","name":long_name,"from":far,"to":"b","to_name":long_name},[],Time.get_unix_time_from_system()))
	phrases.append("Enquanto você estava fora, "+long_name+" e "+long_name+" voltaram para o cantinho deles, entre as raízes da árvore mais velha.")
	phrases.sort_custom(func(a,b): return a.length()<b.length())
	var places = {}
	var cut = []
	# Na proporção do celular: numa janela larga, qualquer frase cabe.
	var before = root.size
	root.size = Vector2i(540,1200)
	await process_frame
	for open in [false,true]:
		app.set_dock(open)
		for text in phrases:
			app.on_happened("ember",text,5.0)
			await process_frame
			places[app.toast_box.get_global_rect()] = true
			if app.toast.get_visible_line_count()<app.toast.get_line_count():
				cut.append(text)
	check(absf(app.toast_box.size.x-app.TOAST.x)<1.0,"the message box was measured as on a phone (%s)" % app.toast_box.size)
	root.size = before
	check(places.size()==1,"every message has the same size and place, with the actions open or not "+str(places.keys()))
	check(cut.is_empty(),"the longest message fits in the box (%d letters) %s" % [phrases[-1].length(),str(cut)])
	app.toast_keep = 0.0

# O diário de antes, item por item: virou página do livrinho e não perdeu nada.
func test_ways(app: Node) -> void:
	var world = app.worlds.spore
	var pet = world.state
	pet.live_through("descobriu a concha","curious",0.02)
	pet.games.append({"moves":Invention.MOVES.keys().slice(0,2),"at":"","joy":0.8,"skill":0.1,"times":1})
	pet.makes = {Discovery.THINGS.keys()[0]:{"n":Discovery.SURE,"heat":0.0,"change":1.0}}
	world.mind.last_choice = "explore"
	world.mind.chances = {"explore":0.4}
	app.show_diary("ways")
	var all = "\n".join(texts(app.diary))
	var missing = ["Adolescente, ","Macho" if pet.sex=="m" else "Fêmea","Ver filhote","Ver adolescente","Curiosidade: nasceu","Coragem: nasceu","Carinho: nasceu","Brincadeira: nasceu","A barra mostra","O que mais marcou","Descobriu a concha, ","O que descobriu","Descobriu que ","O que inventou","Última escolha: visitar um lugar. A chance era de 40%","Versão "].filter(func(s): return not all.contains(s))
	check(missing.is_empty(),"the old diary is a page of the book, whole "+str(missing))
	check(app.name_edit.is_visible_in_tree() and app.bond_label.is_visible_in_tree() and app.bond_label.text==str(pet.bond),"name, dice and bond live in that page")
	app.name_edit.text = "Mochinho"
	app.diary.turn("family")
	check(pet.pet_name=="Mochinho" and is_instance_valid(app.name_edit) and not app.name_edit.is_visible_in_tree() and "Mochinho" in texts(app.diary),"a name typed in the book is kept when the page turns")
	app.diary.turn("ways")
	app.name_edit.text = "Mochi"
	app._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(app.diary==null and app.open_id=="spore" and pet.pet_name=="Mochi","back closes the book before leaving the world")

# Livrinho com a família inteira: autoria, filtro, árvore e nome trocado.
func test_pages(app: Node) -> void:
	var world = app.worlds.frost
	var all = app.collection.family("frost")
	var book: Array = app.collection.books.frost
	check(book[-1].kind=="nasceu" and book[-1].who==all[2].soul and app.collection.parents_of("frost",all[2])==[all[0],all[1]],"the birth is written, with both parents")
	world.on_behalf(1,func(): world.tell("brincar","tocou o sino de gelo","bell"))
	app.toast_keep = 0.0
	world.on_behalf(1,func(): world.tell("brincar","tocou o sino de gelo","bell"))
	check(book[-1].who==all[1].soul and book[-1].times==2 and app.toast_face.who==all[1],"what the partner does is written in its name and shown with its face")
	app.members.get_child(world.chosen).pressed.emit()
	check(app.diary!=null and app.diary.tab=="ways","tapping who you care for opens its page")
	app.diary.turn("history")
	var lines = texts(app.diary)
	check((all[1].pet_name+" tocou o sino de gelo 2 vezes") in lines and "Pipoca nasceu" in lines and (all[1].pet_name+" chegou para morar com Lua") in lines and "Hoje" in lines,"the history reads as sentences")
	app.diary.tags[all[0].soul].pressed.emit()
	lines = texts(app.diary)
	check((all[1].pet_name+" chegou para morar com Lua") in lines and not "Pipoca nasceu" in lines,"the filter shows only what is about one of them")
	# Livro cheio: a página abre com o mais novo, e o resto vem quando pedirem.
	for i in range(80):
		app.write("frost",app.Storybook.event("brincar","brincou %d" % i,"x%d" % i,all[0]))
	app.diary.filter = ""
	app.diary.turn("history")
	lines = texts(app.diary)
	check("Lua brincou 79" in lines and not "Pipoca nasceu" in lines and "Mostrar mais antigos" in lines,"a long history opens on what is new")
	for b in app.diary.page.get_children().filter(func(n): return n.has_meta("more")):
		b.pressed.emit()
	lines = texts(app.diary)
	check("Pipoca nasceu" in lines and not "Mostrar mais antigos" in lines,"older pages come when asked")
	app.diary.turn("family")
	app.diary.shown = all[2].soul
	all[0].rename("Lua Nova")
	app.diary.turn("family")
	lines = texts(app.diary)
	check(("Lua Nova e "+all[1].pet_name) in lines and "Geração 2" in lines and not "Ovo" in lines and not "Origem desconhecida" in lines,"renaming a parent does not break the tree")
	all[2].origin = {"how":"","of":[],"when":0}
	app.diary.turn("family")
	lines = texts(app.diary)
	check("Origem desconhecida" in lines and "Desconhecida" in lines and "Não se sabe" in lines and not "Geração 2" in lines,"who nobody knows about has no invented family")
	all[2].origin = {"how":"cria","of":[all[0].soul,all[1].soul],"when":1000}
	all[0].rename("Lua")
	app.close_diary()

# Indivíduo não é espécie: cada um tem cor, sexo, jeito e nome, e nada disso se perde.
func test_relatives() -> void:
	var dice = RandomNumberGenerator.new()
	dice.seed = 11
	var c = Collection.new()
	c.pets.ember.bond = 7
	check(c.welcome("ember",dice)==null,"nobody arrives in a brand new world")
	c.pets.ember.age = 100.0
	var her = c.welcome("ember",dice)
	check(her!=null and her.sex=="f" and c.pets.ember.sex=="m" and her.age==100.0 and her.pet_name!="Brasa" and her.nature!=c.pets.ember.nature and c.welcome("ember",dice)==null,"one partner arrives, once, with its own name and temper")
	check(c.pets.ember.looks.is_empty() and c.pets.ember.bond==7,"who already lived there does not change")
	c.pets.frost.age = 20.0
	c.welcome("frost",dice)
	check(c.can_lay("ember") and not c.can_lay("frost") and not c.can_lay("moss"),"an egg only comes to two grown creatures")
	var egg = c.lay("ember",dice)
	var start = egg.seen
	c.grow_egg("ember",start-9000.0)
	check(egg.age==0.0,"a clock set back does not hurt the egg")
	c.grow_egg("ember",start-9000.0+6.0*3600.0)
	egg.warm = 500.0
	check(absf(Collection.ready_part(egg)-18.0/24.0)<0.001,"care speeds the egg up only to a limit")
	var path = "user://test_family.json"
	var d = Collection.new()
	check(c.save(path) and d.load_save(path) and d.kin.ember.size()==1 and d.kin.ember[0].looks.breed=="par" and absf(d.kin.ember[0].looks.hue-her.looks.hue)<0.001 and absf(d.kin.ember[0].cradle.brave-her.cradle.brave)<0.001 and absf(d.eggs.ember.age-6.0)<0.001,"partner and egg survive saving")
	var kid = d.hatch("ember",dice)
	check(d.family("ember").size()==3 and d.eggs.ember.is_empty() and kid.age==0.0 and kid.parents==["Brasa",her.pet_name] and not kid.pet_name in kid.parents and not d.can_lay("ember"),"the cub is born new, knows its parents and fills the island")
	check(d.save(path) and c.load_save(path) and c.names("ember")==d.names("ember") and c.kin.ember[1].parents==kid.parents,"the whole family survives saving")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var bad = Collection.new()
	check(bad.restore({"version":2,"pets":{},"kin":{"moss":[3,{"version":1,"looks":{"breed":"nada","size":99,"hue":"x"},"sex":7},{"version":1},{"version":1}]},"eggs":{"ember":5,"moss":{"age":"x"}}}) and bad.kin.moss.size()==2 and bad.kin.moss[0].looks.breed=="" and bad.kin.moss[0].looks.size<=1.2 and bad.eggs.ember.is_empty(),"broken relatives are repaired")
	check(bad.restore({"version":2,"pets":{}}) and bad.kin.ember.is_empty() and bad.eggs.ember.is_empty(),"saves from before the family still open")
	# Raro de vez em quando: nem nunca, nem sempre. E a aparência não dá vantagem.
	var Looks = State.Looks
	var luck = [0,0,0]
	for i in range(3000):
		luck[Looks.rarity("spore",Looks.newborn(dice,"spore",{},her.looks))] += 1
	check(luck[2]>330 and luck[2]<510 and luck[0]>luck[1] and luck[1]>luck[2],"rare cubs appear now and then "+str(luck))
	var plain = kid.newcomer(dice,"f",{"breed":"obsidiana"},[])
	check(plain.energy==State.new().energy and plain.fullness==State.new().fullness and plain.maturity()==0.0,"being rare gives no advantage")

# Gêmeos de nascença ficam diferentes pelo que vivem, sem que nada suma do repertório.
func test_habits() -> void:
	var s = State.new()
	check(s.habits.is_empty() and s.fondness("tour")==1.0 and s.leanings()=={"loves":[],"shrugs":[]},"nobody is born with a habit")
	s.impress("tour",1.0)
	var first: float = s.habits.tour.like
	s.impress("tour",1.0)
	check(first>0.4 and s.habits.tour.like-first<first,"the first impression counts the most")
	s.impress("nap",1.0)
	check(not s.habits.has("nap"),"needs are not habits")
	for i in range(200):
		s.impress("tour",1.0)
		s.impress("home",-1.0)
	check(s.habits.tour.like==1.0 and s.habits.home.like==-1.0 and absf(s.fondness("tour")-3.0)<0.001 and s.fondness("home")>0.33,"a habit pulls hard, but never erases anything")
	check(s.leanings()=={"loves":["tour"],"shrugs":["home"]},"the diary can tell what it loves and what it shrugs at")
	var again = State.new()
	check(again.restore(JSON.parse_string(JSON.stringify(s.snapshot()))) and absf(again.habits.tour.like-1.0)<0.001 and int(again.habits.tour.times)==s.habits.tour.times,"habits survive saving")
	check(again.restore({"version":1,"habits":{"tour":{"like":"x"},"voar":{"like":1.0},"home":{"like":9.0},"play":3}}) and again.habits.keys()==["home"] and again.habits.home.like==1.0,"broken habits are repaired")
	# Doze gêmeos, cento e vinte experiências cada um.
	var dice = RandomNumberGenerator.new()
	dice.seed = 4
	var spread = []
	for k in range(12):
		var t = State.new()
		for i in range(120):
			t.impress(State.HABITS[i%6],dice.randf_range(-1.0,1.0))
		spread.append(t.habits.play.like)
	spread.sort()
	check(spread[-1]-spread[0]>0.6 and absf(spread.reduce(func(a,b): return a+b)/12.0)<0.45,"twins grow apart (%.2f to %.2f)" % [spread[0],spread[-1]])

# A coleção da casa: cada coisa com a sua história, e cada casa com a sua cara.
# O livrinho: junta repetição seguida, tem teto, e o que é marco nunca se perde.
func test_book() -> void:
	var Book = preload("res://scripts/storybook.gd")
	var a = State.new()
	a.rename("Musgo")
	var b = State.new()
	b.rename("Oliva")
	var family = [a,b]
	var list = []
	var t = 1798200000
	for i in range(10):
		Book.add(list,Book.event("brincar","fez o sino cantar!","bell",a,null,t+i*60))
	check(list.size()==1 and list[0].times==10 and Book.line(list[0],family)=="Musgo fez o sino cantar 10 vezes","repeating the same thing makes one record")
	Book.add(list,Book.event("brincar","fez o sino cantar!","bell",b,null,t+700))
	Book.add(list,Book.event("casa","guardou uma pinha em casa para {com}!","pinecone",a,b,t+800))
	Book.add(list,Book.event("brincar","fez o sino cantar!","bell",a,null,t+900))
	check(list.size()==3 and list[2].times==11 and list[2].when==t+900 and list[0].who==b.soul and list[0].times==1,"somebody else in between does not split the record, and each one has its own")
	Book.add(list,Book.event("brincar","fez o sino cantar!","bell",a,null,t+900+Book.NEAR))
	check(list.size()==4 and list[2].times==11 and list[3].times==1,"hours later it is another record")
	var late = []
	var midnight = t-posmod(Book.here(t),86400)
	Book.add(late,Book.event("brincar","fez o sino cantar!","bell",a,null,midnight-60))
	Book.add(late,Book.event("brincar","fez o sino cantar!","bell",a,null,midnight+60))
	check(late.size()==2,"yesterday stays in yesterday")
	b.rename("Lua")
	a.rename("{com}")
	check(Book.line(list[1],family)=="{com} guardou uma pinha em casa para Lua" and Book.line(list[0],family)=="Lua fez o sino cantar","the book always uses the name of today")
	check(Book.line(list[1],[a])=="{com} guardou uma pinha em casa para Oliva","who is gone keeps the name it had")
	a.rename("Musgo")
	Book.add(list,Book.event("nasceu","nasceu","",b,null,t+1000))
	Book.add(list,Book.event("descoberta","descobriu que a pedra quente esquenta!","warmstone",a,null,t+1100))
	Book.add(list,Book.event("descoberta","descobriu que a pedra quente esquenta!","warmstone",a,null,t+1200))
	for i in range(Book.SMALL*3):
		Book.add(list,Book.event("brincar","brincou %d." % i,"x%d" % i,a,null,t+2000+i))
	check(list.filter(func(e): return e.kind in Book.FOREVER).size()==2 and list.size()==Book.SMALL+2 and Book.line(list[-1],family)=="Musgo brincou %d" % (Book.SMALL*3-1),"births and discoveries are never erased; small things have a limit")
	var back = Book.safe(JSON.parse_string(JSON.stringify(list)))
	check(back==list and Book.safe(JSON.parse_string(JSON.stringify(Book.lean(list))))==list,"the book survives saving")
	check(Book.safe("x").is_empty() and Book.safe([1,{},{"kind":"nada","text":"a","when":1},{"kind":"brincar","text":7,"when":1}]).is_empty() and Book.safe([{"kind":"brincar","text":"dormiu","when":5,"times":"x","who":3}])[0].times==1,"broken pages are left out")
	check(Book.event("brincar","cuidou da plantinha. Olha ela de pé!","sprout",a,null,t).text=="cuidou da plantinha","the book keeps only the fact")
	var now = 1798200000.0
	check(Book.day(int(now),now)=="Hoje" and Book.day(int(now)-86400,now)=="Ontem" and Book.day(int(now)-5*86400,now)=="Antes disso","days are told the way people do")

# Três origens, e nenhuma linhagem inventada.
func test_origins() -> void:
	var dice = RandomNumberGenerator.new()
	dice.seed = 4
	var c = Collection.new()
	c.pets.moss.age = 100.0
	var her = c.welcome("moss",dice)
	c.lay("moss",dice)
	var kid = c.hatch("moss",dice)
	check(c.pets.moss.origin.how=="fora" and her.origin.how=="fora" and her.origin.when>0 and kid.origin.how=="cria" and kid.origin.of==[c.pets.moss.soul,her.soul] and kid.origin.when>0,"arrived from outside, and born here")
	her.rename("Outra")
	check(c.parents_of("moss",kid).map(func(s): return s.pet_name)==["Musgo","Outra"] and c.generation("moss",kid)==2 and c.generation("moss",her)==1,"renaming a parent does not break the tree")
	var d = Collection.new()
	check(d.restore(JSON.parse_string(JSON.stringify(c.snapshot()))) and d.parents_of("moss",d.kin.moss[1])==[d.pets.moss,d.kin.moss[0]] and d.kin.moss[1].origin.when==kid.origin.when,"the tree survives saving")
	# O par se perdeu do save: o filhote não pode virar filho de si mesmo.
	var lost = JSON.parse_string(JSON.stringify(c.snapshot()))
	lost.kin.moss[0] = 7
	d = Collection.new()
	d.restore(lost)
	check(d.kin.moss.size()==1 and d.parents_of("moss",d.kin.moss[0])==[d.pets.moss] and d.origin_of("moss",d.kin.moss[0])=="cria" and d.generation("moss",d.kin.moss[0])==2,"a missing parent is not replaced")
	for one in lost.kin.moss:
		if one is Dictionary:
			one.erase("origin")
	d = Collection.new()
	d.restore(lost)
	check(d.origin_of("moss",d.kin.moss[0])=="" and d.generation("moss",d.kin.moss[0])==0,"in doubt, the origin is unknown")
	lost = JSON.parse_string(JSON.stringify(c.snapshot()))
	lost.kin.moss[1].origin = {"how":"cria","of":["nada","x"],"when":"z"}
	d = Collection.new()
	check(d.restore(lost) and d.parents_of("moss",d.kin.moss[1]).is_empty() and d.kin.moss[1].origin.when==0,"a broken origin does not invent parents")

# Saves de verdade, gerados pela 0.27.0: casal, ovo pela metade e filhote (com um pai renomeado).
func test_old_saves() -> void:
	for what in ["casal","ovo","filhote"]:
		var file = "res://tests/saves/0.27.0-"+what+".json"
		var raw = JSON.parse_string(FileAccess.get_file_as_string(file))
		var c = Collection.new()
		check(c.load_save(ProjectSettings.globalize_path(file)),"0.27.0 "+what+" opens")
		var after = JSON.parse_string(JSON.stringify(c.snapshot()))
		var changed = []
		for id in raw.pets:
			for pair in [[raw.pets[id],after.pets[id]]]+range(raw.kin[id].size()).map(func(i): return [raw.kin[id][i],after.kin[id][i]]):
				# Ao abrir, a 0.27.0 já largava o que não esquenta nem esfria.
				pair[0].effects = JSON.parse_string(JSON.stringify(Discovery.safe_effects(pair[0].effects)))
				for key in pair[0]:
					if JSON.stringify(pair[0][key])!=JSON.stringify(pair[1][key]):
						changed.append(id+"."+key)
		check(after.eggs.yard.is_empty() and after.kin.yard.is_empty(),"0.27.0 "+what+": no egg and no mate in the yard")
		after.eggs.erase("yard")
		check(changed.is_empty() and JSON.stringify(raw.eggs)==JSON.stringify(after.eggs) and raw.visited==after.visited,"0.27.0 "+what+" keeps everything it had "+str(changed))
		check(c.pets.yard.habits.is_empty() and c.pets.yard.likes.is_empty() and raw.pets.size()==4,"0.27.0 "+what+" gains the yard and nothing else")
		check(c.books.moss.is_empty() and c.origin_of("moss",c.pets.moss)=="fora" and c.origin_of("moss",c.kin.moss[0])=="fora" and c.kin.moss[0].origin.when==0,"0.27.0 "+what+" gets no invented past")
		if what=="ovo":
			check(absf(Collection.ready_part(c.eggs.moss)-12.75/24.0)<0.001 and c.kin.moss.size()==1,"the egg is still halfway")
		if what=="filhote":
			var kid = c.kin.moss[1]
			check(kid.parents==["Musgo","Jacarandá"] and c.origin_of("moss",kid)=="cria" and c.parents_of("moss",kid).map(func(s): return s.pet_name)==["Musguinho","Jacarandá"] and c.generation("moss",kid)==2 and kid.origin.when==0,"the cub finds its parents, even renamed")

func test_keepsakes() -> void:
	var K = State.Keepsakes
	var dice = RandomNumberGenerator.new()
	dice.seed = 11
	var old = State.new()
	check(old.restore({"version":1,"species":"frost","grown":{"tesouros":7}}) and old.keepsakes.size()==7 and old.keepsakes.all(func(k): return k.kind=="crystal" and k.by=="") and K.story("frost",old.keepsakes[0],[old],9e8).contains("ninguém lembra"),"treasures from before keep their place, without an invented story")
	var s = State.new()
	s.rename("Opala")
	var pal = State.new()
	pal.rename("Foxy")
	var list = []
	for i in range(3):
		K.keep(list,K.find(dice,"frost",list,s,"drift"))
	var gift = K.find(dice,"frost",list,s,"drift",pal)
	K.keep(list,gift)
	var then = float(gift.when)
	check(K.story("frost",gift,[s,pal],then+3*86400.0).begins_with("Presente de Opala para Foxy: "+K.title("frost",gift.kind)+", há 3 dias. Achou debaixo da neve") and K.story("frost",list[0],[s,pal],then).begins_with("Opala trouxe") and K.ago(int(then),then+90000.0)=="ontem","a keepsake tells who, when and where")
	pal.rename("Neve")
	check(K.story("frost",gift,[s,pal],then).contains("para Neve") and K.story("frost",gift,[s],then).contains("para Foxy"),"the story follows a new name and remembers who left")
	while list.size()<K.ROOM:
		K.keep(list,K.find(dice,"frost",list,s,"drift"))
	for i in range(60):
		var out = K.keep(list,K.find(dice,"frost",list,s,"drift"))
		if out.is_empty() or out.has("kept"):
			break
	check(list.size()==K.ROOM and list[3]==gift,"a full home makes room for news, but a gift stays in its place")
	check(K.chance([])>K.chance(list)*8.0,"a full home changes slowly")
	var full = []
	for i in range(K.ROOM):
		full.append(K.find(dice,"frost",full,s,"drift",pal))
	check(K.keep(full,K.find(dice,"frost",full,s,"drift"))=={"kept":false},"a home full of gifts gives none away")
	s.keepsakes = list
	var again = State.new()
	s.species = "frost"
	check(again.restore(JSON.parse_string(JSON.stringify(s.snapshot()))) and again.keepsakes==list,"the collection survives saving")
	check(again.restore({"version":1,"species":"frost","keepsakes":[{"kind":"piano"},7,{"kind":"rune","hue":99,"when":"x","by":3}]}) and again.keepsakes.size()==1 and again.keepsakes[0].hue==3 and again.keepsakes[0].by=="","broken keepsakes are repaired")
	# Casas gêmeas: iguais no começo, cada uma com a sua cara depois.
	var apart = {}
	var kinds = 0.0
	for mode_of in ["gosto","sorteio"]:
		var homes = []
		for h in range(24):
			var one = State.new()
			var here = []
			for i in range(40):
				K.keep(here,K.find(dice,"frost",here if mode_of=="gosto" else [],one,"drift"))
			if mode_of=="gosto":
				kinds += K.KINDS.frost.keys().filter(func(x): return here.any(func(k): return k.kind==x)).size()/24.0
			homes.append(K.KINDS.frost.keys().map(func(x): return here.filter(func(k): return k.kind==x).size()/float(K.ROOM)))
		var sum = 0.0
		var pairs = 0
		for a in range(homes.size()):
			for b in range(a):
				for i in range(5):
					sum += absf(homes[a][i]-homes[b][i])*0.5
				pairs += 1
		apart[mode_of] = sum/pairs
	print("INFO: how different two homes are, by taste %.2f, by chance %.2f; %.1f kinds in each" % [apart.gosto,apart.sorteio,kinds])
	check(apart.gosto>apart.sorteio*1.5 and kinds>=3.0,"homes that start the same end up with a face of their own (%.2f, by chance %.2f)" % [apart.gosto,apart.sorteio])

# O laço entre eles: nasce do que vivem juntos, não depende de você e nunca se perde.
# Quanto o corpo entra numa caixa de verdade (0: só encosta).
func bite(b: Dictionary, p: Vector2, body: float) -> float:
	var d = (p-b.p).rotated(b.turn)
	var out = Vector2(maxf(absf(d.x)-b.half.x,0.0),maxf(absf(d.y)-b.half.y,0.0))
	var deep = minf(b.half.x-absf(d.x),b.half.y-absf(d.y))
	return body+deep if deep>0.0 else body-out.length()

# A maquete do Quintal de Casa: medidas que não podem mudar sem querer, passagens e câmera.
func test_yard() -> void:
	var Yard = load("res://scripts/yard.gd")
	check(not "yard" in State.SPECIES and "yard" in State.everyone() and "yard" in load("res://scripts/main.gd").ORDER,"the yard is in the gallery and in the save, and is not one of the fantasy species")
	var w = Yard.new()
	root.add_child(w)
	w.set_process(false)
	w.setup("yard",State.new())
	# A regra do telhado: o metal vai de muro a muro e não chega ao portão.
	var sheet = w.sheet_mesh().get_aabb()
	var left = w.at(0,0).x
	var right = w.at(w.WIDE,0).x
	check(sheet.position.x<=left and sheet.end.x>=right,"the metal roof goes from wall to wall")
	var open_air = (sheet.position.z-w.at(0,w.DEEP).y)/w.M
	check(open_air>4.0,"there is open sky between the metal roof and the gate (%.1f m)" % open_air)
	check(w.clay_mesh().get_aabb().position.z<sheet.end.z,"the clay roof overlaps the metal one, with no gap for the rain")
	var cars = w.boxes.filter(func(b): return b.kind=="car")
	check(cars.size()==2 and cars.all(func(b): return b.p.y+b.half.y<sheet.position.z),"both cars stay under the open sky")
	# O acabamento não mexe na planta: o esculpido cabe na caixa em que ela esbarra, e pesa pouco.
	# peças, teto de triângulos e quanto pode sair da caixa: o retrovisor, a panela em cima da mesa e
	# a barra da toalha.
	var heavy = {"car":[["car"],25000,Vector3(0.09,0.001,0.001)],"white car":[["car_white"],25000,Vector3(0.09,0.001,0.001)],"sofa":[["sofa"],20000,Vector3.ONE*0.001],
		"armchair":[["armchair"],11000,Vector3.ONE*0.001],"bike":[["bike"],7000,Vector3.ONE*0.001],"table":[["table","cloth"],9000,Vector3(0.001,0.12,0.01)],
		"bucket":[["bucket"],1500,Vector3.ONE*0.01],"water":[["bowl"],1000,Vector3.ONE*0.001]}
	for what in heavy:
		var kind = "car" if what=="white car" else what
		var size: Vector3 = w.THINGS.filter(func(t): return t.kind==kind)[0].size
		var reach = AABB()
		var tris = 0
		for name in heavy[what][0]:
			var mesh = load("res://models/"+name+".res")
			reach = mesh.get_aabb() if tris==0 else reach.merge(mesh.get_aabb())
			tris += mesh.surface_get_array_index_len(0)/3
		var out_by = Vector3(maxf(reach.end.x,-reach.position.x)-size.x*0.5,reach.end.y-size.y,maxf(reach.end.z,-reach.position.z)-size.z*0.5)
		var room: Vector3 = heavy[what][2]
		check(out_by.x<room.x and out_by.y<room.y and out_by.z<room.z and reach.position.y>-0.02,"the sculpted %s fits its collision box %s" % [what,out_by])
		check(reach.size.x>size.x*0.90 and reach.size.y>size.y*0.90 and reach.size.z>size.z*0.90,"the sculpted %s fills its box: nobody bumps into thin air" % what)
		check(tris<heavy[what][1],"the %s is light enough for a phone (%d triangles)" % [what,tris])
	check(w.covers.all(func(c): return c.node.get_child_count()==1 and c.node.get_child(0).cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY),"what opens for the camera keeps its shadow: the sun does not flicker indoors")
	check(w.floor_mat.get_shader_parameter("contact")!=null,"objects darken the floor where they touch it")
	var apart = true
	for a in w.boxes:
		check(Rect2(w.at(0,w.DEEP),Vector2(w.WIDE,w.DEEP)*w.M).grow(0.02).encloses(Rect2(a.p,Vector2.ZERO).expand(a.p+a.half.rotated(-a.turn)).expand(a.p-a.half.rotated(-a.turn))),"%s stays inside the walls" % a.kind)
		for b in w.boxes:
			apart = apart and (is_same(a,b) or a.p.distance_to(b.p)>minf(a.half.x,a.half.y)+minf(b.half.x,b.half.y))
	check(apart,"no object stands inside another")
	# Um corpo do tamanho da Foxy dá a volta em tudo, pelo mesmo caminho e com a mesma
	# colisão do jogo.
	var tour = {"sofa":Vector2(1.45,1.95),"water":Vector2(1.10,0.75),"table":Vector2(4.85,2.15),"bucket":Vector2(5.35,1.00),
		"behind the column":Vector2(5.65,3.90),"hose":Vector2(5.50,5.30),"bicycle":Vector2(1.10,5.05),"left aisle":Vector2(0.55,9.2),"left corner of the gate":Vector2(0.6,11.3),
		"between the cars, at the gate":Vector2(3.1,11.35),"between the cars":Vector2(3.1,9.2),"right aisle":Vector2(5.65,9.2),"right corner of the gate":Vector2(5.6,11.3),"white car, open hood":Vector2(4.36,6.7),"armchair":Vector2(1.35,3.35)}
	w.place = w.nav.free_spot(w.at(3.1,2.6))
	w.height_now = w.surface(w.place)
	var body: float = w.traits.body
	var deepest = 0.0
	var hit = ""
	var steepest = 0.0
	var out = false
	for spot in tour:
		var goal: Vector2 = w.nav.free_spot(w.at(tour[spot].x,tour[spot].y))
		check(goal.distance_to(w.at(tour[spot].x,tour[spot].y))<0.40,"there is room to stand: "+spot)
		var time = 0.0
		while w.place.distance_to(goal)>0.12 and time<40.0:
			var way: Vector2 = w.nav.next_point(w.place,goal,0.05)
			var before: float = w.height_now
			w.place = w.keep_out(w.keep_out(w.place+(way-w.place).limit_length(w.traits.speed*0.05)))
			w.height_now = w.surface(w.place)
			steepest = maxf(steepest,absf(w.height_now-before))
			time += 0.05
			out = out or not Rect2(w.at(0,w.DEEP),Vector2(w.WIDE,w.DEEP)*w.M).grow(-body*0.85).has_point(w.place)
			for b in w.boxes:
				var how = bite(b,w.place,body)
				if how>deepest:
					deepest = how
					hit = b.kind
		check(time<40.0,"the body gets there: %s (%.0f s)" % [spot,time])
	check(deepest<0.12,"the body never enters an object (%.2f at most, %s)" % [deepest,hit])
	check(not out,"the body never enters a wall or the gate")
	check(steepest<0.10,"the curb is a small step (%.2f)" % steepest)
	# A câmera: de qualquer lado, nada que não tenha sumido fica na frente dela.
	root.size = Vector2i(540,1200)
	w.immerse()
	var views = 0
	var seen = 0
	var blind = {}
	for spot in tour:
		w.place = w.nav.free_spot(w.at(tour[spot].x,tour[spot].y))
		w.height_now = w.surface(w.place)
		w.model.position = Vector3(w.place.x,w.height_now,w.place.y)
		for k in range(8):
			w.yaw = k*TAU/8.0
			w.pitch = 0.46
			w.distance = 8.6
			w.tilt_up = 0.0
			for i in range(30):
				w.touched = 0.0
				w.update_camera(0.1)
			views += 1
			var chest = Vector3(w.place.x,w.height_now+0.55,w.place.y)
			var clear = true
			for c in w.covers:
				for f in [[0,1,2],[0,2,3]]:
					clear = clear and (c.open>0.95 or Geometry3D.segment_intersects_triangle(w.camera.position,chest,c.screen[f[0]],c.screen[f[1]],c.screen[f[2]])==null)
			for t in range(1,40):
				var q = chest.lerp(w.camera.position,t/40.0)
				for b in w.boxes:
					if b.kind!="column" and bite(b,Vector2(q.x,q.z),0.0)>0.05 and q.y<w.FLOOR+b.tall*0.9:
						clear = false
						blind[spot+" / "+b.kind] = blind.get(spot+" / "+b.kind,0)+1
			seen += int(clear)
	check(seen>=views*0.97,"she is in sight from every side (%d of %d) %s" % [seen,views,blind])
	w.free()

func test_company() -> void:
	var dice = RandomNumberGenerator.new()
	dice.seed = 8
	var Company = World.Company
	var c = Collection.new()
	c.pets.frost.age = 400.0
	c.pets.frost.bond = 30
	var w = World.new()
	root.add_child(w)
	w.set_process(false)
	w.setup("frost",c.pets.frost)
	w.rng.seed = 3
	await process_frame
	var one = c.pets.frost
	# Sozinha também acha coisas enquanto você está fora, e o que é contado está na estante.
	var alone = ""
	for i in range(20):
		w.mode = "idle"
		alone = w.company.while_away(50.0)
		if alone!="":
			break
	check(alone.begins_with("Enquanto você estava fora, Foxy achou "+World.Keepsakes.title("frost",one.keepsakes[-1].kind)) and one.keepsakes.size()==1 and w.indoors and one.nook=="","alone, it may bring something home while you are away: "+alone)
	w.indoors = false
	w.place = w.nav.free_spot(Vector2(-3.4,3.4))
	var two = c.welcome("frost",dice)
	w.join(two)
	check(one.soul!=two.soul and Company.tie(one,two)==Company.FIRST and Company.tie(two,one)==Company.FIRST and Company.title(one,two)=="ainda se conhecendo","newcomers start as strangers")
	w.caress()
	check(Company.tie(one,two)==Company.FIRST and one.bond==31,"your affection and their friendship are separate")
	var told = []
	w.milestone.connect(func(t): told.append(t))
	for i in range(40):
		w.company.closer(0,1,0.02)
	check(told.size()==2 and told[0].ends_with("agora são amigos!") and told[1].ends_with("grandes amigos!") and Company.tie(one,two)<1.0,"friendship grows in steps, each told once "+str(told))
	# Bola: os dois correm, e quem chega primeiro joga para o outro.
	var ready = func():
		for k in range(2):
			w.on_behalf(k,func():
				w.drop_item()
				w.mode = "idle"
				w.plan = {}
				w.route = []
				w.inventing = {}
				w.indoors = false
				w.homeward = false
				w.carrying = false
				w.treasure = {}
				w.meal = {}
				w.wait = 999.0
				w.state.energy = 90
				w.place = w.nav.free_spot(Vector2(-3.4+k*1.6,3.4)))
	ready.call()
	w.throw_item("ball",w.nav.free_spot(Vector2(-1.2,4.6)))
	check(w.of(1,&"mode")=="share" and w.company.sharers(0)==[1],"both run after the ball")
	var most = 0
	for i in range(2400):
		w.step(0.05)
		most = maxi(most,w.item.get("kicks",0))
		if w.item.is_empty():
			break
	check(w.item.is_empty() and most>=4 and w.of(1,&"mode")!="share" and one.diary.has("jogou bola em dupla") and two.diary.has("jogou bola em dupla") and two.energy<90,"they play ball together to the end (%d kicks)" % most)
	# Pega-pega com troca de papéis; você interrompe quando quiser.
	ready.call()
	check(w.company.start("tag") and w.mode=="tag" and w.of(1,&"mode")=="flee","one calls the other to play tag")
	var swaps = [0]
	until(w,40,func():
		swaps[0] = maxi(swaps[0],w.company.tag.get("swaps",0))
		return w.company.tag.is_empty())
	check(w.company.tag.is_empty() and swaps[0]>=1 and one.diary.has("brincou de pega-pega") and not w.of(1,&"mode") in ["tag","flee"],"tag swaps roles and ends well (%d)" % swaps[0])
	ready.call()
	w.company.start("tag")
	w.call_to(w.nav.free_spot(w.place+Vector2(1.0,0.0)))
	w.step(0.05)
	check(w.mode=="walk" and w.company.tag.is_empty() and w.of(1,&"mode")=="idle","calling one of them stops the chase")
	# Olhar e imitar.
	ready.call()
	two.games = [{"moves":["hop","roll"],"at":"drift","parent":"","joy":0.9,"skill":0.9,"times":9}]
	var copies = {}
	var fair = true
	for i in range(60):
		var g = World.Invention.imitate(dice,State.new(),two)
		copies[World.Invention.key_of(g)] = true
		fair = fair and g.moves.size()==2 and g.at=="drift" and g.moves[0]!=g.moves[1] and g.times==0
	check(fair and copies.has("hop-roll@drift") and copies.size()>1 and two.games[0].times==9,"copying a game sometimes changes it (%d versions)" % copies.size())
	check(w.company.start("watch") and until(w,30,func(): return one.diary.has("ficou de olho no outro")),"one goes to see what the other is doing")
	ready.call()
	check(w.company.start("company") and until(w,30,func(): return one.diary.has("fez companhia")) and two.diary.has("fez companhia"),"one keeps the other company")
	# Quem imitou e gostou chama o outro para fazer igual, os dois ao mesmo tempo.
	ready.call()
	var copied = {"moves":["hop","shake"],"at":"drift","parent":World.Invention.title(two.games[0]),"joy":0.9,"skill":0.2,"times":1}
	one.games = [copied]
	var times = two.games[0].times
	w.company.start_duet(1,copied)
	check(w.inventing.get("duet",-1)==1 and w.of(1,&"inventing").get("duet",-1)==0 and w.of(1,&"inventing").game.moves==["hop","roll"],"each one plays it in its own way")
	var in_time = [false]
	check(until(w,60,func():
		in_time[0] = in_time[0] or w.model.trick=="hop" and w.of(1,&"model").trick=="hop" and w.inventing.get("step",0)==1 and w.of(1,&"inventing").get("step",0)==1
		return one.diary.has("brincou em dupla")) and in_time[0] and two.games[0].times==times+1 and copied.times==2 and w.of(1,&"inventing").is_empty(),"both start together and finish together")
	# Carinho logo depois ensina o que vale a pena.
	ready.call()
	w.mind.last_choice = "tour"
	w.mind.since = 1.0
	one.habits.erase("tour")
	w.caress()
	var once: float = one.habits.tour.like
	w.caress()
	check(once>0.4 and one.habits.tour.like==once,"your affection teaches, once per choice")
	# Dormir juntos num cantinho que acharam.
	ready.call()
	told.clear()
	w.weather = "day"
	one.energy = 25
	two.energy = 40
	check(w.company.nap_together() and one.nook!="" and told.any(func(t): return t.contains("descobriram um cantinho")),"they find a nook of their own")
	check(until(w,90,func(): return w.mode=="sleep" and w.of(1,&"mode")=="sleep") and w.outdoors and w.place.distance_to(w.of(1,&"place"))<w.traits.body*2.6 and w.place.distance_to(w.traits.bed)>1.5,"they sleep side by side, away from the house")
	w.weather = "rain"
	w.step(0.05)
	check(w.mode=="sleep","snow does not wake Foxy")
	w.weather = "day"
	one.energy = 95
	two.energy = 95
	check(until(w,60,func(): return w.mode!="sleep" and w.of(1,&"mode")!="sleep") and not w.outdoors and not one.sleeping,"they wake up on their own")
	# Você ficou fora.
	ready.call()
	check(w.company.while_away(0.5)=="","a short break has no story")
	# Casa cheia: aqui interessam o cochilo e o jardim.
	while one.keepsakes.size()<World.Keepsakes.ROOM:
		w.home.keep_treasure(World.Keepsakes.find(dice,"frost",one.keepsakes,one,"drift"))
	var tale: String = w.company.while_away(9.0)
	check(tale.begins_with("Enquanto você estava fora, "+one.pet_name+" e "+two.pet_name) and (w.mode=="sleep" and w.outdoors and w.place.distance_to(w.company.nook()[0])<0.01 or tale.contains("fizeram") or tale.contains("esculpiram") or tale.contains("desenterraram")),"what is told is there to be seen: "+tale)
	ready.call()
	one.sleeping = false
	two.sleeping = false
	var grown = one.grown.duplicate()
	for i in range(12):
		tale = w.company.while_away(9.0)
		if one.grown!=grown:
			break
		ready.call()
		one.sleeping = false
		two.sleeping = false
	check(one.grown!=grown and not tale.contains("cantinho") and tale!="","together they also change the garden: "+tale)
	# Presente: vai na boca até em casa, mesmo que você o chame no caminho.
	ready.call()
	one.sleeping = false
	two.sleeping = false
	one.keepsakes.clear()
	w.home.show_stash()
	var warm = Company.tie(one,two)
	for i in range(80):
		w.find_keepsake("drift")
		if w.treasure.to==two.soul:
			break
	check(w.treasure.to==two.soul and w.model.muzzle.get_children().filter(func(x): return x.has_meta("held")).size()==1,"finds something and thinks of the other")
	w.wait = 0.1
	until(w,3,func(): return w.homeward)
	w.call_to(w.nav.free_spot(Vector2(-3.4,3.4)))
	check(not w.homeward and not w.treasure.is_empty(),"called on the way, it does not lose what it carries")
	check(until(w,120,func(): return w.treasure.is_empty()) and w.indoors and one.keepsakes.size()==1 and w.home.stash.filter(func(x): return x.visible).size()==1 and w.model.muzzle.get_children().all(func(x): return not x.has_meta("held")),"and leaves it at home")
	check(one.keepsakes[0].to==two.soul and one.diary.has("deu um presente") and two.diary.has("ganhou um presente") and Company.tie(one,two)>warm,"a gift brings them closer")
	# Tocar no objeto conta a história.
	w.wait = 999.0
	until(w,2,func(): return false)
	w.camera.position = w.home.stash[0].global_position+Vector3(0,2.2,2.2)
	w.camera.look_at(w.home.stash[0].global_position)
	check(is_same(w.home.keepsake_hit(w.camera.unproject_position(w.home.stash[0].global_position+Vector3(0,0.12,0))),one.keepsakes[0]),"touching a keepsake finds its story")
	w.home.opened = 0.0
	check(w.home.keepsake_hit(w.camera.unproject_position(w.home.stash[0].global_position)).is_empty(),"a closed home keeps its secrets")
	# Comida: leva para quem está com fome, e os dois comem.
	ready.call()
	one.sleeping = false
	two.sleeping = false
	one.fullness = 60
	two.fullness = 40
	var tied = Company.tie(one,two)
	w.pantry.harvest(w.pantry.source())
	w.wait = 0.1
	check(until(w,40,func(): return w.meal.is_empty()) and two.fullness>=40+w.pantry.MEAL*2/3 and one.fullness>=60+w.pantry.MEAL*2/3 and two.diary.has("dividiu a comida") and Company.tie(one,two)>tied,"shares food with whoever is hungry (%d and %d)" % [one.fullness,two.fullness])
	ready.call()
	two.fullness = 40
	one.fullness = 95
	w.pantry.harvest(w.pantry.source())
	w.on_behalf(1,func():
		w.mode = "sleep"
		w.napping = false
		two.sleeping = true)
	w.wait = 0.1
	check(until(w,90,func(): return w.meal.is_empty()) and w.pantry.stock()==1,"nobody within reach: it goes to the pantry")
	w.on_behalf(1,func(): w.mode = "idle")
	two.sleeping = false
	# Som: quem está longe escuta depois, e cada um decide o que fazer.
	ready.call()
	var ears = w.senses
	var gem = w.playthings.list.filter(func(o): return o.kind=="chime")[0]
	ears.waves.clear()
	ears.tired.clear()
	ears.make("chime",gem.p,gem)
	check(ears.waves.size()==1 and ears.waves[0].to==1 and ears.waves[0].left>0.25,"the sound travels to whoever is within reach")
	ears.waves.clear()
	w.on_behalf(1,func(): w.mode = "sleep")
	ears.make("chime",gem.p,gem)
	check(ears.waves.is_empty(),"nobody is woken up by it")
	w.on_behalf(1,func(): w.mode = "perform")
	ears.make("chime",gem.p,gem)
	w.on_behalf(1,func(): ears.hear(ears.waves[0]))
	check(ears.tally.busy==1 and w.of(1,&"mode")=="perform" and w.of(1,&"model").alert==1.0,"someone busy only pricks up the ears")
	ready.call()
	var wave = ears.waves[0]
	ears.waves.clear()
	w.on_behalf(1,func(): ears.react(wave,"answer"))
	check(ears.waves.size()==1 and ears.waves[0].to==0 and ears.waves[0].what=="answer" and ears.wishes(ears.waves[0]).answer==0.0,"an answer comes back, and does not echo forever")
	ears.waves.clear()
	ready.call()
	var liked = one.likes.get(gem.key,0)
	w.on_behalf(1,func(): ears.react(wave,"come"))
	check(until(w,40,func(): return two.diary.has("atendeu um chamado")) and one.likes.get(gem.key,0)==liked+3,"comes to the call, and the caller learns that it brings company")
	var eager = []
	w.on_behalf(1,func():
		for worn in [0.0,3.0]:
			ears.tired["1chime"] = worn
			eager.append(ears.wishes(wave).come))
	check(eager[1]<eager[0]*0.2,"the same sound over and over loses its charm")
	# Câmera de quem só observa: vai atrás do que está acontecendo.
	if not w.company.tag.is_empty():
		w.company.end_tag(false)
	ready.call()
	w.watching = true
	w.touched = 9.0
	w.shot = w.SHOT+1.0
	w.choose(0)
	w.touched = 9.0
	w.on_behalf(1,func():
		w.subject = gem
		w.mode = "perform")
	w.film(0.1,Vector3.ZERO)
	check(w.chosen==1 and w.state==two and w.touched==9.0,"while you watch, the camera goes to whoever is doing something")
	w.film(0.1,Vector3.ZERO)
	w.on_behalf(1,func(): w.mode = "idle")
	w.on_behalf(0,func(): w.mode = "perform")
	w.film(0.1,Vector3.ZERO)
	check(w.chosen==1,"but it does not jump back and forth")
	w.on_behalf(0,func(): w.mode = "idle")
	w.watching = false
	w.choose(0)
	# Salvar, trocar de nome e abrir de novo.
	c.visited.frost = 1000.0
	two.rename("Outro nome")
	var much = Company.tie(one,two)
	var path = "user://test_company.json"
	var d = Collection.new()
	check(c.save(path) and d.load_save(path) and absf(Company.tie(d.pets.frost,d.kin.frost[0])-much)<0.0001 and d.pets.frost.nook==one.nook and d.away("frost",1000.0+7200.0)==2.0 and d.away("frost",5.0)==0.0 and d.away("moss",9e9)==0.0,"friendship, nook and last visit survive saving and renaming")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var old = State.new()
	check(old.restore({"version":1,"ties":{"a":"x","b":7.0},"nook":5,"soul":9}) and old.ties=={"b":1.0} and old.nook=="" and old.soul.length()==16,"old or broken saves open without friendships")
	one.nook = "nada|3"
	check(w.company.nook().is_empty() and w.company.nook_name()=="","a nook that no longer exists is forgotten")
	w.queue_free()
	await process_frame

# O corpo acompanha a ladeira e a câmera não fica atrás de nada.
func test_ground(w: Node3D, id: String) -> void:
	var dice = RandomNumberGenerator.new()
	dice.seed = 9
	var gaps = []
	var hidden = 0
	w.immerse()
	var n = 0
	while n<150:
		var p = Vector2.from_angle(dice.randf()*TAU)*dice.randf_range(0.5,9.5)
		if w.nav.blocked(p) or w.height(p)<w.water_level()+0.1:
			continue
		n += 1
		w.mode = "idle"
		w.wait = 999.0
		w.place = p
		w.heading = dice.randf()*TAU
		w.height_now = w.surface(p)
		for i in range(12):
			w.step(0.1)
		var worst = 0.0
		for q in [Vector3(0.2,0,0.26),Vector3(-0.2,0,0.26),Vector3(0.2,0,-0.26),Vector3(-0.2,0,-0.26)]:
			var paw = w.model.transform*(q/w.model.scale.x)
			worst = maxf(worst,paw.y-w.height(Vector2(paw.x,paw.z)))
		gaps.append(worst)
		w.focus = Vector3(w.place.x,w.height_now+0.4,w.place.y)
		w.yaw = dice.randf()*TAU
		w.pitch = 0.46
		w.distance = 8.6
		w.dodge_left = 0.0
		for i in range(50):
			w.touched = 1.5
			w.update_camera(0.1)
		hidden += int(w.view_clear(w.yaw,w.pitch+w.tilt_up,true)<w.distance*w.come_near-0.1)
	gaps.sort()
	check(gaps[int(n*0.9)]<0.16,id+" keeps its feet on the ground on slopes (%.2f)" % gaps[int(n*0.9)])
	check(hidden<=n*0.03,id+" is not hidden behind rocks or walls (%d of %d)" % [hidden,n])

# Uma ilha com família: cada um vive a própria vida, com o mesmo repertório.
func test_family(id: String) -> void:
	var dice = RandomNumberGenerator.new()
	dice.seed = 21
	var c = Collection.new()
	c.pets[id].age = 400.0
	var w = World.new()
	root.add_child(w)
	w.set_process(false)
	w.setup(id,c.pets[id])
	await process_frame
	var alone = w.traits.bed
	var two = c.welcome(id,dice)
	w.join(two)
	check(w.bodies.size()==2 and w.now==0 and w.state==c.pets[id] and w.of(1,&"model")!=w.model and w.of(1,&"traits").bed!=w.traits.bed and World.TRAITS[id].bed==alone,id+" has a partner with its own body and bed")
	var due = [0]
	w.egg_due.connect(func():
		due[0] += 1
		if c.can_lay(id):
			w.set_egg(c.lay(id,dice)))
	check(until(w,120,func(): return w.nest!=null) and w.nest.waiting(),id+" finds an egg in the nest")
	var around = 0
	for i in range(12):
		around += int(w.nav.walkable(w.home.porch(),w.nest.at+Vector2.from_angle(i*TAU/12.0)*(w.nest.R+w.traits.body+0.4)))
	check(around==12 and not w.home.holds(w.nest.at) and w.nest.position.y>=w.water_level()-0.05,id+" can walk all around the nest (%d of 12, %.2f high, %.1f from the door)" % [around,w.nest.position.y,w.nest.at.distance_to(w.home.porch())])
	# Comida, carinho e brincadeira valem para quem você escolheu.
	w.choose(1)
	w.mode = "idle"
	w.wait = 999
	# Sem fome, nenhum dos dois vai buscar comida por conta própria no meio da medida.
	two.fullness = 75
	c.pets[id].fullness = 80
	check(w.state==two and w.throw_item("food",w.nav.free_spot(w.place+Vector2(1.5,0.5))) and until(w,60,func(): return w.item.is_empty()) and two.fullness==87 and c.pets[id].fullness==80,id+" feeds the one you chose")
	var bond = c.pets[id].bond
	w.caress()
	check(two.bond>=1 and c.pets[id].bond==bond,id+" gives each one its own bond")
	w.nest.rest = 0.0
	var warm = c.eggs[id].warm
	w.nest.tend()
	w.nest.tend()
	check(is_equal_approx(c.eggs[id].warm,warm+0.5),id+" lets the egg rest between caresses")
	var born = [0]
	w.hatched.connect(func():
		born[0] += 1
		w.welcome_baby(c.hatch(id,dice)))
	c.eggs[id].age = 30.0
	check(until(w,90,func(): return born[0]==1) and w.bodies.size()==3 and w.look_here==null and w.nest.opened and w.of(2,&"model").phase_now==0,id+" sees the cub hatch")
	w.choose(0)
	# Quase doze minutos juntos.
	var played = [{},{},{}]
	var areas = [{},{},{}]
	var inside = 0
	var shared = 0
	var safe = true
	var where = ""
	var longest = 0.0
	var told = [0]
	w.changed.connect(func(): told[0] += int(w.state!=c.pets[id]))
	for i in range(14000):
		w.step(0.05)
		if w.now!=0 or w.aside:
			safe = false
		for k in range(3):
			var p: Vector2 = w.of(k,&"place")
			var mode: String = w.of(k,&"mode")
			if mode=="perform":
				played[k][w.of(k,&"subject").kind] = true
			if i%20==0:
				areas[k][Vector2i(floori(p.x/3.0),floori(p.y/3.0))] = true
			if mode in ["walk","visit"]:
				longest = maxf(longest,w.of(k,&"stuck"))
			if not w.inside(p,0.92) or is_nan(w.of(k,&"height_now")) or w.of(k,&"height_now")<w.height(p)-0.35:
				safe = false
				where = "%d %s em %s" % [k,mode,p]
			for j in range(k):
				if w.of(j,&"indoors") or w.of(k,&"indoors") or absf(w.of(j,&"height_now")-w.of(k,&"height_now"))>0.7:
					continue
				if p.distance_to(w.of(j,&"place"))<w.traits.body*0.8:
					inside += 1
				if mode=="perform" and w.of(j,&"mode")=="perform" and is_same(w.of(j,&"subject"),w.of(k,&"subject")):
					shared += 1
	print("INFO: %s family, overlap %.1f%%, same toy %.1f%%, longest trip %.1f, areas %s, toys %s" % [id,inside/140.0,shared/140.0,longest,areas.map(func(a): return a.size()),played.map(func(a): return a.size())])
	check(safe,id+" family stays on the island and keeps its turns "+where)
	check(played.all(func(a): return a.size()>=2) and areas.all(func(a): return a.size()>=10),id+" family: everyone plays and explores on their own")
	check(inside<14000*0.03,id+" family: bodies do not go through each other (%.1f%%)" % (inside/140.0))
	check(shared<14000*0.02,id+" family: two rarely crowd the same toy (%.1f%%)" % (shared/140.0))
	check(longest<45.0,id+" family: nobody gets stuck (%.1f s)" % longest)
	check(told[0]==0,id+" family: news always arrive with the chosen one in place")
	check(c.kin[id][1].diary.size()>=3 and c.kin[id][1].diary!=two.diary,id+" cub lives its own story")
	# Todos dormem na mesma casa, sem um em cima do outro.
	for k in range(3):
		w.on_behalf(k,func():
			if w.mode!="sleep":
				w.toggle_sleep())
	var all_in = until(w,150,func(): return range(3).all(func(k): return w.of(k,&"mode")=="sleep"))
	var least = INF
	for k in range(3):
		for j in range(k):
			least = minf(least,w.of(k,&"place").distance_to(w.of(j,&"place")))
	check(all_in and least>w.traits.body*1.2,id+" family sleeps side by side (%.2f)" % least)
	w.queue_free()
	await process_frame

# A Pandora parada: o corpo é o dela, e nada de fantasia. Ela não entra no núcleo do jogo.
func test_pandora() -> void:
	for file in DirAccess.get_files_at("res://scripts"):
		if file=="domestic.gd":
			check(FileAccess.get_file_as_string("res://scripts/"+file).to_lower().count("pandora")==1,"the only door between her and the game is one line")
		elif file.ends_with(".gd") and not file in ["pandora.gd","yard.gd"]:
			check(not "pandora" in FileAccess.get_file_as_string("res://scripts/"+file).to_lower(),"the core does not know Pandora: "+file)
	var dog = load("res://scripts/pandora.gd").new()
	root.add_child(dog)
	dog.build()
	var body: MeshInstance3D = dog.bones.get_child(0)
	var mesh: ArrayMesh = body.mesh
	var arrays = mesh.surface_get_arrays(0)
	check(arrays[Mesh.ARRAY_INDEX].size()/3<85000,"her body is light: %d triangles" % [arrays[Mesh.ARRAY_INDEX].size()/3])
	# Tamanho de verdade, na régua do quintal: a cernelha perto de 55 cm, patas no chão.
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var withers = 0.0
	var low = 9.0
	for v in verts:
		low = minf(low,v.y)
		if absf(v.x)<0.03 and absf(v.z-0.08)<0.03:
			withers = maxf(withers,v.y)
	var tall = withers*dog.stature()/load("res://scripts/yard.gd").M
	check(tall>0.50 and tall<0.60,"she is as tall as the real one: %.2f m" % tall)
	check(absf(low)<0.02,"her paws touch the floor")
	# Um olho de cada cor: o esquerdo dela, em x positivo, é o azul.
	check(dog.eyes.size()==2 and dog.lids.size()==2,"two eyes that can close")
	for eye in dog.eyes:
		var tone: Color = eye.material_override.get_shader_parameter("inner")
		var left = eye.get_parent().position.x>0.0
		check((tone.b>tone.r) if left else (tone.r>tone.b),"%s eye has its own colour" % ["left" if left else "right"])
	# Nada de fantasia: sem runa, chifre, asa, broto, luz própria nem fase.
	check(dog.runes.is_empty() and dog.horns.is_empty() and dog.wings.is_empty() and dog.sprouts.is_empty() and dog.glow_light==null and dog.find_children("*","Light3D",true,false).is_empty(),"she is an ordinary dog")
	check(not "_rune" in str(mesh.resource_path) and not dog.phase_now in [0,1],"she has no dragon phases")
	# Os ossos: cada ponto da pele tem dono, e os pesos somam um.
	var names: Array = mesh.get_meta("bones")
	var owners: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var whole = true
	var used = {}
	for i in range(verts.size()):
		var sum = 0.0
		for k in range(4):
			sum += weights[i*4+k]
			if weights[i*4+k]>0.5:
				used[owners[i*4+k]] = true
		whole = whole and absf(sum-1.0)<0.01
	check(whole and used.size()==names.size(),"every bone holds skin: %d of %d" % [used.size(),names.size()])
	var crossed = false
	for i in range(verts.size()):
		var n: String = names[owners[i*4]]
		if n.ends_with("L") or n.ends_with("R"):
			crossed = crossed or (verts[i].x<-0.03 if n.ends_with("L") else verts[i].x>0.03)
	check(not crossed,"no leg or ear pulls skin from the other side")
	# Parada, a pele fica onde foi esculpida; os ossos seguem os pivôs.
	var still = true
	for i in range(names.size()):
		still = still and dog.bones.get_bone_pose(i).is_equal_approx(dog.bones.get_bone_rest(i))
	check(still,"standing still, she is as sculpted")
	dog.tilt = 0.3
	dog.tilt_goal = 0.3
	dog.legs[0].rotation.x = 0.4
	for i in range(3):
		dog._process(0.03)
	var skull = dog.bones.get_bone_pose(names.find("head"))
	check(absf(skull.basis.get_euler().z)>0.2,"she tilts her head")
	check(dog.eyes[0].global_position.distance_to(dog.head.global_position)<0.5 and dog.muzzle.global_position.z>dog.eyes[0].global_position.z,"eyes and mouth ride on the head")
	check(dog.bones.get_bone_pose(names.find("tail4")).origin.y>dog.bones.get_bone_rest(names.find("tail4")).origin.y+0.15,"a happy tail curls up")
	# Os movimentos que já existem não quebram nela.
	for pose in ["sit","stretch","shake","sniff","look","roll","beg","hop"]:
		dog.trick = pose
		dog.trick_time = 0.3
		dog.trick_left = 0.3
		for i in range(4):
			dog._process(0.05)
	dog.sleeping = true
	for i in range(30):
		dog._process(0.1)
	check(not dog.eyes[0].visible and dog.lids[0].visible,"she closes her eyes to sleep")
	check(dog.head.global_position.y<0.45*dog.scale.y+0.05 and skin_floor(dog,arrays,names)>-0.04,"she sleeps with her head on the floor, not in it (%.3f)" % skin_floor(dog,arrays,names))
	dog_moves(arrays,names)
	dog.build()
	check(dog.eyes.size()==2 and dog.legs.size()==4,"building again starts clean")
	dog.free()
	var w = load("res://scripts/yard.gd").new()
	root.add_child(w)
	w.set_process(false)
	w.setup("yard",State.new())
	check(w.model.get_script()==load("res://scripts/pandora.gd"),"the yard is hers")
	w.free()

# Um animal doméstico solto no quintal: decide sozinho, no jeito e no passo dele.
func test_companion() -> void:
	var code = FileAccess.get_file_as_string("res://scripts/companion.gd").to_lower()
	for word in ["pandora","bandido","yard","sofa","sofá","portão","carro"]:
		check(not word in code,"the mind knows no one and no place by name: "+word)
	var w = load("res://scripts/yard.gd").new()
	root.add_child(w)
	w.set_process(false)
	var s = State.new()
	w.setup("yard",s)
	w.weather = "day"
	w.rng.seed = 5
	var dog = w.model
	check(s.habits.is_empty() and s.likes.is_empty(),"she is born with no favourite place or habit")
	# Presa, fica onde a puseram.
	w.loose = false
	var start: Vector2 = w.place
	for i in range(20):
		w._process(0.1)
	check(w.place==start and w.mind.doing.is_empty(),"held for a photo, she stays put")
	w.loose = true
	# Dez minutos sem ninguém mandar.
	var told = {}
	w.happened.connect(func(text): told[text] = true)
	var life = live_alone(w,600.0)
	check(life.poses.size()>=4,"on her own she walks, stands, sits and lies down: %s" % [life.poses])
	check(told.size()>=6 and s.habits.size()>=4,"she does different things: %d" % told.size())
	check(life.squares>=30,"she uses the whole yard: %d squares of a metre" % life.squares)
	check(life.fastest<=w.traits.trot*1.35,"she never jumps from one place to another (%.2f)" % life.fastest)
	check(life.nose<0.13,"her nose stays out of walls and furniture (%.2f)" % life.nose)
	check(life.late==0,"she gets where she wants to go")
	check(not life.outside,"she never leaves the yard")
	check(s.likes.keys().any(func(k): return k.begins_with("canto:")),"a corner where she rested is worth a little more next time")
	var plan: Array = w.mind.rest(w)
	check(plan.any(func(d): return d.has("circle")) and plan.any(func(d): return d.get("pose","")=="lie"),"she turns around herself before lying down")
	# O gosto vem do que viveu: onde já descansou bem, volta mais.
	var count = func() -> int:
		var times = 0
		for i in range(300):
			w.mind.recent.clear()
			times += int(w.mind.lie_down(w)[0].corner_name==w.corners[2].say)
		return times
	s.likes.clear()
	var before = count.call()
	s.enjoy("canto:"+w.corners[2].say,12)
	var after = count.call()
	check(after>before*1.4 and after<220,"living there makes a favourite, never the only one: %d, then %d of 300" % [before,after])
	# Cansada, dorme deitada e acorda sozinha.
	s.energy = 28
	w.mind.attend([])
	for i in range(1200):
		if w.mode=="sleep":
			break
		live_alone(w,0.05)
	check(w.mode=="sleep" and s.sleeping,"tired, she goes to sleep by herself")
	live_alone(w,4.0)
	check(dog.rear>0.95 and dog.fore>0.95 and dog.sleeping,"she sleeps lying down")
	check(not w.call_to(w.at(3.1,5.0)) and not w.caress(),"asleep, she is left alone")
	s.energy = 90
	live_alone(w,200.0)
	check(not s.sleeping,"rested, she wakes up by herself")
	# Posta para dormir por você, espera você.
	w.toggle_sleep()
	live_alone(w,60.0)
	check(w.mode=="sleep" and not w.napping,"sent to bed, she goes")
	live_alone(w,240.0)
	check(w.mode=="sleep","and waits for you to wake her")
	w.toggle_sleep()
	check(w.mode!="sleep" and not s.sleeping,"you can wake her")
	# Chamada, vem, senta e olha.
	live_alone(w,8.0)
	var here: Vector2 = w.nav.free_spot(w.at(3.4,5.4))
	check(w.call_to(here),"called, she listens")
	var time = 0.0
	while time<25.0 and not (w.mind.doing.get("look","") is String and w.mind.doing.get("look","")=="you"):
		live_alone(w,0.05)
		time += 0.05
	check(w.place.distance_to(here)<0.45,"called, she comes (%.0f s)" % time)
	live_alone(w,2.0)
	check(dog.rear>0.9 and dog.fore<0.1,"and sits in front of you")
	# Carinho deitada: continua deitada.
	w.mind.attend([{"stay":30.0,"pose":"lie"}])
	live_alone(w,4.0)
	check(w.caress() and w.notice_left>0.0,"she likes to be petted")
	live_alone(w,1.0)
	check(dog.fore>0.95,"petted while lying down, she stays down")
	# O jeito e o passo são do morador: outro corpo, no mesmo lugar, vive em outro ritmo.
	var calm: Dictionary = w.traits.duplicate()
	calm.merge({"speed":0.45,"amble":0.35,"trot":0.70,"rest":1.6,"temper":{"tour":0.4,"explore":0.6,"watch":1.5,"home":4.0,"seek":0.6,"wander":0.4,"quirk":0.2}},true)
	var slow = [0.0,0.0]
	for k in range(2):
		var one = load("res://scripts/yard.gd").new()
		root.add_child(one)
		one.set_process(false)
		one.setup("yard",State.new())
		one.weather = "day"
		one.rng.seed = 9
		if k==1:
			one.traits = calm
		var days = live_alone(one,300.0)
		slow[k] = days.walked
		if k==1:
			check(days.fastest<=0.70*1.35,"a slow resident is slow everywhere (%.2f)" % days.fastest)
		one.free()
	check(slow[1]<slow[0]*0.55,"and walks less in the same yard: %.0f m against %.0f" % [slow[1]/w.M,slow[0]/w.M])
	w.free()

# Deixa o morador viver, e conta o que o corpo fez.
func live_alone(w, seconds: float) -> Dictionary:
	var all = {"poses":{},"squares":0,"fastest":0.0,"nose":0.0,"late":0,"outside":false,"walked":0.0}
	var seen = {}
	var room = Rect2(w.at(0,w.DEEP),Vector2(w.WIDE,w.DEEP)*w.M)
	var late: int = w.mind.gave_up
	for i in range(int(seconds/0.05+0.5)):
		var was: Vector2 = w.place
		w.clock += 0.05
		w.live(0.05)
		w.model._process(0.05)
		var dog = w.model
		var gone = was.distance_to(w.place)
		all.walked += gone
		all.fastest = maxf(all.fastest,gone/0.05)
		all.outside = all.outside or not room.has_point(w.place)
		all.poses["walks" if w.mind.going>0.1 else "lies" if dog.fore>0.9 and dog.rear>0.9 else "sits" if dog.rear>0.9 else "stands"] = true
		seen[Vector2i(w.metres(w.place))] = true
		var nose: Vector3 = dog.muzzle.global_position
		for b in w.boxes:
			if nose.y<w.FLOOR+b.tall*0.5:
				all.nose = maxf(all.nose,bite(b,Vector2(nose.x,nose.z),0.0))
		all.nose = maxf(all.nose,(Vector2(nose.x,nose.z)-Vector2(nose.x,nose.z).clamp(room.position,room.end)).length())
	all.squares = seen.size()
	all.late = w.mind.gave_up-late
	return all

# O que vem de você: petisco, bola, um toque num objeto, sair e voltar. E nada disso é castigo.
func test_guest() -> void:
	var w = load("res://scripts/yard.gd").new()
	root.add_child(w)
	w.set_process(false)
	var s = State.new()
	s.choose_species("yard")
	s.nature = State.born_as("yard").duplicate()
	s.rename("")
	w.setup("yard",s)
	w.weather = "day"
	w.rng.seed = 3
	var notes = []
	w.noted.connect(func(e): notes.append(e))
	var told = []
	w.happened.connect(func(text): told.append(text))
	check(s.pet_name=="Pandora" and s.nature.values().all(func(v): return v==0.5) and s.life_phase()==1 and s.phase_name()=="Adulta","she starts neutral, and already grown")
	# Petisco: vai até lá, come e fica satisfeita.
	s.fullness = 60
	var wait_for = func(done: Callable, most: float) -> float:
		var time = 0.0
		while time<most and not done.call():
			live_alone(w,0.05)
			time += 0.05
		return time
	check(w.throw_item("food",w.at(4.4,5.0)) and w.item.kind=="food","you can give her a treat")
	var time = wait_for.call(func(): return w.item.is_empty(),30.0)
	check(s.fullness==72 and s.bond==1 and notes.any(func(e): return e.kind=="comida"),"she goes there and eats it (%.0f s)" % time)
	s.fullness = 100
	check(not w.throw_item("food",w.at(3.0,5.0)) and w.item.is_empty(),"full, she does not need more")
	s.fullness = 80
	# Bola: em todo canto do quintal, ou traz, ou cheira e deixa. Nunca fica presa.
	var brought = 0
	var left_there = 0
	var lost = 0
	for i in range(14):
		s.energy = 80
		told.clear()
		w.throw_item("ball",w.at([0.7,3.1,5.4,3.1,1.6,4.6,3.1][i%7],[1.2,3.0,7.0,9.5,5.2,3.2,11.2][i%7]))
		wait_for.call(func(): return told.any(func(t): return t.contains("trouxe") or t.contains("deixou") or t.contains("desistiu")),45.0)
		brought += int(told.any(func(t): return t.contains("trouxe")))
		left_there += int(told.any(func(t): return t.contains("deixou")))
		lost += int(told.any(func(t): return t.contains("desistiu")))
	check(brought>=7 and brought+left_there+lost==14 and lost<=1,"the ball comes back most of the time: %d brought, %d left, %d out of reach" % [brought,left_there,lost])
	check(s.habits.has("play") and s.now_feels("playful")>0.5,"and playing changes who she is")
	w.throw_item("ball",w.at(3.1,3.0))
	wait_for.call(func(): return w.item.get("held",false),30.0)
	if w.item.get("held",false):
		check(w.item.node.position.distance_to(w.model.muzzle.global_position)<0.25,"she carries it in her mouth")
	w.call_to(w.at(3.1,5.5))
	check(not w.item.get("held",false),"called, she lets go of it")
	live_alone(w,50.0)
	check(w.item.is_empty(),"a forgotten ball does not stay forever")
	# Tocar num objeto: o dedo acha a coisa certa, e ela vai ver.
	w.immerse()
	for i in range(40):
		w.update_camera(0.1)
	var found = 0
	for b in w.boxes:
		var top = Vector3(b.p.x,w.height(b.p)+b.tall*0.5,b.p.y)
		var hit = w.thing_at(top+Vector3(0.0,6.0,1.5),Vector3(0.0,-6.0,-1.5).normalized())
		found += int(not hit.is_empty() and hit.kind==b.kind)
	check(found==w.boxes.size(),"a finger finds each thing: %d of %d" % [found,w.boxes.size()])
	told.clear()
	var sofa = w.boxes.filter(func(b): return b.kind=="sofa")[0]
	check(w.mind.sent(w,"o sofá",sofa.p),"she can be sent to the sofa")
	time = wait_for.call(func(): return told.any(func(t): return t.contains("cheirando o sofá")),30.0)
	check(time<30.0,"and goes there to smell it (%.0f s)" % time)
	# Você saiu: ela está deitada num canto, sem perder nada.
	var was = [s.fullness,s.happiness,s.energy,s.bond]
	var tale = w.while_away(30.0)
	live_alone(w,1.0)
	check(tale.contains("descansou") and w.model.fore>0.9 and w.model.rear>0.9 and w.corners.any(func(c): return c.p.distance_to(w.place)<0.7),"after hours away, she is lying in one of her corners")
	check(was==[s.fullness,s.happiness,s.energy,s.bond] and w.while_away(0.4)=="","your absence takes nothing from her")
	# Um canto que se destaca vira história, uma vez só.
	s.likes.clear()
	var marks = []
	w.milestone.connect(func(text): marks.append(text))
	for i in range(9):
		w.mind.rested(w,"no cimento")
	check(s.favorite_corner()=="no cimento" and marks.size()==1,"a favourite corner is told once "+str(marks))
	w.mind.rested(w,"ao lado do sofá")
	check(s.favorite_corner()=="no cimento" and marks.size()==1,"and one nap elsewhere does not change it")
	# Com fome, pede; carinho demais, se deita.
	s.fullness = 31
	told.clear()
	for i in range(60):
		w.mind.recent.clear()
		w.mind.attend(w.mind.choose(w))
		if w.mind.todo.any(func(d): return d.get("feel","")=="food"):
			told.append("pediu")
			break
	check(told==["pediu"],"hungry, she comes and asks")
	w.mind.attend([{"stay":60.0}])
	live_alone(w,1.5)
	for i in range(4):
		w.caress()
	live_alone(w,3.5)
	check(w.model.fore>0.9 and w.model.rear>0.9,"petted a lot, she lies down instead of rolling like a dragon")
	# Chuva: só onde não há telhado.
	var open_from: float = w.rain_drops.position.z+w.rain_drops.emission_box_extents.z
	check(open_from<=w.at(0,w.METAL).y+0.01 and w.roof_rain.position.y-w.roof_rain.lifetime*w.roof_rain.initial_velocity_min>w.FLOOR+w.sheet_at(w.METAL)*w.M-0.2,"rain never falls under the roofs")
	w.weather = "rain"
	var stay: Vector3 = w.rain_drops.position
	w.update_sky(0.1)
	check(w.rain_drops.emitting and w.roof_rain.emitting and w.rain_drops.position==stay,"and it belongs to the place, not to her")
	w.free()
	# Fechou o jogo com ela dormindo: abre dormindo, e só acorda chamada.
	s.sleeping = true
	var twin = State.new()
	check(twin.restore(JSON.parse_string(JSON.stringify(s.snapshot()))) and twin.species=="yard" and twin.likes==s.likes and twin.habits.size()==s.habits.size() and twin.favorite_corner()=="no cimento","what she lived survives saving")
	var again = load("res://scripts/yard.gd").new()
	root.add_child(again)
	again.set_process(false)
	again.setup("yard",twin)
	check(again.mode=="sleep" and again.model.fore==1.0 and again.model.drowse==1.0 and again.night==1.0,"she was asleep, and still is")
	live_alone(again,30.0)
	check(again.mode=="sleep","nothing wakes her by itself")
	again.toggle_sleep()
	live_alone(again,8.0)
	check(again.mode!="sleep" and not twin.sleeping,"until you do")
	again.free()

# Da galeria ao livrinho: ela mora no jogo como os outros, sem ovo, par nem fase.
func test_doorstep() -> void:
	var c = Collection.new()
	check(c.load_save(ProjectSettings.globalize_path("res://tests/saves/0.27.0-casal.json")) and c.pets.yard.pet_name=="Pandora" and c.pets.yard.sex=="f" and c.pets.yard.bond==0 and c.pets.yard.origin.when>0,"an old save opens with her there, arriving today")
	c.pets.yard.age = 900.0
	check(c.welcome("yard",RandomNumberGenerator.new())==null and c.kin.yard.is_empty() and not c.can_lay("yard"),"no mate and no egg, ever")
	var forged = c.snapshot()
	forged.kin["yard"] = [forged.kin.moss[0]]
	check(c.restore(forged) and c.kin.yard.is_empty() and c.kin.moss.size()==1,"not even from a broken save")
	var app = load("res://main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	var missing = []
	for feeling in ["happy","happy2","excited","curious","ask","yawn","hum","grumble","snore","sniff"]:
		if app.sounds.stream("yard_"+feeling)==null:
			missing.append(feeling)
	check(missing.is_empty(),"she has a voice of her own "+str(missing))
	check(app.cards.size()==5 and app.cards.yard.name.text=="Pandora" and app.cards.yard.picture.texture!=null,"she has a card in the gallery")
	app.collection.pets.moss.fullness = 60
	app.enter("moss")
	while app.open_id=="":
		await process_frame
	check(app.tools.food.label.text=="Fruta","fruit for the creatures")
	app.show_gallery()
	app.enter("yard")
	while app.open_id=="":
		await process_frame
	var w = app.worlds.yard
	w.set_process(false)
	check(w.get_script()==load("res://scripts/yard.gd") and w.state==app.collection.pets.yard and app.name_edit.text=="Pandora","her card opens the yard, with her in it")
	check(app.collection.books.yard.size()==1 and app.collection.books.yard[0].kind=="chegou","the first day is written")
	check(app.tools.food.label.text=="Petisco" and app.tools.food.glyph.shape=="treat","a treat for the dog")
	# Todo lugar da tela responde a um toque, sem erro.
	for i in range(30):
		w.update_camera(0.1)
	for x in range(6):
		for y in range(10):
			app.tap(app.stage.size*Vector2((x+0.5)/6.0,(y+0.5)/10.0))
	check(app.open_id=="yard","any tap on the screen is safe")
	w.mind.attend([])
	for what in ["food","ball"]:
		app.use_tool(what)
		app.tap(w.camera.unproject_position(w.spot(3.1,0.0,3.0))*app.stage.size/Vector2(app.views.yard.size))
		check(w.item.get("kind","")==what,"the button throws: "+what)
	for i in range(3):
		app.use_tool("weather")
		w._process(0.1)
	app.use_tool("sleep")
	live_alone(w,60.0)
	app.refresh()
	check(app.tools.sleep.label.text=="Acordar","the sleep button works")
	app.use_tool("sleep")
	live_alone(w,240.0)
	w.state.enjoy("canto:no cimento",9)
	for tab in ["history","family","ways"]:
		app.show_diary(tab)
		var all = "\n".join(texts(app.diary))
		check(all.contains("Livrinho do quintal") and all.contains("Ficha") and not all.contains("Geração") and not all.contains("Ver filhote") and not all.contains("dolescente"),"her book opens at "+tab)
		if tab=="family":
			check(all.contains("Um azul e um castanho") and all.contains("Fêmea, adulta") and not all.contains("Nasceu mais"),"her page says what is known, and nothing else")
		if tab=="ways":
			check(all.contains("O canto preferido é no cimento") and all.contains("Adulta, aqui há"),"and how life has shaped her")
		app.close_diary()
	app.watch(true)
	for i in range(80):
		w._process(0.1)
	app.watch(false)
	var bond: int = w.state.bond
	app.show_gallery()
	var saved = Collection.new()
	check(saved.load_save() and saved.pets.yard.bond==bond and saved.pets.yard.favorite_corner()=="no cimento" and not saved.books.yard.is_empty(),"leaving saves her life")
	app.queue_free()
	await process_frame

# O ponto mais baixo da pele, com os ossos onde estão agora.
func skin_floor(dog, arrays: Array, names: Array) -> float:
	var pose = []
	for i in range(names.size()):
		pose.append(dog.bones.get_bone_pose(i)*dog.bones.get_bone_rest(i).affine_inverse())
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var low = 9.0
	for i in range(0,verts.size(),3):
		var at = Vector3.ZERO
		for k in range(4):
			var w: float = arrays[Mesh.ARRAY_WEIGHTS][i*4+k]
			if w>0.0:
				at += pose[arrays[Mesh.ARRAY_BONES][i*4+k]]*verts[i]*w
		low = minf(low,at.y)
	return low

func dog_moves(arrays: Array, names: Array) -> void:
	var dog = load("res://scripts/pandora.gd").new()
	root.add_child(dog)
	dog.build()
	var spot = func(n: String) -> Vector3: return dog.global_transform*dog.creature.transform*dog.bones.get_bone_pose(names.find(n)).origin
	var paws = ["padL","toeL","padR","toeR"]
	var flat: float = spot.call("toeL").y
	# Parada: respira, e as patas não saem do lugar.
	var start = {}
	for n in paws:
		start[n] = spot.call(n)
	var ribs = [9.0,0.0]
	var drift = 0.0
	var ears = 0.0
	var tilted = 0.0
	for i in range(700):
		dog._process(0.033)
		var wide = dog.bones.get_bone_pose(names.find("chest")).basis.get_scale().x
		ribs = [minf(ribs[0],wide),maxf(ribs[1],wide)]
		ears = maxf(ears,absf(dog.joint.earL.rotation.y+dog.joint.earR.rotation.y))
		tilted = maxf(tilted,absf(dog.head.rotation.z))
		for n in paws:
			drift = maxf(drift,start[n].distance_to(spot.call(n)))
	check(ribs[1]-ribs[0]>0.015,"her ribs move as she breathes")
	check(drift<0.01,"breathing does not move her paws (%.3f)" % drift)
	check(ears>0.25,"each ear listens on its own (%.2f)" % ears)
	check(tilted>0.15 and dog.tilt_goal==0.0,"now and then she tilts her head by herself (%.2f)" % tilted)
	# Andando e trotando: a pata que está no chão não patina, e cada uma tem a sua vez.
	var size: float = dog.global_transform.basis.get_scale().x
	for way in [["walks",1.2],["trots",2.8]]:
		var slip = 0.0
		var least = 4
		var hover = 0.0
		var turns = {}
		var was = {}
		var up = {}
		for i in range(260):
			dog.gait = 1.0
			dog.position.z += way[1]*size*0.02
			dog._process(0.02)
			if i<110:
				continue
			var down = 0
			for n in paws:
				var at: Vector3 = spot.call(n)
				var on = at.y<0.075*size
				down += int(on)
				if on and up.get(n,0)>1 and was.has(n):
					slip = maxf(slip,Vector2(at.x-was[n].x,at.z-was[n].z).length())
				var limb = dog.limbs.filter(func(l): return l.toe==n)[0]
				if fposmod(dog.step+lerpf(limb.walk,limb.trot,dog.trot),1.0)<lerpf(0.64,0.48,dog.trot):
					hover = maxf(hover,absf(at.y-flat))
				if on and up.get(n,0)==0:
					turns[n] = snappedf(dog.step,0.05)
				up[n] = up.get(n,0)+1 if on else 0
				was[n] = at
			least = mini(least,down)
		check(hover<0.012,"the foot that carries her is on the floor when she %s (%.3f)" % [way[0],hover])
		check(slip<0.012,"she %s without sliding (%.4f a frame)" % [way[0],slip])
		check(turns.size()==4 and (least>=2 if way[0]=="walks" else true),"she %s on her own four feet: %s" % [way[0],turns])
		if way[0]=="walks":
			check(turns.values().max()-turns.values().min()>0.6,"walking, one foot lands at a time")
		else:
			check(absf(wrapf(turns.padL-turns.toeR,-0.5,0.5))<0.11 and absf(wrapf(turns.padL-turns.padR,-0.5,0.5))>0.35,"trotting, opposite feet land together")
	dog.gait = 0.0
	for i in range(60):
		dog._process(0.033)
	check(dog.limbs.all(func(l): return l.off.length()<0.02) and dog.stroll==0.0,"she stops with her four feet under her")
	# Girando no lugar, as patas pisam e ficam, em vez de rodar com o corpo.
	var twirl = [0.0,0]
	var old = {}
	for i in range(240):
		dog.gait = 1.0
		dog.rotation.y += 2.0*0.02
		dog._process(0.02)
		for limb in dog.limbs:
			var t = fposmod(dog.step+limb.walk,1.0)
			var at: Vector3 = spot.call(limb.toe)
			if i>80 and t>0.06 and t<0.58 and old.has(limb.toe):
				twirl[0] += Vector2(at.x-old[limb.toe].x,at.z-old[limb.toe].z).length()
				twirl[1] += 1
			old[limb.toe] = at
	check(twirl[0]/twirl[1]<0.005,"turning around, she steps instead of spinning on her paws (%.4f)" % [twirl[0]/twirl[1]])
	dog.gait = 0.0
	for i in range(60):
		dog._process(0.033)
	# Fareja: o focinho desce até perto do chão e volta.
	var nose_up: float = dog.muzzle.global_position.y
	dog.nose_goal = 1.0
	for i in range(60):
		dog._process(0.033)
	var nose_down: float = dog.muzzle.global_position.y
	check(nose_down>0.05*size and nose_down<0.26*size and nose_down<nose_up*0.3,"sniffing, her nose gets close to the floor (%.2f)" % nose_down)
	dog.nose_goal = 0.0
	for i in range(60):
		dog._process(0.033)
	# Senta, deita e levanta, sem afundar.
	var chest = names.find("armL")
	var rump = names.find("thighL")
	var height = func(i: int) -> float: return (dog.bones.get_bone_pose(i)).origin.y
	var tall = [height.call(chest),height.call(rump)]
	for pose in ["sit","lie",""]:
		dog.rest_as = pose
		var deep = 0.0
		for i in range(90):
			dog._process(0.033)
			if i%9==0:
				deep = minf(deep,skin_floor(dog,arrays,names))
		var now = [height.call(chest),height.call(rump)]
		check(deep>-0.05,"%s: she does not sink into the floor (%.3f)" % [pose if pose!="" else "stand",deep])
		match pose:
			"sit": check(now[1]<tall[1]*0.45 and now[0]>tall[0]*0.9,"sitting, only her rump goes down")
			"lie": check(now[1]<tall[1]*0.45 and now[0]<tall[0]*0.5,"lying, all of her goes down")
			"": check(absf(now[0]-tall[0])<0.02 and absf(now[1]-tall[1])<0.02,"she stands up again")
	# Chamada a andar enquanto está sentada, ela levanta.
	dog.rest_as = "lie"
	for i in range(80):
		dog._process(0.033)
	dog.gait = 1.0
	for i in range(80):
		dog._process(0.033)
	check(dog.rear<0.01 and dog.fore<0.01,"she gets up to walk")
	dog.free()
