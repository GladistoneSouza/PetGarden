extends Node3D

const Looks = preload("res://scripts/looks.gd")
# A aparência deste indivíduo (looks.gd). Vazia: a cor de sempre da espécie.
var looks: Dictionary = {}
var tint := Basis.IDENTITY
var rune_tone := Color.WHITE
var creature: Node3D
var head: Node3D
# A ponta da boca. Acompanha a cabeça; fogo, sopro, bola e bambu saem daqui.
var muzzle: Node3D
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
# Fase da vida: 0 filhote, 1 adolescente. growth vai de 0 a 1 dentro da fase.
var phase_now: int = 1
var growth: float = 1.0
var stem: String = "spore"
var runes: Array = []
# Truques: pequenas poses que passam (sentar, bocejar, rolar...).
var trick: String = ""
var trick_left: float = 0.0
var trick_time: float = 1.0
var look := Vector2.ZERO
var look_goal := Vector2.ZERO
var tail_fire: MeshInstance3D
var night: float = 0.0
var elapsed: float = 0
var reaction: float = 0
var action: String = ""
var sleeping: bool = false
var body_color: Color
var accent: Color
var pale: Color
var lids: Array[Node3D] = []
var skins: Dictionary = {}
# Todas têm escama por baixo. Por cima, em manchas, o material do lugar onde vivem:
# rocha na Brasa, pelo e musgo no Musgo, pelo na Foxy, pele lisa na Mochi.
const SKIN = {
	"ember":{"often":1.8,"rough":0.50,"cover":"placa","cover_often":1.5,"cover_depth":1.0,"cover_rough":0.80,"cover_color":Color("#5a3a40"),"cover_paint":0.88,"glow":Color("#ff6a1c"),"spread":-0.12,"lean":Vector3(0,0.30,-0.42),"patch":4.5,"calm_rough":0.50},
	"ember_head":{"often":2.3,"depth":0.75,"rough":0.52,"cover":"placa","cover_often":1.9,"cover_rough":0.80,"cover_color":Color("#5a3a40"),"cover_paint":0.85,"glow":Color("#ff6a1c"),"spread":-0.42,"lean":Vector3(0,0.10,-0.55),"patch":4.5,"calm_left":0.35,"calm_rough":0.48},
	"spore":{"often":1.9,"depth":0.95,"rough":0.42,"cover_depth":0.0,"cover_rough":0.26,"cover_color":Color("#6f55c4"),"cover_paint":0.42,"spread":-0.20,"patch":8.0,"calm_rough":0.30},
	"spore_head":{"often":2.4,"depth":0.55,"rough":0.38,"cover_depth":0.0,"cover_rough":0.26,"cover_color":Color("#6f55c4"),"cover_paint":0.40,"spread":-0.22,"lean":Vector3(0,0.12,-0.10),"patch":8.0,"calm_rough":0.28},
	"moss":{"often":2.0,"rough":0.58,"cover":"pelo","cover_often":1.6,"cover_depth":0.85,"cover_rough":0.90,"base_color":Color("#2f7d4a"),"base_paint":0.45,"spread":0.00,"lean":Vector3(0,0.20,0),"patch":4.0,"calm_cover":1.0,"calm_rough":0.88},
	"moss_head":{"often":2.6,"depth":0.80,"rough":0.58,"cover":"pelo","cover_often":2.2,"cover_depth":0.50,"cover_rough":0.88,"base_color":Color("#2f7d4a"),"base_paint":0.40,"spread":0.16,"patch":4.5,"calm_cover":1.0,"calm_rough":0.88},
	"frost":{"often":2.4,"depth":0.55,"rough":0.62,"cover":"pelo","cover_often":1.6,"cover_depth":0.50,"cover_rough":0.88,"base_color":Color("#96ccff"),"base_paint":0.85,"spread":0.20,"lean":Vector3(0,0.15,0),"patch":4.0,"calm_cover":1.0,"calm_rough":0.88},
	"frost_head":{"often":2.9,"depth":0.45,"rough":0.62,"cover":"pelo","cover_often":2.0,"cover_depth":0.32,"cover_rough":0.88,"base_color":Color("#b4dbff"),"base_paint":0.70,"spread":0.36,"patch":4.5,"calm_cover":1.0,"calm_rough":0.88},
	"horn":{"base":"chifre","often":2.4,"depth":0.9,"rough":0.55},
	"ember_horn":{"base":"chifre","often":1.7,"depth":0.55,"rough":0.20,"base_color":Color("#1c1420"),"base_paint":0.55},
	"shell":{"base":"chifre","often":1.6,"depth":0.18,"rough":0.34},
	"plain":{"depth":0.0,"rough":0.62},
}
# Pernas têm escamas maiores; a cauda, menores.
const COARSE = {"leg":0.78,"arm":0.85,"tail":1.25}
# Centro e raio da região calma, nas coordenadas da peça. As fases têm a mesma base.
const CALM = {"head":[Vector3(0,-0.05,0.55),Vector3(0.66,0.46,0.56)],"body":[Vector3(0,0.50,0.52),Vector3(0.30,0.56,0.46)]}
var gaze := Vector2.ZERO
var gaze_goal := Vector2.ZERO
var gaze_wait: float = 0.0
var mood: float = 0.75
var glow_material: StandardMaterial3D
# Pintas dos cogumelos do cenário: acompanham o humor em qualquer fase.
var dot_material: StandardMaterial3D
var glow_light: OmniLight3D
var glow_strength: float = 0.0
var dot_strength: float = 0.0
var tuck: float = 0.0
# -1 soltando o ar, 1 cheio. Só conta quando dorme.
var breathing: float = 0.0
# Quanto a cabeça compensa a inclinação do corpo no chão: frente e lado.
var level := Vector2.ZERO
var levelled := Vector2.ZERO
# O sono: para que lado está deitado, quando vira de novo e o espasmo do sonho.
var lying: float = 0.0
var lying_goal: float = 0.0
var turn_wait: float = 20.0
var stir: float = 0.0
var twitch: float = 0.0
var twitch_wait: float = 6.0
var blanket: Array = []
var petals: Array = []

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
	dots.material_override = dot_material if dot_material else glow_material
	cap.add_child(dots)
	return cap

# Parte esculpida (veja sculpt/sculpt.py). flip espelha para o outro lado.
func sculpted(parent: Node3D, part_name: String, flip: bool = false) -> MeshInstance3D:
	var item = MeshInstance3D.new()
	item.mesh = load("res://models/"+part_name+".res")
	item.material_override = skin(part_name)
	parent.add_child(item)
	if not part_name.ends_with("_rune"):
		parts[part_name.get_slice("_",1)] = item
	if flip:
		item.scale.x = -1.0
	return item

func skin(part_name: String) -> ShaderMaterial:
	var bit = part_name.get_slice("_",1)
	var of = part_name.get_slice("_",0).rstrip("0")
	var key = of+"_"+bit
	if skins.has(key):
		return skins[key]
	var how: Dictionary = SKIN["plain"]
	if SKIN.has(key):
		how = SKIN[key]
	elif SKIN.has(bit):
		how = SKIN[bit]
	elif SKIN.has(of) and not bit in ["mouth","chest","brow"]:
		how = SKIN[of]
	if skin_shader==null:
		make_skin_shader()
	var mat = ShaderMaterial.new()
	mat.shader = skin_shader
	mat.set_shader_parameter("base",load("res://texturas/"+how.get("base","escama")+".png"))
	mat.set_shader_parameter("cover",load("res://texturas/"+how.get("cover","escama")+".png"))
	for name in ["depth","rough","cover_often","cover_depth","cover_rough","base_color","base_paint","cover_color","cover_paint","glow","lean","patch","calm_left","calm_cover","calm_rough"]:
		if how.has(name):
			mat.set_shader_parameter(name,how[name])
	mat.set_shader_parameter("often",how.get("often",2.0)*COARSE.get(bit,1.0))
	# Orelha é só pelo: escama ali vira mancha.
	mat.set_shader_parameter("spread",9.0 if bit=="ear" else how.get("spread",-9.0))
	if CALM.has(bit):
		mat.set_shader_parameter("calm_at",CALM[bit][0])
		mat.set_shader_parameter("calm_size",CALM[bit][1])
	mat.set_shader_parameter("dye",tint)
	if how.has("glow") and Looks.breed(kind,looks).has("rune"):
		mat.set_shader_parameter("glow",rune_tone)
	if Looks.rarity(kind,looks)==Looks.RARE and of==kind and not bit in ["mouth","brow","horn"]:
		mat.set_shader_parameter("stars",rune_tone)
	mat.set_meta("spread",how.get("spread",-9.0))
	mat.set_meta("grows",of=="ember" and how.has("cover"))
	skins[key] = mat
	return mat

static var skin_shader: Shader

# Cor pintada nos vértices com relevo fino por cima, projetado pelos três lados da
# peça. Duas camadas: a base e a cobertura, que aparece em manchas (ruído + inclinação).
# Perto de calm_at tudo se acalma: o rosto continua fofo.
func make_skin_shader() -> void:
	skin_shader = Shader.new()
	skin_shader.code = """
shader_type spatial;
// RGB: relevo. Alfa: tom. Um arquivo por camada, para gastar metade das leituras.
uniform sampler2D base : filter_linear_mipmap, repeat_enable;
uniform sampler2D cover : filter_linear_mipmap, repeat_enable;
uniform float often = 2.0;
uniform float depth = 1.0;
uniform float rough = 0.6;
uniform vec4 base_color : source_color = vec4(1.0);
uniform float base_paint = 0.0;
uniform float cover_often = 2.0;
uniform float cover_depth = 1.0;
uniform float cover_rough = 0.8;
uniform vec4 cover_color : source_color = vec4(1.0);
uniform float cover_paint = 0.0;
uniform vec4 glow : source_color = vec4(0.0);
uniform float heat = 0.0;
uniform float spread = -9.0;
uniform vec3 lean = vec3(0.0);
uniform float patch = 4.0;
uniform vec3 calm_at = vec3(0.0,-99.0,0.0);
uniform vec3 calm_size = vec3(1.0);
uniform float calm_left = 0.0;
uniform float calm_cover = 0.0;
uniform float calm_rough = 0.6;
uniform mat3 dye = mat3(1.0);
uniform vec4 stars : source_color = vec4(0.0);
varying vec3 at;
varying vec3 facing;
varying float fine;
varying float coat;
// Só inteiros: sin() de número grande dá resultados diferentes em GPU de celular.
float hash(vec3 p){
	uvec3 q = uvec3(ivec3(floor(p+0.5))+4096);
	uint h = q.x*1597334677u ^ q.y*3812015801u ^ q.z*2912667907u;
	h = (h^(h>>15u))*2246822519u; h ^= h>>13u;
	return float(h&65535u)/65535.0;
}
float noise(vec3 p){
	vec3 i = floor(p); vec3 f = fract(p); f = f*f*(3.0-2.0*f);
	return mix(mix(mix(hash(i),hash(i+vec3(1,0,0)),f.x),mix(hash(i+vec3(0,1,0)),hash(i+vec3(1,1,0)),f.x),f.y),
		mix(mix(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),f.x),mix(hash(i+vec3(0,1,1)),hash(i+vec3(1,1,1)),f.x),f.y),f.z);
}
void vertex(){
	vec3 n = NORMAL;
	fine = smoothstep(0.75,1.15,length((VERTEX-calm_at)/calm_size));
	float patches = noise(VERTEX*patch+7.0)+0.25*noise(VERTEX*patch*2.6)-0.12;
	coat = mix(calm_cover,smoothstep(0.36,0.64,patches+spread+dot(n,lean)),fine);
	at = VERTEX*vec3(1.0,-1.0,1.0);
	facing = pow(abs(n),vec3(4.0));
	facing /= dot(facing,vec3(1.0));
	TANGENT = normalize(vec3(0.0,0.0,-1.0)*abs(n.x)+vec3(1.0,0.0,0.0)*abs(n.y)+vec3(1.0,0.0,0.0)*abs(n.z));
	BINORMAL = normalize(vec3(0.0,1.0,0.0)*abs(n.x)+vec3(0.0,0.0,-1.0)*abs(n.y)+vec3(0.0,1.0,0.0)*abs(n.z));
	if (!OUTPUT_IS_SRGB) COLOR.rgb = mix(pow((COLOR.rgb+vec3(0.055))/1.055,vec3(2.4)),COLOR.rgb/12.92,lessThan(COLOR.rgb,vec3(0.04045)));
}
vec4 three(sampler2D tex, vec3 p){
	return texture(tex,p.xy)*facing.z+texture(tex,p.xz)*facing.y+texture(tex,p.zy*vec2(-1.0,1.0))*facing.x;
}
void fragment(){
	vec4 a = three(base,at*often);
	vec4 b = three(cover,at*cover_often);
	// A borda da mancha segue o relevo: mecha ou lasca inteira, em vez de degradê.
	float c = smoothstep(0.35,0.65,coat+(b.a-0.75)*0.7*coat*(1.0-coat)*4.0);
	float left = mix(calm_left,1.0,fine)*min(depth,1.0);
	float over = cover_depth*mix(0.8,1.0,fine);
	vec3 under_col = mix(COLOR.rgb,base_color.rgb,base_paint*fine)*mix(1.0,a.a,min(left*1.3,1.0));
	vec3 cover_col = mix(COLOR.rgb,cover_color.rgb,cover_paint)*mix(1.0,b.a,min(over*1.3,1.0));
	ALBEDO = max(dye*mix(under_col,cover_col,c),vec3(0.0));
	NORMAL_MAP = mix(a.rgb,b.rgb,c);
	NORMAL_MAP_DEPTH = mix(left,over,c);
	ROUGHNESS = mix(mix(calm_rough,rough,fine),cover_rough,c);
	EMISSION = glow.rgb*glow.a*heat*c*smoothstep(0.62,0.30,b.a);
	if (stars.a > 0.0) {
		// Pintas de luz, só em quem nasceu raro: poucas, e nunca no rosto.
		vec3 q = at*7.0;
		vec3 i = floor(q);
		float lit = step(0.70,hash(i+31.0));
		vec3 centre = vec3(0.5)+0.22*(vec3(hash(i+3.0),hash(i+11.0),hash(i+23.0))-0.5);
		EMISSION += stars.rgb*lit*fine*smoothstep(0.22,0.08,length(fract(q)-centre))*1.1;
	}
	RIM = 0.30;
	RIM_TINT = 0.55;
}
"""

# ---------------------------------------------------------------- brotos
# O que nasce no corpo e cresce com a idade, em cada espécie. Vale para as duas fases:
# a idade do corpo (ripe) vai de 0, recém-nascido, a 1, crescido.
# peça, onde, direção a partir do centro da peça, tamanho, quando nasce, giro, cor
const SPROUTS = {
	"spore":[
		["shroom_b","shell",Vector3(0.10,1.0,-0.42),0.60,0.06,0.0,Color.WHITE],
		["shroom_a","shell",Vector3(-0.62,0.75,0.20),0.40,0.12,2.0,Color.WHITE],
		["shroom_a","shell",Vector3(0.70,0.62,-0.10),0.36,0.22,4.0,Color.WHITE],
		["shroom_a","shell",Vector3(0.38,0.95,-0.12),0.30,0.34,1.0,Color.WHITE],
		["shroom_b","shell",Vector3(-0.45,0.72,-0.75),0.34,0.44,3.0,Color.WHITE],
		["shroom_a","shell",Vector3(0.55,0.50,-0.85),0.28,0.54,5.0,Color.WHITE],
		["shroom_a","shell",Vector3(-0.90,0.42,-0.30),0.24,0.62,0.5,Color.WHITE]],
	"ember":[
		["rockshard","body",Vector3(0.62,0.62,-0.25),0.24,0.15,0.4,Color.WHITE],
		["rockshard","body",Vector3(-0.62,0.62,-0.25),0.25,0.18,2.6,Color.WHITE],
		["rockshard","body",Vector3(0.72,0.45,-0.75),0.22,0.38,1.2,Color.WHITE],
		["rockshard","body",Vector3(-0.72,0.45,-0.75),0.21,0.42,3.4,Color.WHITE],
		["rockshard","tail",Vector3(0.30,0.80,-0.50),0.17,0.55,0.8,Color.WHITE],
		["rockshard","tail",Vector3(-0.35,0.75,-0.30),0.18,0.60,2.2,Color.WHITE]],
	"moss":[
		["sprig","body",Vector3(0.55,0.95,0.05),0.40,0.12,0.0,Color.WHITE],
		["sprig","body",Vector3(-0.55,0.95,0.05),0.36,0.24,1.3,Color("#ffe3ef")],
		["sprig","body",Vector3(0.45,0.85,-0.70),0.44,0.36,2.4,Color.WHITE],
		["sprig","body",Vector3(-0.50,0.80,-0.75),0.38,0.48,3.7,Color("#fff0c8")],
		["sprig","tail",Vector3(0.10,0.60,-0.60),0.30,0.58,4.9,Color.WHITE]],
	"frost":[
		["crystal","head",Vector3(0.42,0.75,-0.55),0.20,0.12,0.4,Color("#a9dcff")],
		["crystal","head",Vector3(-0.42,0.75,-0.55),0.20,0.16,2.0,Color("#b9c6ff")],
		["crystal","body",Vector3(0.95,0.45,-0.75),0.26,0.26,0.5,Color("#a9dcff")],
		["crystal","body",Vector3(-0.95,0.45,-0.75),0.24,0.30,2.1,Color("#b9c6ff")],
		["crystal","tail",Vector3(0.75,-0.15,-0.90),0.34,0.40,3.3,Color("#a9f0ff")],
		["crystal","tail",Vector3(-0.75,0.10,-0.95),0.32,0.46,1.1,Color("#a9dcff")],
		["crystal","tail",Vector3(0.60,0.45,-0.95),0.28,0.56,2.7,Color("#c4d0ff")]],
}
var sprouts: Array = []
var parts: Dictionary = {}
# Onde a direção encontra a pele: [ponto, para fora]. Guardado, pois a malha não muda.
static var skin_spots: Dictionary = {}

func ripe() -> float:
	return 0.22*growth if phase_now==0 else lerpf(0.22,1.0,growth)

func skin_spot(mesh: Mesh, dir: Vector3) -> Array:
	var key = [mesh.resource_path,dir]
	if not skin_spots.has(key):
		var arrays = mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var centre = mesh.get_aabb().get_center()
		var aim = dir.normalized()
		var best = -9.0
		var found = 0
		for i in range(0,verts.size(),2):
			var q = verts[i]-centre
			var score = q.normalized().dot(aim)+q.length()*0.02
			if score>best:
				best = score
				found = i
		skin_spots[key] = [verts[found],arrays[Mesh.ARRAY_NORMAL][found]]
	return skin_spots[key]

func add_sprouts() -> void:
	for d in SPROUTS.get(kind,[]):
		if not parts.has(d[1]):
			continue
		var spot = skin_spot(parts[d[1]].mesh,d[2])
		var node = pivot(parts[d[1]],spot[0])
		# Cogumelo e ramo procuram o céu; rocha e cristal saem da pele e deitam para trás.
		var up = (spot[1]+(Vector3.UP*0.9 if kind in ["spore","moss"] else Vector3(0,0.2,-0.45))).normalized()
		var side = up.cross(Vector3(0,0,1)).normalized()
		node.basis = Basis(side,up,side.cross(up))
		var item = MeshInstance3D.new()
		item.mesh = load("res://models/"+d[0]+".res")
		item.rotation.y = d[5]
		item.material_override = sprout_material(d[0],d[6]*Looks.breed(kind,looks).get("bits",Color.WHITE))
		node.add_child(item)
		sprouts.append({"node":node,"size":d[3],"birth":d[4]})

func sprout_material(what: String, tint: Color) -> StandardMaterial3D:
	var mat = painted()
	mat.albedo_color = tint
	mat.roughness = {"shroom_a":0.42,"shroom_b":0.42,"rockshard":0.55,"crystal":0.12}.get(what,0.8)
	if what=="crystal":
		mat.emission_enabled = true
		mat.emission = Color("#2f7ff5")
		mat.emission_energy_multiplier = 0.45
	return mat

func grow_sprouts() -> void:
	var now = ripe()
	for s in sprouts:
		var k = smoothstep(s.birth,s.birth+0.38,now)
		s.node.visible = k>0.02
		s.node.scale = Vector3.ONE*s.size*maxf(k,0.02)
	for key in skins:
		var mat = skins[key]
		if mat.get_meta("grows"):
			# A rocha toma conta do corpo aos poucos, e as fendas acendem com ela.
			mat.set_shader_parameter("spread",mat.get_meta("spread")-0.50*(1.0-now))
			mat.set_shader_parameter("heat",now)

# Relevo fino sem precisar de UV: a textura é projetada pelos três lados da peça.
func grain(mat: StandardMaterial3D, how: Array) -> void:
	mat.roughness = how[3]
	mat.uv1_triplanar = true
	mat.uv1_triplanar_sharpness = 4.0
	mat.uv1_scale = Vector3.ONE*how[1]
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mat.normal_enabled = true
	if how[0]=="pedra":
		mat.albedo_texture = load("res://texturas/pedra_cor.png")
	mat.normal_texture = load("res://texturas/"+how[0]+("_rel" if how[0]=="pedra" else "")+".png")
	mat.normal_scale = how[2]

static var fire_shader: Shader

# Labareda animada que sempre encara a câmera, de pé.
func flame(parent: Node3D, pos: Vector3, size: Vector2) -> MeshInstance3D:
	if fire_shader == null:
		fire_shader = Shader.new()
		fire_shader.code = """
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, blend_mix;
uniform vec4 tint : source_color = vec4(1.0,0.36,0.08,1.0);
uniform float seed = 0.0;
float hash(vec2 p){
	// Só inteiros: sin() de número grande dá resultados diferentes em GPU de celular.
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
void vertex(){
	vec3 side = normalize(vec3(INV_VIEW_MATRIX[2].z,0.0,-INV_VIEW_MATRIX[2].x));
	mat4 m = mat4(vec4(side*length(MODEL_MATRIX[0].xyz),0.0),vec4(0.0,length(MODEL_MATRIX[1].xyz),0.0,0.0),vec4(INV_VIEW_MATRIX[2].xyz,0.0),MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX*m;
}
void fragment(){
	vec2 q = vec2(UV.x*2.0-1.0,1.0-UV.y);
	float t = TIME*1.5+seed;
	float wob = (noise(vec2(q.x*2.0+seed,q.y*2.6-t*2.0))-0.5)*0.9+(noise(vec2(q.x*5.0,q.y*6.0-t*4.0))-0.5)*0.35;
	float h = q.y/0.86;
	float x = q.x+wob*0.55*smoothstep(0.05,0.9,h);
	float width = 0.52*pow(max(1.0-h,0.0),0.72)*smoothstep(-0.02,0.20,h)*(1.0+0.35*sin(h*3.1));
	float d = abs(x)/max(width,0.001);
	float body = (1.0-smoothstep(0.78,1.0,d))*step(h,1.0);
	float mid = 1.0-smoothstep(0.42,0.72,d+h*0.42);
	float core = 1.0-smoothstep(0.18,0.46,d+h*0.80);
	float halo = pow(max(0.0,1.0-length(vec2(q.x*1.05,(q.y-0.34)*1.5))),2.0)*0.42;
	vec3 c = tint.rgb;
	c = mix(c,mix(tint.rgb,vec3(1.0,0.78,0.22),0.85),mid);
	c = mix(c,vec3(1.0,0.97,0.78),core);
	ALBEDO = c;
	ALPHA = max(body*0.96,halo);
}
"""
	var item = MeshInstance3D.new()
	var quad = QuadMesh.new()
	quad.size = Vector2.ONE
	quad.center_offset = Vector3(0,0.42,0)
	item.mesh = quad
	var mat = ShaderMaterial.new()
	mat.shader = fire_shader
	mat.set_shader_parameter("seed",fposmod(pos.x*7.3+pos.z*3.1+parent.get_instance_id()%97,50.0))
	item.material_override = mat
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(item)
	item.position = pos
	item.scale = Vector3(size.x,size.y,1)
	return item

func do_trick(name_of: String, seconds: float) -> void:
	trick = name_of
	trick_left = seconds
	trick_time = seconds

# Cada espécie tem o próprio olhar: a pálpebra é recortada por duas curvas.
const GAZE = {
	"baby": [0.99,0.99,0.0,2.0,0.07,0.93,Vector2(0.60,0.64)],
	# alto, baixo, inclinação, curva, traço, tamanho da íris, pupila (largura, altura)
	"spore": [0.98,0.98,0.0,2.0,0.10,0.80,Vector2(0.56,0.60)],
	"ember": [0.80,0.82,0.10,2.4,0.14,0.74,Vector2(0.34,0.62)],
	"moss": [0.74,0.62,0.30,1.7,0.15,0.70,Vector2(0.44,0.54)],
	"frost": [0.80,0.60,0.22,2.2,0.18,0.72,Vector2(0.46,0.54)]}

func iris_material(inner: Color, outer: Color, line: Color) -> ShaderMaterial:
	var shader = Shader.new()
	shader.code = """
shader_type spatial;
render_mode specular_disabled;
uniform vec4 inner : source_color;
uniform vec4 outer : source_color;
uniform vec4 line : source_color;
uniform vec2 gaze = vec2(0.0);
uniform float side = 1.0;
uniform float high = 1.0;
uniform float low = 1.0;
uniform float tilt = 0.0;
uniform float arch = 2.0;
uniform float lash = 0.1;
uniform float size = 0.8;
uniform vec2 pupil = vec2(0.5);
varying vec3 p;
void vertex(){ p = VERTEX*2.0; }
float spot(vec2 q, vec2 c, vec2 r){ return 1.0-smoothstep(0.80,1.0,length((q-c)/r)); }
void fragment(){
	vec2 q = vec2(p.x*side,p.y);
	float dome = pow(max(0.0,1.0-pow(abs(q.x),arch)),0.62);
	float up = high*dome+tilt*q.x-q.y;
	float down = q.y+low*dome-tilt*q.x;
	if(up<0.0||down<0.0) discard;
	vec2 e = (p.xy-gaze-vec2(-0.05*side,(high-low)*0.45))/size;
	float r = length(e);
	vec3 c = mix(vec3(1.0,0.985,0.96),vec3(0.62,0.60,0.72),smoothstep(0.55,0.10,up));
	c = mix(c,outer.rgb*0.18,1.0-smoothstep(0.96,1.02,r));
	vec3 iris = mix(inner.rgb,outer.rgb*0.5,smoothstep(-0.8,0.55,e.y));
	iris += inner.rgb*0.35*spot(e,vec2(0.0,-0.62),vec2(0.46,0.20));
	c = mix(c,iris,1.0-smoothstep(0.84,0.92,r));
	c = mix(c,outer.rgb*0.08,1.0-smoothstep(0.88,1.0,length(e/pupil)));
	c = mix(c,vec3(1.0),spot(e,vec2(-0.32,0.36),vec2(0.27,0.29)));
	c = mix(c,vec3(1.0),0.9*spot(e,vec2(0.34,-0.36),vec2(0.13,0.14)));
	float lid = lash*(0.75+0.55*smoothstep(-0.3,1.0,q.x));
	c = mix(line.rgb*0.55,c,smoothstep(lid*0.75,lid,up)*smoothstep(0.045,0.075,down));
	ALBEDO = c*0.45;
	EMISSION = c*0.62;
	ROUGHNESS = 1.0;
}
"""
	var mat = ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("inner",inner)
	mat.set_shader_parameter("outer",outer)
	mat.set_shader_parameter("line",line)
	var look_of = GAZE[kind if phase_now==1 else "baby"]
	for i in range(7):
		mat.set_shader_parameter(["high","low","tilt","arch","lash","size","pupil"][i],look_of[i])
	return mat

# Runas: fitas finas coladas na pele, com material próprio que acende e apaga.
const RUNE = {"spore": Color("#38f0da"), "ember": Color("#ffb51f"), "moss": Color("#f0ee5a"), "frost": Color("#2f7ff5")}
var flare: float = 0.0
# -1 bravo, 0 tranquilo, 1 bobo de feliz.
var mien: float = 0.0

func rune_glow() -> void:
	glow_material = material(rune_tone,0.5)
	glow_material.emission_enabled = true
	glow_material.emission = rune_tone
	glow_material.vertex_color_use_as_albedo = true
	glow_material.cull_mode = BaseMaterial3D.CULL_DISABLED

func carved(parent: Node3D, part_name: String, flip: bool = false) -> void:
	sculpted(parent,part_name,flip)
	rune_on(parent,part_name+"_rune",flip)

func rune_on(parent: Node3D, part_name: String, flip: bool) -> void:
	var item = sculpted(parent,part_name,flip)
	item.material_override = glow_material
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	runes.append(item)

# As runas nascem uma a uma: primeiro a da testa, depois o corpo, por fim a cauda.
const RUNE_ORDER = ["head","horn","shell","body","arm","leg","tail"]
func show_runes() -> void:
	for item in runes:
		var order = 0
		for i in range(RUNE_ORDER.size()):
			if item.mesh.resource_path.contains(RUNE_ORDER[i]+"_rune"):
				order = i
		item.visible = growth>=order*0.08
	grow_parts()

# Cada espécie cresce de um jeito, conforme a vida que leva:
#   Brasa abre as asas (correntes quentes), Mochi alonga nadadeiras e casco (nado),
#   Musgo espicha as pernas (atravessa o mato), Foxy enche a cauda (cobertor de neve).
# Chifres e galhadas crescem em todos.
var horns: Array[Node3D] = []
# Neve acumulada no pelo da Foxy, de 0 a 1.
var snow: float = 0.0
var flakes: Array[Node3D] = []
var tail_home := Vector3.ZERO
var brows: Array[Node3D] = []
var shell: Node3D
var tall: float = 0.0
var limb_scale := Vector3.ONE
var wing_scale: float = 1.0

func add_horns(base: Vector3) -> void:
	for side in [-1,1]:
		var horn = pivot(head,Vector3(base.x*side,base.y,base.z))
		var hold = pivot(horn,Vector3(-base.x*side,-base.y,-base.z))
		if kind=="frost":
			sculpted(hold,"frost_horn",side<0)
		else:
			carved(hold,kind+"_horn",side<0)
		horns.append(horn)

# Tamanho dos chifres no começo da adolescência, em relação ao final. Brasa e Musgo
# já têm chifres quando filhotes: começar menor que isto faria os chifres encolherem.
const FIRST_HORNS = {"spore":0.48,"ember":0.78,"moss":0.64,"frost":0.48}

func grow_parts() -> void:
	grow_sprouts()
	tall = 0.0
	limb_scale = Vector3.ONE
	wing_scale = 1.0
	if phase_now==0:
		return
	var g = smoothstep(0.0,1.0,growth)
	for horn in horns:
		horn.scale = Vector3.ONE*lerpf(FIRST_HORNS[kind],1.0,g)*float(looks.get("horn",1.0))
	tail.scale = Vector3.ONE*lerpf(0.72 if kind=="frost" else 0.86,1.0,g)
	match kind:
		"ember":
			wing_scale = lerpf(0.72,1.0,g)
		"spore":
			limb_scale = Vector3(lerpf(0.82,1.0,g),1.0,lerpf(0.88,1.0,g))
			shell.scale = Vector3(lerpf(0.92,1.0,g),lerpf(0.94,1.0,g),lerpf(0.94,1.0,g))
		"moss":
			tall = lerpf(0.06,0.27,g)
			limb_scale.y = (0.34+tall)/0.54

# Tamanho conforme a idade: cresce devagar dentro de cada fase.
func stature() -> float:
	return (lerpf(0.68,0.82,growth) if phase_now==0 else lerpf(0.94,1.07,growth))*float(looks.get("size",1.0))

# Olhos, pálpebras e boca, presos nos pontos que o escultor marcou na cabeça.
func add_face(inner: Color, outer: Color, line: Color, wide: float, tall: float) -> void:
	var own: Array = Looks.breed(kind,looks).get("eyes",[inner,outer])
	inner = own[0]
	outer = own[1]
	line = Looks.dyed(tint,line).darkened(0.25) if not looks.is_empty() else line
	var skull = sculpted(head,stem+"_head")
	if phase_now==1:
		rune_on(head,kind+"_head_rune",false)
	var lips = sculpted(head,stem+"_mouth").mesh.get_aabb()
	muzzle = pivot(head,Vector3(0,lips.position.y+lips.size.y*0.4,lips.end.z))
	var at: Vector3 = skull.mesh.get_meta("eye")
	var out: Vector3 = skull.mesh.get_meta("eye_normal")
	for side in [-1,1]:
		add_eye(at,out,side,Vector3(wide,tall,-0.022 if phase_now==1 and kind!="spore" else -0.012),inner,outer,line)

# Um olho e a pálpebra dele. dims: largura, altura e quanto afunda na cabeça.
func add_eye(at: Vector3, out: Vector3, side: int, dims: Vector3, inner: Color, outer: Color, line: Color, deep: float = 0.15, bead_size: float = 1.0) -> void:
	var socket = pivot(head,Vector3(at.x*side,at.y,at.z))
	var facing = Vector3(out.x*side*0.85,out.y*0.5,out.z).normalized()
	socket.basis = Basis.looking_at(-facing,Vector3.UP)
	var eye = ellipsoid(socket,Vector3(0,0,dims.z),Vector3(dims.x,dims.y,deep),Color.BLACK)
	var mat = iris_material(inner,outer,line)
	mat.set_shader_parameter("side",float(side))
	eye.material_override = mat
	eye.set_meta("dims",eye.scale)
	eyes.append(eye)
	var lid = pivot(socket,Vector3(0,0,0.035*bead_size))
	for i in range(9):
		var x = (float(i)-4.0)/4.0
		var bead = ellipsoid(lid,Vector3(x*dims.x*0.46,(0.075*x*x-0.03)*bead_size,-0.05*x*x*bead_size),Vector3(0.062,0.032,0.03)*bead_size,line,Vector3(0,0,atan(0.7*x)))
		bead.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lid.hide()
	lids.append(lid)

# Tartaruga dracônica das águas: galhada de coral, casco de placas e nadadeiras.
func build_spore() -> void:
	accent = Color("#ee2f95")
	rune_glow()
	sculpted(creature,"spore_body")
	shell = pivot(creature,Vector3(0,0.48,-0.30))
	carved(pivot(shell,Vector3(0,-0.48,0.30)),"spore_shell")
	for side in [-1,1]:
		var arm = pivot(creature,Vector3(side*0.5,0.3,0.34))
		legs.append(arm)
		carved(arm,"spore_arm",side<0)
		var back = pivot(creature,Vector3(side*0.42,0.26,-0.72))
		legs.append(back)
		carved(back,"spore_leg",side<0)
	tail = pivot(creature,Vector3(0,0.36,-0.86))
	carved(tail,"spore_tail")
	head = pivot(creature,Vector3(0,0.72,0.66))
	add_face(Color("#b06be8"),Color("#4b2a96"),Color("#4a2d78"),0.33,0.37)
	add_horns(Vector3(0.24,0.44,-0.04))
	add_glow_light(Vector3(0.1,1.75,0.1))

func four_legs() -> void:
	for side in [-1,1]:
		for z in [0.24,-0.36]:
			var leg = pivot(creature,Vector3(side*0.27,0.34,z))
			legs.append(leg)
			sculpted(leg,stem+"_leg",side<0)

# Dragão das brasas: chifres de basalto, placas, crista de labaredas e asas largas.
func build_ember() -> void:
	accent = Color("#c93a3f")
	rune_glow()
	carved(creature,"ember_body")
	sculpted(creature,"ember_chest")
	four_legs()
	head = pivot(creature,Vector3(0,1.04,0.26))
	add_face(Color("#ffc21f"),Color("#c2571a"),Color("#4a161c"),0.33,0.33)
	add_horns(Vector3(0.26,0.38,-0.06))
	for side in [-1,1]:
		var brow = pivot(head,Vector3(side*0.27,0.28,0.42))
		sculpted(pivot(brow,Vector3(-side*0.27,-0.28,-0.42)),"ember_brow",side<0)
		brows.append(brow)
	for side in [-1,1]:
		var wing = pivot(creature,Vector3(side*0.24,0.76,-0.26))
		wings.append(wing)
		wing_mesh(wing,side)
	tail = pivot(creature,Vector3(0,0.40,-0.44))
	carved(tail,"ember_tail")
	tail_fire = flame(tail,Vector3(0,0.62,-0.70),Vector2(0.56,0.74))
	add_glow_light(Vector3(0,1.0,-0.7))

func wing_mesh(parent: Node3D, side: int, reach_of: float = 1.0) -> void:
	# Asa de morcego: dedos curvos e membrana arqueada entre eles.
	var root = Vector3(0,0,0)
	var tips = [Vector3(0.46,0.92,-0.10),Vector3(1.08,0.80,-0.28),Vector3(1.24,0.28,-0.40),Vector3(0.92,-0.14,-0.38),Vector3(0.34,-0.20,-0.20)]
	for i in range(tips.size()):
		tips[i] *= reach_of
	var tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps = 6
	var rays = 6
	var near_tone = Looks.dyed(tint,Color("#d9542c"))
	# A ponta da membrana puxa para a luz das runas de quem nasceu diferente.
	var far_tone = rune_tone if Looks.breed(kind,looks).has("rune") else Looks.dyed(tint,Color("#ffb04e"))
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
						tool.set_color(near_tone.lerp(far_tone,smoothstep(0.25,1.1,p.length())))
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
			var bone = ellipsoid(parent,(before+p)*0.5,Vector3.ONE,Looks.dyed(tint,Color("#7a1f2a")))
			var reach = p-before
			var thick = lerpf(0.085,0.04,f)
			bone.basis = Basis(Quaternion(Vector3.UP,reach.normalized())).scaled_local(Vector3(thick,reach.length()*1.35,thick))
			before = p

# Cervo-dragão da floresta: galhada viva, orelhas de folha, dorso de pangolim. Sem asas.
func build_moss() -> void:
	accent = Color("#3f9a58")
	rune_glow()
	carved(creature,"moss_body")
	four_legs()
	head = pivot(creature,Vector3(0,1.00,0.24))
	add_face(Color("#b5dc3c"),Color("#3f7a2c"),Color("#26331c"),0.29,0.27)
	add_horns(Vector3(0.17,0.42,-0.04))
	for side in [-1,1]:
		var ear = pivot(head,Vector3(side*0.38,0.26,-0.10))
		ear.rotation = Vector3(-0.12,side*0.25,-side*1.22)
		wings.append(ear)
		sculpted(ear,"moss_ear",side<0)
	var flower = pivot(head,Vector3(0.02,0.475,0.335))
	flower.rotation.x = 0.80
	for i in range(8):
		var a = float(i)*TAU/8.0
		petals.append(ellipsoid(flower,Vector3(cos(a)*0.095,0.0,sin(a)*0.095),Vector3(0.14,0.035,0.075),Color("#fff6e6"),Vector3(0,-a,0.18)))
	ellipsoid(flower,Vector3(0,0.02,0),Vector3(0.09,0.06,0.09),Color("#f2b632"))
	tail = pivot(creature,Vector3(0,0.42,-0.50))
	sculpted(tail,"moss_tail")
	leaf_blanket()
	add_glow_light(Vector3(0,1.7,0.1))

# Raposa dracônica da nevasca: cauda, orelhas e asas articuladas à parte.
var ears: Array[Node3D] = []
# Acabou de escutar algo: 1 com as orelhas em pé, 0 à vontade.
var alert: float = 0.0
func build_frost() -> void:
	accent = Color("#6f9fe6")
	rune_glow()
	carved(creature,"frost_body")
	four_legs()
	head = pivot(creature,Vector3(0,1.00,0.24))
	add_face(Color("#7cc4ff"),Color("#2c5fc0"),Color("#1c2b52"),0.29,0.26)
	add_horns(Vector3(0.13,0.40,0.04))
	for side in [-1,1]:
		var ear = pivot(head,Vector3(side*0.32,0.36,-0.04))
		ear.rotation = Vector3(0,side*0.25,-side*0.52)
		ears.append(ear)
		sculpted(ear,"frost_ear",side<0)
		var wing = pivot(creature,Vector3(side*0.20,0.80,-0.10))
		wings.append(wing)
		sculpted(wing,"frost_wing",side<0)
	tail = pivot(creature,Vector3(0,0.42,-0.48))
	carved(tail,"frost_tail")
	add_glow_light(Vector3(0,1.3,-0.4))
	snow_caps()

func snow_caps() -> void:
	for d in [[head,Vector3(0.0,0.47,-0.06),Vector3(0.40,0.12,0.34)],[creature,Vector3(0.10,0.80,-0.22),Vector3(0.36,0.14,0.40)],[creature,Vector3(-0.12,0.77,-0.40),Vector3(0.30,0.12,0.28)]]:
		var cap = ellipsoid(d[0],d[1],d[2],Color("#f7fbff"))
		cap.set_meta("size",cap.scale)
		cap.hide()
		flakes.append(cap)

func leaf_blanket() -> void:
	# Cobertor de folhas para dormir.
	for i in range(12):
		var side = float(i%3-1)
		var row = float(i/3)
		var tint = [Color("#d9a441"),Color("#8fc858"),Color("#c9793f"),Color("#6fae58"),Color("#e6bd58")][i%5]
		var leaf = ellipsoid(creature,Vector3(side*0.36,0.92-0.17*absf(side)-0.05*row,-0.02-0.19*row),Vector3(0.52,0.07,0.36),tint,Vector3(-0.22-0.08*row,side*0.35+0.3*sin(i*2.0),-side*0.80))
		leaf.set_meta("size",leaf.scale)
		blanket.append(leaf)

# ---- Filhotes: corpo redondo, olhos grandes, ainda sem runas.
func build_spore_baby() -> void:
	accent = Color("#ee2f95")
	glow_material = dot_material
	sculpted(creature,"spore0_body")
	shell = pivot(creature,Vector3(0,0.48,-0.30))
	sculpted(pivot(shell,Vector3(0,-0.48,0.30)),"spore0_shell")
	for side in [-1,1]:
		var arm = pivot(creature,Vector3(side*0.5,0.3,0.34))
		legs.append(arm)
		sculpted(arm,"spore0_arm",side<0)
		var back = pivot(creature,Vector3(side*0.42,0.26,-0.72))
		legs.append(back)
		sculpted(back,"spore0_leg",side<0)
	tail = pivot(creature,Vector3(0,0.36,-0.86))
	sculpted(tail,"spore0_tail")
	head = pivot(creature,Vector3(0,0.72,0.66))
	add_face(Color("#e58cff"),Color("#5b3aa8"),Color("#5d3b83"),0.33,0.38)
	add_glow_light(Vector3(0.1,1.75,0.1))

func build_ember_baby() -> void:
	accent = Color("#c93a3f")
	glow_material = dot_material
	sculpted(creature,"ember0_body")
	four_legs()
	head = pivot(creature,Vector3(0,1.04,0.26))
	add_face(Color("#ffd23c"),Color("#b8402a"),Color("#7a2a2a"),0.32,0.37)
	for side in [-1,1]:
		var wing = pivot(creature,Vector3(side*0.24,0.76,-0.26))
		wings.append(wing)
		wing_mesh(wing,side,0.82)
	tail = pivot(creature,Vector3(0,0.40,-0.44))
	sculpted(tail,"ember0_tail")
	tail_fire = flame(tail,Vector3(0,0.50,-0.66),Vector2(0.62,0.78))
	add_glow_light(Vector3(0,1.0,-0.7))

func build_moss_baby() -> void:
	accent = Color("#3f9a58")
	glow_material = dot_material
	sculpted(creature,"moss0_body")
	four_legs()
	head = pivot(creature,Vector3(0,1.00,0.24))
	add_face(Color("#c9f25a"),Color("#2f7a45"),Color("#3d5a2c"),0.31,0.37)
	for side in [-1,1]:
		var ear = pivot(head,Vector3(side*0.42,0.24,-0.10))
		ear.rotation = Vector3(-0.12,side*0.30,-side*0.95)
		wings.append(ear)
		sculpted(ear,"moss0_ear",side<0)
	for i in range(6):
		var a = float(i)*TAU/6.0
		petals.append(ellipsoid(head,Vector3(cos(a)*0.12+0.02,0.57,sin(a)*0.12+0.12),Vector3(0.18,0.05,0.12),Color("#fff6e6"),Vector3(0,-a,0.32)))
	ellipsoid(head,Vector3(0.02,0.59,0.12),Vector3(0.12,0.09,0.12),Color.WHITE).material_override = glow_material
	for p in [Vector3(-0.31,0.72,-0.30),Vector3(0.33,0.66,-0.38),Vector3(0.03,0.86,-0.40)]:
		ellipsoid(creature,p,Vector3(0.09,0.09,0.09),Color.WHITE).material_override = glow_material
	tail = pivot(creature,Vector3(0,0.42,-0.50))
	sculpted(tail,"moss0_tail")
	leaf_blanket()
	add_glow_light(Vector3(0,1.7,0.1))

func build_frost_baby() -> void:
	accent = Color("#6f9fe6")
	glow_material = dot_material
	sculpted(creature,"frost0_body")
	four_legs()
	head = pivot(creature,Vector3(0,1.00,0.24))
	add_face(Color("#7cc4ff"),Color("#2c5fc0"),Color("#26365e"),0.32,0.37)
	for side in [-1,1]:
		var ear = pivot(head,Vector3(side*0.34,0.38,-0.04))
		ears.append(ear)
		sculpted(ear,"frost0_ear",side<0)
	tail = pivot(creature,Vector3(0,0.42,-0.46))
	sculpted(tail,"frost0_tail")
	add_glow_light(Vector3(0,1.3,-0.4))
	snow_caps()

# A flor da cabeça troca de cor a cada noite bem dormida.
func bloom(turn: int) -> void:
	for petal in petals:
		petal.material_override.albedo_color = [Color("#fff6e6"),Color("#ffc4dc"),Color("#ffe08a"),Color("#cdbdff"),Color("#ffb08a"),Color("#bfe6ff")][turn%6]

func remember_pose() -> void:
	for leg in legs:
		leg.set_meta("home", leg.position)
	head.set_meta("home", head.position)
	tail_home = tail.position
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

# Veste a cor deste indivíduo.
func wear(id: String) -> void:
	kind = id
	tint = Looks.dye(kind,looks)
	rune_tone = Looks.breed(kind,looks).get("rune",RUNE[kind])
	skins.clear()

func build(id: String, phase_of: int = 1, grown_up: float = 1.0) -> void:
	if is_instance_valid(creature):
		remove_child(creature)
		creature.queue_free()
	for list in [eyes,legs,wings,lids,ears,petals,blanket,runes,horns,brows,ears,flakes,sprouts]:
		list.clear()
	parts.clear()
	tail_fire = null
	tuck = 1.0 if sleeping else 0.0
	wear(id)
	phase_now = phase_of
	growth = grown_up
	stem = kind+("0" if phase_now==0 else "")
	if dot_material == null:
		dot_material = material(Color("#a9a3dc"),0.6)
		dot_material.emission_enabled = true
	creature = pivot(self,Vector3.ZERO)
	call("build_"+id+("_baby" if phase_now==0 else ""))
	add_sprouts()
	show_runes()
	remember_pose()

func react(what: String) -> void:
	action = what
	reaction = 1.5

# Ninguém dorme feito estátua: sonha, treme uma patinha e de vez em quando se vira.
func rest(delta: float) -> void:
	twitch = maxf(0.0,twitch-delta/1.3)
	twitch_wait -= delta
	if twitch_wait<=0.0:
		twitch = 1.0
		twitch_wait = 9.0+11.0*absf(sin(elapsed*3.7))
	turn_wait -= delta
	if turn_wait<=0.0:
		turn_wait = 28.0+30.0*absf(sin(elapsed*2.3))
		lying_goal = 0.0 if absf(lying_goal)>0.1 and sin(elapsed*5.1)>0.3 else (0.34 if lying_goal<=0.0 else -0.34)
		stir = 1.0

func _process(delta: float) -> void:
	if not is_instance_valid(creature):
		return
	elapsed += delta
	reaction = maxf(0,reaction-delta)
	phase += delta*lerpf(9.0,6.0,maxf(swim,fly))
	trick_left = maxf(0.0,trick_left-delta)
	# k vai de 0 a 1 ao longo do truque; ease entra e sai macio.
	var k = 1.0-trick_left/maxf(trick_time,0.01)
	var ease_now = smoothstep(0.0,0.18,k)*(1.0-smoothstep(0.80,1.0,k)) if trick_left>0 else 0.0
	var pose = trick if trick_left>0 else ""
	var wave = sin(elapsed*2.5)
	var excitement = reaction/1.5
	var jump = absf(sin(reaction*8.0))*0.3*excitement if action=="play" and reaction>0 else 0.0
	if pose=="dance":
		jump += absf(sin(elapsed*6.0))*0.13*ease_now
	elif pose=="hop":
		jump += absf(sin(k*PI*3.0))*0.32
	jump += absf(sin(phase))*0.05*gait*(1.0-maxf(swim,fly))
	creature.position.y = jump - (0.08 if kind=="spore" else 0.0) - (0.14*tuck if kind!="spore" else 0.0) + tall*(1.0-tuck)
	# Filhote anda gingando e tropeça; adolescente já tem o passo firme.
	var clumsy = 1.0-growth*0.5 if phase_now==0 else 0.0
	var tilt = sin(phase)*(0.05+0.08*clumsy)*gait
	var lean = 0.18*fly
	var nose = 0.45*clumsy*gait*smoothstep(0.965,1.0,sin(elapsed*0.8))
	match pose:
		"sit","beg","stars":
			lean -= (0.10 if kind=="spore" else 0.30)*ease_now
			nose = {"sit":0.16,"beg":-0.05,"stars":-0.42}[pose]*ease_now
		"stretch":
			lean += (0.10 if kind=="spore" else 0.24)*ease_now
			nose = -0.42*ease_now
		"shake":
			tilt += sin(elapsed*30.0)*0.14*ease_now
		"dance":
			tilt += sin(elapsed*6.0)*0.20*ease_now
			nose = sin(elapsed*12.0)*0.08*ease_now
		"sniff":
			lean += 0.08*ease_now
			nose = (0.38+0.05*sin(elapsed*16.0))*ease_now
		"sneeze":
			nose = -0.45*smoothstep(0.0,0.55,k)*(1.0-smoothstep(0.58,0.64,k))+0.55*smoothstep(0.58,0.66,k)*(1.0-smoothstep(0.8,1.0,k))
	creature.rotation.z = tilt
	creature.rotation.x = lerpf(creature.rotation.x,lean,minf(delta*7.0,1.0))
	if pose=="roll":
		# Gira em torno do meio do corpo, não das patas.
		var turn = smoothstep(0.08,0.92,k)*TAU
		creature.rotation.z = turn
		creature.position.x = sin(turn)*0.42
		creature.position.y += 0.42-cos(turn)*0.42
	else:
		creature.position.x = 0.0
		if pose in ["sit","beg","stars"] and kind!="spore":
			creature.position.y -= 0.05*ease_now
	if sleeping:
		rest(delta)
	else:
		lying_goal = 0.0
		twitch = 0.0
	stir = maxf(0.0,stir-delta/2.6)
	lying = lerpf(lying,lying_goal,minf(delta*(1.1 if sleeping else 3.0),1.0))
	creature.rotation.y = lying
	# Vira de lado com um empurrãozinho, como quem se ajeita.
	creature.rotation.z += sin(stir*PI)*0.10*signf(lying_goal-lying+0.001)
	creature.position.y += sin(stir*PI)*0.035
	# Uns cinco segundos por respiração: enche devagar e solta mais devagar ainda.
	breathing = sin(elapsed*1.2+0.35*sin(elapsed*1.2)) if sleeping else 0.0
	creature.scale.y = lerpf(creature.scale.y,(0.9 if sleeping else 1.0)+(breathing*0.052 if sleeping else wave*0.014),minf(delta*6.0,1.0))
	var nod = 0.0
	if reaction>0:
		nod = sin(reaction*16.0)*0.14*excitement if action=="feed" else -0.14*excitement
	head.rotation.x = lerpf(head.rotation.x,(0.22 if sleeping else 0.0)+nod+nose+(0.0 if sleeping else look.y)+level.x*(1.0-tuck),minf(delta*8.0,1.0))
	levelled = levelled.lerp(level*(1.0-tuck),minf(delta*8.0,1.0))
	head.rotation.z = (sin(elapsed*1.5)*0.035 if not sleeping else 0.10*signf(lying_goal)*tuck+0.02*breathing) - levelled.y + (0.16*excitement*sin(reaction*9.0) if action=="pet" else 0.0)
	look = look.lerp(look_goal,minf(delta*5.0,1.0))
	head.rotation.y = lerpf(head.rotation.y,0.0 if sleeping else look.x+(sin(k*TAU)*0.55 if pose=="look" else 0.0),minf(delta*9.0,1.0))
	tail.rotation.y = lerpf(sin(elapsed*(9.0 if reaction>0 else 2.0+gait*4.0))*(0.22+gait*0.15),{"ember":-2.25,"frost":-1.43}.get(kind,0.0),tuck)
	for cap in flakes:
		cap.visible = snow>0.12
		cap.scale = cap.get_meta("size")*Vector3(1.0,snow,1.0)*lerpf(0.55,1.0,snow)
	if kind=="ember":
		# Dorme com a cauda em volta do corpo, a chama perto do focinho.
		tail.rotation.x = -0.50*tuck
		tail.position = Vector3(0,0.40,-0.44).lerp(Vector3(0.34,0.26,-0.12),tuck)
	if kind=="frost":
		# Deita a cauda de lado e enrola em volta do corpo, até o focinho.
		tail.rotation.z = -1.45*tuck
		tail.position = tail_home.lerp(Vector3(-0.06,0.30,-0.42),tuck)
	var blink = sleeping or fmod(elapsed,4.2)<0.13 or (action=="pet" and reaction>0.5) or (pose=="stretch" and ease_now>0.6) or (pose=="sneeze" and k>0.35 and k<0.8)
	# Olhinhos: seguem algo de vez em quando; fecham sorrindo no carinho.
	gaze_wait -= delta
	if gaze_wait<=0:
		gaze_wait = 0.8+2.4*absf(sin(elapsed*7.3))
		gaze_goal = Vector2(sin(elapsed*3.1)*0.13,cos(elapsed*5.7)*0.08)
	gaze = gaze.lerp(gaze_goal,minf(delta*12.0,1.0))
	var glad = ((action=="pet" or action=="feed") and reaction>0.4) or (pose=="dance" and ease_now>0.5) or pose=="roll"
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
		leg.scale = limb_scale*lerpf(1.0,0.72,tuck)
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
		if pose in ["sit","beg","stars"] and not front and kind!="spore":
			leg.rotation.x -= 1.0*ease_now
			leg.position.y -= 0.02*ease_now
		if pose=="beg" and front:
			leg.rotation.x += (-0.9+sin(elapsed*9.0)*0.35)*ease_now*(1.0 if side>0 else 0.35)
		if twitch>0.0 and (front==(side>0)):
			# Corre no sonho: duas patinhas dão uns tremeliques.
			leg.rotation.x += sin(elapsed*19.0)*0.22*sin(twitch*PI)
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
	alert = maxf(0.0,alert-delta*0.4)
	for ear in ears:
		var side = signf(ear.position.x)
		ear.rotation.z = -side*(0.52-0.34*sin(alert*PI*0.5)+0.55*tuck+0.10*sin(elapsed*1.3+side)*(1.0-tuck)+0.25*smoothstep(0.93,1.0,sin(elapsed*0.9+side*0.4))+(0.22*sin(elapsed*23.0)*sin(twitch*PI) if twitch>0.0 and side>0 else 0.0))
	for wing in wings:
		if kind=="ember":
			wing.scale = Vector3.ONE*wing_scale
	# O rosto segue a emoção, não a idade: bravo só quando cospe fogo ou ruge.
	if phase_now==1:
		var fierce = clampf(flare*1.4,0.0,1.0)
		mien = lerpf(mien,1.0 if glad or excitement>0.2 else -fierce,minf(delta*8.0,1.0))
		var silly = maxf(0.0,sin(elapsed*0.37+1.0)-0.75)*4.0*(1.0-fierce)
		for brow in brows:
			var side = signf(brow.position.x)
			brow.position.y = 0.285+0.055*maxf(mien,0.0)-0.030*maxf(-mien,0.0)+(0.055*silly if side>0 else 0.0)
			brow.rotation.z = side*(-0.10-0.16*maxf(mien,0.0)+0.40*maxf(-mien,0.0))
		var base = GAZE[kind]
		for eye in eyes:
			eye.material_override.set_shader_parameter("high",base[0]+0.12*maxf(mien,0.0)-0.20*maxf(-mien,0.0))
			eye.material_override.set_shader_parameter("tilt",base[2]-0.06*maxf(mien,0.0)+0.16*maxf(-mien,0.0))
	var head_home: Vector3 = head.get_meta("home")
	var rest_offset = Vector3(0,-0.13,-0.16) if kind=="spore" else Vector3(0,-0.30,0.12)
	head.position = head_home+rest_offset*tuck
	# As folhas do cobertor abrem uma por uma.
	for i in range(blanket.size()):
		var over = clampf(tuck*2.2-0.12*i,0.0,1.0)
		blanket[i].visible = over>0.02
		blanket[i].scale = blanket[i].get_meta("size")*maxf(over,0.02)
	if tail_fire:
		var fire_size = (0.55 if sleeping else lerpf(0.75,1.15,mood))+0.25*excitement
		tail_fire.scale = Vector3(0.62,0.78,1.0)*fire_size
		tail_fire.material_override.set_shader_parameter("tint",Color("#7a4dff").lerp(Looks.breed(kind,looks).get("fire",Color("#ff5a14")),clampf((mood-0.35)/0.3,0,1)))
	if dot_material:
		var tone = mood_color(mood)
		var target = lerpf(0.02,0.34,mood)+0.05*sin(elapsed*1.8)+(0.25 if kind=="ember" else 0.0)
		target = maxf(target,night*(0.7+0.2*sin(elapsed*1.2)))
		if action=="pet" or action=="play":
			target += excitement*0.7
		dot_strength = lerpf(dot_strength,target,minf(delta*5.0,1.0))
		dot_material.albedo_color = Color("#b3addf").lerp(tone,0.6) if kind!="ember" else Color("#ff9a3c").lerp(tone,0.4)
		dot_material.emission = dot_material.emission.lerp(tone,minf(delta*4.0,1.0))
		dot_material.emission_energy_multiplier = dot_strength
		if phase_now==0:
			glow_light.light_color = dot_material.emission
			glow_light.light_energy = dot_strength*lerpf(0.35,0.9,night)
	if glow_material and phase_now==1:
		# A runa tem a cor da espécie; o humor puxa o tom de leve e manda na força.
		var tone: Color = rune_tone.lerp(mood_color(mood),0.40*clampf((0.6-mood)/0.4,0.0,1.0))
		flare = maxf(0.0,flare-delta*0.7)
		var target = lerpf(0.10,0.62,mood)+0.10*sin(elapsed*1.8)
		target = maxf(target,night*(0.95+0.25*sin(elapsed*1.2)))
		if sleeping:
			target = 0.35+0.22*breathing
		if action=="pet" or action=="play":
			target += excitement*0.7
		target += flare*1.6
		glow_strength = lerpf(glow_strength,target,minf(delta*5.0,1.0))
		glow_material.albedo_color = tone
		glow_material.emission = glow_material.emission.lerp(tone,minf(delta*4.0,1.0))
		glow_material.emission_energy_multiplier = glow_strength
		glow_light.light_color = glow_material.emission
		glow_light.light_energy = glow_strength*lerpf(0.35,0.9,night)
