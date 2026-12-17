extends RefCounted
## Animals in the world (visual life; production of pens is in the model).
## - Pen animals live inside their enclosure: wander, graze, rest; at night
##   they sleep. Their number grows with the pen's upgrade level.
## - Wild animals: hares on meadows, squirrels near forest trees, deer at
##   the forest edge, hedgehogs (hibernate in winter) and ducks on the pond
##   (gone while it is frozen). They keep away from walking woodlings.
## Movement uses the game clock: frozen in pause, faster at 2x/4x.

const Terrain = preload("res://scripts/sim/terrain.gd")
const AnimDefs = preload("res://scripts/anim/anim_defs.gd")

## Painted animal (assets/painted/tiere, all facing left; <name>_hinten seen
## from behind, going to the upper left, used when it walks away), mirrored to the
## walking direction. Each picture is a sheet made by tools/tier_laufbilder.py:
## upper row one step cycle, lower row four pictures of the head going down
## and four of it nibbling on the ground. Hares and squirrels hop: their
## upper row holds the painted poses of one leap.
class AnimalNode extends Node2D:
	static var art := {}
	const COLS := 12
	const NIBBLE := [4, 5, 6, 7, 6, 5]
	## Margins of a sheet cell, as a share of the animal's height.
	const PAD_TOP := 0.12
	## On-screen height of each animal picture at zoom 1.
	const HEIGHT := {"huhn": 20.0, "ente": 20.0, "schaf": 28.0, "ziege": 32.0, "esel": 40.0, "reh": 44.0, "hase": 18.0, "eichhoernchen": 17.0, "igel": 12.0}
	## Ground covered by one step cycle, as a share of the height: the feet do not slide.
	const STRIDE := {"huhn": 0.3, "ente": 0.3, "schaf": 0.24, "ziege": 0.26, "esel": 0.29, "reh": 0.34, "hase": 2.0, "eichhoernchen": 2.0, "igel": 0.4}
	const HOPS := ["hase", "eichhoernchen"]
	const PIXELS_PER_DIST := 40.0 / AnimDefs.GROUND_PER_CELL * AnimDefs.WORLD_SCALE
	var a: Dictionary = {}
	var key := ""
	var scale_value := 1.3
	var head := 0.0  # 0 up, 1 on the ground
	var last_t := 0.0
	func height() -> float:
		return HEIGHT.get(a.species, 24.0) * scale_value / 1.3
	## Sheet cell (column, row) for the current moment.
	func cell() -> Vector2i:
		if a.anim == "walk":
			return Vector2i(int(fposmod(a.dist * PIXELS_PER_DIST / (height() * STRIDE[a.species]), 1.0) * COLS) % COLS, 0)
		if head >= 1.0: return Vector2i(NIBBLE[int(a.t * 4.0) % NIBBLE.size()], 1)
		return Vector2i(int(head * 4.0), 1)
	## Walking away from the viewer: the picture from behind.
	func away() -> bool:
		return cos(a.facing) < -0.2
	func refresh() -> void:
		head = move_toward(head, 1.0 if a.anim == "graze" else 0.0, maxf(0.0, a.t - last_t) * 2.5)
		last_t = a.t
		var k := "%s|%s|%d|%d|%d" % [a.anim, cell(), 1 if sin(a.facing) > 0.0 else 0, 1 if away() else 0, int(a.t * 4.0) if a.anim == "idle" else 0]
		if k != key:
			key = k
			queue_redraw()
	func _draw() -> void:
		var file: String = a.species + ("_hinten" if away() else "")
		if not art.has(file): art[file] = load("res://assets/painted/tiere/%s.png" % file)
		var tex: Texture2D = art[file]
		var size := tex.get_size() / Vector2(COLS, 2)
		var at := cell()
		var h := height()
		var dims := Vector2(size.x / size.y, 1.0) * h * (1.0 + PAD_TOP)
		var lift := 0.0
		var tilt := 0.0
		var squash := 1.0
		var shown := 1.0  # upper part of the picture that is visible
		var tint := Color.WHITE
		match a.anim:
			"walk":
				if a.species in HOPS:
					# Duck and push off (0 to 2), fly (3 to 8), land and gather (9 to 11).
					var u := (float(at.x) - 2.0) / 7.0 * PI
					lift = maxf(0.0, sin(u)) * h * 0.5
					tilt = cos(u) * (0.07 if away() else 0.22) if lift > 0.0 else 0.0
			"idle": squash = 1.0 + 0.012 * sin(int(a.t * 4.0) * 0.8)
			"sleep":
				# Lying down: the legs are tucked under.
				shown = 0.86 if a.species == "huhn" else 0.7
				tint = Color(0.8, 0.8, 0.9)
			"swim": shown = 0.66  # only the part above the water line
		draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.4))
		draw_circle(Vector2.ZERO, h * 0.3, Color(0.1, 0.15, 0.05, 0.25))
		var flip := -1.0 if sin(a.facing) > 0.0 else 1.0
		draw_set_transform(Vector2(0, -lift), tilt * flip, Vector2(flip, squash))
		draw_texture_rect_region(tex, Rect2(-dims.x / 2, -dims.y * shown, dims.x, dims.y * shown), Rect2(Vector2(at) * size, Vector2(size.x, size.y * shown)), tint)
		draw_set_transform(Vector2.ZERO)

const SPEED := {"huhn": 0.35, "ente": 0.3, "schaf": 0.3, "ziege": 0.4, "esel": 0.35, "reh": 0.7, "hase": 0.9, "eichhoernchen": 0.9, "igel": 0.22}
const LABELS := {"huhn": "Ein Huhn", "ente": "Eine Ente", "schaf": "Ein Schaf", "ziege": "Eine Ziege", "esel": "Ein Esel", "reh": "Ein Reh", "hase": "Ein Hase", "eichhoernchen": "Ein Eichhörnchen", "igel": "Ein Igel"}

var world
var animals: Array = []
var nodes: Dictionary = {}
var next_id := 1
var rng := RandomNumberGenerator.new()
var wild_revision := -1
var pen_counts: Dictionary = {}

func _init(w) -> void:
	world = w
	rng.seed = 2207

func village():
	return world.village()

func reset() -> void:
	for n in nodes.values(): n.queue_free()
	nodes.clear()
	animals.clear()
	pen_counts.clear()
	wild_revision = -1

func _add(species: String, pos: Vector2, pen := -1) -> void:
	var a := {"id": next_id, "species": species, "x": pos.x, "y": pos.y, "facing": rng.randf() * TAU, "anim": "idle", "t": rng.randf() * 3.0, "dist": 0.0, "tx": pos.x, "ty": pos.y, "wait": rng.randf_range(0.5, 4.0), "pen": pen, "hidden": false, "flee": false}
	next_id += 1
	animals.append(a)
	var node := AnimalNode.new()
	node.a = a
	node.scale_value = AnimDefs.WORLD_SCALE
	world.objects.add_child(node)
	nodes[a.id] = node

func _remove(a: Dictionary) -> void:
	if nodes.has(a.id):
		nodes[a.id].queue_free()
		nodes.erase(a.id)
	animals.erase(a)

## Keeps pen herds and wild animals in line with the village.
func sync() -> void:
	var v = village()
	# Pen herds: 2 + upgrade level animals; more than five do not fit the yard.
	var wanted := {}
	for c in v.buildings:
		var b: Dictionary = v.buildings[c]
		if v.DEFS[b.type].get("pen", false): wanted[b.id] = [c, b]
	for a in animals.duplicate():
		if a.pen >= 0 and not wanted.has(a.pen): _remove(a)
	for id in wanted:
		var c: Vector2i = wanted[id][0]
		var b: Dictionary = wanted[id][1]
		var want := 2 + mini(3, int(b.tier))
		var have := 0
		for a in animals:
			if a.pen == id: have += 1
		for i in range(want - have):
			_add(v.DEFS[b.type].herd, _pen_spot(c, b), id)
	if wild_revision == v.revision and animals.size() > 0: return
	wild_revision = v.revision
	var wild := 0
	for a in animals:
		if a.pen < 0: wild += 1
	if wild > 0: return
	_spawn_wild()

func _pen_spot(c: Vector2i, b: Dictionary) -> Vector2:
	var size: Vector2i = village().DEFS[b.type].size
	if world.pen_tex(b.type) != null:
		# Painted paddock: a round yard; the back, where the shelter stands, stays free.
		var mid := Vector2(c) + Vector2(size - Vector2i.ONE) * 0.5
		for i in range(8):
			var p: Vector2 = Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * world.PEN_YARD
			if p.x + p.y > world.PEN_BACK: return mid + p
		return mid + Vector2(0.4, 0.4)
	return Vector2(c) + Vector2(rng.randf_range(-0.2, size.x - 0.8), rng.randf_range(-0.2, size.y - 0.8))

func _spawn_wild() -> void:
	var v = village()
	var meadow: Array = []
	var near_trees: Array = []
	var pond: Array = []
	for y in range(v.SIZE.y):
		for x in range(v.SIZE.x):
			var c := Vector2i(x, y)
			if v.water(c):
				if (x + y) % 2 == 0: pond.append(c)
				continue
			if not v.walkable(c) or v.has_road(c) or Terrain.pond(v, c): continue
			var tree := false
			for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				var n: Vector2i = c + d
				if v.buildings.has(n) and v.buildings[n].type == "Wildbaum": tree = true
			if tree: near_trees.append(c)
			elif (x * 7 + y * 13) % 5 == 0: meadow.append(c)
	rng.seed = 2207 + v.expansion
	for i in range(4):
		if not meadow.is_empty(): _add("hase", Vector2(meadow[rng.randi() % meadow.size()]))
	for i in range(3):
		if not near_trees.is_empty(): _add("eichhoernchen", Vector2(near_trees[rng.randi() % near_trees.size()]))
	for i in range(2):
		if not meadow.is_empty(): _add("igel", Vector2(meadow[rng.randi() % meadow.size()]))
	for i in range(3):
		if not pond.is_empty(): _add("ente", Vector2(pond[rng.randi() % pond.size()]))
	# Deer graze just outside the cleared land, at the western forest edge.
	for i in range(2):
		_add("reh", Vector2(-1.6 - i * 0.8, 6.0 + i * 9.0))

func update(game_delta: float, hour: float, winter: float) -> void:
	sync()
	var v = village()
	var night := hour > 20.5 or hour < 5.5
	for a in animals:
		var node: Node2D = nodes.get(a.id)
		if node == null: continue
		var hide: bool = (a.species in ["igel", "ente"]) and winter > 0.5
		node.visible = not hide
		if hide: continue
		if game_delta <= 0.0:
			node.position = world.grid_to_screen(Vector2(a.x, a.y))
			continue
		a.t += game_delta
		var pos := Vector2(a.x, a.y)
		var target := Vector2(a.tx, a.ty)
		# Wild animals keep their distance to walking woodlings.
		if a.pen < 0 and a.species != "ente" and not a.flee:
			for r in v.residents:
				var rp := Vector2(r.x, r.y)
				if rp.distance_squared_to(pos) < 1.6 and r.anim in ["walk", "carry_walk"]:
					var away := (pos - rp).normalized()
					var dest := pos + away * rng.randf_range(1.6, 2.6)
					if _free(a, dest):
						a.tx = dest.x
						a.ty = dest.y
						a.flee = true
						a.wait = 0.0
						target = dest
					break
		if pos.distance_to(target) > 0.05:
			var speed: float = SPEED.get(a.species, 0.4) * (2.2 if a.flee else 1.0)
			var stepv := minf(speed * game_delta, pos.distance_to(target))
			var d := (target - pos).normalized()
			var npos := pos + d * stepv
			a.x = npos.x
			a.y = npos.y
			a.dist += stepv * AnimDefs.GROUND_PER_CELL / AnimDefs.WORLD_SCALE
			var want := atan2(d.x - d.y, d.x + d.y)
			a.facing = wrapf(a.facing + clampf(wrapf(want - a.facing, -PI, PI), -8.0 * game_delta, 8.0 * game_delta), -PI, PI)
			a.anim = "swim" if a.species == "ente" else "walk"
		else:
			a.flee = false
			a.wait -= game_delta
			if a.species == "ente":
				a.anim = "swim"
			elif night and a.pen >= 0:
				a.anim = "sleep"
			elif a.anim in ["walk", "swim"] or a.wait > 0.0:
				if a.anim == "walk": a.anim = "graze" if rng.randf() < 0.6 else "idle"
			if a.wait <= 0.0:
				a.wait = rng.randf_range(2.0, 6.0)
				var dest := _wander_target(a)
				a.tx = dest.x
				a.ty = dest.y
				if not night or a.pen < 0:
					a.anim = "graze" if rng.randf() < 0.5 else "idle"
		node.position = world.grid_to_screen(Vector2(a.x, a.y))
		node.refresh()

func _wander_target(a: Dictionary) -> Vector2:
	var v = village()
	var pos := Vector2(a.x, a.y)
	if a.pen >= 0:
		var c: Vector2i = v.anchor_of(a.pen)
		if c.x < 0: return pos
		return _pen_spot(c, v.buildings[c])
	for i in range(6):
		var dest := pos + Vector2(rng.randf_range(-2.5, 2.5), rng.randf_range(-2.5, 2.5))
		if _free(a, dest): return dest
	return pos

## Wild animals stay on fitting ground: ducks on water, deer outside the
## cleared land, the others on free meadow.
func _free(a: Dictionary, p: Vector2) -> bool:
	var v = village()
	var c := Vector2i(roundi(p.x), roundi(p.y))
	if a.species == "ente": return v.water(c)
	if a.species == "reh": return c.x < 0 and c.x > -4 and c.y >= 0 and c.y < v.SIZE.y
	if not v.walkable(c) or v.has_road(c) or Terrain.pond(v, c): return false
	# Nor through a pond, or up a steep bank, on the way there.
	for i in range(1, 8):
		var q := Vector2(a.x, a.y).lerp(p, i / 8.0)
		if Terrain.rough(v, Vector2i(roundi(q.x), roundi(q.y))) > 0.9: return false
	return true

func animal_at(world_pos: Vector2) -> Dictionary:
	var best: Dictionary = {}
	var best_d := 24.0
	for a in animals:
		var node: Node2D = nodes.get(a.id)
		if node == null or not node.visible: continue
		var d := (world_pos - (node.position + Vector2(0, -10))).length()
		if d < best_d:
			best_d = d
			best = a
	return best
