extends "res://scripts/pet_model.gd"
# A Pandora, uma cachorra de verdade. Tudo o que é só dela mora aqui; o núcleo não a conhece.
# O pet_model.gd decide o que ela faz (dorme, senta, olha, pisca); aqui se decide como um
# cachorro faz isso. O corpo é uma peça só: a cada quadro os ossos copiam os pivôs.
# 55 cm na cernelha (estimativa), na régua do quintal.
const SCALE = 0.77
# O jeito dela, lido pela mente (companion.gd). Passo em unidades do jogo por segundo.
# Os pesos dizem só o que a família contou: circula, observa e descansa. Nenhum gosto vem
# pronto: sofá, portão e mangueira ela descobre.
const WAYS = {"speed":0.95,"amble":0.62,"trot":1.85,"rest":1.0,"scale":1.0,"body":0.40,"front":0.64,"back":0.60,
	"temper":{"tour":1.5,"explore":1.7,"watch":1.6,"home":1.3,"seek":1.0,"wander":0.9,"quirk":0.6},
	"quirks":[["stretch",2.4,"se espreguiçou."],["shake",1.1,"se sacudiu."],["look",2.4,"escutou alguma coisa."]]}
# O que o resto do jogo precisa saber dela (domestic.gd). Nasce neutra: ninguém disse como ela é
# por dentro, então os quatro traços começam no meio e a vida decide.
const WHO = {"name":"Pandora","sex":"f","title":"Quintal de Casa","book":"Livrinho do quintal",
	"born":{"curious":0.5,"brave":0.5,"social":0.5,"playful":0.5},
	"names":["Pandora","Mel","Nina","Lua","Amora","Cacau","Pipoca","Belinha","Maya","Jade"],
	"coat":"Branca, com creme na cabeça e nas pernas","eyes":"Um azul e um castanho",
	"snack":["Petisco","treat","o petisco"],"back":Color("#e6ddcf"),"view":[0.03,3.5],
	"wishes":{"watch":"observar o que acontece em volta","home":"descansar num canto","play":"buscar a bola","explore":"cheirar as coisas","tour":"dar voltas pelo quintal","quirk":"se espreguiçar e se sacudir"}}
# Direito castanho, esquerdo azul-claro. O lado é o dela: o esquerdo fica em x positivo.
const EYES = {-1:[Color("#c58a48"),Color("#7d5028")],1:[Color("#bfe6f9"),Color("#559bd2")]}
const LINE = Color("#4a2f2c")
const EYE = Vector3(0.112,0.096,-0.001)
# alto, baixo, inclinação, curva, traço, tamanho da íris, pupila
const LOOK = [0.90,0.80,0.10,2.1,0.16,0.94,Vector2(0.42,0.47)]
# Quem segura cada osso. O que não está aqui pende do corpo.
const UP = {"hips":"chest","neck":"chest","armL":"chest","armR":"chest","thighL":"hips","thighR":"hips","tail0":"hips","head":"neck","earL":"head","earR":"head","toeL":"handL","toeR":"handR","padL":"footL","padR":"footR","tail1":"tail0","tail2":"tail1","tail3":"tail2","tail4":"tail3",
	"foreL":"armL","handL":"foreL","foreR":"armR","handR":"foreR","shinL":"thighL","footL":"shinL","shinR":"thighR","footR":"shinR"}
var joint: Dictionary = {}
var bones: Skeleton3D
# Quanto a cauda sobe: -1 caída, 0 esticada, 1 curvada para cima.
var tail_up: float = 1.0
var tail_now: float = 99.0
var wag: float = 0.0
var glee: float = 0.0          # contentamento, com começo e fim macios
var paws_busy: float = 0.0     # cavando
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
	# Primeiro quem segura, depois quem pende.
	var order: Array = range(names.size())
	order.sort_custom(func(a,b): return depth_of(names[a])<depth_of(names[b]))
	for i in order:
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
	at_rest.clear()
	for n in names:
		at_rest[n] = joint[n].position
	prepare_legs(body.mesh,names,spots)
	pose_bones()

func depth_of(n: String) -> int:
	return 0 if not UP.has(n) else 1+depth_of(UP[n])

func pose_bones() -> void:
	for i in range(bones.get_bone_count()):
		var n = bones.get_bone_name(i)
		var node: Node3D = joint[n]
		var at = node.transform
		var over = node.get_parent()
		while over!=creature:
			at = over.transform*at
			over = over.get_parent()
		# A costela abre e a barriga acompanha, sem empurrar pescoço nem pernas.
		if n=="chest":
			at = at.scaled_local(Vector3(1.0+0.030*breath,1.0+0.016*breath,1.0))
		elif n=="hips":
			at = at.scaled_local(Vector3(1.0+0.014*breath,1.0+0.008*breath,1.0))
		bones.set_bone_pose(i,at)

# ---------------------------------------------------------------- movimento
# Tudo sai de duas alturas, a da frente (`fore`) e a de trás (`rear`): 0 em pé, 1 no chão.
# Só atrás, ela senta; as duas, deita; só na frente, é o convite para brincar. As patas têm
# lugar no chão, e ombro, cotovelo, coxa, joelho e jarrete se dobram para alcançá-las.
var fore: float = 0.0
var rear: float = 0.0
var breath: float = 0.0
var wind: float = 0.0          # fôlego gasto: depois de andar, respira mais depressa
var lungs: float = 0.0
var drowse: float = 0.0        # 1: cabeça no chão, dormindo
var step: float = 0.0          # em que ponto do passo ela está, de 0 a 1
var stroll: float = 0.0        # 0 parada, 1 andando
var trot: float = 0.0
var rest_as: String = ""       # "sit" ou "lie": fica assim até mudar (vazio: em pé)
var last_spot := Vector3.INF
var last_way: float = INF
var speed_now: float = 0.0
var paw_speed: float = 0.0     # girar no lugar também custa passo
var twist: float = 0.0         # o giro do corpo, em radianos por segundo
var course := Vector3(0,0,1)   # para onde o corpo vai, visto dele
var went := Vector3.ZERO       # quanto andou e girou neste quadro
var swung: float = 0.0
var cadence: float = 1.0       # passos completos por segundo
var reach: float = 0.0         # quanto a pata pousa à frente do lugar de parada
var nose_goal: float = 0.0     # 1: focinho no chão, farejando
var nose_low: float = 0.0
var bend: float = 0.0
var held: Vector3              # giro da cabeça que o núcleo decidiu
var ear_goal := [Vector3.ZERO,Vector3.ZERO]
var ear_now := [Vector3.ZERO,Vector3.ZERO]
var ear_wait := [1.0,2.2]
var tilt_own: float = 0.0
var tilt_wait: float = 6.0
var at_rest: Dictionary = {}
var limbs: Array = []
var fate := RandomNumberGenerator.new()

func prepare_legs(mesh: Mesh, names: Array, spots: Array) -> void:
	var spot = func(n: String) -> Vector3: return spots[names.find(n)]
	limbs.clear()
	fate.seed = 7
	for one in [["armL","foreL","handL","front_paw",1.0,"toeL"],["armR","foreR","handR","front_paw",-1.0,"toeR"],["thighL","shinL","footL","back_paw",1.0,"padL"],["thighR","shinR","footR","back_paw",-1.0,"padR"]]:
		var a: Vector3 = spot.call(one[0])
		var b: Vector3 = spot.call(one[1])
		var c: Vector3 = spot.call(one[2])
		var paw: Vector3 = mesh.get_meta(one[3])*Vector3(one[4],1,1)
		var front = one[3]=="front_paw"
		# Antes de andar e trotar, cada pata tem a sua vez. Andar: trás e frente do mesmo lado, uma por vez.
		limbs.append({"up":one[0],"mid":one[1],"end":one[2],"front":front,"side":one[4],"toe":one[5],"root":a,"paw":paw,"heel":spot.call(one[5])-paw,"ankle":c-spot.call(one[5]),
			"shift":c.x-a.x,"off":Vector3.ZERO,"from":Vector3.ZERO,
			"l1":flat(b-a).length(),"l2":flat(c-b).length(),"r1":swing(b-a),"r2":swing(c-b),"bend":1.0 if front else -1.0,
			"walk":(0.25 if front else 0.0)+(0.0 if one[4]>0 else 0.5),"trot":(0.5 if front else 0.0)+(0.0 if one[4]>0 else 0.5)})

func flat(v: Vector3) -> Vector2:
	return Vector2(v.y,v.z)
# Para onde o osso aponta, visto de lado: girar o osso em x soma direto a este ângulo.
func swing(v: Vector3) -> float:
	return atan2(v.z,v.y)

func _process(delta: float) -> void:
	if is_instance_valid(creature):
		head.rotation = held
	super._process(delta)
	if not is_instance_valid(creature) or limbs.is_empty():
		return
	held = head.rotation
	choose_pose(delta)
	pace(delta)
	breathe(delta)
	stand()
	carry_head(delta)
	move_ears(delta)
	move_tail(delta)
	pose_bones()

# O que o núcleo pede (dormir, sentar, esticar) vira altura da frente e de trás.
func choose_pose(delta: float) -> void:
	var ask = rest_as
	if trick_left>0.35:
		ask = {"sit":"sit","beg":"sit","stars":"sit","stretch":"bow"}.get(trick,ask)
	if sleeping:
		ask = "lie"
	if gait>0.25:
		ask = ""
	var goal_rear = 1.0 if ask in ["sit","lie"] else 0.0
	var goal_fore = 1.0 if ask in ["lie","bow"] else 0.0
	# Deita sentando primeiro; levanta pela frente primeiro. É assim que cachorro faz.
	if ask=="lie" and rear<0.70:
		goal_fore = 0.0
	if ask=="" and fore>0.35 and rear>0.5:
		goal_rear = 1.0
	rear = move_toward(rear,goal_rear,delta*(1.25 if goal_rear>rear else 1.7))
	fore = move_toward(fore,goal_fore,delta*(1.05 if goal_fore>fore else 1.5))
	paws_busy = move_toward(paws_busy,1.0 if digging else 0.0,delta*4.0)
	var down = maxf(nose_goal,float(trick_left>0.35 and trick=="sniff"))*(1.0-maxf(rear,fore))
	nose_low = move_toward(nose_low,down*float(not sleeping),delta*1.9)
	drowse = move_toward(drowse,1.0 if sleeping and fore>0.9 else 0.0,delta*(0.55 if sleeping else 1.6))

# O passo acompanha o chão que passou de verdade: a pata não patina.
func pace(delta: float) -> void:
	var size = global_transform.basis.get_scale().x if is_inside_tree() else 1.0
	went = Vector3.ZERO
	swung = 0.0
	if last_spot!=Vector3.INF:
		went = ((global_position-last_spot)*Vector3(1,0,1)).rotated(Vector3.UP,-global_rotation.y)/maxf(size,0.01)
		swung = wrapf(global_rotation.y-last_way,-PI,PI)
	last_spot = global_position
	last_way = global_rotation.y
	if went.length()>0.6 or absf(swung)>0.8:
		went = Vector3.ZERO
		swung = 0.0
	var gone = Vector2(went.length(),swung*PIVOT).length()
	var tick = maxf(delta,0.001)
	speed_now = lerpf(speed_now,went.length()/tick,minf(delta*8.0,1.0))
	paw_speed = lerpf(paw_speed,gone/tick,minf(delta*8.0,1.0))
	twist = lerpf(twist,swung/tick,minf(delta*8.0,1.0))
	if gone>0.0005:
		course = course.lerp(went/gone,minf(delta*12.0,1.0))
		spin = lerpf(spin,swung/gone,minf(delta*12.0,1.0))
	# Parou com uma pata longe do lugar: dá mais um passinho e a recolhe, em vez de arrastar.
	var astray = 0.0
	for limb in limbs:
		astray = maxf(astray,limb.off.length())
		if stroll==0.0 or maxf(rear,fore)>0.0:
			limb.off *= maxf(0.0,1.0-delta*7.0)
			limb.from = limb.off
	if stroll==0.0 and gait>0.0:
		# Arranca pela pata de trás do lado para onde a garupa vai: nenhuma fica esperando demais.
		step = 0.14 if swung>=0.0 else 0.64
	stroll = move_toward(stroll,maxf(clampf(gait*1.3,0.0,1.0),0.8 if astray>0.03 and stroll>0.0 else 0.0)*(1.0-maxf(rear,fore)),delta*3.0)
	trot = lerpf(trot,smoothstep(1.75,2.5,speed_now),minf(delta*3.0,1.0))
	# Uma pata ficou para trás, na arrancada ou no giro: apressa o passo em vez de abrir a perna.
	var beat = maxf(paw_speed/stride(),0.95)
	reach = paw_speed/beat*lerpf(0.64,0.48,trot)*0.5
	cadence = beat*(1.0+0.7*smoothstep(0.06,0.20,astray-reach)*(1.0-trot))
	if stroll>0.0:
		step = fposmod(step+cadence*delta,1.0)
	wind = clampf(wind+delta*(0.05+0.10*trot if stroll>0.5 else -0.07),0.0,1.0)

func stride() -> float:
	# Girando, o passo é curto: a perna abre pouco para o lado.
	return lerpf(clampf(0.46+0.34*paw_speed,0.55,1.0),1.35,trot)*(1.0-0.35*clampf(absf(spin)*PIVOT,0.0,1.0))

# Distância média do meio do corpo às patas: quanto elas andam quando ele gira.
const PIVOT = 0.42
var spin: float = 0.0          # quanto do passo é giro, em radianos por unidade andada

# Um ponto do chão, visto do corpo, depois do que ele andou e girou neste quadro.
func left_behind(paw: Vector3, off: Vector3) -> Vector3:
	return ((paw+off-went).rotated(Vector3.UP,-swung)-paw).limit_length(0.50)

# Para onde a pata precisa ir para o corpo passar por cima dela. Em linha reta é igual para as
# quatro; no giro, as da frente vão para um lado e as de trás para o outro.
func under_paw(paw: Vector3, far: float) -> Vector3:
	return course*far+paw.rotated(Vector3.UP,spin*far)-paw

# Puxa o ar depressa, solta devagar e descansa um instante.
func breathe(delta: float) -> void:
	var beat = lerpf(lerpf(0.40,0.95,wind),0.21,drowse)
	lungs = fposmod(lungs+delta*beat,1.0)
	var fill = smoothstep(0.0,0.40,lungs)*(1.0-smoothstep(0.42,0.92,lungs))
	breath = fill*lerpf(lerpf(0.85,1.15,wind),1.45,drowse)

func soft(x: float) -> float:
	return x*x*(3.0-2.0*x)

func stand() -> void:
	var r = soft(rear)
	var f = soft(fore)
	# O núcleo inclina e abaixa o corpo inteiro; aqui quem faz isso são as juntas.
	var special = trick_left>0.0 and trick in ["roll","dance","shake","hop"]
	creature.scale = Vector3.ONE
	creature.rotation.x = 0.0
	if not (trick_left>0.0 and trick=="roll"):
		creature.rotation.z -= sin(phase)*0.05*gait
		creature.position.y = maxf(0.0,creature.position.y-absf(sin(phase))*0.05*gait+0.14*tuck)
	var chest: Node3D = joint.chest
	var hips: Node3D = joint.hips
	var turn = step*TAU
	var gone = stroll
	# Ombro e quadril: altura, e quanto o corpo recua ao sentar.
	var shoulder: Vector3 = limbs[0].root*Vector3(0,1,1)
	var hip: Vector3 = limbs[2].root*Vector3(0,1,1)
	var high = lerpf(shoulder.y,lerpf(0.42,lerpf(0.300,0.262,soft(drowse)),r),f)-0.02*r*(1.0-f)-0.17*soft(nose_low)
	var low = lerpf(hip.y,lerpf(0.245,0.250,f),r)
	high += gone*(0.012*cos(turn*2.0+0.6)-0.022)*lerpf(1.0,1.6,trot)+0.004*breath
	low += gone*(0.014*cos(turn*2.0-0.9)-0.014)*lerpf(1.0,1.5,trot)
	var back = lerpf(0.0,lerpf(-0.17,-0.07,f),r)-0.10*f*(1.0-r)
	# A lombar dobra: garupa por baixo ao sentar, e um balanço de leve ao andar.
	var tuck_under = -0.50*r*(1.0-0.70*f)-0.10*f*(1.0-r)
	hips.position = at_rest.hips
	# Na curva o corpo se dobra como um arco: a cabeça e a garupa vão para o lado de dentro.
	bend = clampf(twist,-2.6,2.6)*gone
	hips.rotation = Vector3(tuck_under+gone*0.018*sin(turn*2.0),gone*0.075*sin(turn)*(1.0-0.5*trot)-0.11*bend,gone*0.055*sin(turn+0.5)+0.16*drowse)
	chest.rotation = Vector3.ZERO
	var core: Vector3 = at_rest.chest
	var reach = flat(hips.position+Basis(Vector3.RIGHT,tuck_under)*(hip-core-at_rest.hips)-(shoulder-core))
	var pitch = -acos(clampf((low-high)/reach.length(),-1.0,1.0))-atan2(reach.y,reach.x)
	chest.rotation = Vector3(pitch,-gone*0.045*sin(turn+0.4)*(1.0-0.5*trot),-gone*0.035*sin(turn+1.6))
	chest.position = Vector3(gone*0.010*sin(turn+0.3),high,shoulder.z+back)-Basis(Vector3.RIGHT,pitch)*(shoulder-core)
	for limb in limbs:
		plant(limb,r,f,back)

# Uma pata: onde pisa, como o pulso (ou o jarrete) se dobra, e as juntas que a alcançam.
func plant(limb: Dictionary, r: float, f: float, back: float) -> void:
	var front: bool = limb.front
	var spot: Vector3 = limb.paw
	var fold = 0.0
	if front:
		# Sentada, a mão recua para baixo do ombro; deitada, o antebraço vai para a frente.
		spot.z += lerpf(back*1.05,back+0.330,f)
		spot.y += 0.05*sin(PI*clampf(r*1.6-0.3,0.0,1.0))*(1.0-f)*(1.0 if limb.side>0 else 0.55)
		spot.x *= lerpf(1.0,0.92,f)
		fold = -1.45*f
	else:
		# Sentada ou deitada, o pé inteiro encosta no chão e o joelho sobe para a frente.
		spot.z += r*lerpf(0.530,0.355,f)+0.125*stroll      # andando, pisa mais debaixo da barriga
		spot.y += 0.05*sin(PI*r)*(1.0 if limb.side>0 else 0.6)
		spot.x *= lerpf(1.0,1.25,r)
		fold = -1.47*r
	var tip = 0.0                             # os dedos ficam planos até a pata sair do chão
	if stroll>0.0:
		var t = fposmod(step+lerpf(limb.walk,limb.trot,trot),1.0)
		var down = lerpf(0.64,0.48,trot)      # parte do passo com a pata no chão
		if t<down:
			var u = t/down
			# Pisou, ficou: o corpo passa por cima e a pata não sai do ponto.
			limb.off = left_behind(spot,limb.off)
			limb.from = limb.off
			spot += limb.off
			# Chega com o pulso atrás dos dedos, passa por cima e sai com ele à frente.
			fold += stroll*((lerpf(-0.26,0.10,u) if front else 0.0)+0.30*smoothstep(0.62,1.0,u))
		else:
			var u = (t-down)/(1.0-down)
			var glide = u*u*(3.0-2.0*u)
			# Enquanto não descola do chão, continua no ponto; depois balança até onde o corpo vai
			# passar no meio do próximo apoio.
			limb.from = limb.from.lerp(left_behind(spot,limb.from),maxf(0.0,1.0-u*8.0))
			limb.off = limb.from.lerp(under_paw(spot,reach),glide)
			spot += limb.off
			spot.y += stroll*(lerpf(0.085,0.125,trot) if front else lerpf(0.065,0.105,trot))*sin(PI*pow(u,0.85))
			tip = stroll*(0.85*sin(PI*pow(u,0.75))*(1.0-0.4*u)-0.18*smoothstep(0.7,0.9,u)*(1.0-smoothstep(0.9,1.0,u)))
			fold += stroll*((1.05 if front else 0.62)*sin(PI*pow(u,0.75))+(0.40 if front else 0.30)*(1.0-smoothstep(0.0,0.35,u))-(0.26 if front else 0.0)*smoothstep(0.55,1.0,u))
	if trick_left>0.0 and trick=="beg" and front and limb.side>0:
		spot += Vector3(0,0.42+0.05*sin(elapsed*9.0),0.16)*soft(clampf(rear*1.5-0.5,0.0,1.0))
		fold += 0.7*rear
		tip = 0.9*rear
	if paws_busy>0.0 and front:
		var dig = sin(elapsed*22.0+(0.0 if limb.side>0 else PI))
		spot += Vector3(0,0.05+0.05*dig,0.10*dig)*paws_busy
	if twitch>0.0 and front==(limb.side>0):
		spot += Vector3(0,0.012,0.03)*sin(elapsed*19.0)*sin(twitch*PI)
	var upper: Node3D = joint[limb.up]
	var over: Node3D = upper.get_parent()
	var trunk = over.transform if over==joint.chest else joint.chest.transform*over.transform
	var ankle = spot+limb.heel+Basis(Vector3.RIGHT,fold)*limb.ankle
	var home: Vector3 = at_rest[limb.up]
	var goal = trunk.affine_inverse()*ankle-home
	var pitch = trunk.basis.get_euler().x
	upper.position = home
	upper.scale = Vector3.ONE
	var line = Vector2(goal.y,goal.z)
	# A pata da frente alcança mais longe porque a escápula desliza sobre as costelas.
	var extra = line.length()-(limb.l1+limb.l2-0.004)
	if front and extra>0.0:
		var slide = line.normalized()*minf(extra,0.10)
		upper.position += Vector3(0,slide.x,slide.y)
		line -= slide
	var far = clampf(Vector2(line.length(),goal.x-(limb.shift)).length(),absf(limb.l1-limb.l2)+0.01,limb.l1+limb.l2-0.0005)
	var open = acos(clampf((limb.l1*limb.l1+far*far-limb.l2*limb.l2)/(2.0*limb.l1*far),-1.0,1.0))
	var aim = atan2(line.y,line.x)+limb.bend*open
	var one = wrapf(aim-limb.r1,-PI,PI)
	var knee = Vector2(cos(aim),sin(aim))*limb.l1
	var toward = line.normalized()*far-knee
	var two = wrapf(atan2(toward.y,toward.x)-limb.r2,-PI,PI)
	upper.rotation = Vector3(one,0.0,asin(clampf((goal.x-limb.shift)/far,-0.8,0.8)))
	joint[limb.mid].rotation.x = wrapf(two-one,-PI,PI)
	joint[limb.end].rotation = Vector3(wrapf(fold-pitch-two,-PI,PI),0.0,-upper.rotation.z)
	joint[limb.toe].rotation.x = tip-fold

# Farejando: inclinação do pescoço e da cabeça, em relação ao horizonte.
const SNIFF = Vector2(1.44,0.66)

func carry_head(delta: float) -> void:
	# De vez em quando, ou quando algo chama, inclina a cabeça e encara.
	tilt_wait -= delta
	if tilt_wait<=0.0:
		tilt_wait = fate.randf_range(1.3,2.4) if tilt_own==0.0 else fate.randf_range(7.0,16.0)
		tilt_own = (0.34 if fate.randf()<0.5 else -0.34) if tilt_own==0.0 and not sleeping and stroll<0.2 else 0.0
	if stroll>0.3 or sleeping or nose_low>0.1:
		tilt_own = 0.0
	var aim = tilt_goal if tilt_goal!=0.0 else tilt_own
	tilt = lerpf(tilt,aim,minf(delta*5.0,1.0))
	var chest: Node3D = joint.chest
	var neck: Node3D = joint.neck
	var r = soft(rear)
	var f = soft(fore)
	var d = soft(drowse)
	var turn = step*TAU
	# O pescoço desfaz a inclinação do corpo: o olhar fica no horizonte.
	var bow = f*(1.0-r)
	var lower = chest.rotation.x*lerpf(lerpf(0.45,0.80,f),0.35,bow)-0.10*r*(1.0-f)
	var nod = stroll*(0.030*sin(turn*2.0+0.4)+0.12*(1.0-trot))
	# Farejando, o pescoço desce até o focinho chegar ao chão e varre de um lado para o outro.
	var s = soft(nose_low)
	var sweep = s*(0.16*sin(elapsed*1.7)+0.07*sin(elapsed*4.3))
	var whiff = s*0.020*sin(elapsed*17.0)
	neck.position = at_rest.neck+Vector3(0,-0.012,0.060)*s      # desliza para a frente, senão a pele faz um vinco
	neck.rotation = Vector3(lerpf(lerpf(-lower+nod+0.12*f,SNIFF.x-chest.rotation.x,s),1.30-chest.rotation.x,d),held.y*0.40*(1.0-d)*(1.0-s)+0.10*bend+sweep,tilt*0.25)
	head.position = at_rest.head
	var level_head = -(chest.rotation.x+neck.rotation.x)
	head.rotation = Vector3(lerpf(lerpf(held.x+level_head*0.92,level_head+SNIFF.y+whiff,s),level_head+0.06,d)-0.012*breath,held.y*0.60*(1.0-d)*(1.0-s)+0.06*bend+0.10*d+sweep*0.5,held.z*(1.0-d)+tilt*0.80*(1.0-s))

# Cada orelha escuta por si: gira, abaixa e sacode sem esperar a outra.
func move_ears(delta: float) -> void:
	for i in range(2):
		var side = 1.0 if i==0 else -1.0
		ear_wait[i] -= delta
		if ear_wait[i]<=0.0:
			ear_wait[i] = fate.randf_range(0.7,4.0)
			var kind_of = fate.randf()
			ear_goal[i] = Vector3.ZERO if kind_of<0.40 else Vector3(fate.randf_range(-0.12,0.10),fate.randf_range(-0.25,0.75),fate.randf_range(-0.06,0.16))
		var goal: Vector3 = ear_goal[i]
		var pleased = 1.0 if action=="pet" and reaction>0.0 else 0.0
		goal = goal.lerp(Vector3(0.10,-0.30,-0.08),clampf(alert,0.0,1.0))            # atenção: as duas para a frente
		goal = goal.lerp(Vector3(-0.55,0.75,0.30),maxf(pleased,0.75*soft(drowse)))   # carinho e sono: para trás
		goal += Vector3(-0.14*trot-0.05*stroll,0.15*stroll,0.0)
		goal.y += clampf(-held.y*side,0.0,0.6)*0.5
		ear_now[i] = ear_now[i].lerp(goal,minf(delta*9.0,1.0))
		var flick = pow(maxf(0.0,sin(elapsed*(0.83+0.21*i)+i*2.1)),60.0)*sin(elapsed*34.0)*0.20*(1.0-0.6*soft(drowse))
		var bounce = stroll*0.045*sin(step*TAU*2.0+i*0.5)
		var ear: Node3D = joint["earL" if i==0 else "earR"]
		ear.rotation = Vector3(ear_now[i].x+bounce,side*(ear_now[i].y+flick),-side*ear_now[i].z)

# A cauda é uma corrente: cada osso segue o anterior com atraso, e a ponta chicoteia.
func move_tail(delta: float) -> void:
	var r = soft(rear)
	var f = soft(fore)
	glee = lerpf(glee,reaction/1.5,minf(delta*6.0,1.0))
	var glad = glee
	var goal = tail_up*(1.0-0.35*stroll*(1.0-glad))
	if goal>0.0:
		goal *= 1.0-r
	tail_now = lerpf(tail_now,goal,minf(delta*4.0,1.0)) if tail_now<9.0 else goal
	# No chão, ela desce da garupa até encostar e se deita para o lado.
	var trunk = joint.chest.rotation.x+joint.hips.rotation.x
	var root_y: float = (joint.chest.transform*joint.hips.transform*(at_rest.tail0 as Vector3)).y
	var drop = clampf((root_y-0.075)/0.285,0.0,1.25)
	var beat = lerpf(2.2,11.0,clampf(glad+0.25*alert,0.0,1.0))
	wag += delta*beat
	var wide = (0.10+0.34*glad+0.10*stroll)*(1.0-0.9*soft(drowse))
	for i in range(5):
		var up: float = tail_now*[0.18,0.50,0.52,0.55,0.70][i] if tail_now>=0.0 else -tail_now*[-1.10,-0.22,-0.04,0.10,0.20][i]
		var laid: float = [-trunk-drop,0.20*drop,0.45*drop,0.35*drop,0.0][i]
		var bone: Node3D = joint["tail%d"%i]
		bone.position = at_rest["tail%d"%i]
		bone.rotation = Vector3(lerpf(up,laid,r),sin(wag-i*0.62)*wide*(0.55+0.22*i)+[0.10,0.24,0.34,0.38,0.40][i]*r*lerpf(0.55,1.0,f),0.0)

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
	ALBEDO *= 1.0+lift*0.20;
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
