extends "res://scripts/world.gd"
# Quintal de Casa: a ilha da Pandora. O lugar inteiro, o que ele oferece a quem mora nele e o
# que acontece quando você toca, joga alguma coisa ou volta depois de um tempo.
#
# Tudo é medido em metros, como numa planta: x a partir do muro esquerdo (de quem sai da
# casa e olha para o portão), z a partir da parede da casa até o portão. Para corrigir uma
# medida, troque o número aqui; colisão, caminhos e telhados vêm juntos.
#
# As medidas são estimadas pelo desenho aprovado e pelo tamanho comum das coisas. Não há
# foto do quintal inteiro.

const Pandora = preload("res://scripts/pandora.gd")
const Companion = preload("res://scripts/companion.gd")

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
var keeper: Shader
# As caixas de verdade, para o teste conferir que ninguém atravessa nada.
var boxes: Array = []

# ---------------------------------------------------------------- o que o lugar oferece
# Em metros, na mesma planta de THINGS: se a planta mudar, isto muda junto.

# Onde dá para deitar: como se diz, ponto e para onde fica virada (graus, como em THINGS).
const CORNERS = [["ao lado do sofá",1.40,1.90,180],["embaixo do telhado",3.10,2.30,180],["perto da mesa",4.70,2.00,250],["na beirada do piso",2.30,3.30,180],
	["no cimento",3.40,5.30,0],["perto da mangueira",4.40,5.70,270],["entre os carros",3.10,8.70,0],["perto do portão",3.10,11.30,90]]
# O que dá para observar: como se diz, onde está (com altura) e de onde se vê.
const SIGHTS = [["o portão",Vector3(3.10,0.90,12.4),Vector2(3.10,6.70)],["a porta de casa",Vector3(3.90,0.70,-0.1),Vector2(3.90,2.10)],["o muro",Vector3(-0.1,2.0,6.60),Vector2(2.20,5.90)],
	["o outro lado do muro",Vector3(6.3,2.0,5.0),Vector2(4.30,4.60)],["a rua",Vector3(2.2,0.8,12.6),Vector2(3.10,10.9)]]
# As voltas que dá para fazer.
const ROUNDS = [[[2.0,6.3],[0.55,7.4],[0.55,9.2],[0.62,11.3],[3.10,11.35],[3.10,9.2],[3.10,6.6]],
	[[4.2,6.4],[5.65,7.4],[5.65,9.2],[5.6,11.3],[3.10,11.35],[3.10,9.2],[3.10,6.6]],
	[[1.6,3.2],[1.5,1.2],[3.1,0.9],[4.6,1.2],[4.3,3.2],[3.2,4.6]],
	[[2.6,3.2],[1.4,5.0],[2.6,6.4],[4.6,5.6],[4.2,3.6]]]
const NAMES = {"sofa":"o sofá","armchair":"a poltrona","bike":"a bicicleta","table":"o pé da mesa","bucket":"o balde","water":"a vasilha de água","column":"a coluna","car":"a roda do carro","hose":"a mangueira"}
var corners: Array = []
var sights: Array = []
var rounds: Array = []

func offer() -> void:
	corners = CORNERS.map(func(c): return {"say":c[0],"p":at(c[1],c[2]),"turn":deg_to_rad(c[3]+180.0)})
	sights = SIGHTS.map(func(s): return {"say":s[0],"at":spot(s[1].x,s[1].y,s[1].z),"from":at(s[2].x,s[2].y)})
	rounds = ROUNDS.map(func(r): return r.map(func(q): return at(q[0],q[1])))

# De onde o focinho alcança cada coisa sem encostar.
func smells() -> Array:
	var list = []
	for b in boxes:
		for i in range(16):
			var way = Vector2.from_angle(i*TAU/16.0)
			var d = way.rotated(b.turn).abs()
			var edge = minf(b.half.x/maxf(d.x,0.001),b.half.y/maxf(d.y,0.001))
			var p: Vector2 = b.p+way*(edge+traits.front+0.06)
			if nav.free_spot(p)==p and push_out(p+way*traits.back,0.06)==Vector2.ZERO:
				list.append({"name":NAMES[b.kind],"p":p,"at":b.p})
	for t in THINGS.filter(func(t): return not t.get("solid",true)):
		var q = at(t.x,t.z)
		for i in range(8):
			var p = q+Vector2.from_angle(i*TAU/8.0)*traits.front
			if nav.free_spot(p)==p:
				list.append({"name":NAMES[t.kind],"p":p,"at":q})
	return list

# Quanto falta para um ponto do corpo sair de dentro de muro ou objeto. Zero: está livre.
func push_out(q: Vector2, r: float) -> Vector2:
	var room = Rect2(at(0,DEEP),Vector2(WIDE,DEEP)*M).grow(-r)
	var out = q.clamp(room.position,room.end)-q
	for b in boxes:
		var d = (q-b.p).rotated(b.turn)
		var over = b.half+Vector2(r,r)-d.abs()
		if over.x>0.0 and over.y>0.0:
			var way = Vector2(signf(d.x)*over.x,0) if over.x<over.y else Vector2(0,signf(d.y)*over.y)
			out += way.rotated(-b.turn)
	return out

# ---------------------------------------------------------------- o que vem de você

func call_to(p: Vector2) -> bool:
	if mode=="sleep":
		say(state.pet_name+" está dormindo...")
		return false
	let_go()
	mind.called(self,p)
	marker.position = Vector3(p.x,surface(p)+0.05,p.y)
	marker_life = 0.9
	return true

func caress() -> bool:
	if mode!="sleep":
		mind.petted(self)
	return super.caress()

func melt() -> void:
	feel("heart",2.4)
	say(state.pet_name+" se deitou de tanto carinho!")
	let_go()
	mind.attend([{"stay":6.0,"pose":"lie","look":"you"}])

# Tocou num objeto: ela vai ver.
func touch_thing(screen: Vector2) -> bool:
	var b = thing_at(camera.project_ray_origin(screen),camera.project_ray_normal(screen))
	if b.is_empty():
		return false
	if mode=="sleep":
		say(state.pet_name+" está dormindo...")
		return true
	let_go()
	return mind.sent(self,NAMES[b.kind],b.p)

# O primeiro objeto no caminho do dedo. A folga ajuda nos pequenos, como a vasilha.
func thing_at(from: Vector3, dir: Vector3) -> Dictionary:
	var best = {}
	var near = INF
	for b in boxes:
		var o = (from-Vector3(b.p.x,height(b.p),b.p.y)).rotated(Vector3.UP,-b.turn)
		var wide = Vector2(maxf(b.half.x,0.34),maxf(b.half.y,0.34))
		var hit = AABB(Vector3(-wide.x,0,-wide.y),Vector3(wide.x*2.0,maxf(b.tall,0.3),wide.y*2.0)).intersects_ray(o,dir.rotated(Vector3.UP,-b.turn))
		if hit!=null and hit.distance_to(o)<near:
			near = hit.distance_to(o)
			best = b
	return best

func toggle_sleep() -> void:
	if mode=="sleep":
		mind.wake(self)
	else:
		let_go()
		mind.attend(mind.bed(self,0.0))
		say(state.pet_name+" foi procurar um canto para dormir.")
	refresh()
	tell_changed()

# ---------------------------------------------------------------- petisco e bola

const BALL = 0.11

func throw_item(what: String, p: Vector2) -> bool:
	if refuses(what):
		return false
	drop_item()
	p = nav.free_spot(p)
	var node = model.pivot(self,Vector3(p.x,surface(p)+2.0,p.y))
	if what=="food":
		# Biscoito em forma de osso.
		for x in [-0.075,0.075]:
			for z in [-0.032,0.032]:
				model.ellipsoid(node,Vector3(x,0,z),Vector3(0.044,0.030,0.044),Color("#d39a5c"))
		model.ellipsoid(node,Vector3.ZERO,Vector3(0.095,0.026,0.034),Color("#dba263"))
		node.rotation.y = rng.randf()*TAU
	else:
		# De tênis: a clara some na boca de um bicho branco.
		model.ellipsoid(node,Vector3.ZERO,Vector3.ONE*BALL,Color("#c3dc35"))
		model.ellipsoid(node,Vector3.ZERO,Vector3(0.16,1.02,1.02)*BALL,Color("#fffbe8"))
	var roll = Vector2.from_angle(rng.randf()*TAU)*(rng.randf_range(0.6,1.5) if what=="ball" else 0.0)
	item = {"kind":what,"node":node,"v":Vector3(roll.x,0,roll.y),"life":0.0,"size":BALL if what=="ball" else 0.03}
	sound.emit("throw",1.0)
	say(state.pet_name+" viu "+("a bola!" if what=="ball" else Domestic.who(id).snack[2]+"!"))
	mind.fetch(self)
	return true

# Cai, quica, rola e bate no que houver. O corpo dela também empurra.
func update_item(delta: float) -> void:
	if item.is_empty():
		return
	var node: Node3D = item.node
	if item.get("held",false):
		node.position = mouth(item.size*0.45)
		return
	item.life += delta
	if item.life>45.0:
		drop_item()
		return
	item.v.y -= 7.0*delta
	var pos: Vector3 = node.position+item.v*delta
	var p = Vector2(pos.x,pos.z)
	var out = push_out(p,item.size+0.05)
	var gap = p-place
	if out==Vector2.ZERO and gap.length()<0.40 and gap.length()>0.001 and pos.y<height_now+0.5:
		out = gap.normalized()*minf(0.40-gap.length(),delta*2.0)
	if out!=Vector2.ZERO:
		p += out
		var way = out.normalized()
		var into: float = minf(0.0,Vector2(item.v.x,item.v.z).dot(way))
		item.v.x -= way.x*into*1.5
		item.v.z -= way.y*into*1.5
	pos.x = p.x
	pos.z = p.y
	var ground: float = surface(p)+item.size
	if pos.y<ground:
		pos.y = ground
		item.v.y = -item.v.y*0.45 if item.v.y<-0.8 else 0.0
		var slow = minf(delta*(0.9 if item.kind=="ball" else 9.0),1.0)
		item.v.x = lerpf(item.v.x,0.0,slow)
		item.v.z = lerpf(item.v.z,0.0,slow)
	node.position = pos
	if item.kind=="ball":
		node.rotation += Vector3(item.v.z,0,-item.v.x)*delta/BALL*0.6

# O focinho alcança o que está no chão?
func at_nose() -> bool:
	if item.is_empty():
		return false
	var way = Vector2(item.node.position.x,item.node.position.z)-place
	return way.length()<traits.front+0.30 and absf(wrapf(atan2(way.x,way.y)-heading,-PI,PI))<0.7

func let_go() -> void:
	if item.get("held",false):
		item.held = false
		item.v = Vector3.ZERO

func bite() -> void:
	if not item.is_empty():
		item.node.scale = Vector3.ONE*0.55
		sound.emit("munch",1.15)

func finish_snack() -> void:
	drop_item()
	if not state.interact("feed"):
		return
	model.react("feed")
	voice.emit("happy")
	tell("comida","comeu "+Domestic.who(id).snack[2],"petisco")
	state.live_through("ganhou um petisco seu","social",0.005)
	refresh()
	tell_changed()

func give_back() -> void:
	let_go()
	if not state.interact("play"):
		return
	model.react("play")
	feel("star")
	tell("brincar","trouxe a bola de volta","bola")
	state.live_through("buscou a bola","playful",0.01)
	state.impress("play",0.3)
	# Carinho logo depois ensina que buscar a bola é bom.
	mind.last_choice = "play"
	mind.since = 0.0
	refresh()
	tell_changed()

# ---------------------------------------------------------------- chegar e voltar

# De perto: aqui o morador é um cachorro num quintal inteiro, e de longe ele some.
func immerse() -> void:
	super.immerse()
	distance = 6.6
	pitch = 0.36
	room_below = -0.30
	camera.v_offset = room_below

# Ao abrir: dormindo no canto dela, como ficou, ou em pé no meio do piso.
func settle_in(_at: Variant = null) -> void:
	place = nav.free_spot(at(3.1,2.0))
	if state.sleeping:
		mind.lying(self,mind.pick_corner(self),0.0)
		mind.attend([])
		mode = "sleep"
		model.sleeping = true
		model.drowse = 1.0
	height_now = surface(place)
	model.position = Vector3(place.x,height_now,place.y)
	model.rotation = Vector3(0,heading,0)

# Você saiu e voltou: ela descansou num canto, e é lá que está. Nada de fome nem de saudade.
func while_away(hours: float) -> String:
	if hours<1.0 or mode=="sleep":
		return ""
	drop_item()
	var corner: Dictionary = mind.pick_corner(self)
	mind.lying(self,corner,rng.randf_range(9.0,16.0))
	mind.rested(self,corner.say)
	teller = state
	note("casa","descansou "+corner.say+" enquanto você estava fora","canto")
	return "Enquanto você estava fora, "+state.pet_name+" descansou "+corner.say+"."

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

# Só as etapas do lugar. Casinha, despensa, plantio e ninho são dos mundos das criaturas.
func prepare(species: String, pet_state: RefCounted) -> Array:
	id = species
	state = pet_state
	elder = pet_state
	cycles.world = self
	# Do lugar, só o título e a água; passo, tamanho e jeito são do morador.
	traits = {"title":Pandora.WHO.title,"about":"","water":-9.0,"bed":at(0.5,1.95)}.merged(Pandora.WAYS)
	mind = Companion.new()
	offer()
	rng.seed = hash(id)
	noise.seed = 7
	noise.frequency = 0.45
	var steps: Array = [func():
		veil = Veil.new()
		add_child(veil)
		model = Pandora.new()
		add_child(model)
		model.build()
		build_light()]
	for part in range(6):
		steps.append(build_field.bind(part,6))
	steps.append_array([build_ground,build_skirt,build_floor,build_walls,build_roofs,build_gate,build_things,build_outside,
		build_props,bake_static,func(): nav.setup(self),build_effects,func():
			model.scale = Vector3.ONE*traits.scale*model.stature()
			settle_in()
			night = 1.0 if is_dark() else 0.0
			ready_now = true])
	return steps

# Solta, ela decide sozinha. Presa, fica onde a puserem: serve para fotografar.
var loose: bool = true

func _process(delta: float) -> void:
	clock += delta
	if loose:
		live(minf(delta,0.1))
	show_notice(1.15)
	marker_life = maxf(0.0,marker_life-delta)
	marker.visible = marker_life>0.0
	update_sky(delta)
	for what in ["low","high"]:
		gloss.set_shader_parameter(what,sky.get_shader_parameter(what))
	glow_indoors()
	shade_under()
	update_camera(delta)
	# O quintal é comprido: sem isto, a parte coberta do fundo fica no sol quando vista do portão.
	sun.directional_shadow_max_distance = distance+15.0

# Um passo da vida dela.
func live(delta: float) -> void:
	mind.live(self,delta)
	update_item(delta)
	# Unha no piso, uma vez a cada meio passo, e o focinho quando fareja.
	var beat = int(model.step*2.0)
	if beat!=stride:
		stride = beat
		if model.stroll>0.5:
			sound.emit("step_stone",1.45)
	whiff -= delta
	if model.nose_low>0.8 and whiff<=0.0:
		whiff = rng.randf_range(1.0,1.8)
		sound.emit("yard_sniff",1.0)

var whiff: float = 0.0

func glow_indoors() -> void:
	# De dia, o cimento ensolarado devolve luz quente para baixo dos telhados. À noite, quem
	# aquece é a janela da casa.
	var bright = (1.0-night)*(1.0-rain*0.65)
	bounce.light_energy = 0.72*bright
	lamp.light_energy = 1.35*night
	for mat in coats:
		mat.set_shader_parameter("day",bright)
		mat.set_shader_parameter("night",night)
	# O mesmo clareado que parede e piso cobertos já têm, para ela não ficar cinza na sombra.
	model.fur().set_shader_parameter("lift",smoothstep(6.8,5.4,DEEP*0.5-model.position.z/M)*bright)

# Luz indireta de mentira: duas luzes redondas, sem sombra, que também pegam na criatura.
var bounce: OmniLight3D
var lamp: OmniLight3D

func build_light() -> void:
	super.build_light()
	for d in [[spot(3.1,1.25,4.9),8.6,0.75,Color("#ffdcb6")],[spot(1.9,1.65,0.75),7.4,0.9,Color("#ffb060")]]:
		var light = OmniLight3D.new()
		light.omni_range = d[1]
		light.omni_attenuation = d[2]
		light.light_color = d[3]
		light.light_specular = 0.0
		light.light_energy = 0.0
		add_child(light)
		light.position = d[0]
		if bounce==null:
			bounce = light
		else:
			lamp = light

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
	# Borda de terra, como a dos outros mundos: barrigas largas e recortes miúdos.
	return t*(1.0+0.030*sin(a*3.0+0.6)+0.022*sin(a*5.0+2.1)+0.014*sin(a*9.0+1.0)+0.010*sin(a*17.0+2.0))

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
uniform float roofed = 0.0;
uniform float day = 1.0;
uniform float tile = 0.64;
uniform sampler2D marble: repeat_enable, filter_linear_mipmap;
uniform sampler2D cement: repeat_enable, filter_linear_mipmap;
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
void vertex(){ wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; up = NORMAL; }
void fragment(){
	vec3 c;
	// Derivada fica fora do if: dentro dele, placa de celular pode errar na divisa.
	vec2 q = wp.xz/tile;
	vec2 qx = dFdx(q);
	vec2 qy = dFdy(q);
	float soft = fwidth(q.x)+fwidth(q.y);
	// O cimento: manchas de uso em dois tamanhos, para o desenho não se repetir à vista, e rachaduras.
	vec3 k = texture(cement,wp.xz*0.150).rgb;
	float wide = texture(cement,vec2(wp.z*0.8+wp.x*0.6,wp.x*0.8-wp.z*0.6)*0.055+0.37).r;
	float grit = texture(cement,wp.xz*0.62).b;
	if (wp.z>edge){
		// Cerâmica marmorizada: cada peça é um pedaço diferente do mesmo mármore, em um de quatro giros.
		vec2 slab = floor(q);
		vec2 f = fract(q)-0.5;
		float turn = floor(hash(slab)*4.0);
		vec2 r = mod(turn,2.0)>0.5 ? vec2(-f.y,f.x) : f;
		r = turn>1.5 ? -r : r;
		vec3 m = textureGrad(marble,r*0.62+vec2(hash(slab+17.0),hash(slab+31.0)),qx*0.62,qy*0.62).rgb;
		c = mix(vec3(0.660,0.598,0.553),vec3(0.775,0.716,0.666),m.r);
		c = mix(c,vec3(0.925,0.880,0.835),m.g*0.85);
		c *= (0.95+0.10*m.b)*(0.93+0.13*hash(slab+5.0));
		// Quina arredondada e rejunte, com borda que não serrilha de longe.
		float rim = 0.5-max(abs(f.x),abs(f.y));
		c *= mix(0.84,1.0,smoothstep(0.012,0.055+soft*0.5,rim));
		c = mix(vec3(0.790,0.715,0.650),c,smoothstep(0.011-soft*0.35,0.015+soft*0.35,rim)*step(0.5,up.y));
		// Esmalte: clareia de raspão, como louça.
		c = mix(c,vec3(0.92,0.88,0.84),0.24*pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),3.0));
		c = mix(vec3(0.480,0.430,0.400),c,step(0.5,up.y));
	} else {
		c = mix(vec3(0.520,0.480,0.445),vec3(0.735,0.690,0.640),k.r*0.55+wide*0.45);
		c = mix(c,c*0.58,k.g*0.70)*(0.93+0.14*grit);
	}
	// Embaixo dos telhados a luz bate nos muros e no piso e volta: é sombra clara, não breu.
	c *= 1.0+vec3(0.40,0.41,0.42)*(wp.z>edge ? 1.0 : 0.45)*smoothstep(roofed-0.9,roofed+0.7,wp.z)*day;
	float near = texture(contact,(wp.xz-yard.xy)/yard.zw).r*step(0.5,up.y);
	ALBEDO = c*under(wp.xz)*mix(vec3(1.0),vec3(0.42,0.34,0.42),near);
	ROUGHNESS = 1.0;
}
"""
	floor_mat = ShaderMaterial.new()
	floor_mat.shader = shader
	floor_mat.set_shader_parameter("edge",at(0,TILED).y-0.02)
	floor_mat.set_shader_parameter("roofed",at(0,METAL).y)
	floor_mat.set_shader_parameter("tile",0.45*M)
	coats.append(floor_mat)
	floor_mat.set_shader_parameter("marble",load("res://texturas/marmore.png"))
	floor_mat.set_shader_parameter("cement",load("res://texturas/cimento.png"))
	for d in [[-THICK,TILED-0.14,FLOOR],[TILED-0.14,TILED,CURB],[TILED,DEEP+0.1,CONCRETE]]:
		var a = at(-THICK,d[1])
		var b = at(WIDE+THICK,d[0])
		var slab = MeshInstance3D.new()
		slab.mesh = BoxMesh.new()
		slab.mesh.size = Vector3(b.x-a.x,d[2]+0.1,b.y-a.y)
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
# O acabamento de cada peça vai no alfa da cor dela.
const RAW = 1.0
const STUCCO = 0.9
const TILE = 0.8
const TIMBER = 0.7
const TIN = 0.6
const GLASS = 0.5
var coats: Array = []

const COAT = """
uniform sampler2D marble: repeat_enable, filter_linear_mipmap;
uniform sampler2D cement: repeat_enable, filter_linear_mipmap;
uniform float day = 1.0;
uniform float night = 0.0;
varying vec3 wp;
varying vec3 wn;
void vertex(){ wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX)*NORMAL); }
bool is(float a, float b){ return abs(a-b)<0.04; }
vec3 coat(vec4 paint, float sway, bool front, out vec3 glow){
	vec3 c = paint.rgb;
	glow = vec3(0.0);
	// De volta para os metros da planta: x da esquerda para a direita, z da casa para o portão.
	vec3 p = vec3(wp.x/UNIT+WIDE*0.5,(wp.y-FLOOR)/UNIT,DEEP*0.5-wp.z/UNIT);
	vec2 q = abs(wn.x)>0.6 ? p.zy : abs(wn.y)>0.6 ? p.xz : p.xy;
	float covered = smoothstep(6.8,5.4,p.z);
	vec3 fine = texture(cement,q*0.55).rgb;
	vec3 large = texture(cement,q*0.17+0.31).rgb;
	vec3 stone = texture(marble,q*0.93).rgb;
	float spots = texture(cement,vec2(q.x*0.80+q.y*0.42+sway*0.012,q.y*0.86-q.x*0.40+0.13+sway*0.006)).r;
	float clump = texture(cement,q*0.23+0.55).r;
	vec3 grain = texture(cement,p.z<0.2 ? vec2(p.x*2.6,p.y*0.14) : vec2((p.x+p.y)*0.7,p.z*0.45)).rgb;
	if (is(paint.a,0.9)){
		// Reboco: nuvens bem leves, grão de desempenadeira e a sujeira que sobe do chão.
		c *= (0.955+0.07*large.r)*(0.970+0.06*fine.b);
		c *= mix(vec3(0.86,0.78,0.71),vec3(1.0),smoothstep(-0.05,0.45+0.25*large.r,p.y));
		// Penumbra encostada no telhado, que é o que faz ele pesar em cima da parede.
		float top = p.z<4.10 ? mix(3.60,2.78,p.z/4.10) : p.z<6.30 ? mix(2.62,2.28,(p.z-3.90)/2.40) : 99.0;
		c *= mix(vec3(0.82,0.75,0.73),vec3(1.0),smoothstep(-0.05,0.55,top-p.y));
		float within = step(-0.02,p.x)*step(p.x,WIDE+0.02)*step(-0.02,p.z);
		// O rodapé de cerâmica, só na parte coberta de barro.
		float skirt = within*step(p.z,TILED)*step(p.y,0.14)*step(abs(wn.y),0.5);
		vec3 base = mix(vec3(0.500,0.445,0.415),vec3(0.640,0.580,0.540),stone.r);
		base = mix(base,vec3(0.76,0.66,0.58),max(step(0.128,p.y),step(0.978,fract(q.x/0.45))));
		c = mix(c,base,skirt);
		// A claridade que o piso devolve para a parede, embaixo dos telhados.
		c *= 1.0+vec3(0.22,0.25,0.29)*within*covered*day;
		// Sol filtrado pelas folhas, na parede da esquerda.
		float leafy = within*step(p.x,0.10)*step(0.5,abs(wn.x))*smoothstep(3.7,4.7,p.z)*smoothstep(8.6,7.0,p.z)*smoothstep(0.45,0.80,p.y)*smoothstep(1.95,1.55,p.y);
		c += vec3(0.30,0.24,0.15)*leafy*smoothstep(0.50,0.66,spots)*smoothstep(0.34,0.52,clump)*day*day;
	} else if (is(paint.a,0.8)){
		c *= (0.86+0.20*large.r)*(0.93+0.14*fine.b);
		// Por baixo, a telha recebe a luz que volta do piso: laranja acesa, e não marrom.
		if (!front) c = mix(c,c*vec3(1.72,1.36,1.15)+vec3(0.10,0.03,0.01),day);
	} else if (is(paint.a,0.7)){
		c *= (0.90+0.14*grain.r)*(0.94+0.12*grain.b)*(1.0+0.22*day);
	} else if (is(paint.a,0.6)){
		c *= (0.92+0.14*large.r)*(front ? 1.0 : 1.0+0.12*day);
		c = mix(c,c*vec3(0.92,0.80,0.70),smoothstep(0.62,0.90,fine.r)*0.45);
	} else if (is(paint.a,0.5)){
		c *= 0.85+0.30*smoothstep(0.35,0.65,fract(q.x*0.7+q.y*0.9));
		glow = vec3(1.00,0.66,0.30)*night*0.85;
	} else {
		c *= 1.0+0.20*covered*day;
	}
	return c;
}
"""

# opens: some quando tapa a criatura. O que não some é opaco, e faz a própria sombra.
func cut(keep: float, opens: bool = true) -> ShaderMaterial:
	var mat = ShaderMaterial.new()
	var shared = cutter if opens else keeper
	if shared==null:
		shared = Shader.new()
		var text = COAT.replace("UNIT",str(M)).replace("WIDE",str(WIDE)).replace("DEEP",str(DEEP)).replace("TILED",str(TILED)).replace("FLOOR",str(FLOOR))
		shared.code = "shader_type spatial;\n"+("render_mode blend_mix, depth_draw_always, cull_disabled, specular_disabled;\nuniform float open = 0.0;\nuniform float keep = 0.0;\n" if opens else "render_mode specular_disabled;\n")+text+"void fragment(){"+("""
	// Colado na lente, também some: a câmera pode passar por dentro de uma viga.
	float near = 1.0-smoothstep(0.9,2.0,length(wp-CAMERA_POSITION_WORLD));
	float seen = 1.0-max(open,near)*smoothstep(keep,keep+0.04,wp.y);
	if (seen<0.03) discard;
	// O avesso de uma parede cortada vira a tampa do corte: parece maciça, e não oca.
	if (!FRONT_FACING && open>0.0) NORMAL = normalize((VIEW_MATRIX*vec4(0.0,1.0,0.0,0.0)).xyz);
	ALPHA = seen;
""" if opens else "")+"""
	vec3 glow;
	ALBEDO = coat(COLOR,sin(TIME*0.5)+0.5*sin(TIME*0.83+1.0),FRONT_FACING,glow);
	EMISSION = glow;
	ROUGHNESS = 1.0;
}
"""
		if opens:
			cutter = shared
		else:
			keeper = shared
	mat.shader = shared
	mat.set_shader_parameter("marble",load("res://texturas/marmore.png"))
	mat.set_shader_parameter("cement",load("res://texturas/cimento.png"))
	if opens:
		mat.set_shader_parameter("keep",keep)
	coats.append(mat)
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

# Várias peças numa malha só: [malha, onde, cor]; sem cor, vale a da malha. screen: os cantos do
# que ela tapa; sem ele, a peça nunca some.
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
		if d[2]==null:
			tint = a[Mesh.ARRAY_COLOR]
		else:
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
	if not screen.is_empty():
		shade_for(node)
		covers.append({"node":node,"screen":screen,"open":0.0})
	return node

# Uma peça de seção retangular com a quina quebrada: madeira, ferro e pilar nunca têm fio de faca.
func beam(size: Vector3) -> ArrayMesh:
	var h = size*0.5
	var c = minf(h.x,h.y)*0.42
	var edge = [Vector2(h.x,h.y-c),Vector2(h.x-c,h.y),Vector2(c-h.x,h.y),Vector2(-h.x,h.y-c),Vector2(-h.x,c-h.y),Vector2(c-h.x,-h.y),Vector2(h.x-c,-h.y),Vector2(h.x,c-h.y)]
	var out = [Vector3.RIGHT,Vector3.UP,Vector3.UP,Vector3.LEFT,Vector3.LEFT,Vector3.DOWN,Vector3.DOWN,Vector3.RIGHT]
	var verts = PackedVector3Array()
	var norms = PackedVector3Array()
	var index = PackedInt32Array()
	for z in [-h.z,h.z]:
		for i in range(8):
			verts.append(Vector3(edge[i].x,edge[i].y,z))
			norms.append(out[i])
	for i in range(8):
		var j = (i+1)%8
		index.append_array([i,8+i,j,j,8+i,8+j])
	for z in [-1.0,1.0]:
		var first = verts.size()
		for i in range(8):
			verts.append(Vector3(edge[i].x,edge[i].y,z*h.z))
			norms.append(Vector3(0,0,z))
		for i in range(1,7):
			index.append_array([first,first+i,first+i+1] if z<0.0 else [first,first+i+1,first+i])
	var arrays = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

# Uma barra entre dois pontos.
func bar(a: Vector3, b: Vector3, thick: Vector2, col: Color) -> Array:
	var way = (b-a).normalized()
	var side = Vector3.UP.cross(way).normalized() if absf(way.y)<0.95 else Vector3.RIGHT
	return [beam(Vector3(thick.x,thick.y,a.distance_to(b))),Transform3D(Basis(side,way.cross(side),way),(a+b)*0.5),col]

# Um bloco em pé, em metros da planta: centro do pé, tamanho.
func block(x: float, y: float, z: float, size: Vector3, col: Color) -> Array:
	return [beam(Vector3(size.x,size.z,size.y)*M),Transform3D(Basis(Vector3.RIGHT,Vector3.FORWARD,Vector3.UP),spot(x,y+size.y*0.5,z)),col]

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

const WHITE = Color(0.960,0.930,0.880,STUCCO)
const CREAM = Color(0.930,0.910,0.870,RAW)
const WOOD = Color(0.470,0.270,0.180,TIMBER)
const TINNED = Color(0.660,0.700,0.740,TIN)
const IRON = Color(0.330,0.205,0.165,RAW)

func build_walls() -> void:
	var here = Transform3D.IDENTITY
	var off = THICK*0.5
	var left = [[panel(Vector2(-off,0),Vector2(-off,EAVE),clay_at(0),clay_at(EAVE),THICK),here,WHITE],
		[panel(Vector2(-off,EAVE),Vector2(-off,TALL_WALL),sheet_at(EAVE),sheet_at(TALL_WALL),THICK),here,WHITE],
		[panel(Vector2(-off,TALL_WALL),Vector2(-off,DEEP),WALL,WALL,THICK),here,WHITE]]
	var right = [[panel(Vector2(WIDE+off,0),Vector2(WIDE+off,DEEP),WALL,WALL,THICK),here,WHITE]]
	# A telha em cima dos muros baixos.
	left.append([ridge(-off,TALL_WALL,DEEP-0.10),here,null])
	right.append([ridge(WIDE+off,0.0,DEEP-0.10),here,null])
	# Os pilares encostados nos muros, que seguram os telhados: os brancos finos, do metal;
	# e, do lado direito, onde o muro é baixo, dois mais grossos, do barro.
	for d in [[left,0.05,METAL-0.10,0.09,sheet_at(METAL)-0.12,CREAM],[right,WIDE-0.05,METAL-0.10,0.09,sheet_at(METAL)-0.12,CREAM],
		[right,WIDE+0.08,0.12,0.16,clay_at(0.12)-0.30,WHITE],[right,WIDE+0.08,TILED-0.04,0.16,clay_at(TILED)-0.30,WHITE]]:
		d[0].append(block(d[1],0.0,d[2],Vector3(d[3],d[4],d[3]),d[5]))
	# O vaso pendurado e o hibisco por cima do muro são do muro: somem e voltam com ele.
	for d in [["pothos",spot(0.0,1.98,3.05)],["hibiscus",spot(0.0,WALL+0.06,7.2)]]:
		left.append([load("res://models/"+d[0]+".res"),Transform3D(Basis.from_scale(Vector3.ONE*M),d[1]),null])
	weld(left,cut(FLOOR+0.16*M),[spot(-off,0,-0.2),spot(-off,3.2,-0.2),spot(-off,2.2,DEEP),spot(-off,0,DEEP)])
	weld(right,cut(FLOOR+0.16*M),[spot(WIDE+off,0,-0.2),spot(WIDE+off,2.0,-0.2),spot(WIDE+off,2.0,DEEP),spot(WIDE+off,0,DEEP)])
	# A parede da casa. Sem foto: porta e janela são só para dar a escala.
	var house = [[panel(Vector2(-THICK,-off),Vector2(WIDE+THICK,-off),clay_at(0),clay_at(0),THICK,FLOOR-0.02),here,WHITE]]
	var door = Color(0.520,0.310,0.200,TIMBER)
	house.append(block(3.9,0.0,0.02,Vector3(0.90,2.10,0.05),door))
	for d in [[3.9,1.18,0.62,0.72],[3.9,0.20,0.62,0.80]]:
		house.append(block(d[0],d[1],0.045,Vector3(d[2],d[3],0.04),door.lightened(0.10)))
	house.append(block(4.24,1.00,0.075,Vector3(0.05,0.14,0.05),Color("#d8b36a")))
	for x in [3.41,4.39]:
		house.append(block(x,0.0,0.03,Vector3(0.09,2.18,0.09),CREAM))
	house.append(block(3.9,2.10,0.03,Vector3(1.07,0.09,0.09),CREAM))
	house.append(block(1.9,1.10,0.02,Vector3(1.40,1.00,0.03),Color(0.420,0.560,0.640,GLASS)))
	for d in [[1.21,1.10,0.08,1.00],[2.59,1.10,0.08,1.00],[1.9,1.10,0.06,1.00],[1.9,2.06,1.46,0.08],[1.9,1.56,1.40,0.045]]:
		house.append(block(d[0],d[1],0.04,Vector3(d[2],d[3],0.07),CREAM))
	house.append(block(1.9,1.02,0.06,Vector3(1.62,0.08,0.15),CREAM))
	weld(house,cut(0.0),[spot(-0.3,0,-off),spot(WIDE+0.3,0,-off),spot(WIDE+0.3,3.8,-off),spot(-0.3,3.8,-off)])

# Telhas de verdade, numa malha só. lane: o perfil de uma telha, da esquerda para a direita
# (onde, altura, sombra). Cada fiada sobe um pouco e cai sobre a de baixo, com a beirada escura.
func tiled(from: Vector2, to: Vector2, count: Vector2i, lane: Array, lift: float, base: Callable, tones: Array, kind: float) -> ArrayMesh:
	var verts = PackedVector3Array()
	var cols = PackedColorArray()
	var index = PackedInt32Array()
	var lines = []
	for row in range(count.y):
		for d in [[0.0,0.0,0.50],[0.10,0.12,0.80],[0.55,0.60,1.0],[0.93,1.0,1.10]]:
			lines.append([row,(row+d[0])/count.y,d[1]*lift,d[2]])
	lines.append([count.y-1,1.0,lift*0.75,0.75])
	lines.append([count.y-1,1.0,lift*0.75-0.028,0.45])
	var across = count.x*lane.size()+1
	for line in lines:
		for i in range(across):
			var column = mini(i/lane.size(),count.x-1)
			var d = lane[i%lane.size()]
			var q = Vector2(lerpf(from.x,to.x,(i/lane.size()+d[0])/count.x),lerpf(from.y,to.y,line[1]))
			verts.append(spot(q.x,base.call(q.y)+d[1]+line[2],q.y))
			# Nenhuma telha sai do forno igual à outra.
			var luck = fposmod(sin(column*12.9898+line[0]*78.233)*43758.5453,1.0)
			var c: Color = tones[0].lerp(tones[1],minf(luck*2.0,1.0)).lerp(tones[2],maxf(luck*2.0-1.0,0.0))*(d[2]*line[3])
			cols.append(Color(minf(c.r,1.0),minf(c.g,1.0),minf(c.b,1.0),kind))
	for k in range(lines.size()-1):
		for i in range(across-1):
			var a = k*across+i
			index.append_array([a,a+across,a+1,a+1,a+across,a+across+1])
	var tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(verts.size()):
		tool.set_color(cols[i])
		tool.add_vertex(verts[i])
	for i in index:
		tool.add_index(i)
	tool.generate_normals()
	return tool.commit()

const CLAY_TONES = [Color("#b85a30"),Color("#cf6d3a"),Color("#e08a50")]
# Capa e canal: a telha de cima, curva, e o vão escuro entre duas.
const CLAY_LANE = [[0.0,-0.034,0.55],[0.12,-0.024,0.60],[0.20,0.006,0.74],[0.28,0.038,0.90],[0.38,0.060,1.04],[0.50,0.068,1.10],[0.62,0.060,1.04],[0.72,0.038,0.90],[0.80,0.006,0.74],[0.88,-0.024,0.60]]

func clay_mesh() -> ArrayMesh:
	return tiled(Vector2(-0.22,-0.25),Vector2(WIDE+0.22,EAVE+0.05),Vector2i(26,10),CLAY_LANE,0.055,func(z): return clay_at(z)+0.045,CLAY_TONES,TILE)

func sheet_mesh() -> ArrayMesh:
	var lane = []
	for i in range(6):
		lane.append([i/6.0,0.024*cos(i*TAU/6.0),0.93+0.09*cos(i*TAU/6.0)])
	return tiled(Vector2(-0.02,TILED-0.02),Vector2(WIDE+0.02,METAL),Vector2i(46,2),lane,0.008,sheet_at,[TINNED,TINNED.lightened(0.05),TINNED.darkened(0.04)],TIN)

# As telhas que cobrem o muro baixo: uma fila só, de lado a lado dele.
func ridge(x: float, near: float, far: float) -> ArrayMesh:
	var lane = []
	for i in range(8):
		var a = PI*i/7.0
		lane.append([(0.5-0.5*cos(a))*0.98,0.085*sin(a)-0.015,0.72+0.40*sin(a)])
	return tiled(Vector2(x-0.155,near),Vector2(x+0.155,far),Vector2i(1,roundi((far-near)/0.40)),lane,0.020,func(_z): return WALL,CLAY_TONES,TILE)

func build_roofs() -> void:
	# Telhado de barro: desce da casa até o beiral, com caibros e ripas à mostra por baixo.
	var clay = [[clay_mesh(),Transform3D.IDENTITY,null]]
	var lift = -0.13
	for i in range(8):
		var x = 0.05+i*(WIDE-0.10)/7.0
		clay.append(bar(spot(x,clay_at(-0.1)+lift,-0.1),spot(x,clay_at(EAVE)+lift,EAVE),Vector2(0.09,0.14)*M,WOOD))
	for i in range(9):
		var z = 0.2+i*0.46
		clay.append(bar(spot(-0.1,clay_at(z)-0.045,z),spot(WIDE+0.1,clay_at(z)-0.045,z),Vector2(0.06,0.04)*M,WOOD.lightened(0.10)))
	# A viga do beiral, que descansa no muro esquerdo e na coluna.
	clay.append(bar(spot(-0.1,clay_at(TILED)-0.27,TILED-0.04),spot(WIDE+0.1,clay_at(TILED)-0.27,TILED-0.04),Vector2(0.13,0.17)*M,WOOD))
	flat_shade(clay_at,-0.20,EAVE+0.03,weld(clay,cut(0.0),[spot(-0.4,clay_at(-0.3)-0.2,-0.3),spot(WIDE+0.4,clay_at(-0.3)-0.2,-0.3),spot(WIDE+0.4,clay_at(EAVE+0.2)-0.4,EAVE+0.2),spot(-0.4,clay_at(EAVE+0.2)-0.4,EAVE+0.2)]))
	# Puxadinho: de muro a muro, e para antes dos carros.
	var metal = [[sheet_mesh(),Transform3D.IDENTITY,null]]
	for z in [TILED+0.15,(TILED+METAL)*0.5,METAL-0.10]:
		metal.append(bar(spot(-0.05,sheet_at(z)-0.085,z),spot(WIDE+0.05,sheet_at(z)-0.085,z),Vector2(0.06,0.10)*M,CREAM))
	for x in [0.05,WIDE-0.05]:
		metal.append(bar(spot(x,sheet_at(TILED)-0.15,TILED),spot(x,sheet_at(METAL)-0.15,METAL),Vector2(0.06,0.09)*M,CREAM))
	flat_shade(sheet_at,TILED,METAL,weld(metal,cut(0.0),[spot(-0.2,sheet_at(TILED)-0.1,TILED-0.2),spot(WIDE+0.2,sheet_at(TILED)-0.1,TILED-0.2),spot(WIDE+0.2,sheet_at(METAL)-0.1,METAL+0.3),spot(-0.2,sheet_at(METAL)-0.1,METAL+0.3)]))

# A sombra do telhado sai de uma chapa lisa: a da telha ondulada chegava serrilhada nos carros.
func flat_shade(roof: Callable, near: float, far: float, node: MeshInstance3D) -> void:
	var d = bar(spot(WIDE*0.5,roof.call(near),near),spot(WIDE*0.5,roof.call(far),far),Vector2((WIDE+0.4)*M,0.04),Color.WHITE)
	node.get_child(0).mesh = d[0]
	node.get_child(0).transform = d[1]

# Um pilar com base e remate. A coluna solta e os do portão são finos: ficam sempre à vista.
func pillar(q: Vector2, wide: float, tall: float) -> Array:
	return [block(q.x,0.0,q.y,Vector3(wide,tall,wide),WHITE),block(q.x,-0.08,q.y,Vector3(wide*1.22,0.17,wide*1.22),WHITE.darkened(0.06)),
		block(q.x,tall-0.13,q.y,Vector3(wide*1.20,0.07,wide*1.20),WHITE),block(q.x,tall-0.07,q.y,Vector3(wide*1.38,0.09,wide*1.38),WHITE)]

# Duas folhas de ferro: moldura, grade e uma travessa em diagonal em cada uma, da dobradiça
# de baixo ao meio do portão.
func build_gate() -> void:
	var parts = []
	var low = 0.08
	var middle = 0.66
	var high = GATE-0.04
	for leaf in [[0.05,WIDE*0.5-0.025],[WIDE-0.05,WIDE*0.5+0.025]]:
		for x in leaf:
			parts.append(bar(spot(x,0.03,DEEP),spot(x,GATE,DEEP),Vector2(0.065,0.065)*M,IRON))
		for y in [low,middle,high]:
			parts.append(bar(spot(leaf[0],y,DEEP),spot(leaf[1],y,DEEP),Vector2(0.055,0.055)*M,IRON))
		var bars = 21
		for i in range(1,bars):
			var x = lerpf(leaf[0],leaf[1],float(i)/bars)
			parts.append(bar(spot(x,low,DEEP),spot(x,high,DEEP),Vector2(0.026,0.026)*M,IRON.lightened(0.06)))
		parts.append(bar(spot(leaf[0],low+0.02,DEEP-0.03),spot(leaf[1],middle-0.02,DEEP-0.03),Vector2(0.030,0.045)*M,IRON.lightened(0.03)))
		parts.append(bar(spot(leaf[0],middle+0.02,DEEP-0.03),spot(leaf[1],high-0.02,DEEP-0.03),Vector2(0.030,0.045)*M,IRON.lightened(0.03)))
		for y in [0.30,1.70]:
			parts.append(block(leaf[0],y,DEEP-0.045,Vector3(0.10,0.12,0.05),IRON.darkened(0.15)))
	# O ferrolho, no encontro das folhas.
	parts.append(block(WIDE*0.5,0.94,DEEP-0.05,Vector3(0.20,0.11,0.05),IRON.darkened(0.15)))
	parts.append(bar(spot(WIDE*0.5-0.20,1.0,DEEP-0.09),spot(WIDE*0.5+0.20,1.0,DEEP-0.09),Vector2(0.026,0.026)*M,Color("#a9a7a5")))
	weld(parts,cut(0.0),[spot(0,0,DEEP),spot(WIDE,0,DEEP),spot(WIDE,GATE+0.2,DEEP),spot(0,GATE+0.2,DEEP)])
	var posts = []
	for x in [-THICK*0.5,WIDE+THICK*0.5]:
		posts.append_array(pillar(Vector2(x,DEEP),0.26,GATE+0.12))
	weld(posts,cut(0.0,false),[])

# ---------------------------------------------------------------- objetos

func build_things() -> void:
	for t in THINGS:
		var p = at(t.x,t.z)
		var root = model.pivot(self,Vector3(p.x,height(p),p.y))
		root.rotation.y = deg_to_rad(t.turn)
		root.set_meta("kind",t.kind)
		call("shape_"+t.kind,root,t)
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

# Esculpido em sculpt/quintal.py, em metros, dentro da caixa de THINGS. O alfa da cor é o
# brilho: tecido quase nada, lataria bastante, vidro todo. O reflexo é o céu do jogo, sem
# captura de ambiente, que o celular não aguenta.
var gloss := ShaderMaterial.new()

func sculpted(root: Node3D, mesh: String, mat: Material = gloss) -> void:
	if gloss.shader==null:
		gloss.shader = Shader.new()
		gloss.shader.code = """
shader_type spatial;
render_mode specular_disabled;
uniform vec3 low;
uniform vec3 high;
uniform float roofed = 0.0;
uniform float day = 1.0;
void fragment(){
	float g = COLOR.a;
	float at = (INV_VIEW_MATRIX*vec4(VERTEX,1.0)).z;
	vec3 paint = COLOR.rgb*(1.0+0.32*smoothstep(roofed-0.9,roofed+0.7,at)*day);
	vec3 r = (INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),0.0)).xyz;
	float edge = pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),3.0);
	vec3 sky = mix(low,high,smoothstep(0.15,0.95,r.y));
	// Nuvens largas passando no reflexo: é o que faz o vidro parecer vidro.
	sky = mix(sky,vec3(dot(low,vec3(0.4)))+low*0.3,0.55*smoothstep(0.35,0.85,0.5+0.5*sin(r.x*4.5+r.y*8.0+1.0)));
	float seen = (0.30*g*g*g+0.50*edge*g*g)*smoothstep(-0.12,0.28,r.y);
	ALBEDO = paint*(1.0-seen);
	EMISSION = sky*seen;
	ROUGHNESS = 1.0;
}
"""
		gloss.set_shader_parameter("roofed",at(0,METAL).y)
		coats.append(gloss)
	var item = MeshInstance3D.new()
	item.mesh = load("res://models/"+mesh+".res")
	item.material_override = mat
	item.scale = Vector3.ONE*M
	root.add_child(item)

func shape_sofa(root: Node3D, _t: Dictionary) -> void:
	sculpted(root,"sofa")

func shape_armchair(root: Node3D, _t: Dictionary) -> void:
	sculpted(root,"armchair")

func shape_bike(root: Node3D, _t: Dictionary) -> void:
	root.rotation.z = 0.12
	sculpted(root,"bike")

func shape_bucket(root: Node3D, _t: Dictionary) -> void:
	sculpted(root,"bucket")

func shape_water(root: Node3D, _t: Dictionary) -> void:
	sculpted(root,"bowl")

func shape_hose(root: Node3D, _t: Dictionary) -> void:
	sculpted(root,"hose")

func shape_car(root: Node3D, t: Dictionary) -> void:
	sculpted(root,"car_white" if t.get("open",false) else "car")

func shape_table(root: Node3D, _t: Dictionary) -> void:
	sculpted(root,"table")
	# A toalha tem estampa. Aberta na mesa, ela é um plano; o que cai dos lados continua o desenho.
	var mat = ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """
shader_type spatial;
render_mode specular_disabled;
uniform sampler2D print: repeat_enable, filter_linear_mipmap;
uniform float day = 1.0;
varying vec3 at;
void vertex(){ at = VERTEX; }
void fragment(){
	vec2 out_by = max(abs(at.xz)-vec2(0.53,0.267),0.0)*sign(at.xz);
	vec2 way = out_by/max(length(out_by),0.0001);
	vec3 k = texture(print,(at.xz+way*max(0.738-at.y,0.0))/0.62).rgb;
	vec3 c = mix(vec3(0.735,0.735,0.790),vec3(0.130,0.610,0.780),k.r);
	c = mix(c,vec3(0.170,0.205,0.290),k.g*0.9);
	ALBEDO = c*COLOR.rgb*(0.96+0.08*k.b)*(1.0+0.32*day);
	ROUGHNESS = 1.0;
}
"""
	mat.set_shader_parameter("print",load("res://texturas/toalha.png"))
	coats.append(mat)
	sculpted(root,"cloth",mat)

func shape_column(_root: Node3D, t: Dictionary) -> void:
	weld(pillar(Vector2(t.x,t.z),t.size.x,clay_at(t.z)-0.34),cut(0.0,false),[])

# ---------------------------------------------------------------- em volta

func build_outside() -> void:
	for d in [[-0.62,9.6,1.2],[-0.72,2.4,0.80],[WIDE+0.62,8.2,1.15],[WIDE+0.60,1.0,0.95]]:
		tree(at(d[0],d[1]),2.35,Color("#8a6242"),Color("#78a844"),d[2])

func build_effects() -> void:
	build_horizon()
	build_notice()
	grass = meadow()
	build_marker()
	# A chuva cai onde não há telhado: do metal até a rua. Sobre os telhados, some ao chegar na telha.
	rain_drops = shower(METAL,DEEP+1.2,5.0,0.76,230)
	roof_rain = shower(-0.6,METAL,7.4,0.40,120)

var roof_rain: CPUParticles3D

func shower(near: float, far: float, tall: float, life: float, amount: int) -> CPUParticles3D:
	var fall = falling()
	fall.amount = amount
	fall.lifetime = life
	fall.emission_box_extents = Vector3((WIDE*0.5+1.0)*M,0.3,(far-near)*0.5*M)
	fall.spread = 0.0
	add_child(fall)
	fall.position = Vector3(0,tall,at(0,(near+far)*0.5).y)
	return fall

func update_sky(delta: float) -> void:
	var stay = rain_drops.position
	super.update_sky(delta)
	# O resto do jogo faz a chuva seguir a criatura; aqui ela é do lugar.
	rain_drops.position = stay
	roof_rain.emitting = rain_drops.emitting
