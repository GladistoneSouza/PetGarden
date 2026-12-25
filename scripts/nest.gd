extends Node3D
# O ninho e o ovo. O ovo é um dicionário de collection.gd; aqui ele só aparece, treme,
# esquenta e abre. A cor e as escamas da casca já são as de quem vai nascer.

const Model = preload("res://scripts/pet_model.gd")
const Collection = preload("res://scripts/collection.gd")
const R = 0.58
const TALL = 0.40
const WIDE = 0.31
# Quanto falta para outro carinho no ovo valer.
const REST = 20.0
const SHELL = {"ember":Color("#e8693f"),"spore":Color("#b99cf2"),"moss":Color("#79b85c"),"frost":Color("#e6f0ff")}
const RING = {"ember":["rockshard",Color("#6a4a48"),0.26],"spore":["shroom_a",Color("#d9c08a"),0.26],"moss":["sprig",Color("#8a6a44"),0.42],"frost":["crystal",Color("#dbe9f8"),0.24]}
var world: Node3D
var at := Vector2.ZERO
var egg: Dictionary = {}
var body: Node3D
var low: MeshInstance3D
var top: MeshInstance3D
var band: MeshInstance3D
var band_mat: StandardMaterial3D
var burst: CPUParticles3D
var clock: float = 0.0
var shake: float = 0.0
var rest: float = 0.0
# Maior que zero durante o nascimento; negativo, ainda não começou.
var hatching: float = -1.0
var opened: bool = false

func setup(owner_world: Node3D) -> void:
	world = owner_world
	at = find_place()
	position = Vector3(at.x,world.surface(at),at.y)
	if world.id=="spore":
		# O da lagoa boia numa folha grande, na frente da gruta.
		var leaf = world.model.ellipsoid(self,Vector3(0,0.0,0),Vector3(1.55,0.07,1.45),Color("#5fae6a"))
		leaf.material_override.roughness = 0.45
	var how: Array = RING[world.id]
	for i in range(11):
		var a = float(i)*TAU/11.0
		var twig = world.model.ellipsoid(self,Vector3(cos(a)*0.42,0.05+0.02*(i%2),sin(a)*0.42),Vector3(0.34,0.13,0.17),how[1].darkened(0.09*(i%3)),Vector3(0.10*sin(i*2.0),-a+PI*0.5+0.25*sin(i*1.7),0.12))
		twig.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.model.ellipsoid(self,Vector3(0,0.01,0),Vector3(0.86,0.10,0.86),how[1].lightened(0.22))
	for i in range(5):
		var a = float(i)*TAU/5.0+0.5
		var item = MeshInstance3D.new()
		item.mesh = load("res://models/"+how[0]+".res")
		item.material_override = world.model.sprout_material(how[0],Color.WHITE)
		add_child(item)
		item.position = Vector3(cos(a)*0.50,0.0,sin(a)*0.50)
		item.rotation = Vector3(sin(a)*0.35,a,-cos(a)*0.35)
		item.scale = Vector3.ONE*how[2]*(1.0-0.18*(i%2))
	world.obstacles.append({"p":at,"r":R,"h":0.5})
	world.of(0,&"nav").block(at,R)

# Perto da porta de casa, com espaço em volta para os dois chegarem.
func find_place() -> Vector2:
	var door: Vector2 = world.home.porch()
	var nav = world.nav
	var best = nav.free_spot(door+world.home.plan.dir*2.0)
	var score = INF
	var wet: bool = world.id=="spore"
	for ring in range(26):
		for k in range(28):
			var p = door+Vector2.from_angle(k*TAU/28.0)*(1.5+ring*0.35)
			var slope: float = world.steepness(p)
			var cost = p.distance_to(door)+slope*2.0-(p-door).normalized().dot(world.home.plan.dir)*0.4
			if cost>=score or wet!=(world.height(p)<world.water_level()-0.30) or not wet and world.height(p)<world.water_level()+0.06 or slope>0.8 and not wet or nav.blocked(p):
				continue
			# Nada de árvore ou arco entre o ovo e quem olha de frente para a casa.
			for o in world.obstacles:
				if not o.has("home"):
					cost += 3.0*maxf(0.0,1.0-maxf(0.0,world.gap_to(o.p,p,p+world.home.plan.dir*4.5)-o.r)/0.9)
			if cost>=score:
				continue
			var open = true
			for j in range(12):
				var q = p+Vector2.from_angle(j*TAU/12.0)*(R+world.traits.body+0.35)
				open = open and not nav.blocked(q) and world.inside(q,0.86)
			if open:
				score = cost
				best = p
	return best

func waiting() -> bool:
	return not egg.is_empty() and hatching<0.0

func ready_part() -> float:
	return Collection.ready_part(egg)

# ---------------------------------------------------------------- casca

func seam(a: float) -> float:
	return 0.10+0.13*(absf(fposmod(a*8.0/TAU,1.0)-0.5)*4.0-1.0)

func shell_point(a: float, y: float, swell: float = 1.0) -> Vector3:
	var r = sqrt(maxf(0.0,1.0-y*y))*(1.0-0.20*y)*WIDE*swell
	return Vector3(cos(a)*r,(y+0.86)*TALL,sin(a)*r)

func shell_part(upper: bool, mat: Material) -> MeshInstance3D:
	var tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides = 48
	var rows = 14
	var col: Color = SHELL[world.id]
	for row in range(rows):
		for s in range(sides):
			var q = []
			for d in [[0,0],[1,0],[1,1],[0,1]]:
				var a = float(s+d[0])*TAU/sides
				var k = sin(float(row+d[1])/rows*PI*0.5)
				var edge = seam(a)
				q.append(shell_point(a,lerpf(edge,1.0,k) if upper else lerpf(edge,-1.0,k)))
			for i in ([0,3,2,0,2,1] if not upper else [0,2,3,0,1,2]):
				tool.set_color(col.lightened(0.18*clampf(q[i].y/TALL-0.6,0.0,1.0)))
				tool.add_vertex(q[i])
	tool.index()
	tool.generate_normals()
	var item = MeshInstance3D.new()
	item.mesh = tool.commit()
	item.material_override = mat
	body.add_child(item)
	# Por dentro, a casca é lisa e clara.
	var lining = MeshInstance3D.new()
	lining.mesh = item.mesh
	var pale = StandardMaterial3D.new()
	pale.albedo_color = Color("#fff3df")
	pale.roughness = 0.6
	pale.cull_mode = BaseMaterial3D.CULL_FRONT
	lining.material_override = pale
	lining.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	item.add_child(lining)
	return item

func show_egg(what: Dictionary) -> void:
	clear()
	egg = what
	opened = false
	hatching = -1.0
	build_shell(egg.look)

# A casca que ficou no ninho depois do nascimento.
func show_open(look: Dictionary) -> void:
	clear()
	egg = {}
	opened = true
	build_shell(look)
	top.hide()

func clear() -> void:
	if body:
		body.queue_free()
		body = null

func build_shell(look: Dictionary) -> void:
	body = Node3D.new()
	add_child(body)
	body.position.y = 0.05
	# Um corpo que nunca aparece empresta a pele de quem vai nascer.
	var lender = Model.new()
	lender.looks = look
	lender.wear(world.id)
	var mat: ShaderMaterial = lender.skin(world.id+"_leg")
	mat.set_shader_parameter("often",3.4)
	mat.set_shader_parameter("cover_often",2.6)
	mat.set_shader_parameter("heat",0.8)
	var light: Color = lender.rune_tone
	lender.free()
	low = shell_part(false,mat)
	top = shell_part(true,mat)
	band_mat = world.model.material(light,0.4)
	band_mat.emission_enabled = true
	band_mat.emission = light
	band_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var strip = SurfaceTool.new()
	strip.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in range(96):
		var q = []
		for d in [[0,-1],[1,-1],[1,1],[0,1]]:
			var a = float(s+d[0])*TAU/96.0
			q.append(shell_point(a,seam(a)+0.055*d[1],1.03))
		for i in [0,2,1,0,3,2]:
			strip.add_vertex(q[i])
	strip.generate_normals()
	band = MeshInstance3D.new()
	band.mesh = strip.commit()
	band.material_override = band_mat
	band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(band)
	band.visible = not opened
	if burst==null:
		burst = world.spray([light.lightened(0.6),light,light],60,1.3,0.05)
		burst.one_shot = true
		burst.emitting = false
		burst.explosiveness = 0.9
		burst.direction = Vector3.UP
		burst.spread = 60
		burst.gravity = Vector3(0,-1.6,0)
		burst.initial_velocity_min = 1.0
		burst.initial_velocity_max = 2.6
		burst.position = position+Vector3(0,0.45,0)

# ---------------------------------------------------------------- cuidado e nascimento

func warm(hours: float) -> bool:
	if not waiting() or rest>0.0:
		return false
	rest = REST
	shake = 1.2
	egg.warm += hours
	world.tell_changed()
	return true

# O carinho de quem joga.
func tend() -> void:
	if not waiting():
		return
	shake = maxf(shake,0.8)
	if warm(0.5):
		world.sound.emit("sparkle",1.25)
		world.say("O ovo se mexeu! Já passou de %d%% do caminho." % floori(ready_part()*100.0) if ready_part()<0.99 else "O ovo está quase abrindo!",null)
	else:
		world.say("O ovo está quentinho. Daqui a pouco ele quer mais.",null)

func step(delta: float) -> void:
	clock += delta
	if world.id=="spore":
		position.y = world.water_level()+0.015*sin(clock*1.3)
		rotation.z = 0.02*sin(clock*0.9)
	rest = maxf(0.0,rest-delta)
	if body==null or opened:
		return
	if hatching<0.0:
		var part = ready_part()
		# Quanto mais perto de nascer, mais ele se mexe sozinho.
		if fmod(clock,lerpf(16.0,4.0,part))<delta and part>0.25:
			shake = maxf(shake,0.5+0.5*part)
		if part>=1.0 and clock>4.0 and world.item.is_empty():
			hatching = 0.0
			world.look_here = position+Vector3(0,0.35,0)
			world.say("O ovo está abrindo!",null)
			world.sound.emit("crack",1.3)
	else:
		var before = hatching
		hatching += delta
		shake = 0.8+hatching*0.5
		if before<1.4 and hatching>=1.4:
			world.sound.emit("crack",1.0)
		if before<2.6 and hatching>=2.6:
			world.sound.emit("party",1.1)
			burst.restart()
		if hatching>=2.6:
			var k = (hatching-2.6)/0.9
			top.position = Vector3(0.75*k,1.1*k-0.9*k*k,0.2*k)
			top.rotation.z = -2.6*k
			top.scale = Vector3.ONE*maxf(0.01,1.0-k*k)
			shake = 0.0
		if hatching>=3.5:
			top.hide()
			band.hide()
			opened = true
			hatching = -1.0
			world.look_here = null
			body.rotation = Vector3.ZERO
			egg = {}
			world.hatched.emit()
			return
	shake = maxf(0.0,shake-delta)
	body.rotation.z = sin(clock*21.0)*0.10*minf(shake,1.6)
	body.rotation.x = sin(clock*17.0)*0.06*minf(shake,1.6)
	band_mat.emission_energy_multiplier = 0.35+0.55*world.night+0.18*sin(clock*(1.5+4.0*ready_part()))+0.5*minf(shake,1.5)
