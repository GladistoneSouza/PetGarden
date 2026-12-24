extends RefCounted
# Calor: a primeira lei comum a todos os mundos. Cada metro quadrado tem uma
# temperatura em graus. Ela se espalha para os vizinhos e volta aos poucos ao
# normal do lugar. Quem aquece e quem esfria mexe no mesmo número.
# Nada aqui conhece as criaturas; o que elas aprendem com isso está em discovery.gd.

const HALF = 13
const SIDE = HALF*2+1
const TICK = 0.5
const SLICES = 5
const SPREAD = 0.06
const RETURN = 0.10
# Ar de cada mundo: dia, noite, chuva (ou neve).
const AIR = {"spore":[25.0,18.0,20.0],"ember":[36.0,24.0,26.0],"moss":[21.0,13.0,16.0],"frost":[-5.0,-15.0,-10.0]}
# Dentro de casa, em relação ao ar.
const HOME = {"spore":2.0,"ember":10.0,"moss":9.0,"frost":-5.0}
# Água segura a temperatura; no Brasa, é lava.
const WATER = {"spore":22.0,"ember":70.0,"moss":15.0}
# O que cada coisa acesa, ou o sopro, faz com o lugar em volta (graus no centro).
const GLOW = {"warmstone":26.0,"spring":24.0,"torch":10.0,"statue":14.0}
const BREATH = {"fire":12.0,"freeze":-24.0}
const BREATH_TIME = 40.0

var world: Node3D
var heat := PackedFloat32Array()
var ground := PackedFloat32Array()
var watery := PackedByteArray()
var puffs: Array = []
var late: float = 0.0
var next := PackedFloat32Array()
var slice: int = 0

func setup(owner_world: Node3D) -> void:
	world = owner_world
	heat.resize(SIDE*SIDE)
	ground.resize(SIDE*SIDE)
	watery.resize(SIDE*SIDE)
	for i in range(SIDE*SIDE):
		var p = spot(i)
		watery[i] = int(WATER.has(world.id) and world.inside(p,0.95) and world.height(p)<world.water_level()-0.05)
		if p.distance_to(world.home.plan.p)<world.home.plan.r:
			ground[i] = HOME[world.id]
	for i in range(SIDE*SIDE):
		heat[i] = rest(i)

func spot(i: int) -> Vector2:
	return Vector2(i%SIDE-HALF,i/SIDE-HALF)

func air() -> float:
	return AIR[world.id][world.WEATHERS.find(world.weather)]

func rest(i: int) -> float:
	return WATER[world.id] if watery[i] else air()+ground[i]

# Temperatura em qualquer ponto, suave entre os quadrados.
func at(p: Vector2) -> float:
	var q = (p+Vector2(HALF,HALF)).clamp(Vector2.ZERO,Vector2(SIDE-1.001,SIDE-1.001))
	var x = int(q.x)
	var y = int(q.y)
	var i = y*SIDE+x
	return lerpf(lerpf(heat[i],heat[i+1],q.x-x),lerpf(heat[i+SIDE],heat[i+SIDE+1],q.x-x),q.y-y)

func breathe(p: Vector2, how: String) -> void:
	if BREATH.has(how):
		puffs.append({"p":p,"power":BREATH[how],"left":BREATH_TIME})

func step(delta: float) -> void:
	# Uma fatia do mundo por vez, para não pesar em um quadro só no celular.
	late += delta
	while late>=TICK/SLICES:
		late -= TICK/SLICES
		spread(slice)
		slice += 1
		if slice==SLICES:
			slice = 0
			settle()

func spread(part: int) -> void:
	if part==0:
		next = heat.duplicate()
	for y in range(1+(SIDE-2)*part/SLICES,1+(SIDE-2)*(part+1)/SLICES):
		for x in range(1,SIDE-1):
			var i = y*SIDE+x
			var t = heat[i]
			next[i] = t+SPREAD*(heat[i-1]+heat[i+1]+heat[i-SIDE]+heat[i+SIDE]-4.0*t)+(rest(i)-t)*(0.5 if watery[i] else RETURN)

func settle() -> void:
	heat = next
	for o in world.playthings.list:
		if GLOW.has(o.kind) and o.stage>0:
			pull(o.p,GLOW[o.kind])
	for i in range(puffs.size()-1,-1,-1):
		pull(puffs[i].p,puffs[i].power)
		puffs[i].left -= TICK
		if puffs[i].left<=0.0:
			puffs.remove_at(i)

# Puxa os quadrados em volta para "ar + graus", mais forte no centro.
func pull(p: Vector2, degrees: float) -> void:
	var c = Vector2i((p+Vector2(HALF,HALF)).round())
	for y in range(maxi(0,c.y-1),mini(SIDE,c.y+2)):
		for x in range(maxi(0,c.x-1),mini(SIDE,c.x+2)):
			var i = y*SIDE+x
			var near = maxf(0.0,1.0-p.distance_to(spot(i))/2.6)
			heat[i] += (rest(i)+degrees-heat[i])*0.35*near
