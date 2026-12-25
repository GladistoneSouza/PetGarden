extends SceneTree
# Experimento: numa vida comum, a Foxy junta "soprar faz gelo" com "a bola vai longe
# no gelo" e prepara a própria pista? E isso muda o jogo?
#   godot --headless --path . --script res://ferramentas/plano.gd -- <modo> <semente>
# completo    40 minutos de vida; nasce sem saber nada
# sem_juntar  mesma vida, mas esquece o que muda o chão, então nunca tem como planejar
# Uma bola a cada 45 segundos: metade na margem do lago, metade na neve perto de uma
# escultura longe do lago. Só estas últimas contam, nos 20 minutos finais.
const World = preload("res://scripts/world.gd")
const State = preload("res://scripts/pet_state.gd")
const Discovery = preload("res://scripts/discovery.gd")

class Life extends "res://scripts/world.gd":
	var kicks = []
	var plans = 0
	var counting = false
	var in_item_update = false
	var first_floor = ""
	var contacts = 0
	var ice_contacts = 0
	var collisions = 0
	var carried_ball = 0

	var replayed_ball = 0
	var skip_ball_obstacles = false

	func blocks_near(p: Vector2) -> Array:
		if skip_ball_obstacles:
			return []
		return super.blocks_near(p)

	func replay_distance(delta: float, skip: bool) -> float:
		var live = item
		var live_mode = mode
		var node: Node3D = live.node
		var start = node.transform
		item = live.duplicate()
		item.life = 0.0
		mode = "idle"
		skip_ball_obstacles = skip
		for frame in range(roundi(3.0 / delta)):
			super.update_item(delta)
		var distance = Vector2(node.position.x - start.origin.x, node.position.z - start.origin.z).length()
		node.transform = start
		skip_ball_obstacles = false
		mode = live_mode
		item = live
		return distance

	func replay_prepared_kick(delta: float) -> void:
		if item.kicks != 1 or item.roll.floor != "ice":
			return
		var ball: int = item.node.get_instance_id()
		if ball != carried_ball or ball == replayed_ball:
			return
		replayed_ball = ball
		print("REPLAY " + JSON.stringify({
			"com_obstaculos": replay_distance(delta, false),
			"sem_obstaculos": replay_distance(delta, true),
		}))

	func get_ready() -> bool:
		var yes = super.get_ready()
		if yes and counting:
			plans += 1
			carried_ball = item.node.get_instance_id()
		return yes

	func floor_at(p: Vector2) -> String:
		var floor = super.floor_at(p)
		if in_item_update:
			if contacts == 0:
				first_floor = floor
			contacts += 1
			ice_contacts += int(floor == "ice")
		return floor

	func update_item(delta: float) -> void:
		if not counting or not item.has("roll"):
			super.update_item(delta)
			return
		replay_prepared_kick(delta)
		var node: Node3D = item.node
		var from = Vector2(node.position.x, node.position.z)
		var travel = Vector2(item.v.x, item.v.z) * delta
		# Parada completa encerra a amostragem de atrito, mesmo se a Foxy ainda está chegando.
		in_item_update = travel.length_squared() > 0.000001
		super.update_item(delta)
		if in_item_update and is_instance_valid(node):
			var to = Vector2(node.position.x, node.position.z)
			collisions += int(to.distance_squared_to(from + travel) > 0.000001)
		in_item_update = false

	func note_roll() -> void:
		if item.has("roll") and counting:
			var ball = Vector2(item.node.position.x, item.node.position.z)
			var distance = item.roll.from.distance_to(ball)
			kicks.append([item.roll.floor, distance])
			print("CONTATO " + JSON.stringify({
				"carregada": carried_ball == item.node.get_instance_id(),
				"primeiro_chute": item.kicks == 1,
				"mira": item.roll.floor,
				"primeiro_piso": first_floor,
				"contatos": contacts,
				"contatos_gelo": ice_contacts,
				"choques": collisions,
				"distancia": distance,
			}))
		reset_contact()
		super.note_roll()

	func drop_item() -> void:
		reset_contact()
		super.drop_item()

	func reset_contact() -> void:
		first_floor = ""
		contacts = 0
		ice_contacts = 0
		collisions = 0

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var a = OS.get_cmdline_user_args()
	var s = State.new()
	s.species = "frost"
	s.nature = State.BORN["frost"].duplicate()
	var w = Life.new()
	root.add_child(w)
	w.setup("frost",s)
	w.set_process(false)
	w.rng.seed = int(a[1])
	var throws = RandomNumberGenerator.new()
	throws.seed = 5000+int(a[1])
	var blocks = w.playthings.list.filter(func(o): return o.kind=="iceblock" and w.ice_in(o.p)<-1.8)
	var balls = 0
	var knew = {"bola":-1.0,"chao":-1.0}
	var turn = 0
	for i in range(40*60*10):
		w.step(0.1)
		s.energy = 90
		s.fullness = 80
		if a[0]=="sem_juntar":
			s.makes.clear()
		if knew.bola<0.0 and Discovery.best_floor(s)=="ice":
			knew.bola = i/600.0
		if knew.chao<0.0 and s.makes.get("iceblock",{}).get("n",0)>=2:
			knew.chao = i/600.0
		if i%450==449:
			var angle = throws.randf()*TAU
			var p = w.LAKE
			var by_block = turn%2==1
			turn += 1
			if by_block:
				p = blocks[throws.randi()%blocks.size()].p+Vector2.from_angle(angle)*throws.randf_range(2.0,4.0)
			else:
				while w.on_ice(p):
					p += Vector2.from_angle(angle)*0.1
			w.counting = by_block and i>=20*60*10
			if w.throw_item("ball",p):
				balls += int(w.counting)
	var ice = w.kicks.filter(func(k): return k[0]=="ice").size()
	print("PLANO "+JSON.stringify({"modo":a[0],"semente":int(a[1]),"bolas":balls,"planos":w.plans,"chutes":w.kicks.size(),"gelo":100.0*ice/maxi(1,w.kicks.size()),"longe":w.kicks.reduce(func(t,k): return t+k[1],0.0)/maxi(1,w.kicks.size()),"soube_bola":knew.bola,"soube_chao":knew.chao}))
	quit()
