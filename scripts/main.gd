extends Control
# Telas: a galeria de mundinhos e o habitat em tela cheia.
# Cada mundo existe uma vez só; a galeria mostra uma miniatura ao vivo dele.

const Collection = preload("res://scripts/collection.gd")
const World = preload("res://scripts/world.gd")
const Sounds = preload("res://scripts/sounds.gd")
const Glyph = preload("res://scripts/glyph.gd")
const Storybook = preload("res://scripts/storybook.gd")
const Portraits = preload("res://scripts/portraits.gd")
const Face = preload("res://scripts/face.gd")
const Book = preload("res://scripts/book.gd")
const Domestic = preload("res://scripts/domestic.gd")
const INK = Color("#3b3654")
const MUTED = Color("#766f8f")
const CREAM = Color("#f6f1ea")
const LILAC = Color("#d9c8f0")
const ORDER = ["yard","spore","ember","moss","frost"]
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
# Nome, dado e vínculo: uma linha só, que mora escondida e aparece no "Jeito de ser".
var name_edit: LineEdit
var bond_label: Label
var name_row: HBoxContainer
var drawer: Control
var portraits: Node
var strong: FontVariation
# O aviso tem sempre o mesmo tamanho e o mesmo lugar, com o rosto de quem fez.
var toast: Label
var toast_box: PanelContainer
var toast_face: Control
const TOAST = Vector2(452,68)
var toast_left: float = 0.0
# Notícia grande (chegada, ovo, nascimento) não é atropelada pela conversa de sempre.
var toast_keep: float = 0.0
var hint: Label
var meters: Dictionary = {}
var minis: Dictionary = {}
# As ações: um botão pequeno, ou o painel inteiro.
var dock: PanelContainer
var dock_button: Button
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
# Há quanto tempo o mundo mudou sem gravar: vários carinhos seguidos viram um save só.
var unsaved: float = 0.0
var tap_left: float = 0.0
var tap_at := Vector2.ZERO
var quiet: Label
var quiet_left: float = 0.0
# A máquina fotográfica do modo de observar, que some junto com o aviso.
var shutter: Button
var flash: ColorRect
var photo_dir: String = OS.get_system_dir(OS.SYSTEM_DIR_PICTURES).path_join("PetGarden")
# O livrinho aberto (book.gd), ou null.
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
	if not collection.load_save():
		# Jogo novo: os primeiros de cada mundo chegaram hoje. Save antigo não diz o dia.
		for id in ORDER:
			collection.pets[id].origin.when = int(Time.get_unix_time_from_system())
	add_child(sounds)
	get_tree().quit_on_go_back = false
	var look = Theme.new()
	look.default_font_size = 18
	for kind in ["Label","Button","LineEdit"]:
		look.set_color("font_color",kind,INK)
	for tone in ["font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]:
		look.set_color(tone,"Button",INK)
	theme = look
	strong = FontVariation.new()
	strong.base_font = get_theme_default_font()
	strong.variation_embolden = 0.7
	portraits = Portraits.new()
	add_child(portraits)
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
	words.add_child(label(World.title_of(id),14,MUTED))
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
	close_diary()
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
	var pill = PanelContainer.new()
	pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pill.custom_minimum_size.y = 52
	pill.clip_contents = true
	pill.add_theme_stylebox_override("panel",box(Color(1,1,1,0.88),26,4))
	top.add_child(pill)
	members = HBoxContainer.new()
	members.mouse_filter = Control.MOUSE_FILTER_IGNORE
	members.add_theme_constant_override("separation",4)
	pill.add_child(members)
	var pages = Button.new()
	pages.custom_minimum_size = Vector2(52,52)
	skin(pages,Color(1,1,1,0.88),26)
	pages.pressed.connect(show_diary)
	top.add_child(pages)
	pages.add_child(full(Glyph.new("book")))
	var eye = Button.new()
	eye.custom_minimum_size = Vector2(52,52)
	skin(eye,Color(1,1,1,0.88),26)
	eye.pressed.connect(func(): sounds.play("tap"); watch(true))
	top.add_child(eye)
	eye.add_child(full(Glyph.new("eye")))
	build_name_row()
	toast_box = PanelContainer.new()
	toast_box.custom_minimum_size = TOAST
	var paper = box(Color(1,1,1,0.92),24,6)
	paper.content_margin_left = 14
	paper.content_margin_right = 14
	toast_box.add_theme_stylebox_override("panel",paper)
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_box.modulate.a = 0.0
	column.add_child(toast_box)
	var line = HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override("separation",12)
	toast_box.add_child(line)
	toast_face = Face.new(portraits,44)
	line.add_child(toast_face)
	toast = label("",16,INK)
	toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	toast.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toast.size_flags_vertical = Control.SIZE_FILL
	toast.add_theme_constant_override("line_spacing",0)
	toast.clip_text = true
	line.add_child(toast)
	var gap = Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(gap)
	hint = label("",16,Color.WHITE)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_color_override("font_outline_color",Color(0.2,0.18,0.32,0.85))
	hint.add_theme_constant_override("outline_size",6)
	column.add_child(hint)
	build_dock(column)

# O campo do nome, o dado e o vínculo.
func build_name_row() -> void:
	drawer = Control.new()
	habitat.add_child(drawer)
	drawer.hide()
	name_row = HBoxContainer.new()
	name_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_row.add_theme_constant_override("separation",8)
	drawer.add_child(name_row)
	name_edit = LineEdit.new()
	name_edit.max_length = 20
	name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_edit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_edit.custom_minimum_size.y = 52
	name_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_edit.add_theme_font_size_override("font_size",20)
	# A folga da direita é do dado.
	for state in ["normal","focus"]:
		var paper = box(CREAM if state=="normal" else Color.WHITE,24)
		paper.content_margin_right = 46
		name_edit.add_theme_stylebox_override(state,paper)
	name_edit.text_submitted.connect(func(_v): name_edit.release_focus())
	name_edit.focus_exited.connect(commit_name)
	name_row.add_child(name_edit)
	# Sorteio de nome, para quem não quiser escolher.
	var dice = Button.new()
	dice.flat = true
	dice.focus_mode = Control.FOCUS_NONE
	dice.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	dice.offset_left = -48
	dice.pressed.connect(roll_name)
	name_edit.add_child(dice)
	dice.add_child(full(Glyph.new("dice")))
	var badge = HBoxContainer.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_theme_constant_override("separation",0)
	name_row.add_child(badge)
	badge.add_child(Glyph.new("heart"))
	bond_label = label("0",18,INK)
	badge.add_child(bond_label)

func lend_name(to: Control) -> void:
	name_row.reparent(to,false)

func stow_name() -> void:
	if name_row.get_parent()!=drawer:
		commit_name()
		name_edit.release_focus()
		name_row.reparent(drawer,false)

func build_dock(column: Control) -> void:
	dock_button = Button.new()
	dock_button.focus_mode = Control.FOCUS_NONE
	dock_button.custom_minimum_size = Vector2(236,60)
	dock_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	skin(dock_button,Color(1,1,1,0.92),30)
	dock_button.pressed.connect(func(): sounds.play("tap"); set_dock(true))
	column.add_child(dock_button)
	var small = HBoxContainer.new()
	small.alignment = BoxContainer.ALIGNMENT_CENTER
	small.mouse_filter = Control.MOUSE_FILTER_IGNORE
	small.add_theme_constant_override("separation",6)
	dock_button.add_child(full(small))
	var word = label("Ações",18,INK)
	word.add_theme_font_override("font",strong)
	word.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	small.add_child(word)
	small.add_child(Control.new())
	for one in METERS:
		var bar = meter_bar(one[2],8,0.0,100.0)
		bar.custom_minimum_size.x = 28
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		small.add_child(bar)
		minis[one[0]] = bar
	small.add_child(Glyph.new("up",0.8))
	dock = PanelContainer.new()
	dock.add_theme_stylebox_override("panel",box(Color(1,1,1,0.94),26,12))
	column.add_child(dock)
	var stack = VBoxContainer.new()
	stack.add_theme_constant_override("separation",10)
	dock.add_child(stack)
	var shut = Button.new()
	shut.flat = true
	shut.focus_mode = Control.FOCUS_NONE
	shut.custom_minimum_size.y = 40
	shut.pressed.connect(func(): sounds.play("tap"); set_dock(false))
	stack.add_child(shut)
	var close_row = HBoxContainer.new()
	close_row.alignment = BoxContainer.ALIGNMENT_CENTER
	close_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shut.add_child(full(close_row))
	var close_word = label("Fechar ações",17,MUTED)
	close_word.add_theme_font_override("font",strong)
	close_row.add_child(close_word)
	close_row.add_child(Glyph.new("down",0.8))
	var stats = HBoxContainer.new()
	stats.add_theme_constant_override("separation",14)
	stack.add_child(stats)
	for one in METERS:
		add_meter(stats,one[0],one[1],one[2])
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation",8)
	stack.add_child(row)
	add_tool(row,"food","Fruta","food",Color("#fadadd"))
	add_tool(row,"ball","Bola","ball",Color("#fde9c4"))
	add_tool(row,"sleep","Dormir","sleep",Color("#ddd8f4"))
	add_tool(row,"weather","Dia","day",Color("#d3e8f8"))
	set_dock(false)

func set_dock(on: bool) -> void:
	disarm()
	dock.visible = on
	dock_button.visible = not on

const METERS = [["fullness","Saciedade",Color("#e2925f")],["happiness","Alegria",Color("#b07fd0")],["energy","Energia",Color("#63ab8a")]]
const TRAIT_NAMES = {"curious":"Curiosidade","brave":"Coragem","social":"Carinho","playful":"Brincadeira"}
const WISHES = {"play":"brincar com um objeto","explore":"visitar um lugar","tour":"dar um passeio longo","hunt":"caçar peixinhos","chase":"correr atrás da borboleta","perch":"pousar no alto","quirk":"fazer graça","wander":"andar por aí","seek":"procurar você","home":"ficar em casa","build":"construir a casinha","invent":"inventar uma brincadeira","game":"repetir uma invenção","nest":"cuidar do ovo","watch":"ver o que o outro faz","company":"fazer companhia","tag":"brincar de pega-pega","call":"chamar os outros","grow":"plantar e cuidar do que cresce"}

func wish(id: String, what: String) -> String:
	return Domestic.who(id).wishes.get(what,WISHES[what]) if Domestic.is_pet(id) else WISHES[what]

# O que se joga para comer: nome do botão, desenho e como se diz.
func snack(id: String) -> Array:
	return Domestic.who(id).snack if Domestic.is_pet(id) else ["Fruta","food","a fruta"]

# O jeito que a vida deu a ele, em uma ou duas frases.
func tastes(pet: RefCounted) -> String:
	var lean = pet.leanings()
	var text = ""
	if not lean.loves.is_empty():
		text = "Adora "+" e ".join(lean.loves.map(func(k): return wish(pet.species,k)))+"."
	if not lean.shrugs.is_empty():
		text += (" " if text!="" else "")+"Não liga muito para "+wish(pet.species,lean.shrugs[0])+"."
	var fond = World.Keepsakes.favorite(collection.pets[pet.species].keepsakes,pet.soul)
	if fond!="":
		text += (" " if text!="" else "")+"Coleciona "+World.Keepsakes.plural(pet.species,fond)+"."
	if pet.favorite_corner()!="":
		text += (" " if text!="" else "")+"O canto preferido é "+pet.favorite_corner()+"."
	return text

func roll_name() -> void:
	sounds.play("tap")
	name_edit.text = worlds[open_id].state.random_name(collection.names(open_id))
	commit_name()

# O livrinho: "history", "family" ou "ways" (o antigo diário).
func show_diary(first: String = "history") -> void:
	sounds.play("tap")
	close_diary()
	disarm()
	diary = Book.new(self,first)
	diary.pressed.connect(close_diary)
	full_child(diary)
	if birth:
		birth.move_to_front()

func close_diary() -> void:
	if diary:
		stow_name()
		diary.queue_free()
		diary = null

func meter_bar(col: Color, tall: int, value: float, top: float) -> ProgressBar:
	var bar = ProgressBar.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.show_percentage = false
	bar.max_value = top
	bar.step = 0.001
	bar.value = value
	bar.custom_minimum_size.y = tall
	bar.add_theme_stylebox_override("background",box(Color("#e4deea"),tall/2,0))
	bar.add_theme_stylebox_override("fill",box(col,tall/2,0))
	return bar

func add_meter(parent: Control, key: String, title: String, col: Color) -> void:
	var stack = VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation",3)
	parent.add_child(stack)
	stack.add_child(label(title,14,MUTED))
	var bar = meter_bar(col,10,0.0,100.0)
	stack.add_child(bar)
	meters[key] = bar

func add_tool(parent: Control, key: String, title: String, shape: String, col: Color) -> void:
	var b = Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0,104)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var stack = VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation",4)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(stack)
	full(stack)
	var disc = Panel.new()
	disc.custom_minimum_size = Vector2(76,76)
	disc.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(disc)
	var glyph = Glyph.new(shape,1.35)
	disc.add_child(full(glyph))
	var text = label(title,15,INK)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.add_theme_font_override("font",strong)
	stack.add_child(text)
	parent.add_child(b)
	tools[key] = {"button":b,"glyph":glyph,"label":text,"color":col,"disc":disc}
	tint(key)
	b.button_down.connect(func(): tint(key,0.10))
	b.button_up.connect(func(): tint(key,0.14 if armed==key else 0.0))
	b.pressed.connect(func(): use_tool(key))
	if key=="food" or key=="ball":
		# Também dá para arrastar do botão direto para o cenário.
		b.button_up.connect(func(): drag_drop(key))

# O disco do botão: mais escuro enquanto está escolhido ou apertado.
func tint(key: String, dark: float = 0.0) -> void:
	tools[key].disc.add_theme_stylebox_override("panel",box(tools[key].color.darkened(dark),38,0))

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
	var news = World.title_of(id)
	var who: Variant = "home"
	var fresh = collection.pets[id].origin.when>0 and collection.books[id].is_empty()
	if not worlds.has(id):
		opening = id
		curtain_picture.texture = card_photo(id)
		curtain_label.text = "Acordando "+collection.pets[id].pet_name+"..."
		curtain_bar.value = 0.0
		curtain.show()
		await get_tree().process_frame
		await get_tree().process_frame
		var world = Domestic.place(id) if Domestic.is_pet(id) else World.new()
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
		world.noted.connect(func(event): write(id,event))
		world.milestone.connect(func(text): on_happened(id,text,5.0))
		world.happened.connect(func(text): on_happened(id,text))
		world.changed.connect(func(): unsaved = maxf(unsaved,0.01); refresh())
		# Só o mundo aberto faz barulho.
		world.sound.connect(func(what,pitch): if id==open_id and world.audible(what): sounds.play(what,pitch))
		# Filhote tem a voz mais fina.
		world.voice.connect(func(feeling): if id==open_id and world.audible(feeling): sounds.speak(id,feeling,1.0 if world.state.life_phase()>0 or world.bodies.size()<2 else 1.22))
		# O cenário usa sempre a mesma semente; as escolhas, não: cada dia é um dia.
		world.rng.randomize()
		worlds[id] = world
		# Os retratos ficam prontos com a cortina fechada, para não engasgar depois.
		for one in collection.family(id):
			portraits.of(one)
		while portraits.busy:
			await get_tree().process_frame
		opening = ""
		if fresh:
			write(id,Storybook.event("chegou","chegou","",collection.pets[id],null,collection.pets[id].origin.when,World.title_of(id)))
		if arrived:
			write(id,Storybook.event("chegou","chegou para morar com {com}","",arrived,collection.pets[id]))
			persist()
			who = arrived
			news = arrived.pet_name+" chegou para morar com "+collection.pets[id].pet_name+"!"
	open_id = id
	var world = worlds[id]
	var tale = catch_up(id) if not news.contains("chegou") else ""
	world.immerse()
	set_dock(false)
	stage.texture = views[id].get_texture()
	name_edit.text = world.state.pet_name
	gallery.hide()
	habitat.show()
	curtain.hide()
	show_hint("Toque no chão, nos objetos ou no bichinho")
	on_happened(id,news if tale=="" else tale,8.0 if tale!="" else 4.0 if news.contains("chegou") else 0.0,who if tale=="" else 0)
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
				tint(key,0.14)
				show_hint("Toque onde quer jogar "+(snack(open_id)[2] if key=="food" else "a bola"))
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
		tint(armed)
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
	var tale: String = worlds[id].while_away(gone)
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
	if armed=="" and world.touch_thing(at):
		sounds.play("tap")
		hint.text = ""
		return
	# Casa, despensa e brinquedos só existem nos mundos das criaturas.
	var kept = world.home.keepsake_hit(at) if armed=="" and world.home else {}
	if not kept.is_empty():
		sounds.play("sparkle")
		on_happened(open_id,World.Keepsakes.story(open_id,kept,world.family(),Time.get_unix_time_from_system()),6.0,world.resident(kept.by) if world.resident(kept.by) else "home")
		return
	if armed=="" and world.home and world.home.pantry_hit(at):
		sounds.play("tap")
		on_happened(open_id,world.pantry.story(),4.0,"food")
		return
	var plant = world.cycles.hit(at) if armed=="" else {}
	if not plant.is_empty():
		sounds.play("tap")
		on_happened(open_id,world.cycles.story(plant),6.0,world.resident(plant.by) if world.resident(plant.by) else "leaf")
		return
	if armed=="" and world.home and world.home_hit(at):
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
	elif world.playthings and not world.playthings.near(spot,0.42).is_empty():
		world.visit(world.playthings.near(spot,0.42))
		hint.text = ""
	else:
		world.call_to(spot)
		hint.text = ""

# ---------------------------------------------------------------- geral

# Guarda no livrinho daquele mundo, e mostra se ele estiver aberto.
func write(id: String, event: Dictionary) -> void:
	collection.note(id,event)
	if diary and id==open_id:
		diary.news()

# who: de quem é o rosto. Sem dizer, é de quem falou no mundo; também pode ser um desenho
# (glyph.gd), quando não é de ninguém.
func on_happened(id: String, text: String, keep: float = 0.0, who: Variant = 0) -> void:
	if id==open_id and (keep>0.0 or toast_keep<=0.0):
		toast_keep = keep
		announce(text,worlds[id].teller if who is int else who)
		toast_left = maxf(3.4,keep)

# A letra cede para a frase longa; a caixa, nunca.
func announce(text: String, who: Variant) -> void:
	toast.text = text
	toast_face.put(who if who is RefCounted else null,who if who is String else "leaf")
	var room = Vector2(TOAST.x-28-12-44,TOAST.y-12)
	var letters = 16
	while letters>11 and toast.get_theme_default_font().get_multiline_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,room.x,letters).y>room.y:
		letters -= 1
	toast.add_theme_font_size_override("font_size",letters)

func commit_name() -> void:
	# Observando, a câmera troca de morador e o campo ainda tem o nome do anterior.
	if open_id=="" or worlds[open_id].watching:
		return
	worlds[open_id].state.rename(name_edit.text)
	name_edit.text = worlds[open_id].state.pet_name
	persist()
	refresh()
	if diary:
		diary.new_names()

func persist() -> void:
	unsaved = 0.0
	if open_id!="":
		collection.visited[open_id] = Time.get_unix_time_from_system()
	if not collection.save():
		announce("Não foi possível salvar.","close")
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
		minis[key].value = data[key]
	bond_label.text = str(data.bond)
	var asleep = world.mode=="sleep" or world.mode=="bed"
	tools.sleep.label.text = "Acordar" if asleep else "Dormir"
	tools.sleep.glyph.change("wake" if asleep else "sleep")
	tools.food.label.text = snack(open_id)[0]
	tools.food.glyph.change(snack(open_id)[1])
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
	var all = world.family()
	var egg = world.nest!=null and world.nest.waiting()
	var state = [open_id,all.map(func(s): return [s.pet_name,s.life_phase()]),world.chosen,floori(world.nest.ready_part()*100.0) if egg else -1]
	if state==members_shown:
		return
	members_shown = state
	for old in members.get_children():
		members.remove_child(old)
		old.queue_free()
	for i in range(all.size()):
		add_member(all[i],i==world.chosen,func(): sounds.play("tap"); pick(i))
	if egg:
		var b = member_button(Color(1,1,1,0),func(): world.nest.tend(); refresh())
		b.custom_minimum_size.x = 76
		var row = b.get_child(0)
		row.add_child(Glyph.new("egg "+open_id,0.95))
		var part = label("%d%%" % state[3],16,INK)
		part.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(part)

func member_button(col: Color, does: Callable) -> Button:
	var b = Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(46,44)
	skin(b,col,22)
	b.pressed.connect(does)
	members.add_child(b)
	var row = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation",2)
	b.add_child(full(row))
	return b

# Os outros são só o rosto; quem está na vez tem também o nome, e abre o jeito de ser.
func add_member(one: RefCounted, on: bool, does: Callable) -> void:
	var b = member_button(LILAC if on else Color(1,1,1,0),(func(): show_diary("ways")) if on else does)
	var row = b.get_child(0)
	row.add_child(Face.new(portraits,40,one))
	if not on:
		return
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.add_theme_constant_override("separation",8)
	row.offset_left = 2
	row.offset_right = -10
	var title = label(one.pet_name,17,INK)
	title.add_theme_font_override("font",strong)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(title)

func lay_egg(id: String) -> void:
	if not collection.can_lay(id):
		return
	worlds[id].set_egg(collection.lay(id,luck))
	write(id,Storybook.event("ovo","Um ovo apareceu no ninho","",null))
	on_happened(id,"Um ovo apareceu no ninho!",4.0,"egg "+id)
	sounds.play("sparkle")
	show_hint("Faça carinho no ovo para ele nascer antes")
	persist()
	refresh()

func hatch_egg(id: String) -> void:
	var baby = collection.hatch(id,luck)
	var world = worlds[id]
	var i = world.welcome_baby(baby)
	write(id,Storybook.event("nasceu","nasceu","",baby))
	persist()
	if id==open_id:
		if world.watching:
			watch(false)
		close_diary()
		pick(i)
		on_happened(id,"Bem-vindo ao mundo, pequenino!" if baby.sex=="m" else "Bem-vinda ao mundo, pequenina!",5.0,baby)
		show_birth(baby)
	refresh()

func close_birth() -> void:
	if birth:
		birth.queue_free()
		birth = null

# "Nasceu um filhotinho!": quem é, e que nome vai ter.
func show_birth(baby: RefCounted) -> void:
	close_birth()
	set_dock(false)
	birth = full_child(Control.new())
	birth.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var side = margins(28)
	side.add_theme_constant_override("margin_bottom",habitat_margin.get_theme_constant("margin_bottom"))
	birth.add_child(full(side))
	# O rosto fica metade para fora do cartão.
	var tower = VBoxContainer.new()
	tower.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tower.alignment = BoxContainer.ALIGNMENT_END
	tower.add_theme_constant_override("separation",-66)
	side.add_child(tower)
	var face = Face.new(portraits,132,baby)
	face.z_index = 1
	tower.add_child(face)
	var sheet = PanelContainer.new()
	var paper = box(CREAM,26,20)
	paper.content_margin_top = 74
	sheet.add_theme_stylebox_override("panel",paper)
	tower.add_child(sheet)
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
	words = "Filhote de "+listed(baby.parents)+", geração %d.\n" % collection.generation(baby.species,baby)+words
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
	skin(ok,LILAC,22)
	ok.pressed.connect(func():
		baby.rename(edit.text)
		if open_id!="" and worlds[open_id].state==baby:
			name_edit.text = baby.pet_name
		sounds.play("party")
		close_birth()
		persist()
		refresh())
	page.add_child(ok)
	var more = Button.new()
	more.text = "Ver a ficha no livrinho"
	more.flat = true
	more.focus_mode = Control.FOCUS_NONE
	more.custom_minimum_size.y = 48
	more.pressed.connect(func(): ok.pressed.emit(); show_diary("family"))
	page.add_child(more)
	birth.set_meta("sheet",more)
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
	if unsaved>0.0:
		unsaved += delta
		if unsaved>2.0:
			persist()
	if tap_left>0.0:
		tap_left -= delta
		if tap_left<=0.0 and open_id!="":
			if worlds[open_id].watching:
				whisper("Dois toques para voltar.")
			else:
				tap(tap_at)
	if birth and DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		# O cartão sobe com o teclado, para não esconder o nome que você escreve.
		birth.position.y = -DisplayServer.virtual_keyboard_get_height()*get_viewport_rect().size.y/maxf(1.0,DisplayServer.window_get_size().y)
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
		elif diary:
			close_diary()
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
