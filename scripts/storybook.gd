extends RefCounted
# O livrinho: o que cada um fez, com dia e hora. É uma lista por mundo, da mais antiga
# para a mais nova, guardada em collection.gd. A autoria fica no identificador (soul), e
# o nome só é escolhido na hora de ler: quem muda de nome muda também no passado.
#
# "{com}" no texto é o nome de quem estava junto.

# Coisa pequena tem teto: sai a mais antiga. O que está em FOREVER nunca sai.
# 150 dão uns dois dias de quem joga bastante (74 a 92 linhas por hora em cada mundo).
const SMALL = 150
const FOREVER = ["chegou","ovo","nasceu","cresceu","descoberta","laço","marco"]
const ONCE = ["descoberta","laço","marco"]
# O tipo diz o desenho (glyph.gd) e se merece destaque na lista.
const KINDS = {"chegou":"home","ovo":"egg","nasceu":"egg","cresceu":"star","descoberta":"star","laço":"heart","marco":"star","inventou":"idea","dominou":"star","brincar":"ball","junto":"heart","casa":"home","comida":"food","plantar":"leaf","bicho":"paw"}
const PROUD = ["chegou","ovo","nasceu","cresceu","descoberta","laço","marco","dominou"]
# Repetição só junta se for perto uma da outra.
const NEAR = 6*3600
# Só contra save estragado: nenhuma vida chega perto disto.
const CEILING = 600

static func event(kind: String, words: String, thing: String, who: RefCounted, with: RefCounted = null, when: int = -1, more: String = "") -> Dictionary:
	return {"kind":kind,"text":fact(words),"more":more,"thing":thing,"who":who.soul if who else "","name":who.pet_name if who else "","with":with.soul if with else "","with_name":with.pet_name if with else "","when":when if when>=0 else int(Time.get_unix_time_from_system()),"times":1}

# A fala na tela é animada; no livrinho fica só o fato.
static func fact(words: String) -> String:
	for stop in [". ","! "]:
		if words.contains(stop):
			words = words.left(words.find(stop))
	return words.rstrip(".!")

static func add(list: Array, e: Dictionary) -> void:
	# A mesma coisa, de quem já a fez há pouco, no mesmo dia: soma e sobe na lista. Com três
	# moradores as repetições se intercalam, e só juntar a linha vizinha não bastava.
	if not e.kind in FOREVER:
		for i in range(list.size()-1,-1,-1):
			var o: Dictionary = list[i]
			if absi(e.when-o.when)<NEAR and days(e.when)==days(o.when) and ["kind","text","more","thing","who","with"].all(func(k): return o[k]==e[k]):
				list.remove_at(i)
				o.times += e.times
				o.when = e.when
				list.append(o)
				return
	# Uma descoberta, um laço e um marco só acontecem uma vez para cada um.
	if e.kind in ONCE and list.any(func(o): return ["kind","text","who","with"].all(func(k): return o[k]==e[k])):
		return
	list.append(e)
	trim(list)

static func trim(list: Array) -> void:
	var extra = list.filter(func(e): return not e.kind in FOREVER).size()-SMALL
	var i = 0
	while extra>0 and i<list.size():
		if list[i].kind in FOREVER:
			i += 1
		else:
			list.remove_at(i)
			extra -= 1

static func called(soul: String, then: String, family: Array) -> String:
	for s in family:
		if s.soul==soul:
			return s.pet_name
	return then if then!="" else "alguém"

static func line(e: Dictionary, family: Array) -> String:
	# Troca antes de pôr o nome de quem fez: nome é livre e pode ter qualquer coisa dentro.
	var words: String = e.text
	if e.with!="" or e.with_name!="":
		words = words.replace("{com}",called(e.with,e.with_name,family))
	if e.who!="" or e.name!="":
		words = called(e.who,e.name,family)+" "+words
	return words+(" %d vezes" % e.times if e.times>1 else "")

# ---------------------------------------------------------------- dia e hora

static func here(when: int) -> int:
	return when+int(Time.get_time_zone_from_system().bias)*60

static func days(when: int) -> int:
	return floori(here(when)/86400.0)

static func day(when: int, now: float) -> String:
	var gone = days(int(now))-days(when)
	return "Hoje" if gone<=0 else "Ontem" if gone==1 else "Antes disso"

static func clock(when: int, now: float) -> String:
	var t = Time.get_datetime_dict_from_unix_time(here(when))
	return "%02d/%02d" % [t.day,t.month] if day(when,now)=="Antes disso" else "%02d:%02d" % [t.hour,t.minute]

static func date(when: int) -> String:
	var t = Time.get_datetime_dict_from_unix_time(here(when))
	return "%02d/%02d/%d, %02d:%02d" % [t.day,t.month,t.year,t.hour,t.minute]

# ---------------------------------------------------------------- save

# No save vai só o que tem conteúdo: com tudo, gravar custava o triplo.
static func lean(list: Array) -> Array:
	return list.map(func(e):
		var one = {"kind":e.kind,"text":e.text,"when":e.when}
		for key in ["more","thing","who","name","with","with_name"]:
			if e[key]!="":
				one[key] = e[key]
		if e.times>1:
			one["times"] = e.times
		return one)

static func safe(value: Variant) -> Array:
	var clean = []
	if not value is Array:
		return clean
	for e in value.slice(-CEILING):
		if not e is Dictionary or not e.get("kind") is String or not KINDS.has(e["kind"]) or not e.get("text") is String or e["text"]=="" or not (e.get("when") is float or e.get("when") is int):
			continue
		var one = {}
		for key in [["kind",16],["text",120],["more",120],["thing",40],["who",32],["name",20],["with",32],["with_name",20]]:
			one[key[0]] = e[key[0]].left(key[1]) if e.get(key[0]) is String else ""
		one["when"] = int(clampf(float(e["when"]),0.0,1e11))
		one["times"] = int(clampf(float(e["times"]),1.0,9999.0)) if e.get("times") is float or e.get("times") is int else 1
		clean.append(one)
	trim(clean)
	return clean
