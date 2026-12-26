extends "res://scripts/pet_model.gd"
# A Pandora, uma cachorra de verdade. Tudo o que é só dela mora aqui; o núcleo não a conhece.
# Os movimentos são os de pet_model.gd, com os mesmos pivôs. O corpo dela é uma peça só:
# a cada quadro os ossos copiam os pivôs.
# 55 cm na cernelha (estimativa), na régua do quintal.
const SCALE = 0.77
# Direito castanho, esquerdo azul-claro. O lado é o dela: o esquerdo fica em x positivo.
const EYES = {-1:[Color("#c58a48"),Color("#7d5028")],1:[Color("#bfe6f9"),Color("#559bd2")]}
const LINE = Color("#4a2f2c")
const EYE = Vector3(0.112,0.086,-0.001)
# alto, baixo, inclinação, curva, traço, tamanho da íris, pupila
const LOOK = [0.90,0.80,0.10,2.1,0.16,0.94,Vector2(0.42,0.47)]
# Quem segura cada osso. O que não está aqui pende do corpo.
const UP = {"neck":"","head":"neck","earL":"head","earR":"head","tail1":"tail0","tail2":"tail1","tail3":"tail2","tail4":"tail3",
	"foreL":"armL","handL":"foreL","foreR":"armR","handR":"foreR","shinL":"thighL","footL":"shinL","shinR":"thighR","footR":"shinR"}
var joint: Dictionary = {}
var bones: Skeleton3D
# Quanto a cauda sobe: -1 caída, 0 esticada, 1 curvada para cima.
var tail_up: float = 1.0
# Inclina a cabeça para o lado, encarando: jeito dela, das fotos.
var tilt_goal: float = 0.0
var tilt: float = 0.0
static var coat: ShaderMaterial

func stature() -> float:
	return SCALE

func build(_id: String = "pandora", _phase_of: int = 1, _grown_up: float = 1.0) -> void:
	if is_instance_valid(creature):
		remove_child(creature)
		creature.queue_free()
	for list in [eyes,legs,lids,ears]:
		list.clear()
	joint.clear()
	kind = "pandora"
	stem = "pandora"
	phase_now = 2      # não é filhote nem adolescente dracônico: não muda de fase
	growth = 1.0
	tuck = 1.0 if sleeping else 0.0
	creature = pivot(self,Vector3.ZERO)
	var body = MeshInstance3D.new()
	body.mesh = load("res://models/pandora_body.res")
	body.material_override = fur()
	bones = Skeleton3D.new()
	creature.add_child(bones)
	var names: Array = body.mesh.get_meta("bones")
	var spots: Array = body.mesh.get_meta("joints")
	for i in range(names.size()):
		bones.add_bone(names[i])
		bones.set_bone_rest(i,Transform3D(Basis.IDENTITY,spots[i]))
		var over: Node3D = joint.get(UP.get(names[i],""),creature)
		joint[names[i]] = pivot(over,spots[i]-(spots[names.find(UP[names[i]])] if over!=creature else Vector3.ZERO))
	bones.add_child(body)
	body.skin = bones.create_skin_from_rest_transforms()
	body.skeleton = NodePath("..")
	body.extra_cull_margin = 0.5
	head = joint.head
	tail = joint.tail0
	for n in ["armR","thighR","armL","thighL"]:
		legs.append(joint[n])
	var lips = MeshInstance3D.new()
	lips.mesh = load("res://models/pandora_mouth.res")
	lips.material_override = painted()
	lips.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	lips.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	head.add_child(lips)
	var edge = lips.mesh.get_aabb()
	muzzle = pivot(head,Vector3(0,edge.position.y,edge.end.z))
	var size: float = body.mesh.get_meta("head_size").x
	for side in [-1,1]:
		add_eye(body.mesh.get_meta("eye"),body.mesh.get_meta("eye_normal")*Vector3(1.0/0.85,2.0,1.0),side,EYE*size,EYES[side][0],EYES[side][1],LINE,0.05*size,0.42*size)
		# Olho fechado: um risco esculpido sobre a pele, no lugar das contas das outras criaturas.
		for bead in lids[-1].get_children():
			bead.free()
		var shut = MeshInstance3D.new()
		shut.mesh = load("res://models/pandora_shut.res")
		shut.material_override = lips.material_override
		shut.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lids[-1].add_child(shut)
		shut.transform = (lids[-1].get_parent().transform*lids[-1].transform).affine_inverse()*Transform3D(Basis.from_scale(Vector3(side,1,1)),Vector3.ZERO)
		for i in range(7):
			eyes[-1].material_override.set_shader_parameter(["high","low","tilt","arch","lash","size","pupil"][i],LOOK[i])
	remember_pose()
	pose_bones()

func _process(delta: float) -> void:
	super._process(delta)
	if not is_instance_valid(creature):
		return
	tilt = lerpf(tilt,tilt_goal,minf(delta*4.0,1.0))
	head.rotation.z += tilt
	# A cauda é uma corrente: cada osso passa a curva ao próximo.
	for i in range(5):
		var bend = tail_up*[0.18,0.50,0.52,0.55,0.70][i] if tail_up>=0.0 else -tail_up*[-1.10,-0.22,-0.04,0.10,0.20][i]
		joint["tail%d"%i].rotation.x = bend
		if i>0:
			joint["tail%d"%i].rotation.y = tail.rotation.y*0.55
	pose_bones()

func pose_bones() -> void:
	for i in range(bones.get_bone_count()):
		var node: Node3D = joint[bones.get_bone_name(i)]
		var at = node.transform
		var over = node.get_parent()
		while over!=creature:
			at = over.transform*at
			over = over.get_parent()
		bones.set_bone_pose(i,at)

# Pelo curto e branco. Alfa da cor: 1 é pelo, 0 é pele à mostra (nariz, dentro da orelha, unha).
# Posição e normal de repouso vêm em CUSTOM0 e 1: assim o pelo não escorrega quando ela se mexe.
func fur() -> ShaderMaterial:
	if coat:
		return coat
	var shader = Shader.new()
	shader.code = """
shader_type spatial;
uniform sampler2D hair : filter_linear_mipmap, repeat_enable;
uniform float often = 2.3;
uniform float depth = 0.20;
// Luz que o lugar devolve: pelo branco na sombra continua branco.
uniform float lift = 0.0;
varying vec3 at;
varying vec3 facing;
varying float bare;
void vertex(){
	at = CUSTOM0.xyz*vec3(1.0,-1.0,1.0)*often;
	facing = pow(abs(CUSTOM1.xyz),vec3(4.0));
	facing /= dot(facing,vec3(1.0));
	bare = 1.0-COLOR.a;
	if (!OUTPUT_IS_SRGB) COLOR.rgb = mix(pow((COLOR.rgb+vec3(0.055))/1.055,vec3(2.4)),COLOR.rgb/12.92,lessThan(COLOR.rgb,vec3(0.04045)));
}
void fragment(){
	vec4 h = texture(hair,at.xy)*facing.z+texture(hair,at.xz)*facing.y+texture(hair,at.zy*vec2(-1.0,1.0))*facing.x;
	ALBEDO = COLOR.rgb*mix(mix(1.0,h.a,depth),1.0,bare);
	EMISSION = ALBEDO*lift*0.10;
	ALBEDO *= 1.0+lift*0.37;
	NORMAL_MAP = h.rgb;
	NORMAL_MAP_DEPTH = depth*(1.0-bare);
	ROUGHNESS = mix(0.88,0.42,bare);
	RIM = 0.04*(1.0-bare);
	RIM_TINT = 0.6;
}
"""
	coat = ShaderMaterial.new()
	coat.shader = shader
	coat.set_shader_parameter("hair",load("res://texturas/pelo.png"))
	return coat
