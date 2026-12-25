extends Node3D
# Peixinhos: passeiam pela água funda, fogem de quem os persegue e, de vez em
# quando, saltam. Pegos, voltam pequenos em outro canto e crescem de novo.

const COLORS = ["#ff9450","#fff1e2","#ffcf5a","#ff7a6b","#8fc7ff","#ffb0d8"]
var world: Node3D
var waters: Array[Vector2] = []
var list: Array = []
var clock: float = 0.0
var lit: float = 0.0
var cove: Array[Vector2] = []
var leap_wait: float = 3.0

func setup(owner_world: Node3D, amount: int) -> void:
	world = owner_world
	var x = -11.5
	while x<11.5:
		var y = -11.5
		while y<11.5:
			var p = Vector2(x,y)
			if world.inside(p,0.86) and deep(p):
				waters.append(p)
			y += 0.45
		x += 0.45
	for p in waters:
		if p.distance_to(world.home.porch())<2.6:
			cove.append(p)
	var shader = Shader.new()
	shader.code = """
shader_type spatial;
uniform vec4 tint : source_color;
uniform float beat = 6.0;
uniform float night = 0.0;
varying vec4 paint;
void vertex(){
	paint = COLOR;
	VERTEX.x += sin(VERTEX.z*8.0+TIME*beat)*0.16*(0.22-VERTEX.z);
}
void fragment(){ ALBEDO = paint.rgb*tint.rgb; ROUGHNESS = 0.4; RIM = 0.3; EMISSION = ALBEDO*vec3(1.3,1.9,2.0)*night*(0.75+0.25*sin(TIME*1.5+beat)); }
"""
	for i in range(amount):
		var node = MeshInstance3D.new()
		node.mesh = load("res://models/fish.res")
		var mat = ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("tint",Color(COLORS[i%COLORS.size()]))
		mat.set_shader_parameter("beat",7.0+i%5)
		node.material_override = mat
		add_child(node)
		var p = waters[world.rng.randi()%waters.size()]
		list.append({"node":node,"p":p,"goal":p,"heading":world.rng.randf()*TAU,"speed":0.5,"size":world.rng.randf_range(0.85,1.35),"grow":1.0,"gone":0.0,"leap":0.0,"low":world.rng.randf_range(0.20,0.42)})

func deep(p: Vector2) -> bool:
	return world.height(p)<world.water_level()-0.42

func near(p: Vector2, reach: float) -> Dictionary:
	var best = {}
	for f in list:
		if f.gone<=0.0 and f.grow>0.5 and p.distance_to(f.p)<reach:
			reach = p.distance_to(f.p)
			best = f
	return best

func catch_fish(f: Dictionary) -> void:
	f.gone = 14.0
	f.node.hide()

func step(delta: float) -> void:
	var hunter: Vector2 = world.place
	var asleep = range(world.bodies.size()).any(func(i): return world.of(i,&"mode")=="sleep")
	clock += delta
	if absf(lit-world.night)>0.01:
		lit = world.night
		for f in list:
			f.node.material_override.set_shader_parameter("night",lit)
	leap_wait -= delta
	for f in list:
		if f.gone>0.0:
			f.gone -= delta
			if f.gone<=0.0:
				var spot = waters[world.rng.randi()%waters.size()]
				if spot.distance_to(hunter)<4.0:
					f.gone = 0.5
					continue
				f.p = spot
				f.goal = spot
				f.grow = 0.25
				f.node.show()
			else:
				continue
		f.grow = minf(1.0,f.grow+delta*0.05)
		# Foge de quem estiver mais perto dele dentro da água.
		var away := Vector2(99,99)
		var scared = false
		for i in range(world.bodies.size()):
			if world.of(i,&"swimming"):
				var gap: Vector2 = f.p-world.of(i,&"place")
				var wanted = world.of(i,&"mode")=="hunt" and is_same(f,world.of(i,&"hunted"))
				if gap.length()<(2.6 if wanted else 1.2) and gap.length()<away.length():
					away = gap
					scared = true
		var way: Vector2 = f.goal-f.p
		if scared:
			# Foge para o lado de fora, com um zigue-zague.
			way = away.normalized().rotated(sin(clock*2.2+f.size*9.0)*0.9)
		elif way.length()<0.4 or world.rng.randf()<delta*0.05:
			f.goal = waters[world.rng.randi()%waters.size()]
			# Enquanto ela dorme, metade do cardume vem para a entrada da gruta.
			if asleep and f.size>1.05 and not cove.is_empty():
				f.goal = cove[world.rng.randi()%cove.size()]
			if f.goal.distance_to(f.p)>5.0:
				f.goal = f.p+(f.goal-f.p).normalized()*3.0
		var pace = 1.55 if scared else 0.55
		f.speed = lerpf(f.speed,pace,minf(delta*4.0,1.0))
		var aim = way.normalized()
		# Só segue por onde há água funda.
		if not deep(f.p+aim*0.5):
			for turn in [0.6,-0.6,1.2,-1.2,1.9,-1.9,PI]:
				if deep(f.p+aim.rotated(turn)*0.5):
					aim = aim.rotated(turn)
					break
			if not scared:
				f.goal = f.p+aim*2.0
		f.heading = lerp_angle(f.heading,atan2(aim.x,aim.y),minf(delta*(7.0 if scared else 2.5),1.0))
		var next: Vector2 = f.p+Vector2(sin(f.heading),cos(f.heading))*f.speed*delta
		if deep(next):
			f.p = next
		var y = maxf(world.water_level()-f.low,world.height(f.p)+0.14)
		var pitch = 0.0
		if f.leap>0.0:
			f.leap -= delta
			var k = 1.0-clampf(f.leap/0.9,0.0,1.0)
			y = lerpf(y,world.water_level()+0.75,sin(k*PI))
			pitch = -cos(k*PI)*0.9
			if f.leap<=0.0:
				world.ring_at(f.p)
		f.node.position = Vector3(f.p.x,y,f.p.y)
		f.node.rotation = Vector3(pitch,f.heading,0)
		f.node.scale = Vector3.ONE*f.size*f.grow
	if leap_wait<=0.0:
		leap_wait = world.rng.randf_range(2.5,6.0)
		var f = near(hunter,7.0)
		if not f.is_empty() and f.p.distance_to(hunter)>1.5:
			f.leap = 0.9
			world.ring_at(f.p)
			world.sound.emit("splash",1.2)
