extends Node
# Todo o áudio do jogo. O mundo aberto pede sons pelo nome; aqui ficam volumes,
# variações, ambiente que muda com noite e chuva, e a escolha de mudo.

const SETTINGS = "user://settings.cfg"
const LEVELS = ["all","effects","mute"]
# Volume em dB. O que não está na lista usa BASE.
const BASE = -11.0
const VOLUME = {"step_grass":-19.0,"step_stone":-19.0,"step_snow":-18.0,"step_ice":-21.0,"slide_ice":-15.0,"freeze":-13.0,"splash":-17.0,"swim":-18.0,"flap":-20.0,"dig":-15.0,"puff":-17.0,"munch":-8.0,"bell":-9.0,"fire":-8.0,"tap":-19.0,"open":-15.0,"sparkle":-14.0,"party":-12.0,"grow":-14.0,"snore":-17.0,"throw":-17.0,"kick":-11.0,"plunge":-11.0,"voice":-9.0,"yard_sniff":-17.0}
const MANY = {"step_snow":3,"step_ice":3,"step_grass":3,"step_stone":3,"splash":3}
const AMBIENT = -13.0
const MUSIC = -20.0
const SILENCE = -60.0

var level: String = "all"
var bank: Dictionary = {}
var voices: Array[AudioStreamPlayer] = []
var loops: Dictionary = {}
var goals: Dictionary = {}
var heard: Dictionary = {}
var clock: float = 0.0
var played: int = 0

func _ready() -> void:
	var config = ConfigFile.new()
	if config.load(SETTINGS)==OK and LEVELS.has(config.get_value("audio","level","all")):
		level = config.get_value("audio","level","all")
	# Volume pensado para alto-falante de celular, com limitador contra estouro.
	if AudioServer.get_bus_effect_count(0)==0:
		AudioServer.set_bus_volume_db(0,5.0)
		var guard = AudioEffectHardLimiter.new()
		guard.ceiling_db = -7.0
		AudioServer.add_bus_effect(0,guard)
	for i in range(10):
		var player = AudioStreamPlayer.new()
		add_child(player)
		voices.append(player)
	for id in ["spore","ember","moss","frost","yard"]:
		add_loop("amb_"+id)
		add_loop("music_"+id)
	add_loop("amb_night")
	add_loop("amb_rain")
	add_loop("amb_snow")

func add_loop(sound: String) -> void:
	var player = AudioStreamPlayer.new()
	player.stream = load("res://sounds/"+sound+".ogg")
	player.stream.loop = true
	player.volume_db = SILENCE
	add_child(player)
	loops[sound] = player
	goals[sound] = 0.0

func next_level() -> String:
	level = LEVELS[(LEVELS.find(level)+1)%LEVELS.size()]
	var config = ConfigFile.new()
	config.set_value("audio","level",level)
	config.save(SETTINGS)
	return level

func stream(sound: String) -> AudioStream:
	if not bank.has(sound):
		var path = "res://sounds/"+sound+".wav"
		bank[sound] = load(path) if ResourceLoader.exists(path) else null
	return bank[sound]

func play(sound: String, pitch: float = 1.0, kind: String = "") -> void:
	if level=="mute":
		return
	# O mesmo som não se atropela.
	if clock-heard.get(sound,-1.0)<0.07:
		return
	heard[sound] = clock
	var file = sound+str(randi()%MANY[sound]+1) if MANY.has(sound) else sound
	var what = stream(file)
	if what==null:
		push_error("Som inexistente: "+file)
		return
	var chosen = voices[0]
	for player in voices:
		if not player.playing:
			chosen = player
			break
	chosen.stream = what
	chosen.volume_db = VOLUME.get(kind if kind!="" else sound,BASE)
	chosen.pitch_scale = pitch*randf_range(0.94,1.06)
	chosen.play()
	played += 1

# Voz da criatura: o sentimento escolhe a fala.
func speak(id: String, feeling: String, pitch: float = 1.0) -> void:
	if feeling=="happy" and randf()<0.5:
		feeling = "happy2"
	play(id+"_"+feeling,pitch,"snore" if feeling=="snore" else "voice")

func scene(id: String, night: float, rain: float) -> void:
	for key in goals:
		goals[key] = 0.0
	if id!="":
		goals["amb_"+id] = lerpf(1.0,0.35,night)*lerpf(1.0,0.45,rain)
		goals["amb_night"] = night*(1.0-rain*0.8)*0.8
		goals["amb_snow" if id=="frost" else "amb_rain"] = rain
		goals["music_"+id] = lerpf(1.0,0.6,night)

func _process(delta: float) -> void:
	clock += delta
	for key in loops:
		var player: AudioStreamPlayer = loops[key]
		var music: bool = key.begins_with("music_")
		var share: float = goals[key]
		if level=="mute" or (music and level!="all"):
			share = 0.0
		var top = MUSIC if music else AMBIENT
		var now = db_to_linear(player.volume_db)
		now = move_toward(now,share*db_to_linear(top),delta*db_to_linear(top)*0.7)
		player.volume_db = linear_to_db(maxf(now,0.001))
		# Laço calado não gasta bateria.
		if now>0.0011 and not player.playing:
			player.play(randf()*player.stream.get_length() if not music else 0.0)
		elif now<=0.0011 and player.playing:
			player.stop()
