extends "res://scripts/behavior.gd"
# A mente de um animal doméstico num lugar de verdade: escolhe o que fazer, em que ordem, e
# leva o corpo até lá andando como bicho, sem deslizar de lado nem girar feito pião.
#
# Serve para qualquer animal e qualquer lugar. Passo, pesos e manias são do morador e vêm do
# corpo dele (`traits`); cantos, cheiros, voltas e vistas são do lugar, que responde por
# `corners`, `rounds`, `sights`, `smells()` e `push_out()`. Aqui não entra nome de ninguém.
#
# Ninguém nasce preferindo nada: o gosto por fazer cada coisa (`habits`) e por cada canto
# (`likes`) nasce do que viveu, como nos outros moradores.

# O que vai fazer, passo a passo, e o passo de agora:
#   {"go":ponto}  {"face":ponto}  {"circle":ângulo}  {"stay":segundos}  {"sleep":segundos}
#   {"catch":true}, atrás do que jogaram, e {"do":função}, num instante só
# com "pose", "nose", "look", "trick", "alert", "say", "note" e "learn" por cima.
var todo: Array = []
var doing: Dictionary = {}
var left: float = 0.0
var going: float = 0.0         # velocidade de agora
var spin: float = 0.0          # giro de agora, em radianos por segundo
var turned: float = 0.0
var stuck: float = 0.0
var patience: float = 0.0
var gave_up: int = 0
var gaze: float = 0.0
var gaze_wait: float = 0.0

const TURN = 2.0               # o mais depressa que vira

func live(w: Node3D, delta: float) -> void:
	since += delta
	w.state.calm_down(delta)
	w.petted_left = maxf(0.0,w.petted_left-delta)
	w.notice_left = maxf(0.0,w.notice_left-delta)
	w.nap_left = maxf(0.0,w.nap_left-delta)
	if w.mode=="sleep":
		halt(w,delta)
		if wants_to_wake(w):
			wake(w)
	else:
		if doing.is_empty():
			if todo.is_empty():
				todo = choose(w)
			begin(w,todo.pop_front())
		if act(w,delta):
			gave_up += int(doing.has("go") and stuck>patience)
			if doing.has("learn"):
				w.state.live_through(doing.learn[0],doing.learn[1],doing.learn[2])
			if doing.has("note"):
				w.note(doing.note[0],doing.note[1],doing.note[2])
			if doing.has("corner"):
				rested(w,doing.corner)
			doing = {}
	if w.mode!="sleep":
		w.mode = "walk" if going>0.05 else "idle"
	settle(w,delta)
	look_around(w,delta)

# ---------------------------------------------------------------- o corpo

# Um passo de cada vez. Verdadeiro quando terminou.
func act(w: Node3D, delta: float) -> bool:
	var body = w.model
	if doing.has("sleep") or doing.has("do"):
		return true
	if doing.has("stay"):
		halt(w,delta)
		left -= delta
		return left<=0.0
	# Levanta primeiro, anda depois.
	if maxf(body.rear,body.fore)>0.10:
		halt(w,delta)
		return false
	if doing.has("go"):
		return steer(w,delta,doing.go,w.traits[doing.get("pace","speed")])
	if doing.has("catch"):
		return chase(w,delta)
	if doing.has("face"):
		var to: Vector2 = doing.face-w.place
		return pivot(w,delta,wrapf(atan2(to.x,to.y)-w.heading,-PI,PI),0.14)
	# Dá a volta em torno de si, como cachorro antes de deitar.
	return pivot(w,delta,doing.circle-turned,0.25)

func begin(w: Node3D, what: Dictionary) -> void:
	doing = what
	left = what.get("stay",0.0)
	turned = 0.0
	stuck = 0.0
	if what.has("go"):
		patience = 10.0+3.0*w.place.distance_to(what.go)/w.traits[what.get("pace","speed")]
	var body = w.model
	body.rest_as = what.get("pose","")
	body.nose_goal = float(what.get("nose",false))
	if what.has("catch"):
		patience = 16.0
	if what.has("do"):
		what.do.call()
	if what.has("trick"):
		body.do_trick(what.trick,left)
	if what.has("say"):
		w.say(w.state.pet_name+" "+what.say)
	if what.has("feel"):
		w.feel(what.feel)
	if what.has("sleep"):
		w.state.interact("sleep")
		w.mode = "sleep"
		w.napping = what.sleep>0.0      # posto na cama por você, espera você chamar
		w.nap_left = what.sleep

func forward(w: Node3D) -> Vector2:
	return Vector2(sin(w.heading),cos(w.heading))

# Anda para onde está virado e faz curva; não escorrega de lado até o alvo.
func steer(w: Node3D, delta: float, goal: Vector2, top: float) -> bool:
	var gap = w.place.distance_to(goal)
	var via: bool = doing.get("via",false)
	if gap<(0.50 if via else 0.10+going*0.10):
		return true
	var way: Vector2 = w.nav.next_point(w.place,goal,delta)-w.place
	var off = wrapf(atan2(way.x,way.y)-w.heading,-PI,PI)
	var wish = top*clampf(cos(off)*1.15,0.0,1.0)
	var blocked: bool = w.push_out(w.place+forward(w)*(w.traits.front+0.10),0.02)!=Vector2.ZERO
	if blocked and gap<w.traits.front:
		return true                 # o focinho já está lá
	if absf(off)>1.0 or blocked:
		wish = minf(wish,0.24)
	if not via:
		wish = minf(wish,0.22+sqrt(1.6*gap))
	# Alvo do lado e perto demais: sem reduzir, ficaria dando voltas em torno dele.
	wish = clampf(wish,0.16,maxf(0.16,gap*TURN*0.8))
	advance(w,delta,wish,clampf(off*3.6,-TURN,TURN))
	stuck += delta
	return stuck>patience           # não chegou: desiste e faz outra coisa

func pivot(w: Node3D, delta: float, off: float, enough: float) -> bool:
	advance(w,delta,0.16,clampf(off*3.6,-TURN,TURN))
	stuck += delta
	return absf(off)<enough or stuck>8.0

# Atrás do que jogaram, que ainda pode estar rolando, até ficar com o focinho em cima.
func chase(w: Node3D, delta: float) -> bool:
	if w.item.is_empty():
		return true
	var at = Vector2(w.item.node.position.x,w.item.node.position.z)
	var way: Vector2 = at-w.place
	var off = wrapf(atan2(way.x,way.y)-w.heading,-PI,PI)
	if way.length()<w.traits.front+0.12:
		if absf(off)<0.32:
			halt(w,delta)
			return going<0.12
		pivot(w,delta,off,0.0)
	else:
		steer(w,delta,at-way.normalized()*(w.traits.front-0.04),w.traits[doing.pace])
	return stuck>patience

func halt(w: Node3D, delta: float) -> void:
	advance(w,delta,0.0,0.0)

func advance(w: Node3D, delta: float, wish: float, turn: float) -> void:
	going = move_toward(going,wish,delta*(1.5 if wish>going else 2.4))
	spin = move_toward(spin,turn*clampf(0.35+going*5.0,0.0,1.0),delta*5.0)
	w.heading = wrapf(w.heading+spin*delta,-PI,PI)
	turned += spin*delta
	w.place = w.keep_out(w.place+forward(w)*going*delta)
	# O corpo é comprido: o focinho e a garupa também não entram em nada.
	for reach in [w.traits.front,-w.traits.back]:
		var push: Vector2 = w.push_out(w.place+forward(w)*(reach-signf(reach)*0.08),0.12)
		w.place += push.limit_length(delta*0.9)
	w.model.gait = clampf((going+absf(spin)*0.20)/0.42,0.0,1.0)

func settle(w: Node3D, delta: float) -> void:
	var stand: float = w.lay_on_ground(delta,w.height(w.place))
	w.height_now = lerpf(w.height_now,stand,minf(delta*9.0,1.0))
	var body = w.model
	body.position = Vector3(w.place.x,w.height_now,w.place.y)
	body.rotation = Vector3(-w.ground_tilt.x,w.heading,w.ground_tilt.y)
	# De costas para uma parede, recolhe a cauda para cima.
	body.tail_up = 1.5 if w.push_out(w.place-forward(w)*(w.traits.back+0.32),0.0)!=Vector2.ZERO else 1.0
	body.sleeping = w.mode=="sleep"
	body.mood = w.state.happiness/100.0
	body.night = w.night

# Para onde olha: o que chama a atenção agora ou, sem nada, um lado e outro.
func look_around(w: Node3D, delta: float) -> void:
	var at = doing.get("look")
	if w.petted_left>2.4:
		at = "you"
	if doing.get("alert",false):
		w.model.alert = maxf(w.model.alert,0.7)
	if at!=null:
		w.look_toward(w.camera.position if at is String else at)
		return
	gaze_wait -= delta
	if gaze_wait<=0.0:
		gaze_wait = w.rng.randf_range(1.4,4.2)
		gaze = w.rng.randf_range(-0.70,0.70) if w.rng.randf()<0.6 else 0.0
	# Andando, olha para onde vai virar.
	w.model.look_goal = Vector2(clampf(spin*0.22,-0.5,0.5) if going>0.05 else gaze,0.0)

# ---------------------------------------------------------------- as vontades

func choose(w: Node3D) -> Array:
	var s = w.state
	var rng: RandomNumberGenerator = w.rng
	if s.energy<=SLEEPY:
		return bed(w,rng.randf_range(90.0,180.0))
	# Com fome, vem pedir. Nunca passa disso: a sua ausência não é castigo.
	if s.fullness<HUNGRY and fresh("beg") and rng.randf()<0.5:
		remember("beg",{})
		var ask = seek(w)
		ask[-1].merge({"say":"está com fome.","feel":"food"},true)
		return ask
	var pull: Dictionary = w.traits.temper.duplicate()
	for key in pull:
		if LEANING.has(key):
			pull[key] *= 0.4+1.2*s.now_feels(LEANING[key])
		pull[key] *= s.fondness(key)
		if not fresh(key):
			pull[key] *= 0.35
	# De noite o lugar sossega.
	pull.tour *= 1.0-0.6*w.night
	pull.home *= 1.0+2.0*w.night
	var what = draw(rng,pull)
	remember(what,{})
	s.impress(what,rng.randf_range(-1.0,1.0))
	since = 0.0
	var plan: Array = {"tour":tour,"explore":explore,"watch":watch,"home":rest,"seek":seek,"wander":wander,"quirk":quirk}[what].call(w)
	# Entre uma coisa e outra, um instante parado.
	plan.append({"stay":rng.randf_range(0.5,1.8)*w.traits.rest})
	return plan

# Uma volta pelo lugar, às vezes parando para cheirar no caminho.
func tour(w: Node3D) -> Array:
	var rng: RandomNumberGenerator = w.rng
	var loop: Array = w.rounds[rng.randi()%w.rounds.size()].duplicate()
	if rng.randf()<0.5:
		loop.reverse()
	var first = 0
	for i in range(loop.size()):
		if loop[i].distance_to(w.place)<loop[first].distance_to(w.place):
			first = i
	var plan = []
	var pace = "trot" if rng.randf()<0.25 else "speed"
	for p in loop.slice(first)+loop.slice(0,first):
		plan.append({"go":w.nav.free_spot(p),"pace":pace,"via":true})
		if rng.randf()<0.20:
			plan.append({"stay":rng.randf_range(1.4,2.8),"nose":true})
	plan[0].say = "foi dar uma volta."
	plan[-1].learn = ["deu a volta em tudo","curious",0.0005]
	return plan

# Cheira uma coisa de perto e, às vezes, dá a volta nela.
func explore(w: Node3D) -> Array:
	var rng: RandomNumberGenerator = w.rng
	var all: Array = w.smells().filter(func(s): return w.nav.walkable(w.place,s.p))
	if all.is_empty():
		return wander(w)
	var weight = func(s): return (1.0 if fresh(s.name) else 0.12)/(1.0+0.25*w.place.distance_to(s.p))
	var first = lot(rng,all,weight)
	remember(first.name,{})
	return smell(w,first,all)

# De perto: chega, cheira, e às vezes dá a volta e cheira do outro lado.
func smell(w: Node3D, first: Dictionary, all: Array) -> Array:
	var rng: RandomNumberGenerator = w.rng
	var plan = sniff(rng,first)
	# A primeira vez de cada coisa vai para o livrinho; as outras, não.
	plan[-1].note = ["descoberta","cheirou "+first.name+" pela primeira vez",first.name]
	plan[-1].say = "está cheirando "+first.name+"."
	var again = all.filter(func(s): return s.name==first.name and s.p.distance_to(first.p)>0.4 and s.p.distance_to(first.p)<1.6)
	if not again.is_empty() and rng.randf()<0.5:
		plan += sniff(rng,again[rng.randi()%again.size()])
	if rng.randf()<0.4:
		plan.append({"stay":rng.randf_range(1.0,2.0),"alert":true})
	plan[-1].learn = ["foi ver de que era o cheiro","curious",0.0005]
	return plan

func sniff(rng: RandomNumberGenerator, what: Dictionary) -> Array:
	return [{"go":what.p,"pace":"amble"},{"face":what.at},{"stay":rng.randf_range(2.2,4.6),"nose":true}]

# Observa: escolhe uma vista e fica atento a ela.
func watch(w: Node3D) -> Array:
	var rng: RandomNumberGenerator = w.rng
	var sight: Dictionary = lot(rng,w.sights,func(s): return 1.0 if fresh(s.say) else 0.2)
	remember(sight.say,{})
	var plan = []
	if rng.randf()<0.7:
		plan.append({"go":w.nav.free_spot(sight.from),"pace":"speed"})
	var pose = lot(rng,["sit","","lie"],func(p): return {"sit":1.0,"":0.5,"lie":0.3}[p])
	plan.append({"face":Vector2(sight.at.x,sight.at.z)})
	plan.append({"stay":rng.randf_range(6.0,13.0)*w.traits.rest,"pose":pose,"look":sight.at,"alert":true,"say":"parou para olhar "+sight.say+"."})
	return plan

# Descansa num canto: chega, dá a volta em torno de si e deita.
func rest(w: Node3D) -> Array:
	var rng: RandomNumberGenerator = w.rng
	var plan = lie_down(w)
	plan.append({"stay":rng.randf_range(18.0,42.0)*w.traits.rest,"pose":"lie","corner":plan[0].corner_name,"say":"se deitou "+plan[0].corner_name+".","note":["casa","descansou "+plan[0].corner_name,"canto"]})
	if rng.randf()<0.45:
		plan.append({"stay":2.4,"trick":"stretch"})
	return plan

func bed(w: Node3D, seconds: float) -> Array:
	var plan = lie_down(w)
	plan.append({"stay":3.0,"pose":"lie","corner":plan[0].corner_name})
	plan.append({"sleep":seconds,"pose":"lie","say":"dormiu "+plan[0].corner_name+".","note":["casa","dormiu "+plan[0].corner_name,"soneca"]})
	return plan

func lie_down(w: Node3D) -> Array:
	var rng: RandomNumberGenerator = w.rng
	var corner = pick_corner(w)
	var way = corner.turn+rng.randf_range(-0.35,0.35)
	return [{"go":w.nav.free_spot(corner.p),"corner_name":corner.say},{"circle":rng.randf_range(4.2,6.2)*(1.0 if rng.randf()<0.5 else -1.0)},{"face":corner.p+Vector2(sin(way),cos(way))*9.0}]

func pick_corner(w: Node3D) -> Dictionary:
	var corner: Dictionary = lot(w.rng,w.corners,func(c): return (1.0+0.15*minf(w.state.likes.get("canto:"+c.say,0),12.0))*(1.0 if fresh(c.say) else 0.4))
	remember(corner.say,{})
	return corner

# Descansou bem aqui: da próxima vez este canto chama um pouco mais. Quando um deles se destaca
# de vez, é um marco na vida.
func rested(w: Node3D, corner: String) -> void:
	var before: String = w.state.favorite_corner()
	w.state.enjoy("canto:"+corner,1)
	var now: String = w.state.favorite_corner()
	if now!="" and now!=before:
		w.teller = w.state
		w.milestone.emit(w.state.pet_name+" já tem um canto preferido: "+now+".")
		w.note("marco","escolheu um canto preferido: "+now,"canto")

# Já deitado num canto, sem ter andado até lá: ao abrir o jogo.
func lying(w: Node3D, corner: Dictionary, seconds: float) -> void:
	w.place = w.nav.free_spot(corner.p)
	w.heading = corner.turn
	attend([{"stay":seconds,"pose":"lie"}])
	w.model.rest_as = "lie"
	w.model.rear = 1.0
	w.model.fore = 1.0

# Vem para perto de você, senta e encara.
func seek(w: Node3D) -> Array:
	var rng: RandomNumberGenerator = w.rng
	return [{"go":w.nav.free_spot(w.toward_you(rng.randf_range(0.8,1.8)))},face_you(w),
		{"stay":rng.randf_range(4.0,8.0),"pose":"sit" if rng.randf()<0.7 else "","look":"you","alert":true,"say":"veio ficar pertinho de você.","learn":["ficou perto de você","social",0.0005]}]

func face_you(w: Node3D) -> Dictionary:
	return {"face":Vector2(w.camera.position.x,w.camera.position.z)}

func wander(w: Node3D) -> Array:
	var rng: RandomNumberGenerator = w.rng
	var nose = rng.randf()<0.4
	return [{"go":w.nav.free_spot(w.place+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(1.0,3.2)),"pace":"amble" if nose else "speed","nose":nose},
		{"stay":rng.randf_range(1.0,3.0),"nose":nose and rng.randf()<0.5}]

func quirk(w: Node3D) -> Array:
	var list: Array = w.traits.quirks.filter(func(q): return fresh(q[0]))
	if list.is_empty():
		return wander(w)
	var one = list[w.rng.randi()%list.size()]
	remember(one[0],{})
	return [{"stay":one[1],"trick":one[0],"say":one[2]}]

# Sorteio com pesos.
func lot(rng: RandomNumberGenerator, list: Array, weight: Callable) -> Variant:
	var total = 0.0
	for one in list:
		total += weight.call(one)
	var roll = rng.randf()*total
	for one in list:
		roll -= weight.call(one)
		if roll<=0.0:
			return one
	return list[-1]

# ---------------------------------------------------------------- o que vem de você

func attend(plan: Array) -> void:
	todo = plan
	doing = {}

# Chamado: vem trotando, senta e olha para você.
func called(w: Node3D, p: Vector2) -> void:
	attend([{"go":w.nav.free_spot(p),"pace":"trot"},face_you(w),{"stay":3.5,"pose":"sit","look":"you","alert":true}])

# Você apontou uma coisa: vai ver de perto. Falso se não há por onde chegar.
func sent(w: Node3D, name_of: String, at: Vector2) -> bool:
	var all: Array = w.smells()
	var near = all.filter(func(s): return s.at==at and w.nav.walkable(w.place,s.p))
	if near.is_empty():
		return false
	near.sort_custom(func(a,b): return w.place.distance_to(a.p)<w.place.distance_to(b.p))
	attend(smell(w,near[0],all))
	todo[0].say = "foi ver "+name_of+"."
	return true

# Jogaram alguma coisa: corre até ela. O de comer, come ali mesmo. A bola, traz de volta quando
# dá vontade, e a vontade vem do jeito e do que já viveu com ela.
func fetch(w: Node3D) -> void:
	var keen = clampf((0.5+0.6*w.state.now_feels("playful"))*sqrt(w.state.fondness("play")),0.25,0.97)
	var brings: bool = w.rng.randf()<keen
	attend([{"catch":true,"pace":"trot"},{"stay":0.8,"nose":true},{"do":func(): reached(w,brings)}])

func reached(w: Node3D, brings: bool) -> void:
	if not w.at_nose():
		todo = [{"stay":2.4,"alert":true,"say":"não alcançou, e desistiu."}]
	elif w.item.kind=="food":
		todo = [{"do":w.bite},{"stay":1.0,"nose":true},{"do":w.finish_snack},{"stay":1.6,"look":"you"}]
	elif brings:
		w.item.held = true
		todo = [{"stay":0.4},{"go":w.nav.free_spot(w.toward_you(w.rng.randf_range(1.2,2.4))),"pace":"trot"},face_you(w),{"do":w.give_back},
			{"stay":5.0,"pose":"sit","look":"you","alert":true}]
	else:
		w.state.impress("play",-0.3)
		todo = [{"stay":1.4,"nose":true,"say":"cheirou a bola e a deixou ali."},{"stay":3.0,"pose":"sit","look":"you"}]

# Ganhou carinho: para o que estava fazendo e aproveita. Deitado, continua deitado. Se ia atrás
# de alguma coisa, depois continua.
func petted(w: Node3D) -> void:
	if doing.has("stay"):
		left = maxf(left,3.0)
	elif not w.item.is_empty() and not doing.is_empty():
		todo.push_front(doing)
		todo.push_front({"stay":2.0,"look":"you"})
		doing = {}
	else:
		attend([{"stay":3.0,"look":"you"}])

func wake(w: Node3D) -> void:
	w.state.interact("sleep")
	w.mode = "idle"
	w.napping = false
	w.say(w.state.pet_name+" acordou.")
	# Fica deitado um instante, estica o corpo e se sacode.
	attend([{"stay":1.8,"pose":"lie"},{"stay":2.4,"trick":"stretch"},{"stay":1.2,"trick":"shake"}])
