extends Node3D
# Floresta viva: cada árvore nasce, cresce, amadurece, envelhece, seca e vira
# adubo para a próxima. O tempo faz isso sozinho; o Musgo acelera e cuida.

enum {SEED,SAPLING,YOUNG,ADULT,OLD,DRY,STUMP}
const LASTS = [24.0,40.0,55.0,190.0,45.0,70.0,40.0]
var world: Node3D
var list: Array = []
var fallen: int = 0
var born: int = 0

func adopt(o: Dictionary, root: Node3D) -> void:
	var number = list.size()
	var rng: RandomNumberGenerator = world.rng
	var model = world.model
	o.size = rng.randf_range(0.85,1.25)
	o.green = [Color("#6fb457"),Color("#4f9d5c"),Color("#86bd52"),Color("#5aa86f")][number%4]
	root.rotation.y = rng.randf()*TAU
	model.ellipsoid(root,Vector3(0,0.0,0),Vector3(0.72,0.09,0.72),Color("#7d5a42"))
	o.body = model.pivot(root,Vector3.ZERO)
	o.trunk = world.prop_node(o.body,"trunk",Color("#8f6a55"))
	o.crown = world.prop_node(o.body,"crown",o.green)
	o.crown.position.y = 2.15
	o.sprig = model.pivot(root,Vector3.ZERO)
	for side in [-1,1]:
		model.ellipsoid(o.sprig,Vector3(side*0.09,0.16,0),Vector3(0.20,0.05,0.11),Color("#9be06c"),Vector3(0,0,side*0.5))
	model.cone(o.sprig,Vector3(0,0.08,0),0.022,0.18,Color("#74b85a"),Vector3.ZERO)
	o.stub = model.pivot(root,Vector3.ZERO)
	model.cone(o.stub,Vector3(0,0.12,0),0.24,0.30,Color("#8f6a55"),Vector3.ZERO).mesh.top_radius = 0.19
	model.ellipsoid(o.stub,Vector3(0,0.27,0),Vector3(0.36,0.03,0.36),Color("#dcb98a"))
	var keep = model.accent
	model.accent = Color("#f0a04a")
	for d in [[Vector3(0.24,0.02,0.10),0.13],[Vector3(-0.20,0.02,0.17),0.16],[Vector3(0.02,0.26,-0.04),0.11]]:
		model.ellipsoid(o.stub,d[0]+Vector3(0,d[1]*0.6,0),Vector3(d[1]*0.55,d[1]*1.4,d[1]*0.55),Color("#f4ead8"))
		model.wavy_cap(o.stub,d[0]+Vector3(0,d[1]*1.0,0),d[1],d[1]*0.75,Vector3.ZERO,d[1]*30.0,6)
	model.accent = keep
	o.leaves = null
	# Uma floresta já crescida, com um pouco de cada idade.
	o.phase = int(world.elder.grown.get(o.key,[ADULT,ADULT,YOUNG,ADULT,SAPLING,OLD,ADULT,SEED][number%8]))
	o.phase = clampi(o.phase,SEED,STUMP)
	o.age = LASTS[o.phase]*rng.randf_range(0.05,0.7)
	o.grow = [0.0,0.16,0.55,1.0,1.0,1.0,0.0][o.phase]
	o.gold = 1.0 if o.phase==OLD or o.phase==DRY else 0.0
	o.bare = 1.0 if o.phase>=DRY else 0.0
	o.tip = 1.0 if o.phase==STUMP else 0.0
	o.lean = rng.randf()*TAU
	o.sway = 0.0
	list.append(o)
	show_tree(o)

func wants(o: Dictionary) -> bool:
	return o.phase!=ADULT and o.phase!=STUMP or o.phase==ADULT and o.age>25.0

# O que acontece quando o Musgo cuida desta árvore.
func tend(o: Dictionary) -> String:
	o.sway = 1.0
	match o.phase:
		SEED:
			next(o)
			return "acordou uma sementinha!"
		SAPLING, YOUNG:
			next(o)
			return "fez a árvore crescer!"
		ADULT:
			o.age = 0.0
			world.fruit_from(o.p)
			return "balançou a árvore e caiu uma fruta!"
		OLD:
			o.age = maxf(0.0,o.age-30.0)
			return "abraçou uma árvore velhinha."
		DRY:
			next(o)
			return "devolveu a árvore seca para a terra."
	next(o)
	return "plantou uma nova semente!"

func next(o: Dictionary) -> void:
	o.phase = (o.phase+1)%7
	o.age = 0.0
	o.wilted = o.phase==DRY
	world.elder.grown[o.key] = o.phase
	if o.phase==STUMP:
		fallen += 1
		if o.p.distance_to(world.place)<7.0:
			world.sound.emit("crack",0.6)
	elif o.phase==SEED:
		born += 1

func step(delta: float) -> void:
	var hurry = 1.8 if world.weather=="rain" else 1.0
	for o in list:
		o.age += delta*(hurry if o.phase<=YOUNG else 1.0)
		if o.age>LASTS[o.phase]:
			next(o)
		var goal = [0.0,0.16+0.14*minf(o.age/LASTS[1],1.0),0.40+0.40*minf(o.age/LASTS[2],1.0),1.0,1.0,1.0,1.0][o.phase]
		if o.phase==STUMP:
			# Tomba devagar e some na terra.
			o.tip = minf(1.0,o.tip+delta*0.45)
			if o.tip>=1.0:
				o.grow = 0.0
		else:
			o.tip = 0.0
			o.grow = move_toward(o.grow,goal,delta*0.28)
		o.gold = move_toward(o.gold,1.0 if o.phase in [OLD,DRY] else 0.0,delta*0.10)
		o.bare = move_toward(o.bare,1.0 if o.phase in [DRY,STUMP] else 0.0,delta*(0.10 if o.phase==DRY else 1.0))
		o.sway = move_toward(o.sway,0.0,delta*0.6)
		falling_leaves(o)
		show_tree(o)

func falling_leaves(o: Dictionary) -> void:
	var shed = (o.phase==OLD and o.gold>0.5) or (o.phase==DRY and o.bare<0.95) or o.sway>0.3 and o.grow>0.5
	if shed and o.leaves==null:
		o.leaves = world.spray([Color("#ffd257"),Color("#f0953c"),Color("#c96a3a")] if o.gold>0.3 else [o.green.lightened(0.3),o.green,o.green],12,3.2,0.055)
		o.leaves.reparent(self,false)
		o.leaves.position = world.on_ground(o.p,2.1*o.size)
		o.leaves.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		o.leaves.emission_sphere_radius = 0.8*o.size
		o.leaves.direction = Vector3.DOWN
		o.leaves.spread = 40
		o.leaves.gravity = Vector3(0.10,-0.35,0)
		o.leaves.initial_velocity_min = 0.1
		o.leaves.initial_velocity_max = 0.35
	if o.leaves:
		o.leaves.emitting = shed
		if not shed and o.sway<=0.0 and o.phase<OLD:
			o.leaves.queue_free()
			o.leaves = null

func show_tree(o: Dictionary) -> void:
	var g: float = o.grow
	var standing = g>0.02
	o.body.visible = standing
	o.body.scale = Vector3(lerpf(0.35,1.0,g),lerpf(0.10,1.0,g),lerpf(0.35,1.0,g))*o.size
	var shake = sin(world.clock*13.0)*0.05*o.sway
	var fall = o.tip*o.tip*1.5
	o.body.rotation = Vector3(cos(o.lean)*fall+shake,0,sin(o.lean)*fall+shake)
	o.body.position.y = -0.7*smoothstep(0.75,1.0,o.tip)
	var leafy = 1.0-o.bare
	o.crown.visible = leafy>0.04 and o.tip<0.5
	o.crown.scale = Vector3.ONE*maxf(leafy,0.05)*(1.0+0.02*sin(world.clock*1.3+o.lean))
	var tone: Color = o.green.lightened(0.18*(1.0-g)).lerp(Color("#f2ae3e"),o.gold)
	o.crown.material_override.set_shader_parameter("albedo",tone)
	o.trunk.material_override.set_shader_parameter("albedo",Color("#8f6a55").lerp(Color("#a59a90"),o.bare))
	o.sprig.visible = o.phase==SEED or o.phase==SAPLING and g<0.14
	o.sprig.scale = Vector3.ONE*(0.35+0.9*minf(o.age/LASTS[0],1.0) if o.phase==SEED else 1.3)
	o.stub.visible = o.phase==STUMP and o.tip>0.35 or o.phase==SEED and o.age<8.0
	o.stub.scale = Vector3.ONE*(smoothstep(0.35,0.8,o.tip) if o.phase==STUMP else 1.0-smoothstep(3.0,8.0,o.age))*o.size
	o.stub.scale = o.stub.scale.max(Vector3.ONE*0.01)
