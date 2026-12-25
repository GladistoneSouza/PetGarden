extends RefCounted
# Convivência: o que os moradores fazem uns com os outros, e o laço que nasce disso.
# O laço (state.ties) é entre eles e não depende do afeto por você. Só cresce, e só
# com coisas vividas juntos: brincar, olhar, fazer companhia e dormir lado a lado.
#
# Usa o mesmo motor de world.gd: quem está na vez decide, e on_behalf mexe no outro.

const Invention = preload("res://scripts/invention.gd")
# A partir de quanto cada laço ganha outro nome.
const LEVELS = [0.25,0.50,0.75]
const FIRST = 0.16
const KIN = 0.35
# Laço mínimo para dormirem juntos fora de casa.
const TRUST = 0.18
const KICKS = 8
const TAG_TIME = 24.0
# Cantinhos possíveis em cada mundo: o objeto ao lado de onde deitam. Os "made" só
# valem depois que a família fez alguma coisa crescer ali, e são os preferidos.
const NOOKS = {
	"sporebed":["ao lado dos cogumelos que a família plantou",true],"drumcap":["na sombra de um cogumelão",false],
	"spring":["na beira da fonte termal",false],"warmstone":["junto da pedra morna",false],"statue":["aos pés de uma estátua",false],
	"sprout":["entre as flores que a família plantou",true],"log":["junto do tronco dos cogumelos",true],"leafpile":["do lado do monte de folhas",false],"stump":["ao pé do toco",false],
	"iceblock":["ao lado da escultura que a família fez",true],"chime":["perto dos cristais que cantam",false]}
# O que os dois podem ter feito no jardim enquanto você estava fora.
const DEEDS = {"sporebed":"fizeram nascer um cogumelo","sprout":"cuidaram de uma plantinha","log":"fizeram nascer um cogumelo no tronco","veggie":"cuidaram da horta","arch":"fizeram a trepadeira subir","dune":"desenterraram um tesouro","iceblock":"esculpiram mais um pedaço do gelo"}

var world: Node3D
# O pega-pega em andamento: quem pega, quem foge, quanto falta e quantas trocas.
var tag: Dictionary = {}
var spots: Array = []
var spots_for: String = ""

func setup(owner_world: Node3D) -> void:
	world = owner_world

# ---------------------------------------------------------------- laço

static func tie(a: RefCounted, b: RefCounted) -> float:
	return float(a.ties.get(b.soul,0.0))

static func level(much: float) -> int:
	return LEVELS.filter(func(l): return much>=l).size()

static func title(a: RefCounted, b: RefCounted) -> String:
	var end = "as" if a.sex=="f" and b.sex=="f" else "os"
	return ["ainda se conhecendo","amig"+end,"grandes amig"+end,"inseparáveis"][level(tie(a,b))]

static func bind(a: RefCounted, b: RefCounted, much: float) -> void:
	a.ties[b.soul] = maxf(tie(a,b),much)
	b.ties[a.soul] = maxf(tie(b,a),much)

func state_of(i: int) -> RefCounted:
	return world.of(i,&"state")

func name_of(i: int) -> String:
	return state_of(i).pet_name

func closer(i: int, j: int, amount: float, why: String = "") -> void:
	var a = state_of(i)
	var b = state_of(j)
	var before = tie(a,b)
	bind(a,b,before+amount*(1.0-before))
	if why!="":
		a.live_through(why,"social",0.004)
		b.live_through(why,"social",0.004)
	if level(tie(a,b))>level(before):
		world.on_behalf(i,func(): world.feel("heart",2.6))
		world.on_behalf(j,func(): world.feel("heart",2.6))
		milestone("laço",a,b,"agora são "+title(a,b)+"!")
		world.tell_changed()

# Um marco dos dois: fica mais tempo na tela, e para sempre no livrinho.
func milestone(kind: String, a: RefCounted, b: RefCounted, what: String) -> void:
	world.teller = a
	world.milestone.emit(a.pet_name+" e "+b.pet_name+" "+what)
	world.note(kind,"e {com} "+what,"",b,a)

# De quem ele se lembra ao achar uma coisa bonita: quanto mais amigos, mais provável.
func someone_to_please() -> int:
	var friend = pick(func(_i): return true,40.0)
	return friend if friend>=0 and world.rng.randf()<0.6*tie(world.state,state_of(friend)) else -1

func gave(soul: String) -> void:
	for i in range(world.bodies.size()):
		if state_of(i).soul==soul and i!=world.now:
			closer(world.now,i,0.03)
			world.state.live_through("deu um presente","social",0.006)
			state_of(i).live_through("ganhou um presente","social",0.006)
			if world.of(i,&"mode")!="sleep":
				world.on_behalf(i,func(): world.feel("heart",2.6))

# Quem chegou depois já tem um começo de laço; filhote nasce ligado aos pais.
func introduce() -> void:
	var all = world.family()
	for i in range(all.size()):
		for j in range(i):
			bind(all[i],all[j],KIN if all[i].parents.size()==2 or all[j].parents.size()==2 else FIRST)

# ---------------------------------------------------------------- vontades

# Livre para um convite: sem nada na boca, sem ideia no meio, acordado e fora de casa.
func at_leisure(i: int) -> bool:
	return world.of(i,&"mode") in ["idle","walk"] and not world.of(i,&"indoors") and not world.of(i,&"homeward") and not world.of(i,&"carrying") and not world.of(i,&"treasure") and not world.of(i,&"meal") and not world.of(i,&"cargo") and world.of(i,&"item").is_empty() and world.of(i,&"inventing").is_empty() and not world.of(i,&"plan").has("nook")

func pick(test: Callable, reach: float = 12.0) -> int:
	var best = -1
	var score = -INF
	for i in range(world.bodies.size()):
		if i==world.now or not test.call(i):
			continue
		var far: float = world.place.distance_to(world.of(i,&"place"))
		var s = tie(world.state,state_of(i))*2.0-far
		if far<reach and s>score:
			score = s
			best = i
	return best

func awake(i: int) -> bool:
	return not world.of(i,&"indoors") and world.of(i,&"mode") in ["idle","walk","perform","chase","fetch"]

func wishes(pull: Dictionary) -> void:
	var s = world.state
	var social = 0.4+1.2*s.now_feels("social")
	var dry = 0.0 if world.swimming else 1.0
	# Filhote vive atrás dos mais velhos.
	var small = 1.7 if s.life_phase()==0 else 1.0
	var seen = pick(awake)
	if seen>=0:
		pull["watch"] = 1.1*(0.4+1.2*s.now_feels("curious"))*small*dry
	var idle = pick(func(i): return at_leisure(i) or world.of(i,&"mode")=="sleep" and not world.of(i,&"indoors"))
	if idle>=0:
		pull["company"] = 1.2*social*(0.6+tie(s,state_of(idle)))*small*dry
	# Com saudade de quem está longe: vai até algo barulhento chamar.
	var gone = pick(func(i): return awake(i) and world.place.distance_to(world.of(i,&"place"))>4.5,40.0)
	if gone>=0 and world.mind.fresh("call"):
		pull["call"] = 1.5*social*(0.5+tie(s,state_of(gone)))*small
	var mate = pick(at_leisure) if tag.is_empty() and s.energy>=25 else -1
	if mate>=0 and state_of(mate).energy>=25:
		pull["tag"] = 1.3*(0.4+1.2*s.now_feels("playful"))*(0.6+tie(s,state_of(mate)))

func start(what: String) -> bool:
	match what:
		"watch":
			var j = pick(awake)
			if j<0:
				return false
			approach(j,"watch",1.35)
			world.say(world.state.pet_name+" foi ver o que "+name_of(j)+" está fazendo.")
		"company":
			var j = pick(func(i): return at_leisure(i) or world.of(i,&"mode")=="sleep" and not world.of(i,&"indoors"))
			if j<0:
				return false
			approach(j,"company",0.12)
			world.say(world.state.pet_name+" foi ficar perto de "+name_of(j)+".")
		"call":
			var j = pick(awake,40.0)
			var bells = world.senses.callers()
			if j<0 or bells.is_empty():
				return false
			var o: Dictionary = world.pantry.nearest(bells)
			if not world.visit(o):
				return false
			world.mind.remember("call",{})
			world.say(world.state.pet_name+" foi chamar "+name_of(j)+".")
		"tag":
			var j = pick(at_leisure)
			if j<0 or not tag.is_empty():
				return false
			start_tag(j)
	return true

# Outro morador parado bem em cima deste ponto.
func sitting_on(p: Vector2) -> bool:
	for i in range(world.bodies.size()):
		if i!=world.now and not world.of(i,&"mode") in ["walk","visit","tag","flee","share","fetch"] and p.distance_to(world.of(i,&"place"))<room_for(i)*0.95:
			return true
	return false

func room_for(j: int) -> float:
	return world.traits.body*(world.model.stature()+world.of(j,&"model").stature())*0.95

func approach(j: int, why: String, gap: float, tries: int = 0) -> void:
	var there: Vector2 = world.of(j,&"place")
	var from = (world.place-there).normalized() if world.place.distance_to(there)>0.05 else Vector2.RIGHT
	world.go_and(there+from*(room_for(j)+gap),{"pal":j,"why":why,"gap":gap,"tries":tries})

func face(j: int) -> void:
	var to: Vector2 = world.of(j,&"place")-world.place
	world.heading = atan2(to.x,to.y)

func look_at_pal(j: int, seconds: float) -> void:
	world.pal = j
	world.pal_left = seconds

# Chegou perto do outro. Se ele já saiu dali, tenta de novo, e depois deixa para lá.
func arrived(plan: Dictionary) -> void:
	var j: int = plan.pal
	var me: int = world.now
	if plan.why=="call":
		world.senses.came(plan)
		return
	if j>=world.bodies.size() or world.of(j,&"indoors") or world.place.distance_to(world.of(j,&"place"))>room_for(j)+plan.gap+1.1:
		if j<world.bodies.size() and plan.tries<3 and not world.of(j,&"indoors"):
			approach(j,plan.why,plan.gap,plan.tries+1)
		return
	face(j)
	look_at_pal(j,5.0)
	var who = name_of(j)
	var mode: String = world.of(j,&"mode")
	if plan.why=="meal":
		world.pantry.share(j)
		return
	if plan.why=="watch":
		world.wait = 4.0
		# Gosto também se pega olhando: quem admira alguém passa a achar graça no que ele faz.
		var his: String = world.of(j,&"mind").last_choice
		if world.Behavior.TEMPER[world.id].has(his) or his in ["watch","company","tag"]:
			world.state.impress(his,0.35)
		var game = Invention.imitate(world.rng,world.state,state_of(j)) if world.rng.randf()<0.45 else {}
		if mode=="perform":
			# Ver o outro brincar dá vontade de brincar daquilo.
			world.state.enjoy(world.of(j,&"subject").key,2)
			world.state.live_through("aprendeu olhando","curious",0.004)
			world.feel("star")
			world.say(world.state.pet_name+" gostou da brincadeira de "+who+".")
		elif world.game_kinds().has(game.get("at","")):
			world.state.live_through("aprendeu olhando","curious",0.004)
			world.start_game(game)
			if not world.inventing.is_empty():
				world.inventing["from"] = j
			world.say(world.state.pet_name+" vai imitar "+who+": "+Invention.title(game)+".")
		else:
			world.feel("curious")
			world.model.do_trick("look",2.0)
			world.say(world.state.pet_name+" está de olho em "+who+".")
		closer(me,j,0.006,"ficou de olho no outro")
		return
	world.wait = 6.0
	world.feel("heart",2.4)
	world.model.do_trick("sit",5.0)
	if mode=="sleep":
		world.say(world.state.pet_name+" está de guarda enquanto "+who+" dorme.")
	else:
		world.say(world.state.pet_name+" sentou pertinho de "+who+".")
		world.on_behalf(j,func():
			if world.mode=="idle" or world.mode=="walk" and at_leisure(j):
				world.mode = "idle"
				world.route = []
				world.plan = {}
				world.wait = maxf(world.wait,5.0)
				look_at_pal(me,5.0)
				world.feel("heart",2.4))
	world.state.impress("company",0.5)
	state_of(j).impress("company",0.3)
	closer(me,j,0.010,"fez companhia")

# ---------------------------------------------------------------- pega-pega

func start_tag(j: int) -> void:
	var me: int = world.now
	tag = {"it":me,"run":j,"left":TAG_TIME,"swaps":0}
	world.say(world.state.pet_name+" chamou "+name_of(j)+" para um pega-pega!")
	world.feel("star")
	chase_now(head_start())
	world.on_behalf(j,func():
		world.feel("bang")
		run_away())

func chase_now(pause: float) -> void:
	world.go(world.of(tag.run,&"place"),"tag")
	world.pal = tag.run
	world.pal_left = pause

# Quem foge sai na frente. O dragão precisa de tempo para levantar voo.
func head_start() -> float:
	return 2.8 if world.id=="ember" else 1.7

# Foge para o lugar livre mais longe de quem pega, sem se encurralar na beira.
func run_away() -> void:
	var from: Vector2 = world.of(tag.it,&"place")
	var best: Vector2 = world.place
	var score = -INF
	for i in range(10):
		var p: Vector2 = world.place+Vector2.from_angle(i*TAU/10.0+world.rng.randf()*0.5)*world.rng.randf_range(2.0,3.4)
		if not world.inside(p,0.80) or world.nav.blocked(p):
			continue
		var s = p.distance_to(from)+(p-world.place).normalized().dot((world.place-from).normalized())*1.5-p.length()*0.12
		# Em linha reta é melhor; dando a volta, só se não houver outro jeito.
		if world.id!="ember" and not world.nav.clear_line(world.place,p):
			s -= 3.0
		if s>score:
			score = s
			best = p
	if score==-INF:
		best = world.nav.free_spot(world.place*0.6)
	world.go(best,"flee")
	world.pal = tag.it

func caught() -> void:
	var it: int = tag.it
	var run: int = tag.run
	tag.swaps += 1
	world.sound.emit("kick",1.2)
	world.model.do_trick("hop",0.9)
	world.say(world.state.pet_name+" pegou "+name_of(run)+"! Agora é a vez do outro.")
	tag.it = run
	tag.run = it
	world.on_behalf(run,func(): chase_now(head_start()))
	run_away()

func end_tag(fun: bool) -> void:
	var two = [tag.it,tag.run]
	tag = {}
	for k in range(2):
		world.on_behalf(two[k],func():
			if not world.mode in ["tag","flee"]:
				return
			world.mode = "idle"
			world.wait = 2.6
			if world.nav.blocked(world.place):
				world.go(world.nav.free_spot(world.place))
			if fun:
				look_at_pal(two[1-k],2.6)
				world.state.happiness = mini(100,world.state.happiness+3)
				world.state.impress("tag",0.6)
				world.state.energy = maxi(20,world.state.energy-3)
				world.model.do_trick("dance" if k==0 else "hop",2.0)
				world.feel("star" if k==0 else "heart"))
	if fun:
		closer(two[0],two[1],0.016,"brincou de pega-pega")
		world.say(name_of(two[0])+" e "+name_of(two[1])+" se divertiram no pega-pega!",state_of(two[0]))
		world.note("junto","brincou de pega-pega com {com}","pega-pega",state_of(two[1]),state_of(two[0]))
		world.tell_changed()

# ---------------------------------------------------------------- em dupla
# Quem imitou gostou: os dois fazem a brincadeira juntos, cada um do seu jeito. Se um
# aprendeu com um passo trocado, eles saem diferentes, e é essa a graça.

func start_duet(j: int, game: Dictionary) -> void:
	var me: int = world.now
	if j>=world.bodies.size() or not at_leisure(j) or world.swimming or world.of(j,&"place").distance_to(world.place)>9.0:
		return
	var his = game
	for g in state_of(j).games:
		if Invention.title(g)==game.get("parent",""):
			his = g
	var spot: Vector2 = world.place
	var from: Vector2 = (world.of(j,&"place")-spot).normalized()
	world.inventing = {"game":game,"step":0,"spot":spot,"since":world.clock,"fresh":false,"duet":j}
	world.wait = 0.5
	world.on_behalf(j,func():
		world.go(spot+from*(room_for(me)+0.45))
		world.inventing = {"game":his,"step":0,"spot":world.target,"since":world.clock,"fresh":false,"duet":me}
		world.feel("star"))
	world.say(name_of(j)+" viu "+world.state.pet_name+" imitando e foi brincar junto!",state_of(j))

# Espera o outro chegar e parar; então os dois começam no mesmo instante.
func in_step() -> bool:
	var j: int = world.inventing.duet
	var his: Dictionary = world.of(j,&"inventing") if j<world.bodies.size() else {}
	if his.get("duet",-1)!=world.now:
		if world.inventing.step==0:
			world.inventing = {}
			world.wait = 0.5
			return false
		return true
	if world.inventing.step>0 or his.step>0:
		return true
	face(j)
	if world.of(j,&"mode")!="idle":
		world.wait = 0.3
		return false
	var me: int = world.now
	world.on_behalf(j,func():
		face(me)
		world.wait = 0.0)
	return true

func duet_done(j: int) -> void:
	var me: int = world.now
	if world.of(j,&"inventing").get("duet",-1)==me:
		# O outro ainda está terminando.
		return
	look_at_pal(j,3.0)
	for i in [me,j]:
		state_of(i).impress("game",0.6)
	closer(me,j,0.020,"brincou em dupla")
	world.say(world.state.pet_name+" e "+name_of(j)+" brincaram juntos do que inventaram!")
	world.note("junto","e {com} brincaram juntos do que inventaram","duo",state_of(j))

# ---------------------------------------------------------------- bola

# A bola caiu: quem estiver livre por perto também corre.
func share_ball(p: Vector2) -> void:
	var owner: int = world.now
	var others = []
	for i in range(world.bodies.size()):
		if i!=owner and at_leisure(i) and state_of(i).energy>=10 and world.of(i,&"place").distance_to(p)<10.0:
			others.append(name_of(i))
			world.on_behalf(i,func():
				world.go(p,"share")
				world.pal = owner
				world.pal_left = 0.3+0.3*world.rng.randf()
				world.feel("bang"))
	if not others.is_empty():
		world.say(world.state.pet_name+" e "+" e ".join(others)+" correram atrás da bola!")

func sharers(owner: int) -> Array:
	return range(world.bodies.size()).filter(func(i): return i!=owner and world.of(i,&"mode")=="share" and world.of(i,&"pal")==owner)

func ball_of(owner: int) -> Dictionary:
	if owner<0 or owner>=world.bodies.size():
		return {}
	var it: Dictionary = world.of(owner,&"item")
	return it if it.get("kind","")=="ball" else {}

# Um passe: a bola vai na direção do outro, com força para chegar até ele.
func pass_to(it: Dictionary, j: int) -> void:
	var ball = Vector2(it.node.position.x,it.node.position.z)
	var to: Vector2 = world.of(j,&"place")-ball
	var dir = to.normalized() if to.length()>0.3 else Vector2.from_angle(world.rng.randf()*TAU)
	for turn in [0.0,0.5,-0.5,1.0,-1.0,1.6,-1.6]:
		if world.clear_way(ball,dir.rotated(turn))>0.6:
			dir = dir.rotated(turn)
			break
	var push = clampf(0.6+to.length()*0.5,1.3,2.3)
	it.v = Vector3(dir.x*push,2.6,dir.y*push)

# Quem não é o dono da bola alcançou ela primeiro.
func kick_shared() -> void:
	var owner: int = world.pal
	var it = ball_of(owner)
	it.kicks += 1
	it.erase("roll")
	world.sound.emit("kick",1.1)
	world.model.react("play")
	if it.kicks>=KICKS:
		world.on_behalf(owner,func(): world.finish_ball())
		return
	pass_to(it,owner)
	world.pal_left = 1.1
	if world.rng.randf()<0.5:
		world.say(world.state.pet_name+" passou a bola para "+name_of(owner)+"!")

func ball_done(owner: int) -> void:
	var friends = sharers(owner)
	for i in friends:
		world.on_behalf(i,func():
			world.mode = "idle"
			world.wait = 2.2
			world.state.interact("play")
			world.model.do_trick("hop",1.4)
			look_at_pal(owner,2.4)
			world.feel("star"))
		closer(owner,i,0.020,"jogou bola em dupla")

# ---------------------------------------------------------------- o cantinho

# Três lugares de dormir em volta de um objeto: dois lado a lado e um na frente.
func beds_by(o: Dictionary, k: int) -> Array:
	var body: float = world.traits.body
	var ahead = Vector2.from_angle(k*TAU/16.0)
	var side = ahead.orthogonal()
	var gap = body*2.15
	var c: Vector2 = o.p+ahead*(o.r+body+0.18)
	return [c+side*gap*0.5,c-side*gap*0.5,c+ahead*gap*1.28]

func comfy(beds: Array) -> bool:
	for p in beds:
		if not world.inside(p,0.86) or world.nav.blocked(p) or world.height(p)<world.water_level()+0.08 or world.relief(p,0.35)>0.34 or absf(world.height(p)-world.height(beds[0]))>0.30:
			return false
		if world.nest and p.distance_to(world.nest.at)<world.nest.R+world.traits.body+0.4:
			return false
	return world.id=="ember" or world.nav.walkable(world.home.porch(),beds[0])

func nook_name() -> String:
	var key: String = world.elder.nook.get_slice("|",0)
	for o in world.playthings.list:
		if o.key==key:
			return NOOKS[o.kind][0]
	return ""

# Onde fica o cantinho deles, em lugares prontos para deitar. Vazio se ainda não há.
func nook() -> Array:
	var where: String = world.elder.nook
	if where==spots_for and where!="":
		return spots
	spots = []
	spots_for = where
	for o in world.playthings.list:
		if o.key==where.get_slice("|",0) and NOOKS.has(o.kind):
			var beds = beds_by(o,int(where.get_slice("|",1)))
			if comfy(beds):
				spots = beds
	return spots

func find_nook() -> bool:
	var options = []
	for o in world.playthings.list:
		if not NOOKS.has(o.kind) or NOOKS[o.kind][1] and o.stage<1:
			continue
		for k in range(16):
			var beds = beds_by(o,k)
			if comfy(beds):
				options.append([o.key+"|"+str(k),(4.0 if NOOKS[o.kind][1] else 0.0)-world.relief(beds[0],0.4)*4.0-absf(world.height(beds[0])-world.height(beds[1]))*4.0+world.rng.randf()*2.0])
	if options.is_empty():
		return false
	options.sort_custom(func(a,b): return a[1]>b[1])
	world.elder.nook = options[0][0]
	return not nook().is_empty()

# Deu sono: em vez de ir para casa, dorme com quem confia, no cantinho dos dois.
func nap_together() -> bool:
	if world.bodies.size()<2 or world.weather=="rain":
		return false
	var me: int = world.now
	var there = pick(func(i): return world.of(i,&"outdoors") and tie(world.state,state_of(i))>=TRUST,40.0)
	if there>=0 and not nook().is_empty():
		go_nap(me)
		world.say(world.state.pet_name+" vai dormir ao lado de "+name_of(there)+".")
		return true
	var mate = pick(func(i): return at_leisure(i) and state_of(i).energy<=78 and tie(world.state,state_of(i))>=TRUST)
	if mate<0:
		return false
	var fresh = nook().is_empty()
	if fresh and not find_nook():
		return false
	go_nap(me)
	world.on_behalf(mate,func(): go_nap(mate))
	if fresh:
		milestone("marco",world.state,state_of(mate),"descobriram um cantinho para dormir, "+nook_name()+".")
		world.tell_changed()
	else:
		world.say(world.state.pet_name+" chamou "+name_of(mate)+" para dormir no cantinho deles.")
	return true

func go_nap(i: int) -> void:
	world.go_and(nook()[mini(i,2)],{"nook":true,"emote":"sleepy"})

func lie_down(i: int) -> void:
	var beds = nook()
	if beds.is_empty() or not world.state.sleeping and not world.state.interact("sleep"):
		return
	world.mode = "sleep"
	world.napping = true
	world.outdoors = true
	world.nap_left = 30.0
	# De cabeça para fora, um pouco virados um para o outro.
	var out: Vector2 = beds[2]-(beds[0]+beds[1])*0.5
	world.heading = atan2(out.x,out.y)+[0.45,-0.45,PI*0.85][mini(i,2)]
	for j in range(world.bodies.size()):
		if j!=i and world.of(j,&"outdoors") and world.of(j,&"mode")=="sleep":
			closer(i,j,0.020,"dormiu juntinho")
			world.say(name_of(j)+" e "+name_of(i)+" dormiram juntinhos.",state_of(j))
			world.note("junto","e {com} dormiram juntinhos","soneca",state_of(i),state_of(j))
			break
	world.tell_changed()

# ---------------------------------------------------------------- o tempo passando

func step(delta: float) -> void:
	var n: int = world.bodies.size()
	if n<2:
		return
	if not tag.is_empty():
		tag.left -= delta
		if world.of(tag.it,&"mode")!="tag" or world.of(tag.run,&"mode")!="flee":
			end_tag(false)
		elif tag.left<=0.0:
			end_tag(true)
	# Só de viver perto o laço já cresce, bem devagar.
	for i in range(n):
		for j in range(i):
			if world.of(i,&"place").distance_to(world.of(j,&"place"))<2.6 and not world.of(i,&"indoors"):
				var a = state_of(i)
				var b = state_of(j)
				var t = tie(a,b)
				if level(t+0.0003*delta)==level(t):
					bind(a,b,minf(1.0,t+0.0003*delta*(1.0-t)))

# Você ficou horas fora. Uma coisa aconteceu de verdade: fica guardada e está à vista
# quando a cena abre. Devolve a frase, ou nada.
func while_away(hours: float) -> String:
	var n: int = world.bodies.size()
	if hours<2.0 or range(n).any(func(i): return world.of(i,&"mode") in ["sleep","bed"]) or world.weather=="rain":
		return ""
	if world.home.treasures()<world.Keepsakes.ROOM and world.rng.randf()<(0.35 if n>1 else 0.5):
		return brought_home()
	if n<2:
		return ""
	for i in range(n):
		for j in range(i):
			var t = tie(state_of(i),state_of(j))
			bind(state_of(i),state_of(j),t+minf(hours,12.0)*0.004*(1.0-t))
	var a = name_of(0)
	var b = name_of(1)
	var start_of = "Enquanto você estava fora, "+a+" e "+b+" "
	var known = not nook().is_empty()
	var chores = world.playthings.list.filter(func(o): return DEEDS.has(o.kind) and world.playthings.accepts(o) and o.stage<world.playthings.KINDS[o.kind].steps)
	if known and not chores.is_empty() and world.rng.randf()<0.5:
		var o = chores[world.rng.randi()%chores.size()]
		o.stage += 1
		world.elder.grown[o.key] = o.stage
		gather(o)
		frame(world.place-o.p)
		closer(0,1,0.01,"cuidou do jardim em dupla")
		world.teller = state_of(0)
		world.note("junto","e {com} "+DEEDS[o.kind],o.kind,state_of(1),state_of(0))
		return start_of+DEEDS[o.kind]+"."
	if not known and not find_nook():
		return ""
	for i in range(n):
		world.on_behalf(i,func():
			put(nook()[mini(i,2)])
			lie_down(i)
			world.nap_left = 50.0
			world.model.sleeping = true
			world.model.tuck = 1.0)
	frame(nook()[2]-(nook()[0]+nook()[1])*0.5)
	world.teller = state_of(0)
	world.note("junto" if known else "marco","e {com} "+("voltaram para o cantinho deles, " if known else "descobriram um cantinho para dormir, ")+nook_name(),"soneca",state_of(1),state_of(0))
	return start_of+("voltaram para o cantinho deles, " if known else "descobriram um cantinho para dormir, ")+nook_name()+"."

# Alguém achou uma lembrança enquanto você estava fora: está em casa, ao lado dela.
func brought_home() -> String:
	var i: int = world.rng.randi()%world.bodies.size()
	var text = [""]
	world.on_behalf(i,func():
		var from = world.playthings.list.filter(func(o): return o.kind in world.playthings.LOOT)
		var friend = someone_to_please()
		var one = world.Keepsakes.find(world.rng,world.id,world.home.kept(),world.state,from[world.rng.randi()%from.size()].kind if not from.is_empty() else "",state_of(friend) if friend>=0 else null)
		world.home.keep_treasure(one)
		put(world.traits.bed)
		world.indoors = true
		world.wait = 9.0
		world.heading = atan2(world.home.plan.dir.x,world.home.plan.dir.y)
		world.model.do_trick("sit",6.0)
		world.feel("star",3.0)
		if friend>=0:
			gave(one.to)
		world.teller = world.state
		world.note("casa","achou "+world.Keepsakes.title(world.id,one.kind)+(" para {com}" if friend>=0 else "")+" e guardou em casa",one.kind,state_of(friend) if friend>=0 else null)
		text[0] = "Enquanto você estava fora, "+world.state.pet_name+" achou "+world.Keepsakes.title(world.id,one.kind)+(" para "+one.to_name if friend>=0 else "")+" e guardou em casa.")
	# Se você cuida de outro, ele está na porta, olhando para dentro.
	if i!=world.chosen:
		world.on_behalf(world.chosen,func():
			put(world.nav.free_spot(world.home.porch()+world.home.plan.dir*0.5))
			world.wait = 6.0
			world.heading = atan2(-world.home.plan.dir.x,-world.home.plan.dir.y))
	frame(world.home.plan.dir)
	return text[0]

# A cena abre com a câmera de frente para eles, pelo lado mais livre.
func frame(front: Vector2) -> void:
	world.pitch = 0.50
	world.distance = 7.4
	var best = -1.0
	var from = atan2(front.x,front.y)
	for turn in [0.35,-0.35,0.0,0.8,-0.8,1.3,-1.3,2.0,-2.0]:
		var clear: float = world.view_clear(from+turn,world.pitch,false)
		if clear>best+0.2:
			best = clear
			world.yaw = from+turn
	world.touched = 0.0

func put(p: Vector2) -> void:
	world.drop_item()
	world.mode = "idle"
	world.plan = {}
	world.route = []
	world.inventing = {}
	world.indoors = false
	world.soaring = false
	world.soar = 0.0
	world.flying = 0.0
	world.place = p
	world.height_now = world.surface(p)
	world.model.position = Vector3(p.x,world.height_now,p.y)
	if world.now==world.chosen:
		world.focus = world.model.position+Vector3(0,0.4,0)

# Os dois ao lado do que acabaram de fazer, olhando para aquilo.
func gather(o: Dictionary) -> void:
	for i in range(mini(2,world.bodies.size())):
		world.on_behalf(i,func():
			var best: Vector2 = world.place
			var score = INF
			for k in range(16):
				var p: Vector2 = o.p+Vector2.from_angle(k*TAU/16.0)*(o.r+world.traits.front)
				var cost = world.relief(p,0.3)+(9.0 if world.nav.blocked(p) or world.height(p)<world.water_level()+0.05 and world.id!="spore" else 0.0)
				if i==1:
					cost += maxf(0.0,world.traits.body*2.2-p.distance_to(world.of(0,&"place")))*9.0
				if cost<score:
					score = cost
					best = p
			put(world.nav.free_spot(best))
			world.heading = atan2(o.p.x-world.place.x,o.p.y-world.place.y)
			world.wait = 6.0
			world.model.do_trick("sit",4.0)
			world.feel("heart",3.0))
