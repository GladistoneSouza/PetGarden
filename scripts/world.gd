extends Node3D
# Um habitat vivo: ilha, água, cenário, clima e o motor de comportamento.
# Todas as criaturas usam este mesmo motor; o que muda é o relevo, o cenário
# e o temperamento definido em TRAITS.

signal happened(text: String)
signal changed
signal sound(what: String, pitch: float)
signal voice(feeling: String)
# Os dois já se acostumaram um com o outro: pode aparecer um ovo no ninho.
signal egg_due
# Um marco entre os moradores, que merece ficar mais tempo na tela.
signal milestone(text: String)
# O ovo abriu.
signal hatched
# Um fato para o livrinho (storybook.gd): quem fez, o quê, com o quê e com quem.
signal noted(event: Dictionary)

const Invention = preload("res://scripts/invention.gd")
const Climate = preload("res://scripts/climate.gd")
const Discovery = preload("res://scripts/discovery.gd")
const Tracks = preload("res://scripts/tracks.gd")
const Model = preload("res://scripts/pet_model.gd")
const Playthings = preload("res://scripts/playthings.gd")
const Navigation = preload("res://scripts/navigation.gd")
const Behavior = preload("res://scripts/behavior.gd")
const Shoal = preload("res://scripts/shoal.gd")
const Forest = preload("res://scripts/forest.gd")
const Home = preload("res://scripts/home.gd")
const Keepsakes = preload("res://scripts/keepsakes.gd")
const Pantry = preload("res://scripts/pantry.gd")
const Cycles = preload("res://scripts/cycles.gd")
const Wildlife = preload("res://scripts/wildlife.gd")
const Senses = preload("res://scripts/senses.gd")
const Nest = preload("res://scripts/nest.gd")
const Company = preload("res://scripts/company.gd")
const Looks = preload("res://scripts/looks.gd")
const Storybook = preload("res://scripts/storybook.gd")
const RADIUS = 12.0
const RINGS = 92
const SECTORS = 208
const FIELD = 0.13
const FIELD_HALF = 101
const TRAITS = {
	"spore": {"title": "Lagoa dos Cogumelos", "about": "Curioso e dócil", "speed": 1.0, "rest": 1.0, "scale": 0.88, "body": 0.50, "front": 1.02, "water": 0.0, "bed": Vector2(1.4,-5.55)},
	"ember": {"title": "Montanha das Brasas", "about": "Enérgico e teimoso", "speed": 1.5, "rest": 0.6, "scale": 0.86, "body": 0.40, "front": 0.78, "water": -0.06, "bed": Vector2(-7.0,-7.0)},
	"moss": {"title": "Floresta Ancestral", "about": "Tranquilo e sonolento", "speed": 1.15, "rest": 1.5, "scale": 0.86, "body": 0.40, "front": 0.76, "water": 0.02, "bed": Vector2(1.2,-7.7)},
	"frost": {"title": "Vale Congelado", "about": "Esperta e brincalhona", "speed": 1.3, "rest": 0.9, "scale": 0.84, "body": 0.40, "front": 0.80, "water": -0.60, "bed": Vector2(-0.6,-7.5)},
}
# Quanto cada um se afasta do meio da cama: para o lado e para a porta.
const BEDS = {"spore":Vector2(0.72,0.95),"ember":Vector2(0.62,0.85),"moss":Vector2(0.48,0.56),"frost":Vector2(0.62,0.85)}
const WEATHERS = ["day","night","rain"]

# ---------------------------------------------------------------- família
# Cada morador é um indivíduo inteiro: corpo, estado, caminho, vontades e brinquedo.
# As variáveis de OWN são sempre as de quem está na vez ("now"). No passo do mundo cada
# um tem a sua vez, com o mesmo código; fora do passo, a vez é de quem você escolheu.
# Assim tudo o que uma criatura sabe fazer vale para o par e para o filhote.
const OWN: Array[StringName] = [&"state",&"traits",&"model",&"indoors",&"homeward",&"carrying",&"treasure",&"meal",&"cargo",&"foraging",&"heard_at",&"heard_left",&"route",&"hunted",&"roar_left",&"climb",&"drips",&"drip_left",&"snore",&"visitors",&"breath_ring",&"place",&"height_now",&"heading",&"mode",&"target",&"wait",&"swimming",&"diving",&"flying",&"stuck",&"soaring",&"soar",&"nav",&"mind",&"admire",&"napping",&"notice",&"plan",&"chased",&"chase_left",&"petted",&"petted_left",&"spin_left",&"sneeze_left",&"dust",&"ring_wait",&"notice_left",&"item",&"subject",&"last_subject",&"praise",&"inventing",&"last_game",&"game_praise",&"skin",&"noticing",&"felt_before",&"floor_before",&"watched",&"place_left",&"mist",&"mist_left",&"act",&"hop",&"home_spot",&"wet",&"glance",&"dream",&"dream_level",&"breath",&"puff",&"burst",&"bubbles",&"stride",&"flap_wait",&"was_fire",&"was_diving",&"was_soaring",&"hop_beat",&"snowy",&"slip",&"dive_nose",&"pal",&"pal_left",&"outdoors",&"nap_left",&"ground_tilt",&"was_wet"]
var bodies: Array = [{}]
var now: int = 0
var chosen: int = 0
# Verdadeiro enquanto é a vez de quem não está escolhido.
var aside: bool = false
var untold: bool = false
var blank: Dictionary = {}
# O primeiro morador guarda o que o jardim já cresceu: casa, plantas, tesouros.
var elder: RefCounted
var nest: Node3D
var company: RefCounted = Company.new()
var pantry: RefCounted = Pantry.new()
var cycles: RefCounted = Cycles.new()
var wildlife: RefCounted = Wildlife.new()
var senses: RefCounted = Senses.new()
# De cada um: para quem está olhando, se dorme fora de casa, e quanto ainda dorme.
var pal: int = -1
var pal_left: float = 0.0
var outdoors: bool = false
var nap_left: float = 0.0
# O corpo deita junto com a ladeira: frente e lado, em radianos.
var ground_tilt := Vector2.ZERO
var was_wet: bool = false
var splash: CPUParticles3D
# Quanto tempo os dois já passaram juntos nesta visita, e quanto basta para o ovo.
var together: float = 0.0
const BONDING = 90.0
# Um ponto que a câmera olha no lugar da criatura, enquanto algo importante acontece.
var look_here: Variant = null

func turn(i: int) -> void:
	if i==now:
		return
	var from: Dictionary = bodies[now]
	for v in OWN:
		from[v] = get(v)
	now = i
	var to: Dictionary = bodies[i]
	for v in OWN:
		set(v,to[v])

# Uma variável de qualquer morador, sem trocar a vez.
func of(i: int, what: StringName) -> Variant:
	return get(what) if i==now else bodies[i][what]

func on_behalf(i: int, what: Callable) -> void:
	var back = now
	turn(i)
	what.call()
	turn(back)

func anyone(what: StringName) -> bool:
	for i in range(bodies.size()):
		if of(i,what):
			return true
	return false

func player_of(o: Dictionary) -> int:
	for i in range(bodies.size()):
		if of(i,&"mode")=="perform" and is_same(of(i,&"subject"),o):
			return i
	return -1

# Outro morador já está usando, ou a caminho.
func taken(o: Dictionary) -> bool:
	for i in range(bodies.size()):
		if i!=now and of(i,&"mode") in ["perform","visit"] and is_same(of(i,&"subject"),o):
			return true
	return false

func choose(i: int) -> void:
	chosen = i
	turn(i)
	touched = 0.0

func tell_changed() -> void:
	if now!=chosen:
		untold = true
	else:
		changed.emit()

# Som de quem não está escolhido só chega de perto, e nunca o dos passos.
func audible(what: String) -> bool:
	return now==chosen or (place.distance_to(of(chosen,&"place"))<5.0 and not what.begins_with("step_") and what!="flap" and what!="swim")

# Mais um morador: o par que chegou ou o filhote que nasceu.
func join(who: RefCounted, at: Variant = null) -> int:
	var back = now
	var first_nav = of(0,&"nav")
	for v in OWN:
		bodies[now][v] = get(v)
	bodies.append({})
	now = bodies.size()-1
	for v in OWN:
		set(v,blank[v].duplicate() if blank[v] is Array or blank[v] is Dictionary else blank[v])
	nav = Navigation.new()
	nav.world = self
	nav.grid = first_nav.grid
	mind = Behavior.new()
	state = who
	traits = TRAITS[id].duplicate()
	model = Model.new()
	add_child(model)
	model.sleeping = state.sleeping
	grow_model()
	build_body_effects()
	settle_in(at)
	# Cada um respira no seu tempo.
	model.elapsed = 3.7*(bodies.size()-1)
	turn(back)
	arrange_beds()
	company.introduce()
	return bodies.size()-1

# Lugar na cama para todos: lado a lado, e o filhote na frente, entre os dois.
func arrange_beds() -> void:
	if bodies.size()<2:
		return
	var ahead: Vector2 = home.plan.dir
	var side = Vector2(-ahead.y,ahead.x)
	var room = BEDS[id]
	for i in range(bodies.size()):
		var mine: Dictionary = TRAITS[id].duplicate()
		mine.bed += [side*-room.x,side*room.x,ahead*room.y][mini(i,2)]
		var was = of(i,&"traits").bed
		if i==now:
			traits = mine
		else:
			bodies[i].traits = mine
		if of(i,&"mode")=="sleep" and of(i,&"place")==was:
			if i==now:
				place = mine.bed
			else:
				bodies[i].place = mine.bed

# Os corpos não se atravessam: quem chega perto demais escorrega para o lado.
func make_room(delta: float) -> void:
	if bodies.size()<2 or indoors or mode in ["sleep","perform"]:
		return
	for i in range(bodies.size()):
		if i==now or of(i,&"indoors") or absf(of(i,&"height_now")-height_now)>0.9:
			continue
		var gap: Vector2 = place-of(i,&"place")
		var least: float = traits.body*(model.stature()+of(i,&"model").stature())*0.95
		if gap.length()>=least:
			continue
		if gap.length()<0.01:
			gap = Vector2.from_angle(now*2.4+0.3)*0.01
		var out = gap.normalized()
		var next = place+(out+out.orthogonal()*0.45).normalized()*minf(least-gap.length(),delta*1.6)
		if not nav.blocked(next) and inside(next,0.87):
			place = next

func make_nest() -> void:
	if nest==null:
		nest = Nest.new()
		add_child(nest)
		nest.setup(self)

func set_egg(egg: Dictionary) -> void:
	make_nest()
	nest.show_egg(egg)

# O filhote que acabou de abrir a casca. Os dois mais velhos correm para ver.
func welcome_baby(who: RefCounted) -> int:
	var out = nav.free_spot(nest.at+(place-nest.at).normalized()*(nest.R+traits.front))
	var i = join(who,out)
	on_behalf(i,func():
		heading = atan2(out.x-nest.at.x,out.y-nest.at.y)
		model.do_trick("hop",1.6)
		wait = 6.0
		feel("star",2.6))
	distance = minf(distance,6.2)
	pitch = 0.42
	yaw = atan2(out.x-nest.at.x,out.y-nest.at.y)-0.5
	for k in range(i):
		on_behalf(k,func():
			if mode!="sleep":
				drop_item()
				go_and(out+Vector2.from_angle((out-nest.at).angle()+(k*2-1)*0.9)*1.3,{"trick":"dance","seconds":2.4,"wait":5.0,"emote":"heart"})
				state.live_through("viu um filhote nascer","social",0.02))
	return i

func egg_hit(screen: Vector2) -> bool:
	if nest==null or not nest.waiting():
		return false
	var mid = camera.unproject_position(nest.position+Vector3(0,0.38,0))
	return screen.distance_to(mid)<mid.distance_to(camera.unproject_position(nest.position+Vector3(0,0.38,0)+camera.global_transform.basis.x*0.5))

# Quem mora aqui agora, do mais velho para o mais novo.
func family() -> Array:
	return range(bodies.size()).map(func(i): return of(i,&"state"))

func who_hit(screen: Vector2) -> int:
	var best = -1
	var near = INF
	for i in range(bodies.size()):
		var center: Vector3 = of(i,&"model").global_position+Vector3(0,0.42,0)
		var mid = camera.unproject_position(center)
		var reach = mid.distance_to(camera.unproject_position(center+camera.global_transform.basis.x*0.62))
		var d = screen.distance_to(mid)
		# Na dúvida, fica com quem já estava escolhido.
		if d<reach and d*(0.7 if i==chosen else 1.0)<near:
			near = d*(0.7 if i==chosen else 1.0)
			best = i
	return best

var id: String
var state: RefCounted
var traits: Dictionary
var model: Node3D
var camera: Camera3D
var rng := RandomNumberGenerator.new()
var noise := FastNoiseLite.new()
var obstacles: Array = []
var spots: Array = []
var field := PackedFloat32Array()
var blocks: Dictionary = {}
var indexed: int = 0
var props: Dictionary = {}
var shoal: Node3D
var forest: Node3D
var hunted: Dictionary = {}
var home: Node3D
var indoors: bool = false
var homeward: bool = false
var carrying: bool = false
var treasure: Dictionary = {}
# Comida que leva na boca, e se foi até ali para colher (pantry.gd).
var meal: Dictionary = {}
# O que está fazendo pelo ciclo do mundo: cavar, plantar, levar água (cycles.gd).
var cargo: Dictionary = {}
var foraging: bool = false
# De onde veio o último som que notou, e por quanto tempo ainda olha para lá.
var heard_at := Vector2.ZERO
var heard_left: float = 0.0
var route: Array = []
var fallen_fruit = null
var perches: Array = []
var geysers: Array = []
var veil: Shader
var shade_mat := ShaderMaterial.new()
var water_mat: ShaderMaterial
var shroom_mat: ShaderMaterial
var halo_mat: ShaderMaterial
var halos: Array = []
var shines: Array = []
var watching: bool = false
var drips: CPUParticles3D
var drip_left: float = 0.0
var snore: CPUParticles3D
var visitors: Array = []
var breath_ring: float = 0.0
var veils: Array = []
var burst: CPUParticles3D
var inks: Array = []
const LEAFY = {"crown":[0.0,1.0],"trunk":[1.9,0.40],"pine":[1.5,0.50],"snowpine":[1.5,0.50],"palm":[2.2,0.85],"bamboo":[2.2,0.60]}
var roar_left: float = 0.0
var climb: float = -99.0
var ready_now: bool = false
var butterflies: Array = []

# câmera
var yaw: float = 0.35
var pitch: float = 0.62
var distance: float = 11.0
var follow: float = 0.0
var focus := Vector3(0,0.2,0)

# criatura
var place := Vector2(0,2.4)
var height_now: float = 0.0
var heading: float = 0.0
var mode: String = "idle"
var target := Vector2.ZERO
var wait: float = 1.0
var swimming: bool = false
var diving: float = 0.0
var flying: float = 0.0
var stuck: float = 0.0
var soaring: bool = false
var soar: float = 0.0
var nav = Navigation.new()
var mind = Behavior.new()
var admire: float = 0.0
var napping: bool = false
var notice: Sprite3D
var plan: Dictionary = {}
var chased: Node3D
var chase_left: float = 0.0
var petted: int = 0
var petted_left: float = 0.0
var spin_left: float = 0.0
var sneeze_left: float = 0.0
var touched: float = 99.0
var tilt_up: float = 0.0
var need_up: float = 0.0
var need_near: float = 1.0
var come_near: float = 1.0
var dodge: float = 0.0
var dodge_left: float = 0.0
var peek_wait: float = 0.0
var grass: ShaderMaterial
var far_isles: Array = []
var dust: CPUParticles3D
var glowbugs: CPUParticles3D
var rings: Array = []
var ring_wait: float = 0.0
var notice_left: float = 0.0
var item: Dictionary = {}
# Quanto cada chão segura o que rola. É variável para o experimento poder trocar a lei.
var drag: Dictionary = Discovery.DRAG
var playthings: Node3D
var subject: Dictionary = {}
var last_subject: Dictionary = {}
var praise: float = 0.0
# Brincadeira inventada em andamento: {game, step, spot, since, fresh}.
var inventing: Dictionary = {}
var last_game: Dictionary = {}
var game_praise: float = 0.0
# Calor do mundo, o que a criatura sente na pele e o que ela está reparando.
var climate := Climate.new()
var tracks := Tracks.new()
var ground_mat: ShaderMaterial
var skin: float = 0.0
var noticing: Dictionary = {}
var felt_before: Array = [0.0,0.0]
var floor_before: String = ""
# O chão ao lado do que ela mexeu, que ela espia mais um pouco, até de longe.
var watched: Dictionary = {}
var place_left: float = 0.0
var mist: CPUParticles3D
var mist_left: float = 2.0
var act: float = 0.0
var hop: float = 0.0
var home_spot := Vector2.ZERO
var wet: float = 0.0
var glance: float = 0.0
var pads: Array = []
var dream: Array = []
var dream_level: float = 0.0
var breath: CPUParticles3D
var puff: CPUParticles3D
var plane: MeshInstance3D

# clima
var weather: String = "day"
var night: float = 0.0
var rain: float = 0.0
var environment: Environment
var sun: DirectionalLight3D
var fill: DirectionalLight3D
var sky: ShaderMaterial
var rain_drops: CPUParticles3D
var bubbles: CPUParticles3D
var marker: MeshInstance3D
var marker_life: float = 0.0
var clock: float = 0.0
var stride: int = 0
var flap_wait: float = 0.0
var was_fire: bool = false
var was_diving: bool = false
var was_soaring: bool = false
var hop_beat: int = 0
# Só da Foxy: neve na pelagem (0 a 1), escorregão em curso e mergulho na neve.
var snowy: float = 0.0
var slip: float = 0.0
var dive_nose: float = 0.0

# O corpo da fase atual. Só muda de fase enquanto dorme: adormece filhote, acorda maior.
func grow_model() -> void:
	model.looks = state.looks
	model.build(id,state.life_phase(),state.growth())
	model.scale = Vector3.ONE*traits.scale*model.stature()
	model.bloom(int(state.grown.get("florada",0)))

# Só para olhar: mostra outra fase sem mexer na idade.
func preview(phase: int) -> void:
	model.build(id,phase,1.0)
	model.scale = Vector3.ONE*traits.scale*model.stature()
	model.bloom(int(state.grown.get("florada",0)))
	model.react("play")

func check_growth() -> void:
	if state.life_phase()==model.phase_now:
		if state.growth()>model.growth:
			model.growth = state.growth()
			model.scale = Vector3.ONE*traits.scale*model.stature()
			model.show_runes()
	elif state.life_phase()>model.phase_now and model.sleeping and model.tuck>0.95:
		grow_model()
		model.flare = 1.5
		state.live_through("virou adolescente","brave",0.01)
		say(state.pet_name+" cresceu! As runas começaram a aparecer.")
		note("cresceu","virou adolescente")

func prepare(species: String, pet_state: RefCounted) -> Array:
	id = species
	for v in OWN:
		var value = get(v)
		blank[v] = value.duplicate() if value is Array or value is Dictionary else value
	state = pet_state
	elder = pet_state
	pantry.setup(self)
	cycles.setup(self)
	wildlife.setup(self)
	senses.setup(self)
	company.setup(self)
	traits = TRAITS[id]
	rng.seed = hash(id)
	noise.seed = 7
	noise.frequency = 0.45
	var steps: Array = [func():
		model = Model.new()
		add_child(model)
		model.sleeping = state.sleeping
		grow_model()
		model.bloom(int(state.grown.get("florada",0)))
		build_light()]
	for part in range(6):
		steps.append(build_field.bind(part,6))
	steps.append_array([build_ground,build_skirt,build_water,func():
		if id=="moss":
			forest = Forest.new()
			add_child(forest)
			forest.world = self
		home = Home.new()
		add_child(home)
		home.setup(self)
		obstacles.append({"p":home.plan.p,"r":home.plan.r,"h":home.plan.tall,"home":true})
		playthings = Playthings.new()
		add_child(playthings)
		playthings.setup(self),
	func(): call("decorate_"+id),
	func():
		build_bed()
		build_props(),
	bake_static,func(): nav.setup(self),build_effects,func():
		climate.setup(self)
		tracks.setup(self,ground_mat)
		if id=="frost":
			climate.show_ice(ground_mat)
		skin = climate.at(place)
		finish()])
	return steps

func setup(species: String, pet_state: RefCounted) -> void:
	for job in prepare(species,pet_state):
		job.call()

# Uma etapa por quadro, para a tela de abertura não congelar.
func setup_slowly(species: String, pet_state: RefCounted, progress: Callable) -> void:
	var jobs = prepare(species,pet_state)
	for i in range(jobs.size()):
		jobs[i].call()
		progress.call(float(i+1)/jobs.size())
		await get_tree().process_frame

func settle_in(at: Variant = null) -> void:
	if state.sleeping:
		place = traits.bed
		indoors = true
		mode = "sleep"
	else:
		place = nav.free_spot(at if at!=null else {"spore":Vector2(-4.7,1.2),"ember":Vector2(-0.6,1.7),"moss":Vector2(0.2,1.7),"frost":Vector2(-1.6,4.4)}[id]+Vector2.from_angle(now*2.2+0.4)*1.5*float(now>0))
	height_now = surface(place)
	skin = climate.at(place)
	model.position = Vector3(place.x,height_now,place.y)

func finish() -> void:
	if id=="spore":
		shoal = Shoal.new()
		add_child(shoal)
		shoal.setup(self,18)
	settle_in()
	cycles.finish()
	wildlife.finish()
	night = 1.0 if is_dark() else 0.0
	ready_now = true
	refresh()
	step(0.0)

# ---------------------------------------------------------------- relevo

func rim(a: float) -> float:
	return RADIUS*(1.0+0.045*sin(a*3.0+1.0)+0.03*sin(a*5.0+2.0))

# Relevo pré-calculado numa grade: consultar custa pouco, mesmo no celular.
func build_field(part: int, parts: int) -> void:
	var wide = FIELD_HALF*2+1
	if part==0:
		field.resize(wide*wide)
	for y in range(wide*part/parts,wide*(part+1)/parts):
		for x in range(wide):
			field[y*wide+x] = raw_height(Vector2(x-FIELD_HALF,y-FIELD_HALF)*FIELD)

func height(p: Vector2) -> float:
	var x = clampf(p.x/FIELD+FIELD_HALF,0.0,FIELD_HALF*2-0.001)
	var y = clampf(p.y/FIELD+FIELD_HALF,0.0,FIELD_HALF*2-0.001)
	var i = int(x)
	var k = int(y)
	var wide = FIELD_HALF*2+1
	var at = k*wide+i
	return lerpf(lerpf(field[at],field[at+1],x-i),lerpf(field[at+wide],field[at+wide+1],x-i),y-k)

func bump(p: Vector2, c: Vector2, tall: float, wide: float) -> float:
	return tall*exp(-p.distance_squared_to(c)/(wide*wide))

# Montanha de topo plano, onde dá para pousar.
func peak(p: Vector2, c: Vector2, tall: float, wide: float, top: float) -> float:
	return minf(bump(p,c,tall,wide),top)

func mesa(p: Vector2, c: Vector2, r: float, tall: float, n: float) -> float:
	return tall*smoothstep(r+0.50,r+0.05,p.distance_to(c)+n*0.12)

# Lago congelado: o gelo é chão, no mesmo nível em toda parte. Positivo é dentro.
const ICE = 0.06
const LAKE = Vector2(1.3,0.7)
const BROOK = [Vector2(4.6,2.6),Vector2(7.4,5.2),Vector2(10.4,8.4),Vector2(12.0,9.8)]

func ice_in(p: Vector2) -> float:
	var q = (p-LAKE)*Vector2(1.0,1.22)
	var a = q.angle()
	return maxf(4.3+0.40*sin(a*2.0+0.5)+0.26*sin(a*3.0+2.0)-q.length(),0.75-along(p,BROOK))

func on_ice(p: Vector2) -> bool:
	return id=="frost" and ice_in(p)>0.10

# Escorrega: o lago, ou neve que o frio transformou em gelo.
func slick(p: Vector2) -> bool:
	return on_ice(p) or (id=="frost" and climate.ice_at(p)>0.5)

const RIVER = [Vector2(-1.5,4.0),Vector2(-5.2,4.6),Vector2(-8.4,2.4),Vector2(-8.9,-1.0),Vector2(-7.0,-3.9),Vector2(-3.4,-3.6),Vector2(-0.5,-2.2)]
const RIVER_EAST = [Vector2(5.5,2.4),Vector2(8.0,4.4),Vector2(9.2,7.0),Vector2(12.6,9.6)]
const RIVER_NORTH = [Vector2(3.4,-3.0),Vector2(5.0,-6.2),Vector2(3.4,-9.0),Vector2(4.2,-13.5)]

func along(p: Vector2, line: Array) -> float:
	var best = 99.0
	for i in range(line.size()-1):
		best = minf(best,gap_to(p,line[i],line[i+1]))
	return best

# No vale, o bosque nunca fecha uma trilha nem cerca um lugar de interesse.
func on_trail(p: Vector2) -> bool:
	if id!="frost":
		return false
	for tour in TOURS.frost:
		if along(p,tour)<1.35:
			return true
	for spot in spots:
		if p.distance_to(spot[1])<1.35:
			return true
	for o in playthings.list:
		if p.distance_to(o.p)<o.r+1.25:
			return true
	return false

func raw_height(p: Vector2) -> float:
	var n = noise.get_noise_2d(p.x*1.6,p.y*1.6)
	match id:
		"spore":
			var ground = 0.40+n*0.18+bump(p,Vector2(-7.6,-7.6),1.5,2.4)+bump(p,Vector2(8.4,-6.6),0.9,2.2)+bump(p,Vector2(-7.4,7.6),0.6,2.0)
			# O lago grande, com prainha ao sul.
			var q = (p-Vector2(1.6,0.5))*Vector2(1.0,1.18)
			var a = q.angle()
			var edge = 5.1+0.45*sin(a*2.0+0.6)+0.30*sin(a*3.0+1.9)
			var beach = smoothstep(0.35,0.95,q.normalized().dot(Vector2(-0.15,0.99)))
			var slope = lerpf(0.55,2.0,beach)
			var h = lerpf(ground-0.14*beach,-1.65,smoothstep(-slope*0.75,slope*1.5,edge-q.length()))
			# O rio dá a volta pela península, e dois braços caem da ilha.
			var bed = minf(along(p,RIVER),minf(along(p,RIVER_EAST),along(p,RIVER_NORTH)))+n*0.30
			h = minf(h,lerpf(ground,-0.95,smoothstep(1.45,0.45,bed)))
			# Gruta: chão de pedra em volta, poça na entrada e um banco de areia no fundo.
			var den = Home.PLANS.spore.p
			h = lerpf(h,maxf(h,0.30),smoothstep(3.1,2.3,p.distance_to(den)))
			h = lerpf(h,-0.80,smoothstep(1.55,0.85,gap_to(p,den+Vector2(0,0.55),den+Vector2(0,3.1))))
			h = lerpf(h,0.05,smoothstep(1.75,1.35,p.distance_to(den))*smoothstep(0.15,-0.45,p.y-den.y))
			for isle in [Vector2(4.4,-0.9),Vector2(0.0,-0.4)]:
				h = maxf(h,0.36-0.62*p.distance_squared_to(isle)+n*0.1)
			return h
		"ember":
			var raw = peak(p,Vector2(-0.5,-1.7),3.9,1.75,2.70)
			raw = maxf(raw,peak(p,Vector2(2.6,-0.9),2.0,1.05,1.24))
			raw = maxf(raw,peak(p,Vector2(4.7,-4.2),3.1,1.55,2.10))
			raw = maxf(raw,peak(p,Vector2(-5.2,-3.4),2.2,1.45,1.40))
			# Picos distantes e mesas de pedra, para voar e pousar.
			raw = maxf(raw,peak(p,Vector2(8.8,-7.0),4.2,2.0,3.10))
			for m in MESAS:
				raw = maxf(raw,mesa(p,m[0],m[1],m[2],n))
			raw += n*0.10
			var level = maxf(raw,0.0)/0.62
			var h = (floorf(level)+smoothstep(0.5,1.0,fposmod(level,1.0)))*0.62+0.16+n*0.04
			# Chão plano para o vulcão oco (home.gd).
			h = lerpf(h,0.18,smoothstep(4.6,3.3,p.distance_to(Home.PLANS.ember.p)))
			h = lerpf(h,-0.5,smoothstep(1.05,0.6,p.distance_to(Vector2(1.7,1.7))+n*0.2))
			return lerpf(h,-0.42,smoothstep(0.75,0.35,along(p,LAVA)+n*0.15))
		"frost":
			# Neve fofa em ondas macias, morros nos cantos e o lago liso no meio.
			var h = 0.46+0.13*sin(p.x*0.8+1.0)*cos(p.y*0.7)+n*0.10
			h += bump(p,Vector2(8.4,-6.4),1.7,2.5)+bump(p,Vector2(-7.6,-6.8),1.5,2.4)+bump(p,Vector2(-8.2,5.4),1.0,2.2)+bump(p,Vector2(1.6,9.0),0.7,2.2)
			h = lerpf(h,0.40,smoothstep(3.9,2.9,p.distance_to(Home.PLANS.frost.p)))
			return lerpf(h,ICE,smoothstep(-0.95,0.0,ice_in(p)))
		_:
			var h = 0.34+0.13*sin(p.x*0.9+0.5)+0.12*cos(p.y*1.1)+n*0.14
			h += bump(p,Vector2(5.0,-3.9),1.0,1.8)+bump(p,Vector2(-4.9,4.3),0.7,1.6)+bump(p,Vector2(-8.0,-6.5),1.5,2.8)+bump(p,Vector2(8.6,-7.0),1.2,2.4)
			var pool = maxf(smoothstep(1.7,0.8,p.distance_to(Vector2(-5.0,0.9))+n*0.4),smoothstep(2.6,1.2,p.distance_to(Vector2(8.0,3.0))+n*0.5))
			h = lerpf(h,-0.50,pool)
			var creek = absf(p.x*0.55+p.y-0.35-0.55*sin(p.x*0.95))
			return lerpf(minf(h,-0.30),h,smoothstep(0.22,0.85,creek))

# Mesas de pedra do dragão: [centro, raio do topo, altura].
const MESAS = [[Vector2(9.0,-1.6),1.05,2.48],[Vector2(-9.4,1.2),1.10,3.10],[Vector2(1.2,-8.6),1.20,3.72],[Vector2(-6.0,8.0),1.05,1.86],[Vector2(8.4,6.6),1.10,2.48]]
const LAVA = [Vector2(1.7,1.7),Vector2(3.6,3.6),Vector2(4.4,7.6),Vector2(5.4,13.5)]

# Ponto mais alto sob o corpo: impede que ele entre na encosta.
func footing(p: Vector2, reach: float = 0.42) -> float:
	var top = height(p)
	for i in range(8):
		top = maxf(top,height(p+Vector2.from_angle(i*TAU/8.0)*reach))
	return top

func relief(p: Vector2, reach: float) -> float:
	var top = height(p)
	var low = top
	for i in range(8):
		var h = height(p+Vector2.from_angle(i*TAU/8.0)*reach)
		top = maxf(top,h)
		low = minf(low,h)
	return top-low

# Obstáculos por região: só se olha para os que estão perto.
func blocks_near(p: Vector2) -> Array:
	while indexed<obstacles.size():
		var o = obstacles[indexed]
		indexed += 1
		var reach = o.r+1.3
		for x in range(floori((o.p.x-reach)/2.0),floori((o.p.x+reach)/2.0)+1):
			for y in range(floori((o.p.y-reach)/2.0),floori((o.p.y+reach)/2.0)+1):
				var key = Vector2i(x,y)
				if not blocks.has(key):
					blocks[key] = []
				blocks[key].append(o)
	return blocks.get(Vector2i(floori(p.x/2.0),floori(p.y/2.0)),[])

func gap_to(p: Vector2, a: Vector2, b: Vector2) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))

func water_level() -> float:
	return traits.water

func surface(p: Vector2) -> float:
	return maxf(height(p),water_level())

func steepness(p: Vector2) -> float:
	var e = 0.12
	return Vector2(height(p+Vector2(e,0))-height(p-Vector2(e,0)),height(p+Vector2(0,e))-height(p-Vector2(0,e))).length()/(2.0*e)

func inside(p: Vector2, margin: float = 0.88) -> bool:
	return p.length() < rim(p.angle())*margin

func ground_color(p: Vector2, h: float) -> Color:
	var n = noise.get_noise_2d(p.x*4.0+9.0,p.y*4.0)*0.5+0.5
	var steep = smoothstep(0.7,1.5,steepness(p))
	match id:
		"spore":
			var grass = Color("#5f9a63").lerp(Color("#86b46a"),n)
			var sand = Color("#ecd6a2").lerp(Color("#e0c48e"),n)
			var bed = Color("#7fb7ad").lerp(Color("#5d9aa3"),n)
			var c = sand.lerp(grass,smoothstep(0.10,0.17,h+n*0.04))
			c = c.lerp(sand,sandy(p))
			c = c.lerp(Color("#a38a86"),steep*smoothstep(-0.1,0.2,h)*0.8)
			return bed.lerp(c,smoothstep(-0.45,-0.04,h))
		"ember":
			var top = Color("#c98a5a").lerp(Color("#b9a05c"),n)
			var rock = Color("#7d5560").lerp(Color("#674656"),n)
			var c = top.lerp(rock,steep)
			c = c.lerp(Color("#f0e3dc"),smoothstep(2.6,2.9,h)*(1.0-steep))
			var hot = minf(p.distance_to(Vector2(1.7,1.7))-0.35,minf(along(p,LAVA),p.distance_to(Vector2(-7.0,-7.0))-2.6))
			var ash = Color("#3b2630").lerp(Color("#8a5650"),smoothstep(3.0,2.4,p.distance_to(Home.PLANS.ember.p)))
			return ash.lerp(c,smoothstep(0.40,1.0,hot))
		"frost":
			# Neve azulada, nunca branca pura: quem é branca aqui é a Foxy.
			var snow = Color("#93abd0").lerp(Color("#b3c8e2"),n)
			var c = snow.lerp(Color("#6f8cc0"),steep*0.8)
			return c.lerp(Color("#7fb4dc"),smoothstep(-0.30,0.05,ice_in(p)))
		_:
			var grass = Color("#518c50").lerp(Color("#7aa656"),n)
			return Color("#a08d6c").lerp(grass,smoothstep(0.0,0.16,h))

# Praia: a faixa de areia ao sul do lago e em volta da gruta.
func sandy(p: Vector2) -> float:
	if id!="spore":
		return 0.0
	var beach = ((p-Vector2(0.6,6.3))/Vector2(4.6,1.75)).length()+0.12*noise.get_noise_2d(p.x*3.0,p.y*3.0)
	return maxf(smoothstep(1.1,0.85,beach),smoothstep(3.5,2.9,p.distance_to(Home.PLANS.spore.p)))

func polar(row: int, sector: int) -> Vector2:
	var a = float(sector)*TAU/SECTORS
	return Vector2.from_angle(a)*rim(a)*float(row)/RINGS

func grid_mesh(rows: int, verts: PackedVector3Array, colors: PackedColorArray, mat: Material, skip: Callable = Callable()) -> MeshInstance3D:
	var index = PackedInt32Array()
	for row in range(rows-1):
		for s in range(SECTORS):
			var i0 = row*SECTORS+s
			var i1 = row*SECTORS+(s+1)%SECTORS
			var i2 = i0+SECTORS
			var i3 = i1+SECTORS
			if skip.is_valid() and skip.call([i0,i1,i2,i3]):
				continue
			index.append_array([i0,i2,i1,i1,i2,i3])
	var arrays = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = index
	return model.add_surface(self,arrays,Vector3.ZERO,Vector3.ZERO,mat)

# Chão com textura pintada: manchas macias e pinceladas miúdas de relva,
# que somem onde é rocha íngreme ou fundo de água.
func turf() -> ShaderMaterial:
	var shader = Shader.new()
	shader.code = """
shader_type spatial;
render_mode specular_disabled;
uniform float strokes = 1.0;
uniform float waterline = 0.0;
uniform highp sampler2D tracks : filter_nearest, repeat_disable;
uniform highp float track_age = 0.0;
uniform vec4 tread : source_color = vec4(0.5,0.4,0.3,1.0);
uniform float trodden = 0.0;
uniform sampler2D glaze : filter_linear, repeat_disable;
uniform float icy = 0.0;
"""+UNDER+"""varying vec3 at;
varying vec3 up;
varying vec4 base;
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
// O mesmo desconto de tracks.gd: metade a cada unidade de idade.
float worn(ivec2 i){
	if (i.x<0||i.y<0||i.x>104||i.y>104) return 0.0;
	highp vec2 t = texelFetch(tracks,i,0).rg;
	return t.r*exp2(t.g-track_age);
}
void vertex(){ at = VERTEX; up = NORMAL; base = COLOR; }
void fragment(){
	vec3 c = pow(base.rgb,vec3(1.45));
	float flatness = smoothstep(0.72,0.92,normalize(up).y);
	float dry = smoothstep(waterline-0.02,waterline+0.16,at.y);
	float wide = noise(at.xz*1.3)*0.6+noise(at.xz*3.1+5.0)*0.4;
	c *= 0.86+0.28*wide;
	vec2 cell = at.xz*vec2(9.0,5.0)+vec2(noise(at.xz*2.0)*2.0,0.0);
	vec2 id = floor(cell);
	vec2 f = fract(cell)-vec2(0.3+0.4*hash(id),0.5);
	float dash = (1.0-smoothstep(0.03,0.13,abs(f.x+f.y*0.35)))*(1.0-smoothstep(0.18,0.40,abs(f.y)))*step(0.42,hash(id+3.0));
	vec2 q = at.xz*4.0+52.0;
	vec2 g = fract(q); g = g*g*(3.0-2.0*g);
	ivec2 qi = ivec2(floor(q));
	float path = mix(mix(worn(qi),worn(qi+ivec2(1,0)),g.x),mix(worn(qi+ivec2(0,1)),worn(qi+ivec2(1,1)),g.x),g.y);
	path = smoothstep(0.08,0.55,path+0.12*(wide-0.5))*flatness*dry*trodden;
	c *= 1.0+dash*mix(-0.22,0.26,hash(id+9.0))*flatness*dry*strokes*(1.0-path);
	c = mix(c,pow(tread.rgb,vec3(0.72))*(0.9+0.2*wide)*0.8,path);
	if (icy>0.0){
		float ice = texture(glaze,(at.xz+13.5)/27.0).r;
		ice = smoothstep(0.38,0.58,ice+0.16*(wide-0.5))*flatness;
		float crack = 1.0-smoothstep(0.0,0.035,abs(noise(at.xz*1.6+31.0)-0.5));
		c = mix(c,mix(vec3(0.30,0.56,0.80),vec3(0.62,0.84,0.95),noise(at.xz*2.2+7.0))+crack*0.12,ice*0.85);
	}
	float band = noise(vec2(at.y*9.0+noise(at.xz*1.7)*2.0,noise(at.xz*2.0)));
	c *= 1.0+(band-0.5)*0.42*(1.0-flatness);
	float ripple = pow(1.0-abs(sin(at.x*5.0+noise(at.xz*2.0+TIME*0.4)*5.0)*sin(at.z*5.0-noise(at.xz*2.3-TIME*0.3)*5.0)),5.0);
	c += vec3(0.20,0.26,0.24)*ripple*(1.0-smoothstep(waterline-0.10,waterline-0.02,at.y));
	ALBEDO = c*under(at.xz);
	ROUGHNESS = 1.0;
}
"""
	var mat = ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("waterline",water_level() if id!="ember" else -9.0)
	mat.set_shader_parameter("strokes",{"ember":0.6,"frost":0.35}.get(id,1.0))
	return mat

func build_ground() -> void:
	var verts = PackedVector3Array()
	var colors = PackedColorArray()
	for row in range(RINGS+1):
		for s in range(SECTORS):
			var p = polar(row,s)
			var h = height(p)
			verts.append(Vector3(p.x,h,p.y))
			colors.append(ground_color(p,h))
	ground_mat = turf()
	grid_mesh(RINGS+1,verts,colors,ground_mat)

# A terra do barranco. Função, e não tabela solta, para um mundo novo responder a sua.
func soil() -> Color:
	return {"spore":Color("#a77f6d"),"ember":Color("#6b4350"),"moss":Color("#7d6350"),"frost":Color("#6f86b4")}[id]

# Barranco e pedra por baixo da ilha flutuante.
func build_skirt() -> void:
	var verts = PackedVector3Array()
	var colors = PackedColorArray()
	var earth = soil()
	for row in range(9):
		var k = float(row)/8.0
		for s in range(SECTORS):
			var a = float(s)*TAU/SECTORS
			var p = polar(RINGS,s)
			var lump = noise.get_noise_3d(p.x*2.2,k*5.0,p.y*2.2)
			var shrink = 1.0+0.02*sin(k*PI)-0.85*pow(k,2.4)+lump*0.10*minf(k*4.0,1.0)
			var y = lerpf(height(p),-3.6,k)+lump*0.35*minf(k*3.0,1.0)
			verts.append(Vector3(p.x*shrink,y,p.y*shrink))
			var c = earth.lerp(Color("#4a3a5e"),k)
			if row < 2:
				c = ground_color(p,height(p)).darkened(0.12*row)
			colors.append(c.darkened(0.12*(0.5+0.5*sin(a*17.0))*k))
	grid_mesh(9,verts,colors,model.painted())

# Gelo: placa lisa com rachaduras, bolhas presas e um brilho que anda com a câmera.
func build_ice() -> void:
	var shader = Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled;
uniform float night = 0.0;
"""+UNDER+"""varying vec3 wp;
vec2 seed2(vec2 p){
	uvec2 q = uvec2(ivec2(floor(p+0.5))+32768);
	uint h = q.x*1597334677u ^ q.y*3812015801u;
	h = (h^(h>>15u))*2246822519u; h ^= h>>13u;
	return vec2(float(h&1023u),float((h>>10u)&1023u))/1023.0;
}
float crack(vec2 p){
	vec2 i = floor(p); vec2 f = fract(p);
	float a = 9.0; float b = 9.0;
	for (int x=-1;x<=1;x++) for (int y=-1;y<=1;y++){
		vec2 g = vec2(float(x),float(y));
		vec2 r = g+seed2(i+g)-f;
		float d = dot(r,r);
		if (d<a){ b = a; a = d; } else if (d<b) b = d;
	}
	return sqrt(b)-sqrt(a);
}
void vertex(){ wp = VERTEX; }
void fragment(){
	// A margem é recortada por pixel, para não aparecer a grade da malha.
	float shore = (COLOR.r-0.5)*2.0;
	float fall = COLOR.g;
	if (shore<0.0) discard;
	vec3 c = mix(vec3(0.60,0.80,0.91),vec3(0.17,0.43,0.66),smoothstep(0.02,0.75,shore));
	vec2 p = wp.xz+0.10*vec2(sin(wp.z*3.0),sin(wp.x*2.6));
	float big = 1.0-smoothstep(0.0,0.030,crack(p*0.55));
	float small = 1.0-smoothstep(0.0,0.045,crack(p*1.7+7.0));
	c = mix(c,vec3(0.78,0.91,0.98),clamp(big*0.75+small*0.22,0.0,1.0)*(1.0-fall));
	float sheen = smoothstep(0.55,1.0,sin(wp.x*0.9+wp.z*1.4+CAMERA_POSITION_WORLD.x*0.5)*0.5+0.5)*0.12;
	c += sheen*(1.0-fall);
	// Cascata congelada: cortinas verticais.
	c = mix(c,mix(vec3(0.45,0.70,0.88),vec3(0.80,0.93,1.0),0.5+0.5*sin(wp.x*11.0+wp.z*13.0)),fall);
	ALBEDO = c*under(wp.xz);
	EMISSION = vec3(0.05,0.30,0.36)*night*(0.35+big*0.9);
	ROUGHNESS = 0.22;
	SPECULAR = 0.45;
}
"""
	water_mat = ShaderMaterial.new()
	water_mat.shader = shader
	var verts = PackedVector3Array()
	var colors = PackedColorArray()
	var dry = PackedByteArray()
	for row in range(RINGS+1):
		for s in range(SECTORS):
			var p = polar(row,s)
			var deep = ice_in(p)
			verts.append(Vector3(p.x,ICE+0.012,p.y))
			colors.append(Color(clampf(0.5+deep*0.25,0,1),0,0))
			dry.append(1 if deep<0.0 else 0)
	for s in range(SECTORS):
		var p = polar(RINGS,s)*1.02
		verts.append(Vector3(p.x,ICE-1.5-0.5*absf(sin(s*1.9)),p.y))
		colors.append(Color(clampf(0.5+ice_in(polar(RINGS,s))*0.25,0,1),1,0))
		dry.append(dry[RINGS*SECTORS+s])
	grid_mesh(RINGS+2,verts,colors,water_mat,func(q): return dry[q[0]]+dry[q[1]]+dry[q[2]]+dry[q[3]]==4)

func build_water() -> void:
	if id=="frost":
		build_ice()
		return
	var shader = Shader.new()
	shader.code = """
shader_type spatial;
render_mode blend_mix, cull_disabled, shadows_disabled;
uniform vec4 shallow : source_color;
uniform vec4 deep : source_color;
uniform vec4 foam : source_color;
uniform float glow = 0.0;
uniform float night = 0.0;
varying vec3 wp;
void vertex(){
	wp = VERTEX;
	VERTEX.y += (sin(wp.x*2.1+TIME*1.3)+sin(wp.z*2.7-TIME))*0.012*(1.0-COLOR.g);
}
void fragment(){
	float d = COLOR.r;
	float fall = COLOR.g;
	float w = sin(wp.x*3.1+TIME*0.9+sin(wp.z*2.0))+sin(wp.z*3.7-TIME*1.1+sin(wp.x*2.3))+sin((wp.x+wp.z)*2.2+TIME*0.6);
	vec3 c = mix(shallow.rgb,deep.rgb,smoothstep(0.0,0.8,d));
	float edge = 1.0-smoothstep(0.05,0.09,d+0.018*w);
	float glint = smoothstep(2.35,2.6,w)*0.45;
	float streak = smoothstep(0.2,0.9,sin(wp.x*14.0+wp.z*9.0)+sin(wp.y*5.0+TIME*7.0)*0.4)*fall;
	c = mix(c,foam.rgb,clamp(edge*(1.0-fall)*0.85+glint+streak*0.6,0.0,1.0));
	ALBEDO = c;
	EMISSION = c*glow*(1.0+0.35*night*sin(TIME*0.9+wp.x));
	// À noite a beirada e os reflexos ficam turquesa.
	EMISSION += (1.0-step(0.01,glow))*night*vec3(0.10,0.62,0.66)*clamp(edge*(1.0-fall)*0.9+glint*1.6+0.20,0.0,1.0);
	ROUGHNESS = 0.25;
	SPECULAR = 0.35;
	ALPHA = clamp(mix(0.50,0.80,smoothstep(0.0,0.7,d))+edge*0.3+fall*0.2+glow,0.0,1.0)*(1.0-smoothstep(0.25,0.95,fall+0.12*streak));
}
"""
	var mat = ShaderMaterial.new()
	mat.shader = shader
	water_mat = mat
	var lava = id=="ember"
	mat.set_shader_parameter("shallow",Color("#ffb03a") if lava else Color("#7ddcd6"))
	mat.set_shader_parameter("deep",Color("#ff5a2a") if lava else Color("#2f86b0"))
	mat.set_shader_parameter("foam",Color("#ffe58a") if lava else Color("#f3fffb"))
	mat.set_shader_parameter("glow",0.35 if lava else 0.0)
	var verts = PackedVector3Array()
	var colors = PackedColorArray()
	var dry = PackedByteArray()
	for row in range(RINGS+1):
		for s in range(SECTORS):
			var p = polar(row,s)
			var depth = water_level()-height(p)
			verts.append(Vector3(p.x,water_level(),p.y))
			colors.append(Color(clampf(depth,0,1),0,0))
			dry.append(1 if depth < -0.02 else 0)
	# Onde a água chega na borda, ela cai em cascata.
	for s in range(SECTORS):
		var p = polar(RINGS,s)*1.03
		var last = RINGS*SECTORS+s
		verts.append(Vector3(p.x,water_level()-2.6,p.y))
		colors.append(Color(0.25,1,0))
		dry.append(dry[last])
	grid_mesh(RINGS+2,verts,colors,mat,func(q): return dry[q[0]]+dry[q[1]]+dry[q[2]]+dry[q[3]]==4)
	if lava:
		var light = OmniLight3D.new()
		light.position = Vector3(1.7,0.5,1.7)
		light.light_color = Color("#ff8a3a")
		light.light_energy = 0.8
		light.omni_range = 2.4
		add_child(light)
		obstacles.append({"p":Vector2(1.7,1.7),"r":1.05})
		for k in range(LAVA.size()-1):
			var far = LAVA[k].distance_to(LAVA[k+1])
			for i in range(1,ceili(far/0.35)+1):
				var q = LAVA[k].lerp(LAVA[k+1],i*0.35/far)
				if inside(q,1.0):
					obstacles.append({"p":q,"r":0.62,"h":0.5})

# ---------------------------------------------------------------- cenário

func on_ground(p: Vector2, dy: float = 0.0) -> Vector3:
	return Vector3(p.x,height(p)+dy,p.y)

# Pontos espalhados que respeitam altura, inclinação, caminho livre e distância.
func scatter(count: int, low: float, high: float, gap: float, max_steep: float = 0.6, inner: float = 0.0, room: float = 0.08) -> Array:
	var found = []
	var taken = {}
	for attempt in range(count*24):
		if found.size() >= count:
			break
		var a = rng.randf()*TAU
		var p = Vector2.from_angle(a)*rim(a)*0.94*sqrt(rng.randf_range(pow(inner/RADIUS,2.0),1.0))
		var h = height(p)
		if h<low or h>high or p.distance_to(traits.bed)<0.8+room or steepness(p)>max_steep or low>0.2 and sandy(p)>0.45 or home.plan.p.distance_to(p)<home.plan.r+room or home.porch().distance_to(p)<room:
			continue
		var free = true
		for o in blocks_near(p):
			if p.distance_to(o.p) < o.r+room:
				free = false
				break
		if room>0.5:
			free = free and not on_trail(p)
			# Pista livre para atravessar os arcos voando.
			for o in playthings.list:
				if o.kind=="hoop" and p.distance_to(o.p)<2.8:
					free = false
		var key = Vector2i(floori(p.x/gap),floori(p.y/gap))
		for x in range(-1,2):
			for y in range(-1,2):
				var q = taken.get(key+Vector2i(x,y))
				if free and q!=null and p.distance_to(q)<gap:
					free = false
		if free:
			found.append(p)
			taken[key] = p
	return found

# Pedras, árvores e cristais: uma malha esculpida por tipo, muitas cópias.
func add_prop(mesh: String, at: Vector3, size: Vector3, turn: Vector3, col: Color, shine: Color = Color.BLACK) -> void:
	var key = mesh+shine.to_html()
	if not props.has(key):
		props[key] = {"mesh":mesh,"shine":shine,"list":[]}
	props[key].list.append([Transform3D(Basis.from_euler(turn).scaled_local(size),at),col])

func build_props() -> void:
	for key in props:
		var d = props[key]
		var multi = MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.use_colors = true
		multi.mesh = load("res://models/"+d.mesh+".res")
		multi.instance_count = d.list.size()
		for i in range(d.list.size()):
			multi.set_instance_transform(i,d.list[i][0])
			multi.set_instance_color(i,d.list[i][1])
		var node = MultiMeshInstance3D.new()
		node.multimesh = multi
		node.material_override = leafy(Color.WHITE,LEAFY[d.mesh][0],LEAFY[d.mesh][1]) if LEAFY.has(d.mesh) else clear_view(model.painted())
		if d.shine!=Color.BLACK:
			node.material_override.emission_enabled = true
			node.material_override.emission = d.shine
			node.material_override.emission_energy_multiplier = 0.45
			node.material_override.roughness = 0.25
			shines.append(node.material_override)
			for e in d.list:
				halos.append([e[0].origin+Vector3(0,0.05,0),e[0].basis.x.length()*1.5,d.shine.lightened(0.25)])
		add_child(node)
		if LEAFY.has(d.mesh):
			shade_for(node)

# Árvores e pinheiros se desfazem quando ficam entre a câmera e a criatura.
func leafy(col: Color, tall: float = 0.0, girth: float = 1.0) -> ShaderMaterial:
	if veil==null:
		veil = Shader.new()
		shade_mat.shader = Shader.new()
		shade_mat.shader.code = "shader_type spatial;"
		veil.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back;
uniform vec4 albedo : source_color = vec4(1.0);
uniform vec3 eye = vec3(0.0,50.0,0.0);
uniform vec3 pet = vec3(0.0);
uniform float tall = 0.0;
uniform float girth = 1.0;
varying float seen;
// A planta some inteira e aos poucos, sem pontilhado: mede quanto o tronco e a
// copa se aproximam da linha entre a câmera e a criatura.
void vertex(){
	vec3 line = pet-eye;
	float size = length(MODEL_MATRIX[0].xyz)*girth;
	seen = 1.0;
	for (int i=0;i<4;i++){
		vec3 at = (MODEL_MATRIX*vec4(0.0,tall*float(i)/3.0,0.0,1.0)).xyz;
		float t = dot(at-eye,line)/dot(line,line);
		float off = length(at-(eye+line*clamp(t,0.0,1.0)));
		float hides = (1.0-smoothstep(size+0.25,size+1.15,off))*(1.0-smoothstep(0.86,0.96,t));
		hides = max(hides,1.0-smoothstep(size+1.4,size+3.4,length(at-eye)));
		seen = min(seen,1.0-hides);
	}
}
void fragment(){
	if (seen<0.02) discard;
	ALBEDO = COLOR.rgb*albedo.rgb;
	ROUGHNESS = 0.85;
	ALPHA = seen;
}
"""
	var mat = ShaderMaterial.new()
	mat.shader = veil
	mat.set_shader_parameter("albedo",col)
	mat.set_shader_parameter("tall",tall)
	mat.set_shader_parameter("girth",girth)
	veils.append(mat)
	return mat

# Material translúcido não faz sombra; um dublê invisível faz por ele.
func shade_for(node: GeometryInstance3D) -> void:
	var twin = MultiMeshInstance3D.new() if node is MultiMeshInstance3D else MeshInstance3D.new()
	if node is MultiMeshInstance3D:
		twin.multimesh = node.multimesh
	else:
		twin.mesh = node.mesh
	twin.material_override = shade_mat
	twin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(twin)

func clear_view(mat: StandardMaterial3D) -> StandardMaterial3D:
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
	mat.distance_fade_min_distance = 2.6
	mat.distance_fade_max_distance = 5.0
	return mat

func prop_node(parent: Node3D, mesh: String, col: Color) -> MeshInstance3D:
	var item = MeshInstance3D.new()
	item.mesh = load("res://models/"+mesh+".res")
	if LEAFY.has(mesh):
		item.material_override = leafy(col,LEAFY[mesh][0],LEAFY[mesh][1])
		shade_for(item)
	else:
		item.material_override = clear_view(model.painted())
		item.material_override.albedo_color = col
	parent.add_child(item)
	return item

func many(mesh: Mesh, mat: Material, points: Array, tints: Array, low: float, high: float, lift: float = 0.0) -> void:
	var tiles = {}
	for p in points:
		var key = Vector2i(floori((p.x+4.0)/8.0),floori((p.y+4.0)/8.0))
		if not tiles.has(key):
			tiles[key] = []
		tiles[key].append(p)
	for key in tiles:
		var multi = MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.use_colors = true
		multi.mesh = mesh
		multi.instance_count = tiles[key].size()
		for i in range(tiles[key].size()):
			var size = rng.randf_range(low,high)
			multi.set_instance_transform(i,Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*size),on_ground(tiles[key][i],lift)))
			multi.set_instance_color(i,tints[rng.randi()%tints.size()])
		var node = MultiMeshInstance3D.new()
		node.multimesh = multi
		node.material_override = mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)

# Folhas curvas de verdade; o vento e o passo do bichinho as dobram no shader.
# UV.y: 0 na base, 1 na ponta. UV.x: 0 folha/pétala, 1 caule, 0.5 miolo.
func tuft_mesh(blades: int, tall: float, wide: float) -> Mesh:
	var tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(blades):
		var a = float(i)*2.39996
		var out = Vector3(cos(a),0,sin(a))
		var side = Vector3(-sin(a),0,cos(a))
		var high = tall*(0.72+0.28*absf(sin(i*1.9)))
		var bend = 0.10+0.34*float(i)/blades
		var line = []
		for k in range(4):
			var t = float(k)/3.0
			var mid = out*(wide*0.8+bend*high*t*t*1.3)+Vector3(0,high*(t-0.22*bend*t*t)-0.03,0)
			var half = side*wide*(1.0-t*t)*1.15
			line.append([mid-half,mid+half,t])
		for k in range(3):
			for v in [[k,0],[k+1,0],[k,1],[k,1],[k+1,0],[k+1,1]]:
				tool.set_normal((Vector3.UP*1.6+out).normalized())
				tool.set_uv(Vector2(0,line[v[0]][2]))
				tool.add_vertex(line[v[0]][v[1]])
	return tool.commit()

func reed_mesh() -> Mesh:
	var tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# [raio de baixo, de cima, altura inicial, final, tipo no shader]
	for d in [[0.020,0.012,-0.05,0.88,0.0],[0.040,0.036,0.62,0.84,0.4]]:
		for i in range(6):
			var a = float(i)*TAU/6.0
			var b = float(i+1)*TAU/6.0
			var u = Vector3(cos(a),0,sin(a))
			var v = Vector3(cos(b),0,sin(b))
			var quad = [u*d[0]+Vector3.UP*d[2],v*d[0]+Vector3.UP*d[2],u*d[1]+Vector3.UP*d[3],v*d[1]+Vector3.UP*d[3]]
			for k in [0,2,1,1,2,3]:
				tool.set_normal(((u+v)*0.5+Vector3.UP*0.3).normalized())
				tool.set_uv(Vector2(d[4],0.6))
				tool.add_vertex(quad[k])
	return tool.commit()

func flower_mesh() -> Mesh:
	var tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var add = func(p: Vector3, q: Vector3, c: Vector3, kind: float, high: float):
		for v in [p,q,c]:
			tool.set_normal(Vector3(v.x,0.8,v.z).normalized())
			tool.set_uv(Vector2(kind,high))
			tool.set_uv2(Vector2(1.0 if kind<0.1 and Vector2(v.x,v.z).length()>0.05 else 0.0,0.0))
			tool.add_vertex(v)
	# O caule começa abaixo do chão, para nunca flutuar em ladeira.
	for a in [0.0,PI*0.5]:
		var w = Vector3(cos(a),0,sin(a))*0.011
		add.call(Vector3(0,-0.08,0)-w,Vector3(0,-0.08,0)+w,Vector3(0,0.17,0)+w,1.0,0.2)
		add.call(Vector3(0,-0.08,0)-w,Vector3(0,0.17,0)+w,Vector3(0,0.17,0)-w,1.0,0.2)
	for i in range(6):
		var a = float(i)*TAU/6.0
		var tip = Vector3(cos(a)*0.105,0.195,sin(a)*0.105)
		var l = Vector3(cos(a-0.42)*0.070,0.182,sin(a-0.42)*0.070)
		var g = Vector3(cos(a+0.42)*0.070,0.182,sin(a+0.42)*0.070)
		add.call(Vector3(0,0.165,0),l,tip,0.0,0.9)
		add.call(Vector3(0,0.165,0),tip,g,0.0,0.9)
	for i in range(6):
		var a = float(i)*TAU/6.0
		var b = float(i+1)*TAU/6.0
		add.call(Vector3(cos(a)*0.034,0.182,sin(a)*0.034),Vector3(cos(b)*0.034,0.182,sin(b)*0.034),Vector3(0,0.205,0),0.5,0.9)
	return tool.commit()

func meadow() -> ShaderMaterial:
	if grass:
		return grass
	var shader = Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform vec3 walker = vec3(99.0);
uniform float wind = 1.0;
uniform float girth = 0.5;
uniform float night = 0.0;
varying vec4 tint;
void vertex(){
	tint = COLOR;
	// UV2 marca a ponta das pétalas: à noite elas se fecham num botão.
	float shut = UV2.x*night;
	VERTEX.xz *= 1.0-0.72*shut;
	VERTEX.y += 0.075*shut;
	vec3 at = MODEL_MATRIX[3].xyz;
	vec3 w = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	float high = max(w.y-at.y,0.0);
	float gust = sin(at.x*0.9+TIME*1.5)*0.6+sin(at.z*1.7+TIME*2.6+at.x)*0.4;
	vec2 push = vec2(gust,gust*0.45)*0.20*wind;
	vec2 away = at.xz-walker.xz;
	float near = (1.0-smoothstep(girth*0.7,girth*1.7,length(away)))*step(abs(at.y-walker.y),0.6);
	push += normalize(away+vec2(0.001))*near*1.25;
	w.xz += push*high;
	w.y -= near*high*0.70;
	VERTEX = (inverse(MODEL_MATRIX)*vec4(w,1.0)).xyz;
}
void fragment(){
	vec3 leaf = tint.rgb*mix(0.62,1.35,UV.y);
	vec3 c = UV.x>0.75 ? vec3(0.16,0.36,0.14) : (UV.x>0.45 ? vec3(0.95,0.62,0.12) : (UV.x>0.25 ? vec3(0.42,0.22,0.13) : leaf));
	ALBEDO = c;
	ROUGHNESS = 1.0;
	if(!FRONT_FACING) NORMAL = -NORMAL;
}
"""
	grass = ShaderMaterial.new()
	grass.shader = shader
	grass.set_shader_parameter("girth",traits.body)
	return grass

func tinted() -> StandardMaterial3D:
	return model.painted()

func plants(greens: Array, flowers: Array, low: float, high: float, grass_count: int, flower_count: int) -> void:
	many(tuft_mesh(8,0.24,0.020),meadow(),scatter(grass_count,low,high,0.13),linear(greens),0.65,1.35)
	many(flower_mesh(),meadow(),scatter(flower_count,low,high,0.2),linear(linear(flowers)),0.9,1.6)

# Mesmo contraste do chão: neste modo gráfico as cores por vértice saem claras.
func linear(cols: Array) -> Array:
	return cols.map(func(c): return Color(pow(c.r,1.5),pow(c.g,1.5),pow(c.b,1.5)))

func stone(p: Vector2, size: float, col: Color, solid: bool = true) -> void:
	var kind = ["rock_a","rock_b","rock_c"][rng.randi()%3]
	add_prop(kind,on_ground(p,-0.05*size),Vector3.ONE*size*rng.randf_range(0.92,1.08),Vector3(0,rng.randf()*TAU,0),col.lightened(rng.randf()*0.08))
	if solid and size>0.3:
		obstacles.append({"p":p,"r":size*0.54,"h":size*(1.05 if kind=="rock_c" else 0.7)})

func tree(p: Vector2, tall: float, bark: Color, leaves: Color, crown: float) -> void:
	# Copa alta o bastante para o bichinho passar por baixo.
	tall = maxf(tall*1.5,1.40+0.5*crown)
	var turn = Vector3(0,rng.randf()*TAU,0)
	add_prop("trunk",on_ground(p,-0.03),Vector3(crown,tall/1.72,crown),turn,bark.lightened(0.12))
	add_prop("crown",on_ground(p,tall+0.28*crown),Vector3(1.0,0.92,1.0)*crown*1.02,turn,leaves)
	obstacles.append({"p":p,"r":0.24*crown,"h":tall+1.1*crown,"veil":true})

func pine(p: Vector2, size: float, col: Color) -> void:
	add_prop("pine",on_ground(p,-0.03),Vector3(1.0,1.12,1.0)*size,Vector3(0,rng.randf()*TAU,0),col)
	obstacles.append({"p":p,"r":0.44*size,"h":1.75*size,"veil":true})

func crystal(p: Vector2, size: float, warm: bool) -> void:
	add_prop("crystal",on_ground(p,-0.03),Vector3.ONE*size*1.15,Vector3(0,rng.randf()*TAU,0),Color("#ffc27a") if warm else Color("#b795ff"),Color("#ff7a30") if warm else Color("#7a4dff"))
	obstacles.append({"p":p,"r":0.30*size,"h":size*1.1})

func big_mushroom(p: Vector2, size: float, col: Color, lean: float) -> void:
	var root = model.pivot(self,on_ground(p,-0.04))
	root.rotation = Vector3(0,rng.randf()*TAU,lean)
	var foot = model.lumpy(root,Vector3(0,size*0.45,0),Vector3(0.26,1.0,0.26)*size,Color("#eadff0"),Color("#cbbbe0"),Vector3.ZERO,0.02,6.0)
	var keep = model.accent
	model.accent = col
	var cap = model.wavy_cap(root,Vector3(0,size*0.82,0),size*0.52,size*0.40,Vector3.ZERO,rng.randf()*TAU,11)
	foot.set_meta("shroom",true)
	cap.get_child(0).set_meta("shroom",true)
	halos.append([on_ground(p,0.05),size*1.25,col.lightened(0.15)])
	model.accent = keep
	# Chapéu baixo bloqueia inteiro; o alto, só o pé.
	obstacles.append({"p":p,"r":0.2*size if size>1.7 else 0.54*size,"h":size*1.2,"cap":size*0.52})

func decorate_spore() -> void:
	big_mushroom(Vector2(4.75,-1.15),0.95,Color("#d9408f"),0.05)
	big_mushroom(Vector2(0.15,-0.75),0.75,Color("#a95fd0"),0.05)
	for d in [[Vector2(-7.8,-8.0),2.6,"#d9408f"],[Vector2(-9.0,-6.6),1.9,"#a95fd0"],[Vector2(-6.2,-9.0),1.8,"#4aa7c9"],[Vector2(8.8,-6.9),2.2,"#4aa7c9"],[Vector2(7.4,-8.2),1.8,"#d9408f"],[Vector2(-7.8,8.2),1.9,"#e8794a"]]:
		big_mushroom(d[0],d[1],Color(d[2]),rng.randf_range(-0.07,0.07))
	# Praia: palmeiras, estrelas-do-mar e corais no raso.
	for d in [[Vector2(-3.7,6.9),1.25,0.4],[Vector2(4.6,6.1),1.35,2.6],[Vector2(5.0,8.6),1.1,1.4],[Vector2(-1.3,8.3),1.2,1.0],[Vector2(-1.5,-5.0),1.2,2.4],[Vector2(4.2,-6.9),1.3,0.6]]:
		add_prop("palm",on_ground(d[0],-0.05),Vector3.ONE*d[1],Vector3(0,d[2],0),Color.WHITE)
		obstacles.append({"p":d[0],"r":0.20,"h":2.2,"veil":true})
	for p in [Vector2(-0.9,5.9),Vector2(1.6,7.4),Vector2(3.5,5.4),Vector2(-2.2,7.6),Vector2(0.5,-2.95),Vector2(3.6,-4.6)]:
		add_prop("star",on_ground(p,0.01),Vector3.ONE*rng.randf_range(0.8,1.2),Vector3(0,rng.randf()*TAU,0),[Color.WHITE,Color("#ffd7e6"),Color("#fff0a8")][rng.randi()%3])
	for p in scatter(46,-1.6,-0.55,0.75,9.0):
		add_prop("coral",on_ground(p,-0.04),Vector3.ONE*rng.randf_range(0.45,0.85),Vector3(0,rng.randf()*TAU,0),[Color("#ff8fa6"),Color("#ffb867"),Color("#c79bf0"),Color("#ff7a6b"),Color("#8fe0c0")][rng.randi()%5])
	for p in scatter(13,0.28,1.6,2.3,0.6,0.0,1.25):
		tree(p,rng.randf_range(1.0,1.4),Color("#8a5a60"),[Color("#f0b84e"),Color("#e89a48"),Color("#f5cf62")][rng.randi()%3],rng.randf_range(0.85,1.15))
	for p in scatter(15,0.28,1.8,1.8,0.7,0.0,1.25):
		big_mushroom(p,rng.randf_range(0.55,1.25),[Color("#d9408f"),Color("#a95fd0"),Color("#4aa7c9"),Color("#e8794a")][rng.randi()%4],rng.randf_range(-0.12,0.12))
	for p in scatter(22,0.05,1.8,1.4,0.8,0.0,1.15):
		stone(p,rng.randf_range(0.35,0.95),Color("#b3a8bd"))
	plants([Color("#5f9360"),Color("#83ad5c"),Color("#4f8a6f")],[Color("#f2a4cf"),Color("#fff0c0"),Color("#a9a2f0"),Color("#ff9f8a")],0.27,1.9,1150,240)
	var pebble = SphereMesh.new()
	pebble.radius = 0.06
	pebble.height = 0.07
	pebble.radial_segments = 8
	pebble.rings = 4
	many(pebble,tinted(),scatter(90,0.02,0.16,0.2),[Color("#fff4e0"),Color("#e7b7a4"),Color("#c9b9d6")],0.5,1.1)
	# Juncos na margem, que se abrem quando alguém passa, e vitórias-régias.
	var reeds = []
	for p in scatter(60,-0.25,0.05,0.35,9.0):
		if p.y > 4.0 and absf(p.x)<4.5:
			continue
		for k in range(3):
			reeds.append(p+Vector2(rng.randf_range(-0.14,0.14),rng.randf_range(-0.14,0.14)))
	many(reed_mesh(),meadow(),reeds,linear([Color("#5f9b62"),Color("#6fa861"),Color("#548f66")]),0.75,1.15)
	for p in scatter(34,-1.0,-0.42,0.62,9.0):
		var pad = MeshInstance3D.new()
		var disc = CylinderMesh.new()
		disc.top_radius = rng.randf_range(0.19,0.29)
		disc.bottom_radius = disc.top_radius*0.9
		disc.height = 0.03
		disc.radial_segments = 18
		pad.mesh = disc
		pad.material_override = model.material(Color("#5fae74"))
		add_child(pad)
		pad.position = Vector3(p.x,0.02,p.y)
		pads.append(pad)
		if rng.randf()<0.6:
			for i in range(6):
				var a = float(i)*TAU/6.0
				model.ellipsoid(pad,Vector3(cos(a)*0.06,0.07,sin(a)*0.06),Vector3(0.10,0.05,0.06),Color("#ffd0e4"),Vector3(0,-a,0.5))
	add_butterflies([Color("#ffd257"),Color("#ff9ab8"),Color("#a7c8ff"),Color("#ffd257"),Color("#c9f0a0"),Color("#ff9ab8")])
	spots = [["foi até a ilhota",Vector2(4.0,-0.2),""],["saiu para tomar sol na prainha",Vector2(1.4,5.6),""],["subiu a colina dos cogumelos",Vector2(-6.6,-6.7),""],["foi ver a cachoeira do leste",Vector2(8.7,5.9),"dive"],["foi ver a cachoeira do norte",Vector2(3.7,-9.6),"dive"],["mergulhou no fundo do lago",Vector2(2.2,1.2),"dive"],["foi passear do outro lado do rio",Vector2(-10.2,0.6),""]]

func decorate_ember() -> void:
	for d in [[Vector2(-3.7,-0.7),0.95],[Vector2(-3.2,-1.5),0.75],[Vector2(3.7,0.6),0.8],[Vector2(0.7,3.8),0.7]]:
		pine(d[0],d[1],Color("#c9743f"))
	for d in [[Vector2(-1.7,3.4),0.6],[Vector2(-1.2,3.7),0.35],[Vector2(3.1,1.7),0.55],[Vector2(2.9,2.4),0.35],[Vector2(0.55,2.4),0.36],[Vector2(-3.75,0.35),0.5]]:
		stone(d[0],d[1],Color("#80606a"))
	for d in [[Vector2(-6.3,-1.2),1.2],[Vector2(-6.6,0.1),0.9],[Vector2(1.6,-6.2),1.0],[Vector2(6.6,0.6),1.1],[Vector2(6.3,2.0),0.8],[Vector2(-2.6,6.3),0.9],[Vector2(6.2,4.0),0.9]]:
		pine(d[0],d[1],[Color("#c9743f"),Color("#b85a3c"),Color("#d98f45")][rng.randi()%3])
	for d in [[Vector2(-6.2,3.6),0.8],[Vector2(-5.6,4.3),0.5],[Vector2(5.4,-1.2),0.7],[Vector2(1.9,5.4),0.6],[Vector2(-0.6,6.4),0.6],[Vector2(-1.7,-5.6),0.7]]:
		stone(d[0],d[1],Color("#80606a"))
	# Ruínas antigas: colunas em volta do altar.
	for i in range(6):
		var a = float(i)*TAU/6.0+0.35
		var q = Vector2(5.2,0.4)+Vector2.from_angle(a)*1.15
		var tall = [1.35,0.55,1.1,1.35,0.4,0.9][i]
		var post = model.cone(self,on_ground(q,tall*0.5),0.15,tall,Color("#b7a6a6"),Vector3(0,0,0.03*(i%3)))
		post.mesh.top_radius = 0.13
		model.lumpy(self,on_ground(q,0.05),Vector3(0.44,0.18,0.44),Color("#9b8a90"),Color("#83727c"),Vector3.ZERO,0.02,6.0)
		if tall>1.0:
			model.lumpy(self,on_ground(q,tall),Vector3(0.40,0.16,0.40),Color("#c6b6b2"),Color("#9b8a90"),Vector3.ZERO,0.02,6.0)
		obstacles.append({"p":q,"r":0.20,"h":tall+0.1})
	# Toca de pedra ao pé da montanha.
	var den: Vector2 = Vector2(-3.05,0.55)
	for i in range(7):
		var a = PI*float(i)/6.0
		model.lumpy(self,on_ground(den,0.0)+Vector3(cos(a)*0.52,sin(a)*0.62,0.0),Vector3(0.36,0.34,0.62),Color("#8d6872"),Color("#6a4a58"),Vector3(0,0,a),0.05,5.0)
	var hole = model.ellipsoid(self,on_ground(den,0.18)+Vector3(0,0,-0.02),Vector3(0.92,1.0,0.34),Color("#1d1220"))
	hole.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	obstacles.append({"p":den,"r":0.5,"h":1.0})
	for d in [[Vector2(2.75,1.05),0.8,true],[Vector2(0.75,1.15),0.6,true],[Vector2(-2.2,-0.75),0.7,false],[Vector2(1.0,-3.6),0.9,false],[Vector2(3.7,-2.2),0.7,true],[Vector2(-3.4,-4.9),1.1,false],[Vector2(-6.4,2.2),0.9,false],[Vector2(6.9,-2.6),1.0,false],[Vector2(2.5,4.7),0.9,true],[Vector2(6.2,5.2),0.8,true]]:
		crystal(d[0],d[1],d[2])
	for p in scatter(14,0.05,1.2,2.4,0.6,7.2,1.2):
		crystal(p,rng.randf_range(0.8,1.6),rng.randf()<0.4)
	for p in scatter(26,0.05,1.2,1.7,0.6,7.0,1.1):
		pine(p,rng.randf_range(0.9,1.5),[Color("#d07c44"),Color("#bd6240"),Color("#dc974c")][rng.randi()%3])
	for p in scatter(20,0.05,1.2,1.5,0.7,6.8,1.1):
		stone(p,rng.randf_range(0.4,1.2),Color("#92727c"))
	# Gêiseres: de tempos em tempos, um jato de vapor.
	for p in [Vector2(-3.4,-2.2),Vector2(6.4,-1.6),Vector2(-8.2,6.6),Vector2(3.0,-10.0)]:
		for k in range(6):
			var a = k*TAU/6.0
			model.ellipsoid(self,on_ground(p+Vector2.from_angle(a)*0.20,0.03),Vector3(0.24,0.20,0.20),Color("#a98a86").lightened(0.05*(k%3)),Vector3(0,-a,0))
		obstacles.append({"p":p,"r":0.32,"h":0.3})
		var jet = spray([Color("#fff4ea"),Color("#ffe0cc"),Color("#ffffff")],34,1.5,0.13)
		jet.position = on_ground(p,0.12)
		jet.direction = Vector3.UP
		jet.spread = 6
		jet.gravity = Vector3(0.2,-1.1,0)
		jet.initial_velocity_min = 1.8
		jet.initial_velocity_max = 2.9
		geysers.append({"jet":jet,"p":p,"wait":rng.randf_range(3.0,16.0)})
	# Fumaça do vulcão.
	var smoke = spray([Color("#8a6a72"),Color("#a88a90"),Color("#d8c4c4")],26,6.0,0.34)
	smoke.position = Vector3(-7.0,4.4,-7.0)
	smoke.direction = Vector3.UP
	smoke.spread = 9
	smoke.gravity = Vector3(0.12,0.10,0)
	smoke.initial_velocity_min = 0.5
	smoke.initial_velocity_max = 0.9
	smoke.preprocess = 6.0
	smoke.emitting = true
	for m in MESAS:
		perches.append(m[0])
	perches.append_array([Vector2(-0.3,-1.2),Vector2(4.6,-4.0),Vector2(8.8,-7.0),Vector2(2.6,-0.9)])
	plants([Color("#c99a4c"),Color("#a9824a"),Color("#d0703f")],[Color("#ffcf6a"),Color("#ff8a5c"),Color("#ffe9c9")],0.05,2.4,900,170)
	var sparks = CPUParticles3D.new()
	var dot = SphereMesh.new()
	dot.radius = 0.02
	dot.height = 0.04
	dot.radial_segments = 6
	dot.rings = 3
	dot.material = flat(Color("#ffc05a"))
	sparks.mesh = dot
	sparks.amount = 22
	sparks.lifetime = 4.0
	sparks.preprocess = 4.0
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = 0.7
	sparks.direction = Vector3.UP
	sparks.spread = 25
	sparks.gravity = Vector3(0,0.12,0)
	sparks.initial_velocity_min = 0.2
	sparks.initial_velocity_max = 0.5
	sparks.position = Vector3(1.7,0,1.7)
	add_child(sparks)
	spots = [["voou até o topo da montanha",Vector2(-0.3,-1.2),""],["está esquentando as patinhas na lava",Vector2(0.55,1.75),""],["foi vigiar do morrinho",Vector2(2.6,-0.9),""],["foi ver se a toca está arrumada",Vector2(-3.2,-6.0),""],["foi explorar as ruínas",Vector2(5.2,1.0),""],["voou até o pico do leste",Vector2(4.6,-4.0),""],["foi ver a cascata de lava",Vector2(3.6,9.6),""],["foi espiar o vulcão",Vector2(-3.2,-8.4),""],["foi passear no vale do sul",Vector2(-2.0,9.4),""],["foi beber água quentinha",Vector2(-4.0,2.4),""]]

func decorate_moss() -> void:
	# A árvore ancestral.
	var old = Vector2(-1.7,-2.3)
	var root = model.pivot(self,on_ground(old,-0.05))
	var bole = model.lumpy(root,Vector3(0,0.85,0),Vector3(0.95,2.3,0.9),Color("#8a6650"),Color("#6d4c42"),Vector3.ZERO,0.10,3.0)
	bole.material_override = leafy(Color.WHITE,1.0,0.50)
	shade_for(bole)
	for i in range(6):
		var a = float(i)*TAU/6.0+0.3
		model.lumpy(root,Vector3(cos(a)*0.55,0.08,sin(a)*0.55),Vector3(0.8,0.30,0.30),Color("#8a6650"),Color("#6d4c42"),Vector3(0,-a,-0.35),0.04,5.0)
	for d in [[Vector3(0,2.55,0),1.9],[Vector3(0.85,2.15,0.35),1.35],[Vector3(-0.85,2.2,0.25),1.4],[Vector3(0.1,2.1,0.85),1.25],[Vector3(0,2.2,-0.8),1.4]]:
		var c = Color("#5fa257").lightened(0.06*(d[0].y-2.1)*3.0)
		var top = model.lumpy(root,d[0],Vector3(1,0.72,1)*d[1],c,Color("#3f7d52"),Vector3.ZERO,0.15,3.2)
		top.material_override = leafy(Color.WHITE,0.0,0.8*d[1])
		shade_for(top)
	obstacles.append({"p":old,"r":0.85,"h":3.2})
	# Círculo de pedras na clareira.
	for i in range(7):
		var a = float(i)*TAU/7.0
		var q = Vector2(-4.7,4.4)+Vector2.from_angle(a)*1.62
		var tall = 0.5+0.25*sin(i*2.1)
		model.lumpy(self,on_ground(q,tall*0.45),Vector3(0.34,tall,0.24),Color("#a3ab9a"),Color("#7f8a7c"),Vector3(0,-a,0),0.04,4.0)
		obstacles.append({"p":q,"r":0.18})
	# Cerquinha da horta.
	for i in range(9):
		var q = Vector2(3.1+i*0.34,5.35-0.02*i*i)
		model.cone(self,on_ground(q,0.17),0.045,0.40,Color("#a9805c"),Vector3.ZERO)
		obstacles.append({"p":q,"r":0.10,"h":0.4})
		if i<8:
			model.ellipsoid(self,on_ground(q+Vector2(0.17,0),0.24),Vector3(0.40,0.05,0.04),Color("#c39a70"))
	big_mushroom(Vector2(-0.45,-1.9),0.62,Color("#e07a4a"),0.08)
	big_mushroom(Vector2(-2.85,-1.75),0.5,Color("#e0a24a"),-0.1)
	big_mushroom(Vector2(2.4,2.7),0.55,Color("#e07a4a"),0.1)
	for d in [[Vector2(0.9,3.3),0.55],[Vector2(1.35,3.45),0.32],[Vector2(-1.7,3.0),0.4],[Vector2(0.9,-3.2),0.5]]:
		stone(d[0],d[1],Color("#8f9a86"))
	# Pedrinhas para atravessar o riacho.
	for k in range(3):
		var q = Vector2(-0.95+0.17*k,0.05+0.27*k)
		model.lumpy(self,Vector3(q.x,0.0,q.y),Vector3(0.36,0.20,0.32),Color("#a7ab9c"),Color("#868b80"),Vector3.ZERO,0.03,6.0)
	# Bambuzal de onde o Musgo tira a casa.
	for p in [Vector2(4.4,-8.0),Vector2(5.2,-7.2),Vector2(-1.9,-8.7),Vector2(-2.9,-8.2),Vector2(-0.9,-9.8),Vector2(3.4,-9.4)]:
		home.plant_bamboo(p,rng.randf_range(0.95,1.25))
	# Mata fechada em volta, além das árvores vivas.
	for p in scatter(30,0.14,2.4,1.7,0.8,7.6,1.15):
		var pink = p.x>5.0 and p.y<-3.0
		tree(p,rng.randf_range(1.0,1.6),Color("#8f6a55"),[Color("#f0a8c4"),Color("#f7bcd2")][rng.randi()%2] if pink else [Color("#5aa35a"),Color("#6fae58"),Color("#4f9a63"),Color("#86b84f")][rng.randi()%4],rng.randf_range(0.8,1.3))
	for p in scatter(16,0.14,2.0,1.6,0.8,6.5,1.15):
		stone(p,rng.randf_range(0.35,0.95),Color("#9aa591"))
	for p in scatter(14,0.14,2.0,1.5,0.7,5.0,1.1):
		big_mushroom(p,rng.randf_range(0.45,0.8),[Color("#e07a4a"),Color("#e0a24a")][rng.randi()%2],rng.randf_range(-0.1,0.1))
	many(tuft_mesh(11,0.46,0.040),meadow(),scatter(170,0.12,2.2,0.35),linear([Color("#3f8a52"),Color("#5ba057"),Color("#2f7a5a")]),0.7,1.3)
	plants([Color("#5f9a4c"),Color("#7fb353"),Color("#4b8a55")],[Color("#fff3d0"),Color("#c4a8f5"),Color("#ffd66b")],0.12,2.2,1250,280)
	add_butterflies([Color("#ffb0c8"),Color("#b0e0ff"),Color("#fff3b0"),Color("#c9f59a"),Color("#ffd2a0"),Color("#e2c6ff")])
	spots = [["foi abraçar a árvore ancestral",Vector2(-0.85,-1.45),""],["está ouvindo o riacho",Vector2(0.7,0.85),""],["foi cheirar as flores",Vector2(1.9,1.9),""],["achou uma sombra boa",Vector2(-2.6,-0.5),""],["foi ao círculo de pedras",Vector2(-3.7,4.0),""],["foi ver as cerejeiras",Vector2(6.6,-5.2),""],["foi conhecer o lago da mata",Vector2(6.2,4.9),""],["entrou na mata fechada",Vector2(-7.4,-4.4),""],["está molhando as patinhas",Vector2(-4.2,1.2),""],["está contando cogumelos",Vector2(1.8,2.5),""]]

func ice_spire(p: Vector2, size: float, col: Color) -> void:
	add_prop("crystal",on_ground(p,-0.03),Vector3(1.0,1.25,1.0)*size,Vector3(0,rng.randf()*TAU,0),col,Color("#2f7ff5"))
	obstacles.append({"p":p,"r":0.32*size,"h":size*1.3})

func snowy_pine(p: Vector2, size: float) -> void:
	add_prop("snowpine",on_ground(p,-0.03),Vector3(1.0,1.15,1.0)*size,Vector3(0,rng.randf()*TAU,0),Color.WHITE.darkened(rng.randf()*0.08))
	obstacles.append({"p":p,"r":0.44*size,"h":1.8*size,"veil":true})

# Pedra antiga com uma runa acesa: a mesma escrita que a Foxy tem no corpo.
func rune_stone(p: Vector2, tall: float, sign_of: int, toward: Vector2) -> void:
	var root = model.pivot(self,on_ground(p,-0.05))
	root.rotation.y = atan2(toward.x-p.x,toward.y-p.y)
	model.lumpy(root,Vector3(0,tall*0.5,0),Vector3(0.52,tall*1.08,0.36),Color("#8296bd"),Color("#5f74a4"),Vector3.ZERO,0.035,4.0)
	model.ellipsoid(root,Vector3(0,tall*0.99,0),Vector3(0.46,0.16,0.34),Color("#d3e2f3"))
	var lines = [[[-0.10,0.0,0.0,0.30],[0.10,0.0,0.0,0.30],[0.0,-0.24,0.0,0.30]],[[-0.11,0.12,0.0,0.26],[0.11,0.12,0.0,0.26],[-0.11,0.12,0.0,-0.02],[0.11,0.12,0.0,-0.02],[0.0,-0.02,0.0,-0.24]],[[0.0,-0.24,0.0,0.26],[0.0,0.10,0.12,0.22],[0.0,-0.04,0.12,0.08],[0.0,0.10,-0.12,0.22]]][sign_of%3]
	var ink = flat(Color("#8fdcff"))
	for l in lines:
		var a = Vector3(l[0],l[1],0)
		var b = Vector3(l[2],l[3],0)
		var bar = model.ellipsoid(root,(a+b)*0.5+Vector3(0,tall*0.56,0.185),Vector3(0.050,a.distance_to(b)*1.12,0.045),Color.WHITE)
		bar.rotation.z = -atan2(b.x-a.x,b.y-a.y)
		bar.material_override = ink
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inks.append(ink)
	halos.append([on_ground(p,0.05),0.9,Color("#5fc4ff")])
	obstacles.append({"p":p,"r":0.28,"h":tall})

func decorate_frost() -> void:
	spots = [["foi ao mirante ver o vale",Vector2(-7.2,4.6),""],["está olhando o próprio reflexo no gelo",Vector2(1.2,0.6),""],["foi cheirar os pinheiros",Vector2(-3.9,-1.6),""],["subiu o morro nevado do leste",Vector2(7.6,-5.0),""],["foi ver a cascata congelada",Vector2(8.7,6.4),""],["achou frutinhas de inverno",Vector2(4.6,5.6),""],["foi escutar o vento entre as agulhas de gelo",Vector2(3.7,-6.3),""]]
	# Agulhas de gelo abraçando a geleira.
	for d in [[Vector2(-4.5,-8.3),1.9],[Vector2(3.1,-8.8),2.1],[Vector2(-3.4,-9.9),1.4],[Vector2(4.3,-7.4),1.2],[Vector2(-5.2,-6.8),1.1],[Vector2(1.6,-10.3),1.5]]:
		ice_spire(d[0],d[1],Color("#9fd4ff"))
	# Mirante: um círculo de pedras rúnicas, onde ela vê a aurora.
	var watch = Vector2(-7.4,4.6)
	for i in range(5):
		rune_stone(watch+Vector2.from_angle(PI*0.72+i*PI*0.33)*1.65,0.85+0.22*sin(i*2.3),i,watch)
	for d in [[Vector2(-4.6,-2.6),1.3],[Vector2(-5.5,-1.5),1.0],[Vector2(-5.7,-3.5),1.5],[Vector2(6.9,-2.4),1.3],[Vector2(6.0,-3.5),1.0],[Vector2(3.4,6.6),1.2],[Vector2(-2.4,7.4),1.1]]:
		snowy_pine(d[0],d[1])
	for p in scatter(30,0.16,2.6,1.6,0.9,6.4,1.15):
		snowy_pine(p,rng.randf_range(0.95,1.75))
	for p in scatter(9,0.20,2.6,2.6,0.8,6.0,1.15):
		ice_spire(p,rng.randf_range(0.6,1.1),[Color("#9fd4ff"),Color("#b9c4ff"),Color("#a5ecf5")][rng.randi()%3])
	for p in scatter(12,0.16,2.2,1.9,0.7,4.8,1.15):
		stone(p,rng.randf_range(0.4,0.9),Color("#8fa2c6"))
	# Plantas que aguentam o frio: arbustos secos com frutinhas e capim gelado.
	for p in scatter(24,0.16,2.2,1.1,0.7,4.4,0.55):
		var size = rng.randf_range(0.75,1.15)
		add_prop("winterbush",on_ground(p,-0.02),Vector3.ONE*size,Vector3(0,rng.randf()*TAU,0),Color.WHITE)
		obstacles.append({"p":p,"r":0.24*size,"h":0.7*size})
	many(tuft_mesh(7,0.26,0.018),meadow(),scatter(330,0.24,2.2,0.28),linear([Color("#b9cbe0"),Color("#a6b4d8"),Color("#c9b9d4")]),0.6,1.2)

func add_butterflies(cols: Array) -> void:
	for col in cols:
		var fly = model.pivot(self,Vector3.ZERO)
		for side in [-1,1]:
			var wing = model.pivot(fly,Vector3.ZERO)
			var leaf = model.ellipsoid(wing,Vector3(side*0.07,0,0.02),Vector3(0.13,0.012,0.13),col)
			model.ellipsoid(wing,Vector3(side*0.05,0,-0.06),Vector3(0.09,0.012,0.09),col.darkened(0.08))
			leaf.material_override.emission_enabled = true
			leaf.material_override.emission = col
			leaf.material_override.emission_energy_multiplier = 0.35
		butterflies.append(fly)

# Junta o cenário parado em poucas malhas: centenas de peças viram uma ou duas
# chamadas de desenho, o que faz diferença no celular.
func bake_static() -> void:
	bake_group(false)
	bake_group(true)
	build_halos()

func bake_group(shroom: bool) -> void:
	var loose = pads+butterflies+dream+[model,playthings,forest,home]
	var verts = PackedVector3Array()
	var norms = PackedVector3Array()
	var cols = PackedColorArray()
	var index = PackedInt32Array()
	var done = []
	for child in get_children():
		if loose.has(child) or not child is Node3D or child is MultiMeshInstance3D:
			continue
		var parts = child.find_children("*","MeshInstance3D",true,false)
		if child is MeshInstance3D:
			parts.append(child)
		for item in parts:
			if item.has_meta("shroom")!=shroom:
				continue
			var mat = item.material_override
			if not mat is StandardMaterial3D or mat.emission_enabled or mat.shading_mode==BaseMaterial3D.SHADING_MODE_UNSHADED:
				continue
			var xf: Transform3D = item.transform
			var up = item.get_parent()
			while up!=self:
				xf = up.transform*xf
				up = up.get_parent()
			var a = item.mesh.surface_get_arrays(0) if item.mesh is ArrayMesh else item.mesh.get_mesh_arrays()
			var from = verts.size()
			var count = a[Mesh.ARRAY_VERTEX].size()
			verts.append_array(xf*a[Mesh.ARRAY_VERTEX])
			norms.append_array(Transform3D(xf.basis.inverse().transposed(),Vector3.ZERO)*a[Mesh.ARRAY_NORMAL])
			var tint = a[Mesh.ARRAY_COLOR]
			if tint==null or tint.is_empty() or not mat.vertex_color_use_as_albedo:
				tint = PackedColorArray()
				tint.resize(count)
				tint.fill(mat.albedo_color)
			cols.append_array(tint)
			var order: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			for k in range(order.size()):
				order[k] += from
			index.append_array(order)
			done.append(item)
	if verts.is_empty():
		return
	for k in range(norms.size()):
		norms[k] = norms[k].normalized()
	var arrays = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var scenery = MeshInstance3D.new()
	scenery.mesh = mesh
	scenery.material_override = shroom_material() if shroom else model.painted()
	for item in done:
		if is_instance_valid(item):
			item.mesh = null
			item.hide()
	add_child(scenery)

# Cogumelos: iguais aos outros de dia, bioluminescentes à noite.
func shroom_material() -> ShaderMaterial:
	var shader = Shader.new()
	shader.code = """
shader_type spatial;
uniform float night = 0.0;
varying vec3 wp;
void vertex(){ wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.85;
	float pulse = 0.78+0.22*sin(TIME*0.8+floor(wp.x*0.7)*1.9+floor(wp.z*0.7)*2.7);
	EMISSION = COLOR.rgb*COLOR.rgb*night*pulse*0.95;
}
"""
	shroom_mat = ShaderMaterial.new()
	shroom_mat.shader = shader
	return shroom_mat

# Clarão no chão em volta do que brilha: um disco macio, mais barato que luz.
func build_halos() -> void:
	if halos.is_empty():
		return
	var shader = Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;
uniform float night = 0.0;
varying vec4 tint;
void vertex(){ tint = COLOR; }
void fragment(){
	float d = length(UV-0.5)*2.0;
	ALBEDO = tint.rgb;
	ALPHA = pow(max(1.0-d,0.0),1.8)*0.62*night;
}
"""
	halo_mat = ShaderMaterial.new()
	halo_mat.shader = shader
	var quad = PlaneMesh.new()
	quad.size = Vector2(2,2)
	var multi = MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = quad
	multi.instance_count = halos.size()
	for i in range(halos.size()):
		var at: Vector3 = halos[i][0]
		var p = Vector2(at.x,at.z)
		# Inclina o disco junto com o terreno.
		var up = Vector3(height(p-Vector2(0.4,0))-height(p+Vector2(0.4,0)),0.8,height(p-Vector2(0,0.4))-height(p+Vector2(0,0.4))).normalized()
		var side = up.cross(Vector3.BACK).normalized()
		multi.set_instance_transform(i,Transform3D(Basis(side,up,side.cross(up)).scaled(Vector3.ONE*halos[i][1]),at+up*0.10))
		multi.set_instance_color(i,halos[i][2])
	var node = MultiMeshInstance3D.new()
	node.multimesh = multi
	node.material_override = halo_mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

func build_bed() -> void:
	var base = on_ground(traits.bed)
	if id=="spore":
		return
	var col = {"spore":Color("#9fc07a"),"ember":Color("#d0a060"),"moss":Color("#74a052"),"frost":Color("#c3d6ee")}[id]
	for i in range(12):
		var a = float(i)*TAU/12.0
		model.ellipsoid(self,base+Vector3(cos(a)*0.52,0.05,sin(a)*0.52),Vector3(0.36,0.17,0.20),col.darkened(0.08*(i%3)),Vector3(0,-a+PI*0.5,0.15))
	model.ellipsoid(self,base+Vector3(0,0.0,0),Vector3(1.0,0.12,1.0),col.lightened(0.2))
	if id=="moss":
		# Flores que nascem em volta da caminha enquanto o Musgo sonha.
		for i in range(9):
			var a = float(i)*TAU/9.0+0.2
			var flower = MeshInstance3D.new()
			var bloom = SphereMesh.new()
			bloom.radius = 0.07
			bloom.height = 0.10
			flower.mesh = bloom
			flower.material_override = model.material([Color("#ffd0e4"),Color("#fff0b8"),Color("#d3c4ff")][i%3])
			add_child(flower)
			flower.position = on_ground(traits.bed+Vector2.from_angle(a)*0.74)
			dream.append(flower)

# ---------------------------------------------------------------- luz e clima

func flat(col: Color) -> StandardMaterial3D:
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col
	return mat

func build_light() -> void:
	var holder = WorldEnvironment.new()
	environment = Environment.new()
	holder.environment = environment
	environment.background_mode = Environment.BG_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	add_child(holder)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50,-28,0)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 24.0
	sun.shadow_blur = 1.6
	add_child(sun)
	fill = DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-20,130,0)
	fill.light_color = Color("#d9e5ff")
	add_child(fill)
	camera = Camera3D.new()
	camera.far = 120
	add_child(camera)
	var shader = Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec4 low : source_color;
uniform vec4 high : source_color;
uniform vec4 cloud : source_color;
uniform float night = 0.0;
uniform float cover = 0.5;
uniform vec4 star_tone : source_color = vec4(1.0);
uniform float aurora = 0.0;
varying vec3 ray;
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
float puffs(vec2 p){ return noise(p)*0.55+noise(p*2.1+3.0)*0.28+noise(p*4.3+7.0)*0.17; }
void vertex(){ ray = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz-CAMERA_POSITION_WORLD; }
void fragment(){
	vec3 d = normalize(ray);
	float up = d.y;
	float around = atan(d.x,d.z);
	vec3 c = mix(low.rgb,high.rgb,smoothstep(-0.55,0.25,up));
	vec2 q = vec2(sin(around)*3.2+TIME*0.012,cos(around)*3.2);
	float a = smoothstep(cover,cover+0.24,puffs(q+vec2(up*2.0,up*7.0)));
	float b = smoothstep(cover+0.05,cover+0.30,puffs(q*1.7+vec2(9.0+TIME*0.01,up*11.0)));
	c = mix(c,mix(cloud.rgb,low.rgb,0.45),b*0.55);
	c = mix(c,cloud.rgb,a*0.75);
	vec2 cell = vec2(around*26.0,up*30.0);
	float star = step(0.93,hash(floor(cell)))*(1.0-smoothstep(0.03,0.14,length(fract(cell)-0.5)));
	c += star_tone.rgb*star*night*(0.6+0.4*sin(TIME*2.0+hash(floor(cell))*40.0))*(1.0-a);
	if (aurora>0.01){
		// Cortinas de luz: a borda de baixo é nítida e o resto se desfaz para cima.
		for (int i=0;i<3;i++){
			float k = float(i);
			float bend = sin(around*(2.0+k)+TIME*(0.10+0.03*k)+k*2.1)*0.075+sin(around*5.0-TIME*0.13+k)*0.030;
			float t = up-(-0.20+0.13*k+bend);
			float veil = smoothstep(0.0,0.03,t)*exp(-t*(6.0-k));
			float rays = 0.45+0.55*noise(vec2(d.x,d.z)/length(d.xz)*16.0+vec2(k*9.0+TIME*0.25,up*1.5));
			float where_ = smoothstep(0.15,0.60,noise(vec2(d.x,d.z)/length(d.xz)*1.7+vec2(TIME*0.03+k*5.0,k*3.0)));
			vec3 tone = mix(vec3(0.16,0.95,0.62),vec3(0.52,0.28,0.98),smoothstep(0.02,0.24,t));
			c += tone*veil*rays*where_*aurora*1.15;
		}
	}
	ALBEDO = c;
}
"""
	sky = ShaderMaterial.new()
	sky.shader = shader
	plane = MeshInstance3D.new()
	var quad = QuadMesh.new()
	quad.size = Vector2(140,1)
	plane.mesh = quad
	plane.material_override = sky
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plane.position.z = -50
	camera.add_child(plane)

func spray(cols: Array, amount: int, life: float, size: float) -> CPUParticles3D:
	var node = CPUParticles3D.new()
	var dot = SphereMesh.new()
	dot.radius = size
	dot.height = size*2.0
	dot.radial_segments = 8
	dot.rings = 4
	var mat = flat(Color.WHITE)
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	dot.material = mat
	node.mesh = dot
	node.amount = amount
	node.lifetime = life
	node.local_coords = false
	var ramp = Gradient.new()
	ramp.set_color(0,cols[0])
	ramp.set_color(1,cols[2])
	ramp.add_point(0.45,cols[1])
	node.color_ramp = ramp
	var curve = Curve.new()
	curve.add_point(Vector2(0,0.35))
	curve.add_point(Vector2(0.4,1.0))
	curve.add_point(Vector2(1,0.0))
	node.scale_amount_curve = curve
	node.emitting = false
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node

# Outras ilhas ao longe, desbotadas pela distância.
func build_horizon() -> void:
	for i in range(7):
		var a = float(i)*TAU/7.0+0.4*sin(i*3.0)
		var far = 34.0+5.0*sin(i*2.3)
		var root = model.pivot(self,Vector3(sin(a)*far,-3.2+3.0*sin(i*1.7),cos(a)*far))
		root.set_meta("home",root.position)
		var size = 2.1+0.9*sin(i*4.1)
		var top = flat(Color.WHITE)
		var rock = flat(Color.WHITE)
		for d in [[Vector3(0,0,0),Vector3(3.0,0.55,2.6),top],[Vector3(0,-0.75,0),Vector3(2.3,1.8,2.0),rock],[Vector3(0.2,-1.6,0),Vector3(1.1,1.5,1.0),rock]]:
			model.ellipsoid(root,d[0]*size,d[1]*size,Color.WHITE).material_override = d[2]
		for k in range(3):
			var at = Vector3((k-1)*0.75,0.55+0.12*(k%2),0.2*sin(k*2.0))*size
			if id in ["ember","frost"]:
				model.cone(root,at,0.42*size,1.1*size,Color.WHITE,Vector3.ZERO).material_override = top
			else:
				model.ellipsoid(root,at+Vector3(0,0.25*size,0),Vector3(0.85,0.7,0.85)*size,Color.WHITE).material_override = top
				model.cone(root,at,0.10*size,0.8*size,Color.WHITE,Vector3.ZERO).material_override = rock
		for part in root.get_children():
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		far_isles.append({"root":root,"top":top,"rock":rock})

# Vaga-lumes acendem quando escurece, em todos os mundos.
func build_glowbugs() -> void:
	glowbugs = spray([Color("#e6fbff"),Color("#9fe6ff"),Color("#b9b4ff")] if id=="frost" else [Color("#fff6b0"),Color("#e8ff8a"),Color("#ffe27a")] if id!="ember" else [Color("#ffd9a0"),Color("#ffb45a"),Color("#ff8a4a")],46,5.0,0.035)
	glowbugs.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	glowbugs.emission_box_extents = Vector3(5.5,0.6,5.5)
	glowbugs.direction = Vector3.UP
	glowbugs.spread = 180
	glowbugs.gravity = Vector3.ZERO
	glowbugs.initial_velocity_min = 0.05
	glowbugs.initial_velocity_max = 0.28
	glowbugs.preprocess = 4.0

# Quem aparece quando ele dorme, e o que o corpo solta.
func build_night_details() -> void:
	if id=="moss":
		var perch = [Vector3(0.30,0.72,0.10),Vector3(-0.26,0.80,0.24),Vector3(0.02,0.98,0.34),Vector3(-0.20,0.56,-0.46),Vector3(0.24,0.60,-0.36),Vector3(0.52,0.26,0.46),Vector3(-0.50,0.22,0.30)]
		for i in range(perch.size()):
			var bug = model.ellipsoid(self,Vector3.ZERO,Vector3.ONE*0.055,Color("#fff3a0"))
			bug.material_override = flat(Color("#fff3a0"))
			bug.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			bug.hide()
			visitors.append({"node":bug,"seat":perch[i],"calm":0.0})

func night_details(delta: float) -> void:
	var asleep = mode=="sleep"
	drip_left = maxf(0.0,drip_left-delta)
	drips.emitting = drip_left>0.0 and not swimming
	drips.position = model.position+Vector3(0,0.42,0)
	if snore:
		# Uma faisquinha a cada vez que solta o ar.
		snore.emitting = asleep and model.breathing<-0.35
		var out = Vector3(sin(heading),0.25,cos(heading))
		snore.position = model.position+out*0.72
		snore.direction = out
	if id=="spore" and asleep:
		breath_ring -= delta
		if breath_ring<=0.0:
			breath_ring = 3.9
			ring_at(place+Vector2(sin(heading),cos(heading))*-0.9 if height(place)>water_level() else place)
			if not outdoors:
				ring_at(home.plan.p+home.plan.dir*0.75)
	for i in range(visitors.size()):
		var v = visitors[i]
		v.calm = move_toward(v.calm,1.0 if asleep and night>0.6 else 0.0,delta*(0.09+0.02*i))
		v.node.visible = v.calm>0.02
		if not v.node.visible:
			continue
		var a = clock*(0.7+0.11*i)+i*2.1
		var roam = model.position+Vector3(cos(a)*1.5,1.1+0.35*sin(a*1.7),sin(a)*1.5)
		# Voa em volta, chega perto e pousa.
		v.node.position = roam.lerp(model.to_global(v.seat) if is_inside_tree() else model.position,smoothstep(0.35,1.0,v.calm))
		v.node.material_override.albedo_color = Color("#fff3a0").lerp(Color("#5f7a2a"),0.5+0.5*sin(clock*1.6+i*1.3))

# O que sai de cada corpo: sopro, pó, poeira dos passos, bolhas e balão.
func build_body_effects() -> void:
	drips = spray([Color("#eafcff"),Color("#a9e6f5"),Color("#8fd6ee")],26,0.55,0.035)
	drips.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	drips.emission_box_extents = Vector3(0.42,0.12,0.42)
	drips.direction = Vector3.DOWN
	drips.spread = 12
	drips.gravity = Vector3(0,-4.5,0)
	drips.initial_velocity_min = 0.1
	drips.initial_velocity_max = 0.5
	if id=="ember":
		snore = spray([Color("#fff0b0"),Color("#ffb040"),Color("#ff5a24")],10,1.5,0.030)
		snore.spread = 16
		snore.gravity = Vector3(0,0.35,0)
		snore.initial_velocity_min = 0.35
		snore.initial_velocity_max = 0.75
	breath = spray([Color("#ffffff"),Color("#b9ecff"),Color("#5fb4f5")] if id=="frost" else [Color("#fff3b0"),Color("#ff9a35"),Color("#e2452e")],64,0.45,0.13)
	breath.spread = 13
	breath.gravity = Vector3(0,0.8,0)
	breath.initial_velocity_min = 1.5
	breath.initial_velocity_max = 2.1
	var pollen = {"spore":[Color("#f3dcff"),Color("#d79bff"),Color("#ff9ad0")],"ember":[Color("#fff0b0"),Color("#ffb347"),Color("#ff6a3a")],"moss":[Color("#f6ffc9"),Color("#b7e86a"),Color("#6fc06a")],"frost":[Color("#ffffff"),Color("#dcefff"),Color("#a9d4f5")]}[id]
	puff = spray(pollen,30,1.3,0.04)
	puff.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	puff.emission_sphere_radius = 0.30
	puff.direction = Vector3.UP
	puff.spread = 70
	if id=="frost":
		burst = spray([Color("#ffffff"),Color("#f0f8ff"),Color("#cfe4f7")],54,1.1,0.05)
		burst.one_shot = true
		burst.explosiveness = 0.55
		burst.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		burst.emission_sphere_radius = 0.35
		burst.direction = Vector3.UP
		burst.spread = 85
		burst.gravity = Vector3(0,-3.2,0)
		burst.initial_velocity_min = 1.2
		burst.initial_velocity_max = 2.4
	puff.gravity = Vector3(0,0.3,0)
	puff.initial_velocity_min = 0.2
	puff.initial_velocity_max = 0.7
	mist = spray([Color("#ffffff"),Color("#eaf4ff"),Color("#d5e6f8")],12,1.7,0.075)
	var haze = mist.mesh.material
	haze.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	haze.albedo_color = Color(1,1,1,0.20)
	mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var swell = Curve.new()
	swell.add_point(Vector2(0,0.25))
	swell.add_point(Vector2(0.55,1.0))
	swell.add_point(Vector2(1,0.0))
	mist.scale_amount_curve = swell
	mist.one_shot = true
	mist.emitting = false
	mist.explosiveness = 0.35
	mist.spread = 14
	mist.gravity = Vector3(0,0.10,0)
	mist.initial_velocity_min = 0.22
	mist.initial_velocity_max = 0.42
	var ground_tone = {"spore":Color("#d9e8b0"),"ember":Color("#f0c68a"),"moss":Color("#cfe0a4"),"frost":Color("#f4faff")}[id]
	dust = spray([ground_tone,ground_tone,ground_tone],14,0.55,0.05)
	dust.direction = Vector3.UP
	dust.spread = 60
	dust.gravity = Vector3(0,-0.5,0)
	dust.initial_velocity_min = 0.25
	dust.initial_velocity_max = 0.6
	bubbles = CPUParticles3D.new()
	var bead = SphereMesh.new()
	bead.radius = 0.035
	bead.height = 0.07
	bead.radial_segments = 8
	bead.rings = 4
	bead.material = flat(Color("#eafffb"))
	bubbles.mesh = bead
	bubbles.amount = 14
	bubbles.lifetime = 0.9
	bubbles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	bubbles.emission_sphere_radius = 0.28
	bubbles.direction = Vector3.UP
	bubbles.gravity = Vector3(0,0.5,0)
	bubbles.initial_velocity_min = 0.1
	bubbles.initial_velocity_max = 0.35
	bubbles.emitting = false
	add_child(bubbles)
	notice = Sprite3D.new()
	notice.pixel_size = 0.0052
	notice.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	notice.no_depth_test = true
	notice.render_priority = 3
	notice.offset = Vector2(0,56)
	notice.hide()
	add_child(notice)
	var fire = Looks.breed(id,state.looks)
	if fire.has("fire"):
		# Quem nasceu com fogo de outra cor também cospe dessa cor.
		var ramp: Gradient = breath.color_ramp
		ramp.set_color(1,fire.fire.lightened(0.35))
		ramp.set_color(2,fire.fire)

func build_effects() -> void:
	build_body_effects()
	build_glowbugs()
	build_night_details()
	build_horizon()
	rain_drops = CPUParticles3D.new()
	var streak = BoxMesh.new()
	streak.size = Vector3(0.012,0.24,0.012)
	streak.material = flat(Color("#dff1ff"))
	rain_drops.mesh = streak
	rain_drops.amount = 320
	rain_drops.lifetime = 0.8
	rain_drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain_drops.emission_box_extents = Vector3(7.0,0.3,7.0)
	rain_drops.direction = Vector3.DOWN
	rain_drops.spread = 2
	rain_drops.gravity = Vector3.ZERO
	rain_drops.initial_velocity_min = 6.0
	rain_drops.initial_velocity_max = 7.0
	rain_drops.position.y = 5.2
	rain_drops.emitting = false
	if id=="frost":
		# Aqui neva: flocos grandes e lentos no lugar dos riscos de chuva.
		rain_drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var flake = SphereMesh.new()
		flake.radius = 0.035
		flake.height = 0.06
		flake.radial_segments = 6
		flake.rings = 3
		flake.material = flat(Color("#ffffff"))
		rain_drops.mesh = flake
		rain_drops.amount = 260
		rain_drops.lifetime = 5.0
		rain_drops.spread = 14
		rain_drops.initial_velocity_min = 1.0
		rain_drops.initial_velocity_max = 1.6
		rain_drops.gravity = Vector3(0.10,-0.05,0.04)
		rain_drops.scale_amount_min = 0.6
		rain_drops.scale_amount_max = 1.3
	add_child(rain_drops)
	splash = spray([Color("#ffffff"),Color("#d5f5fb"),Color("#9adcee")],34,0.75,0.045)
	splash.one_shot = true
	splash.emitting = false
	splash.explosiveness = 0.9
	splash.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	splash.emission_sphere_radius = 0.32
	splash.direction = Vector3.UP
	splash.spread = 42
	splash.gravity = Vector3(0,-6.0,0)
	splash.initial_velocity_min = 1.0
	splash.initial_velocity_max = 2.2
	for i in range(14):
		var ripple = MeshInstance3D.new()
		var hoop = TorusMesh.new()
		hoop.inner_radius = 0.93
		hoop.outer_radius = 1.0
		hoop.rings = 28
		hoop.ring_segments = 4
		ripple.mesh = hoop
		var mat = flat(Color(1,1,1,0))
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ripple.material_override = mat
		ripple.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ripple)
		rings.append({"node":ripple,"age":9.0,"size":1.0})
	marker = MeshInstance3D.new()
	var ring = TorusMesh.new()
	ring.inner_radius = 0.15
	ring.outer_radius = 0.20
	marker.mesh = ring
	marker.material_override = flat(Color("#fffbe6"))
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marker.hide()
	add_child(marker)

func is_dark() -> bool:
	return weather=="night" or range(bodies.size()).all(func(i): return of(i,&"state").sleeping)

func next_weather() -> String:
	# A primeira chuva assusta uns e encanta outros; depois eles se acostumam.
	if weather=="night":
		state.live_through("sentiu a neve cair" if id=="frost" else "ouviu a chuva cair","brave",-0.0075 if id=="ember" and state.nature.brave>0.4 else 0.004)
		state.live_through("viu a neve chegar" if id=="frost" else "viu a chuva chegar","curious",0.0025)
	weather = WEATHERS[(WEATHERS.find(weather)+1)%WEATHERS.size()]
	return weather

# Cada mundo tem a sua noite: violeta e turquesa, âmbar e vermelho, esmeralda e
# dourado.
const NIGHTS = {
	"spore": {"low":Color("#54409a"),"high":Color("#17134a"),"cloud":Color("#3f86b4"),"ambient":Color("#8e84f4"),"sun":Color("#8fd6ff"),"star":Color("#c8fbff"),"power":0.40},
	"ember": {"low":Color("#7a3030"),"high":Color("#260f22"),"cloud":Color("#a04a30"),"ambient":Color("#d88a72"),"sun":Color("#ffab78"),"star":Color("#ffd9a0"),"power":0.36},
	"moss": {"low":Color("#23685a"),"high":Color("#0b2433"),"cloud":Color("#4f9468"),"ambient":Color("#5aa79c"),"sun":Color("#ffe39a"),"star":Color("#fff0b4"),"power":0.27},
	"frost": {"low":Color("#2c4a86"),"high":Color("#0c1536"),"cloud":Color("#3f6aa8"),"ambient":Color("#6f9ae6"),"sun":Color("#a9dcff"),"star":Color("#e6f6ff"),"power":0.34},
}

# E o seu dia: horizonte, alto do céu e a copa das ilhas ao longe.
const DAYS = {
	"spore": {"low":Color("#cfe6ea"),"high":Color("#7fb4e6"),"isle":Color("#8fbf94")},
	"ember": {"low":Color("#ffd9b8"),"high":Color("#e08a7a"),"isle":Color("#c08a72")},
	"moss": {"low":Color("#dcebc4"),"high":Color("#86c3c4"),"isle":Color("#7fae86")},
	"frost": {"low":Color("#d3e2f4"),"high":Color("#7fa6dc"),"isle":Color("#c3d6ec")},
}

# As cores do céu, de dia e de noite. Função, para um mundo novo responder as suas.
func tones() -> Array:
	return [DAYS[id],NIGHTS[id]]

func update_sky(delta: float) -> void:
	var tints = tones()
	var day = tints[0]
	var dusk = tints[1]
	night = move_toward(night,1.0 if is_dark() else 0.0,delta*0.8)
	rain = move_toward(rain,1.0 if weather=="rain" else 0.0,delta*0.8)
	rain_drops.emitting = weather=="rain"
	rain_drops.position = Vector3(place.x,surface(place)+6.0,place.y)
	var tone = day.low.lerp(Color("#93a5b8"),rain*0.8).lerp(dusk.low,night)
	var top_tone = day.high.lerp(Color("#6f8199"),rain*0.85).lerp(dusk.high,night)
	var white = Color("#ffffff").lerp(Color("#fff0dc"),1.0 if id=="ember" else 0.2).lerp(Color("#b4c0cd"),rain).lerp(dusk.cloud,night)
	sky.set_shader_parameter("low",tone)
	sky.set_shader_parameter("high",top_tone)
	sky.set_shader_parameter("cloud",white)
	sky.set_shader_parameter("night",night)
	if id=="frost":
		sky.set_shader_parameter("aurora",night*(1.0-rain*0.8))
	sky.set_shader_parameter("cover",lerpf(0.50,0.30,rain))
	environment.background_color = tone
	var isle = day.isle.lerp(tone,0.52)
	var crag = Color("#8f86a8").lerp(tone,0.45)
	for i in range(far_isles.size()):
		var f = far_isles[i]
		f.top.albedo_color = isle.lerp(dusk.high.lerp(dusk.low,0.45),night*0.85)
		f.rock.albedo_color = crag.lerp(dusk.high.lerp(dusk.low,0.25),night*0.85)
		f.root.position.y = f.root.get_meta("home").y+0.25*sin(clock*0.3+i*1.7)
	grass.set_shader_parameter("walker",Vector3(place.x,height_now,place.y))
	grass.set_shader_parameter("wind",1.0+rain*0.9)
	environment.ambient_light_color = Color("#fff0e4").lerp(Color("#d5e2f2"),rain).lerp(dusk.ambient,night)
	environment.ambient_light_energy = lerpf(0.42,dusk.power,night)
	sun.light_color = Color("#fff3e0").lerp(dusk.sun,night)
	sun.light_energy = lerpf(lerpf(0.56,0.32,rain),0.18,night)
	fill.light_energy = lerpf(0.16,0.1,night)
	sky.set_shader_parameter("star_tone",dusk.star)
	grass.set_shader_parameter("night",night)
	if water_mat:
		water_mat.set_shader_parameter("night",night)
	if shroom_mat:
		shroom_mat.set_shader_parameter("night",night)
	if halo_mat:
		halo_mat.set_shader_parameter("night",night)
	for i in range(inks.size()):
		inks[i].albedo_color = Color("#6fb4e6").lerp(Color("#b4f4ff"),night*(0.75+0.25*sin(clock*1.1+i*1.3)))
	for mat in shines:
		# Cristais acesos pelo calor, respirando devagar.
		mat.emission_energy_multiplier = lerpf(0.45,1.05+0.25*sin(clock*0.9),night)

# ---------------------------------------------------------------- comportamento

# De quem é a última fala, para a tela mostrar o rosto certo. null: de ninguém (ovo, estátua).
var teller: RefCounted

# Sem dizer quem, é de quem está na vez. Fala de outro assunto passa quem é, ou null.
func say(text: String, who: Variant = 0) -> void:
	teller = state if who is int else who
	happened.emit(text)

func note(kind: String, words: String, thing: String = "", with: RefCounted = null, who: Variant = 0, more: String = "") -> void:
	noted.emit(Storybook.event(kind,words,thing,state if who is int else who,with,-1,more))

# Fala na tela e guarda no livrinho. "{com}" é o nome de quem estava junto.
func tell(kind: String, words: String, thing: String = "", with: RefCounted = null) -> void:
	say(state.pet_name+" "+(words.replace("{com}",with.pet_name) if with else words))
	note(kind,words,thing,with)

func resident(soul: String) -> RefCounted:
	for s in family():
		if s.soul==soul:
			return s
	return null

func refresh() -> void:
	check_growth()
	model.sleeping = mode=="sleep"
	model.mood = state.happiness/100.0

# Em viagens longas o dragão levanta voo.
func take_off() -> void:
	if id!="ember" or indoors:
		return
	# Também voa quando não há caminho a pé: passa por cima.
	var far = place.distance_to(target)
	soaring = (far>1.9 and not mode in ["fetch","share"]) or not nav.walkable(place,target)

func go(p: Vector2, how: String = "walk") -> void:
	p = nav.free_spot(p)
	target = p
	mode = how
	homeward = false
	stuck = 0.0
	inventing = {}
	plan = {}
	route = []
	hunted = {}
	model.trick_left = 0.0
	model.digging = false
	take_off()

# Um passeio longo: emenda vários pontos sem parar em cada um.
const TOURS = {
	"spore": [[Vector2(1.5,2.6),Vector2(4.6,1.2),Vector2(3.0,-2.0),Vector2(0.0,-2.3),Vector2(-2.2,0.6),Vector2(1.0,3.2)],[Vector2(-1.5,4.0),Vector2(-5.2,4.6),Vector2(-8.4,2.4),Vector2(-8.9,-1.0),Vector2(-7.0,-3.9),Vector2(-3.4,-3.6),Vector2(-0.5,-2.0)],[Vector2(4.5,1.8),Vector2(7.6,4.0),Vector2(8.9,6.4),Vector2(7.6,4.0),Vector2(3.0,1.0)],[Vector2(3.0,-2.2),Vector2(4.7,-5.8),Vector2(3.4,-8.6),Vector2(4.7,-5.8),Vector2(2.0,-1.0)]],
	"ember": [[Vector2(2.6,-3.6),Vector2(6.5,-5.6),Vector2(9.0,-3.6),Vector2(7.0,1.6),Vector2(2.6,0.4)],[Vector2(-3.6,-5.2),Vector2(-4.6,-8.6),Vector2(-8.6,-4.8),Vector2(-9.0,-1.0),Vector2(-3.0,-1.0)],[Vector2(-3.0,6.6),Vector2(-8.0,6.0),Vector2(-9.0,2.8),Vector2(-4.0,2.4)],[Vector2(6.4,4.6),Vector2(8.6,8.4),Vector2(1.6,9.2),Vector2(-2.0,5.0)]],
	"moss": [[Vector2(3.0,-6.0),Vector2(7.0,-5.4),Vector2(9.0,-1.4)],[Vector2(-5.0,-5.4),Vector2(-8.6,-4.0),Vector2(-9.0,2.6),Vector2(-5.4,3.4)],[Vector2(2.6,7.4),Vector2(-3.6,8.4),Vector2(-7.4,6.6)]],
	"frost": [[Vector2(-3.4,3.2),Vector2(-1.4,0.8),Vector2(1.4,-1.0),Vector2(4.0,0.6),Vector2(1.6,2.6)],[Vector2(-5.0,4.8),Vector2(-8.8,2.0),Vector2(-9.0,-2.4),Vector2(-4.4,-4.6)],[Vector2(5.4,-1.6),Vector2(8.6,-3.6),Vector2(9.2,1.4),Vector2(7.4,5.0),Vector2(4.4,2.4)],[Vector2(-0.6,5.6),Vector2(1.8,8.2),Vector2(5.4,8.0),Vector2(3.6,4.6)]],
}

func tour() -> void:
	var points: Array = TOURS[id][rng.randi()%TOURS[id].size()].duplicate()
	if rng.randf()<0.5:
		points.reverse()
	# Entra na volta pelo ponto mais próximo.
	var near_one = 0
	for i in range(points.size()):
		if points[i].distance_to(place)<points[near_one].distance_to(place):
			near_one = i
	var loop = points.slice(near_one)+points.slice(0,near_one)
	go(loop.pop_front())
	route = loop
	say(state.pet_name+{"spore":" saiu para nadar.","ember":" foi dar uma volta lá no alto!","moss":" foi passear pela mata.","frost":" foi deixar pegadas pelo vale."}[id])

# Vai para casa: primeiro até a porta, depois entra andando.
func go_home(todo: Dictionary) -> void:
	go(home.porch())
	plan = todo
	homeward = true
	if indoors:
		target = traits.bed

# Achou uma lembrança. Às vezes ela tem a cara de alguém da casa, e vira presente.
func find_keepsake(from: String) -> void:
	var friend = company.someone_to_please()
	treasure = Keepsakes.find(rng,id,home.kept(),state,from,company.state_of(friend) if friend>=0 else null)
	hold(Keepsakes.build(self,treasure))
	say(state.pet_name+" achou "+Keepsakes.title(id,treasure.kind)+(" e pensou em "+company.name_of(friend)+"!" if friend>=0 else " e vai levar para casa!"))

# O que leva na boca. hold(null) solta.
func hold(thing: Node3D) -> void:
	for old in model.muzzle.get_children():
		if old.has_meta("held"):
			model.muzzle.remove_child(old)
			old.queue_free()
	if thing:
		model.muzzle.add_child(thing)
		thing.set_meta("held",true)
		thing.position = Vector3(0,-0.10,0.02)

func stash_keepsake() -> void:
	if not treasure:
		return
	var one = treasure
	treasure = {}
	hold(null)
	var out = home.keep_treasure(one)
	var what = Keepsakes.title(id,one.kind)
	sound.emit("sparkle",1.0)
	state.live_through("guardou um tesouro","curious",0.004)
	if out.has("kept"):
		say(state.pet_name+" olhou bem para "+what+" e deixou para outro dia: a casa está cheia de presentes.")
	elif one.to!="":
		tell("casa","guardou "+what+" em casa para "+("{com}" if resident(one.to) else one.to_name)+"!",one.kind,resident(one.to))
		company.gave(one.to)
	elif not out.is_empty():
		tell("casa","pôs "+what+" no lugar de "+Keepsakes.title(id,out.kind)+".",one.kind)
	else:
		tell("casa","guardou "+what+" em casa.",one.kind)
	tell_changed()

func visit_home() -> bool:
	if mode=="sleep":
		say(state.pet_name+" está dormindo...")
		return false
	drop_item()
	go_home({"trick":"sit","seconds":4.0,"wait":7.0,"glance":3.0,"emote":"heart","say":"está em casa, bem à vontade." if home.treasures()==0 else "está em casa. Toque nos achados para saber a história."})
	say(state.pet_name+" está indo para casa.")
	return true

# Trança mais um bambu na casinha.
func weave() -> void:
	home.weave()
	sound.emit("grow",0.9)
	if home.unfinished():
		say(state.pet_name+" trançou mais um bambu na casinha! (%d de %d)" % [home.stage(),home.STAGES])
	else:
		feel("star")
		sound.emit("party",1.0)
		voice.emit("excited")
		state.live_through("terminou a própria casa","playful",0.02)
		tell("marco","terminou a casinha dele!","casa")
	tell_changed()

func hunt(f: Dictionary) -> bool:
	if mode=="sleep":
		say(state.pet_name+" está dormindo...")
		return false
	drop_item()
	go(f.p,"hunt")
	hunted = f
	chase_left = 14.0
	feel("bang")
	say(state.pet_name+" viu um peixinho!")
	return true

func fruit_from(p: Vector2) -> void:
	fallen_fruit = p

# Vai até um lugar já sabendo o que fazer ao chegar.
func go_and(p: Vector2, then: Dictionary) -> void:
	go(p)
	plan = then

func feel(emote: String, seconds: float = 1.8) -> void:
	if emote=="":
		return
	notice.texture = load("res://emotes/"+emote+".svg")
	notice_left = seconds
	voice.emit({"heart":"happy","star":"excited","note":"hum","curious":"curious","bang":"curious","food":"ask","drop":"grumble","sleepy":"snore" if mode=="sleep" else "yawn"}[emote])

func toward_you(steps: float) -> Vector2:
	return place+Vector2(sin(yaw),cos(yaw))*steps

func visit(o: Dictionary) -> bool:
	if mode=="sleep":
		say(state.pet_name+" está dormindo...")
		return false
	if not playthings.accepts(o):
		say(state.pet_name+" não sabe o que fazer com isso.")
		return false
	if not item.get("held",false):
		drop_item()
	# Fica do lado mais próximo que tenha chão firme no mesmo nível.
	var best = o.p
	var score = INF
	var base = (place-o.p).angle()
	var wet_ok = playthings.KINDS[o.kind].accepts=="swim"
	for i in range(16):
		var p = o.p+Vector2.from_angle(base+i*TAU/16.0)*(o.r+maxf(traits.front,traits.body+0.06))
		var cost = place.distance_to(p)+absf(height(p)-height(o.p))*8.0
		# De perfil para a câmera, para a brincadeira não ficar escondida.
		cost += maxf(0.0,(o.p-p).normalized().dot(Vector2(sin(yaw),cos(yaw))))*3.0
		if not inside(p,0.87) or (height(p)<water_level() and not wet_ok):
			cost += 50.0
		if bodies.size()>1 and company.sitting_on(p):
			cost += 15.0
		for other in blocks_near(p):
			if other.p!=o.p and p.distance_to(other.p)<other.r+traits.body:
				cost += 20.0
		if cost<score:
			score = cost
			best = p
	if o.kind=="hoop":
		# Entra de frente, pelo lado mais perto.
		var axis = Vector2(sin(o.root.rotation.y),cos(o.root.rotation.y))*1.7
		best = o.p+axis if place.distance_to(o.p+axis)<place.distance_to(o.p-axis) else o.p-axis
	if o.kind=="rink":
		# Pega embalo já em cima do gelo, de frente para a outra margem.
		best = o.p+(LAKE-o.p).normalized()*(o.r+traits.body+0.25)
	target = nav.free_spot(best)
	mode = "visit"
	foraging = false
	plan = {}
	model.trick_left = 0.0
	model.digging = false
	subject = o
	stuck = 0.0
	take_off()
	return true

func perform(delta: float) -> void:
	act -= delta
	model.gait = lerpf(model.gait,0.0,minf(delta*7.0,1.0))
	var how = playthings.KINDS[subject.kind].accepts
	var to: Vector2 = subject.p-place
	if how=="loop":
		# Atravessa o arco de um lado ao outro, voando alto.
		var far = subject.p*2.0-home_spot
		var k = smoothstep(0.15,0.85,1.0-act/2.6)
		place = home_spot.lerp(far,k)
		heading = lerp_angle(heading,atan2(far.x-home_spot.x,far.y-home_spot.y),minf(delta*8.0,1.0))
		flying = 1.0
		if act<=delta:
			home_spot = far
	elif how=="slide":
		# Atravessa o lago deslizando, com uma volta inteira no meio.
		var far = nav.free_spot(LAKE+(LAKE-subject.p)*0.62)
		var k = 1.0-pow(1.0-clampf((2.9-act)/2.8,0.0,1.0),2.2)
		place = home_spot.lerp(far,k)
		var way = far-home_spot
		heading = atan2(way.x,way.y)+TAU*smoothstep(0.30,0.80,k)
		if act<=delta:
			home_spot = far
			place = far
	elif how=="pounce" and act<1.6:
		# Raposa caçando: escuta, salta alto e cai de focinho na neve.
		if act>1.0:
			place = home_spot.lerp(subject.p,(1.6-act)/0.6)
		elif act<0.40:
			place = subject.p.lerp(home_spot,1.0-act/0.40)
	elif how=="bounce" or how=="spin":
		# Sobe no brinquedo e volta para onde estava.
		place = place.move_toward(subject.p if act>0.45 else home_spot,delta*3.4)
		if how=="spin":
			heading += delta*7.0
	else:
		heading = lerp_angle(heading,atan2(to.x,to.y),minf(delta*7.0,1.0))
	var top = subject.get("top",0.0) if place.distance_to(subject.p)<0.4 else 0.0
	hop = top+absf(sin(act*5.2))*playthings.KINDS[subject.kind].get("hop",0.0) if act>0.1 else 0.0
	if how=="loop":
		hop = 1.45*sin(clampf(1.0-act/2.6,0.0,1.0)*PI)
	if how=="pounce":
		var k = clampf((1.6-act)/0.6,0.0,1.0)
		hop = 0.95*sin(k*PI)+(0.30*sin(clampf(act/0.40,0.0,1.0)*PI) if act<0.40 else 0.0)
		dive_nose = lerpf(-0.45,1.05,k)*float(act<1.6 and act>0.35)
	model.digging = how=="dig" and act>0.25 or how=="pounce" and act<1.0 and act>0.40
	# Um som a cada pulo, badalada ou escavada.
	var beat = int((playthings.KINDS[subject.kind].get("time",1.7)-act)*(1.66 if how=="bounce" else 2.6))
	if beat>hop_beat and act>0.25:
		hop_beat = beat
		if how=="bounce":
			sound.emit("boing",1.0+0.06*beat)
		elif how=="dig":
			sound.emit("dig",1.0)
		elif how=="ring" and beat%2==0:
			sound.emit("bell",subject.get("tone",1.0)*(1.0+0.12*(beat%4)))
		elif how=="pounce" and act<1.0 and act>0.3:
			sound.emit("dig",1.2)
	if act>0:
		return
	hop = 0.0
	model.digging = false
	dive_nose = 0.0
	place = home_spot
	if id=="frost" and how in ["dig","pounce"]:
		snowy = minf(1.0,snowy+0.55)
	climate.breathe(subject.p,how)
	if item.get("held",false):
		# Preparando o lugar de jogar: sopra também o chão livre à volta dela.
		item.spot = place
		climate.breathe(place+(place-subject.p).normalized()*0.9,how)
	noticing = {"kind":subject.kind,"p":place,"before":felt_before[0],"air":felt_before[1],"left":6.0}
	watched = {"kind":subject.kind,"p":beside(subject),"floor":floor_before,"left":10.0}
	var text = playthings.complete(subject)
	sound.emit("party" if text.contains("festa") else "sparkle",1.0)
	state.happiness = mini(100,state.happiness+2)
	state.enjoy(subject.key,1)
	state.live_through("brincou","playful",0.002)
	last_subject = subject
	praise = 9.0
	if foraging and not treasure and not meal and pantry.ready(subject):
		pantry.harvest(subject)
	else:
		say(state.pet_name+" "+text)
		if not text.begins_with("foi visitar"):
			note("brincar",text,subject.kind)
	foraging = false
	if subject.kind=="statue":
		wildlife.kindled(subject)
	senses.make(subject.kind,place,subject)
	if subject.kind in playthings.LOOT and not treasure and not meal and not cargo and rng.randf()<Keepsakes.chance(home.kept()):
		find_keepsake(subject.kind)
	model.react("play")
	feel("star" if subject.kind in ["dune","geode","clam","drift"] else ("note" if subject.kind in ["bell","stump","drumcap","chime"] else "heart"))
	mode = "idle"
	wait = 3.0
	admire = 1.1
	glance = 2.6
	refresh()
	tell_changed()

func call_to(p: Vector2) -> bool:
	if mode=="sleep":
		say(state.pet_name+" está dormindo...")
		return false
	drop_item()
	# De vez em quando está entretido demais; o teimoso, mais ainda.
	go_and(p,{"trick":"","glance":2.4,"emote":""})
	marker.position = Vector3(p.x,surface(p)+0.05,p.y)
	marker_life = 0.9
	return true

func caress() -> bool:
	if not state.interact("pet"):
		say("Shhh... "+state.pet_name+" está sonhando.")
		return false
	model.react("pet")
	if mode=="walk" or mode=="visit":
		mode = "idle"
	wait = maxf(wait,1.6)
	glance = 2.0
	petted = petted+1 if petted_left>0 else 1
	petted_left = 5.0
	state.live_through("ganhou carinho","social",0.02)
	if mind.since<25.0:
		# Uma vez por escolha: encher de carinho não vicia ninguém.
		state.impress(mind.last_choice,1.0)
		mind.since = 99.0
	if game_praise>0.0:
		# O carinho ensina que aquela invenção é boa.
		Invention.praise(state,last_game)
		game_praise = 0.0
		feel("star")
		say(state.pet_name+" adorou que você gostou da invenção!")
	elif praise>0.0 and not last_subject.is_empty():
		# Carinho logo depois de uma arte ensina: ele passa a preferir aquilo.
		state.enjoy(last_subject.key,3)
		praise = 0.0
		feel("star")
		say(state.pet_name+" vai querer fazer isso de novo!")
	elif petted%4==0 and not swimming:
		model.reaction = 0.0
		model.do_trick("roll",1.7)
		wait = maxf(wait,2.4)
		feel("heart",2.4)
		say(state.pet_name+" rolou de tanto carinho!")
	else:
		feel("heart")
		say(state.pet_name+" adorou o carinho!")
	refresh()
	tell_changed()
	return true

func throw_item(what: String, p: Vector2) -> bool:
	if mode=="sleep":
		say(state.pet_name+" está dormindo...")
		return false
	if what=="food" and state.fullness>=100:
		say(state.pet_name+" já está satisfeito!")
		return false
	if what=="ball" and state.energy<10:
		say(state.pet_name+" precisa descansar um pouco.")
		return false
	drop_item()
	p = nav.free_spot(p)
	var node = model.pivot(self,Vector3(p.x,surface(p)+2.0,p.y))
	if what=="food":
		var col = {"spore":Color("#ff6f8a"),"ember":Color("#ff8a3a"),"moss":Color("#8a6ad8"),"frost":Color("#e2557c")}[id]
		model.ellipsoid(node,Vector3.ZERO,Vector3(0.26,0.25,0.26),col)
		model.ellipsoid(node,Vector3(0,0.14,0),Vector3(0.03,0.12,0.03),Color("#6c4939"))
		model.ellipsoid(node,Vector3(0.07,0.17,0),Vector3(0.14,0.04,0.08),Color("#629c55"))
	else:
		model.ellipsoid(node,Vector3.ZERO,Vector3(0.34,0.34,0.34),Color("#fff4e4"))
		model.ellipsoid(node,Vector3.ZERO,Vector3(0.12,0.348,0.348),Color("#ff7f9d"))
		model.ellipsoid(node,Vector3.ZERO,Vector3(0.348,0.348,0.12),Color("#6fb8e8"))
	item = {"kind":what,"node":node,"v":Vector3.ZERO,"kicks":0,"life":0.0}
	go(p,"fetch")
	sound.emit("throw",1.0)
	say(state.pet_name+(" viu uma fruta!" if what=="food" else " viu a bola!"))
	if what=="ball" and bodies.size()>1:
		company.share_ball(p)
	return true

func drop_item() -> void:
	if not item.is_empty():
		item.node.queue_free()
		item = {}

func toggle_sleep() -> void:
	if mode=="sleep":
		state.interact("sleep")
		if id=="moss" and state.energy>=90:
			state.grown["florada"] = (int(state.grown.get("florada",0))+1)%6
			model.bloom(int(state.grown["florada"]))
		mode = "idle"
		napping = false
		outdoors = false
		wait = 1.5
		model.react("pet")
		say("Bom dia, "+state.pet_name+"!")
	elif mode=="bed":
		mode = "idle"
	else:
		drop_item()
		napping = false
		go(home.porch(),"bed")
		say(state.pet_name+" está indo para a caminha...")
	refresh()
	tell_changed()

func think() -> void:
	if item.get("held",false):
		# Espera o chão ficar pronto; se demorar demais, joga assim mesmo.
		if clock-item.since<25.0 and floor_at(item.spot)!=Discovery.best_floor(state):
			wait = 0.5
			return
		item.held = false
		item.v = Vector3.ZERO
		item.life = 0.0
		go(place,"fetch")
		return
	if carrying:
		go(home.porch())
		plan = {"trick":"dance","seconds":2.2,"weave":true}
		return
	if not inventing.is_empty():
		if place.distance_to(inventing.spot)<1.5 and clock-inventing.since<60.0:
			next_move()
			return
		inventing = {}
	if snowy>=1.0:
		shake_snow()
		return
	if meal:
		pantry.serve()
		return
	if treasure:
		# Só larga quando chega em casa: se você chamar no caminho, ele volta a levar.
		go_home({"trick":"sit","seconds":2.6,"wait":3.6,"emote":"star","stash":true})
		return
	if cargo:
		cycles.carry_on()
		return
	var idea: Dictionary = mind.decide(self)
	match idea.what:
		"care":
			say(state.pet_name+" percebeu "+playthings.KINDS[idea.object.kind].worry)
			alert()
			visit(idea.object)
		"play":
			visit(idea.object)
		"beg":
			go_and(toward_you(1.3),{"trick":"beg","seconds":3.4,"glance":4.0,"emote":"food","say":"está com fome. Tem uma frutinha?"})
		"seek":
			go_and(toward_you(1.6),{"trick":["sit","hop","dance"][rng.randi()%3],"seconds":2.6,"glance":4.0,"emote":"heart","say":"veio ficar pertinho de você."})
		"stars":
			feel("star")
			model.do_trick("stars",5.0)
			wait = 5.6
			say(state.pet_name+(" está olhando a aurora." if id=="frost" else " está olhando as estrelas."))
		"rain":
			if id=="ember":
				go_home({"trick":"shake","seconds":1.4,"emote":"drop","wait":7.0,"say":"se escondeu da chuva na toca."})
				say(state.pet_name+" não gosta de se molhar!")
			elif id=="frost":
				feel("star")
				model.do_trick("stars",3.4)
				wait = 4.2
				say(state.pet_name+" está pegando flocos de neve com a língua.")
			else:
				feel("note")
				model.do_trick("dance",3.2)
				wait = 4.0
				say(state.pet_name+(" está dançando na chuva!" if id=="spore" else " está sentindo a chuva nas folhas."))
		"chase":
			chased = butterflies[rng.randi()%butterflies.size()]
			chase_left = 7.0
			go(Vector2(chased.position.x,chased.position.z),"chase")
			feel("bang")
			say(state.pet_name+" viu uma borboleta!")
		"tour":
			tour()
		"home":
			visit_home()
		"nest":
			var from = nest.at+(place-nest.at).normalized()*(nest.R+traits.front*0.8)
			go_and(from,{"trick":"sit","seconds":6.0,"wait":9.0,"emote":"heart","warm":true,"say":"está aquecendo o ovo."})
		"build":
			var b = home.nearest_bamboo(place)
			if b.is_empty():
				tour()
			else:
				go(b.p+(place-b.p).normalized()*0.85)
				plan = {"trick":"sniff","seconds":1.5,"cut":b}
				say(state.pet_name+" foi escolher um bambu.")
		"hunt":
			var f = shoal.near(place,9.0)
			if f.is_empty():
				tour()
			else:
				hunt(f)
		"perch":
			var top = perches[rng.randi()%perches.size()]
			go_and(top,{"trick":"stars","seconds":3.2,"glance":1.0,"roar":true,"emote":"star","say":"rugiu lá do alto!"})
			say(state.pet_name+" vai pousar no alto da montanha.")
		"quirk":
			do_quirk(idea.quirk)
		"cozy":
			feel("heart")
			model.do_trick("sit",5.0)
			wait = 7.0
			say(state.pet_name+" está bem ali e não quer sair.")
		"comfort":
			seek_comfort(idea.need)
		"forage":
			foraging = visit(idea.object)
		"grow":
			if not cycles.begin():
				wait = 0.5
		"snack":
			go_home({"trick":"","glance":2.0,"emote":"","snack":true})
			say(state.pet_name+" foi ver o que tem na despensa.")
		"invent", "game":
			start_game(idea.game)
		"watch", "company", "tag", "call":
			if not company.start(idea.what):
				wait = 0.5
		"nap":
			if company.nap_together():
				return
			feel("sleepy",2.4)
			toggle_sleep()
			napping = true
			say(state.pet_name+" ficou com sono e vai tirar uma soneca.")
		"explore":
			go(idea.spot[1])
			say(state.pet_name+" "+idea.spot[0]+".")
		_:
			go(place+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(1.0,3.8))

# A pele demora um pouco a mudar. É por ela que a criatura descobre as coisas.
func feel_heat(delta: float) -> void:
	var here = climate.at(place)
	skin = lerpf(skin,here,minf(delta/6.0,1.0))
	if not noticing.is_empty():
		noticing.left -= delta
		if noticing.left<=0.0 or place.distance_to(noticing.p)>1.5:
			# Desconta o que o ar mudou sozinho no meio-tempo.
			var change = here-noticing.before-(climate.air()-noticing.air)
			# Se o lugar já estava alterado, ela não tem como saber o que causou.
			var clear = absf(noticing.before-noticing.air)<Discovery.NOTICE
			if clear and Discovery.learn(state,noticing.kind,change) and Discovery.THINGS.has(noticing.kind):
				state.live_through("fez uma descoberta","curious",0.02)
				feel("star",2.4)
				tell("descoberta","descobriu que "+Discovery.THINGS[noticing.kind]+(" esquenta!" if change>0.0 else " esfria!"),noticing.kind)
			noticing = {}
	if not watched.is_empty():
		watched.left -= delta
		if watched.left<=0.0:
			if place.distance_to(watched.p)<6.0 and Discovery.watch_floor(state,watched.kind,watched.floor,floor_at(watched.p)):
				state.live_through("fez uma descoberta","curious",0.02)
				feel("star",2.4)
				tell("descoberta","descobriu que "+Discovery.THINGS.get(watched.kind,"isso")+" muda o chão!",watched.kind)
			watched = {}
	place_left -= delta
	if place_left<=0.0 and not swimming and flying<0.2:
		place_left = 1.5
		Discovery.remember_place(state,place,here-climate.air())
	# Respiração que aparece no frio, em qualquer mundo.
	mist_left -= delta
	if mist_left<=0.0:
		mist_left = 3.4
		if here<6.0 and not swimming:
			mist.restart()
	mist.position = mouth(0.06)
	mist.direction = Vector3(sin(heading),0.35,cos(heading))

func seek_comfort(need: float) -> void:
	var idea = Discovery.relief(state,need,playthings.list.filter(playthings.accepts),place)
	var how = "com frio" if need<0.0 else "com calor"
	if idea.has("object"):
		var o = idea.object
		if o.stage>0 and playthings.KINDS[o.kind].lasts>0.0:
			# Já está aceso: é só ficar perto.
			go_and(o.p+(place-o.p).normalized()*(o.r+traits.front),{"trick":"sit","seconds":5.0,"wait":9.0,"emote":"heart","say":"está se aquecendo." if need<0.0 else "está se refrescando."})
		else:
			visit(o)
			say(state.pet_name+" está "+how+" e já sabe o que fazer!")
	elif idea.has("place"):
		go_and(idea.place,{"trick":"sit","seconds":5.0,"wait":9.0,"emote":"heart","say":"achou um cantinho bom."})
		say(state.pet_name+" está "+how+" e lembrou de um lugar.")
	else:
		feel("drop")
		say(state.pet_name+" está "+how+" e foi procurar um lugar melhor.")
		# Sem saber, experimenta: uma coisa qualquer ou um canto qualquer.
		var o = playthings.pick(rng,[])
		if not o.is_empty() and rng.randf()<0.5:
			visit(o)
		else:
			go(place+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(3.0,7.0))

# Tipos de objeto perto dos quais dá para brincar em terra firme.
func game_kinds() -> Array:
	var kinds = []
	for o in playthings.list:
		if Invention.PLACES.has(o.kind) and not kinds.has(o.kind) and height(o.p)>water_level():
			kinds.append(o.kind)
	return kinds

func start_game(game: Dictionary) -> void:
	var near = playthings.list.filter(func(o): return o.kind==game.at and height(o.p)>water_level())
	near.sort_custom(func(a,b): return place.distance_squared_to(a.p)<place.distance_squared_to(b.p))
	if near.is_empty():
		tour()
		return
	var o = near[rng.randi()%mini(2,near.size())]
	var away = (place-o.p).normalized() if place.distance_to(o.p)>0.1 else Vector2.RIGHT
	go(o.p+away*(o.r+traits.front+0.5))
	inventing = {"game":game,"step":0,"spot":target,"since":clock,"fresh":game.times==0}
	if inventing.fresh:
		feel("curious",2.4)
		say(state.pet_name+" teve uma ideia...")
	else:
		say(state.pet_name+" vai brincar de: "+Invention.title(game)+".")

# Um movimento por vez. No começo se atrapalha; com a prática, sai limpo e mais rápido.
func next_move() -> void:
	var game: Dictionary = inventing.game
	if inventing.has("duet") and not company.in_step():
		return
	if inventing.step<game.moves.size():
		var move: String = game.moves[inventing.step]
		inventing.step += 1
		var fumble = rng.randf()<0.30*(1.0-game.skill)
		do_quirk([move,Invention.MOVES[move][0]*lerpf(1.2,0.9,game.skill),"se atrapalhou, mas continuou!" if fumble else "fez "+("um " if move in ["hop","tail","shake"] else "uma ")+Invention.MOVES[move][4]+"!",""])
		if fumble:
			slip = 1.1
		return
	var learned_from: int = inventing.get("from",-1)
	var with: int = inventing.get("duet",-1)
	inventing = {}
	last_game = game
	game_praise = 9.0
	praise = 0.0
	glance = 2.0
	wait = 2.4
	var end = Invention.finish(state,game)
	match end:
		"nova":
			feel("star",2.4)
			state.live_through("inventou uma brincadeira","curious",0.01)
			say(state.pet_name+" inventou: "+Invention.title(game)+"!")
			note("inventou","inventou uma brincadeira",game.at,null,0,Invention.title(game))
		"esquecida":
			say(state.pet_name+" tentou uma coisa nova e não achou graça.")
		"dominou":
			feel("star",2.4)
			state.live_through("dominou uma invenção","playful",0.01)
			say(state.pet_name+" já faz de olhos fechados: "+Invention.title(game)+"!")
			note("dominou","já faz de olhos fechados",game.at,null,0,Invention.title(game))
		_:
			feel("note")
	if with>=0:
		company.duet_done(with)
	elif learned_from>=0 and end=="nova":
		company.start_duet(learned_from,game)
	tell_changed()

# Muita neve no pelo: sacode tudo de uma vez.
func shake_snow() -> void:
	do_quirk(["shake",1.3,"sacudiu a neve da pelagem!","star"])
	state.live_through("sacudiu a neve","playful",0.002)
	burst.restart()
	snowy = 0.0

func do_quirk(q: Array) -> void:
	wait = q[1]+0.3
	feel(q[3])
	say(state.pet_name+" "+q[2])
	if q[0]=="tail":
		spin_left = q[1]
		model.do_trick("shake",0.1)
	else:
		model.do_trick(q[0],q[1])
	if q[0]=="shake":
		sound.emit("shake",1.0)
	if q[0]=="sneeze":
		voice.emit("sneeze")
		sneeze_left = q[1]*0.42
	if q[0]=="sit" or q[0]=="stretch":
		glance = q[1]

func alert() -> void:
	feel("bang",1.5)

# A ponta da boca neste instante, com um pouco de folga para a frente.
func mouth(ahead: float = 0.0) -> Vector3:
	var at = Transform3D.IDENTITY
	var node: Node3D = model.muzzle
	while node!=self:
		at = node.transform*at
		node = node.get_parent()
	return at*Vector3(0,0,ahead)

# Para onde a cabeça se vira: o que ele quer, o que passa perto, ou você.
func pay_attention() -> void:
	var at = null
	if mode=="perform":
		at = Vector3(subject.p.x,height(subject.p)+0.4,subject.p.y)
	elif not item.is_empty():
		at = item.node.position
	elif mode=="chase" and is_instance_valid(chased):
		at = chased.position
	elif mode=="share" and not company.ball_of(pal).is_empty():
		at = company.ball_of(pal).node.position
	elif (pal_left>0.0 or mode=="tag") and pal>=0 and pal<bodies.size() and mode!="sleep":
		at = of(pal,&"model").position+Vector3(0,0.7,0)
	elif heard_left>0.0 and mode in ["idle","walk"]:
		at = Vector3(heard_at.x,height(heard_at)+0.7,heard_at.y)
	elif glance>0.0 and admire<=0.0:
		at = camera.position
	elif mode=="idle":
		for fly in butterflies:
			if fly.position.distance_to(model.position)<2.2:
				at = fly.position
				break
		# Quem passa perto também chama o olhar.
		for i in range(bodies.size()):
			if at==null and i!=now and place.distance_to(of(i,&"place"))<2.6:
				at = of(i,&"model").position+Vector3(0,0.7,0)
	if at==null:
		model.look_goal = Vector2.ZERO
		return
	var gap: Vector3 = at-(model.position+Vector3(0,0.75,0))
	var side = wrapf(atan2(gap.x,gap.z)-heading,-PI,PI)
	if absf(side)>2.0:
		model.look_goal = Vector2.ZERO
	else:
		model.look_goal = Vector2(clampf(side,-0.75,0.75),clampf(-atan2(gap.y,Vector2(gap.x,gap.z).length()),-0.45,0.35))

func arrive() -> void:
	match mode:
		"visit":
			mode = "perform"
			home_spot = place
			noticing = {}
			felt_before = [climate.at(place),climate.air()]
			floor_before = floor_at(beside(subject))
			act = playthings.KINDS[subject.kind].get("time",1.7)
			say(state.pet_name+" "+playthings.KINDS[subject.kind].start)
			hop_beat = 0
			var opening = {"loop":"flap","growth":"grow","spores":"puff","swim":"bubbles","claw":"crack","ring":"bell","dig":"dig","spin":"party","slide":"slide_ice","freeze":"freeze"}
			if opening.has(playthings.KINDS[subject.kind].accepts):
				sound.emit(opening[playthings.KINDS[subject.kind].accepts],subject.get("tone",1.0))
			if subject.kind=="drift":
				model.do_trick("sniff",1.0)
		"chase":
			# Quase! A borboleta sempre escapa por pouco.
			model.do_trick("hop",1.0)
			mode = "idle"
			wait = 2.2
			glance = 2.0
			chase_left = 0.0
			feel("star")
			say(state.pet_name+" quase pegou "+(chased.get_meta("called","a borboleta") if is_instance_valid(chased) else "a borboleta")+"!")
		"tag":
			company.caught()
			return
		"flee":
			company.run_away()
			return
		"share":
			company.kick_shared()
			return
		"bed":
			state.interact("sleep")
			mode = "sleep"
			homeward = false
			say(state.pet_name+" dormiu. Bons sonhos!")
			tell_changed()
		"fetch":
			if item.is_empty():
				mode = "idle"
			elif item.kind=="food":
				if state.interact("feed"):
					model.react("feed")
					sound.emit("munch",1.0)
					voice.emit("happy")
					say("Nhac! Que delícia!")
				drop_item()
				mode = "idle"
				wait = 2.0
				tell_changed()
			else:
				note_roll()
				if item.kicks==0 and not item.has("planned") and get_ready():
					return
				item.kicks += 1
				sound.emit("kick",1.0)
				model.react("play")
				var friends = company.sharers(now)
				if item.kicks>=(4 if friends.is_empty() else company.KICKS):
					finish_ball()
				elif not friends.is_empty() and rng.randf()<0.65:
					company.pass_to(item,friends[rng.randi()%friends.size()])
				else:
					var dir = aim_kick()
					item.v = Vector3(dir.x*1.5,2.6,dir.y*1.5)
					var ball = Vector2(item.node.position.x,item.node.position.z)
					item.roll = {"from":ball,"floor":floor_at(ball+dir*0.9)}
		_:
			if not route.is_empty():
				target = nav.free_spot(route.pop_front())
				state.live_through("passeou longe de casa","curious",0.0005)
				stuck = 0.0
				take_off()
				return
			mode = "idle"
			wait = traits.rest*rng.randf_range(0.6,1.5)
			if plan.has("pal"):
				var then = plan
				plan = {}
				company.arrived(then)
				return
			if not plan.is_empty():
				glance = plan.get("glance",0.0)
				wait = maxf(wait,plan.get("wait",plan.get("seconds",1.2)+0.4))
				feel(plan.get("emote",""))
				if plan.get("trick","")!="":
					model.do_trick(plan.trick,plan.seconds)
				if plan.get("roar",false):
					state.live_through("rugiu lá do alto","brave",0.003)
					roar_left = 1.9
					voice.emit("excited")
					senses.make("roar",place)
				if plan.has("cut"):
					heading = atan2(plan.cut.p.x-place.x,plan.cut.p.y-place.y)
					plan.cut.grown = 0.0
					carrying = true
					home.carry(true)
					sound.emit("crack",1.2)
					say(state.pet_name+" pegou um bambu!")
				if plan.get("warm",false) and nest and place.distance_to(nest.at)<2.4:
					heading = atan2(nest.at.x-place.x,nest.at.y-place.y)
					state.live_through("cuidou do ovo","social",0.004)
					nest.warm(0.25)
				if plan.get("weave",false):
					carrying = false
					home.place_stick()
				if plan.get("cycle",false):
					cycles.arrived()
				if is_instance_valid(plan.get("watch")):
					heading = atan2(plan.watch.position.x-place.x,plan.watch.position.z-place.y)
				if plan.get("stash",false):
					stash_keepsake()
				if plan.get("store",false):
					pantry.put_away()
				if plan.get("snack",false):
					pantry.snack()
				if plan.has("say"):
					say(state.pet_name+" "+plan.say)
				if plan.has("nook"):
					company.lie_down(now)
				plan = {}
			elif swimming and rng.randf()<0.6:
				diving = 2.6
	refresh()

# Fim do jogo de bola, sozinho ou com os outros.
func finish_ball() -> void:
	judge_game()
	state.interact("play")
	say(state.pet_name+" se divertiu muito!")
	company.ball_done(now)
	drop_item()
	mode = "idle"
	wait = 2.0
	tell_changed()

# Que chão é este, para o que rola em cima dele.
func floor_at(p: Vector2) -> String:
	if id=="frost":
		return "ice" if slick(p) else "snow"
	if height(p)<water_level()-0.05:
		return "water"
	if id=="spore" and (sandy(p)>0.5 or height(p)<0.13):
		return "sand"
	return "stone" if id=="ember" else "grass"

# De 0 a 1: quanto do primeiro metro e meio está livre para a bola passar.
func clear_way(from: Vector2, dir: Vector2) -> float:
	for i in range(1,11):
		var p = from+dir*0.15*i
		if not inside(p,0.88):
			return (i-1)/10.0
		for o in blocks_near(p):
			# Sair de perto de algo não é bater nele.
			if p.distance_to(o.p)<o.r+0.42 and dir.dot(o.p-p)>0.0:
				return (i-1)/10.0
	return 1.0

# Sorteia algumas direções; as que levam ao chão de que ela gosta e que estão livres
# pesam mais.
func aim_kick() -> Vector2:
	var ball = Vector2(item.node.position.x,item.node.position.z)
	var ways = []
	var total = 0.0
	for i in range(6):
		var dir = Vector2.from_angle(rng.randf()*TAU)
		# Perto da beira do mundo, sempre para dentro.
		if not inside(place,0.62):
			dir = (-place).normalized().rotated(rng.randf_range(-1.1,1.1))
		var pull = Discovery.lure(state,floor_at(ball+dir*0.9))*lerpf(0.08,1.0,clear_way(ball,dir))
		ways.append([dir,pull])
		total += pull
	var roll = rng.randf()*total
	for way in ways:
		roll -= way[1]
		if roll<=0.0:
			return way[0]
	return ways.back()[0]

# Um ponto do chão entre ela e o objeto, ou um pouco além.
func beside(o: Dictionary, far: float = 0.5) -> Vector2:
	return o.p+(place-o.p).normalized()*(o.r+far)

# A bola está num chão sem graça e ela sabe fazer um melhor: leva a bola até lá e
# prepara o chão antes de jogar. Só acontece se ela descobriu as duas coisas.
func get_ready() -> bool:
	item.planned = true
	var wish = Discovery.best_floor(state)
	if wish=="" or floor_at(place)==wish:
		return false
	var options = ["jogar"]
	var o = Discovery.prepare(state,playthings.list.filter(playthings.accepts),place,8.0)
	if not o.is_empty():
		options.append("preparar")
	var far_spot = Vector2(state.spot.get("x",99.0),state.spot.get("y",99.0))
	if place.distance_to(far_spot)<14.0:
		options.append("levar")
	item.way = Discovery.choose_way(state,rng,options)
	if item.way=="jogar":
		return false
	item.held = true
	item.since = clock
	if item.way=="levar":
		item.since = -99.0
		item.spot = far_spot
		go(far_spot)
		feel("star",2.4)
		say(state.pet_name+" lembrou de um lugar bom e levou a bola!")
		return true
	item.spot = beside(o,0.8)
	visit(o)
	feel("star",2.4)
	say(state.pet_name+" teve uma ideia: levou a bola para preparar o chão!")
	return true

# Fim do jogo: valeu a pena? A lembrança do lugar também se corrige.
func judge_game() -> void:
	if not item.has("way") or item.get("rolls",0)==0:
		return
	var far = item.sum/item.rolls
	var before = Discovery.best_way(state)
	Discovery.judge_way(state,item.way,far)
	if item.way=="levar" and not state.spot.is_empty():
		if floor_at(item.spot)!=Discovery.best_floor(state):
			state.spot = {}
		else:
			state.spot.far = lerpf(state.spot.far,far,0.3)
	var best = Discovery.best_way(state)
	if best!="" and best!=before:
		state.live_through("fez uma descoberta","curious",0.02)
		feel("star",2.4)
		tell("descoberta","descobriu que "+Discovery.WAYS[best]+" rende mais!",best)

# Alcançou a bola: até onde ela foi desde o último chute?
func note_roll() -> void:
	if not item.has("roll"):
		return
	var far = item.roll.from.distance_to(Vector2(item.node.position.x,item.node.position.z))
	var best = Discovery.watch_roll(state,item.roll.floor,far)
	var middle = item.roll.from.lerp(Vector2(item.node.position.x,item.node.position.z),0.5)
	if far>state.spot.get("far",0.0) and item.roll.floor==Discovery.best_floor(state) and floor_at(middle)==item.roll.floor:
		state.spot = {"x":middle.x,"y":middle.y,"far":far}
	item.sum = item.get("sum",0.0)+far
	item.rolls = item.get("rolls",0)+1
	item.erase("roll")
	if best!="":
		state.live_through("fez uma descoberta","curious",0.02)
		feel("star",2.4)
		tell("descoberta","descobriu que a bola vai longe "+Discovery.FLOORS[best]+"!",best)

func update_item(delta: float) -> void:
	if item.is_empty():
		return
	var node: Node3D = item.node
	if item.get("held",false):
		# Na boca, à frente do focinho.
		node.position = mouth(0.13)
		return
	item.v.y -= 7.0*delta
	var pos = node.position+item.v*delta
	var p = Vector2(pos.x,pos.z)
	var size = 0.13 if item.kind=="food" else 0.17
	if not inside(p,0.88):
		p = p.normalized()*rim(p.angle())*0.87
		item.v.x *= -0.5
		item.v.z *= -0.5
	for o in blocks_near(p):
		if p.distance_to(o.p) < o.r+0.42:
			p = o.p+(p-o.p).normalized()*(o.r+0.43)
			item.v.x *= -0.4
			item.v.z *= -0.4
	pos.x = p.x
	pos.z = p.y
	var ground = surface(p)+size*(0.4 if height(p)<water_level()-0.1 else 1.0)
	if pos.y<ground:
		pos.y = ground
		item.v.y = -item.v.y*0.45 if item.v.y<-0.8 else 0.0
		var hold = minf(delta*float(drag[floor_at(p)]),1.0)
		item.v.x = lerpf(item.v.x,0.0,hold)
		item.v.z = lerpf(item.v.z,0.0,hold)
	node.position = pos
	if item.kind=="ball":
		node.rotation += Vector3(item.v.z,0,-item.v.x)*delta*4.0
	item.life += delta
	if mode=="fetch":
		target = nav.free_spot(p)
	if item.life>45.0:
		drop_item()
		if mode=="fetch":
			mode = "idle"

# Última garantia: o corpo nunca entra num obstáculo sólido. "early" desvia já na
# descida, antes de chegar à altura do objeto.
func keep_out(p: Vector2, early: float = 0.0) -> Vector2:
	if indoors:
		return p
	p = cycles.push(p,traits.body)
	for o in blocks_near(p):
		var gap = p-o.p
		var least = o.r+traits.body*0.94
		if gap.length_squared()<least*least and gap.length()>0.001 and height_now<height(o.p)+o.get("h",0.7)+early:
			p = o.p+gap.normalized()*least
	return p

var item_now: Dictionary = {}
var reach_wait: float = 0.0

func path_reset() -> void:
	nav.path_goal = Vector2(INF,INF)

func catch_it() -> void:
	sound.emit("plunge",1.3)
	mode = "idle"
	wait = 1.8
	glance = 1.5
	if state.fullness<100:
		shoal.catch_fish(hunted)
		state.fullness = mini(100,state.fullness+5)
		model.react("feed")
		sound.emit("munch",1.0)
		voice.emit("happy")
		say("Nhac! "+state.pet_name+" pegou um peixinho!")
		note("comida","pegou um peixinho","peixe")
	else:
		feel("heart")
		say(state.pet_name+" brincou de pega-pega e soltou o peixinho.")
	state.happiness = mini(100,state.happiness+2)
	state.live_through("alcançou um peixinho","brave",0.005)
	state.impress("hunt",0.12)
	hunted = {}
	refresh()
	tell_changed()

func move(delta: float) -> void:
	if mode=="share":
		# A bola é do outro: corre atrás dela também, e espera se ele a levar na boca.
		item_now = company.ball_of(pal)
		if item_now.is_empty():
			mode = "idle"
			wait = 1.0
			return
		var where = of(pal,&"place") if item_now.get("held",false) else Vector2(item_now.node.position.x,item_now.node.position.z)
		target = nav.free_spot(where)
		if pal_left>0.0 or item_now.get("held",false) and place.distance_to(where)<1.7:
			model.gait = lerpf(model.gait,0.0,minf(delta*7.0,1.0))
			return
	elif mode=="tag":
		if company.tag.is_empty() or pal_left>0.0:
			model.gait = lerpf(model.gait,0.0,minf(delta*7.0,1.0))
			return
		target = nav.free_spot(of(pal,&"place"))
		if id=="ember" and not soaring:
			# Só voa atrás se a pé não der.
			reach_wait -= delta
			if reach_wait<=0.0:
				reach_wait = 0.8
				soaring = of(pal,&"soaring") or not nav.walkable(place,target)
		if place.distance_to(of(pal,&"place"))<company.room_for(pal)+0.14:
			arrive()
			return
	var to = target-place
	if mode=="share" and place.distance_to(Vector2(item_now.node.position.x,item_now.node.position.z))<traits.front+0.10:
		to = Vector2.ZERO
	if mode=="fetch" and not item.is_empty() and place.distance_to(Vector2(item.node.position.x,item.node.position.z))<traits.front+0.10:
		to = Vector2.ZERO
	if mode=="hunt":
		chase_left -= delta
		if hunted.is_empty() or hunted.gone>0.0 or chase_left<=0.0:
			mode = "idle"
			wait = 1.2
			hunted = {}
			feel("curious")
			state.live_through("perdeu um peixinho","brave",-0.0025)
			state.impress("hunt",-0.3)
			say("O peixinho escapou!")
			return
		target = hunted.p
		var nose = place+Vector2(sin(heading),cos(heading))*traits.front*0.75
		if minf(nose.distance_to(hunted.p),place.distance_to(hunted.p))<0.42:
			catch_it()
			return
	if mode=="chase":
		chase_left -= delta
		target = nav.free_spot(Vector2(chased.position.x,chased.position.z))
		if chase_left<=0:
			mode = "idle"
			wait = 1.4
			feel("curious")
			say(state.pet_name+" desistiu d"+(chased.get_meta("called","a borboleta") if is_instance_valid(chased) else "a borboleta")+".")
			return
	# Casa: entra e sai sempre pela porta, andando reto lá dentro.
	var inbound = mode=="bed" or mode=="walk" and homeward
	if indoors or inbound:
		var door: Vector2 = home.porch()
		if not indoors:
			target = door
			if place.distance_to(door)<0.45 and soar<0.12:
				indoors = true
				soaring = false
				stuck = 0.0
		if indoors:
			stuck = 0.0
			var aim_at: Vector2 = traits.bed if inbound else door
			var step_to = aim_at-place
			if step_to.length()<0.14:
				if inbound:
					target = aim_at
					arrive()
				else:
					indoors = false
					path_reset()
					take_off()
				return
			heading = lerp_angle(heading,atan2(step_to.x,step_to.y),minf(delta*5.0,1.0))
			var pace = traits.speed*0.9*clampf(cos(wrapf(atan2(step_to.x,step_to.y)-heading,-PI,PI)),0.1,1.0)
			place = place.move_toward(aim_at,pace*delta)
			model.gait = lerpf(model.gait,1.0,minf(delta*7.0,1.0))
			return
		if place.distance_to(door)<0.45:
			# Na porta, espera pousar.
			soaring = false
			model.gait = lerpf(model.gait,0.0,minf(delta*7.0,1.0))
			return
	var reach = 0.30 if mode in ["fetch","share"] else 0.0 if mode=="tag" else (0.45 if mode=="chase" else (0.7 if not route.is_empty() else 0.12))
	var gait = 0.0
	if mode!="hunt" and to.length()<reach and not (mode=="fetch" and not item.is_empty() and item.v.length()>1.2 or mode=="share" and item_now.v.length()>1.2):
		arrive()
	elif to.length()>0.02:
		var way = target if soaring or soar>0.25 else nav.next_point(place,target,delta)
		var dir = (way-place).normalized()
		heading = lerp_angle(heading,atan2(dir.x,dir.y),minf(delta*5.0,1.0))
		var facing = Vector2(sin(heading),cos(heading))
		var speed = traits.speed*(1.35 if mode in ["fetch","chase","hunt","share","tag"] else 1.18 if mode=="flee" else 1.0)
		var grounded = not swimming and flying<0.2 and not slick(place)
		if grounded:
			speed *= 1.0+Tracks.EASIER*tracks.wear(place)
		if swimming:
			speed *= 1.7
		speed *= 1.0+0.5*flying+0.4*soar
		if slip>0.0:
			speed *= 1.5
		var push = clampf(facing.dot(dir),0.15,1.0)
		var next = place+(facing*0.35+dir*0.65).normalized()*speed*push*delta
		if soaring and soar<0.6:
			# Primeiro sobe, depois parte.
			next = place
		elif soar<0.3 and nav.blocked(next) and not nav.blocked(place):
			next = place+dir*speed*0.6*delta
		stuck += delta
		if id=="ember" and height_now<footing(next)-0.10:
			# A encosta está alta demais daqui: sobe antes de seguir.
			climb = footing(next)+0.18
			next = place
		if soar>0.25 and keep_out(next)!=next:
			# Voando baixo demais para passar: espera subir.
			climb = maxf(climb,height_now+0.5)
			next = place
		place = next if mode=="bed" else keep_out(keep_out(next))
		gait = 1.0
		if grounded:
			tracks.press(place,delta)
		if plan.has("pal") and (stuck>10.0 or place.distance_to(of(plan.pal,&"place"))<company.room_for(plan.pal)+plan.gap+0.25):
			# Já está perto o bastante do amigo; o ponto exato pode estar ocupado.
			arrive()
		elif stuck>3.0 and bodies.size()>1 and mode in ["walk","visit"] and place.distance_to(target)<1.6 and company.sitting_on(target):
			# Alguém está bem no lugar aonde ia: faz ali do lado, ou procura outro lado.
			if mode=="visit" and stuck<9.0:
				visit(subject)
				stuck = 3.0
			elif mode=="visit":
				mode = "idle"
				wait = 1.0
			else:
				arrive()
		elif stuck>8.0 and plan.get("cycle",false):
			# Não chega por este lado: para, e a próxima tentativa escolhe outro.
			mode = "idle"
			wait = 0.6
		elif stuck>60.0:
			# Rede de segurança: nunca ficar preso tentando chegar a um lugar.
			if mode=="bed" or mode=="fetch" or plan.has("nook"):
				place = target
			else:
				mode = "idle"
				wait = 1.0
	if slip>0.0:
		gait = 0.0
	elif gait>0.0 and model.gait>0.6 and mode in ["walk","chase"] and slick(place) and rng.randf()<delta*0.10:
		# De vez em quando as patas fogem e ela gira no gelo.
		slip = 1.1
		sound.emit("slide_ice",1.35)
		feel("bang",1.0)
		say(state.pet_name+" escorregou no gelo!")
	model.gait = lerpf(model.gait,gait,minf(delta*7.0,1.0))

func step(delta: float) -> void:
	live(delta)
	if bodies.size()>1:
		aside = true
		for i in range(bodies.size()):
			if i!=chosen:
				turn(i)
				live(delta)
		turn(chosen)
		aside = false
	company.step(delta)
	senses.step(delta)
	cycles.step(delta)
	wildlife.step(delta)
	shade_under()
	if nest:
		nest.step(delta)
	if bodies.size()==2 and (nest==null or not nest.waiting() and not nest.opened):
		together += delta
		if together>BONDING:
			together = 0.0
			egg_due.emit()
	if untold:
		untold = false
		changed.emit()

# Sombra de contato: escurece o chão logo embaixo de cada corpo, onde a luz do céu não
# chega. A do sol cai para o lado e, sozinha, deixa a criatura parecendo solta no ar.
const UNDER = """
uniform vec4 bodies_at[3];
uniform vec3 bodies_face[3];
vec3 under(vec2 p){
	float dark = 0.0;
	for (int i=0;i<3;i++){
		vec2 d = p-bodies_at[i].xy;
		vec2 f = bodies_face[i].xy;
		vec2 q = vec2(dot(d,f)/bodies_at[i].z,dot(d,vec2(f.y,-f.x))/bodies_at[i].w);
		dark = max(dark,bodies_face[i].z*(1.0-smoothstep(0.30,1.0,length(q))));
	}
	return mix(vec3(1.0),vec3(0.42,0.44,0.56),dark);
}
"""

func shade_under() -> void:
	var where = PackedVector4Array()
	var face = PackedVector3Array()
	for i in range(3):
		if i>=bodies.size():
			where.append(Vector4(0,0,1,1))
			face.append(Vector3.ZERO)
			continue
		var p: Vector2 = of(i,&"place")
		var size: float = of(i,&"traits").scale*of(i,&"model").stature()
		var way: float = of(i,&"heading")
		where.append(Vector4(p.x,p.y,1.35*size,0.95*size))
		face.append(Vector3(sin(way),cos(way),0.75*clampf(1.0-(of(i,&"model").position.y-surface(p))/0.9,0.0,1.0)))
	for mat in [ground_mat,water_mat] if id=="frost" else [ground_mat]:
		mat.set_shader_parameter("bodies_at",where)
		mat.set_shader_parameter("bodies_face",face)

# A vez de um morador. O que é do mundo só anda na vez do escolhido.
func live(delta: float) -> void:
	if not aside:
		clock += delta
	if indoors and place.distance_to(home.plan.p)>home.plan.r+1.5:
		indoors = false
	state.calm_down(delta)
	if not aside:
		update_sky(delta)
	model.night = night
	update_item(delta)
	if not aside:
		playthings.step(delta)
	praise = maxf(0.0,praise-delta)
	game_praise = maxf(0.0,game_praise-delta)
	if not aside:
		climate.step(delta)
		tracks.step(delta)
	feel_heat(delta)
	glance = maxf(0.0,glance-delta)
	admire = maxf(0.0,admire-delta)
	notice_left = maxf(0.0,notice_left-delta)
	heard_left = maxf(0.0,heard_left-delta)
	petted_left = maxf(0.0,petted_left-delta)
	sneeze_left = maxf(0.0,sneeze_left-delta)
	slip = maxf(0.0,slip-delta)
	pal_left = maxf(0.0,pal_left-delta)
	mind.since += delta
	nap_left = maxf(0.0,nap_left-delta)
	if mode!="perform":
		dive_nose = 0.0
	if id=="frost":
		if weather=="rain" and not indoors:
			snowy = minf(1.0,snowy+delta/28.0)
		model.snow = snowy
		burst.position = model.position+Vector3(0,0.75,0)
	roar_left = maxf(0.0,roar_left-delta)
	notice.visible = notice_left>0.0
	notice.position = Vector3(place.x,height_now+1.55+0.03*sin(clock*5.0),place.y)
	var pop = clampf(notice_left*6.0,0.0,1.0)
	notice.scale = Vector3.ONE*maxf(pop,0.01)
	if mode=="sleep" and fmod(clock,5.0)<delta:
		feel("sleepy",2.6)
	if spin_left>0.0:
		spin_left -= delta
		if mode=="idle":
			heading += delta*7.5
			model.gait = 1.0
	pay_attention()
	if mode=="sleep" and mind.wants_to_wake(self):
		toggle_sleep()
	elif mode=="sleep" and outdoors and weather=="rain" and id!="frost":
		toggle_sleep()
		say(state.pet_name+" acordou com a chuva.")
	if mode=="idle" and glance>0.0 and admire<=0.0 and spin_left<=0.0:
		# Olha para você depois de uma arte ou de um carinho.
		heading = lerp_angle(heading,yaw,minf(delta*3.0,1.0))
	if mode=="idle":
		if spin_left<=0.0:
			model.gait = lerpf(model.gait,0.0,minf(delta*7.0,1.0))
		wait -= delta
		if wait<=0:
			think()
	elif mode=="perform":
		perform(delta)
	elif mode!="sleep":
		move(delta)
	else:
		model.gait = 0.0
	if id=="ember" and not indoors and mode not in ["bed","sleep","perform"]:
		# Pousou encostado em algo: dá um passinho para o lado.
		var early = 0.0 if soaring else 0.45
		place = place.move_toward(keep_out(keep_out(place,early),early),delta*2.0)
	make_room(delta)
	var h = height(place)
	var was_swimming = swimming
	swimming = id=="spore" and h<water_level()-0.16
	if was_swimming and not swimming and height_now>-0.3:
		drip_left = 4.0
		wet = 1.0
	if swimming!=was_wet:
		# Entrou ou saiu: a água abre em ondas e respinga.
		was_wet = swimming
		if clock>0.5:
			splash_at(place,1.0)
	wet = maxf(0.0,wet-delta*0.9)
	diving = maxf(0.0,diving-delta) if swimming else 0.0
	# No meio do nado, às vezes some lá embaixo e volta.
	if swimming and diving<=0.0 and mode in ["walk","hunt"] and height(place)<water_level()-0.8 and rng.randf()<delta*(0.5 if mode=="hunt" else 0.16):
		diving = rng.randf_range(2.0,3.8)
		splash_at(place,0.7)
	if fallen_fruit!=null and mode=="idle" and wait<1.6:
		var at = fallen_fruit
		fallen_fruit = null
		if state.fullness<100:
			throw_item("food",at+Vector2.from_angle(rng.randf()*TAU)*1.1)
	var stand = lay_on_ground(delta,h)
	var goal = stand
	if swimming:
		goal = water_level()-0.13+0.03*sin(clock*2.2)
		if diving>0.0:
			goal = maxf(h+0.16,water_level()-1.15)
	elif h<water_level():
		goal = maxf(h,water_level()-0.16)
	# O dragão bate as asas quando há um degrau à frente.
	var lift = 0.0
	if id=="ember" and not indoors and mode not in ["idle","sleep","perform"] and not soaring:
		var facing = Vector2(sin(heading),cos(heading))
		for reach in [0.3,0.6,0.9]:
			var ahead = height(place+facing*reach)
			if absf(ahead-h)>0.2:
				lift = 1.0
				goal = maxf(goal,ahead)
		if h-height_now < -0.25:
			lift = 1.0
	if soaring and (mode in ["idle","sleep","perform"] or (place.distance_to(target)<0.35 and soar>0.6 and not nav.blocked(place) and route.is_empty())):
		soaring = false
	if soaring:
		lift = 1.0
	flying = move_toward(flying,lift,delta*2.6)
	soar = move_toward(soar,1.0 if soaring else 0.0,delta*1.3)
	goal += 0.22*flying+soar*(0.95+0.10*sin(clock*2.4))
	if id=="ember" and (soar>0.02 or flying>0.05):
		goal = maxf(goal,maxf(footing(place),footing(place+Vector2(sin(heading),cos(heading))*0.55))+0.12)
	if id=="ember" and not indoors:
		# Encostado numa ladeira, o corpo largo se apoia nela em vez de entrar na pedra.
		goal = maxf(goal,footing(place,0.30)-0.12)
	goal = maxf(goal,climb)
	climb = -99.0
	if soar>0.02:
		# Em voo, mantém distância do que está embaixo e logo à frente.
		var ahead_at = place+Vector2(sin(heading),cos(heading))*0.5
		for o in blocks_near(ahead_at):
			var near = minf(place.distance_to(o.p),ahead_at.distance_to(o.p))
			if near<o.r+traits.body+0.25:
				goal = maxf(goal,height(o.p)+o.get("h",0.7)+0.25)
	if mode=="sleep":
		goal += 0.06
	goal += hop
	height_now = lerpf(height_now,goal,minf(delta*(16.0 if mode=="perform" else 5.0 if soar>0.3 else 3.2 if flying>0.05 or diving>0.0 else 9.0),1.0)) if delta>0 else goal
	if not swimming and id!="ember":
		height_now = maxf(height_now,stand-0.02)
	model.swim = move_toward(model.swim,1.0 if swimming else 0.0,delta*3.0)
	model.fly = flying
	if swimming:
		height_now = maxf(height_now,h+0.02)
	model.position = Vector3(place.x,height_now,place.y)
	model.rotation.y = heading+sin(clock*34.0)*0.16*wet+TAU*smoothstep(0.0,1.0,1.0-slip/1.1)*float(slip>0.0)
	model.rotation.z = sin(clock*34.0+1.0)*0.12*wet+ground_tilt.y
	# A cabeça continua nivelada enquanto o corpo acompanha a ladeira.
	model.level = ground_tilt*0.85
	var front = Vector3(sin(heading),0,cos(heading))
	breath.emitting = mode=="perform" and playthings.KINDS[subject.kind].accepts in ["fire","freeze"] and act<1.3 and act>0.15 or (sneeze_left>0.0 and sneeze_left<0.35) or (roar_left>0.0 and roar_left<1.5)
	breath.position = mouth(0.05)
	breath.direction = front+Vector3(0,1.3 if roar_left>0.0 else 0.1,0)
	if mode=="perform" and not subject.is_empty():
		# Sopra na direção do que está à frente, e não no vazio.
		breath.direction = (on_ground(subject.p,0.35)-breath.position).normalized()
	puff.emitting = (mode=="perform" and playthings.KINDS[subject.kind].accepts!="fire" and act<1.4) or wet>0.0
	puff.position = model.position+Vector3(0,0.5,0) if wet>0.0 else playthings.global_position+(on_ground(subject.p,0.15) if not subject.is_empty() else Vector3.ZERO)
	for pad in pads if not aside else []:
		var ripple = clampf(1.3-Vector2(pad.position.x,pad.position.z).distance_to(place),0.0,1.0)*model.swim
		pad.rotation = Vector3(sin(clock*5.0+pad.position.x)*0.22*ripple,0,cos(clock*4.4)*0.22*ripple)
		pad.position.y = 0.02+0.03*sin(clock*5.0)*ripple
	if not dream.is_empty():
		dream_level = move_toward(dream_level,1.0 if mode=="sleep" else 0.0,delta*(0.10 if mode=="sleep" else 0.02))
		for i in range(dream.size()):
			var k = clampf(dream_level*3.0-float(i)*0.22,0.0,1.0)
			dream[i].visible = k>0.01
			dream[i].scale = Vector3.ONE*maxf(k*1.9,0.01)
	model.rotation.x = lerpf(model.rotation.x,0.45 if diving>1.6 else (-0.3 if diving>0.0 and diving<0.7 else dive_nose)-ground_tilt.x,minf(delta*(9.0 if dive_nose!=0.0 else 8.0 if ground_tilt!=Vector2.ZERO else 4.0),1.0))
	listen(delta,h)
	dust.emitting = model.gait>0.6 and not swimming and flying<0.2 and h>water_level()
	if not aside:
		glowbugs.emitting = night>0.6 and rain<0.4
		glowbugs.position = Vector3(place.x,surface(place)+1.0,place.y)
	dust.position = model.position+Vector3(0,0.05,0)
	ring_wait -= delta
	if ring_wait<=0.0 and (swimming or (h<water_level() and model.gait>0.4)) and id!="ember":
		ring_wait = 0.45 if model.gait>0.4 else 0.95
		ring_at(place)
	for q in rings if not aside else []:
		q.age += delta
		if q.age<0.0:
			continue
		var life = q.age/1.6
		q.node.visible = life<1.0
		q.node.scale = Vector3(0.35+life*0.95*q.size,0.15,0.35+life*0.95*q.size)
		q.node.material_override.albedo_color.a = (0.55 if q.size<=1.0 else 0.85)*(1.0-clampf(life,0.0,1.0))
	bubbles.emitting = diving>0.0
	bubbles.position = Vector3(place.x,maxf(water_level()-0.3,h),place.y)
	model.sleeping = mode=="sleep"
	night_details(delta)
	if aside:
		return
	if shoal:
		shoal.step(delta)
	if forest:
		forest.step(delta)
	home.step(delta)
	for g in geysers:
		g.wait -= delta
		g.jet.emitting = g.wait<0.0
		if g.wait<-2.6:
			g.wait = rng.randf_range(9.0,22.0)
			if place.distance_to(g.p)<5.0:
				sound.emit("puff",0.6)
	for i in range(butterflies.size()):
		var a = clock*0.35+i*2.2
		var p = Vector2.from_angle(i*2.4)*(1.5+i*0.9)+Vector2(cos(a)*1.9+sin(clock*0.7+i)*0.5,sin(a*1.3)*1.8)
		var fly = butterflies[i]
		fly.position = Vector3(p.x,surface(p)+0.85+0.25*sin(clock*1.7+i),p.y)
		fly.rotation.y = -a
		for k in range(2):
			fly.get_child(k).rotation.z = (k*2-1)*(0.35+0.75*absf(sin(clock*9.0+i)))
		if butterfly_wanted(fly):
			fly.position.y += 0.35
	marker_life = maxf(0.0,marker_life-delta)
	marker.visible = marker_life>0
	marker.scale = Vector3.ONE*(1.6-marker_life*0.7)

# Deita o corpo na ladeira: mede o chão nas quatro patas e devolve a altura do meio
# delas. Na água, em casa e no ar, fica reto.
func lay_on_ground(delta: float, h: float) -> float:
	var want = Vector2.ZERO
	var stand = h
	if not swimming and not indoors and flying<0.2 and soar<0.05 and h>water_level()-0.2:
		var size: float = traits.scale*model.stature()
		var ahead = Vector2(sin(heading),cos(heading))*traits.front*0.48*size
		var side = Vector2(cos(heading),-sin(heading))*traits.body*0.72*size
		var a = height(place+ahead)
		var b = height(place-ahead)
		var c = height(place+side)
		var d = height(place-side)
		want = Vector2(atan2(a-b,ahead.length()*2.0),atan2(c-d,side.length()*2.0)).clampf(-0.75,0.75)
		if id=="ember":
			# O dragão se apoia na borda mais alta: inclina só um pouco.
			want *= 0.5
		else:
			stand = clampf((a+b+c+d)*0.25,h-0.20,h+0.08)
	ground_tilt = ground_tilt.lerp(want,minf(delta*8.0,1.0)) if delta>0.0 else want
	return stand

func butterfly_wanted(fly: Node3D) -> bool:
	for i in range(bodies.size()):
		if of(i,&"chase_left")>0.0 and is_same(of(i,&"chased"),fly):
			return true
	return false

# Três ondas, uma atrás da outra, e gotas para cima.
func splash_at(p: Vector2, force: float) -> void:
	for i in range(3):
		ring_at(p,-0.24*i,(2.6-0.5*i)*force)
	splash.position = Vector3(p.x,water_level()+0.04,p.y)
	splash.restart()
	sound.emit("splash",1.0)

func ring_at(p: Vector2, age: float = 0.0, size: float = 1.0) -> void:
	var oldest = rings[0]
	for q in rings:
		if q.age>oldest.age:
			oldest = q
	oldest.age = age
	oldest.size = size
	oldest.node.hide()
	oldest.node.position = Vector3(p.x,water_level()+0.025,p.y)

# Sons do corpo: passos, braçadas, asas, fogo e mergulhos.
func listen(delta: float, h: float) -> void:
	var pace = int(model.phase/PI)
	if pace!=stride:
		stride = pace
		if model.gait>0.5 and flying<0.2:
			if swimming:
				if pace%2==0:
					sound.emit("swim",1.0)
			elif h<water_level():
				sound.emit("splash",1.0)
			else:
				if not slick(place) and not indoors:
					tracks.leave_paw(place,heading,1.0 if pace%2==0 else -1.0,traits.scale*model.stature())
				sound.emit(("step_ice" if slick(place) else "step_snow") if id=="frost" else "step_stone" if id=="ember" else "step_grass",1.15 if id=="moss" else 1.0)
	flap_wait -= delta
	if flying>0.5 and flap_wait<=0.0:
		flap_wait = 0.37
		sound.emit("flap",1.0)
	if breath.emitting and not was_fire:
		sound.emit("puff" if id=="frost" else "fire",1.3 if sneeze_left>0.0 else 1.0)
	if breath.emitting:
		model.flare = 1.0
	was_fire = breath.emitting
	if (diving>0.0)!=was_diving:
		was_diving = diving>0.0
		sound.emit("plunge" if was_diving else "splash",1.0)
	if wet>0.97:
		sound.emit("shake",1.0)

func _process(delta: float) -> void:
	step(minf(delta,0.1))
	update_camera(delta)

# ---------------------------------------------------------------- câmera e toque

func update_camera(delta: float) -> void:
	var wanted = Vector3(0,0.1,0).lerp(Vector3(place.x,height_now+0.4,place.y),follow)
	var frame = Vector2(get_viewport().size)
	var tall = tan(deg_to_rad(camera.fov)*0.5)*100.0
	if camera.keep_aspect==Camera3D.KEEP_WIDTH:
		tall *= frame.y/maxf(frame.x,1.0)
	plane.scale.y = (tall+3.0)*(1.0+absf(camera.v_offset)*0.2)
	if look_here!=null:
		wanted = look_here
	# Sem os botões embaixo, o lugar deles volta a ser do mundo.
	camera.v_offset = move_toward(camera.v_offset,-0.10 if watching else room_below,delta*0.5)
	if watching and look_here==null:
		wanted = film(delta,wanted)
	focus = focus.lerp(wanted,minf(delta*(0.9+1.6*clampf(shot/3.0,0.0,1.0) if watching else 2.5),1.0))
	touched += delta
	if watching and touched>4.0:
		# Só observando: a câmera passeia devagar em volta dele.
		var calm = minf((touched-4.0)*0.3,1.0)
		yaw += delta*0.055*calm
		distance = lerpf(distance,near_shot if near_shot>0.0 else 8.2+2.4*sin(clock*0.07),delta*(0.5 if near_shot>0.0 else 0.25)*calm)
		pitch = lerpf(pitch,0.40+0.14*sin(clock*0.05+1.0),delta*0.25*calm)
	elif touched>3.0 and dodge_left<=0.0:
		direct(delta)
	# Sobe por cima de morros e pedras que entrariam na frente.
	# Basta conferir algumas vezes por segundo.
	peek_wait -= delta
	if peek_wait<=0.0:
		peek_wait = 0.2
		# Primeiro tenta ver tudo; se não der, basta que nada sólido tape: as plantas
		# já somem sozinhas na frente dele. Em último caso, chega mais perto.
		need_near = 1.0
		need_up = lift_for(false)
		if need_up<0.0:
			need_up = lift_for(true)
		if need_up<0.0:
			var best = 0.0
			for up in [0.0,0.24,0.48,0.72]:
				var clear = view_clear(yaw,minf(pitch+up,1.25),true)
				if clear>best+0.3:
					best = clear
					need_up = up
			if best>2.9:
				need_near = clampf((best-0.4)/distance,0.0,1.0)
			else:
				# Encostada em algo alto: perto demais seria dentro dele. Fica por cima.
				need_up = 0.72
			# Sem o seu dedo na tela, também dá um passo para o lado que mostra melhor.
			if touched>1.2:
				for turn_by in [0.3,-0.3,0.6,-0.6,0.9,-0.9,1.3,-1.3]:
					if view_clear(yaw+turn_by,minf(pitch+0.36,1.25),true)>=distance:
						dodge = turn_by
						dodge_left = 2.5
						break
	dodge_left = maxf(0.0,dodge_left-delta)
	if dodge_left>0.0 and touched>1.2:
		var part = signf(dodge)*minf(absf(dodge),delta*0.6)
		yaw += part
		dodge -= part
	tilt_up = lerpf(tilt_up,need_up,minf(delta*(4.0 if need_up>tilt_up else 1.2),1.0))
	come_near = lerpf(come_near,need_near,minf(delta*(5.0 if need_near<come_near else 1.0),1.0))
	camera.position = focus+aim(yaw,pitch+tilt_up)*distance*come_near
	camera.look_at(focus)
	var chest = Vector3(place.x,height_now+0.55,place.y)
	for mat in veils:
		mat.set_shader_parameter("eye",camera.position)
		mat.set_shader_parameter("pet",chest)
	sun.directional_shadow_max_distance = distance+7.0

func aim(a: float, b: float) -> Vector3:
	return Vector3(sin(a)*cos(b),sin(b),cos(a)*cos(b))

# Quanto a câmera precisa subir para ver a criatura; -1 se nem assim.
func lift_for(solid: bool) -> float:
	var up = 0.0
	while up<=0.72 and (up==0.0 or pitch+up<1.25):
		if view_clear(yaw,pitch+up,solid)>=distance:
			return up
		up += 0.09
	return -1.0

# Até onde a vista está livre, da criatura para a câmera.
func view_clear(a: float, b: float, solid: bool) -> float:
	var dir = aim(a,b)
	var t = 0.9
	while t<distance:
		var q = focus+dir*t
		var p = Vector2(q.x,q.z)
		if inside(p,1.0):
			var ground = height(p)
			if q.y<ground+(0.10 if t<1.6 else 0.30):
				return t
			for o in blocks_near(p):
				if indoors and o.has("home") or solid and o.has("veil"):
					continue
				var gap = p.distance_to(o.p)
				if gap<o.r+0.18 and q.y<ground+o.get("h",0.7) or o.has("cap") and gap<o.cap+0.15 and absf(q.y-ground-o.h*0.85)<o.h*0.25+0.15:
					return t
		t += 0.25
	return distance

# ---------------------------------------------------------------- só observando

# Há quanto tempo a câmera está no mesmo, e a distância quando algo merece ser visto
# de perto (0 quando não há nada especial).
var shot: float = 9.0
var near_shot: float = 0.0
# Quanto a cena sobe para caberem os botões.
var room_below: float = 0.0
const SHOT = 10.0
const LONG_SHOT = 40.0

# Quanto vale a pena olhar para ele agora.
func interest(i: int) -> float:
	var how: String = of(i,&"mode")
	if how=="sleep":
		return 0.2
	var much: float = {"perform":3.0,"tag":4.5,"flee":4.5,"share":4.0,"fetch":3.0,"chase":3.0,"hunt":3.0,"visit":1.4,"walk":1.0}.get(how,0.8)
	if of(i,&"indoors"):
		much *= 0.7
	for what in [[&"inventing",2.5],[&"meal",2.0],[&"treasure",2.0],[&"cargo",2.2]]:
		much += 0.0 if of(i,what[0]).is_empty() else what[1]
	much += 1.5 if of(i,&"soaring") else 0.0
	much += 2.0 if of(i,&"carrying") else 0.0
	much += 1.0 if of(i,&"pal_left")>0.0 or of(i,&"plan").has("pal") else 0.0
	much += 2.0 if of(i,&"roar_left")>0.0 else 0.0
	return much+(0.8 if of(i,&"model").trick_left>0.0 else 0.0)

# A câmera passa para quem está fazendo algo mais interessante, sem pular de um para o
# outro o tempo todo, e enquadra os dois quando estão juntos.
func film(delta: float, wanted: Vector3) -> Vector3:
	shot += delta
	if touched>4.0 and shot>SHOT and bodies.size()>1:
		var mine = interest(chosen)
		var best = chosen
		for i in range(bodies.size()):
			if i!=chosen and interest(i)>(interest(best) if best!=chosen else mine*1.3+0.5 if shot<LONG_SHOT else mine*0.75):
				best = i
		if best!=chosen:
			var since_touch = touched
			choose(best)
			touched = since_touch
			shot = 0.0
			wanted = Vector3(place.x,height_now+0.4,place.y)
	near_shot = 6.4 if interest(chosen)>=3.0 else 0.0
	if pal>=0 and pal<bodies.size() and pal!=chosen and (pal_left>0.0 or mode in ["tag","flee","share"]):
		var other: Vector3 = of(pal,&"model").position+Vector3(0,0.4,0)
		var gap = other.distance_to(wanted)
		if gap<4.5:
			near_shot = maxf(6.4,4.6+gap*1.1)
			return wanted.lerp(other,0.5)
	return wanted

# Sem o seu dedo na tela, a câmera procura o rosto dele, sem pressa.
func direct(delta: float) -> void:
	if mode=="sleep" or model.trick=="roll" and model.trick_left>0.0:
		return
	var side = wrapf(heading-yaw,-PI,PI)
	var ease_in = clampf((touched-3.0)*0.6,0.0,1.0)
	var room = 0.55 if mode in ["idle","perform"] else 1.25
	if absf(side)>room:
		yaw += clampf(side-signf(side)*room,-1.0,1.0)*delta*0.75*ease_in

func showcase() -> void:
	follow = 1.0
	yaw = 0.35
	pitch = 0.30
	distance = 8.6
	room_below = -0.28
	camera.v_offset = room_below
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.fov = 25

func immerse() -> void:
	follow = 1.0
	room_below = -0.5
	camera.v_offset = room_below
	pitch = 0.46
	distance = 8.6
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.fov = 38

func orbit(move_by: Vector2) -> void:
	touched = 0.0
	yaw -= move_by.x*0.008
	pitch = clampf(pitch+move_by.y*0.005,0.22,1.25)

func zoom(factor: float) -> void:
	touched = 0.0
	distance = clampf(distance*factor,4.5,32.0)

func home_hit(screen: Vector2) -> bool:
	return not indoors and home.touched_by(camera.project_ray_origin(screen),camera.project_ray_normal(screen))

func pet_hit(screen: Vector2) -> bool:
	var center = model.global_position+Vector3(0,0.42,0)
	var edge = center+camera.global_transform.basis.x*0.62
	var mid = camera.unproject_position(center)
	return screen.distance_to(mid) < mid.distance_to(camera.unproject_position(edge))

func ground_at(screen: Vector2) -> Variant:
	var from = camera.project_ray_origin(screen)
	var dir = camera.project_ray_normal(screen)
	var t = 1.0
	while t<60.0:
		var q = from+dir*t
		var p = Vector2(q.x,q.z)
		if inside(p,1.0) and q.y<=surface(p):
			return p
		t += 0.04
	return null
