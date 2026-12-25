extends Control
# Um rosto redondo. Sem ninguém (ovo, estátua, o lugar), mostra um desenho pequeno.
const Glyph = preload("res://scripts/glyph.gd")
var portraits: Node
var who: RefCounted
var glyph: Control

func _init(album: Node, wide: float, one: RefCounted = null, shape: String = "leaf") -> void:
	portraits = album
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(wide,wide)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	glyph = Glyph.new(shape,wide/40.0)
	add_child(glyph)
	glyph.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	album.drawn.connect(queue_redraw)
	put(one,shape)

func put(one: RefCounted, shape: String = "leaf") -> void:
	who = one
	glyph.change(shape)
	glyph.visible = one==null
	queue_redraw()

func _draw() -> void:
	var c = size*0.5
	var r = minf(size.x,size.y)*0.5
	var photo: Texture2D = portraits.of(who) if who else null
	if photo:
		var ring = PackedVector2Array()
		var at = PackedVector2Array()
		for i in range(48):
			var d = Vector2.from_angle(i*TAU/48.0)
			ring.append(c+d*(r-0.5))
			at.append(Vector2(0.5,0.5)+d*0.5)
		draw_colored_polygon(ring,Color.WHITE,at,photo)
		draw_arc(c,r-1.0,0,TAU,48,Color(1,1,1,0.9),2.0,true)
		return
	draw_circle(c,r,Color("#ebe4f2"),true,-1.0,true)
	if who:
		var font = get_theme_default_font()
		var letter = who.pet_name.left(1)
		var tall = int(r*1.1)
		var wide = font.get_string_size(letter,HORIZONTAL_ALIGNMENT_LEFT,-1,tall)
		draw_string(font,c+Vector2(-wide.x*0.5,tall*0.36),letter,HORIZONTAL_ALIGNMENT_LEFT,-1,tall,Color("#6a6383"))
