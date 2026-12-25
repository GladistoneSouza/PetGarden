extends Control
# Telas: a galeria de mundinhos e o habitat em tela cheia.
# Cada mundo existe uma vez só; a galeria mostra uma miniatura ao vivo dele.

const Invention = preload("res://scripts/invention.gd")
const Collection = preload("res://scripts/collection.gd")
const World = preload("res://scripts/world.gd")
const Sounds = preload("res://scripts/sounds.gd")
const Glyph = preload("res://scripts/glyph.gd")
const INK = Color("#3b3654")
const MUTED = Color("#766f8f")
const CREAM = Color("#f6f1ea")
const ORDER = ["spore","ember","moss","frost"]
const SOUND_NAMES = {"all":"Som e música","effects":"Só sons","mute":"Mudo"}
const WEATHER_NAMES = {"day":"Dia","night":"Noite","rain":"Chuva"}

var collection = Collection.new()
var sounds = Sounds.new()
var sound_glyph: Control
var sound_label: Label
var worlds: Dictionary = {}
var views: Dictionary = {}
var cards: Dictionary = {}
var open_id: String = ""
var gallery: Control
var habitat: Control
var stage: TextureRect
var name_edit: LineEdit
var bond_label: Label
var toast: Label
var toast_box: PanelContainer
var toast_left: float = 0.0
# Notícia grande (chegada, ovo, nascimento) não é atropelada pela conversa de sempre.
var toast_keep: float = 0.0
var hint: Label
var meters: Dictionary = {}
var tools: Dictionary = {}
var armed: String = ""
var touches: Dictionary = {}
var press_at := Vector2.ZERO
var dragging := false
var pinch: float = 0.0
var gallery_margin: MarginContainer
var habitat_margin: MarginContainer
var hint_left: float = 0.0
var opening: String = ""
var tap_left: float = 0.0
var tap_at := Vector2.ZERO
var quiet: Label
var quiet_left: float = 0.0
# A máquina fotográfica do modo de observar, que some junto com o aviso.
var shutter: Button
var flash: ColorRect
var photo_dir: String = OS.get_system_dir(OS.SYSTEM_DIR_PICTURES).path_join("PetGarden")
var diary: Button = null
var members: HBoxContainer
var members_shown: Array = []
var birth: Control = null
var luck := RandomNumberGenerator.new()
var curtain: ColorRect
var curtain_picture: TextureRect
var curtain_label: Label
var curtain_bar: ProgressBar
# Qualidade gráfica: baixa sozinha se o aparelho não acompanhar.
var quality: int = 0
var slow: float = 0.0
var smooth: float = 0.0

func _ready() -> void:
	luck.randomize()
	collection.load_save()
	add_child(sounds)
	get_tree().quit_on_go_back = false
	var look = Theme.new()
	look.default_font_size = 18
	for kind in ["Label","Button","LineEdit"]:
		look.set_color("font_color",kind,INK)
	for tone in ["font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]:
		look.set_color(tone,"Button",INK)
	theme = look
	for id in ORDER:
		var view = SubViewport.new()
		view.own_world_3d = true
		view.msaa_3d = Viewport.MSAA_2X
		view.size = Vector2i(442,212)
		view.render_target_update_mode = SubViewport.UPDATE_ONCE
		add_child(view)
		views[id] = view
	build_gallery()
	build_habitat()
	build_curtain()
	set_quality(0)
	habitat.hide()
	fit()
	var timer = Timer.new()
	timer.wait_time = 25
	timer.timeout.connect(func(): collection.tick(); persist(); refresh())
	add_child(timer)
	timer.start()
	get_tree().root.size_changed.connect(fit)
	show_gallery()

# ---------------------------------------------------------------- peças de interface

func label(text: String, size_px: int, col: Color) -> Label:
	var l = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size",size_px)
	l.add_theme_color_override("font_color",col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func box(col: Color, radius: int, pad: int = 10) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	return s

func full(node: Control) -> Control:
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return node

func margins(side: int) -> MarginContainer:
	var m = MarginContainer.new()
	for name_side in ["left","right","top","bottom"]:
		m.add_theme_constant_override("margin_"+name_side,side)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return m

func skin(b: Button, col: Color, radius: int) -> void:
	b.add_theme_stylebox_override("normal",box(col,radius))
	b.add_theme_stylebox_override("hover",box(col.lightened(0.05),radius))
	b.add_theme_stylebox_override("pressed",box(col.darkened(0.08),radius))
	b.add_theme_stylebox_override("focus",StyleBoxEmpty.new())

# ---------------------------------------------------------------- galeria

func build_gallery() -> void:
	gallery = full_child(ColorRect.new())
	gallery.color = CREAM
	gallery_margin = margins(19)
	gallery.add_child(full(gallery_margin))
	full(gallery_margin)
	var column = VBoxContainer.new()
	column.add_theme_constant_override("separation",12)
	gallery_margin.add_child(column)
	var head = HBoxContainer.new()
	column.add_child(head)
	var top = VBoxContainer.new()
	top.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_theme_constant_override("separation",0)
	head.add_child(top)
	var speaker = Button.new()
	speaker.custom_minimum_size = Vector2(104,56)
	speaker.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	skin(speaker,Color("#ebe4f2"),18)
	head.add_child(speaker)
	var pair = VBoxContainer.new()
	pair.alignment = BoxContainer.ALIGNMENT_CENTER
	pair.add_theme_constant_override("separation",-6)
	pair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	speaker.add_child(pair)
	full(pair)
	sound_glyph = Glyph.new(sounds.level)
	sound_glyph.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pair.add_child(sound_glyph)
	sound_label = label(SOUND_NAMES[sounds.level],13,INK)
	sound_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pair.add_child(sound_label)
	speaker.pressed.connect(func():
		var level = sounds.next_level()
		sound_glyph.change(level)
		sound_label.text = SOUND_NAMES[level]
		sounds.play("tap"))
	top.add_child(label("Pet Garden",30,INK))
	top.add_child(label("Toque em um mundinho para entrar",16,MUTED))
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	column.add_child(scroll)
	var list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation",14)
	scroll.add_child(list)
	for id in ORDER:
		list.add_child(make_card(id))

func full_child(node: Control) -> Control:
	add_child(node)
	return full(node)

func card_photo(id: String) -> Texture2D:
	return load("res://cards/"+id+("0" if collection.pets[id].life_phase()==0 else "")+".png")

func make_card(id: String) -> Control:
	var card = Panel.new()
	card.custom_minimum_size = Vector2(0,212)
	card.add_theme_stylebox_override("panel",box(Color.WHITE,24,0))
	card.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	var picture = TextureRect.new()
	# Foto parada: o mundo só acorda quando você entra.
	picture.texture = card_photo(id)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(picture)
	full(picture)
	var strip = PanelContainer.new()
	var strip_box = box(Color(1,1,1,0.86),0,12)
	strip_box.content_margin_top = 6
	strip_box.content_margin_bottom = 8
	strip.add_theme_stylebox_override("panel",strip_box)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(strip)
	strip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	strip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var row = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_child(row)
	var words = VBoxContainer.new()
	words.add_theme_constant_override("separation",-3)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(words)
	var pet_name = label("",20,INK)
	words.add_child(pet_name)
	words.add_child(label(World.TRAITS[id].title,14,MUTED))
	row.add_child(Glyph.new("heart"))
	var bond = label("",17,INK)
	bond.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(bond)
	var hit = Button.new()
	hit.flat = true
	hit.mouse_filter = Control.MOUSE_FILTER_PASS
	hit.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
	hit.pressed.connect(func(): enter(id))
	card.add_child(hit)
	full(hit)
	cards[id] = {"name":pet_name,"bond":bond,"button":hit,"picture":picture}
	return card

func show_gallery() -> void:
	commit_name()
	disarm()
	close_birth()
	tap_left = 0.0
	if open_id!="":
		watch(false)
	open_id = ""
	if diary:
		diary.queue_free()
		diary = null
	habitat.hide()
	gallery.show()
	fit()
	refresh()

# ---------------------------------------------------------------- habitat

func build_habitat() -> void:
	habitat = full_child(Control.new())
	stage = TextureRect.new()
	stage.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stage.stretch_mode = TextureRect.STRETCH_SCALE
	stage.mouse_filter = Control.MOUSE_FILTER_STOP
	stage.gui_input.connect(on_stage_input)
	habitat.add_child(stage)
	full(stage)
	quiet = label("",16,Color.WHITE)
	quiet.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quiet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quiet.add_theme_color_override("font_outline_color",Color(0.2,0.18,0.32,0.85))
	quiet.add_theme_constant_override("outline_size",6)
	habitat.add_child(quiet)
	quiet.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	quiet.offset_top = -92
	quiet.offset_bottom = -60
	quiet.offset_left = 0
	quiet.offset_right = 0
	quiet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shutter = Button.new()
	skin(shutter,Color(1,1,1,0.88),30)
	shutter.focus_mode = Control.FOCUS_NONE
	shutter.pressed.connect(photo)
	habitat.add_child(shutter)
	shutter.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	shutter.offset_left = -30
	shutter.offset_right = 30
	shutter.offset_top = -168
	shutter.offset_bottom = -108
	shutter.visible = false
	shutter.add_child(full(Glyph.new("camera")))
	flash = ColorRect.new()
	flash.color = Color(1,1,1,0)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	habitat.add_child(full(flash))
	habitat_margin = margins(14)
	habitat.add_child(habitat_margin)
	full(habitat_margin)
	var column = VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation",10)
	habitat_margin.add_child(column)
	var top = HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation",10)
	column.add_child(top)
	var back = Button.new()
	back.custom_minimum_size = Vector2(52,52)
	skin(back,Color(1,1,1,0.88),26)
	back.pressed.connect(show_gallery)
	top.add_child(back)
	back.add_child(full(Glyph.new("back")))
	name_edit = LineEdit.new()
	name_edit.max_length = 20
	name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_edit.add_theme_font_size_override("font_size",21)
	name_edit.add_theme_stylebox_override("normal",box(Color(1,1,1,0.88),26))
	name_edit.add_theme_stylebox_override("focus",box(Color.WHITE,26))
	name_edit.text_submitted.connect(func(_v): name_edit.release_focus())
	name_edit.focus_exited.connect(commit_name)
	top.add_child(name_edit)
	# Sorteio de nome, para quem não quiser escolher.
	var dice = Button.new()
	dice.flat = true
	dice.focus_mode = Control.FOCUS_NONE
	dice.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	dice.offset_left = -48
	dice.pressed.connect(roll_name)
	name_edit.add_child(dice)
	dice.add_child(full(Glyph.new("dice")))
	var badge = PanelContainer.new()
	badge.add_theme_stylebox_override("panel",box(Color(1,1,1,0.88),26,8))
	top.add_child(badge)
	badge.mouse_filter = Control.MOUSE_FILTER_STOP
	badge.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.pressed:
			show_diary())
	var badge_row = HBoxContainer.new()
	badge_row.add_theme_constant_override("separation",0)
	badge.add_child(badge_row)
	badge_row.add_child(Glyph.new("heart"))
	bond_label = label("0",18,INK)
	badge_row.add_child(bond_label)
	var eye = Button.new()
	eye.custom_minimum_size = Vector2(52,52)
	skin(eye,Color(1,1,1,0.88),26)
	eye.pressed.connect(func(): sounds.play("tap"); watch(true))
	top.add_child(eye)
	eye.add_child(full(Glyph.new("eye")))
	members = HBoxContainer.new()
	members.alignment = BoxContainer.ALIGNMENT_CENTER
	members.mouse_filter = Control.MOUSE_FILTER_IGNORE
	members.add_theme_constant_override("separation",8)
	column.add_child(members)
	toast_box = PanelContainer.new()
	toast_box.add_theme_stylebox_override("panel",box(Color(1,1,1,0.88),18,8))
	toast_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(toast_box)
	toast = label("",16,INK)
	toast_box.add_child(toast)
	var gap = Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(gap)
	hint = label("",16,Color.WHITE)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_color_override("font_outline_color",Color(0.2,0.18,0.32,0.85))
	hint.add_theme_constant_override("outline_size",6)
	column.add_child(hint)
	var dock = PanelContainer.new()
	dock.add_theme_stylebox_override("panel",box(Color(1,1,1,0.92),26,12))
	column.add_child(dock)
	var stack = VBoxContainer.new()
	stack.add_theme_constant_override("separation",10)
	dock.add_child(stack)
	var stats = HBoxContainer.new()
	stats.add_theme_constant_override("separation",14)
	stack.add_child(stats)
	add_meter(stats,"fullness","Saciedade",Color("#e2925f"))
	add_meter(stats,"happiness","Alegria",Color("#b07fd0"))
	add_meter(stats,"energy","Energia",Color("#63ab8a"))
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation",8)
	stack.add_child(row)
	add_tool(row,"food","Fruta","food",Color("#fbe3e0"))
	add_tool(row,"ball","Bola","ball",Color("#fde4ec"))
	add_tool(row,"sleep","Dormir","sleep",Color("#e3e0f6"))
	add_tool(row,"weather","Dia","day",Color("#e2eef7"))

const TRAIT_NAMES = {"curious":"Curiosidade","brave":"Coragem","social":"Carinho","playful":"Brincadeira"}
const WISHES = {"play":"brincar com um objeto","explore":"visitar um lugar","tour":"dar um passeio longo","hunt":"caçar peixinhos","chase":"correr atrás da borboleta","perch":"pousar no alto","quirk":"fazer graça","wander":"andar por aí","seek":"procurar você","home":"ficar em casa","build":"construir a casinha","invent":"inventar uma brincadeira","game":"repetir uma invenção","nest":"cuidar do ovo","watch":"ver o que o outro faz","company":"fazer companhia","tag":"brincar de pega-pega","call":"chamar os outros","grow":"plantar e cuidar do que cresce"}

# O jeito que a vida deu a ele, em uma ou duas frases.
func tastes(pet: RefCounted) -> String:
	var lean = pet.leanings()
	var text = ""
	if not lean.loves.is_empty():
		text = "Adora "+" e ".join(lean.loves.map(func(k): return WISHES[k]))+"."
	if not lean.shrugs.is_empty():
		text += (" " if text!="" else "")+"Não liga muito para "+WISHES[lean.shrugs[0]]+"."
	var fond = World.Keepsakes.favorite(collection.pets[pet.species].keepsakes,pet.soul)
	if fond!="":
		text += (" " if text!="" else "")+"Coleciona "+World.Keepsakes.plural(pet.species,fond)+"."
	return text

# O diário: como nasceu, como é, como está, e o que causou cada mudança.
func roll_name() -> void:
	sounds.play("tap")
	name_edit.text = worlds[open_id].state.random_name(collection.names(open_id))
	commit_name()

func show_diary() -> void:
	sounds.play("tap")
	var pet = worlds[open_id].state
	var mind = worlds[open_id].mind
	if diary:
		diary.queue_free()
	diary = Button.new()
	diary.flat = true
	diary.focus_mode = Control.FOCUS_NONE
	diary.pressed.connect(func(): diary.queue_free(); diary = null)
	full_child(diary)
	var veil = ColorRect.new()
	veil.color = Color(0.2,0.18,0.32,0.45)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	diary.add_child(full(veil))
	var middle = CenterContainer.new()
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	diary.add_child(full(middle))
	var sheet = PanelContainer.new()
	sheet.custom_minimum_size.x = 420
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.add_theme_stylebox_override("panel",box(CREAM,26,20))
	middle.add_child(sheet)
	var page = VBoxContainer.new()
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_theme_constant_override("separation",8)
	sheet.add_child(page)
	page.add_child(label("Diário de "+pet.pet_name,22,INK))
	var days = pet.age/24.0
	var stage_text = "%s, %s" % [pet.PHASES[pet.life_phase()],"menos de um dia" if days<1.0 else "%d dia%s" % [int(days),"" if int(days)==1 else "s"]]
	if pet.life_phase()==0:
		stage_text += ". %d%% do caminho para adolescente" % roundi(pet.growth()*100)
	page.add_child(label(stage_text,15,MUTED))
	var kind_of = "Fêmea" if pet.sex=="f" else "Macho"
	var look = World.Looks.title(open_id,pet.looks)
	if look!="":
		kind_of += ", "+look
	if World.Looks.rarity(open_id,pet.looks)>0:
		kind_of += " ("+World.Looks.RARITY[World.Looks.rarity(open_id,pet.looks)]+")"
	if pet.parents.size()==2:
		kind_of += ". Cria de "+" e ".join(pet.parents)
	page.add_child(label(kind_of,15,MUTED))
	var phases = HBoxContainer.new()
	page.add_child(phases)
	for i in range(pet.PHASES.size()):
		var b = Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 44
		skin(b,Color("#e9e0f5"),14)
		var caption = label("Ver "+pet.PHASES[i].to_lower(),15,INK)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		b.add_child(full(caption))
		b.pressed.connect(func():
			worlds[open_id].preview(i)
			diary.queue_free()
			diary = null)
		phases.add_child(b)
	var others = worlds[open_id].family().filter(func(s): return s!=pet)
	if not others.is_empty():
		var bonds = label("Com a família: "+"; ".join(others.map(func(s): return s.pet_name+", "+World.Company.title(pet,s)))+".",15,INK)
		bonds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		page.add_child(bonds)
	for key in TRAIT_NAMES:
		page.add_child(label("%s: nasceu %d, hoje %d" % [TRAIT_NAMES[key],roundi(pet.born(key)*100),roundi(pet.nature[key]*100)],15,INK))
		var bar = ProgressBar.new()
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.show_percentage = false
		bar.max_value = 1.0
		bar.step = 0.001
		bar.value = pet.now_feels(key)
		bar.custom_minimum_size.y = 9
		bar.add_theme_stylebox_override("background",box(Color("#e4deea"),4,0))
		bar.add_theme_stylebox_override("fill",box(Color("#b07fd0"),4,0))
		page.add_child(bar)
	page.add_child(label("A barra mostra como está agora, com o humor.",13,Color("#7d7690")))
	var ways = tastes(pet)
	if ways!="":
		var line = label(ways,15,INK)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		page.add_child(line)
	page.add_child(label("O que mais marcou",18,INK))
	var reasons = pet.diary.keys()
	reasons.sort_custom(func(a,b): return absf(pet.diary[a].change)>absf(pet.diary[b].change))
	if reasons.is_empty():
		page.add_child(label("Ainda não viveu nada marcante.",15,INK))
	for why in reasons.slice(0,4):
		var entry = pet.diary[why]
		page.add_child(label("%s, %d vez%s: %s em %s" % [why.left(1).to_upper()+why.substr(1),entry.times,"" if entry.times==1 else "es",("%+.1f" % (entry.change*100)).replace(".",","),TRAIT_NAMES[entry.trait].to_lower()],14,INK))
	var found = worlds[open_id].Discovery.sayings(pet)
	if not found.is_empty():
		var line = label("Descobriu que "+", ".join(found.slice(0,-1))+(" e " if found.size()>1 else "")+found.back()+".",14,INK)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		page.add_child(line)
	if not pet.games.is_empty():
		page.add_child(label("O que inventou",18,INK))
		var games = pet.games.duplicate()
		games.sort_custom(func(a,b): return a.joy>b.joy)
		for g in games.slice(0,3):
			var level = "domina" if g.skill>=Invention.MASTERED else ("praticando" if g.times>1 else "acabou de inventar")
			var line = label("%s, %s" % [Invention.title(g),level],14,INK)
			line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			page.add_child(line)
	if mind.chances.has(mind.last_choice):
		var text = label("Última escolha: %s. A chance era de %d%%." % [WISHES[mind.last_choice],roundi(mind.chances[mind.last_choice]*100)],14,INK)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		page.add_child(text)
	page.add_child(label("Versão "+str(ProjectSettings.get_setting("application/config/version"))+". Toque para fechar.",13,Color("#7d7690")))
	for item in page.get_children():
		item.mouse_filter = Control.MOUSE_FILTER_IGNORE if item!=phases else Control.MOUSE_FILTER_PASS

func add_meter(parent: Control, key: String, title: String, col: Color) -> void:
	var stack = VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation",3)
	parent.add_child(stack)
	stack.add_child(label(title,14,MUTED))
	var bar = ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size.y = 10
	bar.add_theme_stylebox_override("background",box(Color("#ebe6ef"),5,0))
	bar.add_theme_stylebox_override("fill",box(col,5,0))
	stack.add_child(bar)
	meters[key] = bar

func add_tool(parent: Control, key: String, title: String, shape: String, col: Color) -> void:
	var b = Button.new()
	b.custom_minimum_size = Vector2(0,72)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skin(b,col,18)
	var stack = VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation",0)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(stack)
	full(stack)
	var glyph = Glyph.new(shape)
	glyph.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stack.add_child(glyph)
	var text = label(title,15,INK)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(text)
	parent.add_child(b)
	tools[key] = {"button":b,"glyph":glyph,"label":text,"color":col}
	b.pressed.connect(func(): use_tool(key))
	if key=="food" or key=="ball":
		# Também dá para arrastar do botão direto para o cenário.
		b.button_up.connect(func(): drag_drop(key))

func build_curtain() -> void:
	curtain = full_child(ColorRect.new())
	curtain.color = CREAM
	var middle = CenterContainer.new()
	curtain.add_child(middle)
	full(middle)
	var column = VBoxContainer.new()
	column.add_theme_constant_override("separation",16)
	middle.add_child(column)
	var frame = Panel.new()
	frame.custom_minimum_size = Vector2(400,240)
	frame.add_theme_stylebox_override("panel",box(Color.WHITE,28,0))
	frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	column.add_child(frame)
	curtain_picture = TextureRect.new()
	curtain_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	curtain_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	frame.add_child(curtain_picture)
	full(curtain_picture)
	curtain_label = label("",20,INK)
	curtain_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(curtain_label)
	curtain_bar = ProgressBar.new()
	curtain_bar.show_percentage = false
	curtain_bar.max_value = 1.0
	curtain_bar.custom_minimum_size.y = 10
	curtain_bar.add_theme_stylebox_override("background",box(Color("#ebe6ef"),5,0))
	curtain_bar.add_theme_stylebox_override("fill",box(Color("#b07fd0"),5,0))
	column.add_child(curtain_bar)
	curtain.hide()

func enter(id: String) -> void:
	if opening!="" or open_id!="":
		return
	sounds.play("open")
	var news = World.TRAITS[id].title
	if not worlds.has(id):
		opening = id
		curtain_picture.texture = card_photo(id)
		curtain_label.text = "Acordando "+collection.pets[id].pet_name+"..."
		curtain_bar.value = 0.0
		curtain.show()
		await get_tree().process_frame
		await get_tree().process_frame
		var world = World.new()
		views[id].add_child(world)
		world.process_mode = Node.PROCESS_MODE_DISABLED
		await world.setup_slowly(id,collection.pets[id],func(k): curtain_bar.value = k)
		var arrived = collection.welcome(id,luck)
		for one in collection.kin[id]:
			world.join(one)
			await get_tree().process_frame
		collection.grow_egg(id,Time.get_unix_time_from_system())
		if not collection.eggs[id].is_empty():
			world.set_egg(collection.eggs[id])
		elif collection.kin[id].size()>1:
			world.make_nest()
			world.nest.show_open(collection.kin[id][1].looks)
		world.egg_due.connect(func(): lay_egg(id))
		world.hatched.connect(func(): hatch_egg(id))
		world.milestone.connect(func(text): on_happened(id,text,5.0))
		world.happened.connect(func(text): on_happened(id,text))
		world.changed.connect(func(): persist(); refresh())
		# Só o mundo aberto faz barulho.
		world.sound.connect(func(what,pitch): if id==open_id and world.audible(what): sounds.play(what,pitch))
		# Filhote tem a voz mais fina.
		world.voice.connect(func(feeling): if id==open_id and world.audible(feeling): sounds.speak(id,feeling,1.0 if world.state.life_phase()>0 or world.bodies.size()<2 else 1.22))
		# O cenário usa sempre a mesma semente; as escolhas, não: cada dia é um dia.
		world.rng.randomize()
		worlds[id] = world
		opening = ""
		if arrived:
			persist()
			news = arrived.pet_name+" chegou para morar com "+collection.pets[id].pet_name+"!"
	open_id = id
	var world = worlds[id]
	var tale = catch_up(id) if not news.contains("chegou") else ""
	world.immerse()
	stage.texture = views[id].get_texture()
	name_edit.text = world.state.pet_name
	gallery.hide()
	habitat.show()
	curtain.hide()
	show_hint("Toque no chão, nos objetos ou no bichinho")
	on_happened(id,news if tale=="" else tale,8.0 if tale!="" else 4.0 if news.contains("chegou") else 0.0)
	fit()
	refresh()

func use_tool(key: String) -> void:
	sounds.play("tap")
	var world = worlds[open_id]
	match key:
		"sleep":
			disarm()
			world.toggle_sleep()
		"weather":
			world.next_weather()
		_:
			if armed==key:
				disarm()
			else:
				disarm()
				armed = key
				skin(tools[key].button,tools[key].color.darkened(0.14),18)
				show_hint("Toque onde quer jogar "+("a fruta" if key=="food" else "a bola"))
	refresh()

func drag_drop(key: String) -> void:
	var b: Button = tools[key].button
	var pos = b.get_global_mouse_position()
	if open_id=="" or b.get_global_rect().has_point(pos) or pos.y>b.get_global_rect().position.y-60:
		return
	var spot = worlds[open_id].ground_at(to_world(pos))
	if spot != null:
		worlds[open_id].throw_item(key,spot)
	disarm()

func disarm() -> void:
	if armed != "":
		skin(tools[armed].button,tools[armed].color,18)
	armed = ""
	if hint:
		hint.text = ""

func to_world(pos: Vector2) -> Vector2:
	return pos*Vector2(views[open_id].size)/stage.size

func on_stage_input(event: InputEvent) -> void:
	if open_id=="":
		return
	var world = worlds[open_id]
	if event is InputEventScreenTouch:
		if event.pressed:
			touches[event.index] = event.position
		else:
			touches.erase(event.index)
		pinch = 0.0
		if touches.size()>1:
			dragging = true
	elif event is InputEventScreenDrag:
		touches[event.index] = event.position
		if touches.size()==2:
			var ends = touches.values()
			var span = ends[0].distance_to(ends[1])
			if pinch>0.0 and span>1.0:
				world.zoom(pinch/span)
			pinch = span
	elif event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_WHEEL_UP and event.pressed:
			world.zoom(0.92)
		elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			world.zoom(1.08)
		elif event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed:
				name_edit.release_focus()
				world.touched = 0.0
				press_at = event.position
				dragging = touches.size()>1
			elif not dragging:
				press(event.position)
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		if event.position.distance_to(press_at)>12:
			dragging = true
		if dragging and touches.size()<2:
			world.orbit(event.relative)

# Dois toques no cenário escondem a interface; mais dois trazem de volta. O toque
# no chão espera um instante para saber se vem outro; no bichinho, nunca.
func press(pos: Vector2) -> void:
	var double = tap_left>0.0 and pos.distance_to(tap_at)<48.0
	tap_left = 0.0
	if double:
		watch(not worlds[open_id].watching)
	elif not worlds[open_id].watching and (armed!="" or worlds[open_id].who_hit(to_world(pos))>=0 or worlds[open_id].egg_hit(to_world(pos))):
		tap(pos)
	else:
		tap_at = pos
		tap_left = 0.30

# O que aconteceu neste mundo enquanto você esteve fora.
func catch_up(id: String) -> String:
	var now = Time.get_unix_time_from_system()
	var gone: float = collection.away(id,now)
	var bloom: String = worlds[id].cycles.away(gone) if gone>=1.0 else ""
	var tale: String = worlds[id].company.while_away(gone)
	if tale=="":
		tale = bloom
	collection.visited[id] = now
	if tale!="":
		persist()
	return tale

func watch(on: bool) -> void:
	disarm()
	if on:
		commit_name()
	worlds[open_id].watching = on
	worlds[open_id].touched = 0.0
	worlds[open_id].shot = 9.0
	if not on:
		# A câmera pode ter passado para outro enquanto você olhava.
		name_edit.text = worlds[open_id].state.pet_name
		refresh()
	habitat_margin.visible = not on
	DisplayServer.screen_set_keep_on(on)
	whisper("Só observando. Dois toques para voltar." if on else "")

# Só o mundo, sem botões nem avisos.
func photo() -> void:
	var picture = views[open_id].get_texture().get_image()
	var file = photo_dir.path_join("PetGarden_"+Time.get_datetime_string_from_system().replace(":","-")+".jpg")
	sounds.play("tap")
	var done = false
	if picture and not picture.is_empty() and photo_dir.begins_with("/"):
		DirAccess.make_dir_recursive_absolute(photo_dir)
		picture.convert(Image.FORMAT_RGB8)
		done = picture.save_jpg(file,0.93)==OK
	if done:
		flash.color.a = 0.8
	whisper("Foto salva em Imagens, na pasta PetGarden." if done else "Não consegui salvar a foto neste aparelho.")

func whisper(text: String) -> void:
	quiet.text = text
	quiet_left = 4.5 if text!="" else 0.0

func tap(pos: Vector2) -> void:
	var world = worlds[open_id]
	var at = to_world(pos)
	var who = world.who_hit(at) if armed=="" else -1
	if who>=0:
		# Tocar em outro morador passa a vez para ele, e já vale como carinho.
		pick(who)
		world.caress()
		return
	if armed=="" and world.egg_hit(at):
		world.nest.tend()
		refresh()
		return
	var kept = world.home.keepsake_hit(at) if armed=="" else {}
	if not kept.is_empty():
		sounds.play("sparkle")
		on_happened(open_id,World.Keepsakes.story(open_id,kept,world.family(),Time.get_unix_time_from_system()),6.0)
		return
	if armed=="" and world.home.pantry_hit(at):
		sounds.play("tap")
		on_happened(open_id,world.pantry.story(),4.0)
		return
	var plant = world.cycles.hit(at) if armed=="" else {}
	if not plant.is_empty():
		sounds.play("tap")
		on_happened(open_id,world.cycles.story(plant),6.0)
		return
	if armed=="" and world.home_hit(at):
		world.visit_home()
		hint.text = ""
		return
	var spot = world.ground_at(at)
	if spot==null:
		return
	if armed != "":
		world.throw_item(armed,spot)
		disarm()
	elif world.shoal and not world.shoal.near(spot,0.75).is_empty():
		world.hunt(world.shoal.near(spot,0.75))
		hint.text = ""
	elif not world.playthings.near(spot,0.42).is_empty():
		world.visit(world.playthings.near(spot,0.42))
		hint.text = ""
	else:
		world.call_to(spot)
		hint.text = ""

# ---------------------------------------------------------------- geral

func on_happened(id: String, text: String, keep: float = 0.0) -> void:
	if id==open_id and (keep>0.0 or toast_keep<=0.0):
		toast_keep = keep
		toast.text = text
		toast_left = maxf(3.4,keep)
		# Frase longa quebra em duas linhas em vez de sair da tela.
		var long = text.length()>46
		toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if long else TextServer.AUTOWRAP_OFF
		toast.custom_minimum_size.x = 430.0 if long else 0.0
		toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func commit_name() -> void:
	# Observando, a câmera troca de morador e o campo ainda tem o nome do anterior.
	if open_id=="" or worlds[open_id].watching:
		return
	worlds[open_id].state.rename(name_edit.text)
	name_edit.text = worlds[open_id].state.pet_name
	persist()
	refresh()

func persist() -> void:
	if open_id!="":
		collection.visited[open_id] = Time.get_unix_time_from_system()
	if not collection.save():
		toast.text = "Não foi possível salvar."
		toast_left = 4.0

func refresh() -> void:
	for id in cards:
		cards[id].name.text = listed(collection.names(id))
		if cards[id].has("picture"):
			cards[id].picture.texture = card_photo(id)
		cards[id].bond.text = str(collection.family(id).reduce(func(sum,s): return sum+s.bond,0))
	for id in worlds:
		worlds[id].refresh()
	if open_id=="":
		return
	show_members()
	var world = worlds[open_id]
	var data = world.state.snapshot()
	for key in meters:
		meters[key].value = data[key]
	bond_label.text = str(data.bond)
	var asleep = world.mode=="sleep" or world.mode=="bed"
	tools.sleep.label.text = "Acordar" if asleep else "Dormir"
	tools.sleep.glyph.change("wake" if asleep else "sleep")
	var snowing = world.weather=="rain" and world.id=="frost"
	tools.weather.label.text = "Neve" if snowing else WEATHER_NAMES[world.weather]
	tools.weather.glyph.change("snow" if snowing else world.weather)

func listed(names: Array) -> String:
	return names[0] if names.size()==1 else ", ".join(names.slice(0,-1))+" e "+names.back()

# ---------------------------------------------------------------- família

# Quem é a sua vez de cuidar: um toque no nome, ou no próprio bichinho.
func pick(i: int) -> void:
	var world = worlds[open_id]
	if world.chosen==i:
		return
	commit_name()
	disarm()
	world.choose(i)
	name_edit.text = world.state.pet_name
	refresh()

func show_members() -> void:
	var world = worlds[open_id]
	var names = world.family().map(func(s): return s.pet_name)
	var egg = world.nest!=null and world.nest.waiting()
	var state = [open_id,names,world.chosen,floori(world.nest.ready_part()*100.0) if egg else -1]
	if state==members_shown:
		return
	members_shown = state
	for old in members.get_children():
		members.remove_child(old)
		old.queue_free()
	if names.size()<2 and not egg:
		return
	for i in range(names.size()):
		add_member(names[i],i==world.chosen,func(): sounds.play("tap"); pick(i))
	if egg:
		add_member("Ovo %d%%" % state[3],false,func(): world.nest.tend(); refresh())

func add_member(text: String, on: bool, does: Callable) -> void:
	var b = Button.new()
	b.text = text
	b.clip_text = true
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(110,46)
	b.add_theme_font_size_override("font_size",16)
	skin(b,Color("#d9c8f0") if on else Color(1,1,1,0.80),20)
	b.pressed.connect(does)
	members.add_child(b)

func lay_egg(id: String) -> void:
	if not collection.can_lay(id):
		return
	worlds[id].set_egg(collection.lay(id,luck))
	on_happened(id,"Um ovo apareceu no ninho!",4.0)
	sounds.play("sparkle")
	show_hint("Faça carinho no ovo para ele nascer antes")
	persist()
	refresh()

func hatch_egg(id: String) -> void:
	var baby = collection.hatch(id,luck)
	var world = worlds[id]
	var i = world.welcome_baby(baby)
	persist()
	if id==open_id:
		if world.watching:
			watch(false)
		pick(i)
		on_happened(id,"Bem-vindo ao mundo, pequenino!" if baby.sex=="m" else "Bem-vinda ao mundo, pequenina!",5.0)
		show_birth(baby)
	refresh()

func close_birth() -> void:
	if birth:
		birth.queue_free()
		birth = null

# "Nasceu um filhotinho!": quem é, e que nome vai ter.
func show_birth(baby: RefCounted) -> void:
	close_birth()
	birth = full_child(Control.new())
	birth.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var side = margins(28)
	birth.add_child(full(side))
	var sheet = PanelContainer.new()
	sheet.size_flags_vertical = Control.SIZE_SHRINK_END
	sheet.add_theme_stylebox_override("panel",box(CREAM,26,20))
	side.add_child(sheet)
	var page = VBoxContainer.new()
	page.add_theme_constant_override("separation",12)
	sheet.add_child(page)
	var head = label("Nasceu um filhotinho!",25,INK)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(head)
	var rare = World.Looks.rarity(baby.species,baby.looks)
	var look = World.Looks.title(baby.species,baby.looks)
	var words = ("É fêmea" if baby.sex=="f" else "É macho")+(", "+look if rare>0 else "")+"."
	if rare>0:
		words += " Cor "+["","incomum","rara"][rare]+"!"
	var line = label(words,17,MUTED)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(line)
	var row = HBoxContainer.new()
	page.add_child(row)
	var edit = LineEdit.new()
	edit.max_length = 20
	edit.text = baby.pet_name
	edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.custom_minimum_size.y = 54
	edit.add_theme_font_size_override("font_size",21)
	edit.add_theme_stylebox_override("normal",box(Color.WHITE,22))
	edit.add_theme_stylebox_override("focus",box(Color.WHITE,22))
	row.add_child(edit)
	var dice = Button.new()
	dice.custom_minimum_size = Vector2(54,54)
	dice.focus_mode = Control.FOCUS_NONE
	skin(dice,Color("#ebe4f2"),22)
	dice.add_child(full(Glyph.new("dice")))
	dice.pressed.connect(func(): sounds.play("tap"); baby.rename(edit.text); edit.text = baby.random_name(collection.names(baby.species)))
	row.add_child(dice)
	var ok = Button.new()
	ok.text = "Dar as boas-vindas"
	ok.custom_minimum_size.y = 56
	skin(ok,Color("#d9c8f0"),22)
	ok.pressed.connect(func():
		baby.rename(edit.text)
		if open_id!="" and worlds[open_id].state==baby:
			name_edit.text = baby.pet_name
		sounds.play("party")
		close_birth()
		persist()
		refresh())
	page.add_child(ok)
	birth.set_meta("edit",edit)
	birth.set_meta("ok",ok)

func watch_speed(delta: float) -> void:
	if open_id=="" or delta<=0.0 or quality>=3:
		return
	smooth = lerpf(smooth if smooth>0.0 else 1.0/delta,1.0/delta,0.04)
	slow = slow+delta if smooth<40.0 else maxf(0.0,slow-delta)
	if slow>3.0:
		slow = 0.0
		smooth = 0.0
		set_quality(quality+1)

func set_quality(level: int) -> void:
	quality = level
	for id in views:
		views[id].msaa_3d = Viewport.MSAA_2X if level<2 else Viewport.MSAA_DISABLED
		views[id].scaling_3d_scale = [1.0,0.8,0.7,0.55][level]
	RenderingServer.directional_shadow_atlas_set_size([4096,2048,2048,1024][level],true)
	RenderingServer.directional_soft_shadow_filter_set_quality([2,2,1,0][level])

func show_hint(text: String) -> void:
	hint.text = text
	hint_left = 6.0

func _process(delta: float) -> void:
	watch_speed(delta)
	if tap_left>0.0:
		tap_left -= delta
		if tap_left<=0.0 and open_id!="":
			if worlds[open_id].watching:
				whisper("Dois toques para voltar.")
			else:
				tap(tap_at)
	quiet_left = maxf(0.0,quiet_left-delta)
	quiet.modulate.a = clampf(quiet_left,0.0,1.0)
	shutter.visible = open_id!="" and worlds[open_id].watching and quiet_left>0.0
	shutter.modulate.a = quiet.modulate.a
	flash.color.a = maxf(0.0,flash.color.a-delta*2.4)
	if open_id=="":
		sounds.scene("",0.0,0.0)
	else:
		sounds.scene(open_id,worlds[open_id].night,worlds[open_id].rain)
	# A dica some depois de lida, menos enquanto você escolhe onde jogar algo.
	if armed=="":
		hint_left = maxf(0.0,hint_left-delta)
	hint.modulate.a = clampf(hint_left,0.0,1.0)
	toast_left = maxf(0,toast_left-delta)
	toast_keep = maxf(0.0,toast_keep-delta)
	toast_box.modulate.a = move_toward(toast_box.modulate.a,1.0 if toast_left>0 else 0.0,delta*4.0)

func fit() -> void:
	var scale_now = clampf(float(get_window().size.x)/maxf(get_viewport_rect().size.x,1.0),1.0,2.0)
	var room = get_viewport_rect().size
	for id in views:
		if not worlds.has(id):
			views[id].render_target_update_mode = SubViewport.UPDATE_DISABLED
		elif id==open_id:
			views[id].size = Vector2i(room*scale_now)
			views[id].render_target_update_mode = SubViewport.UPDATE_ALWAYS
			worlds[id].process_mode = Node.PROCESS_MODE_INHERIT
		else:
			views[id].render_target_update_mode = SubViewport.UPDATE_DISABLED
			# Fechado, o mundo dorme e não gasta nada.
			worlds[id].process_mode = Node.PROCESS_MODE_DISABLED
	if not OS.has_feature("mobile"):
		return
	# Afasta a interface do furo da câmera e da barra de gestos.
	var screen = DisplayServer.window_get_size()
	var safe = DisplayServer.get_display_safe_area()
	if screen.y<=0 or safe.size.y<=0:
		return
	var ratio = room.y/float(screen.y)
	for m in [[gallery_margin,19],[habitat_margin,14]]:
		m[0].add_theme_constant_override("margin_top",m[1]+int(maxf(0,safe.position.y)*ratio))
		m[0].add_theme_constant_override("margin_bottom",m[1]+int(maxf(0,screen.y-safe.end.y)*ratio))

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_GO_BACK_REQUEST:
		if birth:
			birth.get_meta("ok").pressed.emit()
		elif open_id != "" and worlds[open_id].watching:
			watch(false)
		elif open_id != "":
			show_gallery()
		else:
			persist()
			get_tree().quit()
	elif what==NOTIFICATION_APPLICATION_RESUMED:
		# O jogo ficou aberto no bolso: vale como ter saído.
		if open_id!="" and worlds.has(open_id):
			var tale = catch_up(open_id)
			if tale!="":
				on_happened(open_id,tale,8.0)
				refresh()
	elif what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_WM_CLOSE_REQUEST:
		if is_instance_valid(name_edit):
			commit_name()
			persist()
