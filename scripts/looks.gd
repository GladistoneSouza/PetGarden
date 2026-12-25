extends RefCounted
# A aparência de cada indivíduo. Só muda como ele é visto: ninguém fica mais forte,
# mais rápido ou mais esperto por ser raro (docs/vida.md, "Família").
# Sem genética por enquanto: um sorteio no ovo, puxando um pouco para os dois mais velhos.

const NORMAL = 0
const UNUSUAL = 1
const RARE = 2
# Cabem poucos por ilha, então o raro precisa aparecer de vez em quando.
const CHANCE = [0.62,0.24,0.14]
const RARITY = ["comum","incomum","raro"]
# hue: gira a cor (radianos); sat e val: força e brilho; wash e much: cor que toma conta;
# rune, fire: luz das runas e das labaredas; eyes: íris; bits: o que brota no corpo.
const BREEDS = {
	"ember":{
		"par":{"title":"brasa clara","hue":0.42,"sat":0.95,"val":1.12,"eyes":[Color("#a8f070"),Color("#2f8a4a")]},
		"ouro":{"title":"dourado","rarity":1,"wash":Color("#f2b640"),"much":0.75,"rune":Color("#fff0a0"),"eyes":[Color("#7ff0d0"),Color("#1f7f86")]},
		"vinho":{"title":"cor de vinho","rarity":1,"wash":Color("#a5305c"),"much":0.70,"rune":Color("#ff8ac0"),"eyes":[Color("#ffc8e0"),Color("#b03a74")]},
		"obsidiana":{"title":"de obsidiana","rarity":2,"wash":Color("#39365a"),"much":0.94,"rune":Color("#39b8ff"),"fire":Color("#2f7bff"),"eyes":[Color("#d58cff"),Color("#5a2fc0")],"bits":Color("#7fb8ff")},
		"porcelana":{"title":"de porcelana","rarity":2,"wash":Color("#fff1e2"),"much":0.86,"rune":Color("#1fd6c8"),"fire":Color("#18c4b8"),"eyes":[Color("#ffb05a"),Color("#a8452a")],"bits":Color("#9ff0e6")}},
	"spore":{
		"par":{"title":"azul da lagoa","hue":-0.62,"sat":0.95,"val":1.05,"eyes":[Color("#7fe0ff"),Color("#2a5fb0")]},
		"jade":{"title":"de jade","rarity":1,"wash":Color("#5fc79a"),"much":0.75,"rune":Color("#fff09a"),"eyes":[Color("#ffe07a"),Color("#a8702a")]},
		"coral":{"title":"de coral","rarity":1,"wash":Color("#ff9a8c"),"much":0.75,"rune":Color("#fff3d0"),"eyes":[Color("#8fe8ff"),Color("#2f7fb0")]},
		"abissal":{"title":"das profundezas","rarity":2,"wash":Color("#2b3f7d"),"much":0.92,"rune":Color("#35ffd0"),"eyes":[Color("#7dffe0"),Color("#137a8a")],"bits":Color("#7fffe8")},
		"perola":{"title":"de pérola","rarity":2,"wash":Color("#fbeef6"),"much":0.85,"rune":Color("#ffb92e"),"eyes":[Color("#ff9ad0"),Color("#9a3a80")],"bits":Color("#ffe2a0")}},
	"moss":{
		"par":{"title":"verde-oliva","hue":-0.95,"sat":0.85,"val":1.12,"eyes":[Color("#ffc65a"),Color("#a8622a")]},
		"outono":{"title":"de outono","rarity":1,"wash":Color("#dd8a3e"),"much":0.78,"rune":Color("#fff0a0"),"eyes":[Color("#ffe07a"),Color("#9a5a1c")]},
		"cerejeira":{"title":"de cerejeira","rarity":1,"wash":Color("#f2a6bf"),"much":0.76,"rune":Color("#fffbe0"),"eyes":[Color("#a8e87a"),Color("#3f7a3a")]},
		"luar":{"title":"do luar","rarity":2,"wash":Color("#dfe8ee"),"much":0.88,"rune":Color("#5ab8ff"),"eyes":[Color("#9fd8ff"),Color("#3a62b8")],"bits":Color("#cfe6ff")},
		"noturno":{"title":"da mata noturna","rarity":2,"wash":Color("#4b3a78"),"much":0.90,"rune":Color("#8dff5a"),"eyes":[Color("#c8ff7a"),Color("#3f8a2c")],"bits":Color("#c9ff9a")}},
	"frost":{
		"par":{"title":"lavanda","hue":0.38,"sat":1.55,"val":0.88,"eyes":[Color("#ffd27a"),Color("#b0702a")]},
		"ametista":{"title":"de ametista","rarity":1,"wash":Color("#8f6fe0"),"much":0.82,"rune":Color("#ffc0f4"),"eyes":[Color("#e0a8ff"),Color("#7a3ac0")]},
		"menta":{"title":"de menta","rarity":1,"wash":Color("#a9ecd2"),"much":0.75,"rune":Color("#12b89a"),"eyes":[Color("#8ff5d8"),Color("#1f8a7a")]},
		"polar":{"title":"da noite polar","rarity":2,"wash":Color("#34407a"),"much":0.90,"rune":Color("#4dffb0"),"eyes":[Color("#8affc8"),Color("#1f9a7a")],"bits":Color("#9affd8")},
		"alvorada":{"title":"da alvorada","rarity":2,"wash":Color("#ffc2ae"),"much":0.84,"rune":Color("#ff5a7a"),"eyes":[Color("#ffd27a"),Color("#c0563a")],"bits":Color("#ffc8d0")}},
}
const LUMA = Vector3(0.30,0.59,0.11)

static func breed(species: String, look: Dictionary) -> Dictionary:
	return BREEDS[species].get(look.get("breed",""),{})

static func rarity(species: String, look: Dictionary) -> int:
	return int(breed(species,look).get("rarity",NORMAL))

static func title(species: String, look: Dictionary) -> String:
	return breed(species,look).get("title","")

# A cor dos olhos em palavras. EYES são os da espécie, os mesmos de pet_model.gd.
const EYES = {"spore":Color("#b06be8"),"ember":Color("#ffc21f"),"moss":Color("#b5dc3c"),"frost":Color("#7cc4ff")}

static func eyes(species: String, look: Dictionary) -> String:
	var turn: float = breed(species,look).get("eyes",[EYES[species]])[0].h*360.0
	for name_of in [[36,"Âmbar"],[65,"Dourados"],[140,"Verdes"],[185,"Verde-água"],[250,"Azuis"],[315,"Violeta"]]:
		if turn<name_of[0]:
			return name_of[1]
	return "Cor-de-rosa"

# A receita da cor numa matriz só: serve ao shader da pele e às cores feitas em código.
static func dye(species: String, look: Dictionary) -> Basis:
	var b = breed(species,look)
	var turn = float(b.get("hue",0.0))+float(look.get("hue",0.0))
	var sat = float(b.get("sat",1.0))
	var val = float(b.get("val",1.0))*float(look.get("light",1.0))
	var c = cos(turn)
	var s = sin(turn)/sqrt(3.0)
	var third = (1.0-c)/3.0
	# Giro em volta do cinza: o claro continua claro.
	var spin = Basis(Vector3(c+third,third+s,third-s),Vector3(third-s,c+third,third+s),Vector3(third+s,third-s,c+third))
	var grey = Basis(Vector3.ONE*LUMA.x,Vector3.ONE*LUMA.y,Vector3.ONE*LUMA.z)
	var full = mix(grey*spin,spin,sat)
	if b.has("wash"):
		# Lava pela claridade: sombra e barriga clara continuam se lendo.
		var w: Color = b.wash
		var tint = Vector3(w.r,w.g,w.b)*1.45
		full = mix(full,Basis(tint*LUMA.x,tint*LUMA.y,tint*LUMA.z),b.much)
	return Basis(full.x*val,full.y*val,full.z*val)

static func mix(a: Basis, b: Basis, k: float) -> Basis:
	return Basis(a.x.lerp(b.x,k),a.y.lerp(b.y,k),a.z.lerp(b.z,k))

static func dyed(m: Basis, c: Color) -> Color:
	var v = m*Vector3(c.r,c.g,c.b)
	return Color(clampf(v.x,0.0,1.0),clampf(v.y,0.0,1.0),clampf(v.z,0.0,1.0),c.a)

# Quem chega para morar junto: mesma espécie, outra cor, outros olhos.
static func companion(rng: RandomNumberGenerator, sex: String) -> Dictionary:
	return {"breed":"par","hue":rng.randf_range(-0.10,0.10),"light":rng.randf_range(0.97,1.05),"size":0.95 if sex=="f" else 1.05,"horn":0.86 if sex=="f" else 1.10}

static func newborn(rng: RandomNumberGenerator, species: String, a: Dictionary, b: Dictionary) -> Dictionary:
	var roll = rng.randf()
	var luck = NORMAL if roll<CHANCE[0] else (UNUSUAL if roll<CHANCE[0]+CHANCE[1] else RARE)
	var from = a if rng.randf()<0.5 else b
	var look = {"breed":from.get("breed","") if luck==NORMAL else "","hue":0.0,"light":1.0}
	if luck!=NORMAL:
		var pool = BREEDS[species].keys().filter(func(k): return BREEDS[species][k].get("rarity",0)==luck)
		look.breed = pool[rng.randi()%pool.size()]
	else:
		# Um tom entre os dois, para não sair cópia de ninguém.
		look.hue = (float(breed(species,b).get("hue",0.0))*(1.0 if from==a else -1.0))*rng.randf_range(0.15,0.55)
		look.light = rng.randf_range(0.95,1.08)
	look["size"] = rng.randf_range(0.95,1.05)
	look["horn"] = lerpf(float(a.get("horn",1.0)),float(b.get("horn",1.0)),rng.randf())*rng.randf_range(0.94,1.08)
	return look

static func safe(species: String, value: Variant) -> Dictionary:
	if not value is Dictionary or value.is_empty():
		return {}
	var name = value.get("breed","")
	var look = {"breed":name if name is String and BREEDS[species].has(name) else ""}
	for key in [["hue",0.0,-3.2,3.2],["light",1.0,0.7,1.3],["size",1.0,0.8,1.2],["horn",1.0,0.6,1.3]]:
		var n = value.get(key[0])
		look[key[0]] = clampf(float(n),key[2],key[3]) if n is float or n is int else key[1]
	return look
