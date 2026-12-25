extends RefCounted
# Comida que vem do próprio mundo: colher, comer, levar para quem está com fome e guardar
# em casa. Você continua podendo dar fruta, mas ninguém mais depende só disso.
#
# Onde há plantação, colher tira só o fruto: a planta fica e dá outro quando é cuidada.
# A despensa é da família e fica em elder.grown["despensa"].

const Keepsakes = preload("res://scripts/keepsakes.gd")
const ROOM = 6
# A partir de quanto dá vontade de comer, e quanto uma refeição enche.
const PECKISH = 58
const MEAL = 21
const FOOD = {
	"spore": {"from":"sporebed","ripe":true,"one":"um cogumelo","many":"cogumelos","got":"colheu um cogumelo do jardinzinho!"},
	"ember": {"from":"warmstone","ripe":false,"one":"uma batata assada","many":"batatas assadas","got":"assou uma batata na pedra quente!"},
	"moss": {"from":"veggie","ripe":true,"one":"uma abóbora","many":"abóboras","got":"colheu uma abóbora da horta!"},
	"frost": {"from":"drift","ripe":false,"one":"um cachinho de frutas geladas","many":"cachinhos de frutas geladas","got":"achou frutas geladas embaixo da neve!"},
}
var world: Node3D

func setup(owner_world: Node3D) -> void:
	world = owner_world

func food() -> Dictionary:
	return FOOD[world.id]

func stock() -> int:
	return clampi(int(world.elder.grown.get("despensa",0)),0,ROOM)

func store(change: int) -> void:
	world.elder.grown["despensa"] = clampi(stock()+change,0,ROOM)
	world.home.show_pantry()

# ---------------------------------------------------------------- de onde vem

func plants() -> Array:
	return world.playthings.list.filter(func(o): return o.kind==food().from and not world.taken(o))

func nearest(list: Array) -> Dictionary:
	var best = {}
	for o in list:
		if best.is_empty() or world.place.distance_to(o.p)<world.place.distance_to(best.p):
			best = o
	return best

func ready(o: Dictionary) -> bool:
	return not food().ripe or o.stage>=world.playthings.KINDS[o.kind].steps and not o.wilted

func source() -> Dictionary:
	return nearest(plants().filter(ready))

# Com fome: colhe, come do que guardou ou cuida da planta que ainda vai dar.
func idea() -> Dictionary:
	var o = source()
	if not o.is_empty() and (stock()==0 or world.place.distance_to(o.p)<world.place.distance_to(world.home.plan.p)):
		return {"what":"forage","object":o}
	if stock()>0:
		return {"what":"snack"}
	var young = nearest(plants())
	return {} if young.is_empty() else {"what":"play","object":young}

# ---------------------------------------------------------------- a refeição

func harvest(o: Dictionary) -> void:
	if food().ripe:
		o.stage -= 1
		world.elder.grown[o.key] = o.stage
	world.meal = {"tries":0}
	world.hold(build())
	world.say(world.state.pet_name+" "+food().got)
	world.state.live_through("colheu a própria comida","curious",0.004)

# Quem mais precisa: filhote primeiro, depois o de barriga mais vazia.
func neediest() -> int:
	var best = -1
	var least = 70.0
	for i in range(world.bodies.size()):
		if i==world.now or not world.company.awake(i) or world.of(i,&"meal") or world.of(i,&"cargo"):
			continue
		var s = world.of(i,&"state")
		var much = s.fullness-(12.0 if s.life_phase()==0 else 0.0)
		if much<least:
			least = much
			best = i
	return best

# Está com comida na boca: leva para alguém, come ou guarda.
func serve() -> void:
	var j = neediest() if world.meal.tries<2 else -1
	if j>=0:
		world.meal = {"tries":world.meal.tries+1}
		world.company.approach(j,"meal",0.20)
		world.say(world.state.pet_name+" vai levar "+food().one+" para "+world.company.name_of(j)+".")
	elif world.state.fullness<PECKISH+6 or stock()>=ROOM:
		clear()
		eat(MEAL)
		world.say("Nhac! "+world.state.pet_name+" comeu "+food().one+".")
	else:
		world.go_home({"trick":"sit","seconds":2.0,"wait":3.0,"emote":"star","store":true})

func clear() -> void:
	world.meal = {}
	world.hold(null)

func eat(much: int) -> void:
	world.state.fullness = mini(100,world.state.fullness+much)
	world.state.happiness = mini(100,world.state.happiness+3)
	world.model.react("feed")
	world.sound.emit("munch",1.0)
	world.wait = maxf(world.wait,2.6)
	world.refresh()
	world.tell_changed()

func share(j: int) -> void:
	var me: int = world.now
	if not world.meal:
		return
	clear()
	var who: String = world.company.name_of(j)
	var cub: bool = world.of(j,&"state").life_phase()==0
	# Quem trouxe já está satisfeito? Fica tudo para o outro.
	var full: bool = world.state.fullness>=85
	if not full:
		eat(MEAL*(1 if cub else 2)/3)
	world.on_behalf(j,func():
		eat(MEAL if full else MEAL*2/3)
		world.company.look_at_pal(me,4.0)
		world.feel("heart",2.4))
	world.feel("heart",2.4)
	world.say(world.state.pet_name+(" deu " if full else " dividiu ")+food().one+(" para " if full else " com ")+who+".")
	world.company.closer(me,j,0.020,"dividiu a comida")

func put_away() -> void:
	if not world.meal:
		return
	clear()
	store(1)
	world.sound.emit("sparkle",0.9)
	world.say(world.state.pet_name+" guardou "+food().one+" na despensa.")
	world.state.live_through("guardou comida para depois","curious",0.004)
	world.tell_changed()

func snack() -> void:
	if stock()==0:
		return
	store(-1)
	eat(MEAL)
	world.say(world.state.pet_name+" comeu "+food().one+" da despensa.")

func story() -> String:
	return "Na despensa: %s." % (food().one if stock()==1 else "%d %s" % [stock(),food().many])

# ---------------------------------------------------------------- a forma

static var shapes: Dictionary = {}

static func shape(id: String) -> ArrayMesh:
	var ball = Keepsakes.ball
	var tube = Keepsakes.tube
	var parts = []
	match id:
		"spore":
			parts = [tube.call(0.045,0.035,0.12,Vector3(0,0.06,0),Vector3.ZERO,Color("#fff3e2")),ball.call(Vector3(0.22,0.14,0.22),Vector3(0,0.14,0),Vector3.ZERO,Color("#e8488a"))]
			for i in range(5):
				var a = i*TAU/5.0
				parts.append(ball.call(Vector3(0.045,0.02,0.045),Vector3(sin(a)*0.07,0.19,cos(a)*0.07),Vector3(cos(a)*0.5,0,-sin(a)*0.5),Color("#fff6ee")))
		"ember":
			parts = [ball.call(Vector3(0.28,0.14,0.15),Vector3(0,0.07,0),Vector3(0,0.3,0.08),Color("#a5523c")),ball.call(Vector3(0.17,0.05,0.07),Vector3(0.01,0.125,0),Vector3(0,0.3,0.08),Color("#ffc65a"))]
		"moss":
			for i in range(8):
				var a = i*TAU/8.0
				parts.append(ball.call(Vector3(0.14,0.18,0.10),Vector3(cos(a)*0.065,0.09,sin(a)*0.065),Vector3(0,-a,0),Color("#ff9238").darkened(0.07*(i%2))))
			parts.append(tube.call(0.018,0.010,0.07,Vector3(0.01,0.20,0),Vector3(0.2,0,-0.25),Color("#5f8a45")))
		_:
			for d in [[-0.05,0.05,0.02],[0.05,0.05,0.03],[0.0,0.05,-0.05],[0.0,0.12,0.0]]:
				parts.append(ball.call(Vector3.ONE*0.10,Vector3(d[0],d[1],d[2]),Vector3.ZERO,Color("#d8456f") if d[1]<0.1 else Color("#ef6d8e")))
			parts.append(ball.call(Vector3(0.06,0.015,0.10),Vector3(0.03,0.18,0.0),Vector3(0,0.6,0.4),Color("#bfe8f5")))
	return Keepsakes.fuse(parts)

func build() -> MeshInstance3D:
	if not shapes.has(world.id):
		shapes[world.id] = shape(world.id)
	var item = MeshInstance3D.new()
	item.mesh = shapes[world.id]
	item.material_override = world.clear_view(world.model.painted())
	item.scale = Vector3.ONE*1.15
	return item
