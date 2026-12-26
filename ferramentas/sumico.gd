extends SceneTree
# O que some quando a câmera chega perto: árvore, pedra, cristal e arco, nos quatro mundos,
# e a casa aberta. Cada quadro põe a coisa entre a lente e a criatura, a três distâncias.
#   ferramentas/ver.sh sumico.gd 540 900
#   MUNDO=moss ferramentas/ver.sh sumico.gd 540 900      (um mundo só)
const World = preload("res://scripts/world.gd")
const Collection = preload("res://scripts/collection.gd")
# De onde olhar em cada mundo: [nome, a coisa, para que lado ela fica da criatura].
const LOOK = {
	"moss":[["arvore",Vector2(-3.7,-0.8),0.6],["anciao",Vector2(-1.7,-2.3),2.4],["arvore2",Vector2(3.2,-6.4),-2.2]],
	"spore":[["palmeira",Vector2(4.6,6.1),0.3],["palmeira2",Vector2(-3.7,6.9),-0.5]],
	"ember":[["arco",Vector2(-7.0,4.2),-0.9],["arco2",Vector2(1.4,8.8),0.2]],
	"frost":[["pinheiro",Vector2.INF,0.4]]}

func _initialize(): call_deferred("run")

func shot(name: String) -> void:
	for i in 2: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("SAIDA")+"/some_%s.png"%name)

# A câmera de costas para a borda, com a coisa a `gap` da lente e a criatura além dela.
func frame(w: Node3D, thing: Vector2, side: float, gap: float) -> void:
	var out = Vector2(sin(side),cos(side))
	w.pitch = 0.50
	w.distance = 9.0
	w.place = thing-out*(9.0*cos(0.50)-gap)
	w.height_now = w.on_ground(w.place).y
	w.yaw = side
	w.follow = 1.0
	w.touched = 0.0
	w.dodge_left = 0.0
	w.peek_wait = 9.0
	w.need_up = 0.0
	w.need_near = 1.0
	w.tilt_up = 0.0
	w.come_near = 1.0
	w.wait = 99.0
	w.mode = "idle"
	w.focus = Vector3(w.place.x,w.height_now+0.4,w.place.y)
	w.step(0.001)
	w.update_camera(0.0)
	w.update_camera(1.0)

func run():
	var c = Collection.new()
	for id in LOOK if OS.get_environment("MUNDO")=="" else [OS.get_environment("MUNDO")]:
		c.pets[id].age = 330.0
		var w = World.new()
		root.add_child(w)
		w.setup(id,c.pets[id])
		w.immerse()
		w.set_process(false)
		var views = LOOK[id].duplicate()
		# As pedras maiores do lugar, e um pinheiro, tirados do próprio cenário.
		var rocks = []
		for key in w.props:
			for e in w.props[key].list:
				var kind: String = w.props[key].mesh
				var o: Vector3 = e[0].origin
				if kind in ["rock_a","rock_b","rock_c","rockshard","crystal","snowpine"] and Vector2(o.x,o.z).length()<8.5:
					rocks.append([e[0].basis.x.length(),kind,Vector2(o.x,o.z)])
		rocks.sort_custom(func(a,b): return a[0]>b[0])
		var had = {}
		for r in rocks:
			if not had.has(r[1]):
				had[r[1]] = true
				views.append([r[1],r[2],atan2(r[2].x,r[2].y)])
		for v in views:
			if v[1]==Vector2.INF:
				continue
			for gap in [2.2,3.4,4.8]:
				frame(w,v[1],v[2],gap)
				await shot("%s_%s_%d"%[id,v[0],roundi(gap*10)])
		# A casa aberta, vista de fora.
		if w.home:
			w.place = w.home.plan.p
			w.indoors = true
			w.home.opened = 1.0
			w.home.told = -1.0
			w.home.step(0.0)
			w.yaw = atan2(w.home.plan.dir.x,w.home.plan.dir.y)+0.5
			w.distance = 8.0
			w.pitch = 0.45
			w.height_now = w.on_ground(w.place).y
			w.focus = Vector3(w.place.x,w.height_now+0.4,w.place.y)
			w.peek_wait = 9.0; w.tilt_up = 0.0; w.come_near = 1.0; w.need_up = 0.0; w.need_near = 1.0; w.touched = 0.0
			w.update_camera(1.0)
			await shot("%s_casa"%id)
		w.queue_free()
		await process_frame
	quit()
