extends RefCounted
# Bichinhos de passagem e o que as estátuas acordam. Ninguém manda neles: aparecem, fazem
# o seu caminho e somem. Quem mora aqui percebe, corre atrás ou só assiste.

const Keepsakes = preload("res://scripts/keepsakes.gd")
# De onde sai e para onde some cada um, e o jeito de andar.
const VISITS = {
	"moss": {"from":["leafpile","log","stump"],"one":"um ouriço","the":"o ouriço","speed":0.75,"hop":0.03,"beat":9.0,"rest":1.6},
	"frost": {"from":["drift","dune"],"one":"um coelhinho branco","the":"o coelhinho","speed":1.7,"hop":0.26,"beat":7.5,"rest":0.9},
	"ember": {"from":["geode","warmstone","dune"],"one":"uma salamandra de fogo","the":"a salamandra","speed":1.25,"hop":0.0,"beat":12.0,"rest":1.2},
	"spore": {"from":[],"one":"uma tartaruga","the":"a tartaruga","speed":0.34,"hop":0.02,"beat":4.0,"rest":1.4},
}
const BETWEEN = [70.0,170.0]
# Quanto os ovinhos esperam na areia, e quantos nascem.
const HATCH = 200.0
const BABIES = 5
# Dois dragões acendendo estátuas diferentes neste intervalo: o acontecimento raro.
const TOGETHER = 40.0
var world: Node3D
var ahead: float = 35.0
var walkers: Array = []
var eggs: Node3D
var eggs_at: Vector2 = Vector2.ZERO
var eggs_age: float = 0.0
var last_fire: Dictionary = {}
var lights: Array = []

func setup(owner_world: Node3D) -> void:
	world = owner_world

func finish() -> void:
	if world.id=="spore" and int(world.elder.grown.get("ninhada",0))>0:
		lay_eggs(beach())
		# Os que ficaram na areia nascem logo depois que você chega: dá para ver.
		eggs_age = HATCH-25.0

func step(delta: float) -> void:
	for w in walkers.duplicate():
		walk(w,delta)
	if eggs:
		eggs_age += delta
		if eggs_age>=HATCH and walkers.is_empty():
			hatch()
	if walkers.is_empty():
		ahead -= delta
		if ahead<=0.0:
			ahead = world.rng.randf_range(BETWEEN[0],BETWEEN[1])
			appear()
	for l in lights.duplicate():
		l.left -= delta
		var k = clampf(l.left/l.time,0.0,1.0)
		l.node.material_override.albedo_color.a = k*l.much
		if l.lamp:
			l.lamp.light_energy = k*l.lamp_power
		if l.left<=0.0:
			l.node.queue_free()
			lights.erase(l)

# ---------------------------------------------------------------- o caminho

func open_way(a: Vector2, b: Vector2) -> bool:
	for i in range(1,10):
		var p = a.lerp(b,i/10.0)
		if not world.inside(p,0.86) or world.id!="spore" and world.height(p)<world.water_level() or world.steepness(p)>1.2:
			return false
		for o in world.blocks_near(p):
			if p.distance_to(o.p)<o.r+0.10:
				return false
	return true

func appear() -> void:
	if world.id=="spore":
		if eggs==null:
			mother()
		return
	var homes = world.playthings.list.filter(func(o): return o.kind in VISITS[world.id].from)
	for i in range(240):
		var a = homes[world.rng.randi()%homes.size()]
		var b = homes[world.rng.randi()%homes.size()]
		if is_same(a,b):
			continue
		var from: Vector2 = a.p+(b.p-a.p).normalized()*a.r*0.5
		var mid: Vector2 = a.p.lerp(b.p,0.5)+Vector2.from_angle(world.rng.randf()*TAU)*world.rng.randf_range(0.3,1.6)
		if a.p.distance_to(b.p)<11.0 and open_way(a.p+(mid-a.p).normalized()*(a.r+0.12),mid) and open_way(mid,b.p+(mid-b.p).normalized()*(b.r+0.12)):
			send([from,mid,b.p],1.0,0.0,[0.0,VISITS[world.id].rest,0.0])
			return

func send(way: Array, size: float, late: float, rests: Array) -> Dictionary:
	var node = MeshInstance3D.new()
	node.mesh = animal(world.id)
	node.material_override = world.model.painted()
	world.clear_view(node)
	if world.id=="ember":
		node.material_override.emission_enabled = true
		node.material_override.emission = Color("#ff5a18")
		node.material_override.emission_energy_multiplier = 0.7
	node.set_meta("called",VISITS[world.id].the)
	world.add_child(node)
	node.scale = Vector3.ONE*0.01
	node.position = world.on_ground(way[0])
	var w = {"node":node,"way":way.slice(1),"p":way[0],"size":size,"late":late,"rests":rests.slice(1),"rest":0.0,"clock":0.0,"left":-1.0,"told":false,"seen":[],"look":0.0,"turn":0.0,"fear":false}
	w.turn = atan2(way[1].x-way[0].x,way[1].y-way[0].y)
	walkers.append(w)
	return w

func walk(w: Dictionary, delta: float) -> void:
	if w.late>0.0:
		w.late -= delta
		return
	var how: Dictionary = VISITS[world.id]
	w.clock += delta
	var moving = w.rest<=0.0 and not w.way.is_empty()
	w.rest = maxf(0.0,w.rest-delta)
	if moving:
		var to: Vector2 = w.way[0]
		w.turn = lerp_angle(w.turn,atan2(to.x-w.p.x,to.y-w.p.y),minf(delta*7.0,1.0))
		w.p = w.p.move_toward(to,delta*how.speed*(1.7 if w.fear else 1.0)*(1.0 if w.size>=1.0 else 0.8))
		if w.p.distance_to(to)<0.02:
			w.way.pop_front()
			w.rest = w.rests.pop_front()
			if w.fear:
				w.rest = 0.0
			if w.has("laying") and w.p.distance_to(w.laying)<0.1:
				lay_eggs(w.laying)
				world.say("A tartaruga está enterrando os ovinhos na areia.",null)
			if w.way.is_empty():
				w.left = w.rest+0.7
	if w.left>0.0:
		w.left -= delta
	var show = minf(clampf(w.clock/0.5,0.0,1.0),clampf(w.left/0.6,0.0,1.0) if w.way.is_empty() else 1.0)
	var node: Node3D = w.node
	node.position = world.on_ground(w.p)
	var deep: float = world.water_level()-world.height(w.p)
	if world.id=="spore" and deep>0.0:
		# Na água, nada logo abaixo da superfície.
		node.position.y = world.water_level()-minf(deep,0.10)
	node.position.y += absf(sin(w.clock*how.beat))*how.hop*float(moving)-0.18*(1.0-show)
	node.rotation = Vector3(0.0,w.turn+(0.16*sin(w.clock*how.beat) if world.id in ["ember","spore"] and moving else 0.0),0.05*sin(w.clock*how.beat)*float(moving))
	node.scale = Vector3.ONE*maxf(0.01,w.size*show)
	# A cada segundo alguém pode reparar; cada um decide uma vez só.
	w.look -= delta
	if w.clock>0.6 and w.look<=0.0 and w.left<0.0 and is_same(w,walkers[0]):
		w.look = 1.0
		noticed(w)
	if w.way.is_empty() and w.left<=0.0:
		forget(node)
		walkers.erase(w)
		node.queue_free()

# Quem corria atrás desiste quando o bichinho some.
func forget(node: Node3D) -> void:
	for i in range(world.bodies.size()):
		if is_same(world.of(i,&"chased"),node):
			world.on_behalf(i,func():
				world.chased = null
				world.chase_left = 0.0
				if world.mode=="chase":
					world.mode = "idle"
					world.wait = 1.6
					world.feel("curious")
					world.say(world.state.pet_name+" ficou procurando "+node.get_meta("called")+"."))

func noticed(w: Dictionary) -> void:
	var words: String = VISITS[world.id].one
	if not w.told:
		w.told = true
		world.say("Apareceu "+words+"!",null)
	for i in range(world.bodies.size()):
		if i in w.seen or not world.company.at_leisure(i) or world.of(i,&"place").distance_to(w.p)>8.0:
			continue
		w.seen.append(i)
		if world.rng.randf()<0.2:
			continue
		world.on_behalf(i,func():
			world.state.live_through("viu um bichinho de passagem","curious",0.004)
			if world.id!="spore" and world.rng.randf()<0.25+0.6*world.state.now_feels("playful"):
				world.go(w.p,"chase")
				world.chased = w.node
				world.chase_left = 6.0
				w.fear = true
				world.feel("bang")
				world.tell("bicho","viu "+words+" e correu atrás!",words)
			else:
				# Assiste de longe, sem atrapalhar.
				var away: Vector2 = (world.place-w.p).normalized()*2.0
				world.go_and(w.p+away if world.place.distance_to(w.p)>2.6 else world.place,{"trick":"sit","seconds":6.0,"wait":7.0,"emote":"heart","watch":w.node})
				world.tell("bicho","parou para olhar "+(VISITS[world.id].the if w.size>=1.0 else "os filhotes")+".",words))

# ---------------------------------------------------------------- tartarugas

# Um ponto da praia com água por perto, longe das dunas.
func beach() -> Vector2:
	var best = Vector2(1.4,6.4)
	var score = INF
	for i in range(80):
		var p = Vector2(0.6,6.3)+Vector2(world.rng.randf_range(-3.6,3.6),world.rng.randf_range(-1.4,1.4))
		if world.sandy(p)<0.6 or world.height(p)<world.water_level()+0.08 or world.playthings.list.any(func(o): return o.p.distance_to(p)<o.r+0.5) or world.blocks_near(p).any(func(o): return o.p.distance_to(p)<o.r+0.4):
			continue
		var far = p.distance_to(sea(p))
		if absf(far-2.4)<score:
			score = absf(far-2.4)
			best = p
	return best

# A água mais próxima em linha reta.
func sea(p: Vector2) -> Vector2:
	var best = p+Vector2(0,-3.0)
	var near = INF
	for i in range(24):
		var dir = Vector2.from_angle(i*TAU/24.0)
		for k in range(1,24):
			var q = p+dir*k*0.25
			if not world.inside(q,0.86):
				break
			if world.height(q)<world.water_level()-0.30:
				if k*0.25<near and open_way(p,q):
					near = k*0.25
					best = q
				break
	return best

func mother() -> void:
	var nest = beach()
	var from = sea(nest)
	send([from,nest,from],1.0,0.0,[0.0,6.0,0.0]).laying = nest

func lay_eggs(p: Vector2) -> void:
	if eggs:
		return
	eggs_at = p
	eggs_age = 0.0
	eggs = MeshInstance3D.new()
	var parts = [Keepsakes.ball(Vector3(0.52,0.14,0.50),Vector3.ZERO,Vector3.ZERO,Color("#e8cf98"))]
	for d in [[0.05,0.06],[-0.08,0.03],[0.0,-0.07]]:
		parts.append(Keepsakes.ball(Vector3(0.11,0.13,0.11),Vector3(d[0],0.07,d[1]),Vector3.ZERO,Color("#fffaf0")))
	eggs.mesh = Keepsakes.fuse(parts)
	eggs.material_override = world.model.painted()
	world.clear_view(eggs)
	world.add_child(eggs)
	eggs.position = world.on_ground(p)
	world.elder.grown["ninhada"] = 1
	world.tell_changed()

func hatch() -> void:
	var water = sea(eggs_at)
	var side = (water-eggs_at).normalized().orthogonal()
	var seen = []
	for i in range(BABIES):
		var off = side*(i-2)*0.24
		var w = send([eggs_at+off*0.4,eggs_at.lerp(water,0.45)+off*1.3,water+off*1.6],0.42,i*0.9,[0.0,world.rng.randf_range(0.0,1.2),0.0])
		# A ninhada é um acontecimento só: anuncia e é notada uma vez.
		w.told = true
		w.seen = seen
	world.say("Os filhotes de tartaruga nasceram!",null)
	world.note("bicho","Os filhotes de tartaruga nasceram","tartaruga",null,null)
	eggs.queue_free()
	eggs = null
	world.elder.grown["ninhada"] = 0
	world.sound.emit("sparkle",1.3)
	world.tell_changed()

# ---------------------------------------------------------------- estátuas

const SIGNS = {"nada":0.30,"rugido":0.20,"luz":0.18,"resposta":0.14,"cristal":0.12,"raio":0.06}

# Uma estátua foi acesa. Às vezes acontece alguma coisa, às vezes nada. Quando dois
# dragões acendem duas diferentes quase juntos, o raio é certo.
func kindled(o: Dictionary) -> String:
	var me: String = world.state.soul
	var pair: bool = not last_fire.is_empty() and last_fire.by!=me and last_fire.key!=o.key and world.clock-last_fire.when<TOGETHER
	var friend: String = last_fire.get("name","")
	var other: String = last_fire.get("by","")
	last_fire = {} if pair else {"by":me,"key":o.key,"when":world.clock,"name":world.state.pet_name}
	if pair:
		strike()
		for i in range(world.bodies.size()):
			if world.company.name_of(i)==friend and i!=world.now:
				world.company.closer(world.now,i,0.03,"acordou as estátuas em dupla")
		world.say(world.state.pet_name+" e "+friend+" acordaram as estátuas juntos: caiu um raio!")
		world.note("junto","e {com} acordaram as estátuas juntos","statue",world.resident(other))
		return "raio"
	var what: String = Keepsakes.draw(world.rng,SIGNS.keys(),func(k): return SIGNS[k])
	omen(what,o)
	return what

func omen(what: String, o: Dictionary) -> void:
	match what:
		"rugido":
			world.senses.make("roar",o.p)
			world.sound.emit("fire",0.55)
			world.say("Um rugido antigo saiu da estátua...",null)
		"luz":
			beam(o.p,Color("#ffb35a"),0.16,2.6,0.75)
			world.sound.emit("sparkle",0.7)
			world.say("Uma coluna de luz subiu da estátua!",null)
		"resposta":
			var others = world.playthings.list.filter(func(q): return q.kind=="statue" and q.stage==0)
			if not others.is_empty():
				var q = others[world.rng.randi()%others.size()]
				q.stage = 1
				q.left = world.playthings.KINDS.statue.lasts
				beam(q.p,Color("#ffb35a"),0.10,1.2,0.6)
				world.sound.emit("fire",0.8)
				world.say("Do outro lado, outra estátua acendeu sozinha!",null)
		"cristal":
			if gift(o.p):
				world.sound.emit("crack",0.9)
				world.say("O chão tremeu, e nasceu um cristal perto da estátua!",null)
		"raio":
			strike()
			world.say("Um raio caiu do nada!",null)

# O chão responde: algo novo já crescido, que entra no ciclo como os outros.
func gift(near: Vector2) -> bool:
	if world.cycles.planted().size()>=world.cycles.ROOM:
		return false
	var p = world.cycles.spot(near,3.0)
	if p==null:
		return false
	world.cycles.add(world.cycles.entry(p,2,4 if world.rng.randf()<0.25 else 1,1))
	world.tell_changed()
	return true

func strike() -> void:
	var p = world.cycles.spot(world.place,5.0)
	var at: Vector2 = p if p!=null else world.place+Vector2(2.0,0)
	bolt(at)
	world.sound.emit("crack",0.55)
	world.sound.emit("fire",0.6)
	for i in range(world.bodies.size()):
		if world.of(i,&"mode") in ["idle","walk"]:
			world.on_behalf(i,func():
				world.feel("bang")
				world.state.live_through("viu um raio cair","brave",0.005))
	if world.cycles.planted().size()<world.cycles.ROOM and p!=null:
		world.cycles.add(world.cycles.entry(p,2,4 if world.rng.randf()<0.25 else 1,1))
		world.tell_changed()

func bright(mesh: Mesh, col: Color, much: float, seconds: float, p: Vector3, power: float) -> void:
	var node = MeshInstance3D.new()
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(col,much)
	node.mesh = mesh
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(node)
	node.position = p
	var lamp = OmniLight3D.new()
	lamp.light_color = col
	lamp.omni_range = 6.0
	lamp.light_energy = power
	lamp.position = Vector3(0,0.8,0)
	node.add_child(lamp)
	lights.append({"node":node,"left":seconds,"time":seconds,"much":much,"lamp":lamp,"lamp_power":power})

func beam(p: Vector2, col: Color, wide: float, seconds: float, much: float) -> void:
	var m = CylinderMesh.new()
	m.bottom_radius = wide
	m.top_radius = wide*1.8
	m.height = 6.0
	m.radial_segments = 10
	m.cap_top = false
	m.cap_bottom = false
	bright(m,col,much,seconds,world.on_ground(p)+Vector3(0,3.6,0),1.6)

func bolt(p: Vector2) -> void:
	var parts = []
	var at = Vector3(world.rng.randf_range(-0.8,0.8),6.0,0)
	for i in range(9):
		var to = Vector3(0,0,0) if i==8 else Vector3(world.rng.randf_range(-0.5,0.5)*(1.0-i/9.0)-at.x*0.1,6.0-(i+1)*0.667,world.rng.randf_range(-0.3,0.3))
		var way: Vector3 = to-at
		parts.append(Keepsakes.tube(0.045,0.045,way.length()*1.06,(at+to)*0.5,Quaternion(Vector3.UP,way.normalized()).get_euler(),Color.WHITE,5))
		at = to
	bright(Keepsakes.fuse(parts),Color("#cfe2ff"),1.0,0.75,world.on_ground(p),5.0)

# ---------------------------------------------------------------- as formas

static var bodies: Dictionary = {}

static func animal(id: String) -> ArrayMesh:
	if not bodies.has(id):
		bodies[id] = Keepsakes.fuse(shape(id))
	return bodies[id]

static func shape(id: String) -> Array:
	var ball = Keepsakes.ball
	var tube = Keepsakes.tube
	var up = Vector3.ZERO
	var parts = []
	match id:
		"frost":
			var fur = Color("#fbfdff")
			parts = [ball.call(Vector3(0.24,0.23,0.34),Vector3(0,0.14,0),up,fur),ball.call(Vector3(0.19,0.18,0.20),Vector3(0,0.27,0.16),up,fur),ball.call(Vector3.ONE*0.10,Vector3(0,0.17,-0.18),up,Color.WHITE)]
			for s in [-1.0,1.0]:
				parts.append(ball.call(Vector3(0.055,0.23,0.04),Vector3(s*0.05,0.44,0.12),Vector3(-0.35,0,-s*0.12),fur))
				parts.append(ball.call(Vector3(0.028,0.17,0.02),Vector3(s*0.05,0.44,0.14),Vector3(-0.35,0,-s*0.12),Color("#f5b3c3")))
				parts.append(ball.call(Vector3.ONE*0.032,Vector3(s*0.075,0.29,0.22),up,Color("#33283a")))
				parts.append(ball.call(Vector3(0.08,0.06,0.17),Vector3(s*0.08,0.04,-0.02),up,fur))
				parts.append(ball.call(Vector3(0.06,0.06,0.09),Vector3(s*0.06,0.04,0.14),up,fur))
			parts.append(ball.call(Vector3(0.03,0.022,0.02),Vector3(0,0.265,0.262),up,Color("#ef8fa5")))
		"moss":
			var face = Color("#e6c69a")
			parts = [ball.call(Vector3(0.28,0.24,0.32),Vector3(0,0.14,-0.02),up,Color("#6f513b")),ball.call(Vector3(0.17,0.15,0.19),Vector3(0,0.12,0.14),up,face),tube.call(0.045,0.018,0.11,Vector3(0,0.105,0.26),Vector3(PI/2.0,0,0),face),ball.call(Vector3.ONE*0.035,Vector3(0,0.108,0.32),up,Color("#2f2430"))]
			for s in [-1.0,1.0]:
				parts.append(ball.call(Vector3.ONE*0.026,Vector3(s*0.05,0.155,0.22),up,Color("#2f2430")))
				parts.append(ball.call(Vector3(0.06,0.06,0.03),Vector3(s*0.075,0.20,0.12),up,face.darkened(0.1)))
				for z in [-0.10,0.09]:
					parts.append(ball.call(Vector3(0.05,0.05,0.07),Vector3(s*0.08,0.025,z),up,face.darkened(0.15)))
			for ring in range(3):
				for i in range(9):
					var a = (i-4)*0.36
					var b = -0.10-ring*0.55
					var out = Vector3(sin(a),cos(a)*cos(b),sin(b)).normalized()
					parts.append(tube.call(0.024,0.0,0.11,Vector3(0,0.13,-0.01)+out*Vector3(0.16,0.15,0.18),Quaternion(Vector3.UP,out).get_euler(),Color("#8e6a4c") if (i+ring)%2==0 else Color("#4d382b"),4))
		"ember":
			var skin = Color("#ff7a2c")
			for i in range(7):
				var k = i/6.0
				parts.append(ball.call(Vector3(0.13-0.10*maxf(0.0,k-0.35),0.09-0.07*maxf(0.0,k-0.35),0.15),Vector3(sin(i*0.9)*0.035,0.06,0.10-i*0.085),up,skin.darkened(0.12*(i%2))))
				parts.append(ball.call(Vector3(0.05,0.03,0.05)*(1.0-0.5*k),Vector3(sin(i*0.9)*0.035,0.10-0.03*k,0.10-i*0.085),up,Color("#ffe07a")))
			parts.append(ball.call(Vector3(0.15,0.09,0.15),Vector3(0,0.075,0.21),up,skin))
			for s in [-1.0,1.0]:
				parts.append(ball.call(Vector3.ONE*0.035,Vector3(s*0.055,0.115,0.24),up,Color("#2a1518")))
				for z in [-0.12,0.10]:
					parts.append(ball.call(Vector3(0.12,0.03,0.045),Vector3(s*0.09,0.025,z),Vector3(0,s*0.4,0),skin.darkened(0.2)))
		_:
			var skin = Color("#8fc27a")
			parts = [ball.call(Vector3(0.46,0.28,0.52),Vector3(0,0.13,0),up,Color("#5d8a63")),ball.call(Vector3(0.49,0.10,0.55),Vector3(0,0.09,0),up,Color("#d8c48a")),ball.call(Vector3(0.17,0.15,0.19),Vector3(0,0.15,0.33),up,skin),ball.call(Vector3(0.06,0.04,0.10),Vector3(0,0.07,-0.29),up,skin)]
			for d in [[0,0],[0.11,0.08],[-0.11,0.08],[0.11,-0.09],[-0.11,-0.09],[0,0.17],[0,-0.17]]:
				var high = 0.262-0.9*(d[0]*d[0]+d[1]*d[1])
				parts.append(ball.call(Vector3(0.12,0.035,0.12),Vector3(d[0],high,d[1]),Vector3(d[1]*2.2,0,-d[0]*2.2),Color("#86b07a")))
			for s in [-1.0,1.0]:
				parts.append(ball.call(Vector3.ONE*0.032,Vector3(s*0.06,0.185,0.39),up,Color("#26302a")))
				parts.append(ball.call(Vector3(0.30,0.05,0.13),Vector3(s*0.28,0.06,0.17),Vector3(0,s*0.55,-s*0.15),skin))
				parts.append(ball.call(Vector3(0.17,0.05,0.11),Vector3(s*0.21,0.05,-0.20),Vector3(0,-s*0.5,-s*0.1),skin))
	return parts
