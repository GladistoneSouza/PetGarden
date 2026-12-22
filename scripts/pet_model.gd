extends Node3D

var creature: Node3D
var head: Node3D
var tail: Node3D
var eyes: Array[Node3D] = []
var legs: Array[Node3D] = []
var wings: Array[Node3D] = []
var gait: float = 0.0
var swim: float = 0.0
var fly: float = 0.0
var phase: float = 0.0
var digging: bool = false
var kind: String = "spore"
var night: float = 0.0
var elapsed: float = 0
var reaction: float = 0
var action: String = ""
var sleeping: bool = false
var body_color: Color
var accent: Color
var pale: Color
var lids: Array[Node3D] = []
var skin_material: StandardMaterial3D
var gaze := Vector2.ZERO
var gaze_goal := Vector2.ZERO
var gaze_wait: float = 0.0
var mood: float = 0.75
var glow_material: StandardMaterial3D
var glow_light: OmniLight3D
var glow_strength: float = 0.0
var tuck: float = 0.0

func material(color: Color, roughness: float = 0.75) -> StandardMaterial3D:
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	return mat

func ellipsoid(parent: Node3D, pos: Vector3, dimensions: Vector3, color: Color, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var item = MeshInstance3D.new()
	var mesh = SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	var fine = maxf(dimensions.x,maxf(dimensions.y,dimensions.z))>0.2
	mesh.radial_segments = 24 if fine else 10
	mesh.rings = 14 if fine else 6
	item.mesh = mesh
	item.material_override = material(color)
	parent.add_child(item)
	item.position = pos
	item.scale = dimensions
	item.rotation = rot
	return item

func pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var node = Node3D.new()
	parent.add_child(node)
	node.position = pos
	return node

# Esfera deformada por ruído celular: dá a textura de escamas/casca do pet.
func lumpy(parent: Node3D, pos: Vector3, dims: Vector3, front: Color, back: Color, rot: Vector3 = Vector3.ZERO, bump: float = 0.05, freq: float = 5.0) -> MeshInstance3D:
	var base = SphereMesh.new()
	base.radius = 0.5
	base.height = 1.0
	base.radial_segments = 44
	base.rings = 26
	var noise = FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_CELLULAR
	noise.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
	noise.fractal_type = FastNoiseLite.FRACTAL_NONE
	noise.frequency = 1.0
	var arrays = base.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors = PackedColorArray()
	for i in range(verts.size()):
		var unit = verts[i]
		var full = unit * dims
		var n = noise.get_noise_3dv(full * freq + pos * 7.0)
		verts[i] = full + unit.normalized() * -n * bump
		var tint = front.lerp(back, clampf(0.5 - unit.z + n * 0.25, 0.0, 1.0))
		colors.append(tint.darkened(clampf(n + 0.55, 0.0, 1.0) * 0.16))
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TANGENT] = null
	return add_surface(parent, arrays, pos, rot, painted())

func painted() -> StandardMaterial3D:
	var mat = material(Color.WHITE, 0.85)
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	return mat

func add_surface(parent: Node3D, arrays: Array, pos: Vector3, rot: Vector3, mat: Material) -> MeshInstance3D:
	var tool = SurfaceTool.new()
	tool.create_from_arrays(arrays)
	tool.generate_normals()
	var item = MeshInstance3D.new()
	item.mesh = tool.commit()
	item.material_override = mat
	parent.add_child(item)
	item.position = pos
	item.rotation = rot
	return item

func cap_point(r: float, a: float, radius: float, height: float, phase: float) -> Vector3:
	var wobble = 1.0 + 0.09 * sin(a * 2.0 + phase) + 0.05 * sin(a * 5.0 + phase * 2.0)
	var y = height * (1.0 - pow(r, 1.7)) + radius * 0.13 * pow(r, 3.0) * sin(a * 3.0 + phase)
	return Vector3(cos(a) * r * radius * wobble, y, sin(a) * r * radius * wobble)

# Chapéu ondulado com pintas em relevo. Todas as pintas usam um único material,
# que acende conforme o humor.
func wavy_cap(parent: Node3D, pos: Vector3, radius: float, height: float, rot: Vector3, phase: float, spots: int) -> Node3D:
	var cap = pivot(parent, pos)
	cap.rotation = rot
	var sides = 40
	var rows = 13
	var verts = PackedVector3Array()
	var colors = PackedColorArray()
	var index = PackedInt32Array()
	for row in range(rows):
		for s in range(sides):
			var a = float(s) * TAU / sides
			var p: Vector3
			var c = accent
			if row < 9:
				var r = float(row) / 8.0
				p = cap_point(r, a, radius, height, phase)
				c = accent.lightened(0.10 * (1.0 - r))
			else:
				var k = float(row - 9) / 3.0
				p = cap_point(lerpf(0.97, 0.12, k), a, radius, height * 0.55, phase)
				p.y -= radius * 0.13 * (1.0 - k * 0.4)
				c = accent.darkened(0.12 + 0.2 * k)
			verts.append(p)
			colors.append(c)
	for row in range(rows - 1):
		for s in range(sides):
			var t = (s + 1) % sides
			var i0 = row * sides + s
			var i1 = row * sides + t
			var i2 = (row + 1) * sides + s
			var i3 = (row + 1) * sides + t
			index.append_array([i0, i2, i1, i1, i2, i3])
	var arrays = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = index
	add_surface(cap, arrays, Vector3.ZERO, Vector3.ZERO, painted())
	var dot = SphereMesh.new()
	dot.radius = 0.5
	dot.height = 1.0
	dot.radial_segments = 16
	dot.rings = 8
	var merged = SurfaceTool.new()
	merged.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(spots):
		var r = sqrt((float(i) + 0.35) / float(spots)) * 0.88
		var a = float(i) * 2.39996 + phase
		var p = cap_point(r, a, radius, height, phase)
		var du = cap_point(r + 0.02, a, radius, height, phase) - p
		var dv = cap_point(r, a + 0.02, radius, height, phase) - p
		var up = dv.cross(du).normalized()
		if up.y < 0:
			up = -up
		var side = up.cross(Vector3(0.31, 0.2, 0.93)).normalized()
		var size = radius * [0.46, 0.20, 0.34, 0.16, 0.26][i % 5]
		var frame = Basis(side * size, up * size * 0.5, side.cross(up) * size)
		merged.append_from(dot, 0, Transform3D(frame, p))
	var dots = MeshInstance3D.new()
	dots.mesh = merged.commit()
	dots.material_override = glow_material
	cap.add_child(dots)
	return cap

# Parte esculpida (veja sculpt/sculpt.py). flip espelha para o outro lado.
func sculpted(parent: Node3D, part_name: String, flip: bool = false) -> MeshInstance3D:
	var item = MeshInstance3D.new()
	item.mesh = load("res://models/"+part_name+".res")
	if skin_material == null:
		skin_material = painted()
		skin_material.roughness = 0.62
		skin_material.rim_enabled = true
		skin_material.rim = 0.45
		skin_material.rim_tint = 0.55
	item.material_override = skin_material
	parent.add_child(item)
	if flip:
		item.scale.x = -1.0
	return item

func iris_material(inner: Color, outer: Color) -> ShaderMaterial:
	var shader = Shader.new()
	shader.code = """
shader_type spatial;
render_mode specular_disabled;
uniform vec4 inner : source_color;
uniform vec4 outer : source_color;
uniform vec2 gaze = vec2(0.0);
uniform float side = 1.0;
varying vec3 p;
void vertex(){ p = VERTEX*2.0; }
float spot(vec2 q, vec2 c, vec2 r){ return 1.0-smoothstep(0.80,1.0,length((q-c)/r)); }
void fragment(){
	vec2 q = vec2(p.x*side,p.y);
	float r = length(q);
	vec2 e = q-gaze*vec2(side,1.0);
	vec3 c = outer.rgb*0.16;
	float iris = 1.0-smoothstep(0.86,0.94,length(e));
	c = mix(c,mix(inner.rgb,outer.rgb*0.45,smoothstep(-0.75,0.45,e.y)),iris);
	c = mix(c,outer.rgb*0.10,1.0-smoothstep(0.50,0.60,length(e*vec2(1.0,0.92))));
	c += inner.rgb*0.35*spot(e,vec2(0.0,-0.62),vec2(0.44,0.17));
	c = mix(c,vec3(1.0),spot(q,vec2(-0.26,0.40),vec2(0.29,0.32)));
	c = mix(c,vec3(1.0),0.9*spot(q,vec2(0.30,-0.34),vec2(0.13,0.14)));
	c *= 1.0-0.30*smoothstep(0.90,1.0,r);
	ALBEDO = c*0.45;
	EMISSION = c*0.62;
	ROUGHNESS = 1.0;
}
"""
	var mat = ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("inner",inner)
	mat.set_shader_parameter("outer",outer)
	return mat

# Olhos, pálpebras e boca, presos nos pontos que o escultor marcou na cabeça.
func add_face(inner: Color, outer: Color, line: Color, wide: float, tall: float) -> void:
	var skull = sculpted(head,kind+"_head")
	sculpted(head,kind+"_mouth")
	var at: Vector3 = skull.mesh.get_meta("eye")
	var out: Vector3 = skull.mesh.get_meta("eye_normal")
	for side in [-1,1]:
		var socket = pivot(head,Vector3(at.x*side,at.y,at.z))
		var facing = Vector3(out.x*side*0.85,out.y*0.5,out.z).normalized()
		socket.basis = Basis.looking_at(-facing,Vector3.UP)
		var eye = ellipsoid(socket,Vector3(0,0,-0.015),Vector3(wide,tall,0.15),Color.BLACK)
		var mat = iris_material(inner,outer)
		eye.material_override = mat
		eye.set_meta("dims",eye.scale)
		eyes.append(eye)
		var lid = pivot(socket,Vector3(0,0,0.035))
		for i in range(9):
			var x = (float(i)-4.0)/4.0
			var bead = ellipsoid(lid,Vector3(x*wide*0.46,0.075*x*x-0.03,-0.05*x*x),Vector3(0.062,0.032,0.03),line,Vector3(0,0,atan(0.7*x)))
			bead.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lid.hide()
		lids.append(lid)

func build_spore() -> void:
	accent = Color("#ee2f95")
	glow_material = material(Color("#a9a3dc"),0.6)
	glow_material.emission_enabled = true
	sculpted(creature,"spore_body")
	wavy_cap(creature,Vector3(0.1,0.98,-0.50),0.66,0.50,Vector3(-0.12,0.3,-0.12),0.6,15)
	wavy_cap(creature,Vector3(-0.51,0.76,0.0),0.35,0.28,Vector3(0.18,0,0.55),2.1,11)
	wavy_cap(creature,Vector3(0.51,0.70,0.12),0.30,0.24,Vector3(0.26,0,-0.60),4.0,11)
	for side in [-1,1]:
		var arm = pivot(creature,Vector3(side*0.5,0.3,0.34))
		legs.append(arm)
		sculpted(arm,"spore_arm",side<0)
		wavy_cap(arm,Vector3(side*0.36,0.07,0.02),0.19,0.15,Vector3(0.12,0,-side*0.2),1.0+side,8)
		wavy_cap(arm,Vector3(side*0.60,0.0,-0.12),0.12,0.10,Vector3(0,0,-side*0.25),3.0+side,6)
		var back = pivot(creature,Vector3(side*0.42,0.26,-0.72))
		legs.append(back)
		sculpted(back,"spore_leg",side<0)
	tail = pivot(creature,Vector3(0,0.36,-0.86))
	sculpted(tail,"spore_tail")
	wavy_cap(tail,Vector3(0,0.15,-0.40),0.14,0.12,Vector3(-0.4,0,0),5.0,6)
	head = pivot(creature,Vector3(0,0.72,0.66))
	add_face(Color("#e58cff"),Color("#5b3aa8"),Color("#5d3b83"),0.33,0.38)
	add_glow_light(Vector3(0.1,1.75,0.1))

func four_legs() -> void:
	for side in [-1,1]:
		for z in [0.24,-0.36]:
			var leg = pivot(creature,Vector3(side*0.27,0.34,z))
			legs.append(leg)
			sculpted(leg,kind+"_leg",side<0)

# Filhote de dragão das brasas: cabeção, chifres, asinhas e cauda acesa.
func build_ember() -> void:
	accent = Color("#c93a3f")
	glow_material = material(Color("#ffb347"),0.6)
	glow_material.emission_enabled = true
	sculpted(creature,"ember_body")
	four_legs()
	head = pivot(creature,Vector3(0,1.04,0.26))
	add_face(Color("#ffd23c"),Color("#b8402a"),Color("#7a2a2a"),0.32,0.37)
	for side in [-1,1]:
		var wing = pivot(creature,Vector3(side*0.24,0.76,-0.26))
		wings.append(wing)
		wing_mesh(wing,side)
	tail = pivot(creature,Vector3(0,0.40,-0.44))
	sculpted(tail,"ember_tail")
	for d in [[Vector3(0,0.74,-0.68),Vector3(0.24,0.42,0.24)],[Vector3(0.09,0.64,-0.66),Vector3(0.14,0.26,0.14)],[Vector3(-0.09,0.66,-0.68),Vector3(0.14,0.28,0.14)],[Vector3(0,0.60,-0.76),Vector3(0.14,0.24,0.14)]]:
		ellipsoid(tail,d[0],d[1],Color.WHITE).material_override = glow_material
	add_glow_light(Vector3(0,1.0,-0.7))

func wing_mesh(parent: Node3D, side: int) -> void:
	# Asa de morcego: dedos curvos e membrana arqueada entre eles.
	var root = Vector3(0,0,0)
	var tips = [Vector3(0.42,0.78,-0.10),Vector3(0.92,0.66,-0.26),Vector3(1.04,0.24,-0.36),Vector3(0.78,-0.10,-0.34),Vector3(0.30,-0.18,-0.18)]
	var tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps = 6
	var rays = 6
	var row = func(i: int, k: int) -> Vector3:
		var a: Vector3 = tips[i]
		var b: Vector3 = tips[i+1]
		var t = float(k)/steps
		var edge = a.lerp(b,t)
		return edge*(1.0-0.20*sin(t*PI))+Vector3(0,0,-0.07*sin(t*PI))
	for i in range(tips.size()-1):
		for k in range(steps):
			var a: Vector3 = row.call(i,k)
			var b: Vector3 = row.call(i,k+1)
			for r in range(rays):
				var r0 = float(r)/rays
				var r1 = float(r+1)/rays
				for tri in [[a*r0,a*r1,b*r1],[a*r0,b*r1,b*r0]]:
					for p in tri:
						var q = p+Vector3(0,0,-0.10*sin(clampf(p.length(),0,1)*PI))
						tool.set_color(Color("#d8433f").lerp(Color("#ffc27a"),smoothstep(0.25,1.0,p.length())))
						tool.add_vertex(Vector3(q.x*side,q.y,q.z))
	tool.index()
	tool.generate_normals()
	var item = MeshInstance3D.new()
	item.mesh = tool.commit()
	var mat = painted()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	item.material_override = mat
	parent.add_child(item)
	for t in tips:
		var before = root
		for k in range(1,5):
			var f = float(k)/4.0
			var p = Vector3(t.x*side,t.y,t.z)*f+Vector3(0,0,-0.10*sin(clampf(t.length()*f,0,1)*PI))
			var bone = ellipsoid(parent,(before+p)*0.5,Vector3.ONE,Color("#a82f3a"))
			var reach = p-before
			var thick = lerpf(0.085,0.04,f)
			bone.basis = Basis(Quaternion(Vector3.UP,reach.normalized())).scaled_local(Vector3(thick,reach.length()*1.35,thick))
			before = p

# Espírito da floresta: orelhas de folha, juba e galhinhos com brotos.
func build_moss() -> void:
	accent = Color("#3f9a58")
	glow_material = material(Color("#e8f59a"),0.6)
	glow_material.emission_enabled = true
	sculpted(creature,"moss_body")
	four_legs()
	head = pivot(creature,Vector3(0,1.00,0.24))
	add_face(Color("#c9f25a"),Color("#2f7a45"),Color("#3d5a2c"),0.31,0.37)
	for side in [-1,1]:
		var ear = pivot(head,Vector3(side*0.42,0.24,-0.10))
		ear.rotation = Vector3(-0.12,side*0.30,-side*0.95)
		wings.append(ear)
		sculpted(ear,"moss_ear",side<0)
	for i in range(6):
		var a = float(i)*TAU/6.0
		ellipsoid(head,Vector3(cos(a)*0.12+0.02,0.57,sin(a)*0.12+0.12),Vector3(0.18,0.05,0.12),Color("#fff6e6"),Vector3(0,-a,0.32))
	ellipsoid(head,Vector3(0.02,0.59,0.12),Vector3(0.12,0.09,0.12),Color.WHITE).material_override = glow_material
	for p in [Vector3(-0.31,0.72,-0.30),Vector3(0.33,0.66,-0.38),Vector3(0.03,0.86,-0.40)]:
		ellipsoid(creature,p,Vector3(0.09,0.09,0.09),Color.WHITE).material_override = glow_material
	tail = pivot(creature,Vector3(0,0.42,-0.50))
	sculpted(tail,"moss_tail")
	add_glow_light(Vector3(0,1.7,0.1))

func remember_pose() -> void:
	for leg in legs:
		leg.set_meta("home", leg.position)
	head.set_meta("home", head.position)
	for wing in wings:
		wing.set_meta("home", wing.position)
		wing.set_meta("rest", wing.rotation)

# Azul quando está carente, lilás quando está bem, dourado quando está radiante.
func mood_color(value: float) -> Color:
	if kind == "ember":
		return Color("#7a4dff").lerp(Color("#ff9a2e"), clampf((value-0.35)/0.45,0,1))
	if value < 0.6:
		return Color("#4d7dff").lerp(Color("#b57bff"), clampf((value-0.35)/0.25,0,1))
	return Color("#b57bff").lerp(Color("#ffc65c"), clampf((value-0.6)/0.3,0,1))

func cone(parent: Node3D, pos: Vector3, radius: float, height: float, color: Color, rot: Vector3) -> MeshInstance3D:
	var item = MeshInstance3D.new()
	var mesh = CylinderMesh.new()
	mesh.top_radius = radius * 0.12
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 10
	mesh.rings = 1
	item.mesh = mesh
	item.material_override = material(color, 0.6)
	parent.add_child(item)
	item.position = pos
	item.rotation = rot
	return item

func add_glow_light(pos: Vector3) -> void:
	glow_light = OmniLight3D.new()
	glow_light.omni_range = 2.6
	glow_light.position = pos
	creature.add_child(glow_light)

func build(id: String) -> void:
	if is_instance_valid(creature):
		remove_child(creature)
		creature.queue_free()
	for list in [eyes,legs,wings,lids]:
		list.clear()
	tuck = 1.0 if sleeping else 0.0
	kind = id
	creature = pivot(self,Vector3.ZERO)
	match id:
		"ember": build_ember()
		"moss": build_moss()
		_: build_spore()
	remember_pose()

func react(what: String) -> void:
	action = what
	reaction = 1.5

func _process(delta: float) -> void:
	if not is_instance_valid(creature):
		return
	elapsed += delta
	reaction = maxf(0,reaction-delta)
	phase += delta*lerpf(9.0,6.0,maxf(swim,fly))
	var wave = sin(elapsed*2.5)
	var excitement = reaction/1.5
	var jump = absf(sin(reaction*8.0))*0.3*excitement if action=="play" and reaction>0 else 0.0
	jump += absf(sin(phase))*0.05*gait*(1.0-maxf(swim,fly))
	creature.position.y = jump - (0.08 if kind=="spore" else 0.0) - (0.14*tuck if kind!="spore" else 0.0)
	creature.rotation.z = sin(phase)*0.05*gait
	creature.rotation.x = lerpf(creature.rotation.x,0.18*fly,minf(delta*5.0,1.0))
	creature.scale.y = lerpf(creature.scale.y,(0.9 if sleeping else 1.0)+wave*0.014,minf(delta*6.0,1.0))
	var nod = 0.0
	if reaction>0:
		nod = sin(reaction*16.0)*0.14*excitement if action=="feed" else -0.14*excitement
	head.rotation.x = lerpf(head.rotation.x,(0.22 if sleeping else 0.0)+nod,minf(delta*8.0,1.0))
	head.rotation.z = sin(elapsed*1.5)*0.035 + (0.16*excitement*sin(reaction*9.0) if action=="pet" else 0.0)
	tail.rotation.y = sin(elapsed*(9.0 if reaction>0 else 2.0+gait*4.0))*(0.22+gait*0.15)
	var blink = sleeping or fmod(elapsed,4.2)<0.13 or (action=="pet" and reaction>0.5)
	# Olhinhos: seguem algo de vez em quando; fecham sorrindo no carinho.
	gaze_wait -= delta
	if gaze_wait<=0:
		gaze_wait = 0.8+2.4*absf(sin(elapsed*7.3))
		gaze_goal = Vector2(sin(elapsed*3.1)*0.13,cos(elapsed*5.7)*0.08)
	gaze = gaze.lerp(gaze_goal,minf(delta*12.0,1.0))
	var glad = (action=="pet" or action=="feed") and reaction>0.4
	for i in range(eyes.size()):
		var dims: Vector3 = eyes[i].get_meta("dims")
		var open = lerpf(eyes[i].scale.y/dims.y,0.05 if blink or glad else 1.0,minf(delta*22.0,1.0))
		eyes[i].scale = Vector3(dims.x,dims.y*open,dims.z)
		eyes[i].visible = open>0.22
		eyes[i].material_override.set_shader_parameter("gaze",gaze)
		lids[i].visible = open<=0.30
		lids[i].scale.y = -1.0 if glad and not sleeping else 1.0
	# Dormindo, recolhe as patinhas e a cabeça para junto do corpo.
	tuck = lerpf(tuck,1.0 if sleeping else 0.0,minf(delta*3.0,1.0))
	for i in range(legs.size()):
		var leg = legs[i]
		var home: Vector3 = leg.get_meta("home")
		var side = signf(home.x)
		var front = home.z>0
		leg.position = home.lerp(home*Vector3(0.62,0.85,0.72),tuck)
		leg.scale = Vector3.ONE*lerpf(1.0,0.72,tuck)
		var stride = sin(phase+(0.0 if front==(side>0) else PI))
		leg.rotation = Vector3.ZERO
		if kind=="spore":
			var stroke = sin(phase+(0.0 if front else 1.4))
			leg.rotation.y = side*(stride*0.30*gait*(1.0-swim)+stroke*0.45*swim)
			leg.rotation.z = side*(0.10*absf(stride)*gait*(1.0-swim)+stroke*0.30*swim)
			leg.rotation.y += side*(0.75 if front else -0.5)*tuck
		else:
			leg.rotation.x = stride*0.65*gait*(1.0-fly)+0.7*fly
		if action=="play":
			leg.rotation.x += sin(elapsed*11.0)*0.16*excitement
		if digging and front:
			leg.rotation.x += sin(elapsed*22.0+(0.0 if side>0 else PI))*0.7
	for i in range(wings.size()):
		var wing = wings[i]
		var side = signf(wing.get_meta("home").x)
		var rest: Vector3 = wing.get_meta("rest")
		if kind=="ember":
			var flap = sin(elapsed*17.0)*0.75*fly+sin(elapsed*13.0)*0.4*excitement+wave*0.05
			wing.rotation = rest+Vector3(0,0,side*(flap-0.45*tuck))
		else:
			wing.rotation = rest+Vector3(0,0,side*(wave*0.05-0.35*tuck+sin(elapsed*11.0)*0.12*excitement))
	var head_home: Vector3 = head.get_meta("home")
	var rest_offset = Vector3(0,-0.13,-0.16) if kind=="spore" else Vector3(0,-0.30,0.12)
	head.position = head_home+rest_offset*tuck
	if glow_material:
		var tone = mood_color(mood)
		var target = lerpf(0.02,0.34,mood)+0.05*sin(elapsed*1.8)+(0.25 if kind=="ember" else 0.0)
		target = maxf(target,night*(0.7+0.2*sin(elapsed*1.2)))
		if action=="pet" or action=="play":
			target += excitement*0.7
		glow_strength = lerpf(glow_strength,target,minf(delta*5.0,1.0))
		glow_material.albedo_color = Color("#b3addf").lerp(tone,0.6) if kind!="ember" else Color("#ff9a3c").lerp(tone,0.4)
		glow_material.emission = glow_material.emission.lerp(tone,minf(delta*4.0,1.0))
		glow_material.emission_energy_multiplier = glow_strength
		glow_light.light_color = glow_material.emission
		glow_light.light_energy = glow_strength*lerpf(0.35,0.9,night)
