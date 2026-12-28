extends Control
# Ícones desenhados em código: não dependem de emoji nem de imagens.

# A cor da casca de cada espécie: vale para o ovo do ninho e para o desenho pequeno.
const SHELL = {"ember":Color("#e8693f"),"spore":Color("#b99cf2"),"moss":Color("#79b85c"),"frost":Color("#e6f0ff")}

var shape: String = "food"
var ink := Color("#4a4366")
var zoom: float = 1.0

func _init(which: String = "food", scale_by: float = 1.0) -> void:
	shape = which
	zoom = scale_by
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(34,34)*zoom

func change(which: String) -> void:
	shape = which
	queue_redraw()

func _draw() -> void:
	draw_set_transform(size*0.5,0.0,Vector2.ONE*zoom)
	var c = Vector2.ZERO
	# "egg frost": o ovo com a casca de quem vai nascer.
	match shape.get_slice(" ",0):
		"food":
			# Maçã: dois lombos, brilho, cabinho e folha.
			for x in [-4.2,4.2]:
				draw_circle(c+Vector2(x,1.5),7.8,Color("#e4506f"),true,-1.0,true)
			draw_circle(c+Vector2(0,5.5),7.6,Color("#e4506f"),true,-1.0,true)
			draw_arc(c+Vector2(-4.2,1.5),5.0,PI*1.02,PI*1.42,8,Color("#ffb3c2"),2.0,true)
			draw_polyline(PackedVector2Array([c+Vector2(0,-4),c+Vector2(0.4,-8),c+Vector2(2,-11.5)]),Color("#7a4f3d"),2.2,true)
			leaf(c+Vector2(1.2,-7.4),-0.45,9.0,Color("#5fa35a"))
		"treat":
			# Biscoito em forma de osso.
			var knobs = [Vector2(-9.5,1.2),Vector2(-5.6,5.4),Vector2(5.6,-5.4),Vector2(9.5,-1.2)]
			for d in [[1.6,Color("#a86f3c")],[0.0,Color("#dba263")]]:
				for o in knobs:
					draw_circle(c+o,4.7+d[0],d[1],true,-1.0,true)
				draw_line(c+Vector2(-7.4,3.2),c+Vector2(7.4,-3.2),d[1],8.2+d[0]*2.0,true)
			draw_line(c+Vector2(-4.6,1.0),c+Vector2(3.4,-2.4),Color("#f2c98f"),2.0,true)
		"ball":
			# Bola de praia: gomos coloridos e um botão no meio.
			draw_circle(c,12.5,Color("#fffaf2"),true,-1.0,true)
			var gore = [Color("#f0607f"),Color("#5aa7e0"),Color("#f5b233")]
			for i in range(3):
				var slice = PackedVector2Array([c])
				for k in range(9):
					slice.append(c+Vector2.from_angle(-PI/2+i*TAU/3.0+k*TAU/48.0)*12.3)
				draw_colored_polygon(slice,gore[i])
			draw_circle(c,3.0,Color("#fffaf2"),true,-1.0,true)
			draw_arc(c,12.5,0,TAU,40,Color("#8a7fa8"),1.4,true)
		"sleep","night":
			var disc = PackedVector2Array()
			var bite = PackedVector2Array()
			for i in range(32):
				var d = Vector2.from_angle(i*TAU/32.0)
				disc.append(c+d*13)
				bite.append(c+Vector2(7,-5)+d*10.5)
			# Dormir é a lua lilás; a noite lá fora é a lua dourada entre estrelas.
			var night = shape=="night"
			draw_colored_polygon(Geometry2D.clip_polygons(disc,bite)[0],Color("#e9b949") if night else Color("#6f63c4"))
			star(c+Vector2(8.5,-6.5),4.2,Color("#6f63c4") if night else Color("#f5b233"))
			if night:
				star(c+Vector2(10.5,5.5),3.0,Color("#6f63c4"))
		"wake":
			# O sol saindo de trás do chão: hora de acordar.
			var half = PackedVector2Array()
			for i in range(17):
				half.append(c+Vector2(0,5)+Vector2.from_angle(PI+i*PI/16.0)*8.0)
			draw_colored_polygon(half,Color("#f5b233"))
			for i in range(5):
				var d = Vector2.from_angle(PI+i*PI/4.0)
				if i in [1,2,3]:
					draw_line(c+Vector2(0,5)+d*11.0,c+Vector2(0,5)+d*15.0,Color("#f5a21a"),2.6,true)
			draw_line(c+Vector2(-13,6.5),c+Vector2(13,6.5),Color("#8a7fa8"),2.6,true)
			draw_line(c+Vector2(-7.5,11),c+Vector2(7.5,11),Color("#8a7fa8"),2.6,true)
		"day":
			draw_circle(c,6.8,Color("#f5b233"),true,-1.0,true)
			for i in range(8):
				var d = Vector2.from_angle(i*TAU/8)
				draw_line(c+d*9.8,c+d*13.6,Color("#f5a21a"),2.6,true)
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
		"up":
			draw_polyline(PackedVector2Array([c+Vector2(-7,3.5),c+Vector2(0,-3.5),c+Vector2(7,3.5)]),ink,2.8,true)
		"down":
			draw_polyline(PackedVector2Array([c+Vector2(-7,-3.5),c+Vector2(0,3.5),c+Vector2(7,-3.5)]),ink,2.8,true)
		"close":
			draw_line(c+Vector2(-6.5,-6.5),c+Vector2(6.5,6.5),ink,2.8,true)
			draw_line(c+Vector2(6.5,-6.5),c+Vector2(-6.5,6.5),ink,2.8,true)
		"book":
			for s in [-1,1]:
				draw_polyline(PackedVector2Array([c+Vector2(0,-6.5),c+Vector2(5*s,-9),c+Vector2(12.5*s,-9),c+Vector2(12.5*s,7),c+Vector2(5*s,7),c+Vector2(0,9.5)]),ink,2.6,true)
			draw_line(c+Vector2(0,-6.5),c+Vector2(0,9.5),ink,2.6,true)
		"egg":
			var shell = PackedVector2Array()
			for i in range(32):
				var a = i*TAU/32.0
				shell.append(c+Vector2(sin(a)*(8.6+1.5*cos(a+PI)),-cos(a)*11.5))
			var col: Color = SHELL.get(shape.get_slice(" ",1),SHELL.moss)
			draw_colored_polygon(shell,col)
			shell.append(shell[0])
			draw_polyline(shell,col.darkened(0.28),1.2,true)
			draw_polyline(PackedVector2Array([c+Vector2(-8.6,1),c+Vector2(-5,-2),c+Vector2(-1.7,1),c+Vector2(1.7,-2),c+Vector2(5,1),c+Vector2(8.6,-2)]),Color("#fff6c8") if col.get_luminance()<0.8 else Color("#7fb4ea"),2.0,true)
		"leaf":
			leaf(c+Vector2(-8,8),-PI/4,22.0,Color("#6fb35e"))
			draw_line(c+Vector2(-9,9),c+Vector2(4,-4),Color("#4c8a45"),1.8,true)
		"star":
			star(c,12.0,Color("#f5b233"))
		"idea":
			draw_circle(c+Vector2(0,-3),8.2,Color("#f7c64a"),true,-1.0,true)
			draw_rect(Rect2(c+Vector2(-3.6,5.5),Vector2(7.2,3)),Color("#8a7fa8"))
			draw_rect(Rect2(c+Vector2(-2.6,9.3),Vector2(5.2,2)),Color("#8a7fa8"))
		"home":
			draw_colored_polygon(PackedVector2Array([c+Vector2(-12,0),c+Vector2(0,-11),c+Vector2(12,0)]),Color("#d9825e"))
			draw_rect(Rect2(c+Vector2(-8,0),Vector2(16,10.5)),Color("#f0c79a"))
			draw_rect(Rect2(c+Vector2(-2.6,3.5),Vector2(5.2,7)),Color("#8a5a46"))
		"paw":
			draw_circle(c+Vector2(0,4),5.6,Color("#b08a6a"),true,-1.0,true)
			for o in [Vector2(-7.4,-1.5),Vector2(-2.8,-6.2),Vector2(2.8,-6.2),Vector2(7.4,-1.5)]:
				draw_circle(c+o,2.7,Color("#b08a6a"),true,-1.0,true)

func leaf(at: Vector2, turn: float, long: float, col: Color) -> void:
	var edge = PackedVector2Array()
	for i in range(9):
		edge.append(at+Vector2(long*i/8.0,-long*0.26*sin(i*PI/8.0)).rotated(turn))
	for i in range(1,8):
		edge.append(at+Vector2(long*(1.0-i/8.0),long*0.26*sin(i*PI/8.0)).rotated(turn))
	draw_colored_polygon(edge,col)

func star(at: Vector2, wide: float, col: Color) -> void:
	var edge = PackedVector2Array()
	for i in range(10):
		edge.append(at+Vector2.from_angle(-PI/2+i*PI/5.0)*wide*(1.0 if i%2==0 else 0.48))
	draw_colored_polygon(edge,col)
