extends RefCounted
# Navegação: encontra caminhos (A*) e lugares livres. Não decide para onde ir.

var world: Node3D
var grid := AStarGrid2D.new()
var path: PackedVector2Array = []
var path_goal := Vector2(99,99)
var path_age: float = 0.0
const CELL = 0.2
const SPAN = 58

func cell(p: Vector2) -> Vector2i:
	return Vector2i(clampi(roundi(p.x/CELL),-SPAN,SPAN),clampi(roundi(p.y/CELL),-SPAN,SPAN))

func setup(owner_world: Node3D) -> void:
	world = owner_world
	grid.region = Rect2i(-SPAN,-SPAN,SPAN*2+1,SPAN*2+1)
	grid.cell_size = Vector2(CELL,CELL)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for x in range(-SPAN,SPAN+1):
		for y in range(-SPAN,SPAN+1):
			var p = Vector2(x,y)*CELL
			# O dragão só pisa onde há chão plano; as encostas ele sobrevoa.
			if not world.inside(p,0.89) or (world.id=="ember" and world.relief(p,world.traits.body+0.08)>0.40):
				grid.set_point_solid(Vector2i(x,y))
	for o in world.obstacles:
		var reach = o.r+world.traits.body
		for x in range(floori((o.p.x-reach)/CELL),ceili((o.p.x+reach)/CELL)+1):
			for y in range(floori((o.p.y-reach)/CELL),ceili((o.p.y+reach)/CELL)+1):
				var c = Vector2i(x,y)
				if grid.is_in_boundsv(c) and o.p.distance_to(Vector2(c)*CELL)<reach:
					grid.set_point_solid(c)
	# Quem voa alcança qualquer clareira; os outros, só a maior área ligada.
	if world.id=="ember":
		return
	var best = {}
	var seen = {}
	for x in range(-SPAN,SPAN+1):
		for y in range(-SPAN,SPAN+1):
			var start = Vector2i(x,y)
			if grid.is_point_solid(start) or seen.has(start):
				continue
			var region = {start:true}
			var queue: Array[Vector2i] = [start]
			while not queue.is_empty():
				var c = queue.pop_back()
				for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
					var n: Vector2i = c+d
					if grid.is_in_boundsv(n) and not grid.is_point_solid(n) and not region.has(n):
						region[n] = true
						queue.append(n)
			seen.merge(region)
			if region.size()>best.size():
				best = region
	for x in range(-SPAN,SPAN+1):
		for y in range(-SPAN,SPAN+1):
			if not best.has(Vector2i(x,y)):
				grid.set_point_solid(Vector2i(x,y))

# Algo novo no chão depois do mundo pronto. A grade é a mesma para todos os moradores.
func block(p: Vector2, r: float) -> void:
	var reach: float = r+world.traits.body
	for x in range(floori((p.x-reach)/CELL),ceili((p.x+reach)/CELL)+1):
		for y in range(floori((p.y-reach)/CELL),ceili((p.y+reach)/CELL)+1):
			var c = Vector2i(x,y)
			if grid.is_in_boundsv(c) and p.distance_to(Vector2(c)*CELL)<reach:
				grid.set_point_solid(c)

func walkable(a: Vector2, b: Vector2) -> bool:
	return clear_line(a,b) or not grid.get_id_path(free_cell(a),free_cell(b)).is_empty()

func open_at(p: Vector2) -> bool:
	if not world.inside(p,0.89):
		return false
	for o in world.blocks_near(p):
		if p.distance_to(o.p)<o.r+world.traits.body:
			return false
	return true

func free_cell(p: Vector2) -> Vector2i:
	var c = cell(p)
	if not grid.is_point_solid(c):
		return c
	var best = c
	var score = INF
	# Procura em anéis, do mais perto para o mais longe.
	for ring in range(1,SPAN*2):
		for k in range(-ring,ring+1):
			for n in [Vector2i(c.x+k,c.y-ring),Vector2i(c.x+k,c.y+ring),Vector2i(c.x-ring,c.y+k),Vector2i(c.x+ring,c.y+k)]:
				if grid.is_in_boundsv(n) and not grid.is_point_solid(n):
					var d = p.distance_squared_to(Vector2(n)*CELL)
					if d<score:
						score = d
						best = n
		if score<pow((ring+0.5)*CELL,2.0):
			break
	return best

func free_spot(p: Vector2) -> Vector2:
	return p if not grid.is_point_solid(cell(p)) and open_at(p) else Vector2(free_cell(p))*CELL

func clear_line(a: Vector2, b: Vector2) -> bool:
	var parts = maxi(1,ceili(a.distance_to(b)/0.08))
	for i in range(1,parts+1):
		if grid.is_point_solid(cell(a.lerp(b,float(i)/parts))):
			return false
	return true

func next_point(place: Vector2, target: Vector2, delta: float) -> Vector2:
	path_age += delta
	if path_goal.distance_to(target)>0.25 or path_age>1.5:
		path = grid.get_point_path(free_cell(place),free_cell(target))
		path_goal = target
		path_age = 0.0
	if clear_line(place,target):
		return target
	# Mira no ponto mais distante do caminho que dá para ver.
	for i in range(path.size()-1,-1,-1):
		if clear_line(place,path[i]):
			return path[i]
	return path[mini(1,path.size()-1)] if not path.is_empty() else target

func blocked(p: Vector2) -> bool:
	return grid.is_point_solid(cell(p))
