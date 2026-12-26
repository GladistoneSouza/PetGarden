extends Node3D
# A casa de cada criatura: uma construção oca, com porta, onde ela entra de
# verdade para dormir, descansar e guardar o que encontra. Quando ela está lá
# dentro, a parede entre ela e a câmera se desfaz.
#
# p: centro; dir: para onde a porta olha; r: raio que os outros contornam.
const PLANS = {
	"spore": {"p":Vector2(1.4,-5.2),"dir":Vector2(0,1),"r":2.25,"tall":2.0,"shelf":1.30,"name":"a gruta"},
	"ember": {"p":Vector2(-7.0,-7.0),"dir":Vector2(0.970,0.243),"r":2.95,"tall":4.5,"shelf":1.55,"name":"o vulcão"},
	"moss": {"p":Vector2(1.2,-7.7),"dir":Vector2(0,1),"r":1.40,"tall":1.9,"shelf":1.02,"name":"a casinha de bambu"},
	"frost": {"p":Vector2(-0.6,-7.4),"dir":Vector2(0,1),"r":2.40,"tall":3.4,"shelf":1.24,"name":"a caverna de gelo"},
}
# O montinho da despensa: ângulo e distância do centro. A entrada da gruta é água, então
# na lagoa ele fica na areia, mais para dentro.
const LARDER = {"spore":[-1.50,1.72],"ember":[-0.62,1.58],"moss":[-0.62,1.04],"frost":[-0.62,1.26]}
const STAGES = 8
const Keepsakes = preload("res://scripts/keepsakes.gd")
# Onde ficam as coisas ao lado da porta: ângulo e distância do centro.
const DOOR = {"spore":[0.55,2.35],"ember":[0.42,3.05],"moss":[0.62,1.55],"frost":[0.50,2.50]}
var world: Node3D
var plan: Dictionary
var shell: ShaderMaterial
var wall_shader: Shader
var walls: Array = []
var petals: Dictionary = {}
var crater: Node3D
var opened: float = 0.0
var told: float = 0.0
var pieces: Array = []
var stash: Array = []
var larder: Array = []
var doorstep: Array = []
var emblem: Dictionary = {}
var shown: float = 0.0
var light: OmniLight3D
var stalks: Array = []
var stick: Node3D
# A vara a caminho da casa: de onde saiu, para onde vai e quanto já andou (0 a 1).
var laying: Dictionary = {}
var motes: CPUParticles3D

func setup(owner_world: Node3D) -> void:
	world = owner_world
	plan = PLANS[world.id]
	position = Vector3(plan.p.x,floor_height(),plan.p.y)
	rotation.y = atan2(plan.dir.x,plan.dir.y)
	light = OmniLight3D.new()
	light.omni_range = 3.4
	light.omni_attenuation = 1.4
	light.light_color = {"ember":Color("#ff8a3c"),"spore":Color("#8fe6e0"),"moss":Color("#ffe6a0"),"frost":Color("#8fd4ff")}[world.id]
	light.position = Vector3(0,1.1,-0.2)
	add_child(light)
	call("build_"+world.id)
	show_stash()
	show_pantry()

func floor_height() -> float:
	return 0.0 if world.id=="spore" else world.height(plan.p)

func porch() -> Vector2:
	return plan.p+plan.dir*(plan.r+world.traits.body+0.25)

func holds(p: Vector2) -> bool:
	return p.distance_to(plan.p)<plan.r

# O toque pegou na casa? Percorre o raio e compara com um cone largo.
func touched_by(from: Vector3, dir: Vector3) -> bool:
	for i in range(160):
		var q = from+dir*(i*0.25)-Vector3(plan.p.x,position.y,plan.p.y)
		var tall: float = plan.tall
		if q.y>0.0 and q.y<tall and Vector2(q.x,q.z).length()<plan.r*(1.0-0.62*q.y/tall):
			return true
	return false

# ---------------------------------------------------------------- paredes

func sculpted(mesh: String, glow: float) -> void:
	var node = MeshInstance3D.new()
	node.mesh = load("res://models/"+mesh+".res")
	shell = wall_material(Color.WHITE,1.35,1.0)
	shell.set_shader_parameter("glow",glow)
	node.material_override = shell
	add_child(node)

func wall_material(tint: Color, depth: float, bite: float) -> ShaderMaterial:
	if wall_shader==null:
		make_wall_shader()
	var mat = ShaderMaterial.new()
	mat.shader = wall_shader
	mat.set_shader_parameter("centre",Vector3(plan.p.x,position.y,plan.p.y))
	mat.set_shader_parameter("radius",plan.r)
	mat.set_shader_parameter("tall",plan.tall)
	mat.set_shader_parameter("tint",tint)
	mat.set_shader_parameter("depth",depth)
	mat.set_shader_parameter("bite",bite)
	walls.append(mat)
	return mat

func make_wall_shader() -> void:
	var shader = Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled;
uniform vec3 centre;
uniform float radius = 2.0;
uniform float tall = 2.0;
uniform float open = 0.0;
uniform float glow = 0.0;
uniform float depth = 1.35;
uniform float bite = 1.0;
uniform vec4 tint : source_color = vec4(1.0);
varying vec3 wp;
varying vec3 paint;
// Distância até a borda entre duas pedras: vira rachadura.
vec3 seed3(vec3 p){
	uvec3 q = uvec3(ivec3(floor(p+0.5))+4096);
	uint h = q.x*1597334677u ^ q.y*3812015801u ^ q.z*2912667907u;
	h = (h^(h>>15u))*2246822519u; h ^= h>>13u;
	return vec3(float(h&1023u),float((h>>10u)&1023u),float((h>>20u)&1023u))/1023.0;
}
float crack(vec3 p){
	vec3 i = floor(p); vec3 f = fract(p);
	float a = 9.0; float b = 9.0;
	for (int x=-1;x<=1;x++) for (int y=-1;y<=1;y++) for (int z=-1;z<=1;z++){
		vec3 g = vec3(float(x),float(y),float(z));
		vec3 r = g+seed3(i+g)-f;
		float d = dot(r,r);
		if (d<a){ b = a; a = d; } else if (d<b) b = d;
	}
	return sqrt(b)-sqrt(a);
}
void vertex(){
	wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	paint = COLOR.rgb;
}
void fragment(){
	vec2 toward = normalize(CAMERA_POSITION_WORLD.xz-centre.xz);
	float side = dot(wp.xz-centre.xz,toward)/radius;
	float up = (wp.y-centre.y)/tall;
	float cut = bite*open*smoothstep(-0.20,0.12,side+up*0.55-0.08)*smoothstep(0.02,0.09,up);
	// Corte limpo, com um filete claro na beirada, como casca de barro partida.
	float left = (0.48-cut)/max(fwidth(cut),0.0001);
	if (left<0.0) discard;
	float lip = step(0.001,cut)*(1.0-smoothstep(1.5,3.0,left));
	vec3 c = pow(paint,vec3(depth))*tint.rgb;
	if (!FRONT_FACING) c *= 0.45;
	ALBEDO = c;
	ROUGHNESS = 0.9;
	RIM = 0.15;
	if (glow>0.0){
		// Camadas de rocha e fendas por onde a lava brilha, mais fortes lá dentro.
		float dark = 1.0-smoothstep(0.42,0.75,paint.r-paint.b);
		float band = sin((wp.y+0.18*sin(wp.x*2.1)+0.18*sin(wp.z*2.7))*7.0);
		c *= 1.0+0.16*band*dark;
		float seam = crack(wp*vec3(1.15,0.85,1.15));
		float inner = 1.0-smoothstep(0.0,0.06,length(vec3((wp.x-centre.x)/2.10,(wp.y-centre.y)/2.65,(wp.z-centre.z)/2.10))-1.0);
		float hot = (1.0-smoothstep(0.015,0.07,seam))*dark*mix(0.35*(1.0-smoothstep(0.15,0.6,up)),1.0,inner);
		c = mix(c,vec3(1.0,0.42,0.08),hot);
		c *= 1.0-0.35*(1.0-smoothstep(0.05,0.20,seam))*dark*(1.0-hot);
		ALBEDO = c;
		EMISSION = vec3(1.0,0.38,0.06)*hot*(0.78+0.34*sin(TIME*1.1-wp.y*1.6+0.6*sin(wp.x+wp.z)));
	}
	ALBEDO = mix(ALBEDO,clamp(paint*tint.rgb*0.55+0.42,0.0,1.0),lip*0.75);
	EMISSION += c*glow*smoothstep(0.42,0.75,paint.r-paint.b);
}
"""
	wall_shader = shader

func build_ember() -> void:
	sculpted("volcano",0.75)
	var model = world.model
	# Poças de lava e cristais lá dentro.
	for d in [[Vector3(-1.35,0.03,-0.75),0.75],[Vector3(1.25,0.03,-1.0),0.62],[Vector3(0,3.80,0),1.55]]:
		var pool = model.ellipsoid(self,d[0],Vector3(d[1],0.07,d[1]),Color("#ffb43a"))
		pool.material_override.emission_enabled = true
		pool.material_override.emission = Color("#ff5a1a")
		pool.material_override.emission_energy_multiplier = 0.8
		crater = pool
	for d in [[Vector3(-0.55,0,-1.55),0.62,Color("#b795ff")],[Vector3(0.45,0,-1.60),0.50,Color("#ffc27a")],[Vector3(1.60,0,0.10),0.55,Color("#b795ff")]]:
		var gem = world.prop_node(self,"crystal",d[2])
		gem.position = d[0]
		gem.scale = Vector3.ONE*d[1]
		gem.material_override.emission_enabled = true
		gem.material_override.emission = d[2].darkened(0.35)
		gem.material_override.emission_energy_multiplier = 0.6

	# Brasas subindo dentro do covil.
	motes = world.spray([Color("#ffe08a"),Color("#ff9a3c"),Color("#ff4a1c")],26,3.6,0.026)
	motes.position = position+Vector3(0,0.15,0)
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = Vector3(1.5,0.1,1.5)
	motes.direction = Vector3.UP
	motes.spread = 25
	motes.gravity = Vector3(0,0.06,0)
	motes.initial_velocity_min = 0.25
	motes.initial_velocity_max = 0.55

# Geleira oca: ninho de neve fofa, cristais acesos e pó de gelo no ar.
func build_frost() -> void:
	sculpted("glacier",0.0)
	for d in [[Vector3(-1.25,0,-0.75),0.55,Color("#9fd4ff")],[Vector3(1.20,0,-0.85),0.48,Color("#b9b4ff")],[Vector3(0.10,0,-1.45),0.62,Color("#a5ecf5")]]:
		var gem = world.prop_node(self,"crystal",d[2])
		gem.position = d[0]
		gem.scale = Vector3.ONE*d[1]
		gem.material_override.emission_enabled = true
		gem.material_override.emission = Color("#2f7ff5")
		gem.material_override.emission_energy_multiplier = 0.6
	motes = world.spray([Color("#ffffff"),Color("#cfeeff"),Color("#9fd4ff")],18,4.0,0.018)
	motes.position = position+Vector3(0,1.2,0)
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	motes.emission_sphere_radius = 1.0
	motes.direction = Vector3.DOWN
	motes.spread = 60
	motes.gravity = Vector3(0,-0.03,0)
	motes.initial_velocity_min = 0.05
	motes.initial_velocity_max = 0.18

func build_spore() -> void:
	sculpted("grotto",0.0)
	for d in [[Vector3(-0.95,-0.42,0.75),0.42,Color("#ff8fa6")],[Vector3(1.05,-0.42,0.80),0.36,Color("#ffb867")],[Vector3(-1.15,-0.05,-0.35),0.30,Color("#c79bf0")]]:
		var coral = world.prop_node(self,"coral",d[2])
		coral.position = d[0]
		coral.scale = Vector3.ONE*d[1]

# ---------------------------------------------------------------- casinha

# Vara de bambu curva: um tubo com nós.
func cane(points: PackedVector3Array, radius: float, col: Color) -> MeshInstance3D:
	var verts = PackedVector3Array()
	var cols = PackedColorArray()
	var index = PackedInt32Array()
	var walked = 0.0
	for i in range(points.size()):
		var ahead = (points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]).normalized()
		var side = ahead.cross(Vector3(0.13,0.31,0.94)).normalized()
		var over = ahead.cross(side)
		if i>0:
			walked += points[i].distance_to(points[i-1])
		var knot = 1.0 if i%4==0 else 0.0
		for k in range(7):
			var a = k*TAU/7.0
			verts.append(points[i]+(side*cos(a)+over*sin(a))*radius*(1.0+0.28*knot))
			cols.append(col.lightened(0.35) if knot>0.5 else col.darkened(0.10*absf(sin(walked*2.0))))
		if i>0:
			for k in range(7):
				var a = (i-1)*7+k
				var b = (i-1)*7+(k+1)%7
				index.append_array([a,a+7,b,b,a+7,b+7])
	var arrays = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = index
	var pole = world.model.add_surface(self,arrays,Vector3.ZERO,Vector3.ZERO,wall_material(Color.WHITE,1.0,0.85))
	pole.set_meta("tips",[points[0],points[-1]])
	return pole

# Uma cor por material, reaproveitado entre folhas iguais.
func petal(col: Color) -> ShaderMaterial:
	if not petals.has(col):
		petals[col] = wall_material(col,0.0,0.85)
	return petals[col]

func dome(a: float, lift: float) -> Vector3:
	# Ponto na cúpula: a em volta, lift de 0 (chão) a 1 (topo).
	var r = 1.22*sqrt(maxf(0.0,1.0-pow(lift,2.4)))
	return Vector3(sin(a)*r,lift*1.78,cos(a)*r)

# O chão desce em volta da casa: a base acompanha o terreno e o topo fica onde está.
func rooted(points: PackedVector3Array) -> PackedVector3Array:
	for i in range(points.size()):
		points[i].y += ground_by(points[i])*clampf(1.0-points[i].y/1.78,0.0,1.0)
	return points

func ground_by(p: Vector3) -> float:
	var at = transform*p
	return world.height(Vector2(at.x,at.z))-position.y-0.05

func build_moss() -> void:
	# Cada Musgo trança a sua: a semente vem do save.
	var state = world.state
	if not state.grown.has("jeito"):
		state.grown["jeito"] = randi()%10
	var rng = RandomNumberGenerator.new()
	rng.seed = 100+int(state.grown["jeito"])
	var greens = [Color("#8fbf4f"),Color("#a9c65a"),Color("#c4b45a"),Color("#79ad4c")]
	var bloom = [Color("#b79af2"),Color("#f5a3c7"),Color("#ffe08a"),Color("#f7f3ff")][rng.randi()%4]
	var twist = rng.randf_range(0.25,0.75)*(1 if rng.randf()<0.5 else -1)
	pieces.clear()
	# 1 a 4: varas arqueadas de um lado ao outro, sem fechar a porta (ângulo 0).
	for stage in range(4):
		var group = Node3D.new()
		pieces.append([])
		for half in [-1,1]:
			var from = half*(0.80+stage*0.42+rng.randf_range(-0.05,0.05))
			var points = PackedVector3Array()
			for i in range(25):
				var k = i/24.0
				var lift = sin(k*PI)
				var a = from+k*twist
				var p = dome(a,pow(lift,0.8)) if k<0.5 else dome(a+PI-2.0*from*0.0 if absf(from)>1.35 else -from+k*twist*0.4+half*PI*0.55,pow(lift,0.8))
				points.append(p)
			pieces[stage].append(cane(rooted(smooth(points)),0.050,greens[(stage+int(half>0))%4]))
		group.free()
	# 5 e 6: cintas trançadas em volta, abertas na porta.
	for stage in range(2):
		pieces.append([])
		for ring in range(4):
			var points = PackedVector3Array()
			var lift = 0.12+ring*0.17+stage*0.085
			var gap = 0.62-ring*0.10
			for i in range(41):
				var a = lerpf(gap,TAU-gap,i/40.0)
				var p = dome(a,lift+0.03*sin(a*3.0+ring))
				points.append(p*Vector3(1.03+0.035*sin(a*8.0+ring*PI+stage*PI),1.0,1.03+0.035*sin(a*8.0+ring*PI+stage*PI)))
			pieces[4+stage].append(cane(rooted(points),0.032,greens[(ring+stage*2)%4].darkened(0.08)))
	# 7: telhado de folhas. 8: flores pendentes e jardim na entrada.
	pieces.append([])
	for i in range(64):
		var a = i*2.39996
		var lift = lerpf(1.0,0.66,i/64.0)
		if lift<0.80 and absf(wrapf(a,-PI,PI))<0.75:
			continue
		var p = dome(a,minf(lift,0.985))
		var leaf = world.model.ellipsoid(self,p*Vector3(1.04,1.0,1.04)+Vector3(0,0.05,0),Vector3(0.40,0.07,0.24),[Color("#6fb457"),Color("#86bd52"),Color("#5aa35a")][i%3],Vector3(0.0,a+0.8*sin(i),0.55*(1.0-lift)*2.0))
		leaf.material_override = petal(leaf.material_override.albedo_color)
		pieces[6].append(leaf)
	pieces.append([])
	for i in range(13):
		var a = 0.55+i*(TAU-1.1)/12.0
		var p = dome(a,0.74)*Vector3(1.08,1.0,1.08)
		for k in range(4):
			var bell = world.model.ellipsoid(self,p+Vector3(0,-0.11*k,0),Vector3.ONE*(0.17-0.03*k),bloom)
			bell.material_override = petal(bloom.darkened(0.06*k))
			pieces[7].append(bell)
	for i in range(10):
		var a = 0.85+i*(TAU-1.7)/9.0
		var bed_at = Vector3(sin(a)*1.48,0.0,cos(a)*1.48)
		pieces[7].append(world.model.ellipsoid(self,bed_at+Vector3(0,ground_by(bed_at)+0.13,0),Vector3(0.17,0.12,0.17),bloom if i%2 else Color("#fff6d8")))
	shown = float(stage())
	show_pieces()

func smooth(points: PackedVector3Array) -> PackedVector3Array:
	var out = points.duplicate()
	for turn in range(5):
		var last = out.duplicate()
		for i in range(1,out.size()-1):
			out[i] = (last[i-1]+last[i]*2.0+last[i+1])*0.25
	return out

func stage() -> int:
	return clampi(int(world.elder.grown.get("casa",0)),0,STAGES)

func unfinished() -> bool:
	return world.id=="moss" and stage()<STAGES

func weave() -> void:
	world.elder.grown["casa"] = stage()+1

func show_pieces() -> void:
	for i in range(pieces.size()):
		var k = clampf(shown-i,0.0,1.0)
		for item in pieces[i]:
			item.visible = k>0.01
			# As varas sobem do chão; folhas e flores desabrocham.
			if i<6:
				item.scale = Vector3(1.0,maxf(k,0.02),1.0)
			elif not item.has_meta("size"):
				item.set_meta("size",item.scale)
			else:
				item.scale = item.get_meta("size")*maxf(k,0.02)

# Touceiras onde o Musgo escolhe os bambus. Cortados, eles crescem de novo.
func plant_bamboo(p: Vector2, size: float) -> void:
	var node = world.prop_node(world,"bamboo",Color.WHITE)
	node.position = world.on_ground(p,-0.03)
	node.rotation.y = p.x*3.0
	world.obstacles.append({"p":p,"r":0.34*size,"h":2.1*size,"veil":true})
	stalks.append({"node":node,"p":p,"size":size,"grown":1.0})

func nearest_bamboo(from: Vector2) -> Dictionary:
	var best = {}
	for s in stalks:
		if s.grown>0.8 and (best.is_empty() or s.p.distance_to(from)<best.p.distance_to(from)):
			best = s
	return best

func carry(on: bool) -> void:
	if on and stick==null:
		stick = bamboo()
		# Atravessada na boca, segura pelo meio.
		world.model.muzzle.add_child(stick)
		stick.position = Vector3(0,-0.02,-0.03)
		stick.rotation.z = PI/2-0.10
	elif not on and stick:
		stick.queue_free()
		stick = null

# Uma vara com nós e duas folhas na ponta.
func bamboo() -> Node3D:
	var pole = Node3D.new()
	var green = world.model.material(Color("#a9c65a"))
	var ring = world.model.material(Color("#d8e58f"))
	for d in [[0.040,0.047,1.25,0.0,green],[0.054,0.054,0.035,-0.42,ring],[0.052,0.052,0.035,-0.06,ring],[0.050,0.050,0.035,0.30,ring]]:
		var tube = CylinderMesh.new()
		tube.top_radius = d[0]
		tube.bottom_radius = d[1]
		tube.height = d[2]
		tube.radial_segments = 8
		var item = MeshInstance3D.new()
		item.mesh = tube
		item.material_override = d[4]
		item.position.y = d[3]
		pole.add_child(item)
	for side in [-1,1]:
		world.model.ellipsoid(pole,Vector3(side*0.09,0.58,0.02),Vector3(0.24,0.03,0.08),Color("#7fb653"),Vector3(0.2,0,side*0.55))
	return pole

# Solta a vara da boca e a leva, girando até ficar de pé, para junto da casa.
func place_stick() -> void:
	# A anterior ainda no ar? Termina de colocar antes.
	if not laying.is_empty():
		lay(2.0)
	if stick==null:
		world.weave()
		return
	var from = Transform3D.IDENTITY
	var node: Node3D = stick
	while node!=world:
		from = node.transform*from
		node = node.get_parent()
	stick.get_parent().remove_child(stick)
	world.add_child(stick)
	stick.transform = from
	var side = Vector3(plan.dir.x,0,plan.dir.y).rotated(Vector3.UP,0.9 if stage()%2==0 else -0.9)*1.05
	laying = {"node":stick,"from":from.orthonormalized(),"to":Transform3D(Basis.IDENTITY,position+side+Vector3(0,0.62,0)),"size":from.basis.get_scale(),"k":0.0,"who":world.now}
	stick = null

func lay(delta: float) -> void:
	laying.k = minf(1.0,laying.k+delta/1.3)
	var k = smoothstep(0.0,1.0,laying.k)
	var at: Transform3D = laying.from.interpolate_with(laying.to,k)
	at.origin.y += 0.45*sin(k*PI)
	at.basis = at.basis.scaled_local(laying.size)
	laying.node.transform = at
	if laying.k>=1.0:
		laying.node.queue_free()
		var who: int = laying.who
		laying = {}
		world.on_behalf(who,world.weave)

# ---------------------------------------------------------------- tesouros

# Cada lembrança tem o seu lugar em volta da cama e não sai dele.
func shelf_at(i: int) -> Vector3:
	var a = 0.95+i*(TAU-1.9)/(Keepsakes.ROOM-1)
	return grounded(Vector3(sin(a),0,cos(a))*plan.shelf)

func grounded(p: Vector3) -> Vector3:
	p.y = world.height(plan.p+Vector2(p.x,p.z).rotated(-rotation.y))-position.y+0.02
	return p

func kept() -> Array:
	return world.elder.keepsakes

func treasures() -> int:
	return kept().size()

# Devolve o que saiu para dar lugar, se a casa já estava cheia.
func keep_treasure(one: Dictionary) -> Dictionary:
	var out = Keepsakes.keep(kept(),one)
	world.elder.grown["tesouros"] = mini(10,treasures())
	show_stash()
	return out

func show_stash() -> void:
	while stash.size()<kept().size():
		stash.append(null)
	while stash.size()>kept().size():
		stash.pop_back().queue_free()
	for i in range(kept().size()):
		var k = kept()[i]
		if stash[i]==null or not is_same(stash[i].get_meta("what"),k):
			if stash[i]:
				stash[i].queue_free()
			var thing = Keepsakes.build(world,k)
			add_child(thing)
			thing.set_meta("what",k)
			thing.position = shelf_at(i)
			thing.rotation.y = atan2(-thing.position.x,-thing.position.z)+0.7*sin(i*1.7)
			stash[i] = thing
	show_emblem()

# O que a família mais junta aparece do lado de fora, dos dois lados da porta.
func show_emblem() -> void:
	var best = Keepsakes.emblem(kept())
	if best==emblem:
		return
	emblem = best
	for thing in doorstep:
		thing.queue_free()
	doorstep.clear()
	if best.is_empty():
		return
	for side in [-1,1]:
		for i in range(2):
			var thing = Keepsakes.build(world,best)
			add_child(thing)
			var a = side*(DOOR[world.id][0]+i*0.17)
			thing.position = grounded(Vector3(sin(a),0,cos(a))*(DOOR[world.id][1]-i*0.10))
			thing.rotation.y = a+side*0.4*i
			thing.scale *= 1.25-0.35*i
			doorstep.append(thing)

# A despensa: um montinho de comida.
func show_pantry() -> void:
	var much: int = world.pantry.stock()
	while larder.size()>much:
		larder.pop_back().queue_free()
	while larder.size()<much:
		var i = larder.size()
		var thing = world.pantry.build()
		add_child(thing)
		var spot = Vector3(sin(LARDER[world.id][0]),0,cos(LARDER[world.id][0]))*LARDER[world.id][1]
		var a = i*TAU/5.0
		thing.position = grounded(spot+(Vector3(sin(a),0,cos(a))*0.17 if i<5 else Vector3.ZERO))+Vector3(0,0.16 if i==5 else 0.0,0)
		thing.rotation.y = i*2.1
		larder.append(thing)

func pantry_hit(screen: Vector2) -> bool:
	if opened<0.5 or larder.is_empty():
		return false
	var at: Vector3 = larder[0].global_position+Vector3(0,0.10,0)
	var mid = world.camera.unproject_position(at)
	return screen.distance_to(mid)<mid.distance_to(world.camera.unproject_position(at+world.camera.global_transform.basis.x*0.32))

# A lembrança que o toque pegou: só vale com a casa aberta.
func keepsake_hit(screen: Vector2) -> Dictionary:
	if opened<0.5:
		return {}
	var best = {}
	var near = INF
	var side: Vector3 = world.camera.global_transform.basis.x
	for thing in stash:
		var at: Vector3 = thing.global_position+Vector3(0,0.12,0)
		var mid = world.camera.unproject_position(at)
		var d = screen.distance_to(mid)
		if d<minf(near,mid.distance_to(world.camera.unproject_position(at+side*0.27))):
			near = d
			best = thing.get_meta("what")
	return best

func step(delta: float) -> void:
	opened = move_toward(opened,1.0 if world.anyone("indoors") else 0.0,delta*1.7)
	if opened!=told:
		told = opened
		for mat in walls:
			mat.set_shader_parameter("open",opened)
		if crater:
			crater.visible = opened<0.35
	if motes:
		motes.emitting = opened>0.3
	light.light_energy = (0.25+0.75*opened)*(0.45+0.55*world.night)*(2.6 if world.id=="ember" else 0.8)
	if pieces and shown!=float(stage()):
		shown = move_toward(shown,float(stage()),delta*0.6)
		show_pieces()
	if not laying.is_empty():
		lay(delta)
	for s in stalks:
		s.grown = minf(1.0,s.grown+delta/90.0)
		s.node.scale = Vector3(1.0,0.25+0.75*s.grown,1.0)*s.size
