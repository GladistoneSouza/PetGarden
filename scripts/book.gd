extends Button
# O livrinho aberto, por cima do mundo: Histórico, Família e Jeito de ser.
# Ele só lê. O que aconteceu está em storybook.gd, a família em collection.gd, e os
# estados continuam nos bichinhos. O próprio nó é o véu: tocar fora da folha fecha.

const Storybook = preload("res://scripts/storybook.gd")
const Invention = preload("res://scripts/invention.gd")
const World = preload("res://scripts/world.gd")
const Glyph = preload("res://scripts/glyph.gd")
const Face = preload("res://scripts/face.gd")
const Domestic = preload("res://scripts/domestic.gd")
const INK = Color("#3b3654")
const MUTED = Color("#766f8f")
const CREAM = Color("#f6f1ea")
const PAPER = Color("#fffdf9")
const LILAC = Color("#d9c8f0")
const PALE = Color("#e9e0f5")
const ACCENT = Color("#8f6fd0")
const TITLES = {"spore":"Livrinho da lagoa","ember":"Livrinho da montanha","moss":"Livrinho da floresta","frost":"Livrinho do vale"}
const TABS = {"history":"Histórico","family":"Família","ways":"Jeito de ser"}
const BORN_MORE = {"curious":["Curioso","Curiosa"],"brave":["Corajoso","Corajosa"],"social":["Carinhoso","Carinhosa"],"playful":["Brincalhão","Brincalhona"]}

# main.gd: de lá vêm as peças de interface, os mundos e o campo do nome.
var app: Control
var id: String = ""
var tab: String = ""
var page: VBoxContainer
var scroll: ScrollContainer
var heads: Dictionary = {}
var chips: HBoxContainer
var tags: Dictionary = {}
# De quem é o histórico ("" é de todos) e de quem é a ficha aberta, pelo identificador.
var filter: String = ""
var shown: String = ""
# Quantas linhas do histórico estão na página: o resto entra quando pedirem.
const LINES = 50
var upto: int = LINES

func _init(screen: Control, first: String) -> void:
	app = screen
	id = app.open_id
	shown = app.worlds[id].state.soul
	flat = true
	focus_mode = Control.FOCUS_NONE
	add_theme_stylebox_override("focus",StyleBoxEmpty.new())
	var veil = ColorRect.new()
	veil.color = Color(0.2,0.18,0.32,0.45)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(app.full(veil))
	var side = app.margins(14)
	for edge in ["margin_top","margin_bottom"]:
		side.add_theme_constant_override(edge,app.habitat_margin.get_theme_constant(edge))
	add_child(app.full(side))
	var sheet = PanelContainer.new()
	sheet.add_theme_stylebox_override("panel",app.box(CREAM,26,0))
	side.add_child(sheet)
	var column = VBoxContainer.new()
	column.add_theme_constant_override("separation",0)
	sheet.add_child(column)
	var top = padded(column,22,14,14,0)
	var title = app.label(Domestic.who(id).book if Domestic.is_pet(id) else TITLES[id],25,INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	var shut = Button.new()
	shut.flat = true
	shut.focus_mode = Control.FOCUS_NONE
	shut.custom_minimum_size = Vector2(52,52)
	shut.add_child(app.full(Glyph.new("close")))
	shut.pressed.connect(func(): pressed.emit())
	top.add_child(shut)
	var bar = padded(column,22,0,22,0)
	bar.add_theme_constant_override("separation",26)
	for key in TABS:
		var b = Button.new()
		b.text = "Ficha" if key=="family" and Domestic.is_pet(id) else TABS[key]
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size.y = 50
		b.add_theme_font_size_override("font_size",18)
		b.pressed.connect(func(): app.sounds.play("tap"); turn(key))
		bar.add_child(b)
		heads[key] = b
	var rule = ColorRect.new()
	rule.color = Color("#ddd4ea")
	rule.custom_minimum_size.y = 2
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(rule)
	chips = padded(column,18,12,18,2)
	chips.add_theme_constant_override("separation",8)
	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.scroll_deadzone = 10
	column.add_child(scroll)
	turn(first)

# Uma linha com margens: esquerda, cima, direita, baixo.
func padded(parent: Control, left: int, up: int, right: int, down: int) -> HBoxContainer:
	var m = MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_PASS
	for edge in [["left",left],["top",up],["right",right],["bottom",down]]:
		m.add_theme_constant_override("margin_"+edge[0],edge[1])
	parent.add_child(m)
	var row = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	m.add_child(row)
	return row

func turn(to: String) -> void:
	# O campo do nome é um só e mora na tela: volta para lá antes de a página sumir.
	app.stow_name()
	var stay = scroll.scroll_vertical if to==tab else 0
	if to!=tab:
		upto = LINES
	tab = to
	for key in heads:
		var on = key==tab
		var under = StyleBoxFlat.new()
		under.bg_color = Color(0,0,0,0)
		under.border_color = ACCENT if on else Color(0,0,0,0)
		under.border_width_bottom = 3
		for state in ["normal","hover","pressed","focus","hover_pressed"]:
			heads[key].add_theme_stylebox_override(state,under)
		for tone in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_focus_color"]:
			heads[key].add_theme_color_override(tone,INK if on else MUTED)
	for old in scroll.get_children():
		scroll.remove_child(old)
		old.queue_free()
	var m = app.margins(18)
	m.mouse_filter = Control.MOUSE_FILTER_PASS
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.add_theme_constant_override("margin_top",10)
	scroll.add_child(m)
	page = VBoxContainer.new()
	page.mouse_filter = Control.MOUSE_FILTER_PASS
	page.add_theme_constant_override("separation",8)
	m.add_child(page)
	fill_chips()
	match tab:
		"history": write_history()
		"family": write_family()
		"ways": write_ways()
	scroll.set_deferred("scroll_vertical",stay)

func family() -> Array:
	return app.collection.family(id)

# O nome mudou com o livrinho aberto.
func new_names() -> void:
	for s in family():
		if tags.has(s.soul):
			tags[s.soul].text = s.pet_name

# Alguém fez algo agora: aparece na hora, se você está no alto do histórico.
func news() -> void:
	if tab=="history" and scroll.scroll_vertical==0:
		turn(tab)

# ---------------------------------------------------------------- peças

func words(text: String, px: int, col: Color = INK, bold: bool = false) -> Label:
	var l = app.label(text,px,col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if bold:
		l.add_theme_font_override("font",app.strong)
	return l

func card(parent: Control, pad: int = 14) -> VBoxContainer:
	var p = PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel",app.box(PAPER,20,pad))
	parent.add_child(p)
	var inside = VBoxContainer.new()
	inside.mouse_filter = Control.MOUSE_FILTER_PASS
	inside.add_theme_constant_override("separation",6)
	p.add_child(inside)
	return inside

func wide_button(text: String, does: Callable) -> Button:
	var b = Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = 48
	b.add_theme_font_size_override("font_size",15)
	app.skin(b,PALE,16)
	b.pressed.connect(func(): app.sounds.play("tap"); does.call())
	return b

func chip(text: String, key: String, on: bool, does: Callable) -> void:
	var b = Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.custom_minimum_size = Vector2(0,48)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_stretch_ratio = clampf(text.length(),5.0,12.0)
	b.add_theme_font_size_override("font_size",16)
	app.skin(b,LILAC if on else PALE,24)
	b.pressed.connect(func(): app.sounds.play("tap"); does.call())
	chips.add_child(b)
	tags[key] = b

func fill_chips() -> void:
	tags.clear()
	for old in chips.get_children():
		chips.remove_child(old)
		old.queue_free()
	var all = family()
	var world = app.worlds[id]
	chips.get_parent().visible = tab=="history" or (tab=="ways" and all.size()>1)
	if tab=="history":
		chip("Todos","",filter=="",func(): filter = ""; upto = LINES; turn(tab))
		for s in all:
			chip(s.pet_name,s.soul,filter==s.soul,func(): filter = s.soul; upto = LINES; turn(tab))
	elif tab=="ways":
		for i in range(all.size()):
			chip(all[i].pet_name,all[i].soul,i==world.chosen,func(): app.pick(i); turn(tab))

# ---------------------------------------------------------------- histórico

func write_history() -> void:
	var now = Time.get_unix_time_from_system()
	var list: Array = app.collection.books[id].filter(func(e): return filter=="" or filter in [e.who,e.with])
	if list.is_empty():
		page.add_child(words("Ainda não há nada escrito aqui. O livrinho guarda o que acontecer daqui para a frente; o que veio antes dele não ficou registrado.",16,MUTED))
		return
	var day = ""
	for i in range(list.size()-1,maxi(-1,list.size()-1-upto),-1):
		var e: Dictionary = list[i]
		var today = Storybook.day(e.when,now)
		if today!=day:
			day = today
			page.add_child(words(day,16,MUTED,true))
		write_event(e,now)
	if list.size()>upto:
		var more = wide_button("Mostrar mais antigos",func(): upto += LINES; turn(tab))
		more.set_meta("more",true)
		page.add_child(more)

# O desenho pequeno de cada tipo de história. O ovo leva a cor da casca deste lugar, e a comida
# do animal doméstico é o petisco dele.
func drawing(kind: String) -> String:
	if kind=="comida" and Domestic.is_pet(id):
		return Domestic.who(id).snack[1]
	var shape: String = Storybook.KINDS[kind]
	return "egg "+id if shape=="egg" else shape

func write_event(e: Dictionary, now: float) -> void:
	var proud = e.kind in Storybook.PROUD
	var p = PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	var paper = app.box(PAPER if proud else Color(0,0,0,0),18,10)
	paper.content_margin_top = 10 if proud else 3
	paper.content_margin_bottom = 10 if proud else 3
	p.add_theme_stylebox_override("panel",paper)
	page.add_child(p)
	var row = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_theme_constant_override("separation",10)
	p.add_child(row)
	var who = app.worlds[id].resident(e.who) if e.who!="" else null
	row.add_child(Face.new(app.portraits,42,who,drawing(e.kind)))
	var stack = VBoxContainer.new()
	stack.mouse_filter = Control.MOUSE_FILTER_PASS
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	stack.add_theme_constant_override("separation",0)
	row.add_child(stack)
	stack.add_child(words(Storybook.line(e,family()),16,INK,proud))
	var more = kin_line(who) if e.kind=="nasceu" and who else e.more
	if more!="":
		stack.add_child(words(more,15,MUTED))
	# O desenho pequeno diz o tipo antes de ler.
	if who:
		var mark = Glyph.new(drawing(e.kind),0.6)
		mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(mark)
	var hour = app.label(Storybook.clock(e.when,now),14,MUTED)
	hour.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(hour)

# ---------------------------------------------------------------- família

func parents_text(one: RefCounted) -> String:
	var here = app.collection.parents_of(id,one)
	var names = here.map(func(s): return s.pet_name) if here.size()==2 else one.parents
	return app.listed(names) if not names.is_empty() else ""

func kin_line(one: RefCounted) -> String:
	match app.collection.origin_of(id,one):
		"cria":
			return "Filhote de "+parents_text(one)+", geração %d" % app.collection.generation(id,one)
		"fora":
			return "Chegou de fora"
	return "Origem desconhecida"

func sexed(one: RefCounted) -> String:
	return ("Fêmea" if one.sex=="f" else "Macho")+", "+one.phase_name().to_lower()

func write_family() -> void:
	if Domestic.is_pet(id):
		# Um animal doméstico não tem árvore de gerações: só o retrato e a ficha.
		page.add_child(Face.new(app.portraits,150,family()[0]))
		write_sheet(family()[0])
		return
	var levels = {}
	for s in family():
		var g = app.collection.generation(id,s)
		if not levels.has(g):
			levels[g] = []
		levels[g].append(s)
	var egg: Dictionary = app.collection.eggs[id]
	if not egg.is_empty() and not levels.has(2):
		levels[2] = []
	var order = levels.keys()
	order.sort()
	# Quem não se sabe de onde veio fica à parte, no fim, sem linha que o ligue a ninguém.
	if order[0]==0:
		order.append(order.pop_front())
	for g in order:
		if g>1:
			page.add_child(Branch.new(levels.get(g-1,[]).size(),levels[g].size()+(1 if g==2 and not egg.is_empty() else 0)))
		var head = words("Geração %d" % g if g>0 else "Origem desconhecida",16,MUTED,true)
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		page.add_child(head)
		var row = HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		row.add_theme_constant_override("separation",14)
		page.add_child(row)
		for s in levels[g]:
			row.add_child(person(Face.new(app.portraits,88,s),s.pet_name,sexed(s),s.soul))
		if g==2 and not egg.is_empty():
			row.add_child(person(Face.new(app.portraits,88,null,drawing("ovo")),"Ovo","No ninho, %d%%" % floori(app.collection.ready_part(egg)*100.0),""))
	for s in family():
		if s.soul==shown:
			write_sheet(s)

func person(face: Control, title: String, about: String, soul: String) -> Control:
	var b = Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_PASS if soul!="" else Control.MOUSE_FILTER_IGNORE
	b.custom_minimum_size = Vector2(190,172)
	for state in ["normal","hover","pressed","focus"]:
		var paper = app.box(PAPER if state!="pressed" else PALE,20,10)
		if soul==shown and soul!="":
			paper.border_color = ACCENT
			paper.set_border_width_all(3)
		b.add_theme_stylebox_override(state,paper)
	if soul!="":
		b.set_meta("soul",soul)
		b.pressed.connect(func(): app.sounds.play("tap"); shown = soul; turn(tab))
	var stack = VBoxContainer.new()
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation",2)
	b.add_child(app.full(stack))
	stack.add_child(face)
	for line in [[title,18,INK],[about,15,MUTED]]:
		var l = app.label(line[0],line[1],line[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		if line[1]==18:
			l.add_theme_font_override("font",app.strong)
		stack.add_child(l)
	return b

# A linha que desce dos pais para a cria.
class Branch extends Control:
	var above: int
	var below: int
	func _init(over: int, under: int) -> void:
		above = over
		below = under
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size.y = 26
	func spots(n: int) -> Array:
		return range(n).map(func(i): return size.x*0.5+(i-(n-1)*0.5)*204.0)
	func _draw() -> void:
		var ink = Color("#c3b0e6")
		var mid = size.y*0.55
		var ends = [size.x*0.5]
		for x in spots(above):
			draw_line(Vector2(x,-6),Vector2(x,mid),ink,3.0)
			ends.append(x)
		for x in spots(below):
			draw_line(Vector2(x,mid),Vector2(x,size.y+4),ink,3.0)
			ends.append(x)
		draw_line(Vector2(ends.min()-1.5,mid),Vector2(ends.max()+1.5,mid),ink,3.0)

# O que se sabe de cada um. O que não ficou registrado aparece como não registrado.
func sheet_rows(s: RefCounted) -> Array:
	var c = app.collection
	var how = c.origin_of(id,s)
	var when = Storybook.date(s.origin.when) if s.origin.when>0 else "Sem registro do dia"
	var rows = []
	if how=="cria":
		rows.append(["Nasceu em",when])
		rows.append(["Pais",parents_text(s)])
	elif how=="fora":
		rows.append(["Chegou em",when])
		if not Domestic.is_pet(id):
			rows.append(["Origem","Chegou de fora"])
	else:
		rows.append(["Origem","Desconhecida"])
		if not s.parents.is_empty():
			rows.append(["Pais anotados",app.listed(s.parents)])
	if Domestic.is_pet(id):
		return rows+[["Fase",sexed(s)],["Pelo",Domestic.who(id).coat],["Olhos",Domestic.who(id).eyes],["Vínculo com você",str(s.bond)]]
	rows.append(["Geração",str(c.generation(id,s)) if c.generation(id,s)>0 else "Não se sabe"])
	rows.append(["Fase",sexed(s)])
	var look: String = World.Looks.title(id,s.looks)
	var rare = World.Looks.rarity(id,s.looks)
	rows.append(["Cor",look.left(1).to_upper()+look.substr(1)+(", "+["comum","incomum","rara"][rare]) if look!="" else "A de sempre da espécie"])
	rows.append(["Olhos",World.Looks.eyes(id,s.looks)])
	var most = "curious"
	for key in BORN_MORE:
		if s.born(key)>s.born(most):
			most = key
	rows.append(["Nasceu mais",BORN_MORE[most][1 if s.sex=="f" else 0]])
	rows.append(["Vínculo com você",str(s.bond)])
	return rows

func write_sheet(s: RefCounted) -> void:
	var gap = Control.new()
	gap.custom_minimum_size.y = 4
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(gap)
	var inside = card(page,18)
	inside.add_child(words(s.pet_name,18,INK,true))
	for pair in sheet_rows(s):
		var row = HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		row.add_theme_constant_override("separation",12)
		inside.add_child(row)
		row.add_child(app.label(pair[0],16,MUTED))
		var value = words(pair[1],16)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(value)

# ---------------------------------------------------------------- jeito de ser

# O diário de antes, inteiro: como nasceu, como é, como está, e o que causou cada mudança.
func write_ways() -> void:
	var world = app.worlds[id]
	var pet = world.state
	var inside = card(page)
	var row = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_theme_constant_override("separation",10)
	inside.add_child(row)
	row.add_child(Face.new(app.portraits,64,pet))
	app.lend_name(row)
	var days = pet.age/24.0
	var stage_text = "%s, %s%s" % [pet.phase_name(),"aqui há " if Domestic.is_pet(id) else "","menos de um dia" if days<1.0 else "%d dia%s" % [int(days),"" if int(days)==1 else "s"]]
	if pet.life_phase()==0:
		stage_text += ". %d%% do caminho para adolescente" % roundi(pet.growth()*100)
	inside.add_child(words(stage_text,15,MUTED))
	var kind_of = "Fêmea" if pet.sex=="f" else "Macho"
	var look = World.Looks.title(id,pet.looks) if not Domestic.is_pet(id) else ""
	if look!="":
		kind_of += ", "+look
	if not Domestic.is_pet(id) and World.Looks.rarity(id,pet.looks)>0:
		kind_of += " ("+World.Looks.RARITY[World.Looks.rarity(id,pet.looks)]+")"
	if not pet.parents.is_empty():
		kind_of += ". Cria de "+parents_text(pet)
	inside.add_child(words(kind_of,15,MUTED))
	var phases = HBoxContainer.new()
	phases.mouse_filter = Control.MOUSE_FILTER_PASS
	phases.add_theme_constant_override("separation",8)
	inside.add_child(phases)
	for i in range(0 if Domestic.is_pet(id) else pet.PHASES.size()):
		phases.add_child(wide_button("Ver "+pet.PHASES[i].to_lower(),func(): world.preview(i); pressed.emit()))
	var others = world.family().filter(func(s): return s!=pet)
	if not others.is_empty():
		inside.add_child(words("Com a família: "+"; ".join(others.map(func(s): return s.pet_name+", "+World.Company.title(pet,s)))+".",15))
	var traits = card(page)
	for key in app.TRAIT_NAMES:
		traits.add_child(words("%s: nasceu %d, hoje %d" % [app.TRAIT_NAMES[key],roundi(pet.born(key)*100),roundi(pet.nature[key]*100)],15))
		traits.add_child(app.meter_bar(Color("#b07fd0"),9,pet.now_feels(key),1.0))
	traits.add_child(words("A barra mostra como está agora, com o humor.",13,MUTED))
	var ways = app.tastes(pet)
	if ways!="":
		card(page).add_child(words(ways,15))
	var marked = card(page)
	marked.add_child(words("O que mais marcou",18,INK,true))
	var reasons = pet.diary.keys()
	reasons.sort_custom(func(a,b): return absf(pet.diary[a].change)>absf(pet.diary[b].change))
	if reasons.is_empty():
		marked.add_child(words("Ainda não viveu nada marcante.",15))
	for why in reasons.slice(0,4):
		var entry = pet.diary[why]
		marked.add_child(words("%s, %d vez%s: %s em %s" % [why.left(1).to_upper()+why.substr(1),entry.times,"" if entry.times==1 else "es",("%+.1f" % (entry.change*100)).replace(".",","),app.TRAIT_NAMES[entry.trait].to_lower()],15))
	var found = world.Discovery.sayings(pet)
	if not found.is_empty():
		var line = card(page)
		line.add_child(words("O que descobriu",18,INK,true))
		line.add_child(words("Descobriu que "+app.listed(found)+".",15))
	if not pet.games.is_empty():
		var made = card(page)
		made.add_child(words("O que inventou",18,INK,true))
		var games = pet.games.duplicate()
		games.sort_custom(func(a,b): return a.joy>b.joy)
		for g in games.slice(0,3):
			var level = "domina" if g.skill>=Invention.MASTERED else ("praticando" if g.times>1 else "acabou de inventar")
			made.add_child(words("%s, %s" % [Invention.title(g),level],15))
	if world.mind.chances.has(world.mind.last_choice):
		page.add_child(words("Última escolha: %s. A chance era de %d%%." % [app.wish(id,world.mind.last_choice),roundi(world.mind.chances[world.mind.last_choice]*100)],15))
	page.add_child(words("Versão "+str(ProjectSettings.get_setting("application/config/version")),13,MUTED))
