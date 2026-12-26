extends "res://scripts/world.gd"
# Quintal de Casa: a ilha da Pandora. MAQUETE (Marco 1): só o lugar, sem a Pandora, sem
# comportamento e fora da galeria. Serve para conferir medidas, telhados, passagens e câmera.
#
# Tudo é medido em metros, como numa planta: x a partir do muro esquerdo (de quem sai da
# casa e olha para o portão), z a partir da parede da casa até o portão. Para corrigir uma
# medida, troque o número aqui; colisão, caminhos e telhados vêm juntos.
#
# As medidas são estimadas pelo desenho aprovado e pelo tamanho comum das coisas. Não há
# foto do quintal inteiro.

# Um metro da casa em unidades do jogo: com isto um cachorro médio fica do tamanho dos outros.
const M = 1.42
const WIDE = 6.2
const DEEP = 11.8
# Até onde vai o piso de cerâmica, e até onde vai a cobertura de metal.
const TILED = 3.9
const METAL = 6.3
# Os telhados: altura na casa e no beiral, do telhado de barro e da cobertura de metal.
const CLAY = [3.60,2.78]
const EAVE = 4.10
const SHEET = [2.62,2.28]
const WALL = 1.85
# O muro esquerdo é alto até aqui; daí ao portão, baixo como o outro.
const TALL_WALL = 4.6
const GATE = 2.05
const THICK = 0.16
# Alturas do chão, já em unidades do jogo.
const FLOOR = 0.40
const CURB = 0.48
const CONCRETE = 0.33

# O que fica no chão. size: largura, altura e profundidade; turn: para onde olha, em graus
# (0 é para a casa, 90 para a direita, 180 para o portão). solid: false deixa passar por cima.
const THINGS = [
	{"kind":"sofa","x":0.47,"z":1.95,"turn":90,"size":Vector3(1.50,0.80,0.78)},
	{"kind":"armchair","x":0.55,"z":3.32,"turn":75,"size":Vector3(0.80,0.74,0.76)},
	{"kind":"bike","x":0.36,"z":5.05,"turn":4,"size":Vector3(0.42,1.02,1.68)},
	{"kind":"table","x":5.76,"z":2.15,"turn":270,"size":Vector3(1.25,0.74,0.72)},
	{"kind":"bucket","x":5.92,"z":1.12,"turn":0,"size":Vector3(0.36,0.38,0.36)},
	{"kind":"water","x":0.50,"z":0.70,"turn":0,"size":Vector3(0.34,0.13,0.34)},
	{"kind":"column","x":4.95,"z":3.86,"turn":0,"size":Vector3(0.24,2.80,0.24)},
	{"kind":"hose","x":5.55,"z":5.30,"turn":0,"size":Vector3(0.80,0.05,0.90),"solid":false},
	{"kind":"car","x":1.84,"z":9.20,"turn":0,"size":Vector3(1.60,1.42,3.75),"paint":"#868c94"},
	{"kind":"car","x":4.36,"z":9.20,"turn":0,"size":Vector3(1.60,1.42,3.75),"paint":"#dcdad3","open":true},
]

var floor_mat: ShaderMaterial
var cutter: Shader
# As caixas de verdade, para o teste conferir que ninguém atravessa nada.
var boxes: Array = []

# ---------------------------------------------------------------- medidas

func at(x: float, z: float) -> Vector2:
	return Vector2(x-WIDE*0.5,DEEP*0.5-z)*M

func spot(x: float, y: float, z: float) -> Vector3:
	var p = at(x,z)
	return Vector3(p.x,FLOOR+y*M,p.y)

# De volta para a planta: x e z em metros.
func metres(p: Vector2) -> Vector2:
	return Vector2(p.x/M+WIDE*0.5,DEEP*0.5-p.y/M)

func clay_at(z: float) -> float:
	return lerpf(CLAY[0],CLAY[1],z/EAVE)

func sheet_at(z: float) -> float:
	return lerpf(SHEET[0],SHEET[1],(z-TILED)/(METAL-TILED))

# ---------------------------------------------------------------- montagem

# Só as etapas do lugar. Casa, brinquedos, plantas e vontades entram no Marco 4.
func prepare(species: String, pet_state: RefCounted) -> Array:
	id = species
	state = pet_state
	elder = pet_state
	cycles.world = self
	traits = {"title":"Quintal de Casa","about":"","speed":1.3,"rest":1.0,"scale":0.84,"body":0.40,"front":0.80,"water":-9.0,"bed":at(0.5,1.95)}
	rng.seed = hash(id)
	noise.seed = 7
	noise.frequency = 0.45
	var steps: Array = [func():
		veil = Veil.new()
		add_child(veil)
		model = Model.new()
		add_child(model)
		build_light()]
	for part in range(6):
		steps.append(build_field.bind(part,6))
	steps.append_array([build_ground,build_skirt,build_floor,build_walls,build_roofs,build_gate,build_things,build_outside,
		build_props,bake_static,func(): nav.setup(self),build_effects,func():
			place = at(3.1,2.0)
			height_now = surface(place)
			night = 1.0 if is_dark() else 0.0
			ready_now = true])
	return steps

func _process(delta: float) -> void:
	clock += delta
	update_sky(delta)
	for what in ["low","high"]:
		gloss.set_shader_parameter(what,sky.get_shader_parameter(what))
	shade_under()
	update_camera(delta)

# ---------------------------------------------------------------- relevo

# Ilha de cantos arredondados: uma faixa de grama em volta dos muros, e a calçada na rua.
func rim(a: float) -> float:
	var half = Vector2(WIDE*0.5+1.05,DEEP*0.5+1.15)*M
	var bend = 1.9*M
	var d = Vector2.from_angle(a).abs()
	var inner = half-Vector2(bend,bend)
	var t = half.x/maxf(d.x,0.0001)
	if t*d.y>inner.y:
		t = half.y/maxf(d.y,0.0001)
		if t*d.x>inner.x:
			var c = inner.dot(d)
			t = c+sqrt(maxf(0.0,c*c-inner.length_squared()+bend*bend))
	return t*(1.0+0.010*sin(a*7.0+1.0)+0.008*sin(a*11.0+2.0))

# Com folga, "dentro" é dentro dos muros; sem folga (câmera e toque), é a ilha inteira.
func inside(p: Vector2, margin: float = 0.88) -> bool:
	if margin>=1.0:
		return super.inside(p,margin)
	var room: float = float(traits.body)+(0.89-margin)*8.0
	return Rect2(at(0,DEEP),Vector2(WIDE,DEEP)*M).grow(-room).has_point(p)

func raw_height(p: Vector2) -> float:
	var q = metres(p)
	if q.x>-THICK and q.x<WIDE+THICK and q.y>-THICK and q.y<DEEP+0.1:
		return FLOOR if q.y<TILED-0.14 else CURB if q.y<TILED+0.02 else CONCRETE
	# A calçada, do lado de fora do portão.
	if q.y>=DEEP+0.1 and q.y<DEEP+0.95 and q.x>-0.5 and q.x<WIDE+0.5:
		return 0.31
	return lawn(p)

func ground_color(p: Vector2, _h: float) -> Color:
	var n = noise.get_noise_2d(p.x*4.0+9.0,p.y*4.0)*0.5+0.5
	var q = metres(p)
	if q.y>=DEEP+0.05 and q.y<DEEP+0.98 and q.x>-0.5 and q.x<WIDE+0.5:
		return Color("#a9a39a").lerp(Color("#97918a"),n)
	return Color("#6fa04c").lerp(Color("#8fb858"),n)

func soil() -> Color:
	return Color("#a8683f")

func tones() -> Array:
	return [{"low":Color("#d3eaf2"),"high":Color("#6fb3e8"),"isle":Color("#8fbf7f")},
		{"low":Color("#34508c"),"high":Color("#101a40"),"cloud":Color("#5a76a8"),"ambient":Color("#8098dc"),"sun":Color("#ffd9a0"),"star":Color("#fff4d8"),"power":0.36}]

func lawn(p: Vector2) -> float:
	return 0.29+0.06*noise.get_noise_2d(p.x*1.6,p.y*1.6)

# A grama passa por baixo do piso, que tem as próprias bordas, retas.
func build_ground() -> void:
	super.build_ground()
	var node: MeshInstance3D = get_child(get_child_count()-1)
	var arrays = node.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in range(verts.size()):
		verts[i].y = minf(verts[i].y,lawn(Vector2(verts[i].x,verts[i].z)))
	arrays[Mesh.ARRAY_VERTEX] = verts
	var mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	node.mesh = mesh

# ---------------------------------------------------------------- piso

func build_floor() -> void:
	var shader = Shader.new()
	shader.code = """
shader_type spatial;
render_mode specular_disabled;
uniform float edge = 0.0;
uniform float tile = 0.64;
uniform sampler2D marble: repeat_enable, filter_linear_mipmap;
uniform sampler2D contact: repeat_disable, filter_linear;
uniform vec4 yard;
"""+UNDER+"""varying vec3 wp;
varying vec3 up;
float hash(vec2 p){
	uvec2 q = uvec2(ivec2(floor(p+0.5))+32768);
	uint h = q.x*1597334677u ^ q.y*3812015801u;
	h = (h^(h>>15u))*2246822519u;
	h ^= h>>13u;
	return float(h&65535u)/65535.0;
}
float noise(vec2 p){
	vec2 i = floor(p); vec2 f = fract(p); f = f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void vertex(){ wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; up = NORMAL; }
void fragment(){
	vec3 c;
	// Derivada fica fora do if: dentro dele, placa de celular pode errar na divisa.
	vec2 q = wp.xz/tile;
	vec2 qx = dFdx(q);
	vec2 qy = dFdy(q);
	float soft = fwidth(q.x)+fwidth(q.y);
	if (wp.z>edge){
		// Cerâmica marmorizada: cada peça é um pedaço diferente do mesmo mármore, em um de quatro giros.
		vec2 slab = floor(q);
		vec2 f = fract(q)-0.5;
		float turn = floor(hash(slab)*4.0);
		vec2 r = mod(turn,2.0)>0.5 ? vec2(-f.y,f.x) : f;
		r = turn>1.5 ? -r : r;
		vec3 m = textureGrad(marble,r*0.42+vec2(hash(slab+17.0),hash(slab+31.0)),qx*0.42,qy*0.42).rgb;
		c = mix(vec3(0.700,0.550,0.548),vec3(0.930,0.785,0.735),m.r);
		c = mix(c,vec3(0.990,0.880,0.830),m.g*0.35);
		c *= (0.95+0.10*m.b)*(0.93+0.13*hash(slab+5.0));
		// Quina arredondada e rejunte, com borda que não serrilha de longe.
		float rim = 0.5-max(abs(f.x),abs(f.y));
		c *= mix(0.84,1.0,smoothstep(0.012,0.055+soft*0.5,rim));
		c = mix(vec3(0.520,0.375,0.350),c,smoothstep(0.011-soft*0.35,0.015+soft*0.35,rim)*step(0.5,up.y));
		// Esmalte: clareia de raspão, como louça.
		c = mix(c,vec3(0.96,0.87,0.83),0.30*pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),3.0));
		c = mix(vec3(0.600,0.450,0.420),c,step(0.5,up.y));
	} else {
		float stain = noise(wp.xz*0.9)*0.6+noise(wp.xz*3.3+5.0)*0.4;
		c = mix(vec3(0.50,0.475,0.45),vec3(0.63,0.605,0.58),stain);
	}
	float near = texture(contact,(wp.xz-yard.xy)/yard.zw).r*step(0.5,up.y);
	ALBEDO = c*under(wp.xz)*mix(vec3(1.0),vec3(0.42,0.34,0.42),near);
	ROUGHNESS = 1.0;
}
"""
	floor_mat = ShaderMaterial.new()
	floor_mat.shader = shader
	floor_mat.set_shader_parameter("edge",at(0,TILED).y-0.02)
	floor_mat.set_shader_parameter("tile",0.45*M)
	floor_mat.set_shader_parameter("marble",load("res://texturas/marmore.png"))
	for d in [[-THICK,TILED-0.14,FLOOR],[TILED-0.14,TILED,CURB],[TILED,DEEP+0.1,CONCRETE]]:
		var a = at(-THICK,d[1])
		var b = at(WIDE+THICK,d[0])
		var slab = MeshInstance3D.new()
		slab.mesh = box(Vector3(b.x-a.x,d[2]+0.1,b.y-a.y))
		slab.material_override = floor_mat
		add_child(slab)
		slab.position = Vector3((a.x+b.x)*0.5,(d[2]-0.1)*0.5,(a.y+b.y)*0.5)

# O escurinho onde as coisas encostam no chão, que é o que as faz pesar. Calculado uma vez:
# quanto cada objeto fecha a luz embaixo dele, e o pé dos muros.
const PRESS = {"bike":0.35,"table":0.35,"armchair":0.70,"water":0.60}
const GRAIN = Vector2i(72,136)

func press() -> void:
	var from = at(0,DEEP)
	var size = Vector2(WIDE,DEEP)*M
	var data = PackedByteArray()
	data.resize(GRAIN.x*GRAIN.y)
	for y in range(GRAIN.y):
		for x in range(GRAIN.x):
			var p = from+size*Vector2((x+0.5)/GRAIN.x,(y+0.5)/GRAIN.y)
			var wall = minf(minf(p.x-from.x,from.x+size.x-p.x),from.y+size.y-p.y)
			var dark = 0.42*pow(1.0-clampf(wall/(0.42*M),0.0,1.0),2.0)
			for b in boxes:
				var q = (p-b.p).rotated(b.turn).abs()-b.half+Vector2(0.12,0.12)
				var far = q.max(Vector2.ZERO).length()+minf(maxf(q.x,q.y),0.0)
				var reach = clampf(b.tall*0.30,0.12,0.34)*M
				dark = maxf(dark,PRESS.get(b.kind,0.85)*pow(1.0-smoothstep(-0.10,reach,far),1.4))
			data[y*GRAIN.x+x] = roundi(dark*255.0)
	floor_mat.set_shader_parameter("yard",Vector4(from.x,from.y,size.x,size.y))
	floor_mat.set_shader_parameter("contact",ImageTexture.create_from_image(Image.create_from_data(GRAIN.x,GRAIN.y,false,Image.FORMAT_R8,data)))

func shade_under() -> void:
	super.shade_under()
	for what in ["bodies_at","bodies_face"]:
		floor_mat.set_shader_parameter(what,ground_mat.get_shader_parameter(what))

# ---------------------------------------------------------------- o que se abre

# Telhados, muros e portão somem inteiros quando ficam entre a câmera e a criatura, como
# numa casinha de boneca, e voltam assim que ela sai de trás. Dos muros sobra o rodapé.
func cut(keep: float) -> ShaderMaterial:
	if cutter==null:
		cutter = Shader.new()
		cutter.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_disabled;
uniform float open = 0.0;
uniform float keep = 0.0;
varying vec3 wp;
void vertex(){ wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
	// Colado na lente, também some: a câmera pode passar por dentro de uma viga.
	float near = 1.0-smoothstep(0.9,2.0,length(wp-CAMERA_POSITION_WORLD));
	float seen = 1.0-max(open,near)*smoothstep(keep,keep+0.04,wp.y);
	if (seen<0.03) discard;
	// O avesso de uma parede cortada vira a tampa do corte: parece maciça, e não oca.
	if (!FRONT_FACING && open>0.0) NORMAL = normalize((VIEW_MATRIX*vec4(0.0,1.0,0.0,0.0)).xyz);
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.9;
	ALPHA = seen;
}
"""
	var mat = ShaderMaterial.new()
	mat.shader = cutter
	mat.set_shader_parameter("keep",keep)
	return mat

# O que se abre: {node, screen (os quatro cantos do que ele tapa), open (0 a 1)}.
var covers: Array = []

func update_camera(delta: float) -> void:
	super.update_camera(delta)
	# O peito e a cabeça dela, e o chão à frente e dos lados: o caminho também precisa aparecer.
	var eye = camera.position
	var toward = Vector2(eye.x-place.x,eye.z-place.y).normalized()
	var marks = [Vector3(place.x,height_now+0.55,place.y),Vector3(place.x,height_now+1.25,place.y)]
	var hold = Rect2(at(0,DEEP),Vector2(WIDE,DEEP)*M).grow(-0.15)
	for way in [toward*1.9,toward*3.2,toward.orthogonal()*1.2,-toward.orthogonal()*1.2]:
		var p = (place+way).clamp(hold.position,hold.end)
		marks.append(Vector3(p.x,height_now+0.15,p.y))
	for c in covers:
		var hides = false
		for m in marks if not all_shown else []:
			for k in [[0,1,2],[0,2,3]]:
				hides = hides or Geometry3D.segment_intersects_triangle(eye,m,c.screen[k[0]],c.screen[k[1]],c.screen[k[2]])!=null
		c.open = move_toward(c.open,float(hides),delta*3.0)
		c.node.material_override.set_shader_parameter("open",smoothstep(0.0,1.0,c.open))

# Para fotografar o lugar inteiro, com tudo no lugar.
var all_shown: bool = false

var shade_mat := ShaderMaterial.new()

# Material translúcido não faz sombra; um dublê invisível faz por ele.
func shade_for(node: GeometryInstance3D) -> void:
	if shade_mat.shader==null:
		shade_mat.shader = Shader.new()
		shade_mat.shader.code = "shader_type spatial;"
	var twin = MultiMeshInstance3D.new() if node is MultiMeshInstance3D else MeshInstance3D.new()
	if node is MultiMeshInstance3D:
		twin.multimesh = node.multimesh
	else:
		twin.mesh = node.mesh
	twin.material_override = shade_mat
	twin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(twin)

# Várias peças numa malha só: [malha, onde, cor]. screen: os cantos do que ela tapa.
func weld(parts: Array, mat: Material, screen: Array) -> MeshInstance3D:
	var verts = PackedVector3Array()
	var norms = PackedVector3Array()
	var cols = PackedColorArray()
	var index = PackedInt32Array()
	for d in parts:
		var a = d[0].surface_get_arrays(0) if d[0] is ArrayMesh else d[0].get_mesh_arrays()
		var from = verts.size()
		var count = a[Mesh.ARRAY_VERTEX].size()
		verts.append_array(d[1]*a[Mesh.ARRAY_VERTEX])
		var spin: Basis = d[1].basis.inverse().transposed()
		for v in a[Mesh.ARRAY_NORMAL]:
			norms.append((spin*v).normalized())
		var tint = PackedColorArray()
		tint.resize(count)
		tint.fill(d[2])
		cols.append_array(tint)
		var order: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for k in range(order.size()):
			order[k] += from
		index.append_array(order)
	var arrays = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = index
	var node = MeshInstance3D.new()
	node.mesh = ArrayMesh.new()
	node.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	node.material_override = mat
	add_child(node)
	shade_for(node)
	covers.append({"node":node,"screen":screen,"open":0.0})
	return node

func box(size: Vector3) -> BoxMesh:
	var mesh = BoxMesh.new()
	mesh.size = size
	return mesh

func tube(r: float, tall: float, top: float = -1.0) -> CylinderMesh:
	var mesh = CylinderMesh.new()
	mesh.bottom_radius = r
	mesh.top_radius = r if top<0.0 else top
	mesh.height = tall
	mesh.radial_segments = 14
	mesh.rings = 1
	return mesh

# Uma barra entre dois pontos.
func bar(a: Vector3, b: Vector3, thick: Vector2, col: Color) -> Array:
	var way = (b-a).normalized()
	var side = way.cross(Vector3.UP if absf(way.y)<0.95 else Vector3.RIGHT).normalized()
	return [box(Vector3(thick.x,thick.y,a.distance_to(b))),Transform3D(Basis(side,-way.cross(side),way) if side.cross(-way.cross(side)).dot(way)>0.0 else Basis(side,way.cross(side),way),(a+b)*0.5),col]

# Um pano de parede entre dois pontos da planta, com a altura de cada ponta, em metros.
func panel(a: Vector2, b: Vector2, tall_a: float, tall_b: float, thick: float, low: float = 0.10) -> ArrayMesh:
	var from = at(a.x,a.y)
	var to = at(b.x,b.y)
	var out = (to-from).normalized().orthogonal()*thick*M*0.5
	var corner = []
	for d in [[from,tall_a],[to,tall_b]]:
		for side in [-1.0,1.0]:
			var p: Vector2 = d[0]+out*side
			corner.append(Vector3(p.x,low,p.y))
			corner.append(Vector3(p.x,FLOOR+d[1]*M,p.y))
	var tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	for f in [[0,1,5,4],[2,6,7,3],[1,3,7,5],[0,2,3,1],[4,5,7,6]]:
		var middle = (corner[f[0]]+corner[f[2]])*0.5
		var heart = (corner[0]+corner[7])*0.5
		var facing = (corner[f[1]]-corner[f[0]]).cross(corner[f[2]]-corner[f[0]]).dot(middle-heart)
		for k in [0,1,2,0,2,3] if facing<0.0 else [0,2,1,0,3,2]:
			tool.add_vertex(corner[f[k]])
	tool.index()
	tool.generate_normals()
	return tool.commit()

# ---------------------------------------------------------------- muros, telhados e portão

const WHITE = Color("#d9d2c6")
const CLAY_TILE = Color("#b4552c")
const WOOD = Color("#5a3322")
const STEEL = Color("#9aa1a8")
const IRON = Color("#4d342a")

func build_walls() -> void:
	var here = Transform3D.IDENTITY
	var off = THICK*0.5
	var left = [[panel(Vector2(-off,0),Vector2(-off,EAVE),clay_at(0),clay_at(EAVE),THICK),here,WHITE],
		[panel(Vector2(-off,EAVE),Vector2(-off,TALL_WALL),sheet_at(EAVE),sheet_at(TALL_WALL),THICK),here,WHITE],
		[panel(Vector2(-off,TALL_WALL),Vector2(-off,DEEP),WALL,WALL,THICK),here,WHITE]]
	var right = [[panel(Vector2(WIDE+off,0),Vector2(WIDE+off,DEEP),WALL,WALL,THICK),here,WHITE]]
	# A telha em cima dos muros baixos.
	for d in [[left,-off,TALL_WALL],[right,WIDE+off,0.0]]:
		d[0].append(bar(spot(d[1],WALL+0.03,d[2]),spot(d[1],WALL+0.03,DEEP),Vector2((THICK+0.12)*M,0.07*M),CLAY_TILE))
	# Os pilares encostados nos muros, que seguram os telhados: os brancos finos, do metal;
	# e, do lado direito, onde o muro é baixo, dois mais grossos, do barro.
	for d in [[left,0.05,METAL-0.10,0.09,sheet_at(METAL)-0.12],[right,WIDE-0.05,METAL-0.10,0.09,sheet_at(METAL)-0.12],
		[right,WIDE+0.08,0.12,0.16,clay_at(0.12)-0.30],[right,WIDE+0.08,TILED-0.04,0.16,clay_at(TILED)-0.30]]:
		d[0].append([box(Vector3(d[3],d[4],d[3])*M),Transform3D(Basis.IDENTITY,spot(d[1],d[4]*0.5,d[2])),Color("#dedad0")])
	# O vaso pendurado e a hibisco por cima do muro são do muro: somem e voltam com ele.
	var pot = spot(0.20,2.0,3.05)
	left.append([tube(0.16*M,0.24*M,0.21*M),Transform3D(Basis.IDENTITY,pot),Color("#a9583a")])
	for i in range(13):
		var a = i*2.4
		var d = 0.10*M+0.05*(i%3)
		left.append(leaf(pot+Vector3(sin(a)*d+0.05,0.24-0.07*i,cos(a)*d),Vector3(0.30,0.24,0.28),Color("#5f9c34").lightened(0.06*(i%3))))
	for i in range(16):
		var a = i*2.1
		var p = spot(0.02+0.10*sin(a*1.7),WALL+0.10-0.020*i+0.10*cos(a),7.2+0.030*i*sin(a))
		left.append(leaf(p,Vector3(0.44,0.38,0.48),Color("#4c8a38").lightened(0.06*(i%3))))
		if i%3==0:
			left.append(leaf(p+Vector3(0.19,0.05,0.06),Vector3(0.15,0.17,0.17),Color("#e8604f")))
	weld(left,cut(FLOOR+0.16*M),[spot(-off,0,-0.2),spot(-off,3.2,-0.2),spot(-off,2.2,DEEP),spot(-off,0,DEEP)])
	weld(right,cut(FLOOR+0.16*M),[spot(WIDE+off,0,-0.2),spot(WIDE+off,2.0,-0.2),spot(WIDE+off,2.0,DEEP),spot(WIDE+off,0,DEEP)])
	# A parede da casa. Sem foto: porta e janela são só para dar a escala.
	var house = [[panel(Vector2(-THICK,-off),Vector2(WIDE+THICK,-off),clay_at(0),clay_at(0),THICK,FLOOR-0.02),here,WHITE]]
	house.append([box(Vector3(0.90,2.10,0.06)*M),Transform3D(Basis.IDENTITY,spot(3.9,1.05,0.02)),Color("#7a4a30")])
	house.append([box(Vector3(1.40,1.00,0.06)*M),Transform3D(Basis.IDENTITY,spot(1.9,1.60,0.02)),Color("#8fb4c4")])
	house.append([box(Vector3(1.56,0.08,0.12)*M),Transform3D(Basis.IDENTITY,spot(1.9,1.06,0.04)),Color("#d9d2c4")])
	weld(house,cut(0.0),[spot(-0.3,0,-off),spot(WIDE+0.3,0,-off),spot(WIDE+0.3,3.8,-off),spot(-0.3,3.8,-off)])

func leaf(p: Vector3, dims: Vector3, col: Color) -> Array:
	var mesh = SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 10
	mesh.rings = 6
	return [mesh,Transform3D(Basis.from_scale(dims),p),col]

func build_roofs() -> void:
	# Telhado de barro: desce da casa até o beiral, com caibros e ripas à mostra por baixo.
	var clay = [[clay_mesh(),Transform3D.IDENTITY,CLAY_TILE]]
	var lift = -0.13
	for i in range(8):
		var x = 0.05+i*(WIDE-0.10)/7.0
		clay.append(bar(spot(x,clay_at(-0.1)+lift,-0.1),spot(x,clay_at(EAVE)+lift,EAVE),Vector2(0.09,0.14)*M,WOOD))
	for i in range(9):
		var z = 0.2+i*0.46
		clay.append(bar(spot(-0.1,clay_at(z)-0.045,z),spot(WIDE+0.1,clay_at(z)-0.045,z),Vector2(0.06,0.04)*M,WOOD.lightened(0.10)))
	# A viga do beiral, que descansa no muro esquerdo e na coluna.
	clay.append(bar(spot(-0.1,clay_at(TILED)-0.27,TILED-0.04),spot(WIDE+0.1,clay_at(TILED)-0.27,TILED-0.04),Vector2(0.13,0.17)*M,WOOD))
	weld(clay,cut(0.0),[spot(-0.4,clay_at(-0.3)-0.2,-0.3),spot(WIDE+0.4,clay_at(-0.3)-0.2,-0.3),spot(WIDE+0.4,clay_at(EAVE+0.2)-0.4,EAVE+0.2),spot(-0.4,clay_at(EAVE+0.2)-0.4,EAVE+0.2)])
	# Puxadinho: de muro a muro, e para antes dos carros.
	var metal = [[sheet_mesh(),Transform3D.IDENTITY,STEEL]]
	for z in [TILED+0.15,(TILED+METAL)*0.5,METAL-0.10]:
		metal.append(bar(spot(-0.05,sheet_at(z)-0.085,z),spot(WIDE+0.05,sheet_at(z)-0.085,z),Vector2(0.06,0.10)*M,Color("#dedad0")))
	for x in [0.05,WIDE-0.05]:
		metal.append(bar(spot(x,sheet_at(TILED)-0.15,TILED),spot(x,sheet_at(METAL)-0.15,METAL),Vector2(0.06,0.09)*M,Color("#dedad0")))
	weld(metal,cut(0.0),[spot(-0.2,sheet_at(TILED)-0.1,TILED-0.2),spot(WIDE+0.2,sheet_at(TILED)-0.1,TILED-0.2),spot(WIDE+0.2,sheet_at(METAL)-0.1,METAL+0.3),spot(-0.2,sheet_at(METAL)-0.1,METAL+0.3)])

# A coluna solta e os pilares do portão são finos: ficam sempre à vista.
func pillar(q: Vector2, wide: float, tall: float) -> void:
	var item = piece(self,box(Vector3(wide,tall,wide)*M),spot(q.x,tall*0.5,q.y),WHITE)
	item.set_meta("pillar",true)

# Um tapete de pontos sobre a planta, com altura própria: vira telha ou chapa.
func carpet(from: Vector2, to: Vector2, cells: Vector2i, tall: Callable) -> ArrayMesh:
	var tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in range(cells.y+1):
		for i in range(cells.x+1):
			var q = from+(to-from)*Vector2(float(i)/cells.x,float(k)/cells.y)
			tool.add_vertex(spot(q.x,tall.call(q,i,k),q.y))
	for k in range(cells.y):
		for i in range(cells.x):
			var a = k*(cells.x+1)+i
			for v in [a,a+cells.x+1,a+1,a+1,a+cells.x+1,a+cells.x+2]:
				tool.add_index(v)
	tool.generate_normals(true)
	return tool.commit()

func clay_mesh() -> ArrayMesh:
	# Cada fiada tem três pontos: sobe um pouco e cai sobre a de baixo.
	var rows = 11
	return carpet(Vector2(-0.22,-0.25),Vector2(WIDE+0.22,EAVE+0.05),Vector2i(28*6,rows*3),func(q,i,k):
		return clay_at(q.y)+0.045+0.050*cos(i*TAU/6.0)+0.045*float(k%3)/2.0)

func sheet_mesh() -> ArrayMesh:
	return carpet(Vector2(-0.02,TILED-0.02),Vector2(WIDE+0.02,METAL),Vector2i(46*4,2),func(q,i,_k):
		return sheet_at(q.y)+0.022*cos(i*TAU/4.0))

func build_gate() -> void:
	var parts = []
	for x in [0.02,WIDE*0.5,WIDE-0.02]:
		parts.append(bar(spot(x,-0.05,DEEP),spot(x,GATE,DEEP),Vector2(0.08,0.08)*M,IRON))
	for y in [0.10,0.62,GATE-0.03]:
		parts.append(bar(spot(0.0,y,DEEP),spot(WIDE,y,DEEP),Vector2(0.05,0.07)*M,IRON))
	var bars = 44
	for i in range(1,bars):
		var x = WIDE*float(i)/bars
		parts.append(bar(spot(x,0.05,DEEP),spot(x,GATE-0.03,DEEP),Vector2(0.026,0.026)*M,IRON.lightened(0.05)))
	weld(parts,cut(0.0),[spot(0,0,DEEP),spot(WIDE,0,DEEP),spot(WIDE,GATE+0.2,DEEP),spot(0,GATE+0.2,DEEP)])
	for x in [-THICK*0.5,WIDE+THICK*0.5]:
		pillar(Vector2(x,DEEP),0.26,GATE+0.12)

# ---------------------------------------------------------------- objetos provisórios

func build_things() -> void:
	for t in THINGS:
		var p = at(t.x,t.z)
		var root = model.pivot(self,Vector3(p.x,height(p),p.y))
		root.rotation.y = deg_to_rad(t.turn)
		root.set_meta("kind",t.kind)
		call("shape_"+t.kind,root,t.size*M,t)
		if t.get("solid",true):
			boxes.append({"kind":t.kind,"p":p,"turn":root.rotation.y,"half":Vector2(t.size.x,t.size.z)*M*0.5,"tall":t.size.y*M})
			cover(p,root.rotation.y,Vector2(t.size.x,t.size.z)*M*0.5,t.size.y*M,t.kind=="column")
	press()

# O motor só conhece obstáculo redondo. Uma caixa vira uma fila de círculos, com outros
# menores fechando as quinas.
func cover(p: Vector2, turn_by: float, half: Vector2, tall: float, thin: bool) -> void:
	var long = Vector2(cos(turn_by),-sin(turn_by)) if half.x>half.y else Vector2(sin(turn_by),cos(turn_by))
	var across = long.orthogonal()
	var a = minf(half.x,half.y)
	var b = maxf(half.x,half.y)
	var run = b-a
	var count = maxi(1,ceili(run*2.0/(a*0.6))) if run>0.01 else 0
	for i in range(count+1):
		var q = p+long*(lerpf(-run,run,float(i)/count) if count>0 else 0.0)
		obstacles.append({"p":q,"r":a,"h":tall})
		if thin:
			obstacles[-1].veil = true
	if a>0.25:
		for r in [a*0.35,a*0.10]:
			for s in [Vector2(1,1),Vector2(1,-1),Vector2(-1,1),Vector2(-1,-1)]:
				obstacles.append({"p":p+long*s.x*(b-r)+across*s.y*(a-r),"r":r,"h":tall})

func piece(root: Node3D, mesh: Mesh, pos: Vector3, col: Color, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var item = MeshInstance3D.new()
	item.mesh = mesh
	item.material_override = model.material(col)
	root.add_child(item)
	item.position = pos
	item.rotation = rot
	return item

func rod(root: Node3D, a: Vector3, b: Vector3, r: float, col: Color) -> void:
	var item = piece(root,tube(r,a.distance_to(b)),(a+b)*0.5,col)
	var way = (b-a).normalized()
	var side = way.cross(Vector3.FORWARD if absf(way.z)<0.9 else Vector3.RIGHT).normalized()
	item.basis = Basis(side,way,side.cross(way))

# Esculpido em sculpt/quintal.py, em metros, dentro da caixa de THINGS. O alfa da cor é o
# brilho: tecido quase nada, lataria bastante, vidro todo. O reflexo é o céu do jogo, sem
# captura de ambiente, que o celular não aguenta.
var gloss := ShaderMaterial.new()

func sculpted(root: Node3D, mesh: String) -> void:
	if gloss.shader==null:
		gloss.shader = Shader.new()
		gloss.shader.code = """
shader_type spatial;
render_mode specular_disabled;
uniform vec3 low;
uniform vec3 high;
void fragment(){
	float g = COLOR.a;
	vec3 r = (INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),0.0)).xyz;
	float edge = pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),3.0);
	vec3 sky = mix(low,high,smoothstep(0.15,0.95,r.y));
	// Nuvens largas passando no reflexo: é o que faz o vidro parecer vidro.
	sky = mix(sky,vec3(dot(low,vec3(0.4)))+low*0.3,0.55*smoothstep(0.35,0.85,0.5+0.5*sin(r.x*4.5+r.y*8.0+1.0)));
	float seen = (0.30*g*g*g+0.50*edge*g*g)*smoothstep(-0.12,0.28,r.y);
	ALBEDO = COLOR.rgb*(1.0-seen);
	EMISSION = sky*seen;
	ROUGHNESS = 1.0;
}
"""
	var item = MeshInstance3D.new()
	item.mesh = load("res://models/"+mesh+".res")
	item.material_override = gloss
	item.scale = Vector3.ONE*M
	root.add_child(item)

func shape_sofa(root: Node3D, _s: Vector3, _t: Dictionary) -> void:
	sculpted(root,"sofa")

func shape_armchair(root: Node3D, s: Vector3, _t: Dictionary) -> void:
	# Poltrona redonda, como a da foto: assento baixo abraçado pelo encosto.
	var hide = Color("#d8d0bf")
	piece(root,tube(s.x*0.36,0.40*M,s.x*0.38),Vector3(0,0.20*M,0.03),hide.darkened(0.08))
	var tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps = 20
	for i in range(steps+1):
		var k = float(i)/steps*2.0-1.0
		var a = PI+k*2.25
		var tall = s.y*lerpf(1.0,0.66,smoothstep(0.25,1.0,absf(k)))
		for d in [[0.45,0.0],[0.50,tall*0.6],[0.50,tall*0.94],[0.45,tall],[0.39,tall*0.96],[0.34,0.30*M]]:
			tool.add_vertex(Vector3(sin(a)*s.x*d[0],d[1],cos(a)*s.z*d[0]))
	for i in range(steps):
		for j in range(5):
			var q = i*6+j
			for v in [q,q+1,q+6,q+1,q+7,q+6]:
				tool.add_index(v)
	for v in [0,2,1,0,3,2,0,4,3,0,5,4]:
		tool.add_index(v)
	for v in [0,1,2,0,2,3,0,3,4,0,4,5]:
		tool.add_index(steps*6+v)
	tool.generate_normals()
	piece(root,tool.commit(),Vector3.ZERO,hide)

func shape_bike(root: Node3D, s: Vector3, _t: Dictionary) -> void:
	root.rotation.z = 0.12
	var black = Color("#22252b")
	var blue = Color("#3fa7e0")
	var r = 0.34*M
	var back = Vector3(0,r,-0.52*M)
	var front = Vector3(0,r,0.52*M)
	for hub in [back,front]:
		for d in [[r-0.05,r,black],[r-0.085,r-0.05,blue]]:
			var ring = TorusMesh.new()
			ring.inner_radius = d[0]
			ring.outer_radius = d[1]
			ring.rings = 24
			ring.ring_segments = 6
			piece(root,ring,hub,d[2],Vector3(0,0,PI*0.5))
	var crank = Vector3(0,0.30*M,-0.06*M)
	var seat = Vector3(0,0.82*M,-0.22*M)
	var neck = Vector3(0,0.80*M,0.36*M)
	for d in [[crank,seat,black],[crank,neck,blue],[seat*0.94,neck,black],[back,crank,black],[back,seat*0.92,black],[neck+Vector3(0,0.14*M,-0.03),front,black]]:
		rod(root,d[0],d[1],0.035,d[2])
	rod(root,neck+Vector3(-s.x*0.5,0.18*M,0),neck+Vector3(s.x*0.5,0.18*M,0),0.028,black)
	piece(root,box(Vector3(0.14,0.07,0.36)),seat+Vector3(0,0.05,0),black)

func shape_table(root: Node3D, s: Vector3, _t: Dictionary) -> void:
	for x in [-1.0,1.0]:
		for z in [-1.0,1.0]:
			piece(root,box(Vector3(0.10,s.y-0.05,0.10)),Vector3(x*(s.x*0.5-0.10),s.y*0.5-0.03,z*(s.z*0.5-0.10)),Color("#6b4a34"))
	var cloth = Color("#7f9fb8")
	piece(root,box(Vector3(s.x,0.05,s.z)),Vector3(0,s.y,0),cloth)
	piece(root,box(Vector3(s.x+0.02,0.34*M,s.z+0.02)),Vector3(0,s.y-0.17*M,0),cloth.darkened(0.08))
	for i in range(5):
		piece(root,box(Vector3(0.07,0.012,s.z*0.92)),Vector3((i-2)*s.x*0.19,s.y+0.028,0),Color("#2f86ab"),Vector3(0,0.35 if i%2==0 else -0.25,0))

func shape_bucket(root: Node3D, s: Vector3, _t: Dictionary) -> void:
	piece(root,tube(s.x*0.42,s.y*0.88,s.x*0.49),Vector3(0,s.y*0.44,0),Color("#e8752a"))
	piece(root,tube(s.x*0.53,s.y*0.12),Vector3(0,s.y*0.93,0),Color("#5e3527"))

func shape_water(root: Node3D, s: Vector3, _t: Dictionary) -> void:
	piece(root,tube(s.x*0.46,s.y,s.x*0.50),Vector3(0,s.y*0.5,0),Color("#b4b4ae"))
	piece(root,tube(s.x*0.44,0.02),Vector3(0,s.y+0.002,0),Color("#7fc4de"))

func shape_column(_root: Node3D, s: Vector3, t: Dictionary) -> void:
	var tall = clay_at(t.z)-0.34
	pillar(Vector2(t.x,t.z),s.x/M,tall)
	piece(self,box(Vector3(s.x*1.35,0.12*M,s.z*1.35)),spot(t.x,tall-0.06,t.z),WHITE)

func shape_hose(root: Node3D, s: Vector3, _t: Dictionary) -> void:
	var red = Color("#d23b34")
	var last = Vector3.ZERO
	for i in range(41):
		var k = i/40.0
		var a = k*TAU*1.6
		var r = lerpf(0.30,0.52,k)*s.x
		var p = Vector3(cos(a)*r,0.035+0.02*k,sin(a)*r*1.1)
		if k>0.86:
			p += Vector3((k-0.86)*2.6,0,-(k-0.86)*1.2)
		if i>0:
			rod(root,last,p,0.035,red)
		last = p

# Carro compacto, sem marca e sem placa: um perfil de lado, mais estreito em cima.
func shape_car(root: Node3D, s: Vector3, t: Dictionary) -> void:
	if not t.get("open",false):
		sculpted(root,"car")
		return
	var paint = Color(t.paint)
	var glass = Color("#33424f")
	var dark = Color("#2a2c31")
	var l = s.z*0.5
	var w = s.x*0.5
	var h = s.y
	# Da frente para trás, em volta do carro: z, y, meia largura, cor do trecho até o próximo.
	var line = [[0.97,0.20,0.93,dark],[1.00,0.30,0.95,paint],[0.98,0.50,0.95,paint],[0.90,0.58,0.92,dark if t.get("open",false) else paint],[0.44,0.66,0.93,glass],
		[0.14,0.97,0.74,paint],[0.00,1.00,0.72,paint],[-0.55,0.98,0.72,glass],[-0.88,0.66,0.90,paint],[-0.97,0.56,0.94,paint],[-1.00,0.30,0.95,dark],[-0.97,0.20,0.93,dark]]
	var by_color = {}
	for i in range(line.size()):
		var a = line[i]
		var b = line[(i+1)%line.size()]
		if not by_color.has(a[3]):
			by_color[a[3]] = []
		var q = [Vector3(-a[2]*w,a[1]*h,a[0]*l),Vector3(a[2]*w,a[1]*h,a[0]*l),Vector3(b[2]*w,b[1]*h,b[0]*l),Vector3(-b[2]*w,b[1]*h,b[0]*l)]
		by_color[a[3]].append_array([q[0],q[2],q[1],q[0],q[3],q[2]])
	var flat_line = PackedVector2Array()
	for d in line:
		flat_line.append(Vector2(d[0]*l,d[1]*h))
	var faces = Geometry2D.triangulate_polygon(flat_line)
	for side in [-1.0,1.0]:
		for k in range(0,faces.size(),3):
			var tri = []
			for j in range(3):
				var d = line[faces[k+j]]
				tri.append(Vector3(side*d[2]*w,d[1]*h,d[0]*l))
			if (tri[1]-tri[0]).cross(tri[2]-tri[0]).x*side>0.0:
				tri.reverse()
			by_color[paint].append_array(tri)
		# Vidros laterais, um pouco para fora da lataria.
		for d in [[[0.36,0.67],[0.13,0.93],[-0.18,0.94],[-0.18,0.67]],[[-0.24,0.67],[-0.24,0.94],[-0.52,0.92],[-0.74,0.67]]]:
			var pane = []
			for e in d:
				pane.append(Vector3(side*(lerpf(0.935,0.745,(e[1]-0.64)/0.34)*w+0.02),e[1]*h,e[0]*l))
			var tris = [pane[0],pane[1],pane[2],pane[0],pane[2],pane[3]]
			if (tris[1]-tris[0]).cross(tris[2]-tris[0]).x*side>0.0:
				tris.reverse()
			by_color[glass].append_array(tris)
	for col in by_color:
		var tool = SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_smooth_group(-1)
		for v in by_color[col]:
			tool.add_vertex(v)
		tool.generate_normals()
		tool.index()
		piece(root,tool.commit(),Vector3.ZERO,col)
	for x in [-1.0,1.0]:
		for z in [0.62,-0.64]:
			piece(root,tube(0.29*M,0.20*M),Vector3(x*(w-0.09*M),0.29*M,z*l),Color("#1f2024"),Vector3(0,0,PI*0.5))
			piece(root,tube(0.17*M,0.21*M),Vector3(x*(w-0.085*M),0.29*M,z*l),Color("#b9bcc2"),Vector3(0,0,PI*0.5))
		piece(root,box(Vector3(0.34*M,0.14*M,0.05*M)),Vector3(x*w*0.66,0.46*h,0.985*l),Color("#f6ead0"))
		piece(root,box(Vector3(0.22*M,0.18*M,0.05*M)),Vector3(x*w*0.74,0.48*h,-0.985*l),Color("#b3262b"))
		piece(root,box(Vector3(0.16*M,0.11*M,0.08*M)),Vector3(x*(w+0.04*M),0.68*h,0.32*l),dark)
	for z in [1.0,-1.0]:
		piece(root,box(Vector3(s.x*0.94,0.17*M,0.10*M)),Vector3(0,0.31*M,z*l*0.985),dark)
	if t.get("open",false):
		# Capô aberto, preso perto do vidro, e o motor à mostra.
		var hood = model.pivot(root,Vector3(0,0.67*h,0.46*l))
		hood.rotation.x = -0.95
		piece(hood,box(Vector3(s.x*0.88,0.05,0.50*l)),Vector3(0,0.02,0.25*l),paint)
		piece(root,box(Vector3(0.70*M,0.12*M,0.42*M)),Vector3(0,0.62*h,0.68*l),Color("#4a4e55"))
		piece(root,box(Vector3(0.20*M,0.14*M,0.16*M)),Vector3(0.42*M,0.62*h,0.62*l),Color("#c23b2e"))

# ---------------------------------------------------------------- em volta

func build_outside() -> void:
	for d in [[-0.62,9.6,1.2],[-0.60,2.4,1.0],[WIDE+0.62,8.2,1.15],[WIDE+0.60,1.0,0.95]]:
		tree(at(d[0],d[1]),1.5,Color("#8a6242"),Color("#78a844"),d[2])

func build_effects() -> void:
	build_horizon()
	grass = meadow()
	rain_drops = CPUParticles3D.new()
	rain_drops.mesh = BoxMesh.new()
	rain_drops.emitting = false
	add_child(rain_drops)
