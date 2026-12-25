extends Node3D
# Interação: os objetos vivos do cenário e como eles mudam.
# Cada objeto anuncia a capacidade que aceita ("accepts"); cada criatura tem
# suas capacidades (CAN). O motor só combina as duas listas, então um objeto
# ou uma criatura nova não exige programar cada par separadamente.

const CAN = {
	"spore": ["swim","spores","bounce","dig"],
	"ember": ["fire","claw","ring","dig","loop"],
	"moss": ["growth","bounce","ring","spin"],
	"frost": ["pounce","dig","slide","ring","freeze"],
}
const KINDS = {
	"statue": {"accepts":"fire","steps":1,"lasts":75.0,"radius":0.38,"start":"está soprando fogo na estátua!","done":"acendeu a estátua!"},
	"warmstone": {"accepts":"fire","steps":1,"lasts":60.0,"radius":0.4,"start":"está esquentando a pedra.","done":"deixou a pedra quentinha!"},
	"sprout": {"accepts":"growth","steps":3,"lasts":0.0,"radius":0.12,"start":"está cuidando da plantinha.","done":"fez a plantinha crescer!","full":"fez a flor desabrochar!","fresh":240.0,"worry":"uma plantinha murcha!","healed":"cuidou da plantinha. Olha ela de pé!"},
	"log": {"accepts":"growth","steps":3,"lasts":0.0,"radius":0.55,"start":"está brincando no tronco.","done":"fez nascer um cogumelo no tronco!","full":"encheu o tronco de cogumelos!"},
	"sporebed": {"accepts":"spores","steps":3,"lasts":0.0,"radius":0.34,"start":"está espalhando esporos.","done":"fez nascer um cogumelo!","full":"criou um jardinzinho de cogumelos!","fresh":300.0,"worry":"uns cogumelos tristinhos!","healed":"deixou os cogumelos felizes de novo!"},
	"hoop": {"accepts":"loop","steps":1,"lasts":35.0,"radius":0.95,"time":2.6,"start":"vai passar voando pelo arco!","done":"atravessou o arco e acendeu tudo!"},
	"tree": {"accepts":"growth","steps":1,"lasts":0.0,"radius":0.34,"time":2.0,"start":"está abraçando a árvore.","done":"","worry":"uma árvore seca.","healed":""},
	"clam": {"accepts":"swim","steps":1,"lasts":40.0,"radius":0.46,"start":"está fazendo cócegas na concha.","done":"achou uma pérola na concha!"},
	"fountain": {"accepts":"swim","steps":1,"lasts":22.0,"radius":0.48,"start":"está apertando a pedra da fonte.","done":"ligou o chafariz!"},
	"drumcap": {"accepts":"bounce","steps":1,"lasts":6.0,"radius":0.6,"hop":0.75,"time":2.6,"start":"está pulando no cogumelo!","done":"pulou bem alto!"},
	"dune": {"accepts":"dig","steps":3,"lasts":0.0,"radius":0.4,"time":2.2,"start":"está cavando...","done":"desenterrou um tesouro!","full":"achou todos os tesouros daqui!"},
	"torch": {"accepts":"fire","steps":1,"lasts":90.0,"radius":0.18,"start":"está acendendo a tocha!","done":"acendeu a tocha!"},
	"spring": {"accepts":"fire","steps":1,"lasts":50.0,"radius":0.84,"start":"está esquentando a piscininha.","done":"fez uma fonte termal!"},
	"geode": {"accepts":"claw","steps":1,"lasts":70.0,"radius":0.38,"hop":0.12,"start":"está abrindo a pedra com as garras.","done":"encontrou cristais dentro da pedra!"},
	"bell": {"accepts":"ring","steps":1,"lasts":7.0,"radius":0.5,"hop":0.30,"start":"está tocando o sino!","done":"fez o sino cantar!"},
	"veggie": {"accepts":"growth","steps":3,"lasts":0.0,"radius":0.42,"start":"está cuidando da horta.","done":"fez a horta crescer!","full":"tem uma abóbora enorme na horta!","fresh":270.0,"worry":"a horta com sede!","healed":"deixou a horta verdinha de novo!"},
	"leafpile": {"accepts":"bounce","steps":1,"lasts":5.0,"radius":0.52,"hop":0.55,"time":2.2,"start":"pulou no monte de folhas!","done":"espalhou folhas para todo lado!"},
	"stump": {"accepts":"spin","steps":1,"lasts":5.0,"radius":0.46,"hop":0.10,"time":2.4,"start":"está dançando no toco!","done":"fez um showzinho no toco!"},
	"arch": {"accepts":"growth","steps":3,"lasts":0.0,"radius":0.7,"start":"está cuidando da trepadeira.","done":"fez a trepadeira subir!","full":"cobriu o arco de flores!"},
	"drift": {"accepts":"pounce","steps":1,"lasts":16.0,"radius":0.55,"time":2.8,"start":"escutou alguma coisa embaixo da neve...","done":"mergulhou de focinho na neve fofa!"},
	"rink": {"accepts":"slide","steps":1,"lasts":10.0,"radius":0.16,"time":2.9,"start":"pegou embalo no gelo!","done":"atravessou o lago escorregando!"},
	"chime": {"accepts":"ring","steps":1,"lasts":8.0,"radius":0.42,"hop":0.16,"start":"está tocando os cristais!","done":"fez os cristais cantarem!"},
	"iceblock": {"accepts":"freeze","steps":3,"lasts":0.0,"radius":0.46,"time":2.0,"start":"está soprando gelo no bloco.","done":"esculpiu mais um pedaço no gelo!","full":"terminou uma escultura de gelo!"},
}
const TALL = {"hoop":3.0,"tree":3.2,"statue":1.5,"torch":1.3,"bell":1.6,"arch":1.4,"sprout":0.7,"sporebed":0.5,"dune":0.3,"warmstone":0.3,"spring":0.4,"drift":0.4,"rink":0.8,"chime":1.1,"iceblock":1.2}
const LAYOUT = {
	"spore": [["sporebed",Vector2(-5.9,0.6)],["clam",Vector2(0.4,2.4)],["clam",Vector2(4.9,1.4)],["clam",Vector2(-1.6,1.4)],["clam",Vector2(-8.8,0.4)],["fountain",Vector2(1.7,0.7)],["drumcap",Vector2(-4.7,-1.6)],["drumcap",Vector2(-2.4,-6.4)],["drumcap",Vector2(7.6,-3.9)],["drumcap",Vector2(-3.6,7.4)],["dune",Vector2(0.2,6.3)],["dune",Vector2(2.6,6.8)],["dune",Vector2(4.6,7.6)],["sporebed",Vector2(-10.2,-2.6)],["sporebed",Vector2(-1.4,-8.4)],["sporebed",Vector2(8.8,-1.0)],["sporebed",Vector2(-6.0,7.0)],["sporebed",Vector2(5.6,9.2)]],
	"ember": [["statue",Vector2(-1.75,2.4)],["statue",Vector2(0.1,3.05)],["statue",Vector2(-0.9,-2.2)],["warmstone",Vector2(-1.75,0.75)],["statue",Vector2(6.2,-0.4)],["statue",Vector2(9.6,2.0)],["torch",Vector2(-3.7,3.4)],["torch",Vector2(-2.6,4.7)],["torch",Vector2(-1.2,5.6)],["torch",Vector2(6.0,1.7)],["torch",Vector2(-4.0,6.4)],["torch",Vector2(-0.4,7.6)],["spring",Vector2(-5.1,2.1)],["spring",Vector2(-9.4,-3.0)],["geode",Vector2(-7.4,-1.4)],["geode",Vector2(3.4,-6.6)],["geode",Vector2(5.9,3.0)],["geode",Vector2(-9.4,4.6)],["bell",Vector2(-4.7,4.9)],["dune",Vector2(0.9,5.0)],["dune",Vector2(-3.6,-0.3)],["hoop",Vector2(-7.0,4.2)],["hoop",Vector2(7.2,4.4)],["hoop",Vector2(1.4,8.8)],["hoop",Vector2(0.5,-5.6)]],
	"moss": [["sprout",Vector2(1.0,1.65)],["sprout",Vector2(-1.35,1.9)],["sprout",Vector2(2.7,1.2)],["sprout",Vector2(0.75,-1.3)],["sprout",Vector2(-2.5,0.2)],["log",Vector2(-0.1,3.05)],["veggie",Vector2(3.5,4.4)],["veggie",Vector2(4.5,4.4)],["veggie",Vector2(5.4,4.1)],["arch",Vector2(1.9,4.0)],["leafpile",Vector2(4.4,-2.3)],["leafpile",Vector2(-3.4,-3.9)],["stump",Vector2(-4.7,4.4)],["bell",Vector2(-0.8,5.3)],["sprout",Vector2(4.6,1.0)],["sprout",Vector2(-5.2,-1.1)],["sprout",Vector2(2.4,-4.0)],["log",Vector2(5.4,-1.0)],["leafpile",Vector2(8.6,-3.2)],["stump",Vector2(-9.0,-1.6)],["arch",Vector2(-6.8,1.9)],["log",Vector2(1.0,8.6)]],
	"frost": [["rink",Vector2(-3.55,1.75)],["rink",Vector2(5.55,-1.35)],["drift",Vector2(-4.9,2.0)],["drift",Vector2(-2.2,5.3)],["drift",Vector2(6.6,2.0)],["drift",Vector2(-7.2,-0.6)],["drift",Vector2(5.6,8.2)],["dune",Vector2(-4.6,6.4)],["dune",Vector2(7.9,-1.0)],["dune",Vector2(0.4,7.0)],["dune",Vector2(-8.8,-3.6)],["chime",Vector2(-3.4,-3.9)],["chime",Vector2(-2.7,-4.5)],["chime",Vector2(2.6,-4.6)],["chime",Vector2(3.5,-4.3)],["iceblock",Vector2(-5.9,3.0)],["iceblock",Vector2(2.2,5.6)],["iceblock",Vector2(5.2,-5.6)]],
}
# As árvores vivas da floresta do Musgo.
const GROVE = [Vector2(2.9,-2.9),Vector2(-3.7,-0.8),Vector2(3.8,-0.1),Vector2(-2.9,2.8),Vector2(6.8,-1.6),Vector2(5.4,-5.4),Vector2(3.2,-6.4),Vector2(-0.6,-5.4),Vector2(-2.0,-6.6),Vector2(-5.2,-5.8),Vector2(-6.6,-2.6),Vector2(-7.4,4.6),Vector2(-3.0,6.8),Vector2(-1.4,8.0),Vector2(3.0,6.6),Vector2(5.6,7.0),Vector2(7.6,0.6),Vector2(0.9,6.4),Vector2(-9.6,1.4),Vector2(-5.6,7.6)]

var world: Node3D
var model: Node3D
var list: Array = []
var clock: float = 0.0

func setup(owner_world: Node3D) -> void:
	world = owner_world
	model = world.model
	var number = 0
	var entries = LAYOUT[world.id].duplicate()
	if world.id=="moss":
		for p in GROVE:
			entries.append(["tree",p])
	for entry in entries:
		var kind: Dictionary = KINDS[entry[0]]
		var o = {"key":entry[0]+str(number),"kind":entry[0],"p":entry[1],"r":kind.radius,"stage":0,"shown":0.0,"left":0.0,"thirst":0.0,"wilted":false,"droop":0.0,"parts":[],"flames":[],"light":null}
		number += 1
		var root = model.pivot(self,world.on_ground(o.p))
		o.root = root
		call("make_"+o.kind,o,root)
		o.stage = clampi(int(world.elder.grown.get(o.key,0)),0,kind.steps) if kind.lasts<=0 else 0
		o.shown = float(o.stage)
		if kind.has("fresh"):
			# Começos diferentes, para não murcharem todas juntas.
			o.thirst = kind.fresh*fposmod(number*0.37,0.8)
			o.dry = world.flat(Color(0.52,0.40,0.24,0.0))
			o.dry.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			for item in o.parts:
				overlay(item.node,o.dry)
		list.append(o)
		world.obstacles.append({"p":o.p,"r":o.r,"h":TALL.get(o.kind,0.6)}.merged({"veil":true} if o.kind=="tree" else {}))
		show_object(o)

func accepts(o: Dictionary) -> bool:
	return CAN[world.id].has(KINDS[o.kind].accepts)

func ready_for(o: Dictionary) -> bool:
	if o.kind=="tree":
		return accepts(o) and world.forest.wants(o)
	return accepts(o) and o.stage<KINDS[o.kind].steps

# Escolhe com o que brincar: tudo tem chance, mas os favoritos têm mais.
func pick(rng: RandomNumberGenerator, tired_of: Array = []) -> Dictionary:
	var pool = list.filter(func(o): return ready_for(o) and not tired_of.has(o.key) and not world.taken(o))
	# Mesmo pronto, um objeto querido ainda recebe visitas.
	if pool.is_empty():
		pool = list.filter(accepts)
	var total = 0.0
	for o in pool:
		total += weight(o)
	var roll = rng.randf()*total
	for o in pool:
		roll -= weight(o)
		if roll<=0:
			return o
	return pool.back() if not pool.is_empty() else {}

func weight(o: Dictionary) -> float:
	# O que está por perto chama mais atenção numa ilha grande.
	return (1.0+minf(4.0,float(world.state.likes.get(o.key,0))*0.35))*(0.35 if o.kind=="tree" else 1.0)/(1.0+world.place.distance_to(o.p)*0.16)

func overlay(node: Node, mat: Material) -> void:
	if node is GeometryInstance3D:
		node.material_overlay = mat
	for child in node.get_children():
		overlay(child,mat)

# O objeto murcho mais próximo que esta criatura sabe cuidar.
func needing_care(p: Vector2) -> Dictionary:
	var best = {}
	var reach = INF
	for o in list:
		if o.wilted and accepts(o) and not world.taken(o) and p.distance_to(o.p)<reach:
			reach = p.distance_to(o.p)
			best = o
	return best

func near(p: Vector2, reach: float) -> Dictionary:
	var best = {}
	for o in list:
		var d = p.distance_to(o.p)
		if d<o.r+reach:
			reach = d-o.r
			best = o
	return best

func complete(o: Dictionary) -> String:
	var kind: Dictionary = KINDS[o.kind]
	if o.kind=="tree":
		return world.forest.tend(o)
	o.thirst = 0.0
	if o.wilted:
		o.wilted = false
		return kind.healed
	if o.stage>=kind.steps:
		o.left = kind.lasts
		return "foi visitar um cantinho querido."
	o.stage += 1
	o.left = kind.lasts
	if kind.lasts<=0:
		world.elder.grown[o.key] = o.stage
	if o.kind=="statue" and all_lit():
		return "acendeu todas as estátuas! Que festa!"
	return kind.full if o.stage==kind.steps and kind.has("full") else kind.done

func all_lit() -> bool:
	for o in list:
		if o.kind=="statue" and o.stage==0:
			return false
	return true

func step(delta: float) -> void:
	clock += delta
	for o in list:
		if o.kind=="tree":
			continue
		var kind: Dictionary = KINDS[o.kind]
		if o.left>0:
			o.left -= delta
			if o.left<=0 and kind.lasts>0:
				o.stage = 0
		# Planta crescida murcha com o tempo, mas nunca morre nem encolhe.
		# A chuva também cuida dela.
		if kind.has("fresh") and o.stage>0:
			if world.weather=="rain":
				o.thirst = 0.0
				o.wilted = false
			else:
				o.thirst += delta
				o.wilted = o.wilted or o.thirst>kind.fresh
			o.droop = move_toward(o.droop,1.0 if o.wilted else 0.0,delta*0.6)
			o.dry.albedo_color.a = o.droop*0.55
			o.root.scale = Vector3(1.0+0.08*o.droop,1.0-0.32*o.droop,1.0+0.08*o.droop)
		var before = o.shown
		o.shown = move_toward(o.shown,float(o.stage),delta*0.8)
		# As plantas se inclinam para o bichinho quando ele passa perto.
		if o.kind=="sprout":
			var gap = world.place.distance_to(o.p)
			var lean = clampf(1.2-gap,0.0,1.0)*0.22
			var dir = (world.place-o.p).normalized()
			o.root.rotation.x = lerpf(o.root.rotation.x,dir.y*lean+sin(clock*1.7+o.p.x)*0.04,minf(delta*4.0,1.0))
			o.root.rotation.z = lerpf(o.root.rotation.z,-dir.x*lean+0.45*o.droop,minf(delta*4.0,1.0))
		if o.has("live"):
			o.live.call(o,delta)
		if before!=o.shown or not o.flames.is_empty():
			show_object(o)

func show_object(o: Dictionary) -> void:
	for part in o.parts:
		var k = clampf(o.shown-part.at+1.0,0.0,1.0)
		var pop = k*(1.0+0.35*sin(k*PI))
		part.node.visible = k>0.01
		part.node.scale = Vector3.ONE*maxf(pop*part.size,0.01)
	for i in range(o.flames.size()):
		var f = o.flames[i]
		f.visible = o.shown>0.02
		f.scale = f.get_meta("size")*Vector3(1,0.94+0.10*sin(clock*9.0+i*2.0),1)*maxf(o.shown,0.02)
	if o.light:
		o.light.light_energy = o.shown*(0.8+0.12*sin(clock*13.0))
	if o.has("hot"):
		o.hot.emission_energy_multiplier = o.shown*(0.55+0.08*sin(clock*2.0))

func part(o: Dictionary, node: Node3D, at: float, size: float = 1.0) -> void:
	o.parts.append({"node":node,"at":at,"size":size})

func make_statue(o: Dictionary, root: Node3D) -> void:
	# Guardião de pedra com uma tigela na cabeça, à espera de fogo.
	root.rotation.y = 0.35
	var body = MeshInstance3D.new()
	body.mesh = load("res://models/statue.res")
	body.material_override = model.painted()
	model.grain(body.material_override,["pedra",1.3,0.55,0.92])
	root.add_child(body)
	flames(o,root,Vector3(0,1.12,0),1.0)
	o.light = OmniLight3D.new()
	o.light.light_color = Color("#ff9a45")
	o.light.omni_range = 2.0
	o.light.position = Vector3(0,1.6,0.3)
	root.add_child(o.light)

func make_warmstone(o: Dictionary, root: Node3D) -> void:
	var slab = model.lumpy(root,Vector3(0,0.08,0),Vector3(0.78,0.28,0.66),Color("#8c6c74"),Color("#6d5260"),Vector3.ZERO,0.05,4.0)
	o.hot = slab.material_override
	o.hot.emission_enabled = true
	o.hot.emission = Color("#ff5a24")
	o.hot.emission_energy_multiplier = 0.0

func make_sprout(o: Dictionary, root: Node3D) -> void:
	model.ellipsoid(root,Vector3(0,0.0,0),Vector3(0.42,0.10,0.42),Color("#84644c"))
	var tint = [Color("#f58ab0"),Color("#f7b84a"),Color("#9c8cf0"),Color("#ff8f6b"),Color("#7fb8f5")][list.size()%5]
	var seedling = model.pivot(root,Vector3.ZERO)
	for side in [-1,1]:
		model.ellipsoid(seedling,Vector3(side*0.08,0.12,0),Vector3(0.17,0.05,0.10),Color("#8fd06a"),Vector3(0,0,side*0.5))
	model.cone(seedling,Vector3(0,0.06,0),0.02,0.14,Color("#6fae58"),Vector3.ZERO)
	var stalk = model.pivot(root,Vector3.ZERO)
	model.cone(stalk,Vector3(0,0.24,0),0.032,0.50,Color("#5fa050"),Vector3.ZERO)
	for i in range(4):
		var a = i*2.4
		model.ellipsoid(stalk,Vector3(cos(a)*0.11,0.16+i*0.07,sin(a)*0.11),Vector3(0.24,0.05,0.13),Color("#74b85a").lightened(i*0.05),Vector3(0,-a,0.45))
	part(o,stalk,1.0)
	var bud = model.pivot(root,Vector3(0,0.50,0))
	model.ellipsoid(bud,Vector3(0,0.06,0),Vector3(0.17,0.24,0.17),tint.darkened(0.08))
	model.ellipsoid(bud,Vector3(0,-0.01,0),Vector3(0.16,0.13,0.16),Color("#5fa050"))
	part(o,bud,2.0)
	var bloom = model.pivot(root,Vector3(0,0.58,0))
	for i in range(8):
		var a = i*TAU/8.0
		model.ellipsoid(bloom,Vector3(cos(a)*0.20,0.02+0.02*(i%2),sin(a)*0.20),Vector3(0.28,0.06,0.17),tint.lightened(0.10*(i%2)),Vector3(0,-a,0.30))
	model.ellipsoid(bloom,Vector3(0,0.05,0),Vector3(0.20,0.14,0.20),Color("#ffe08a"))
	part(o,bloom,3.0)

func make_log(o: Dictionary, root: Node3D) -> void:
	root.rotation.y = 0.5
	var trunk = model.cone(root,Vector3(0,0.17,0),0.20,1.05,Color("#8b6349"),Vector3(0,0,PI*0.5))
	trunk.mesh.top_radius = 0.18
	for side in [-1,1]:
		model.ellipsoid(root,Vector3(side*0.525,0.17,0),Vector3(0.03,0.32,0.32),Color("#dcb98a"))
		model.ellipsoid(root,Vector3(side*0.54,0.17,0),Vector3(0.02,0.18,0.18),Color("#c09a6c"))
	model.ellipsoid(root,Vector3(-0.1,0.33,0.02),Vector3(0.6,0.10,0.26),Color("#6fa24e"))
	caps(o,root,[[Vector3(0.22,0.33,0.06),0.17],[Vector3(-0.20,0.35,0.05),0.21],[Vector3(0.02,0.35,-0.03),0.14]],Color("#ef8a4a"))

func make_sporebed(o: Dictionary, root: Node3D) -> void:
	model.ellipsoid(root,Vector3(0,0.0,0),Vector3(0.70,0.08,0.60),Color("#8f78a8"))
	for i in range(5):
		var a = i*1.3
		model.ellipsoid(root,Vector3(cos(a)*0.22,0.04,sin(a)*0.18),Vector3(0.05,0.05,0.05),Color("#e9d8ff"))
	var tint = [Color("#e2379a"),Color("#a05fd8"),Color("#4aa7c9"),Color("#f07a4a")][list.size()%4]
	caps(o,root,[[Vector3(0,0,0),0.30],[Vector3(0.22,0,0.10),0.19],[Vector3(-0.21,0,0.08),0.22]],tint)

func caps(o: Dictionary, root: Node3D, spots: Array, tint: Color) -> void:
	var keep = model.accent
	model.accent = tint
	for i in range(spots.size()):
		var size: float = spots[i][1]
		var cap = model.pivot(root,spots[i][0])
		model.ellipsoid(cap,Vector3(0,size*0.65,0),Vector3(size*0.55,size*1.5,size*0.55),Color("#f1e6f2"))
		model.wavy_cap(cap,Vector3(0,size*1.05,0),size,size*0.75,Vector3.ZERO,i*1.7,8)
		part(o,cap,i+1.0)
	model.accent = keep

# ---------------------------------------------------------------- brinquedos da 0.4
# "live" é a animação própria do objeto; o.shown vai de 0 a "steps".

func make_clam(o: Dictionary, root: Node3D) -> void:
	root.position.y = maxf(root.position.y,world.water_level()-0.42)
	root.rotation.y = 0.5
	model.lumpy(root,Vector3(0,-0.02,0),Vector3(0.9,0.22,0.8),Color("#c9b7a8"),Color("#a99a98"),Vector3.ZERO,0.03,5.0)
	model.ellipsoid(root,Vector3(0,0.13,0),Vector3(0.74,0.20,0.62),Color("#ffb3c7"))
	model.ellipsoid(root,Vector3(0,0.18,0.02),Vector3(0.62,0.14,0.50),Color("#fff0f0"))
	var pearl = model.ellipsoid(root,Vector3(0,0.27,0.04),Vector3(0.22,0.22,0.22),Color("#fffaf2"))
	pearl.material_override.emission_enabled = true
	pearl.material_override.emission = Color("#ffe6f4")
	var lid = model.pivot(root,Vector3(0,0.18,-0.27))
	for i in range(5):
		var f = float(i)-2.0
		model.ellipsoid(lid,Vector3(f*0.13,0.05,0.27-0.02*f*f),Vector3(0.22,0.15,0.62-0.05*absf(f)),Color("#ff94b4") if i%2 else Color("#ffadc6"),Vector3(0,f*0.20,0))
	o.live = func(x,_d):
		lid.rotation.x = -1.15*x.shown-0.05*absf(sin(clock*1.3))
		pearl.material_override.emission_energy_multiplier = 0.7*x.shown

func jet(root: Node3D, at: Vector3, cols: Array, up: float, size: float, amount: int) -> CPUParticles3D:
	var spray = world.spray(cols,amount,1.0,size)
	spray.reparent(root,false)
	spray.position = at
	spray.direction = Vector3.UP
	spray.spread = 14
	spray.gravity = Vector3(0,-5.0,0)
	spray.initial_velocity_min = up*0.85
	spray.initial_velocity_max = up
	return spray

func make_fountain(o: Dictionary, root: Node3D) -> void:
	root.position.y = world.water_level()-0.12
	for i in range(8):
		var a = float(i)*TAU/8.0
		model.lumpy(root,Vector3(cos(a)*0.34,0.02,sin(a)*0.34),Vector3(0.26,0.22,0.24),Color("#b9b4c8"),Color("#8f8aa6"),Vector3(0,a,0),0.03,6.0)
	model.lumpy(root,Vector3(0,0.10,0),Vector3(0.40,0.40,0.40),Color("#9fd4d6"),Color("#6fa9b8"),Vector3.ZERO,0.03,6.0)
	var water = jet(root,Vector3(0,0.32,0),[Color("#ffffff"),Color("#c9f4ff"),Color("#7fd3ea")],3.4,0.055,60)
	o.live = func(x,_d): water.emitting = x.shown>0.4

func make_drumcap(o: Dictionary, root: Node3D) -> void:
	var tint = [Color("#4fb8d8"),Color("#f0709c"),Color("#f2a53c")][list.size()%3]
	var keep = model.accent
	model.ellipsoid(root,Vector3(0,0.10,0),Vector3(0.50,0.42,0.50),Color("#f3e8f4"))
	model.accent = tint
	var cap = model.wavy_cap(root,Vector3(0,0.24,0),0.60,0.17,Vector3.ZERO,1.0,13)
	model.accent = keep
	o.top = 0.38
	o.live = func(x,delta):
		var press = 0.0
		var who = world.player_of(x)
		if who>=0:
			press = clampf(1.0-world.of(who,"hop")*4.0,0.0,1.0)*0.45
		cap.scale.y = lerpf(cap.scale.y,1.0-press+0.12*sin(clock*14.0)*x.shown,minf(delta*18.0,1.0))

func make_dune(o: Dictionary, root: Node3D) -> void:
	var sand = {"spore":Color("#e9cd92"),"frost":Color("#a3b9d9")}.get(world.id,Color("#a8715a"))
	model.lumpy(root,Vector3(0,0.03,0),Vector3(0.85,0.28,0.75),sand,sand.darkened(0.12),Vector3.ZERO,0.04,4.0)
	model.ellipsoid(root,Vector3(0.05,0.15,0.03),Vector3(0.34,0.06,0.28),sand.darkened(0.28))
	var kind = list.size()
	for i in range(3):
		var spot = model.pivot(root,[Vector3(0.34,0.16,0.20),Vector3(-0.32,0.15,0.18),Vector3(0.0,0.18,-0.28)][i])
		match (kind+i)%4:
			0:
				for k in range(5):
					var a = float(k)*TAU/5.0
					model.ellipsoid(spot,Vector3(cos(a)*0.08,0,sin(a)*0.08),Vector3(0.18,0.06,0.09),Color("#ff9a5c"),Vector3(0,-a,0))
			1:
				for k in range(4):
					model.ellipsoid(spot,Vector3(0.03*k-0.05,0.02+0.01*k,0),Vector3(0.16-0.03*k,0.15-0.03*k,0.15-0.03*k),Color("#ffd6e0").darkened(0.08*(k%2)))
			2:
				var gem = model.cone(spot,Vector3(0,0.06,0),0.09,0.20,Color("#7fe0d8"),Vector3(0.2,0,0.3))
				gem.mesh.radial_segments = 6
				gem.material_override.emission_enabled = true
				gem.material_override.emission = Color("#3fb8b0")
				gem.material_override.emission_energy_multiplier = 0.5
			_:
				model.ellipsoid(spot,Vector3(0,0.03,0),Vector3(0.18,0.18,0.05),Color("#ffd257"),Vector3(-0.6,0.4,0))
				model.ellipsoid(spot,Vector3(0,0.04,0.02),Vector3(0.10,0.10,0.05),Color("#ffe99a"),Vector3(-0.6,0.4,0))
		part(o,spot,i+1.0)

func flames(o: Dictionary, root: Node3D, at: Vector3, size: float) -> void:
	var fire = model.flame(root,at,Vector2(0.95,1.05)*size)
	fire.set_meta("size",fire.scale)
	o.flames.append(fire)

func make_torch(o: Dictionary, root: Node3D) -> void:
	model.cone(root,Vector3(0,0.42,0),0.075,0.95,Color("#7a5048"),Vector3.ZERO).mesh.top_radius = 0.055
	for i in range(3):
		var a = float(i)*TAU/3.0
		model.lumpy(root,Vector3(cos(a)*0.12,0.03,sin(a)*0.12),Vector3(0.20,0.16,0.18),Color("#8d7078"),Color("#6a5060"),Vector3.ZERO,0.02,7.0)
	var bowl = model.cone(root,Vector3(0,0.92,0),0.17,0.16,Color("#5c4650"),Vector3(PI,0,0))
	bowl.mesh.top_radius = 0.09
	flames(o,root,Vector3(0,0.96,0),0.80)

func make_spring(o: Dictionary, root: Node3D) -> void:
	for i in range(11):
		var a = float(i)*TAU/11.0
		model.lumpy(root,Vector3(cos(a)*0.66,0.05,sin(a)*0.60),Vector3(0.36,0.28,0.32),Color("#94747c"),Color("#6d5260"),Vector3(0,a,0),0.04,5.0)
	var pool = model.ellipsoid(root,Vector3(0,0.05,0),Vector3(1.25,0.12,1.14),Color("#6fc0d0"))
	pool.material_override.roughness = 0.15
	var steam = jet(root,Vector3(0,0.15,0),[Color(1,1,1),Color("#f3f6fa"),Color("#e4ecf2")],0.7,0.09,26)
	steam.gravity = Vector3(0,0.3,0)
	steam.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	steam.emission_sphere_radius = 0.42
	steam.lifetime = 1.8
	o.live = func(x,_d):
		steam.emitting = x.shown>0.4
		pool.material_override.albedo_color = Color("#6fc0d0").lerp(Color("#8ff0e0"),x.shown)
		pool.position.y = 0.05+0.02*sin(clock*6.0)*x.shown

func make_geode(o: Dictionary, root: Node3D) -> void:
	root.rotation.y = 0.4
	var halves = []
	for side in [-1,1]:
		var half = model.pivot(root,Vector3(0,0.0,0))
		model.lumpy(half,Vector3(side*0.15,0.24,0),Vector3(0.36,0.56,0.58),Color("#8d7a84"),Color("#6b5a68"),Vector3.ZERO,0.05,4.5)
		var core = model.ellipsoid(half,Vector3(side*0.03,0.24,0.0),Vector3(0.16,0.42,0.44),Color("#6a3fb0"))
		core.material_override.roughness = 0.3
		halves.append(half)
	var tint = [Color("#c79bff"),Color("#7fe6ff"),Color("#ffb0e0")][list.size()%3]
	for i in range(5):
		var a = float(i)*TAU/5.0
		var gem = model.cone(root,Vector3(cos(a)*0.08,0.26,sin(a)*0.14),0.06,0.34-0.03*i,tint,Vector3(sin(a)*0.5,0,-cos(a)*0.4))
		gem.mesh.radial_segments = 6
		gem.material_override.emission_enabled = true
		gem.material_override.emission = tint
		gem.material_override.emission_energy_multiplier = 0.5
		part(o,gem,1.0)
	o.live = func(x,_d):
		halves[0].rotation.z = 0.75*x.shown
		halves[1].rotation.z = -0.75*x.shown

func make_bell(o: Dictionary, root: Node3D) -> void:
	var wood = Color("#a8504a") if world.id=="ember" else Color("#9a7048")
	for side in [-1,1]:
		model.cone(root,Vector3(side*0.42,0.65,0),0.07,1.35,wood,Vector3.ZERO).mesh.top_radius = 0.06
		model.ellipsoid(root,Vector3(side*0.42,0.0,0),Vector3(0.26,0.16,0.26),Color("#9a909a"))
	model.ellipsoid(root,Vector3(0,1.36,0),Vector3(1.25,0.11,0.13),wood.lightened(0.08))
	model.ellipsoid(root,Vector3(0,1.46,0),Vector3(1.45,0.10,0.22),wood.darkened(0.15))
	var swing = model.pivot(root,Vector3(0,1.32,0))
	var gold = Color("#f2c14e")
	model.ellipsoid(swing,Vector3(0,-0.22,0),Vector3(0.36,0.34,0.36),gold)
	model.cone(swing,Vector3(0,-0.36,0),0.25,0.22,gold,Vector3.ZERO).mesh.top_radius = 0.17
	model.ellipsoid(swing,Vector3(0,-0.49,0),Vector3(0.11,0.11,0.11),Color("#b98a2e"))
	var notes = jet(root,Vector3(0,1.0,0),[Color("#fff6c8"),Color("#ffd257"),Color("#ff9a7a")],0.8,0.035,16)
	notes.gravity = Vector3(0,0.3,0)
	notes.spread = 70
	o.live = func(x,_d):
		var ringing = x.shown
		if world.player_of(x)>=0:
			ringing = 1.0
		swing.rotation.z = sin(clock*7.5)*0.55*ringing
		notes.emitting = ringing>0.6

func make_veggie(o: Dictionary, root: Node3D) -> void:
	model.lumpy(root,Vector3(0,0.02,0),Vector3(0.86,0.18,0.72),Color("#7d5a42"),Color("#694a38"),Vector3.ZERO,0.03,6.0)
	for i in range(3):
		model.ellipsoid(root,Vector3((i-1)*0.22,0.12,0.1*sin(i*2.0)),Vector3(0.13,0.07,0.07),Color("#8fd06a"),Vector3(0,i*1.1,0.4))
	var bush = model.pivot(root,Vector3(0,0.08,0))
	for i in range(7):
		var a = float(i)*TAU/7.0
		model.ellipsoid(bush,Vector3(cos(a)*0.24,0.10+0.04*(i%2),sin(a)*0.22),Vector3(0.32,0.07,0.24),Color("#5fae52").lightened(0.06*(i%3)),Vector3(0,-a,0.35))
	part(o,bush,1.0)
	var bloom = model.pivot(root,Vector3(0.18,0.26,0.10))
	for i in range(5):
		var a = float(i)*TAU/5.0
		model.ellipsoid(bloom,Vector3(cos(a)*0.08,0.02,sin(a)*0.08),Vector3(0.14,0.05,0.09),Color("#ffc53d"),Vector3(0,-a,0.5))
	part(o,bloom,2.0)
	var fruit = model.pivot(root,Vector3(-0.08,0.24,0.02))
	for i in range(8):
		var a = float(i)*TAU/8.0
		model.ellipsoid(fruit,Vector3(cos(a)*0.13,0.0,sin(a)*0.13),Vector3(0.28,0.36,0.19),Color("#ff9238").darkened(0.05*(i%2)),Vector3(0,-a,0))
	model.cone(fruit,Vector3(0,0.21,0),0.035,0.12,Color("#5f8a45"),Vector3(0.2,0,0.25))
	part(o,fruit,3.0)

func make_leafpile(o: Dictionary, root: Node3D) -> void:
	var tones = [Color("#f08cae"),Color("#f7b4c8"),Color("#e8a23c")] if o.p.x>0 else [Color("#e8a23c"),Color("#d8703c"),Color("#c9b04a")]
	var heap = model.pivot(root,Vector3.ZERO)
	for i in range(34):
		var a = i*2.39996
		var d = 0.52*sqrt(float(i)/34.0)
		model.ellipsoid(heap,Vector3(cos(a)*d,0.30*(1.0-d*1.6)+0.03,sin(a)*d),Vector3(0.24,0.04,0.15),tones[i%3].lightened(0.04*(i%4)),Vector3(sin(i*1.7)*0.4,a,cos(i*2.3)*0.4))
	var burst = jet(root,Vector3(0,0.25,0),[tones[1],tones[0],tones[2]],2.6,0.06,44)
	burst.spread = 55
	o.live = func(x,delta):
		var busy = world.player_of(x)>=0
		burst.emitting = busy
		heap.scale = heap.scale.lerp(Vector3(1.35,0.45,1.35) if busy or x.shown>0.5 else Vector3.ONE,minf(delta*4.0,1.0))

func make_stump(o: Dictionary, root: Node3D) -> void:
	model.cone(root,Vector3(0,0.13,0),0.46,0.30,Color("#8b6349"),Vector3.ZERO).mesh.top_radius = 0.42
	for i in range(4):
		model.ellipsoid(root,Vector3(0,0.285+0.003*i,0),Vector3(0.80-0.19*i,0.02,0.80-0.19*i),Color("#dcb98a") if i%2==0 else Color("#c09a6c"))
	var sparkle = jet(root,Vector3(0,0.4,0),[Color("#fffbd0"),Color("#ffe07a"),Color("#ffb0d0")],1.6,0.035,30)
	sparkle.spread = 60
	sparkle.gravity = Vector3(0,-1.0,0)
	o.live = func(x,_d): sparkle.emitting = world.player_of(x)>=0 or x.shown>0.6

func make_arch(o: Dictionary, root: Node3D) -> void:
	var points = []
	for i in range(13):
		var a = PI*float(i)/12.0
		points.append(Vector3(cos(a)*0.62,sin(a)*1.25,0))
	for i in range(12):
		var mid: Vector3 = (points[i]+points[i+1])*0.5
		var way: Vector3 = points[i+1]-points[i]
		var rod = model.ellipsoid(root,mid,Vector3.ONE,Color("#a07a58"))
		rod.basis = Basis(Quaternion(Vector3.UP,way.normalized())).scaled_local(Vector3(0.09,way.length()*1.35,0.09))
	for i in range(11):
		var leafy = model.pivot(root,points[i+1])
		for k in range(4):
			var a = float(k)*TAU/4.0+i
			model.ellipsoid(leafy,Vector3(cos(a)*0.09,sin(a)*0.07,0.05*sin(i+k)),Vector3(0.21,0.13,0.10),Color("#58a854").lightened(0.07*(k%3)),Vector3(0,0,a))
		part(o,leafy,1.0 if i<3 or i>7 else 2.0)
		if i%2==0:
			var flower = model.pivot(root,points[i+1]+Vector3(0,0,0.13))
			for k in range(5):
				var a = float(k)*TAU/5.0
				model.ellipsoid(flower,Vector3(cos(a)*0.07,sin(a)*0.07,0),Vector3(0.12,0.08,0.04),Color("#ffb0d0") if i%4==0 else Color("#fff0b0"),Vector3(0,0,a))
			model.ellipsoid(flower,Vector3(0,0,0.02),Vector3(0.07,0.07,0.05),Color("#ffd257"))
			part(o,flower,3.0)

func make_tree(o: Dictionary, root: Node3D) -> void:
	world.forest.adopt(o,root)

func make_hoop(o: Dictionary, root: Node3D) -> void:
	# Arco de pedra que se acende quando o dragão o atravessa voando.
	root.rotation.y = atan2(-o.p.x,-o.p.y)+PI/2-0.35
	world.prop_node(root,"hoop",Color("#b5a4ae"))
	for i in range(7):
		var a = PI*float(i)/6.0
		flames(o,root,Vector3(cos(a)*1.08,1.75+sin(a)*1.08,0),0.50)
	o.light = OmniLight3D.new()
	o.light.light_color = Color("#ff9a45")
	o.light.omni_range = 3.4
	o.light.position = Vector3(0,2.0,0.5)
	root.add_child(o.light)

# ---------------------------------------------------------------- Vale Congelado

func make_drift(o: Dictionary, root: Node3D) -> void:
	# Monte de neve fofa: afunda no mergulho e volta a se juntar.
	var heap = model.pivot(root,Vector3.ZERO)
	for d in [[Vector3(0,0.05,0),Vector3(1.15,0.62,1.00)],[Vector3(0.34,0.02,0.18),Vector3(0.62,0.38,0.56)],[Vector3(-0.32,0.02,-0.14),Vector3(0.66,0.42,0.60)]]:
		model.ellipsoid(heap,d[0],d[1],Color("#a9bfdd"))
	var spray = jet(root,Vector3(0,0.25,0),[Color("#ffffff"),Color("#eaf5ff"),Color("#bcd8f0")],2.8,0.06,50)
	spray.spread = 58
	o.live = func(x,delta):
		var busy = world.player_of(x)>=0 and world.of(world.player_of(x),"act")<1.05 and world.of(world.player_of(x),"act")>0.35
		spray.emitting = busy
		heap.scale = heap.scale.lerp(Vector3(1.25,0.45,1.25) if busy or x.shown>0.5 else Vector3.ONE,minf(delta*(7.0 if busy else 1.2),1.0))

func make_rink(_o: Dictionary, root: Node3D) -> void:
	# Lanterna de gelo na margem: marca de onde se pega embalo.
	model.lumpy(root,Vector3(0,0.04,0),Vector3(0.40,0.20,0.40),Color("#c9daee"),Color("#a9c0de"),Vector3.ZERO,0.02,6.0)
	model.cone(root,Vector3(0,0.34,0),0.075,0.58,Color("#7d8fbe"),Vector3.ZERO).mesh.top_radius = 0.055
	var lamp = model.cone(root,Vector3(0,0.74,0),0.13,0.26,Color("#bfeeff"),Vector3.ZERO)
	lamp.mesh.radial_segments = 6
	lamp.material_override.emission_enabled = true
	lamp.material_override.emission = Color("#4fc4ff")
	lamp.material_override.emission_energy_multiplier = 0.7
	model.ellipsoid(root,Vector3(0,0.90,0),Vector3(0.26,0.10,0.26),Color("#e4eefa"))

func make_chime(o: Dictionary, root: Node3D) -> void:
	# Cada conjunto tem a sua nota.
	var number = list.filter(func(x): return x.kind=="chime").size()
	o.tone = [1.0,1.122,1.335,1.498][number%4]
	var tint = [Color("#8fe0ff"),Color("#b9b4ff"),Color("#9ff0e0"),Color("#ffc4e6")][number%4]
	var gems = []
	for i in range(5):
		var a = i*TAU/5.0
		var tall = [0.95,0.62,0.78,0.50,0.70][i]
		var gem = model.cone(root,Vector3(cos(a)*0.22,tall*0.45,sin(a)*0.22),0.115,tall,tint.lightened(0.08*(i%3)),Vector3(sin(a)*0.18,0,-cos(a)*0.18))
		gem.mesh.radial_segments = 6
		gem.material_override.roughness = 0.2
		gem.material_override.emission_enabled = true
		gem.material_override.emission = tint
		gems.append(gem)
	model.ellipsoid(root,Vector3(0,0.0,0),Vector3(0.90,0.16,0.90),Color("#a9bfdd"))
	var notes = jet(root,Vector3(0,0.8,0),[Color("#ffffff"),tint,tint],0.8,0.030,16)
	notes.gravity = Vector3(0,0.3,0)
	notes.spread = 70
	o.live = func(x,_d):
		var ringing = 1.0 if world.player_of(x)>=0 else x.shown
		notes.emitting = ringing>0.6
		for i in range(gems.size()):
			gems[i].material_override.emission_energy_multiplier = 0.18+0.35*world.night+ringing*(0.45+0.35*sin(clock*9.0+i*1.6))

func make_iceblock(o: Dictionary, root: Node3D) -> void:
	# Do bloco sai uma escultura, em três sopros: base, corpo e detalhe aceso.
	root.rotation.y = atan2(-o.p.x,-o.p.y)
	model.lumpy(root,Vector3(0,0.08,0),Vector3(0.95,0.30,0.85),Color("#b9d2ea"),Color("#8fb4dc"),Vector3.ZERO,0.03,5.0)
	var glass = func(node: MeshInstance3D) -> MeshInstance3D:
		node.material_override.roughness = 0.12
		node.material_override.emission_enabled = true
		node.material_override.emission = Color("#3f9ae6")
		node.material_override.emission_energy_multiplier = 0.22
		return node
	var ice = Color("#a9dcf7")
	var kind = list.filter(func(x): return x.kind=="iceblock").size()%3
	var one = model.pivot(root,Vector3(0,0.2,0))
	var two = model.pivot(root,Vector3(0,0.2,0))
	var three = model.pivot(root,Vector3(0,0.2,0))
	match kind:
		0:
			# Peixe saltando.
			glass.call(model.cone(one,Vector3(0,0.16,0),0.26,0.36,ice,Vector3.ZERO)).mesh.top_radius = 0.10
			glass.call(model.ellipsoid(two,Vector3(0,0.58,0),Vector3(0.30,0.62,0.34),ice.lightened(0.15),Vector3(0.35,0,0)))
			glass.call(model.ellipsoid(two,Vector3(0,0.86,-0.02),Vector3(0.24,0.28,0.28),ice.lightened(0.25)))
			for side in [-1,1]:
				glass.call(model.ellipsoid(three,Vector3(side*0.20,0.60,0),Vector3(0.28,0.10,0.20),Color("#d6f2ff"),Vector3(0,0,side*0.6)))
				glass.call(model.ellipsoid(three,Vector3(side*0.10,0.26,-0.20),Vector3(0.12,0.30,0.08),Color("#d6f2ff"),Vector3(-0.5,0,side*0.6)))
		1:
			# Espiral de cristais.
			for i in range(7):
				var a = i*0.9
				var part_of = one if i<2 else (two if i<5 else three)
				var gem = glass.call(model.cone(part_of,Vector3(cos(a)*0.20,0.14+i*0.13,sin(a)*0.20),0.13-0.012*i,0.34,ice.lightened(0.05*i),Vector3(sin(a)*0.5,0,-cos(a)*0.5)))
				gem.mesh.radial_segments = 6
		_:
			# Floco de neve em pé.
			glass.call(model.cone(one,Vector3(0,0.14,0),0.20,0.32,ice,Vector3.ZERO)).mesh.top_radius = 0.07
			for i in range(3):
				glass.call(model.ellipsoid(two,Vector3(0,0.66,0),Vector3(0.09,0.86,0.09),ice.lightened(0.2),Vector3(0,0,i*PI/3.0)))
			for i in range(6):
				var a = i*PI/3.0
				glass.call(model.ellipsoid(three,Vector3(sin(a)*0.30,0.66+cos(a)*0.30,0),Vector3(0.24,0.07,0.07),Color("#e6f8ff"),Vector3(0,0,-a)))
	part(o,one,1.0)
	part(o,two,2.0)
	part(o,three,3.0)

# O que rende um tesouro para levar para casa.
const LOOT = ["geode","dune","clam","leafpile","veggie","drift"]
