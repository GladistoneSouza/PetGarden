extends SceneTree

const State = preload("res://scripts/pet_state.gd")
const Collection = preload("res://scripts/collection.gd")
const World = preload("res://scripts/world.gd")
var failures := 0
var checks := 0

func check(condition: bool, description: String) -> void:
	checks += 1
	if condition:
		print("PASS: "+description)
	else:
		failures += 1
		printerr("FAIL: "+description)

func _initialize() -> void:
	call_deferred("run")

func until(world: Node, seconds: float, done: Callable) -> bool:
	for i in range(int(seconds/0.05)):
		world.step(0.05)
		if done.call():
			return true
	return false

func run() -> void:
	test_state()
	test_collection()
	for id in ["spore","ember","moss"]:
		await test_world(id)
	await test_app()
	print("CHECKS: %d; FAILURES: %d" % [checks,failures])
	quit(1 if failures else 0)

func test_state() -> void:
	var s = State.new()
	check(s.interact("feed") and s.fullness==82,"feeding increases fullness")
	check(s.interact("pet") and s.happiness==81,"petting increases happiness")
	check(s.interact("play") and s.energy==70 and s.bond==3,"playing uses energy, bond grows")
	s.fullness = 100
	check(not s.interact("feed"),"full pet rejects food")
	s.interact("sleep")
	check(not s.interact("pet"),"sleep blocks petting")
	s.tick()
	check(s.energy==74,"sleep recovers energy")
	s.interact("sleep")
	for i in range(500):
		s.tick()
	check(s.fullness>=30 and s.happiness>=40 and s.energy>=25,"no suffering below floors")
	check(s.restore({"version":1,"species":"ember","name":" ","fullness":-20,"energy":"wrong","likes":{"a":99,"b":"x"},"grown":[1]}),"malformed fields handled")
	check(s.pet_name=="Faísca" and s.fullness==0 and s.energy==80 and s.likes=={"a":50,"b":0} and s.grown.is_empty(),"invalid values normalized")

func test_collection() -> void:
	var path = "user://test_collection.json"
	var c = Collection.new()
	c.pets.ember.bond = 9
	c.pets.moss.rename("Broto")
	c.pets.moss.grown["sprout0"] = 2
	check(c.save(path),"collection saved")
	var d = Collection.new()
	check(d.load_save(path) and d.snapshot()==c.snapshot(),"collection round trip keeps pets separate")
	var old = Collection.new()
	check(old.restore({"version":1,"species":"spore","name":"Pipoca","fullness":55,"happiness":66,"energy":77,"bond":12,"sleeping":false}),"0.2 save accepted")
	check(old.pets.spore.pet_name=="Pipoca" and old.pets.spore.bond==12 and old.pets.ember.bond==0,"0.2 progress goes to its own species")
	check(not old.restore({"version":7}) and not old.restore([]),"unknown saves rejected")
	var f = FileAccess.open(path,FileAccess.WRITE)
	f.store_string("bad")
	f.close()
	check(not d.load_save(path),"broken file rejected")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func test_world(id: String) -> void:
	var s = State.new()
	s.species = id
	s.rename("")
	var w = World.new()
	var started = Time.get_ticks_msec()
	root.add_child(w)
	w.set_process(false)
	w.setup(id,s)
	print("INFO: %s world built in %d ms" % [id,Time.get_ticks_msec()-started])
	await process_frame
	w.wait = 999
	check(w.call_to(Vector2(1.2,2.6)) and until(w,40,func(): return w.mode=="idle"),id+" walks where it is called")
	w.wait = 999
	s.fullness = 50
	check(w.throw_item("food",Vector2(-0.6,2.9)) and until(w,50,func(): return w.item.is_empty()) and s.fullness==62,id+" fetches and eats food")
	w.wait = 999
	s.energy = 80
	check(w.throw_item("ball",Vector2(0,2.4)) and until(w,80,func(): return w.item.is_empty()) and s.energy==70,id+" chases the ball")
	for o in w.playthings.list:
		w.wait = 999
		var before = o.stage
		w.visit(o)
		var ok = until(w,60,func(): return o.stage>before)
		check(ok,id+" uses "+o.key)
	var lost = []
	for o in w.playthings.list:
		w.visit(o)
		if w.target.distance_to(o.p)>o.r+w.traits.front+0.5:
			lost.append(o.key)
	for spot in w.spots:
		if w.nav.free_spot(spot[1]).distance_to(spot[1])>1.2:
			lost.append(spot[0])
	check(lost.is_empty(),id+" can reach everything in its world "+str(lost))
	w.mode = "idle"
	var fav = w.playthings.list[0]
	w.last_subject = {}
	w.visit(fav)
	until(w,60,func(): return w.last_subject==fav and w.mode=="idle")
	var liked = s.likes.get(fav.key,0)
	w.caress()
	check(s.likes[fav.key]==liked+3,id+" learns from praise")
	w.toggle_sleep()
	check(until(w,60,func(): return w.mode=="sleep") and s.sleeping and w.place.distance_to(w.traits.bed)<0.3,id+" goes to bed")
	check(not w.call_to(Vector2.ZERO) and w.night>=0.0,id+" is not disturbed asleep")
	until(w,5,func(): return false)
	check(w.night>0.95 and w.model.sleeping,id+" sleeps at night")
	w.toggle_sleep()
	check(w.mode=="idle" and not s.sleeping,id+" wakes up")
	# Meia hora de vida própria: nunca sai da ilha nem fica preso.
	var safe = true
	var modes = {}
	var swam = false
	var flew = false
	var dived = false
	var longest = 0.0
	var pierced = 0
	var worst = ""
	for i in range(36000):
		w.step(0.05)
		modes[w.mode] = true
		swam = swam or w.swimming
		flew = flew or w.soar>0.9
		dived = dived or w.diving>0
		longest = maxf(longest,w.stuck if w.mode in ["walk","visit"] else 0.0)
		if w.mode in ["walk","visit","fetch","chase","idle"]:
			for o in w.obstacles:
				if w.place.distance_to(o.p)<o.r+w.traits.body*0.9 and w.height_now<w.height(o.p)+o.get("h",0.7)-0.1:
					pierced += 1
					worst = "%s em %s perto de %s r %.2f, voo %.2f altura %.2f alvo %s" % [w.mode,w.place,o.p,o.r,w.soar,w.height_now-w.height(o.p),w.target]
		if not w.inside(w.place,0.92) or is_nan(w.height_now) or w.height_now<w.height(w.place)-0.35:
			safe = false
	# Parado mesmo: sem andar, sem brincar e sem nenhum truque.
	var still = 0
	var awake = 0
	var did = {}
	var noises = {}
	w.sound.connect(func(what,_p): noises[what] = noises.get(what,0)+1)
	w.voice.connect(func(feeling): noises["voz "+feeling] = noises.get("voz "+feeling,0)+1)
	w.happened.connect(func(text): did[text] = true)
	for i in range(12000):
		w.step(0.05)
		w.model._process(0.05)
		s.energy = 80
		if w.mode!="sleep":
			awake += 1
			if w.mode=="idle" and w.model.trick_left<=0.0 and w.model.reaction<=0.0 and w.spin_left<=0.0:
				still += 1
	print("INFO: %s idle %d%% of the time, %d different moments in 10 min" % [id,100*still/maxi(awake,1),did.size()])
	print("INFO: sounds in 10 min ",id," ",noises)
	check(noises.size()>=8,id+" makes many sounds")
	check(awake>6000 and still<awake*0.35 and did.size()>=20,id+" keeps busy")
	check(pierced==0,id+" never walks through scenery (%d, %s)" % [pierced,worst])
	check(safe,id+" stays on its island for 30 minutes")
	check(modes.has("walk") and modes.has("perform") and modes.has("idle"),id+" explores and plays on its own")
	check(longest<39.0,id+" never gets stuck (longest trip %.1fs)" % longest)
	if id=="spore":
		check(swam and dived,"Mochi swims and dives")
	if id=="ember":
		check(flew,"dragon flies")
	var plant = null
	for o in w.playthings.list:
		if w.playthings.KINDS[o.kind].has("fresh"):
			plant = o
	if plant:
		s.energy = 80
		w.mode = "idle"
		w.weather = "day"
		w.wait = 0.1
		for o in w.playthings.list:
			o.thirst = 0.0
			o.wilted = false
		plant.wilted = true
		var stage = plant.stage
		check(until(w,90,func(): return not plant.wilted) and plant.stage==stage,id+" notices a wilted plant and heals it on its own")
		until(w,8,func(): return false)
		w.mode = "idle"
		w.wait = 999
		plant.wilted = true
		w.weather = "rain"
		w.step(0.05)
		check(not plant.wilted,"rain waters plants")
	w.mode = "idle"
	w.weather = "day"
	w.wait = 0.05
	s.energy = 80
	s.fullness = 35
	w.mind.recent.clear()
	var asked = {}
	w.happened.connect(func(text): asked["beg"] = asked.get("beg",false) or text.contains("fome"))
	check(until(w,60,func(): return asked.get("beg",false)),id+" asks for food when hungry")
	s.fullness = 80
	w.mode = "idle"
	w.place = w.nav.free_spot(Vector2(-3.0,3.4))
	w.step(0.05)
	for i in range(4):
		w.caress()
	check(w.model.trick=="roll",id+" rolls over after lots of petting")
	w.model.trick_left = 0.0
	w.mode = "idle"
	w.wait = 0.1
	s.energy = 28
	check(until(w,60,func(): return w.mode=="sleep"),id+" naps when tired")
	s.energy = 95
	w.step(0.05)
	check(w.mode=="idle" and not s.sleeping,id+" wakes from a nap by itself")
	w.queue_free()
	await process_frame

func test_app() -> void:
	var app = load("res://main.tscn").instantiate()
	root.add_child(app)
	while app.worlds.size()<3:
		await process_frame
	await process_frame
	# Todo som pedido no código precisa existir.
	var missing = []
	for id in ["spore","ember","moss"]:
		for feeling in ["happy","happy2","excited","curious","ask","yawn","hum","grumble","snore"]:
			if app.sounds.stream(id+"_"+feeling)==null:
				missing.append(id+"_"+feeling)
	for what in ["step_grass1","step_grass3","step_stone2","splash3","swim","plunge","bubbles","flap","fire","shake","boing","dig","grow","puff","bell","crack","sparkle","party","munch","kick","throw","tap","open","ember_sneeze"]:
		if app.sounds.stream(what)==null:
			missing.append(what)
	check(missing.is_empty(),"every sound exists "+str(missing))
	var before_mute = app.sounds.level
	while app.sounds.level!="mute":
		app.sounds.next_level()
	var count = app.sounds.played
	app.sounds.play("tap")
	check(app.sounds.played==count,"mute silences everything")
	app.sounds.next_level()
	app.sounds.play("tap")
	check(app.sounds.played==count+1 and app.sounds.level=="all","sound comes back")
	check(app.worlds.size()==3 and app.gallery.visible and not app.habitat.visible,"opens on the gallery")
	app.cards.ember.button.pressed.emit()
	await process_frame
	check(app.open_id=="ember" and app.habitat.visible and app.name_edit.text=="Faísca","card opens its world")
	app.name_edit.text = "Brasinha"
	app.show_gallery()
	check(app.collection.pets.ember.pet_name=="Brasinha" and app.cards.ember.name.text=="Brasinha","rename reaches the gallery")
	check(app.collection.pets.spore.pet_name=="Mochi","other pets keep their names")
	app.enter("spore")
	await process_frame
	await process_frame
	app.use_tool("weather")
	check(app.worlds.spore.weather=="night" and app.tools.weather.label.text=="Noite","weather button cycles")
	var w = app.worlds.spore
	w.wait = 999
	w.update_camera(10.0)
	var before = app.collection.pets.spore.bond
	var at = w.camera.unproject_position(w.model.global_position+Vector3(0,0.42,0))
	app.tap(at*app.stage.size/Vector2(app.views.spore.size))
	check(app.collection.pets.spore.bond==before+1,"tapping the pet caresses it")
	var spot = w.camera.unproject_position(w.on_ground(Vector2(1.0,3.2)))
	var found = w.ground_at(spot)
	check(found!=null and found.distance_to(Vector2(1.0,3.2))<0.15,"tap finds the ground under the finger")
	app.queue_free()
	await process_frame
