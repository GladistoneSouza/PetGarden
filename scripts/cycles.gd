extends RefCounted
# O ciclo do mundo: cavar, achar uma semente, levar na boca, plantar, buscar o cuidado que
# ela pede, ver crescer, envelhecer e virar outra semente. É um mecanismo só; cada mundo
# troca a semente, o cuidado e a forma (flor, coral, escultura de gelo ou cristal).
#
# Ninguém precisa de você para isso, e ficar fora não mata nada: ausente, o jardim só anda
# para a frente. O que está plantado é da família e fica em elder.garden.

const Keepsakes = preload("res://scripts/keepsakes.gd")
# Quantos pés cabem no mundo, e quantas sementes soltas esperam por alguém.
const ROOM = 5
const LOOSE = 2
# Etapas: -1 semente solta, 0 plantada, 1 brotando, 2 crescendo, 3 pronta, 4 velha.
const READY = 3
const OLD = 4
# Segundos em cada etapa: com cuidado, sem cuidado, pronta e velha.
const CARED = 110.0
const ALONE = 480.0
const PRIME = 1300.0
const FADE = 260.0
# A cria sai igual ao pé de onde veio, na maioria das vezes; uma forma é rara.
const SAME = 0.6
const RARE = 0.06
const KINDS = {
	"moss": {"forms":["um girassol","uma tulipa","uma campânula","uma macieirinha","uma flor-da-lua"],"seed":"uma semente","dig":"está cavando a terra...","found":"desenterrou uma semente!","plant":"plantou uma semente.","fetch":"foi buscar água para","take":"encheu a boca de água.","give":"regou","ready":"abriu","end":"secou e deixou uma semente","born":"plantou","care":"regou por último"},
	"spore": {"forms":["um coral-leque","um coral-galho","uma anêmona","um coral-tubo","um coral-pérola"],"seed":"um pedacinho de coral","dig":"está mexendo na areia do fundo...","found":"achou um pedacinho de coral vivo!","plant":"prendeu o coral no fundo.","fetch":"foi buscar uma bolha de ar para","take":"pegou uma bolha de ar na concha.","give":"soltou a bolha em","ready":"cresceu","end":"ficou branquinho e soltou um pedaço novo","born":"plantou","care":"cuidou por último"},
	"frost": {"forms":["um coelhinho de gelo","uma estrela de gelo","um peixinho de gelo","um passarinho de gelo","uma raposinha de gelo"],"seed":"um floco que não derrete","dig":"está cavando a neve...","found":"desenterrou um floco que não derrete!","plant":"começou uma escultura.","fetch":"foi buscar neve fofa para","take":"pegou neve fofa na boca.","give":"esculpiu mais um pouco de","ready":"ficou pronto","end":"derreteu e deixou um floco","born":"começou","care":"esculpiu por último"},
	"ember": {"forms":["uma flor de obsidiana","um cristal de fogo","uma rosa de lava","uma coroa de pedra","um coração de vulcão"],"seed":"uma semente de lava","dig":"está cavando a cinza...","found":"desenterrou uma semente de lava!","plant":"enterrou a semente de lava.","fetch":"foi buscar uma brasa para","take":"pegou uma brasa na boca.","give":"aqueceu","ready":"terminou de crescer","end":"esfriou, rachou e soltou uma semente","born":"plantou","care":"aqueceu por último"},
}
# De onde vem o cuidado. Na floresta é a beira da água, achada no próprio relevo.
const SOURCE = {"moss":[],"spore":["clam"],"frost":["drift"],"ember":["torch","warmstone"]}

var world: Node3D
# Um por pé ou semente: {"e": o que é salvo, "node", "stage" que está na tela, "pop"}.
var plots: Array = []
var shore: Array = []

func setup(owner_world: Node3D) -> void:
	world = owner_world

# Depois do cenário pronto: acha a água e mostra o que a família já tinha.
func finish() -> void:
	if world.id=="moss":
		for x in range(-20,21):
			for y in range(-20,21):
				var p = Vector2(x,y)*0.5
				var h: float = world.height(p)-world.water_level()
				if world.inside(p,0.85) and h>-0.06 and h<0.10 and world.nav.free_spot(p).distance_to(p)<0.3:
					shore.append(p)
	for e in garden():
		show(e)
	# Uma família que nunca plantou começa com uma semente à vista.
	if int(world.elder.grown.get("jardim",0))==0:
		world.elder.grown["jardim"] = 1
		var p = spot()
		if p!=null and garden().is_empty():
			add(entry(p,-1,draw_form(-1),1))

func garden() -> Array:
	return world.elder.garden

func text() -> Dictionary:
	return KINDS[world.id]

func named(e: Dictionary) -> String:
	return text().forms[e.form]

# "um coral" vira "o coral"; "uma tulipa", "a tulipa".
func the(e: Dictionary) -> String:
	var name_of: String = named(e)
	return ("a "+name_of.substr(4)) if name_of.begins_with("uma ") else ("o "+name_of.substr(3))

func at(e: Dictionary) -> Vector2:
	return Vector2(e.x,e.z)

func planted() -> Array:
	return garden().filter(func(e): return e.stage>=0)

func loose() -> Array:
	return garden().filter(func(e): return e.stage<0)

func thirsty(e: Dictionary) -> bool:
	return e.stage>=0 and e.stage<READY and not e.cared and e.age>12.0

# Alguém da casa já está cuidando disso.
func claimed(e: Dictionary) -> bool:
	return range(world.bodies.size()).any(func(i): return i!=world.now and is_same(world.of(i,&"cargo").get("to"),e))

func entry(p: Vector2, stage: int, form: int, gen: int) -> Dictionary:
	return {"x":p.x,"z":p.y,"stage":stage,"age":0.0,"cared":false,"form":form,"gen":gen,"cares":0,"by":"","name":"","last":""}

func draw_form(parent: int) -> int:
	if world.rng.randf()<RARE:
		return 4
	return parent if parent>=0 and world.rng.randf()<SAME else world.rng.randi()%4

# O save pode vir de qualquer lugar: só entra o que faz sentido.
static func safe(value: Variant) -> Array:
	var clean = []
	if value is Array:
		for e in value:
			if clean.size()>=ROOM+LOOSE:
				break
			if not e is Dictionary or not ["x","z","stage","age","form"].all(func(k): return e.get(k) is float or e.get(k) is int):
				continue
			if absf(e.x)>12.0 or absf(e.z)>12.0:
				continue
			var words = {}
			for k in ["by","name","last"]:
				words[k] = e[k].left(32) if e.get(k) is String else ""
			clean.append({"x":float(e.x),"z":float(e.z),"stage":clampi(int(e.stage),-1,OLD),"age":clampf(float(e.age),0.0,100000.0),"cared":e.get("cared",false)==true,"form":clampi(int(e.form),0,4),"gen":maxi(1,Keepsakes.whole(e.get("gen"),9999)),"cares":Keepsakes.whole(e.get("cares"),99),"by":words.by,"name":words.name,"last":words.last})
	return clean

# ---------------------------------------------------------------- lugar

func fits(p: Vector2) -> bool:
	if not world.inside(p,0.80) or world.steepness(p)>0.55:
		return false
	# No vale, a escultura é sólida: fica na beira da trilha, nunca no meio.
	for tour in world.TOURS[world.id] if world.id in ["frost","ember"] else []:
		if world.along(p,tour)<0.65:
			return false
	var h: float = world.height(p)-world.water_level()
	if world.id=="spore":
		if h>-0.30 or h<-1.10:
			return false
	elif h<0.08 or world.slick(p):
		return false
	if p.distance_to(world.home.plan.p)<world.home.plan.r+1.0 or p.distance_to(world.home.porch())<1.3 or p.distance_to(world.traits.bed)<1.6:
		return false
	for o in world.playthings.list:
		if p.distance_to(o.p)<o.r+(1.35 if world.id in ["ember","frost"] else 0.85):
			return false
	for o in world.blocks_near(p):
		if p.distance_to(o.p)<o.r+0.45:
			return false
	for e in garden():
		if p.distance_to(at(e))<1.25:
			return false
	return world.nav.free_spot(p).distance_to(p)<0.35

# Um canto livre, de preferência perto de quem procura. Pode não haver: devolve null.
func spot(near: Vector2 = Vector2.ZERO, reach: float = 6.0) -> Variant:
	for i in range(140):
		var p = near+Vector2.from_angle(world.rng.randf()*TAU)*world.rng.randf_range(1.2,reach+i*0.05)
		if fits(p):
			return p
	return null

func source() -> Variant:
	var best = null
	for p in shore:
		if best==null or world.place.distance_to(p)<world.place.distance_to(best):
			best = p
	for o in world.playthings.list:
		if o.kind in SOURCE[world.id] and not world.taken(o):
			var p: Vector2 = o.p+(world.place-o.p).normalized()*(o.r+0.05)
			if best==null or world.place.distance_to(p)<world.place.distance_to(best):
				best = p
	return best

# ---------------------------------------------------------------- vontade

# O que o mundo oferece agora: quem precisa de cuidado, semente à vista ou terra livre.
func idea() -> Dictionary:
	var best = {}
	for e in garden():
		if claimed(e) or not (thirsty(e) or e.stage<0 and planted().size()<ROOM):
			continue
		var far: float = world.place.distance_to(at(e))+(4.0 if e.stage<0 else 0.0)
		if best.is_empty() or far<best.far:
			best = {"far":far,"to":e,"phase":"pick" if e.stage<0 else "take"}
	if not best.is_empty():
		return best
	if planted().size()<ROOM and loose().is_empty() and not range(world.bodies.size()).any(func(i): return i!=world.now and world.of(i,&"cargo").get("phase","") in ["dig","dug","plant"]):
		return {"phase":"dig"}
	return {}

func pull() -> float:
	var what = idea()
	return 0.0 if what.is_empty() else {"take":3.6,"pick":2.6,"dig":1.5}[what.phase]

func begin() -> bool:
	var what = idea()
	if what.is_empty():
		return false
	var p = null
	match what.phase:
		"take":
			p = source()
		"pick":
			p = at(what.to)
		"dig":
			p = spot(world.place,4.5)
	if p==null:
		return false
	world.cargo = {"phase":what.phase,"p":p,"tries":0}
	if what.has("to"):
		world.cargo["to"] = what.to
	if what.phase=="take":
		world.say(world.state.pet_name+" "+text().fetch+" "+the(what.to)+".")
	carry_on()
	return true

# Larga tudo. A semente que estava na boca fica no chão, para alguém achar.
func let_go() -> void:
	var c: Dictionary = world.cargo
	world.cargo = {}
	world.model.digging = false
	world.hold(null)
	if c.get("phase","")=="plant" and loose().size()<LOOSE:
		add(entry(world.place,-1,c.form,c.gen))

# O próximo passo de quem está no meio de uma tarefa. Se você chamar ou alguém convidar
# para brincar, ele para e depois volta daqui.
func carry_on() -> void:
	var c: Dictionary = world.cargo
	c.tries += 1
	if c.phase=="dug":
		world.model.digging = false
		if world.rng.randf()<0.2:
			world.cargo = {}
			world.feel("curious")
			world.say(world.state.pet_name+" cavou, cavou... e não tinha nada ali.")
			world.wait = 1.6
			return
		take_seed(draw_form(-1),1)
		world.say(world.state.pet_name+" "+text().found)
		return
	var lost: bool = c.has("to") and not garden().any(func(e): return is_same(e,c.to))
	if lost or c.tries>8 or c.phase=="give" and not c.to.stage in range(0,READY):
		let_go()
		world.wait = 0.5
		return
	world.go(beside(c.p))
	world.plan = {"cycle":true}

# De que lado ficar: o mais perto que esteja livre e sem ninguém em cima.
func beside(p: Vector2) -> Vector2:
	var best = p
	var least = INF
	var base = (world.place-p).angle()
	for i in range(12):
		var q = p+Vector2.from_angle(base+i*TAU/12.0)*world.traits.front*0.85
		var cost: float = world.place.distance_to(q)+world.nav.free_spot(q).distance_to(q)*12.0+absf(world.height(q)-world.height(p))*4.0
		if world.bodies.size()>1 and world.company.sitting_on(q):
			cost += 15.0
		if cost<least:
			least = cost
			best = q
	return best

func take_seed(form: int, gen: int) -> void:
	var p = spot(world.place,5.0)
	if p==null:
		world.cargo = {}
		return
	world.cargo = {"phase":"plant","p":p,"tries":0,"form":form,"gen":gen}
	world.hold(build(-1,form))
	world.feel("star")
	world.sound.emit("sparkle",1.1)
	world.wait = 1.6

func arrived() -> void:
	var c: Dictionary = world.cargo
	if c.is_empty():
		return
	var me = world.state
	if world.place.distance_to(c.p)>world.traits.front+0.9:
		world.wait = 0.4
		return
	world.heading = atan2(c.p.x-world.place.x,c.p.y-world.place.y)
	world.wait = 2.0
	match c.phase:
		"dig":
			c.phase = "dug"
			world.model.digging = true
			world.wait = 2.4
			world.sound.emit("dig",1.0)
			world.say(me.pet_name+" "+text().dig)
		"pick":
			var e: Dictionary = c.to
			remove(e)
			take_seed(e.form,e.gen)
			world.say(me.pet_name+" achou "+text().seed+" no chão.")
		"plant":
			world.cargo = {}
			world.hold(null)
			if planted().size()>=ROOM or not fits(c.p):
				if loose().size()<LOOSE:
					add(entry(c.p,-1,c.form,c.gen))
				return
			var e = entry(c.p,0,c.form,c.gen)
			e.by = me.soul
			e.name = me.pet_name
			add(e)
			world.model.do_trick("sniff",1.4)
			world.sound.emit("dig",1.2)
			world.feel("heart")
			world.tell("plantar",text().plant,named(e))
			me.live_through("plantou alguma coisa","curious",0.004)
			world.tell_changed()
		"take":
			c.phase = "give"
			c.p = at(c.to)
			c.tries = 0
			world.hold(care())
			world.model.do_trick("sniff",1.2)
			world.sound.emit({"moss":"splash","spore":"bubbles","frost":"dig","ember":"fire"}[world.id],1.1)
			world.say(me.pet_name+" "+text().take)
			world.wait = 1.5
		"give":
			world.cargo = {}
			world.hold(null)
			tend(c.to)

func tend(e: Dictionary) -> void:
	var me = world.state
	e.cared = true
	e.cares = mini(99,e.cares+1)
	e.last = me.pet_name
	world.sound.emit({"moss":"splash","spore":"bubbles","frost":"freeze","ember":"fire"}[world.id],0.9)
	if world.id=="spore":
		world.diving = 1.8
	else:
		world.model.do_trick("sniff",1.4)
	world.feel("heart")
	world.tell("plantar",join(text().give+" "+the(e))+".",named(e))
	me.live_through("cuidou do que cresce","social",0.003)
	for i in range(world.bodies.size()):
		if i!=world.now and world.company.state_of(i).soul==e.by:
			world.company.closer(world.now,i,0.006,"cuidou do que o outro plantou")
	world.tell_changed()

# ---------------------------------------------------------------- o tempo

func step(delta: float) -> void:
	for plot in plots.duplicate():
		var e: Dictionary = plot.e
		if e.stage>=0:
			e.age += delta
			if world.weather=="rain" and world.id=="moss" and e.stage<READY:
				e.cared = true
			if e.stage<READY and e.age>=(CARED if e.cared else ALONE):
				grow(e)
			elif e.stage==READY and e.age>=PRIME:
				e.stage = OLD
				e.age = 0.0
				# Antes de acabar, já solta uma cria, se couber.
				if loose().size()<LOOSE and world.rng.randf()<0.4:
					scatter(e)
				world.tell_changed()
			elif e.stage==OLD and e.age>=FADE:
				var last = loose().is_empty() or loose().size()<LOOSE and world.rng.randf()<0.5
				remove(e)
				if last:
					add(entry(at(e),-1,draw_form(e.form),e.gen+1))
				world.elder.grown["jardim"] = mini(10,int(world.elder.grown.get("jardim",0))+1)
				world.say(upper(the(e))+" "+text().end+".",null)
				world.tell_changed()
		if plot.stage!=e.stage:
			dress(plot)
		plot.pop = minf(1.0,plot.pop+delta*1.1)
		var k: float = plot.pop
		plot.node.scale = Vector3.ONE*plot.size*maxf(0.02,k*(1.0+0.35*sin(k*PI)))
		if e.stage==OLD:
			# Envelhece à vista: a flor pende, o gelo derrete.
			var fade = clampf(e.age/FADE,0.0,1.0)
			plot.node.scale *= Vector3(1.0+0.10*fade,1.0-0.55*fade,1.0+0.10*fade)
			plot.node.rotation.z = 0.35*fade if world.id!="frost" else 0.0
		elif world.id in ["moss","spore"] and e.stage>0:
			plot.node.rotation.z = sin(world.clock*1.3+e.x)*0.05

static func join(words: String) -> String:
	return words.replace(" de a "," da ").replace(" de o "," do ").replace(" em a "," na ").replace(" em o "," no ")

static func upper(words: String) -> String:
	return words.left(1).to_upper()+words.substr(1)

func grow(e: Dictionary) -> void:
	e.stage += 1
	e.age = 0.0
	e.cared = false
	if e.stage==READY:
		world.sound.emit("grow",1.0)
		world.say(upper(text().ready)+" "+named(e)+"!",null)
	world.tell_changed()

func scatter(e: Dictionary) -> void:
	var p = spot(at(e),2.6)
	if p!=null:
		add(entry(p,-1,draw_form(e.form),e.gen+1))

# Fora do jogo o jardim cresce sozinho e nada morre: o que já estava pronto volta em um
# ponto qualquer da vida, para não envelhecer tudo no mesmo minuto.
func away(hours: float) -> String:
	var fresh = {}
	for plot in plots:
		var e: Dictionary = plot.e
		if e.stage<0 or e.stage==OLD:
			continue
		var left = hours*3600.0+e.age
		while e.stage<READY and left>=(CARED if e.cared else ALONE):
			left -= CARED if e.cared else ALONE
			e.stage += 1
			e.cared = false
			if e.stage==READY:
				fresh = e
		e.age = left if e.stage<READY else clampf(left,0.0,PRIME*world.rng.randf_range(0.1,0.8))
	if fresh.is_empty():
		return ""
	var who = Keepsakes.called(fresh.by,fresh.name,world.family()) if fresh.by!="" else ""
	return "Enquanto você estava fora, "+text().ready+" "+named(fresh)+(" que "+who+" "+text().born if who!="" else "")+"."

func story(e: Dictionary) -> String:
	if e.stage<0:
		return upper(text().seed)+", esperando alguém plantar."
	var words = upper(named(e)) if e.stage>=READY else "Ainda está crescendo: vai ser "+named(e)
	if e.by!="":
		words += ", que "+Keepsakes.called(e.by,e.name,world.family())+" "+text().born
	words += "."
	if e.last!="":
		words += " "+e.last+" "+text().care+"."
	if e.gen>1:
		words += " %dª geração." % e.gen
	return words

func hit(screen: Vector2) -> Dictionary:
	for plot in plots:
		var p: Vector3 = plot.node.position+Vector3(0,0.2,0)
		var mid = world.camera.unproject_position(p)
		if not world.camera.is_position_behind(p) and screen.distance_to(mid)<mid.distance_to(world.camera.unproject_position(p+world.camera.global_transform.basis.x*0.36)):
			return plot.e
	return {}

# ---------------------------------------------------------------- na tela

func add(e: Dictionary) -> void:
	garden().append(e)
	show(e)

func show(e: Dictionary) -> void:
	var node = MeshInstance3D.new()
	world.add_child(node)
	node.position = world.on_ground(at(e))
	node.rotation.y = fposmod(e.x*7.3+e.z*3.1,1.2)-0.6
	node.material_override = world.model.painted()
	world.clear_view(node)
	var plot = {"e":e,"node":node,"stage":-9,"pop":0.0,"size":1.0}
	plots.append(plot)
	dress(plot)

func remove(e: Dictionary) -> void:
	for plot in plots.duplicate():
		if is_same(plot.e,e):
			plot.node.queue_free()
			plots.erase(plot)
	for i in range(garden().size()):
		if is_same(garden()[i],e):
			garden().remove_at(i)
			return

func dress(plot: Dictionary) -> void:
	var e: Dictionary = plot.e
	plot.stage = e.stage
	plot.pop = 0.35 if e.stage>0 else 0.0
	plot.size = 1.7 if e.stage<0 else 0.85 if e.stage==2 and world.id!="frost" else 1.35
	plot.node.mesh = mesh(world.id,e.stage,e.form)
	glow(plot.node.material_override,e.stage,e.form)

# Brilho próprio: a forma rara sempre, a lava enquanto está quente.
func glow(mat: StandardMaterial3D, stage: int, form: int) -> void:
	var lava: bool = world.id=="ember" and stage!=OLD
	mat.emission_enabled = lava or form==4 and stage==READY
	mat.emission = {"moss":Color("#8fb4ff"),"spore":Color("#ffc4e6"),"frost":Color("#9fdcff"),"ember":Color("#ff6a20")}[world.id]
	mat.emission_energy_multiplier = (0.75 if form==4 else 0.42) if stage>=READY else 0.55

# A escultura de gelo desvia quem passa; o resto cede. É um empurrão, não uma parede: o
# caminho não a conhece, então quem ficaria preso ou quer parar ali atravessa.
func push(p: Vector2, body: float) -> Vector2:
	if world.id=="frost" and world.stuck<0.25:
		for plot in plots:
			if plot.e.stage>=1 and world.target.distance_to(at(plot.e))>0.6+body:
				var gap = p-at(plot.e)
				var least = 0.24+body*0.8
				if gap.length()<least and gap.length()>0.001:
					p = at(plot.e)+gap.normalized()*least
	return p

func build(stage: int, form: int) -> MeshInstance3D:
	var item = MeshInstance3D.new()
	item.mesh = mesh(world.id,stage,form)
	item.material_override = world.model.painted()
	world.clear_view(item)
	glow(item.material_override,stage,form)
	item.scale = Vector3.ONE*1.5
	return item

# O que leva na boca: gota, bolha, bolinha de neve ou brasa.
func care() -> MeshInstance3D:
	var item = build(-1,0)
	var col: Color = {"moss":Color("#62b8f0"),"spore":Color("#d8f6ff"),"frost":Color("#ffffff"),"ember":Color("#ff7a26")}[world.id]
	item.mesh = Keepsakes.fuse([Keepsakes.ball(Vector3(0.13,0.15 if world.id=="moss" else 0.13,0.13),Vector3(0,0.03,0),Vector3.ZERO,col),Keepsakes.ball(Vector3.ONE*0.04,Vector3(0.03,0.075,0.045),Vector3.ZERO,Color.WHITE)])
	if world.id in ["moss","spore"]:
		item.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		item.material_override.albedo_color.a = 0.75
	return item

static var meshes: Dictionary = {}

static func mesh(id: String, stage: int, form: int) -> ArrayMesh:
	var key = "%s %d %d" % [id,mini(stage,OLD),form if stage>=2 else 0]
	if not meshes.has(key):
		meshes[key] = Keepsakes.fuse(shape(id,stage,form))
	return meshes[key]

const GROUND = {"moss":Color("#7a5636"),"spore":Color("#e9d3a2"),"frost":Color("#f4fbff"),"ember":Color("#3a2c30")}

static func shape(id: String, stage: int, form: int) -> Array:
	var ball = Keepsakes.ball
	var tube = Keepsakes.tube
	var up = Vector3.ZERO
	if stage<0:
		match id:
			"moss": return [ball.call(Vector3(0.08,0.11,0.07),Vector3(0,0.05,0),Vector3(0,0,0.4),Color("#b9783c")),tube.call(0.012,0.004,0.06,Vector3(0.0,0.12,0),Vector3(0,0,-0.4),Color("#6fae4e"))]
			"spore": return [tube.call(0.022,0.016,0.11,Vector3(0,0.05,0),Vector3(0,0,0.2),Color("#ff7fa6")),tube.call(0.016,0.012,0.07,Vector3(0.03,0.09,0),Vector3(0,0,-0.8),Color("#ff9dbb"))]
			"frost": return star(0.09,Color("#a8e4ff"),0.06)
			_: return [ball.call(Vector3(0.11,0.09,0.10),Vector3(0,0.045,0),Vector3(0.3,0,0.2),Color("#5a2a22")),ball.call(Vector3(0.05,0.03,0.10),Vector3(0,0.08,0),up,Color("#ffb347"))]
	if id=="frost":
		return ice(stage,form)
	var ground: Color = GROUND[id]
	var parts = [ball.call(Vector3(0.34,0.10,0.34),Vector3(0,0.01,0),up,ground),ball.call(Vector3(0.12,0.07,0.10),Vector3(0.13,0.03,0.08),up,ground.lightened(0.10)),ball.call(Vector3(0.10,0.06,0.12),Vector3(-0.13,0.03,-0.05),up,ground.darkened(0.10))]
	if stage==0:
		return parts
	if stage==1:
		var young: Color = {"moss":Color("#79c04f"),"spore":Color("#ff9dbb"),"ember":Color("#ff8a3a")}[id]
		if id=="moss":
			parts.append_array([tube.call(0.014,0.010,0.14,Vector3(0,0.11,0),up,young.darkened(0.15)),ball.call(Vector3(0.12,0.03,0.06),Vector3(0.05,0.19,0),Vector3(0,0,0.5),young),ball.call(Vector3(0.12,0.03,0.06),Vector3(-0.05,0.19,0),Vector3(0,0,-0.5),young)])
		else:
			for a in [0.0,2.1,4.2]:
				parts.append(tube.call(0.035,0.012,0.16,Vector3(sin(a)*0.05,0.11,cos(a)*0.05),Vector3(cos(a)*0.35,0,-sin(a)*0.35),young,6))
		return parts
	parts.append_array(call_form(id,form))
	if stage==OLD:
		for part in parts:
			part[2] = {"moss":part[2].lerp(Color("#9a7848"),0.65),"spore":part[2].lerp(Color("#f6f0ea"),0.80),"ember":part[2].lerp(Color("#4a4248"),0.75)}[id]
	return parts

static func petals(count: int, far: float, size: Vector3, at_y: float, tilt: float, col: Color) -> Array:
	var list = []
	for i in range(count):
		var a = i*TAU/count
		# Primeiro inclina a pétala para fora, depois a vira para o seu lado.
		var turn = (Basis(Vector3.UP,a)*Basis(Vector3.RIGHT,tilt)).get_euler()
		list.append(Keepsakes.ball(size,Vector3(sin(a)*far,at_y,cos(a)*far),turn,col))
	return list

static func call_form(id: String, form: int) -> Array:
	var ball = Keepsakes.ball
	var tube = Keepsakes.tube
	var up = Vector3.ZERO
	var green = Color("#4f9a3e")
	var parts = []
	match id+str(form):
		"moss0":
			parts = [tube.call(0.026,0.020,0.62,Vector3(0,0.33,0),up,green),ball.call(Vector3(0.20,0.03,0.11),Vector3(0.10,0.26,0),Vector3(0,0,0.5),green.lightened(0.1)),ball.call(Vector3(0.20,0.03,0.11),Vector3(-0.10,0.36,0),Vector3(0,0,-0.5),green.lightened(0.1)),ball.call(Vector3(0.18,0.18,0.07),Vector3(0,0.68,0.04),up,Color("#6b4226"))]
			for i in range(12):
				var a = i*TAU/12.0
				parts.append(ball.call(Vector3(0.075,0.15,0.03),Vector3(sin(a)*0.14,0.68+cos(a)*0.14,0.03),Vector3(0,0,-a),Color("#ffc928") if i%2==0 else Color("#ffb01f")))
		"moss1":
			parts = [tube.call(0.022,0.018,0.38,Vector3(0,0.21,0),up,green),ball.call(Vector3(0.07,0.34,0.04),Vector3(0.08,0.18,0),Vector3(0,0,-0.4),green.lightened(0.1)),ball.call(Vector3(0.07,0.30,0.04),Vector3(-0.08,0.16,0),Vector3(0,0,0.4),green.lightened(0.1))]
			parts.append_array(petals(5,0.055,Vector3(0.12,0.22,0.06),0.48,0.10,Color("#ff5f7e")))
			parts.append(ball.call(Vector3(0.12,0.16,0.12),Vector3(0,0.46,0),up,Color("#ff8b9d")))
		"moss2":
			parts = [tube.call(0.024,0.014,0.50,Vector3(0,0.27,0),up,green)]
			for d in [[0.09,0.42,0.02],[-0.09,0.34,0.03],[0.02,0.52,0.05],[0.05,0.26,0.08]]:
				parts.append(tube.call(0.075,0.022,0.12,Vector3(d[0],d[1],d[2]),Vector3(0.15,0,d[0]*2.0),Color("#7c86f2")))
				parts.append(ball.call(Vector3.ONE*0.035,Vector3(d[0],d[1]-0.07,d[2]),up,Color("#fff0b0")))
		"moss3":
			parts = [tube.call(0.055,0.035,0.42,Vector3(0,0.22,0),up,Color("#7d5535"))]
			for d in [[0,0.56,0,0.46],[0.17,0.47,0.05,0.30],[-0.17,0.48,0.02,0.30],[0.02,0.47,0.18,0.28]]:
				parts.append(ball.call(Vector3(d[3],d[3]*0.8,d[3]),Vector3(d[0],d[1],d[2]),up,Color("#5fae45").lightened(d[1]-0.47)))
			for d in [[0.16,0.42,0.18],[-0.14,0.50,0.16],[0.04,0.60,0.22],[-0.26,0.42,0.06]]:
				parts.append(ball.call(Vector3.ONE*0.08,Vector3(d[0],d[1],d[2]),up,Color("#ee4038")))
		"moss4":
			parts = [tube.call(0.022,0.016,0.44,Vector3(0,0.24,0),up,Color("#4a8a78"))]
			parts.append_array(petals(7,0.13,Vector3(0.10,0.03,0.22),0.47,-0.45,Color("#eef4ff")))
			parts.append_array(petals(5,0.07,Vector3(0.08,0.03,0.15),0.52,-0.85,Color("#b9cdff")))
			parts.append(ball.call(Vector3.ONE*0.08,Vector3(0,0.52,0),up,Color("#fff3a8")))
		"spore0":
			for i in range(7):
				var a = (i-3)*0.32
				parts.append(tube.call(0.022,0.012,0.44,Vector3(sin(a)*0.21,cos(a)*0.24,0),Vector3(0,0,-a),Color("#c25be0"),6))
			for i in range(5):
				var a = (i-2)*0.36
				parts.append(tube.call(0.012,0.012,0.16,Vector3(sin(a)*0.32,cos(a)*0.34,0),Vector3(0,0,PI/2.0-a),Color("#d98af0"),6))
		"spore1":
			parts = [tube.call(0.055,0.04,0.26,Vector3(0,0.14,0),up,Color("#ff7a59"))]
			for d in [[0.6,0.2],[-0.6,1.4],[0.5,2.7],[-0.5,3.6],[0.15,5.0]]:
				var turn = (Basis(Vector3.UP,d[1])*Basis(Vector3.RIGHT,0.6)).get_euler()
				var out = Basis.from_euler(turn)*Vector3.UP
				parts.append(tube.call(0.034,0.022,0.26,Vector3(0,0.24,0)+out*0.11,turn,Color("#ff8d6b"),6))
				parts.append(ball.call(Vector3.ONE*0.065,Vector3(0,0.24,0)+out*0.25,up,Color("#ffe0c8")))
		"spore2":
			parts = [tube.call(0.11,0.13,0.18,Vector3(0,0.11,0),up,Color("#f2a541"))]
			for i in range(12):
				var a = i*TAU/12.0
				var far = 0.10 if i%2==0 else 0.05
				var turn = (Basis(Vector3.UP,a)*Basis(Vector3.RIGHT,0.55 if i%2==0 else 0.2)).get_euler()
				parts.append(tube.call(0.024,0.014,0.22,Vector3(sin(a)*far*1.4,0.29,cos(a)*far*1.4),turn,Color("#ffd98a"),6))
		"spore3":
			for d in [[0,0,0.42],[0.11,0.03,0.30],[-0.10,0.05,0.34],[0.02,0.12,0.24],[-0.03,-0.11,0.28]]:
				parts.append(tube.call(0.050,0.062,d[2],Vector3(d[0],d[2]*0.5,d[1]),Vector3(d[1],0,-d[0]),Color("#3fb8c4")))
				parts.append(ball.call(Vector3(0.09,0.02,0.09),Vector3(d[0]*(1.0+d[2]),d[2],d[1]*(1.0+d[2])),up,Color("#1d5f78")))
		"spore4":
			parts = [ball.call(Vector3(0.40,0.12,0.32),Vector3(0,0.10,0),Vector3(-0.1,0,0),Color("#f7b8d8")),ball.call(Vector3(0.40,0.36,0.08),Vector3(0,0.28,-0.12),Vector3(-0.3,0,0),Color("#ffd6ea")),ball.call(Vector3.ONE*0.17,Vector3(0,0.22,0.03),up,Color("#fffaf2"))]
		"ember0":
			parts = [tube.call(0.03,0.02,0.30,Vector3(0,0.17,0),up,Color("#2c2430"))]
			parts.append_array(petals(6,0.11,Vector3(0.10,0.04,0.22),0.36,-0.55,Color("#3b2f45")))
			parts.append_array(petals(5,0.05,Vector3(0.08,0.04,0.14),0.40,-0.95,Color("#5b4468")))
			parts.append(ball.call(Vector3.ONE*0.10,Vector3(0,0.41,0),up,Color("#ff9a3c")))
		"ember1":
			for d in [[0,0,0.52,0.0],[0.12,0.02,0.34,0.35],[-0.11,0.05,0.38,-0.32],[0.02,-0.11,0.28,0.1]]:
				parts.append(tube.call(0.065,0.055,d[2]*0.75,Vector3(d[0],d[2]*0.38,d[1]),Vector3(0,0,-d[3]),Color("#ff5b2e"),6))
				parts.append(tube.call(0.055,0.0,d[2]*0.25,Vector3(d[0],d[2]*0.38,d[1])+Vector3(sin(d[3]),cos(d[3]),0)*d[2]*0.5,Vector3(0,0,-d[3]),Color("#ffb648"),6))
		"ember2":
			parts.append_array(petals(7,0.15,Vector3(0.16,0.05,0.18),0.12,-0.35,Color("#6a2a24")))
			parts.append_array(petals(6,0.10,Vector3(0.14,0.05,0.16),0.19,-0.80,Color("#b83a22")))
			parts.append_array(petals(4,0.045,Vector3(0.11,0.05,0.13),0.24,-1.20,Color("#ff7a30")))
			parts.append(ball.call(Vector3.ONE*0.09,Vector3(0,0.26,0),up,Color("#ffd070")))
		"ember3":
			for i in range(7):
				var a = i*TAU/7.0
				var tall = 0.24+0.10*(i%3)
				parts.append(tube.call(0.055,0.05,tall,Vector3(sin(a)*0.15,tall*0.5,cos(a)*0.15),up,Color("#4a3b42").lightened(0.05*(i%2)),6))
				parts.append(tube.call(0.040,0.040,0.012,Vector3(sin(a)*0.15,tall+0.004,cos(a)*0.15),up,Color("#ff9440"),6))
			parts.append(ball.call(Vector3(0.20,0.10,0.20),Vector3(0,0.10,0),up,Color("#ffb040")))
		"ember4":
			parts = [ball.call(Vector3(0.24,0.26,0.18),Vector3(0.08,0.36,0),Vector3(0,0,-0.5),Color("#ff3d2e")),ball.call(Vector3(0.24,0.26,0.18),Vector3(-0.08,0.36,0),Vector3(0,0,0.5),Color("#ff3d2e")),tube.call(0.02,0.155,0.26,Vector3(0,0.20,0),up,Color("#e8301f")),ball.call(Vector3(0.07,0.09,0.05),Vector3(-0.09,0.42,0.08),up,Color("#ffd9a0"))]
	return parts

static func star(size: float, col: Color, high: float) -> Array:
	var list = [Keepsakes.ball(Vector3(size*0.9,size*0.9,size*0.5),Vector3(0,high,0),Vector3.ZERO,col)]
	for i in range(5):
		var a = i*TAU/5.0
		list.append(Keepsakes.tube(size*0.38,0.0,size,Vector3(sin(a),cos(a),0)*size*0.75+Vector3(0,high,0),Vector3(0,0,-a),col.lightened(0.15*(i%2)),5))
	return list

# A escultura sai de dentro do bloco: primeiro a pedra de gelo, depois metade do bicho.
static func ice(stage: int, form: int) -> Array:
	var col = Color("#a9dcf5")
	var box = BoxMesh.new()
	box.size = Vector3.ONE
	var snow = Keepsakes.ball(Vector3(0.52,0.12,0.48),Vector3(0,0.01,0),Vector3.ZERO,GROUND.frost)
	var block = func(tall: float) -> Array:
		return [box,Transform3D(Basis.from_euler(Vector3(0,0.2,0)).scaled_local(Vector3(0.40,tall,0.34)),Vector3(0,tall*0.5,0)),col.darkened(0.06)]
	if stage==0:
		return [snow,block.call(0.20)]
	if stage==1:
		return [snow,block.call(0.46),Keepsakes.ball(Vector3(0.20,0.08,0.18),Vector3(0.05,0.47,0),Vector3.ZERO,GROUND.frost)]
	var parts = [snow]
	parts.append_array(figure(form,col))
	if stage==2:
		parts.append(block.call(0.24))
	if stage==OLD:
		for part in parts:
			part[2] = part[2].lerp(Color("#eef8fd"),0.55)
	return parts

static func figure(form: int, col: Color) -> Array:
	var ball = Keepsakes.ball
	var tube = Keepsakes.tube
	var up = Vector3.ZERO
	var light = col.lightened(0.35)
	var eye = Color("#2f6a94")
	match form:
		0:
			return [ball.call(Vector3(0.30,0.30,0.34),Vector3(0,0.18,0),up,col),ball.call(Vector3(0.24,0.22,0.22),Vector3(0,0.40,0.08),up,light),ball.call(Vector3(0.07,0.26,0.05),Vector3(0.06,0.59,0.04),Vector3(-0.2,0,-0.15),col),ball.call(Vector3(0.07,0.26,0.05),Vector3(-0.06,0.59,0.04),Vector3(-0.2,0,0.15),col),ball.call(Vector3.ONE*0.11,Vector3(0,0.16,-0.18),up,light),ball.call(Vector3(0.10,0.08,0.14),Vector3(0.09,0.06,0.15),up,light),ball.call(Vector3(0.10,0.08,0.14),Vector3(-0.09,0.06,0.15),up,light),ball.call(Vector3.ONE*0.035,Vector3(0.06,0.42,0.18),up,eye),ball.call(Vector3.ONE*0.035,Vector3(-0.06,0.42,0.18),up,eye)]
		1:
			var parts = [tube.call(0.12,0.07,0.16,Vector3(0,0.09,0),up,light)]
			parts.append_array(star(0.21,col,0.42))
			return parts
		2:
			return [tube.call(0.12,0.05,0.18,Vector3(0,0.10,0),up,light),ball.call(Vector3(0.42,0.24,0.14),Vector3(0.02,0.34,0),Vector3(0,0,0.15),col),ball.call(Vector3(0.10,0.20,0.04),Vector3(-0.22,0.38,0),Vector3(0,0,-0.6),light),ball.call(Vector3(0.10,0.20,0.04),Vector3(-0.23,0.25,0),Vector3(0,0,0.9),light),ball.call(Vector3(0.16,0.13,0.04),Vector3(0.0,0.47,0),Vector3(0,0,0.4),light),ball.call(Vector3.ONE*0.04,Vector3(0.15,0.39,0.06),up,eye)]
		3:
			return [ball.call(Vector3(0.24,0.22,0.36),Vector3(0,0.22,0),Vector3(-0.35,0,0),col),ball.call(Vector3.ONE*0.19,Vector3(0,0.40,0.13),up,light),tube.call(0.035,0.0,0.09,Vector3(0,0.39,0.25),Vector3(PI/2.0,0,0),Color("#6fb6dc"),6),ball.call(Vector3(0.05,0.16,0.26),Vector3(0.13,0.26,-0.02),Vector3(-0.5,0,0.2),light),ball.call(Vector3(0.05,0.16,0.26),Vector3(-0.13,0.26,-0.02),Vector3(-0.5,0,-0.2),light),ball.call(Vector3(0.12,0.04,0.20),Vector3(0,0.16,-0.24),Vector3(0.3,0,0),light),tube.call(0.12,0.08,0.12,Vector3(0,0.07,0),up,light),ball.call(Vector3.ONE*0.032,Vector3(0.06,0.43,0.20),up,eye),ball.call(Vector3.ONE*0.032,Vector3(-0.06,0.43,0.20),up,eye)]
	return [ball.call(Vector3(0.26,0.32,0.28),Vector3(0,0.19,0),up,col),ball.call(Vector3(0.28,0.22,0.24),Vector3(0,0.44,0.05),up,light),ball.call(Vector3(0.11,0.08,0.13),Vector3(0,0.40,0.18),up,col.lightened(0.5)),tube.call(0.06,0.0,0.15,Vector3(0.09,0.60,0.03),Vector3(0,0,-0.2),col,6),tube.call(0.06,0.0,0.15,Vector3(-0.09,0.60,0.03),Vector3(0,0,0.2),col,6),ball.call(Vector3(0.15,0.34,0.16),Vector3(0.20,0.24,-0.06),Vector3(0,0,-0.5),light),ball.call(Vector3.ONE*0.035,Vector3(0.07,0.46,0.15),up,eye),ball.call(Vector3.ONE*0.035,Vector3(-0.07,0.46,0.15),up,eye)]
