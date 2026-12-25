extends Control
# Ícones desenhados em código: não dependem de emoji nem de imagens.

var shape: String = "food"
var ink := Color("#4a4366")

func _init(which: String = "food") -> void:
	shape = which
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(34,34)

func change(which: String) -> void:
	shape = which
	queue_redraw()

func _draw() -> void:
	var c = size*0.5
	match shape:
		"food":
			draw_circle(c+Vector2(-4,3),9,Color("#f0607f"))
			draw_circle(c+Vector2(4,3),9,Color("#f0607f"))
			draw_line(c+Vector2(0,-4),c+Vector2(2,-13),Color("#7a4f3d"),2.5,true)
			draw_circle(c+Vector2(7,-10),4,Color("#5fa35a"))
		"ball":
			draw_circle(c,13,Color("#ff8aa8"))
			draw_arc(c+Vector2(-13,0),13,-PI/3,PI/3,16,Color.WHITE,3,true)
			draw_arc(c+Vector2(13,0),13,PI*2/3,PI*4/3,16,Color.WHITE,3,true)
		"sleep","night":
			var disc = PackedVector2Array()
			var bite = PackedVector2Array()
			for i in range(32):
				var d = Vector2.from_angle(i*TAU/32.0)
				disc.append(c+d*13)
				bite.append(c+Vector2(7,-5)+d*10.5)
			draw_colored_polygon(Geometry2D.clip_polygons(disc,bite)[0],Color("#7a72c9"))
		"wake","day":
			draw_circle(c,8,Color("#f5b233"))
			for i in range(8):
				var d = Vector2.from_angle(i*TAU/8)
				draw_line(c+d*11,c+d*15,Color("#f5b233"),3,true)
		"rain":
			for o in [Vector2(-7,-1),Vector2(0,-5),Vector2(7,-1)]:
				draw_circle(c+o,7,Color("#8fb0cf"))
			for x in [-7,0,7]:
				draw_line(c+Vector2(x,9),c+Vector2(x-2,14),Color("#5a94cf"),2.5,true)
		"snow":
			for i in range(3):
				var d = Vector2.from_angle(i*PI/3.0+PI/6.0)
				draw_line(c-d*13,c+d*13,Color("#6fa6dc"),2.8,true)
				for side in [-1,1]:
					for turn in [-0.7,0.7]:
						draw_line(c+d*side*7.5,c+d*side*7.5+(d*side).rotated(turn)*5.0,Color("#6fa6dc"),2.2,true)
		"all","effects","mute":
			draw_colored_polygon(PackedVector2Array([c+Vector2(-12,-4),c+Vector2(-6,-4),c+Vector2(1,-11),c+Vector2(1,11),c+Vector2(-6,4),c+Vector2(-12,4)]),ink)
			if shape=="mute":
				draw_line(c+Vector2(6,-5),c+Vector2(14,5),Color("#e0607f"),3,true)
				draw_line(c+Vector2(14,-5),c+Vector2(6,5),Color("#e0607f"),3,true)
			else:
				draw_arc(c+Vector2(1,0),7,-0.9,0.9,10,ink,2.5,true)
				if shape=="all":
					draw_arc(c+Vector2(1,0),12,-0.9,0.9,12,ink,2.5,true)
		"dice":
			draw_rect(Rect2(c-Vector2(10,10),Vector2(20,20)),Color("#b9a3dc"))
			for o in [Vector2(-5,-5),Vector2(5,5),Vector2.ZERO,Vector2(5,-5),Vector2(-5,5)]:
				draw_circle(c+o,2.2,Color.WHITE)
		"eye":
			var lid = PackedVector2Array()
			for i in range(13):
				lid.append(c+Vector2(-13+i*26.0/12.0,-8.5*sin(i*PI/12.0)))
			for i in range(13):
				lid.append(c+Vector2(13-i*26.0/12.0,8.5*sin(i*PI/12.0)))
			lid.append(lid[0])
			draw_polyline(lid,ink,2.8,true)
			draw_circle(c,4.6,Color("#8f6fd0"))
			draw_circle(c+Vector2(1.5,-1.5),1.5,Color.WHITE)
		"camera":
			draw_rect(Rect2(c+Vector2(-13,-7),Vector2(26,17)),ink)
			draw_rect(Rect2(c+Vector2(-5,-11),Vector2(10,5)),ink)
			draw_circle(c+Vector2(0,1.5),6.2,Color.WHITE)
			draw_circle(c+Vector2(0,1.5),3.8,Color("#8f6fd0"))
		"back":
			draw_polyline(PackedVector2Array([c+Vector2(5,-9),c+Vector2(-5,0),c+Vector2(5,9)]),ink,3.5,true)
		"heart":
			draw_circle(c+Vector2(-4,-2),5,Color("#e8709c"))
			draw_circle(c+Vector2(4,-2),5,Color("#e8709c"))
			draw_colored_polygon(PackedVector2Array([c+Vector2(-8.6,0),c+Vector2(8.6,0),c+Vector2(0,10)]),Color("#e8709c"))
