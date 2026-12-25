extends RefCounted
# A coleção da casa. Cada achado é uma lembrança de verdade: o que é, a cor, quem
# trouxe, quando, de onde e, se foi presente, para quem. Quem gosta de uma coisa
# repara mais nela, então duas casas que começam iguais vão ficando diferentes.
#
# A lista é do jardim (elder.keepsakes) e a ordem dela é o lugar na casa.

const ROOM = 12
# nome com artigo, plural, tamanho e quanto afunda no chão
const KINDS = {
	"frost": {"crystal":["um cristal de gelo","cristais de gelo"],"pinecone":["uma pinha","pinhas"],"rune":["uma pedra de runa","pedras de runa"],"antler":["uma galhada","galhadas"],"feather":["uma pena","penas"]},
	"ember": {"crystal":["um cristal","cristais"],"scale":["uma escama antiga","escamas antigas"],"bone":["um osso antigo","ossos antigos"],"glass":["uma lasca de obsidiana","lascas de obsidiana"],"coin":["uma moeda antiga","moedas antigas"]},
	"spore": {"star":["uma estrela-do-mar","estrelas-do-mar"],"shell":["uma concha","conchas"],"pearl":["uma pérola","pérolas"],"glass":["um vidrinho do mar","vidrinhos do mar"],"coral":["um galhinho de coral","galhinhos de coral"]},
	"moss": {"fruit":["uma fruta","frutas"],"nut":["uma avelã","avelãs"],"leaf":["uma folha dourada","folhas douradas"],"feather":["uma pena","penas"],"pinecone":["uma pinha","pinhas"]},
}
const HUES = {
	"frost": [Color("#9fe6ff"),Color("#c4baff"),Color("#ffd0ea"),Color("#a9f5e2")],
	"ember": [Color("#ff9ab0"),Color("#9fd4ff"),Color("#ffd257"),Color("#b795ff")],
	"spore": [Color("#ffffff"),Color("#ffd7e6"),Color("#fff0a8"),Color("#a8ece4")],
	"moss": [Color("#e2657e"),Color("#f0a04a"),Color("#8f7fe0"),Color("#e8d070")],
}
const FOUND = {"geode":"dentro de uma pedra oca","dune":"cavando um montinho","clam":"dentro de uma ostra","leafpile":"num monte de folhas","veggie":"no meio da horta","drift":"debaixo da neve"}
# Quanto cada achado que ele já trouxe aumenta a vontade de trazer outro igual, e
# quanto pesa o que os outros da casa trouxeram.
const OWN_TASTE = 0.9
const HOUSE_TASTE = 0.15
const HABIT = 3

# ---------------------------------------------------------------- save

static func safe(species: String, value: Variant, old_count: int) -> Array:
	var clean = []
	if value is Array:
		for k in value:
			if clean.size()>=ROOM:
				break
			if not k is Dictionary or not KINDS[species].has(k.get("kind")):
				continue
			var one = {"kind":k["kind"],"hue":whole(k.get("hue"),3),"when":whole(k.get("when"),100000000000)}
			for key in ["by","name","from","to","to_name"]:
				one[key] = k[key] if k.get(key) is String and k[key].length()<=32 else ""
			clean.append(one)
		return clean
	# Até a 0.23.0 só existia a quantidade. Os objetos continuam onde estavam, e de
	# quem trouxe ninguém se lembra: não inventa.
	for i in range(clampi(old_count,0,10)):
		clean.append({"kind":KINDS[species].keys()[0],"hue":i%(4 if species in ["frost","ember"] else 3),"when":0,"by":"","name":"","from":"","to":"","to_name":""})
	return clean

static func whole(n: Variant, most: int) -> int:
	return int(clampf(float(n),0,most)) if n is int or n is float else 0

# ---------------------------------------------------------------- gosto

# De 1 para cima: quanto cada coisa daquele tipo (ou cor) chama a atenção dele.
static func pull(list: Array, soul: String, key: String, what: Variant) -> float:
	var much = 1.0
	for k in list:
		if k[key]==what and k.by!="":
			much += OWN_TASTE if k.by==soul else HOUSE_TASTE
	return much

static func draw(rng: RandomNumberGenerator, options: Array, weight: Callable) -> Variant:
	var total = 0.0
	for o in options:
		total += weight.call(o)
	var at = rng.randf()*total
	for o in options:
		at -= weight.call(o)
		if at<=0.0:
			return o
	return options[-1]

# O tipo de que alguém mais trouxe, se já trouxe bastante para ser gosto.
static func favorite(list: Array, soul: String) -> String:
	var count = {}
	for k in list:
		if k.by==soul:
			count[k.kind] = count.get(k.kind,0)+1
	var best = ""
	for kind in count:
		if count[kind]>=HABIT and count[kind]>count.get(best,0):
			best = kind
	return best

# O que dá a cara da casa: o tipo mais comum, com pelo menos três.
static func emblem(list: Array) -> Dictionary:
	var count = {}
	var best = {}
	for k in list:
		count[k.kind] = count.get(k.kind,0)+1
		if count[k.kind]>=HABIT and count[k.kind]>count.get(best.get("kind",""),0):
			best = k
	return best

# Casa vazia enche depressa; casa cheia muda bem devagar.
static func chance(list: Array) -> float:
	return 0.2*pow(0.82,list.size())

# to: para quem é, se for presente. Aí vale o gosto de quem vai receber.
static func find(rng: RandomNumberGenerator, species: String, list: Array, by: RefCounted, from: String, to: RefCounted = null) -> Dictionary:
	var eye: String = (to if to else by).soul
	return {"kind":draw(rng,KINDS[species].keys(),func(k): return pull(list,eye,"kind",k)),"hue":draw(rng,[0,1,2,3],func(h): return pull(list,eye,"hue",h)),
		"when":int(Time.get_unix_time_from_system()),"by":by.soul,"name":by.pet_name,"from":from,"to":to.soul if to else "","to_name":to.pet_name if to else ""}

# Guarda na casa. Com ela cheia, dá lugar à novidade o mais antigo dos repetidos: nunca
# um presente, e o único do seu tipo só em último caso, para a casa não virar depósito de
# uma coisa só. Devolve o que saiu, ou nada; {"kept":false} se tudo ali é presente.
static func keep(list: Array, one: Dictionary) -> Dictionary:
	if list.size()<ROOM:
		list.append(one)
		return {}
	var worst = -1
	var least = INF
	for i in range(list.size()):
		var k = list[i]
		if k.to!="":
			continue
		var alone = list.filter(func(x): return x.kind==k.kind).size()==1
		var worth = k.when+i*0.001+(1e12 if alone else 0.0)
		if worth<least:
			least = worth
			worst = i
	if worst<0:
		return {"kept":false}
	var out = list[worst]
	list[worst] = one
	return out

# ---------------------------------------------------------------- a história

static func title(species: String, kind: String) -> String:
	return KINDS[species][kind][0]

static func plural(species: String, kind: String) -> String:
	return KINDS[species][kind][1]

static func ago(when: int, now: float) -> String:
	var days = int(maxf(0.0,now-when)/86400.0)
	return "hoje" if days<1 else "ontem" if days<2 else "há %d dias" % days

# O nome de agora, se ainda mora aqui; senão, o que tinha na época.
static func called(soul: String, then: String, family: Array) -> String:
	for s in family:
		if s.soul==soul:
			return s.pet_name
	return then if then!="" else "alguém"

static func story(species: String, k: Dictionary, family: Array, now: float) -> String:
	var what = title(species,k.kind)
	if k.by=="":
		return what[0].to_upper()+what.substr(1)+". Está aqui faz tanto tempo que ninguém lembra quem trouxe."
	var who = called(k.by,k.name,family)
	var text = "%s trouxe %s %s." % [who,what,ago(k.when,now)]
	if k.to!="":
		text = "Presente de %s para %s: %s, %s." % [who,called(k.to,k.to_name,family),what,ago(k.when,now)]
	return text+(" Achou "+FOUND[k.from]+"." if FOUND.has(k.from) else "")

# ---------------------------------------------------------------- a forma
# Uma malha só por objeto, com a cor nos vértices; o material dá o tom.

static func ball(size: Vector3, at: Vector3 = Vector3.ZERO, turn: Vector3 = Vector3.ZERO, col: Color = Color.WHITE) -> Array:
	var m = SphereMesh.new()
	m.radius = 0.5
	m.height = 1.0
	m.radial_segments = 12
	m.rings = 7
	return [m,Transform3D(Basis.from_euler(turn).scaled_local(size),at),col]

static func tube(low: float, high: float, tall: float, at: Vector3, turn: Vector3 = Vector3.ZERO, col: Color = Color.WHITE, sides: int = 8) -> Array:
	var m = CylinderMesh.new()
	m.bottom_radius = low
	m.top_radius = high
	m.height = tall
	m.radial_segments = sides
	m.rings = 1
	return [m,Transform3D(Basis.from_euler(turn),at),col]

static func fuse(parts: Array) -> ArrayMesh:
	var verts = PackedVector3Array()
	var normals = PackedVector3Array()
	var colors = PackedColorArray()
	var index = PackedInt32Array()
	for part in parts:
		var a = part[0].get_mesh_arrays()
		var first = verts.size()
		var turn: Basis = part[1].basis.inverse().transposed()
		for i in range(a[Mesh.ARRAY_VERTEX].size()):
			verts.append(part[1]*a[Mesh.ARRAY_VERTEX][i])
			normals.append((turn*a[Mesh.ARRAY_NORMAL][i]).normalized())
			colors.append(part[2])
		for i in a[Mesh.ARRAY_INDEX]:
			index.append(first+i)
	var arrays = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

# [malha, escala, quanto a cor da vez tinge (0 a 1), brilho]
static func shape(kind: String) -> Array:
	match kind:
		"crystal":
			return [load("res://models/crystal.res"),0.30,1.0,0.0]
		"star":
			return [load("res://models/star.res"),0.85,1.0,0.0]
		"fruit":
			return [fuse([ball(Vector3(0.20,0.19,0.20),Vector3(0,0.09,0)),tube(0.010,0.008,0.07,Vector3(0.01,0.20,0),Vector3(0,0,-0.2),Color("#6b4a2c")),ball(Vector3(0.09,0.02,0.05),Vector3(0.05,0.22,0),Vector3(0,0,0.4),Color("#7fbf5a"))]),1.0,1.0,0.0]
		"pinecone":
			var parts = [ball(Vector3(0.15,0.25,0.15),Vector3(0,0.14,0),Vector3.ZERO,Color("#6e4a30"))]
			for ring in range(5):
				for i in range(7):
					var a = (i+ring*0.5)*TAU/7.0
					var wide = [0.085,0.095,0.085,0.065,0.038][ring]
					parts.append(ball(Vector3(0.065,0.022,0.075),Vector3(sin(a)*wide,0.06+ring*0.045,cos(a)*wide),Vector3(-0.5,a,0),Color("#a87850").lightened(0.06*ring)))
			return [fuse(parts),1.0,0.18,0.0]
		"rune":
			var ink = Color(0.35,0.75,1.0)
			return [fuse([ball(Vector3(0.24,0.34,0.11),Vector3(0,0.15,0),Vector3(-0.18,0,0),Color("#8593ab")),
				ball(Vector3(0.022,0.17,0.02),Vector3(0,0.165,0.050),Vector3(-0.18,0,0),ink),ball(Vector3(0.022,0.10,0.02),Vector3(0.028,0.20,0.043),Vector3(-0.18,0,0.8),ink),ball(Vector3(0.022,0.10,0.02),Vector3(-0.028,0.14,0.053),Vector3(-0.18,0,0.8),ink)]),1.0,0.45,0.0]
		"antler":
			var horn = Color("#e6d6bd")
			var parts = []
			for i in range(5):
				var a = i*0.30
				parts.append(tube(0.026-0.003*i,0.023-0.003*i,0.10,Vector3(-0.12+i*0.055,0.05+0.075*i-0.004*i*i,0),Vector3(0,0,-0.95+a*0.6),horn.lightened(0.06*i)))
			for i in range(3):
				parts.append(tube(0.017,0.004,0.13,Vector3(-0.07+i*0.075,0.16+0.065*i,0.02),Vector3(0.25,0,0.25-0.12*i),horn.lightened(0.15)))
			return [fuse(parts),1.05,0.15,0.0]
		"feather":
			var parts = [tube(0.007,0.004,0.36,Vector3(0,0.17,0),Vector3(0,0,-0.35),Color("#fff8ea"))]
			for i in range(9):
				var k = i/8.0
				var wide = 0.085*sin(0.35+k*2.6)+0.015
				for side in [-1,1]:
					var along = Vector3(sin(0.35),cos(0.35),0)*(-0.09+k*0.25)
					parts.append(ball(Vector3(wide,0.05,0.012),Vector3(0,0.17,0)+along+Vector3(side*wide*0.42,0.012,0),Vector3(0,0,side*0.75-0.35),Color.WHITE.darkened(0.16*(i%2))))
			return [fuse(parts),1.0,0.9,0.0]
		"scale":
			var parts = []
			for i in range(3):
				parts.append(ball(Vector3(0.26-0.05*i,0.30-0.05*i,0.045),Vector3(0,0.13+0.012*i,0.016*i),Vector3(-0.45,0,0),Color(0.70,0.45,0.42).lightened(0.18*i)))
			return [fuse(parts),1.0,0.6,0.0]
		"bone":
			var ivory = Color("#efe3cb")
			return [fuse([tube(0.030,0.030,0.24,Vector3(0,0.05,0),Vector3(0,0.3,PI/2),ivory),ball(Vector3.ONE*0.085,Vector3(-0.12,0.055,0.075),Vector3.ZERO,ivory),ball(Vector3.ONE*0.085,Vector3(-0.12,0.055,0.0),Vector3.ZERO,ivory),
				ball(Vector3.ONE*0.085,Vector3(0.12,0.055,0.0),Vector3.ZERO,ivory),ball(Vector3.ONE*0.085,Vector3(0.12,0.055,-0.075),Vector3.ZERO,ivory)]),1.15,0.12,0.0]
		"glass":
			return [fuse([tube(0.09,0.03,0.20,Vector3(0,0.10,0),Vector3(0.12,0,0.25),Color.WHITE,5),tube(0.055,0.012,0.15,Vector3(0.08,0.06,0.03),Vector3(0.3,0.6,-0.5),Color.WHITE.darkened(0.15),5)]),1.0,1.0,1.0]
		"coin":
			var gold = Color("#f2c04a")
			return [fuse([tube(0.085,0.085,0.022,Vector3(0,0.012,0),Vector3.ZERO,gold.darkened(0.15),16),tube(0.085,0.085,0.022,Vector3(0.03,0.035,0.02),Vector3.ZERO,gold,16),
				tube(0.085,0.085,0.022,Vector3(-0.03,0.105,-0.02),Vector3(1.25,0.3,0),gold.lightened(0.12),16),tube(0.050,0.050,0.028,Vector3(-0.03,0.105,-0.02),Vector3(1.25,0.3,0),gold.darkened(0.2),12)]),1.15,0.12,1.0]
		"shell":
			var parts = []
			for i in range(7):
				var a = (i-3)*0.27
				parts.append(ball(Vector3(0.060,0.24,0.07),Vector3(sin(a)*0.10,0.03+cos(a)*0.11,0.0),Vector3(-0.35,0,-a),Color.WHITE.darkened(0.13*(i%2))))
			parts.append(ball(Vector3(0.12,0.05,0.07),Vector3(0,0.025,0.02),Vector3.ZERO,Color.WHITE.darkened(0.1)))
			return [fuse(parts),1.1,1.0,0.0]
		"pearl":
			return [fuse([ball(Vector3(0.24,0.06,0.20),Vector3(0,0.03,0),Vector3.ZERO,Color("#b9a08c")),ball(Vector3.ONE*0.13,Vector3(0,0.10,0))]),1.1,0.6,1.0]
		"coral":
			var parts = []
			for i in range(6):
				var a = i*TAU/6.0
				var lean = 0.0 if i==0 else 0.55
				parts.append(tube(0.026,0.018,0.20 if i==0 else 0.15,Vector3(sin(a)*lean*0.08,0.10+0.02*(i%2),cos(a)*lean*0.08),Vector3(cos(a)*lean,0,-sin(a)*lean)))
				parts.append(ball(Vector3.ONE*0.048,Vector3(sin(a)*lean*0.15,0.20 if i==0 else 0.17+0.02*(i%2),cos(a)*lean*0.15),Vector3.ZERO,Color.WHITE.lightened(0.2)))
			return [fuse(parts),1.0,1.0,0.0]
		"nut":
			return [fuse([ball(Vector3(0.17,0.17,0.17),Vector3(0,0.085,0),Vector3.ZERO,Color("#a9713d")),ball(Vector3(0.18,0.09,0.18),Vector3(0,0.13,0),Vector3.ZERO,Color("#7c5530")),tube(0.012,0.006,0.05,Vector3(0,0.19,0),Vector3.ZERO,Color("#5f4024"))]),1.0,0.12,0.0]
	# Folha dourada.
	var leaf = [tube(0.007,0.005,0.13,Vector3(0,0.05,0),Vector3(0,0,0.15),Color("#8a5f2c"))]
	for i in range(5):
		var a = (i-2)*0.62
		leaf.append(ball(Vector3(0.085,0.20-0.02*absi(i-2),0.018),Vector3(-sin(a)*0.075,0.13+cos(a)*0.075,0.004*i),Vector3(-0.15,0,a),Color("#f0bf4e").lightened(0.06*(i%2))))
	return [fuse(leaf),1.0,0.22,0.0]

static var shapes: Dictionary = {}

static func build(world: Node3D, k: Dictionary) -> MeshInstance3D:
	if not shapes.has(k.kind):
		shapes[k.kind] = shape(k.kind)
	var how = shapes[k.kind]
	var item = MeshInstance3D.new()
	item.mesh = how[0]
	var mat = world.clear_view(world.model.painted())
	var tint: Color = Color("#4a3f5c") if k.kind=="glass" and world.id=="ember" else HUES[world.id][k.hue]
	mat.albedo_color = Color.WHITE.lerp(tint,how[2])
	if how[3]>0.0:
		mat.roughness = 0.18
	item.material_override = mat
	item.scale = Vector3.ONE*how[1]*1.25
	return item
