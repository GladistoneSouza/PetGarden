extends Node3D
# O que a câmera atravessa. Árvore, pedra, cristal ou brinquedo colado na lente, e árvore na
# frente da criatura, some inteiro e aos poucos: nada de pontinhos, nem tronco sem copa.
#
# Inteira, cada coisa é opaca e comum. Só enquanto some ela ganha um fantasma translúcido em
# duas demãos: a primeira marca a distância sem pintar, a segunda pinta só o que está na
# frente. Assim galho, tronco e copa viram uma figura só. A original continua fazendo a sombra.

# Altura e largura, para medir de perto o que é alto. O resto usa o tamanho da própria malha.
const TALL = {"crown":[0.0,1.0],"trunk":[1.9,0.40],"pine":[1.5,0.50],"snowpine":[1.5,0.50],"palm":[2.2,0.85],"bamboo":[2.2,0.60],"hoop":[2.8,0.75]}

var eye := Vector3(0,50,0)
var pet := Vector3.ZERO
var things: Array = []
var close: Array = []
var wait: float = 0.0
var turn: int = 0
var warmed: bool = false
var known: Dictionary = {}

# Uma coisa: pedaços que somem juntos. line: some também quando tapa a criatura.
func thing(line: bool) -> Dictionary:
	var t = {"parts":[],"line":line,"seen":1.0,"goal":1.0}
	things.append(t)
	return t

# spots: pontos da malha e a largura em volta deles, no tamanho da própria malha.
static func spots_of(mesh: Mesh, kind: String) -> Array:
	if TALL.has(kind):
		var how = TALL[kind]
		return [[Vector3.ZERO,how[1]]] if how[0]==0.0 else range(4).map(func(i): return [Vector3(0,how[0]*i/3.0,0),how[1]])
	var box = mesh.get_aabb()
	return [[box.get_center(),(box.size.x+box.size.y+box.size.z)/6.0]]

# Um objeto só. whole: quem ele acompanha (a copa e o tronco acompanham a árvore).
# line: some também quando tapa a criatura; as plantas de TALL sempre.
func add(node: MeshInstance3D, kind: String = "", whole: Node = null, line: bool = false) -> void:
	var key = (whole if whole else node).get_instance_id()
	if not known.has(key):
		known[key] = thing(line or TALL.has(kind))
	node.set_meta("fades",true)
	known[key].parts.append({"node":node,"spots":spots_of(node.mesh,kind) if node.mesh else [],"kind":kind,"mesh":node.mesh})

# Uma das muitas cópias de uma malha. Enquanto some, sai do conjunto e vira um objeto só.
func add_copy(t: Dictionary, many: MultiMeshInstance3D, index: int, at: Transform3D, col: Color, kind: String) -> void:
	t.parts.append({"many":many,"index":index,"at":at,"col":col,"spots":spots_of(many.multimesh.mesh,kind),"kind":kind})

func gone(part: Dictionary) -> bool:
	return part.has("node") and not is_instance_valid(part.node)

func place_of(part: Dictionary) -> Transform3D:
	return part.at if part.has("at") else part.node.global_transform

# Quanto se vê de um ponto: 1 inteiro, 0 sumido.
func clear(at: Vector3, size: float, line: bool) -> float:
	var hides = 1.0-smoothstep(size+1.4,size+3.4,at.distance_to(eye))
	if line and hides<1.0:
		var way = pet-eye
		var t = (at-eye).dot(way)/maxf(way.length_squared(),0.001)
		if t<0.96:
			var off = at.distance_to(eye+way*clampf(t,0.0,1.0))
			hides = maxf(hides,(1.0-smoothstep(size+0.25,size+1.15,off))*(1.0-smoothstep(0.86,0.96,t)))
	return 1.0-hides

func measure(t: Dictionary) -> float:
	var seen = 1.0
	for part in t.parts:
		if part.has("node"):
			if gone(part) or not part.node.is_visible_in_tree():
				continue
			if part.node.mesh!=part.mesh:
				# A planta cresceu: outra malha, outro tamanho.
				part.mesh = part.node.mesh
				part.spots = spots_of(part.mesh,part.kind) if part.mesh else []
		var at = place_of(part)
		var size = at.basis.x.length()
		for s in part.spots:
			seen = minf(seen,clear(at*s[0],s[1]*size,t.line))
			if seen<=0.0:
				return 0.0
	return seen

func step(delta: float, from: Vector3, to: Vector3) -> void:
	eye = from
	pet = to
	wait -= delta
	if wait<=0.0:
		wait = 0.2
		gather()
	if not warmed:
		warmed = true
		warm()
	# Mede um terço por quadro; a passagem é suave de qualquer jeito.
	turn += 1
	for i in range(close.size()):
		var t = close[i]
		var fresh = delta>0.1 or (i+turn)%3==0
		if fresh:
			t.goal = measure(t)
		if t.seen==1.0 and t.goal==1.0:
			continue
		var seen = move_toward(t.seen,t.goal,delta*5.0)
		if seen!=t.seen or fresh:
			t.seen = seen
			for part in t.parts:
				if not gone(part):
					show_part(part,seen)

# Cinco vezes por segundo, separa quem está perto o bastante para talvez sumir. A folga
# cobre o que a câmera anda até a próxima vez.
func gather() -> void:
	var way = pet-eye
	var long = maxf(way.length_squared(),0.001)
	for key in known.keys():
		var t = known[key]
		if t.parts.any(gone):
			t.parts = t.parts.filter(func(p): return not gone(p))
			if t.parts.is_empty():
				known.erase(key)
				things.erase(t)
	close.clear()
	for t in things:
		if t.seen<1.0:
			close.append(t)
			continue
		if t.parts.is_empty():
			continue
		var part = t.parts[0]
		if part.has("node") and not part.node.is_inside_tree():
			continue
		var at: Vector3 = (part.at.origin if part.has("at") else part.node.global_position)+Vector3(0,1.4 if t.line else 0.3,0)
		var near = at.distance_squared_to(eye)<60.0
		if t.line and not near:
			near = at.distance_squared_to(eye+way*clampf((at-eye).dot(way)/long,0.0,1.0))<30.0
		if near:
			close.append(t)

# Desenha um quadro de cada tipo de fantasma logo na chegada, para o celular não
# engasgar preparando o material na primeira árvore que sumir.
func warm() -> void:
	var had = {}
	for t in things:
		for part in t.parts:
			if gone(part) or part.has("node") and not part.node.is_visible_in_tree():
				continue
			var mat = part.many.material_override if part.has("many") else part.node.material_override
			var kind = [part.has("many"),mat.emission_enabled]
			if not had.has(kind) and t.seen==1.0:
				had[kind] = true
				t.seen = 0.99
				for p in t.parts:
					show_part(p,t.seen)
					p.ghost.extra_cull_margin = 9999.0
				if not close.has(t):
					close.append(t)

func show_part(part: Dictionary, seen: float) -> void:
	if seen>=1.0:
		restore(part)
		return
	if not part.has("ghost"):
		if part.has("many"):
			take_out(part)
		var from: GeometryInstance3D = part.stand if part.has("stand") else part.node
		var paint: StandardMaterial3D = from.material_override.duplicate()
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
		var mask: StandardMaterial3D = paint.duplicate()
		mask.albedo_color.a = 0.0
		mask.render_priority = 1
		paint.render_priority = 2
		mask.next_pass = paint
		part.paint = paint
		part.ghost = copy_of(from)
		part.ghost.material_override = mask
		part.ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		from.add_child(part.ghost)
		from.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	var like: StandardMaterial3D = part.many.material_override if part.has("many") else part.node.material_override
	if part.has("node"):
		part.ghost.mesh = part.node.mesh
	part.ghost.visible = seen>0.02
	part.paint.albedo_color = Color(like.albedo_color,seen)
	part.paint.emission_energy_multiplier = like.emission_energy_multiplier

# A cópia sai do conjunto e vira um conjunto de uma só: assim a luz bate nela igualzinho.
func take_out(part: Dictionary) -> void:
	var one = MultiMesh.new()
	one.transform_format = MultiMesh.TRANSFORM_3D
	one.use_colors = true
	one.mesh = part.many.multimesh.mesh
	one.instance_count = 1
	one.set_instance_transform(0,part.at)
	one.set_instance_color(0,part.col)
	part.stand = MultiMeshInstance3D.new()
	part.stand.multimesh = one
	part.stand.material_override = part.many.material_override
	add_child(part.stand)
	part.many.multimesh.set_instance_transform(part.index,Transform3D(Basis.from_scale(Vector3.ONE*0.0001),part.at.origin))

func copy_of(from: GeometryInstance3D) -> GeometryInstance3D:
	var item = MultiMeshInstance3D.new() if from is MultiMeshInstance3D else MeshInstance3D.new()
	if from is MultiMeshInstance3D:
		item.multimesh = from.multimesh
	else:
		item.mesh = from.mesh
	return item

func restore(part: Dictionary) -> void:
	if not part.has("ghost"):
		return
	if part.has("stand"):
		part.many.multimesh.set_instance_transform(part.index,part.at)
		part.stand.queue_free()
		part.erase("stand")
	else:
		part.ghost.queue_free()
		part.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	part.erase("ghost")
	part.erase("paint")
