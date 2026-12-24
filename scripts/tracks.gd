extends RefCounted
# Rastros: por onde a criatura passa, o chão cede; chão pisado é mais fácil de andar,
# e o tempo, a chuva e a neve apagam. As trilhas mostram os caminhos preferidos dela.
# Estudo e experimento em docs/rastros.md.
#
# O desgaste é guardado com a hora em que foi feito e só é descontado na leitura,
# então o mundo inteiro envelhece sem custo. O shader do chão faz a mesma conta.

const CELL = 0.25
const HALF = 52
const SIDE = HALF*2+1
# Minutos para um rastro cair à metade: tempo firme, e com chuva ou neve caindo.
const FADE = {"spore":[8.0,3.0],"ember":[10.0,4.0],"moss":[12.0,8.0],"frost":[9.0,0.7]}
# Quanto cada passagem marca, por segundo parada no mesmo quadrado.
const PRESS = 1.6
const EASIER = 0.18
const PRINTS = 160

var world: Node3D
var worn := PackedFloat32Array()
var born := PackedFloat32Array()
var age: float = 0.0
var image: Image
var texture: ImageTexture
var changed: bool = false
var late: float = 0.0
var prints: MultiMeshInstance3D
var paws: Array = []
var turn: int = 0

func setup(owner_world: Node3D, ground: ShaderMaterial) -> void:
	world = owner_world
	worn.resize(SIDE*SIDE)
	born.resize(SIDE*SIDE)
	image = Image.create_empty(SIDE,SIDE,false,Image.FORMAT_RGF)
	texture = ImageTexture.create_from_image(image)
	ground.set_shader_parameter("tracks",texture)
	ground.set_shader_parameter("tread",{"spore":Color("#c9a877"),"ember":Color("#8d5a45"),"moss":Color("#8b6a42"),"frost":Color("#5f80bd")}[world.id])
	ground.set_shader_parameter("trodden",{"spore":0.75,"ember":0.7,"moss":0.9,"frost":0.85}[world.id])
	world.ground_mat = ground
	if world.id=="frost":
		build_prints()

func cell(p: Vector2) -> int:
	var c = Vector2i((p/CELL).round())
	if absi(c.x)>HALF or absi(c.y)>HALF:
		return -1
	return (c.y+HALF)*SIDE+c.x+HALF

func wear(p: Vector2) -> float:
	var i = cell(p)
	return 0.0 if i<0 or worn[i]==0.0 else worn[i]*pow(0.5,age-born[i])

func step(delta: float) -> void:
	age += delta/60.0/FADE[world.id][1 if world.weather=="rain" else 0]
	late -= delta
	if late<=0.0:
		late = 0.4
		world.ground_mat.set_shader_parameter("track_age",age)
		if changed:
			changed = false
			texture.update(image)
		age_prints()

func press(p: Vector2, delta: float) -> void:
	var i = cell(p)
	if i<0:
		return
	worn[i] = minf(1.0,wear(p)+PRESS*delta*(1.0-wear(p)))
	born[i] = age
	image.set_pixel(i%SIDE,i/SIDE,Color(worn[i],age,0))
	changed = true

# ---------------------------------------------------------------- patinhas na neve

func build_prints() -> void:
	var paw = SphereMesh.new()
	paw.radius = 0.5
	paw.height = 1.0
	paw.radial_segments = 10
	paw.rings = 4
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	paw.material = mat
	var many = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = paw
	many.instance_count = PRINTS
	for i in range(PRINTS):
		many.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3.ONE*0.001),Vector3(0,-9,0)))
		paws.append({"age":-1.0,"p":Vector3.ZERO})
	prints = MultiMeshInstance3D.new()
	prints.multimesh = many
	prints.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(prints)

# Um par de patas por passo: a da frente e, um pouco atrás, a de trás.
func leave_paw(p: Vector2, heading: float, side: float, size: float) -> void:
	if prints==null:
		return
	var front = Vector2(sin(heading),cos(heading))
	var across = Vector2(front.y,-front.x)
	for back in [0.18,-0.24]:
		var q = p+front*back*size+across*side*0.15*size
		var basis = Basis(Vector3.UP,heading).scaled_local(Vector3(0.13,0.012,0.17)*size)
		var at = world.on_ground(q,0.012)
		prints.multimesh.set_instance_transform(turn,Transform3D(basis,at))
		prints.multimesh.set_instance_color(turn,shade(1.0))
		paws[turn] = {"age":age,"p":at}
		turn = (turn+1)%PRINTS

func shade(strength: float) -> Color:
	var c = Color("#5b7ab4").lerp(Color("#22407f"),world.night)
	c.a = 0.62*strength
	return c

func age_prints() -> void:
	if prints==null:
		return
	for i in range(PRINTS):
		if paws[i].age>=0.0:
			prints.multimesh.set_instance_color(i,shade(pow(0.5,(age-paws[i].age)*2.0)))
