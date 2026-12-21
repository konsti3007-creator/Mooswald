extends Node2D
## Renders the village. Layers:
##   land     – painted meadow, shore and water (terrain_view.gd)
##   ground   – hills, roads, beds; re-recorded only when the world changes
##   objects  – y-sorted buildings, nature and woodlings (correct front/back order)
##   overlay  – build preview, selection, effects, night light, birds
## Occluding buildings and trees in front of the selection fade out.

const Terrain = preload("res://scripts/sim/terrain.gd")
const Model = preload("res://scripts/village.gd")
const WoodlingView = preload("res://scripts/view/woodling_view.gd")
const Nav = preload("res://scripts/sim/navigation.gd")
const AnimDefs = preload("res://scripts/anim/anim_defs.gd")
const TerrainView = preload("res://scripts/view/terrain_view.gd")
const AnimalsView = preload("res://scripts/view/animals_view.gd")
const Content = preload("res://scripts/data/content.gd")
const Projects = preload("res://scripts/sim/projects.gd")
const Residents = preload("res://scripts/sim/residents.gd")
const Icons = preload("res://scripts/ui/icons.gd")
const Feasts = preload("res://scripts/sim/feasts.gd")
const Weather = preload("res://scripts/sim/weather.gd")
const Families = preload("res://scripts/sim/families.gd")
const Look = preload("res://scripts/ui/look.gd")
const TILE := Vector2(72, 36)

class Layer extends Node2D:
	var painter: Callable
	func _draw() -> void:
		painter.call(self)

class ObjectNode extends Node2D:
	var world
	var cell := Vector2i.ZERO
	var data: Dictionary = {}
	var fade := 1.0
	var rect := Rect2()
	var pick_tex: Texture2D
	func _draw() -> void:
		world.draw_object(self)

var game  # game.gd (village, art, settings)
var ground: Layer
var land: TerrainView
var objects: Node2D
var overlay: Layer
var building_nodes: Dictionary = {}  # id -> ObjectNode
var resident_nodes: Dictionary = {}  # rid -> WoodlingView
var scenery_nodes: Array = []
var ground_revision := -1
## Season the paths were last painted for (they get leaves, snow ...).
var road_season := 1
var visual_time := 0.0
var particles: Array = []
var mushroom_nodes: Array = []
var feast_node: ObjectNode
var table_node: ObjectNode     # long table of the harvest feast
var ball_nodes: Array = []
var spark_time := 0.0
var flash := 0.0              # lightning, 0..1
var shakes: Dictionary = {}  # building id -> remaining shake time
var pulses: Dictionary = {}  # building id -> remaining "produced" glow
var sparks: Array = []
var selected_resident := -1
var focus_rect := Rect2()
var outlines: Array = []  # two ObjectNodes: selected object, object under the mouse
var mat_foliage: ShaderMaterial
var mat_building: ShaderMaterial
var mat_house: ShaderMaterial
var mat_ground: ShaderMaterial
var season_w := [1.0, 0.0, 0.0, 0.0]
var weather_timer := 0.0
var animals_view
var lights: Layer
var fireflies: Array = []
var pen_fronts: Dictionary = {}
var caravan_nodes: Array = []
const CART_SPEED := 1.0  # cells per game second
const CART_ART: Texture2D = preload("res://assets/painted/teile/karawane.png")
const FIELD_ART: Texture2D = preload("res://assets/painted/feld/beet_teile.png")
const CART_WIDTH := 68.0  # its donkey is as tall as those in the paddock
const CART_BEYOND := 3.0  # cells a cart drives on past the map edge
# Standing places for woodlings sharing one spot: x along the wall, y away from it.
const SPREAD := [Vector2(0, 0), Vector2(0.38, 0.38), Vector2(-0.45, 0), Vector2(-0.15, 0.5), Vector2(-0.6, 0.3), Vector2(0.8, 0.1), Vector2(0.8, 0.6), Vector2(-0.95, 0.05), Vector2(-0.6, 0.75), Vector2(0.25, 0.85), Vector2(-1.0, 0.5), Vector2(1.2, 0.35)]
var walkers: Dictionary = {}  # Vector2i(position / 2) -> residents on their way
var spread_slots: Dictionary = {}  # Vector3i(spot, place) -> resident id
var night := 0.0  # 0 by day, 1 at night; buildings fade into their night picture
var crop_art: Dictionary = {}
var hill_banks: Array = []
var surround_cache: Dictionary = {}  # building id -> picture names around it
var surround_taken: Dictionary = {}  # free cell -> building id whose picture stands there
## Width of the painted stone base: it ends before the road on the next cell.
## Brightness of the houses outside winter: 1.0 as painted.
const HOUSE_SHADE := 0.76
const BASE_WIDTH := {1: 62.0, 2: 114.0}
const FOLIAGE_TYPES := ["Wildbaum", "Baum", "Scenery", "Strauch", "Blumenbeet", "Beeren", "Feld"]

func setup(owner_game) -> void:
	game = owner_game
	for i in range(28): sparks.append(Vector2(randf_range(-650, 700), randf_range(140, 1100)))
	land = TerrainView.new()
	land.z_index = -21
	add_child(land)
	ground = Layer.new()
	ground.painter = _paint_ground
	ground.z_index = -20
	add_child(ground)
	objects = Node2D.new()
	# Pictures are shown much smaller than painted: smooth them instead of sparkling.
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	objects.y_sort_enabled = true
	add_child(objects)
	var sprite_shader: Shader = load("res://assets/shaders/seasonal.gdshader")
	mat_foliage = ShaderMaterial.new()
	mat_foliage.shader = sprite_shader
	mat_foliage.set_shader_parameter("foliage", 1.0)
	mat_building = ShaderMaterial.new()
	mat_building.shader = sprite_shader
	mat_building.set_shader_parameter("foliage", 0.35)
	mat_building.set_shader_parameter("snow_depth", 8.0)
	mat_house = mat_building.duplicate()
	mat_house.set_shader_parameter("shade", HOUSE_SHADE)
	mat_house.set_shader_parameter("roof", 1.0)
	mat_ground = ShaderMaterial.new()
	mat_ground.shader = load("res://assets/shaders/seasonal_ground.gdshader")
	ground.material = mat_ground
	overlay = Layer.new()
	overlay.painter = _paint_overlay
	overlay.z_index = 20
	add_child(overlay)
	for i in range(2):
		var line := Layer.new()
		line.painter = _paint_outline.bind(i)
		line.z_index = 19
		line.material = ShaderMaterial.new()
		line.material.shader = load("res://assets/shaders/outline.gdshader")
		add_child(line)
		outlines.append(line)
	animals_view = AnimalsView.new(self)
	# Night lights are drawn additively over the darkened world.
	lights = Layer.new()
	lights.painter = _paint_lights
	lights.z_index = 22
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	lights.material = add
	add_child(lights)
	for i in range(46): fireflies.append(Vector2(randf_range(-1300, 1500), randf_range(-100, 1500)))

func village():
	return game.village

static func cell_pos(c: Vector2i) -> Vector2:
	return grid_to_screen(Vector2(c))

static func grid_to_screen(p: Vector2) -> Vector2:
	return Vector2((p.x - p.y) * TILE.x / 2, (p.x + p.y) * TILE.y / 2 - Terrain.lift(p))

func diamond(c: Vector2i, size := Vector2i.ONE) -> PackedVector2Array:
	var p := Vector2(c) - Vector2(0.5, 0.5)
	return PackedVector2Array([grid_to_screen(p), grid_to_screen(p + Vector2(size.x, 0)), grid_to_screen(p + Vector2(size)), grid_to_screen(p + Vector2(0, size.y))])

## Sort point of an object: centre of its footprint, slightly forward.
func sort_point(c: Vector2i, kind: String) -> Vector2:
	var size: Vector2i = Model.DEFS[kind].size
	# Enclosures: the back part sorts at the back corner, so the animals
	# and the front fence (own node) are drawn over the pasture.
	if Model.DEFS[kind].get("pen", false): return cell_pos(c) + Vector2(0, -14)
	var center := Vector2(c) + Vector2(size - Vector2i.ONE) * 0.5
	var offset := 4.0 if size == Vector2i.ONE else 10.0
	return grid_to_screen(center) + Vector2(0, offset)

# ------------------------------------------------------------- sync

func rebuild() -> void:
	land.revision = -1
	for n in building_nodes.values(): n.queue_free()
	for n in resident_nodes.values(): n.queue_free()
	for n in scenery_nodes: n.queue_free()
	building_nodes.clear()
	resident_nodes.clear()
	for n in pen_fronts.values(): n.queue_free()
	pen_fronts.clear()
	for n in caravan_nodes: n.queue_free()
	caravan_nodes.clear()
	spread_slots.clear()
	if animals_view: animals_view.reset()
	scenery_nodes.clear()
	particles.clear()
	ground_revision = -1
	sync()

func sync() -> void:
	var v = village()
	Terrain.raised = v.expansion >= 3
	var seen := {}
	for c in v.buildings:
		var b: Dictionary = v.buildings[c]
		if b.type == "Weg": continue
		seen[b.id] = true
		var node: ObjectNode = building_nodes.get(b.id)
		if node == null:
			node = ObjectNode.new()
			node.world = self
			var d: Dictionary = Model.DEFS[b.type]
			if b.type in ["Wildbaum", "Baum"] or d.has("tree"): node.material = null
			elif b.type in FOLIAGE_TYPES: node.material = mat_foliage
			elif game.looks.has(b.type) and d.size != Vector2i.ONE and not d.get("pen", false): node.material = mat_house
			else: node.material = mat_building
			building_nodes[b.id] = node
			objects.add_child(node)
		node.cell = c
		node.data = b
		node.position = sort_point(c, b.type)
	for id in building_nodes.keys():
		if not seen.has(id):
			building_nodes[id].queue_free()
			building_nodes.erase(id)
	# Front fences of enclosures.
	for c in v.buildings:
		var b: Dictionary = v.buildings[c]
		if not Model.DEFS[b.type].get("pen", false): continue
		var front: ObjectNode = pen_fronts.get(b.id)
		if front == null:
			front = ObjectNode.new()
			front.world = self
			front.material = mat_building
			pen_fronts[b.id] = front
			objects.add_child(front)
		front.cell = c
		front.data = {"type": "PenFront", "id": -b.id, "kind": b.type}
		var size: Vector2i = Model.DEFS[b.type].size
		front.position = cell_pos(c + size - Vector2i.ONE) + Vector2(0, 20)
	for id in pen_fronts.keys():
		if not seen.has(id):
			pen_fronts[id].queue_free()
			pen_fronts.erase(id)
	var rseen := {}
	for r in v.residents + v.walkers:
		rseen[r.id] = true
		var view: Node2D = resident_nodes.get(r.id)
		if view == null:
			view = WoodlingView.new()
			resident_nodes[r.id] = view
			objects.add_child(view)
		if view.resident != r: view.setup(r, self)
	for id in resident_nodes.keys():
		if not rseen.has(id):
			spread_slots.erase(resident_nodes[id].place)
			resident_nodes[id].queue_free()
			resident_nodes.erase(id)
	_sync_scenery()
	_sync_caravans(v)
	_sync_mushrooms(v)
	_sync_balls(v)
	_sync_feast(v)
	var season_now: int = v.season_weights().find(v.season_weights().max())
	if ground_revision != v.revision or road_season != season_now:
		ground_revision = v.revision
		road_season = season_now
		surround_cache.clear()
		surround_taken.clear()
		ground.queue_redraw()
		land.sync(v, Terrain.ponds(v), _hill_light.bind(v.expansion), objects, mat_foliage)

## The maypole, fire, crown or tree of the feast beside the village centre.
func _sync_feast(v) -> void:
	if feast_node == null:
		feast_node = ObjectNode.new()
		feast_node.world = self
		feast_node.data = {"type": "Fest", "id": -3}
		objects.add_child(feast_node)
		table_node = ObjectNode.new()
		table_node.world = self
		table_node.data = {"type": "Tafel", "id": -4}
		objects.add_child(table_node)
	var cells: Array = Feasts.cells(v) if Feasts.feast_day(v) else []
	var table: Array = Feasts.table(v) if not cells.is_empty() else []
	table_node.visible = not table.is_empty()
	if table_node.visible: table_node.position = grid_to_screen(table[0])
	feast_node.visible = not cells.is_empty()
	if not feast_node.visible: return
	if feast_node.cell != cells[0] or feast_node.data.get("season", -1) != v.season():
		feast_node.cell = cells[0]
		feast_node.data.season = v.season()
		feast_node.queue_redraw()
	feast_node.position = cell_pos(cells[0])

## A garland over the front of a house, in the colours of the feast.
func _garland(node: ObjectNode, p: Vector2) -> void:
	var f: Dictionary = Feasts.info(village())
	var left := p + Vector2(-43, 3)
	var right := p + Vector2(43, 3)
	var low := p + Vector2(0, 33)
	var last := left
	for i in range(1, 15):
		var t := i / 14.0
		var at := left.lerp(low, t).lerp(low.lerp(right, t), t) + Vector2(0, absf(sin(t * PI * 3.0)) * 5.0)
		node.draw_line(last, at, Color("5a7a3a") if not f.get("lights", false) else Color("6b4a2a"), 1.4, true)
		last = at
		if i % 2 == 0 or i == 14: continue
		var col: Color = f.colors[(i / 2 + int(node.data.id)) % f.colors.size()]
		node.draw_circle(at + Vector2(0, 2), 3.2, col.darkened(0.25))
		node.draw_circle(at + Vector2(0, 1.6), 2.5, col)

## One ball for each pair of children that has begun to throw.
func _sync_balls(v) -> void:
	var flying: Array = v.games.filter(func(g): return not Families.ball(v, g).is_empty())
	while ball_nodes.size() < flying.size():
		var node := ObjectNode.new()
		node.world = self
		node.data = {"type": "Ball", "id": -5}
		objects.add_child(node)
		ball_nodes.append(node)
	for i in range(ball_nodes.size()):
		ball_nodes[i].visible = i < flying.size()
		if i >= flying.size(): continue
		var b := Families.ball(v, flying[i])
		ball_nodes[i].data.high = 26.0 + sin(b[2] * PI) * 26.0
		ball_nodes[i].data.turn = v.elapsed * 6.0
		ball_nodes[i].position = grid_to_screen(b[0].lerp(b[1], 0.12 + 0.76 * b[2]))
		ball_nodes[i].queue_redraw()

func _sync_mushrooms(v) -> void:
	if mushroom_nodes.map(func(n): return n.data.spot) == v.mushrooms: return
	for n in mushroom_nodes: n.queue_free()
	mushroom_nodes.clear()
	for m in v.mushrooms:
		var node := ObjectNode.new()
		node.world = self
		node.cell = Vector2i(int(m[0]), int(m[1]))
		node.data = {"type": "Pilze", "id": -2, "spot": m.duplicate()}
		node.position = cell_pos(node.cell)
		objects.add_child(node)
		mushroom_nodes.append(node)

## Dense forest edge beyond the purchasable land (purely decorative).
func _sync_scenery() -> void:
	var v = village()
	var wanted: Array = []
	for i in range(62):
		var c: Vector2i
		if i < 22: c = Vector2i(-1 - i % 2, i)
		elif i < 44: c = Vector2i(i - 22, -1 - i % 2)
		else: c = Vector2i(30 + (i - 44) % 10, 24 + (i - 44) / 10 * 3)
		if not v.unlocked(c) and not v.occupied.has(c): wanted.append(c)
	if wanted.size() == scenery_nodes.size(): return
	for n in scenery_nodes: n.queue_free()
	scenery_nodes.clear()
	for c in wanted:
		var node := ObjectNode.new()
		node.world = self
		node.cell = c
		node.data = {"type": "Scenery", "id": -1}
		node.position = grid_to_screen(Vector2(c)) + Vector2(0, 4)
		objects.add_child(node)
		scenery_nodes.append(node)

func update(delta: float, game_delta: float) -> void:
	visual_time += delta
	var v = village()
	sync()
	season_w = v.season_weights()
	night = night_weight(fmod(v.elapsed / 240 * 24 + 7, 24))
	animals_view.update(game_delta, fmod(v.elapsed / 240 * 24 + 7, 24), season_w[3])
	for m in [mat_foliage, mat_building, mat_house, mat_ground]:
		m.set_shader_parameter("spring", season_w[0])
		m.set_shader_parameter("autumn", season_w[2])
		m.set_shader_parameter("winter", season_w[3])
	mat_house.set_shader_parameter("dusk", night)
	_weather(delta)
	_consume_events(v)
	for id in shakes.keys():
		shakes[id] -= delta
		if shakes[id] <= 0: shakes.erase(id)
	for id in pulses.keys():
		pulses[id] -= delta
		if pulses[id] <= 0: pulses.erase(id)
	for p in particles:
		p.t += game_delta if p.get("game", true) else delta
		p.vel.y += p.get("grav", 160.0) * (game_delta if p.get("game", true) else delta)
		p.pos += p.vel * (game_delta if p.get("game", true) else delta)
	particles = particles.filter(func(p): return p.t < p.life)
	_update_focus(v)
	for node in building_nodes.values():
		var target := 1.0
		if focus_rect.size.x > 0 and node.rect.size.x > 0 and node.rect.intersects(focus_rect) and node.position.y > focus_rect.end.y - 6 and (node.data.type in ["Wildbaum", "Baum", "Laterne"] or (Model.DEFS.has(node.data.type) and (Model.DEFS[node.data.type].size.x > 1 or Model.DEFS[node.data.type].has("tree")) and not Model.DEFS[node.data.type].get("pen", false))):
			target = 0.38
		node.fade = move_toward(node.fade, target, delta * 4.0)
		node.modulate.a = node.fade
		node.queue_redraw()
	for node in scenery_nodes: node.queue_redraw()  # forest edge follows the seasons
	walkers.clear()
	for view in resident_nodes.values():
		var r: Dictionary = view.resident
		if r.anim in ["walk", "carry_walk"] and not r.path.is_empty():
			var cell := Vector2i((Vector2(r.x, r.y) / 2.0).floor())
			if not walkers.has(cell): walkers[cell] = []
			walkers[cell].append(r)
	for view in resident_nodes.values():
		view.selected = view.resident.id == selected_resident and game.photo == null
		_spread(view, game_delta)
		view.refresh(visual_time)
	land.update(delta, season_w, visual_time)
	overlay.queue_redraw()
	for line in outlines: line.queue_redraw()
	lights.queue_redraw()

## Screen rect of what the player is looking at (selection or build cursor):
## objects in front of it become transparent.
func _update_focus(v) -> void:
	focus_rect = Rect2()
	if game.photo != null: return
	if selected_resident >= 0:
		for r in v.residents:
			if r.id == selected_resident:
				var p: Vector2 = resident_nodes[r.id].position
				focus_rect = Rect2(p - Vector2(16, 70), Vector2(32, 72))
	elif v.buildings.has(game.inspected):
		var b: Dictionary = v.buildings[game.inspected]
		var node: ObjectNode = building_nodes.get(b.id)
		if node: focus_rect = node.rect.grow(-6)
	elif game.mode in ["Bauen", "Bewegen"] and v.inside(game.hover) and not v.occupied.has(game.hover) and (game.mode == "Bewegen" or game.selected != "Weg"):
		var p := cell_pos(game.hover)
		focus_rect = Rect2(p - Vector2(30, 60), Vector2(60, 70))

# ------------------------------------------------------------- events -> effects

func _consume_events(v) -> void:
	if v.events.is_empty(): return
	for e in v.events:
		var at := grid_to_screen(Vector2(e.get("tx", e.x), e.get("ty", e.y)))
		var me := grid_to_screen(Vector2(e.x, e.y))
		match e.type:
			"hit":
				if e.kind == "wood":
					shakes[e.bid] = 0.32
					_burst(at + Vector2(0, -14), 7, [Color("c99a5c"), Color("e7c48c"), Color("8a5a32")], 60.0, 0.5, 2.2)
					if randf() < 0.6: _leaf(at + Vector2(randf_range(-30, 30), -80))
					game.play_sfx("chop", at)
				else:
					shakes[e.bid] = 0.15
					_burst(at + Vector2(0, -8), 6, [Color("b8bcb6"), Color("8f948f"), Color("d9dcd6")], 55.0, 0.45, 2.0)
					_burst(at + Vector2(0, -12), 4, [Color("ffe9a0"), Color("fff6d0")], 90.0, 0.25, 1.4)
					_dust(at + Vector2(0, -2), 3)
					game.play_sfx("pick", at)
			"friend":
				hearts(at + Vector2(0, -40))
				game.play_sfx("done", at)
			"find":
				_burst(at + Vector2(0, -18), 12, [Color("9fe8f0"), Color("ffffff")] if e.gem else [Color("f2c330"), Color("fff1b2")], 55.0, 0.9, 2.0, -10.0)
				game.play_sfx("done", at)
			"landmark":
				for i in range(4): _burst(at + Vector2(randf_range(-50, 50), randf_range(-110, -20)), 10, [Color("ffd35c"), Color("ff8f6a"), Color("8fd0ff"), Color("b6e06a")], 80.0, 1.4, 2.4, 60.0)
				game.play_sfx("done", at)
			"fell":
				shakes[e.bid] = 0.8
				for i in range(6): _leaf(at + Vector2(randf_range(-40, 40), randf_range(-110, -50)))
				game.play_sfx("fall", at)
			"cast", "catch":
				for i in range(3): particles.append({"pos": at, "vel": Vector2.ZERO, "t": -i * 0.18, "life": 1.1, "col": Color(0.9, 0.97, 1.0, 0.8), "size": 3.0, "grav": 0.0, "ring": true})
				_burst(at + Vector2(0, -2), 5, [Color(0.85, 0.95, 1.0, 0.9)], 40.0, 0.5, 1.6)
				game.play_sfx("splash", at)
			"sow":
				_burst(me + Vector2(10, -16), 7, [Color("d9c27a"), Color("b8954a")], 40.0, 0.7, 1.2, 90.0)
			"water":
				_burst(at + Vector2(0, -10), 6, [Color("9fd0e8"), Color("c8e6f2")], 30.0, 0.55, 1.5, 220.0)
				game.play_sfx("splash", at)
			"plant":
				_dust(at, 3)
			"pickup":
				game.play_sfx("lift", me)
			"handover", "supply":
				_dust(me + Vector2(0, -2), 2)
				game.play_sfx("drop", me)
				if e.type == "handover" and e.has("goods"): _gain(me + Vector2(0, -70), e.goods)
			"harvested":
				# Picked by the player: leaves fly, the goods rise from the bed.
				shakes[e.bid] = 0.25
				_burst(at + Vector2(0, -8), 8, [Color("e7c46a"), Color("8fb04a")], 50.0, 0.6, 1.8)
				_gain(at + Vector2(0, -34), e.goods)
				game.play_sfx("swish", at)
				game.play_sfx("rustle", at)
			"pluck":
				# A few leaves and the rustle of the branches.
				var top := grid_to_screen(Vector2(e.tx, e.ty)) + Vector2(0, -60 if e.get("high", false) else -16)
				_burst(top, 3, [Color("8fb04a"), Color("6f9a3a")], 26.0, 0.5, 1.4)
				game.play_sfx("rustle", top)
			"produced":
				pulses[e.bid] = 1.0
				game.play_sfx("done", at)
			"work":
				match e.event:
					"stroke": _burst(at + Vector2(randf_range(-6, 6), -6), 3, [Color("e8cf9c"), Color("d2b47c")], 30.0, 0.5, 1.3)
					"clang":
						_burst(at + Vector2(0, -8), 5, [Color("ffd27a"), Color("ffb040"), Color("fff3c8")], 70.0, 0.35, 1.3)
						if randf() < 0.4: game.play_sfx("pick", at)
					"press": _burst(at + Vector2(0, -4), 3, [Color(1, 1, 0.96, 0.8)], 18.0, 0.6, 2.2, 0.0)
					"pour": _burst(at + Vector2(0, -16), 5, [Color(1, 0.98, 0.9, 0.9)], 20.0, 0.8, 2.0, 20.0)
					"bubble": _burst(at + Vector2(0, -8), 2, [Color("e05a6a"), Color("f2a3ab")], 12.0, 0.6, 2.0, -20.0)
					"bees":
						for i in range(3): particles.append({"pos": at + Vector2(randf_range(-10, 10), -20), "vel": Vector2(randf_range(-20, 20), randf_range(-20, -5)), "t": 0.0, "life": 1.4, "col": Color("e8b830"), "size": 1.4, "grav": 0.0, "bee": true})
					"snip": _burst(at + Vector2(0, -6), 3, [Color(1, 1, 0.97, 0.9)], 16.0, 0.8, 2.0, 30.0)
					"squirt": _burst(at + Vector2(0, -3), 2, [Color(1, 1, 1, 0.9)], 10.0, 0.4, 1.2)
					"squeeze": _burst(at + Vector2(0, -4), 3, [Color("d9a441"), Color("e8c66a")], 14.0, 0.6, 1.6)
					"embers": _burst(at + Vector2(0, -8), 4, [Color("ffb040"), Color("ff7a30")], 50.0, 0.5, 1.2, 40.0)
					"smoke": _burst(at + Vector2(0, -18), 3, [Color(0.7, 0.7, 0.7, 0.6)], 10.0, 1.4, 3.0, -25.0)
				var sound: String = WORK_SOUND.get(e.event, "")
				if sound != "" and randf() < 0.5: game.play_sfx("work_" + sound, at)
	v.events.clear()

const WORK_SOUND := {"stroke": "stroke", "press": "press", "stir": "stir", "bubble": "bubble", "snip": "press", "squirt": "bubble", "shuttle": "stroke", "shape": "stir", "squeeze": "press", "embers": "stroke"}

## Goods with their amount, rising from a place.
func _gain(at: Vector2, goods: Dictionary) -> void:
	var text := ""
	for k in goods: text += "+%d %s  " % [goods[k], Model.NAMES.get(k, k)]
	particles.append({"pos": at, "vel": Vector2(0, -16), "t": 0.0, "life": 1.6, "text": text.strip_edges(), "grav": 0.0, "game": false})

## Seasonal weather around the camera: blossom petals in spring, butterflies
## in summer, falling leaves in autumn, snowflakes in winter.
func _weather(delta: float) -> void:
	weather_timer -= delta
	if weather_timer > 0.0: return
	weather_timer = 0.08
	var cam: Vector2 = game.camera.position
	var half: Vector2 = get_viewport_rect().size / game.camera.zoom * 0.6
	var at := cam + Vector2(randf_range(-half.x, half.x), -half.y - 20.0)
	if Feasts.gathering(village()) and Feasts.big(village()):
		spark_time -= 0.08
		if spark_time <= 0.0:
			spark_time = 1.1
			_burst(feast_node.position + Vector2(randf_range(-90, 90), randf_range(-210, -130)), 16, Feasts.info(village()).colors, 70.0, 1.5, 3.0, 60.0)
	var sky: String = Weather.now(village())
	var much: float = Weather.strength(village())
	if sky in ["regen", "gewitter"]:
		# Rings where the drops fall into water.
		for i in range(4):
			var p := cam + Vector2(randf_range(-half.x, half.x), randf_range(-half.y, half.y))
			if randf() < much and village().water(game.world_cell(p)): particles.append({"pos": p, "vel": Vector2.ZERO, "t": 0.0, "life": 0.9, "col": Color(0.9, 0.97, 1.0, 0.8), "size": 1.0, "grav": 0.0, "game": false, "ring": true})
		return
	if season_w[3] > 0.3:
		for i in range(5 if sky == "schnee" and much > 0.2 else randi() % 2):
			var p := cam + Vector2(randf_range(-half.x, half.x), randf_range(-half.y, -half.y * 0.2))
			particles.append({"pos": p, "vel": Vector2(randf_range(-12, 6), randf_range(28, 46)), "t": 0.0, "life": 14.0, "col": Color(1, 1, 1, 0.85), "size": randf_range(1.2, 2.6), "grav": 0.0, "game": false, "flake": true})
	elif season_w[2] > 0.3 and randf() < 0.55:
		particles.append({"pos": at, "vel": Vector2(randf_range(-20, 20), 26), "t": 0.0, "life": 16.0, "col": [Color("d9922e"), Color("b9532a"), Color("e3bf4a")][randi() % 3], "size": 2.8, "grav": 0.0, "game": false, "leaf": true})
	elif season_w[0] > 0.3 and randf() < 0.35:
		particles.append({"pos": at, "vel": Vector2(randf_range(-10, 22), 18), "t": 0.0, "life": 16.0, "col": Color("f6cfe0"), "size": 2.2, "grav": 0.0, "game": false, "leaf": true})
	elif season_w[1] > 0.5 and randf() < 0.05:
		var p := cam + Vector2(randf_range(-half.x, half.x), randf_range(-half.y, half.y))
		particles.append({"pos": p, "vel": Vector2(randf_range(-18, 18), randf_range(-6, 6)), "t": 0.0, "life": 9.0, "col": [Color("f4e27a"), Color("e9a6c8"), Color("ffffff")][randi() % 3], "size": 2.0, "grav": 0.0, "game": false, "butterfly": true})
	if particles.size() > 900: particles = particles.slice(particles.size() - 900)

func _burst(at: Vector2, n: int, colors: Array, speed: float, life: float, size: float, grav := 160.0) -> void:
	for i in range(n):
		var a := randf_range(-PI * 0.95, -PI * 0.05)
		particles.append({"pos": at, "vel": Vector2(cos(a), sin(a)) * speed * randf_range(0.5, 1.2), "t": 0.0, "life": life * randf_range(0.7, 1.2), "col": colors[i % colors.size()], "size": size * randf_range(0.7, 1.2), "grav": grav})

func _dust(at: Vector2, n: int) -> void:
	for i in range(n):
		particles.append({"pos": at + Vector2(randf_range(-6, 6), 0), "vel": Vector2(randf_range(-14, 14), randf_range(-10, -4)), "t": 0.0, "life": 0.8, "col": Color(0.86, 0.8, 0.66, 0.5), "size": 3.0, "grav": 0.0, "dust": true})

func _leaf(at: Vector2) -> void:
	particles.append({"pos": at, "vel": Vector2(randf_range(-14, 14), 10), "t": 0.0, "life": 2.2, "col": [Color("8fae4a"), Color("c7b248"), Color("6f9a3f")][randi() % 3], "size": 2.6, "grav": 8.0, "leaf": true})

# ------------------------------------------------------------- ground

func _paint_ground(ci: CanvasItem) -> void:
	var v = village()
	if v.expansion >= 3: _paint_hills(ci, v)
	if game.grid and game.photo == null:
		for y in range(Model.SIZE.y):
			for x in range(Model.SIZE.x):
				var d := diamond(Vector2i(x, y))
				ci.draw_polyline(d + PackedVector2Array([d[0]]), Color("375f3833"), 1, true)
	# Unlocked border: a soft line so the player sees the buildable land.
	for y in range(Model.SIZE.y if game.photo == null else 0):
		for x in range(Model.SIZE.x):
			var c := Vector2i(x, y)
			if v.unlocked(c):
				for i in range(4):
					var n: Vector2i = c + Model.DIRS[i]
					if v.inside(n) and not v.unlocked(n):
						var d := diamond(c)
						var a: Vector2 = d[i]
						var b: Vector2 = d[(i + 1) % 4]
						ci.draw_line(a, b, Color(1, 0.95, 0.7, 0.35), 2.0, true)
	for c in v.road_masks: _road(ci, c, 0)
	for c in v.road_masks:
		if v.has_road(c + Vector2i.RIGHT) and v.has_road(c + Vector2i.DOWN) and v.has_road(c + Vector2i.ONE):
			ci.draw_colored_polygon(PackedVector2Array([cell_pos(c), cell_pos(c + Vector2i.RIGHT), cell_pos(c + Vector2i.ONE), cell_pos(c + Vector2i.DOWN)]), ROAD_LOOK[road_season].dirt)
	for c in v.road_masks: _road(ci, c, 1)
	for c in v.road_masks: _road(ci, c, 2)
	# Flat crop beds belong to the ground (characters always stand on top).
	_paint_fields(ci, v)

static func _hill_slope(g: Vector2) -> Vector2:
	return Vector2(Terrain.hill_height(g + Vector2(0.2, 0)) - Terrain.hill_height(g - Vector2(0.2, 0)), Terrain.hill_height(g + Vector2(0, 0.2)) - Terrain.hill_height(g - Vector2(0, 0.2))) / 0.4

## Higher meadows are lighter; light from the upper left shades the slopes.
func _hill_light(c: Vector2i, expansion: int) -> float:
	if expansion < 3 or c.x < 40 or c.y >= 30: return 0.0
	var slope := _hill_slope(c)
	return clampf(slope.x * 0.5 + slope.y * 0.2, -0.17, 0.14) + (Terrain.hill_height(c) - 0.35) * 0.14

## Contour lines as slope edges (marching squares over quarter cells): towards
## the viewer an earthy bank with a shadow, away from the viewer only a lit rim.
## They never change, so they are worked out once: [[point, depth], [point, depth]].
func _hill_banks(v) -> Array:
	const STEP := 0.25
	var lines: Array = []
	for level in [0.25, 0.5, 0.75]:
		for iy in range(42, 118):
			for ix in range(158, 206):
				var g := Vector2(ix, iy) * STEP
				if v.water(Vector2i(g.round())): continue
				var corners := [g, g + Vector2(STEP, 0), g + Vector2(STEP, STEP), g + Vector2(0, STEP)]
				var cuts: Array = []
				for i in range(4):
					var a: float = Terrain.hill_height(corners[i]) - level
					var b: float = Terrain.hill_height(corners[(i + 1) % 4]) - level
					if (a < 0.0) != (b < 0.0): cuts.append(corners[i].lerp(corners[(i + 1) % 4], a / (a - b)))
				for i in range(0, cuts.size() - 1, 2): lines.append([cuts[i], cuts[i + 1]])
	var banks: Array = []
	for line in lines:
		var bank := []
		for g in line:
			var slope := _hill_slope(g)
			var down := grid_to_screen(-slope).normalized()
			bank.append([grid_to_screen(g), maxf(0.0, down.y) * 13.0])
		if bank[0][0].x > bank[1][0].x: bank.reverse()
		banks.append(bank)
	return banks

func _paint_hills(ci: CanvasItem, v) -> void:
	if hill_banks.is_empty(): hill_banks = _hill_banks(v)
	var banks := hill_banks
	var drop := func(bank: Array, from: float, to: float, top: Color, bottom: Color) -> void:
		var a: Vector2 = bank[0][0]
		var b: Vector2 = bank[1][0]
		if minf(bank[0][1], bank[1][1]) < 3.0 or b.x - a.x < 0.2: return
		ci.draw_polygon(PackedVector2Array([a + Vector2(0, bank[0][1] * from), b + Vector2(0, bank[1][1] * from), b + Vector2(0, bank[1][1] * to), a + Vector2(0, bank[0][1] * to)]), PackedColorArray([top, top, bottom, bottom]))
	for bank in banks: drop.call(bank, 0.9, 2.3, Color(0.1, 0.2, 0.08, 0.4), Color(0.1, 0.2, 0.08, 0.0))
	for bank in banks: drop.call(bank, 0.0, 1.0, Color("75643f"), Color("4f4a2c"))
	for i in range(banks.size()):
		var a: Vector2 = banks[i][0][0]
		var b: Vector2 = banks[i][1][0]
		# Slopes facing away show no rim: the raised ground itself tells them.
		var rim := clampf((banks[i][0][1] - 2.5) / 3.0, 0.0, 1.0)
		if rim > 0.05: ci.draw_line(a, b, Color(Color("9fb95c"), rim), 1.8, true)
		# Stones in the bank and grass hanging over its rim, irregular.
		var h := absi(int(a.x * 7.3 + a.y * 13.7)) % 11
		var deep: float = banks[i][0][1]
		if deep < 5.0 or i % 2: continue
		if h < 4: ci.draw_colored_polygon(_blob(a + Vector2(h, deep * (0.5 + h * 0.1)), 2.6 + h * 0.5, 2.0 + h * 0.3), Color("9a937c") if h % 2 else Color("847d68"))
		elif h < 8:
			for k in range(3): ci.draw_line(a + Vector2(k * 2.2, -0.5), a + Vector2(k * 2.6 - 0.6, 2.5 + (h + k) % 3), Color("7f9f48"), 1.3, true)

## Paths in three passes so neighbours join up: 0 grass edge, 1 soil, 2 the
## details (worn track, flat stones, tufts and what the season brings).
## Edges wobble with noise in world space, so both sides of a cell border agree.
func _road(ci: CanvasItem, c: Vector2i, pass_no: int) -> void:
	var v = village()
	var look: Dictionary = ROAD_LOOK[road_season]
	var p := cell_pos(c)
	var bits: int = v.road_masks[c]
	var ends: Array = []
	for i in range(4):
		if bits & (1 << i):
			var dir := (cell_pos(c + Model.DIRS[i]) - p).normalized()
			ends.append((p + cell_pos(c + Model.DIRS[i])) / 2 + dir * 3.0)
	if pass_no < 2:
		var color: Color = look.edge if pass_no == 0 else look.dirt
		var extra := 2.5 if pass_no == 0 else 0.0
		ci.draw_circle(p, _road_hw(p) + extra, color)
		for b in ends: _road_band(ci, p, b, 1.0, extra, color)
		return
	# Worn middle track.
	ci.draw_circle(p, _road_hw(p) * 0.5, look.track)
	for b in ends: _road_band(ci, p, b, 0.5, 0.0, look.track)
	var spots: Array = [[p, Vector2.ZERO]]
	for b in ends: spots.append([p.lerp(b, 0.55), (b - p).normalized()])
	for k in range(spots.size()):
		var q: Vector2 = spots[k][0]
		var dir: Vector2 = spots[k][1]
		var nrm := Vector2(-dir.y, dir.x) if dir != Vector2.ZERO else Vector2(0.9, 0.45)
		var hw := _road_hw(q)
		var h1 := _rh(q.x + 3.1 * k, q.y - 1.7 * k)
		var h2 := _rh(q.y + 7.7, q.x - 4.3 * k)
		if h1 > 0.3: _road_stone(ci, q + nrm * (h2 - 0.5) * hw * 0.9, 3.4 + 2.2 * h1, h2, road_season == 3)
		if dir == Vector2.ZERO: continue
		# Grass tufts hang over the edge; the ground shader colours them by season.
		for t in [0.25, 0.85]:
			var e: Vector2 = p.lerp(q, t / 0.55) if t < 0.55 else q.lerp(q + dir * 12.0, (t - 0.55) / 0.45)
			var side := 1.0 if _rh(e.x, e.y) > 0.5 else -1.0
			if road_season != 3: _road_tuft(ci, e + nrm * side * (_road_hw(e) + 0.5), look.tuft)
		match road_season:
			0:  # Spring: fresh sprouts and a few tiny flowers at the edge.
				var f := q + nrm * (1.0 if h2 > 0.5 else -1.0) * (hw - 1.5)
				_road_tuft(ci, f, Color("6f9b3b"))
				if h1 > 0.45: ci.draw_circle(f + Vector2(1.5, -3.5), 1.4, Color("f6f1da") if h2 > 0.4 else Color("f2cf4a"))
			1:  # Summer: dry pebbles in the dust.
				for j in range(2):
					var r := q + dir * (j * 6.0 - 3.0) + nrm * (_rh(q.x + j, q.y) - 0.5) * hw * 1.4
					ci.draw_circle(r, 1.1, Color("bcb093"))
			2:  # Autumn: fallen leaves.
				for j in range(3):
					var s := _rh(q.x * 1.3 + j, q.y * 0.7 - j)
					var r := q + dir * (j * 7.0 - 7.0) + nrm * (s - 0.5) * hw * 1.6
					_road_leaf(ci, r, s * TAU, AUTUMN_LEAVES[(j + int(s * 7.0)) % AUTUMN_LEAVES.size()])
			3:  # Winter: trodden snow shows the soil here and there.
				if h2 > 0.45:
					ci.draw_set_transform(q + dir * (h1 * 8.0 - 4.0), 0, Vector2(1, 0.55))
					ci.draw_circle(Vector2.ZERO, 2.5 + h1 * 1.5, Color("8a745899"))
					ci.draw_set_transform(Vector2.ZERO)

const ROAD_LOOK := [
	# edge: a soft shadow where the grass meets the path; tuft: grass hanging over it
	{dirt = Color("7b6446"), track = Color("8e7756"), edge = Color("2c331859"), tuft = Color("62803a")},  # spring: moist soil
	{dirt = Color("95805c"), track = Color("ac9672"), edge = Color("2c331859"), tuft = Color("66843a")},  # summer: dry, light dust
	{dirt = Color("7c6244"), track = Color("8f7453"), edge = Color("2c331859"), tuft = Color("66843a")},  # autumn: dark, wet
	{dirt = Color("e3e9f0"), track = Color("c3cbd5"), edge = Color("9aa6b44d"), tuft = Color("00000000")},  # winter: snowed in
]
const AUTUMN_LEAVES := [Color("c8642a"), Color("d9a03a"), Color("a8452a"), Color("8b5a2b")]

static func _rh(x: float, y: float) -> float:
	return fposmod(sin(x * 127.1 + y * 311.7) * 43758.5453, 1.0)

static func _rnoise(q: Vector2) -> float:
	var i := q.floor()
	var f := q - i
	f = f * f * (Vector2(3, 3) - 2.0 * f)
	return lerpf(lerpf(_rh(i.x, i.y), _rh(i.x + 1, i.y), f.x), lerpf(_rh(i.x, i.y + 1), _rh(i.x + 1, i.y + 1), f.x), f.y)

## Half width of a path at a screen point.
static func _road_hw(q: Vector2) -> float:
	return 8.5 + 4.0 * _rnoise(q / 11.0)

static func _road_band(ci: CanvasItem, a: Vector2, b: Vector2, scale: float, extra: float, color: Color) -> void:
	var nrm := (b - a).normalized().orthogonal()
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for k in range(7):
		var q := a.lerp(b, k / 6.0)
		var w := _road_hw(q) * scale + extra
		left.append(q + nrm * w)
		right.append(q - nrm * w)
	right.reverse()
	ci.draw_colored_polygon(left + right, color)
	ci.draw_polyline(left, color, 1.0, true)
	ci.draw_polyline(right, color, 1.0, true)

## Flat stepping stone, seen from above at the isometric angle.
static func _road_stone(ci: CanvasItem, at: Vector2, size: float, twist: float, snowy: bool) -> void:
	var pts := PackedVector2Array()
	for k in range(7):
		var a := TAU * k / 7.0 + twist
		var r := size * (0.8 + 0.35 * _rh(twist * 13.0 + k, size))
		pts.append(at + Vector2(cos(a) * r, sin(a) * r * 0.6))
	var top: Color = Color("f3f6fa") if snowy else [Color("a39b88"), Color("958d7a"), Color("aaa595")][int(twist * 3.0) % 3]
	ci.draw_colored_polygon(pts, Color("4f473b"))
	var inner := PackedVector2Array()
	for q in pts: inner.append(at + (q - at) * 0.86 + Vector2(-0.3, -0.9))
	ci.draw_colored_polygon(inner, top)
	ci.draw_polyline(inner + PackedVector2Array([inner[0]]), top, 1.0, true)
	ci.draw_circle(at + Vector2(-size * 0.3, -size * 0.25), size * 0.22, top.lightened(0.25))

static func _road_tuft(ci: CanvasItem, e: Vector2, color: Color) -> void:
	ci.draw_colored_polygon(PackedVector2Array([e + Vector2(-3, 0.5), e + Vector2(-2.4, -3.2), e + Vector2(-1.2, -0.6),
		e + Vector2(0, -4.6), e + Vector2(1.2, -0.6), e + Vector2(2.6, -3.0), e + Vector2(3, 0.5)]), color)

static func _road_leaf(ci: CanvasItem, at: Vector2, angle: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for k in range(6):
		var a := TAU * k / 6.0
		pts.append(at + Vector2(cos(a) * 3.4, sin(a) * 1.6).rotated(angle) * Vector2(1, 0.7))
	ci.draw_colored_polygon(pts, color)

## Neighbouring beds (and neighbouring berry gardens) form one field: soil
## without gaps and the wooden frame only around the outside.
## Sheet: soil, four frame sides, corner post (tools/beet_teile.py).
func _paint_fields(ci: CanvasItem, v) -> void:
	var parts: Array = []  # [screen y, part, position], painted back to front
	var corners := {}
	for c in v.buildings:
		var kind: String = v.buildings[c].type
		if not kind in Model.FIELD_TYPES: continue
		_field_part(ci, 0, cell_pos(c))
		for side in [[Vector2i.LEFT, 1, -9.0], [Vector2i.UP, 2, -9.0], [Vector2i.DOWN, 3, 9.0], [Vector2i.RIGHT, 4, 9.0]]:
			if not _same_field(v, c + side[0], kind): parts.append([cell_pos(c).y + side[2], side[1], cell_pos(c)])
		for corner in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ONE]: corners[[c + corner, kind]] = true
	for key in corners:
		# The four cells around this corner; a post stands where the frame turns.
		var c: Vector2i = key[0]
		var above := _same_field(v, c - Vector2i.ONE, key[1])
		var below := _same_field(v, c, key[1])
		var left := _same_field(v, c + Vector2i.LEFT, key[1])
		var right := _same_field(v, c + Vector2i.UP, key[1])
		if above == left and below == right or above == right and below == left: continue
		var at := (cell_pos(c) + cell_pos(c - Vector2i.ONE)) * 0.5
		parts.append([at.y + 0.5, 5, at + Vector2(0, 0.0 if above else 2.0)])
	parts.sort_custom(func(p, q): return p[0] < q[0])
	for part in parts: _field_part(ci, part[1], part[2])

func _same_field(v, c: Vector2i, kind: String) -> bool:
	return v.buildings.has(c) and v.buildings[c].type == kind

func _field_part(ci: CanvasItem, part: int, at: Vector2) -> void:
	var g := game.flat_grid(at) as Vector2
	if not Terrain.raised or g.x < 38.0:
		ci.draw_texture_rect_region(FIELD_ART, Rect2(at - Vector2(36, 34), Vector2(72, 60)), Rect2(part * 288, 0, 288, 240))
		return
	# On the hills the bed follows the slope.
	g = game.ground_at(at) as Vector2
	const N := 4
	var base := Terrain.lift(g)
	for iy in range(N):
		for ix in range(N):
			var pts := PackedVector2Array()
			var uvs := PackedVector2Array()
			for corner in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				var t: Vector2 = (Vector2(ix, iy) + corner) / N
				var off := t * Vector2(72, 60) - Vector2(36, 34)
				var here: Vector2 = g + game.flat_grid(off)
				pts.append(at + off + Vector2(0, base - Terrain.lift(here)))
				uvs.append(Vector2((part + t.x) * 288.0, t.y * 240.0) / FIELD_ART.get_size())
			ci.draw_colored_polygon(pts, Color.WHITE, uvs, FIELD_ART)

## Painted crop pictures (assets/painted/feld), loaded on first use.
func _crop_tex(crop: String) -> Texture2D:
	if not crop_art.has(crop): crop_art[crop] = load("res://assets/painted/feld/%s.png" % crop)
	return crop_art[crop]

# ------------------------------------------------------------- objects

func draw_object(node: ObjectNode) -> void:
	var b: Dictionary = node.data
	var kind: String = b.type
	if kind == "Pilze":
		var tex: Texture2D = game.nature.pilze
		var wide := 42.0 + node.cell.x % 3 * 4.0
		node.draw_texture_rect(tex, Rect2(-wide / 2, 8.0 - wide * 0.78, wide, wide * 0.78), false)
		return
	if kind == "Fest":
		var f: Dictionary = Content.FEASTS[int(node.data.get("season", 0))]
		var pic: Texture2D = game.nature[f.file]
		var broad: float = f.tall * pic.get_width() / pic.get_height()
		node.draw_texture_rect(pic, Rect2(-broad / 2, 14.0 - f.tall, broad, f.tall), false)
		return
	if kind == "Tafel":
		var laid: Texture2D = game.nature.fest_tafel
		var size := Vector2(134.0, 134.0 * laid.get_height() / laid.get_width())
		node.draw_texture_rect(laid, Rect2(Vector2(0, -14) - size / 2, size), false)
		return
	if kind == "Ball":
		var up := Vector2(0, -float(node.data.high))
		node.draw_circle(Vector2.ZERO, 4.0, Color(0, 0, 0, 0.16))
		node.draw_circle(up, 6.2, Color("6b2a1c"))
		node.draw_circle(up, 5.3, Color("d9573a"))
		for k in range(3):
			var a: float = float(node.data.turn) + k * TAU / 3.0
			node.draw_arc(up + Vector2.from_angle(a) * 2.6, 2.4, a - 1.2, a + 1.2, 6, Color("f6d98a"), 1.4, true)
		node.draw_circle(up + Vector2(-1.8, -2.0), 1.3, Color(1, 1, 1, 0.55))
		return
	if kind == "Caravan":
		_caravan(node)
		return
	var origin := node.position if kind in ["Scenery", "PenFront"] else sort_point(node.cell, kind)
	# Node-local drawing: shift so that cell coordinates line up.
	var shift := -origin
	if kind == "PenFront":
		if pen_tex(b.kind) != null: _pen_front_pic(node, b.kind, -node.position)
		else: _pen_fence(node, b.kind, -node.position, true)
		return
	if Model.DEFS.has(kind) and Model.DEFS[kind].get("pen", false):
		_pen_back(node, b, shift)
		return
	# On a slope the whole building stands at the height of its middle.
	if Model.DEFS.has(kind): shift.y += Terrain.lift(Vector2(node.cell)) - Terrain.lift(Vector2(node.cell) + Vector2(Model.DEFS[kind].size - Vector2i.ONE) * 0.5)
	match kind:
		"Scenery":
			_sprite(node, Vector2(0, -4), "Baum", Color(0.8, 0.92, 0.78), 1.0)
			return
		"Wildbaum":
			_wild_tree(node, b, shift)
			return
		"Felsen":
			_boulder(node, b, shift)
			return
	var c := node.cell
	var p := cell_pos(c) + shift
	var big: bool = Model.DEFS[kind].size.x > 1
	if kind in Model.FIELD_TYPES:
		_field_crop(node, b, p)
	elif Model.DEFS[kind].has("tree"):
		_orchard_tree(node, b, kind, shift)
	elif b.has("site"):
		_site(node, c, kind, shift, Projects.progress(b))
	else:
		_sprite_at(node, c, kind, shift, Color.WHITE if game.own_art.has(kind) else Content.TINTS.get(kind, Color.WHITE))
	if not game.own_art.has(kind):
		# Buildings that borrow a picture are told apart by a sign and a small prop.
		if Model.DEFS[kind].has("special"): _emblem(node, p, Model.SPECIALISTS[Model.DEFS[kind].special].sign)
		elif Model.DEFS[kind].has("sign"): _emblem(node, p, Model.DEFS[kind].sign)
		_prop(node, kind, p)
	if big and not Model.DEFS[kind].get("pen", false) and not Model.DEFS[kind].has("centre"): _surround(node, b, p)
	if big and game.own_art.has(kind) and Feasts.feast_day(village()) and (Feasts.big(village()) or village().near_centre(c)) or big and kind == "Haus" and Families.garland(village(), b.id): _garland(node, p)
	if b.tier > 1:
		for i in range(b.tier):
			node.draw_circle(p + Vector2(i * 7 - 4, -74 if big else -54), 2.3, Color("ffe49b"))
	var d: Dictionary = Model.DEFS[kind]
	if d.has("duration") and not d.has("harvest") and game.photo == null:
		var at := p + Vector2(-18, 49 if big else 16)
		node.draw_line(at, at + Vector2(36, 0), Color("506749"), 4)
		node.draw_line(at, at + Vector2(36 * b.progress, 0), Color("e9d58a"), 3)
	if kind == "Angler" and not game.own_art.has(kind):
		# Drying nets and a fish rack beside the hut.
		var n0 := p + Vector2(52, -6)
		node.draw_line(n0, n0 + Vector2(0, -30), Color("6b4a2a"), 2.0, true)
		node.draw_line(n0 + Vector2(22, 10), n0 + Vector2(22, -20), Color("6b4a2a"), 2.0, true)
		for i in range(5):
			node.draw_line(n0 + Vector2(0, -28 + i * 6), n0 + Vector2(22, -18 + i * 6), Color(0.85, 0.82, 0.7, 0.7), 0.8, true)
			node.draw_line(n0 + Vector2(i * 5, -28 + i * 2.5), n0 + Vector2(i * 5, -4 + i * 2.5), Color(0.85, 0.82, 0.7, 0.6), 0.8, true)
	if kind == "Lager" and not game.own_art.has(kind):
		for i in range(3):
			var cr := p + Vector2(48 + i * 10, -2 - i * 4)
			node.draw_rect(Rect2(cr - Vector2(6, 10), Vector2(12, 10)), Color("a07040"))
			node.draw_rect(Rect2(cr - Vector2(6, 10), Vector2(12, 10)), Color("5a3a22"), false, 1.0)
			node.draw_line(cr - Vector2(6, 5), cr + Vector2(6, -5), Color("5a3a22"), 1.0)
	if kind in ["Baeckerei", "Kochhaus", "Gasthaus", "Raeucherei", "Koehlerei", "Schmelze", "Schmiede", "Glashuette", "Toepferei"] and b.working and b.crew > 0:
		for i in range(3):
			var phase := fmod(visual_time * 0.5 + i * 0.3, 1)
			node.draw_circle(p + Vector2(26 + sin(phase * 4) * 5, -60 - phase * 35), 4 + phase * 5, Color(0.95, 0.94, 0.85, (1 - phase) * 0.35))
	if kind == "Muehle" and not game.own_art.has(kind):
		var hub := p + Vector2(-5, -78)
		var turning: bool = b.working and b.crew > 0 and not b.paused
		for i in range(4):
			var a: float = visual_time * (1.2 if turning else 0.0) + i * PI / 2
			node.draw_line(hub, hub + Vector2(cos(a), sin(a)) * 29, Color("5c6c54"), 3, true)
			node.draw_line(hub + Vector2(cos(a), sin(a)) * 12, hub + Vector2(cos(a), sin(a)) * 28, Color("efe5c6"), 8, true)
		node.draw_circle(hub, 4, Color("c7a16e"))
	if pulses.has(b.id):
		var a: float = pulses[b.id]
		node.draw_circle(p + Vector2(0, -40 - (1.0 - a) * 30), 6 + (1.0 - a) * 6, Color(1, 0.92, 0.55, a * 0.6))
	if game.show_status and game.photo == null: _status_icon(node, b, p + Vector2(0, 42 if big else 6), big)

## Landmark under construction: the building rises behind the scaffold, a bar
## shows how much of the goods has arrived.
func _site(node: ObjectNode, c: Vector2i, kind: String, shift: Vector2, done: float) -> void:
	var tex: Texture2D = game.art[kind]
	var full := sprite_rect(kind)
	full.position += cell_pos(c) + shift
	var plot := sprite_rect("Rathaus")  # the plot itself has the normal size
	plot.position += cell_pos(c) + shift
	node.draw_texture_rect(game.site_art, plot, false)
	# First the goods pile up on the plot, then the building grows out of it.
	if done > 0.2:
		var high := done
		var size := tex.get_size()
		node.draw_texture_rect_region(tex, Rect2(full.position + Vector2(0, full.size.y * (1.0 - high)), Vector2(full.size.x, full.size.y * high)), Rect2(0, size.y * (1.0 - high), size.x, size.y * high))
	node.rect = Rect2(plot.position + node.position, plot.size)
	node.pick_tex = game.site_art
	var at := cell_pos(c) + shift + Vector2(-30, 50)
	node.draw_line(at, at + Vector2(60, 0), Color("506749"), 6)
	if done > 0.0: node.draw_line(at, at + Vector2(60 * done, 0), Color("e9d58a"), 4)

## In-world state markers: waiting for goods, no worker, paused, working.
func _status_icon(node: ObjectNode, b: Dictionary, p: Vector2, big: bool) -> void:
	var v = village()
	var state: String = game.building_state(b)
	var icon := ""
	var col := Color.WHITE
	match state:
		"paused": icon = "II"; col = Color("8a8f86")
		"no_worker": icon = "?"; col = Color("c0563f")
		"waiting": icon = "…"; col = Color("d39a3a")
		"blocked": icon = "!"; col = Color("c0563f")
		"done": icon = "✓"; col = Color("6c9a45")
		"full": icon = "voll"; col = Color("8a5a2a")
		"trapped": icon = "!"; col = Color("c0563f")
	if icon == "": return
	if state == "full" and b.type in Model.FIELD_TYPES:
		# One sign per row of full beds is enough.
		for d in [Vector2i.LEFT, Vector2i.UP]:
			if _same_field(v, node.cell + d, b.type) and game.building_state(v.buildings[node.cell + d]) == "full": return
	var at := p + Vector2(28 if big else 14, -128 if big else -64)
	var wide := 16.0 if icon.length() > 2 else 10.0
	node.draw_rect(Rect2(at - Vector2(wide, 10), Vector2(wide * 2, 20)), Color("fff4d9"))
	node.draw_rect(Rect2(at - Vector2(wide, 10), Vector2(wide * 2, 20)), col, false, 2.0)
	node.draw_string(ThemeDB.fallback_font, at + Vector2(-wide, 5), icon, HORIZONTAL_ALIGNMENT_CENTER, wide * 2, 12 if icon.length() > 2 else 13, col)

## Hanging sign that tells which woodling lives in a special house.
func _emblem(node: ObjectNode, p: Vector2, sign: String) -> void:
	var at := p + Vector2(-46, -40)
	node.draw_line(at + Vector2(-8, -16), at + Vector2(8, -16), Color("6b4426"), 2.0, true)
	node.draw_line(at + Vector2(0, -16), at + Vector2(0, -12), Color("6b4426"), 1.4, true)
	node.draw_circle(at, 12.5, Color("4b2f1e"))
	node.draw_circle(at, 11.0, Color("f4e2b4"))
	node.draw_circle(at + Vector2(-3, -3), 6.0, Color(1, 1, 1, 0.25))
	var ink := Color("5a3a22")
	match sign:
		"axe":
			node.draw_line(at + Vector2(-5, 6), at + Vector2(4, -5), Color("8a5a32"), 2.2, true)
			node.draw_colored_polygon(PackedVector2Array([at + Vector2(1, -7), at + Vector2(7, -4), at + Vector2(5, 1), at + Vector2(1, -2)]), Color("8d969b"))
		"sprout":
			node.draw_line(at + Vector2(0, 7), at + Vector2(0, -2), Color("5f8a3a"), 2.0, true)
			node.draw_colored_polygon(_blob(at + Vector2(-4, -3), 4.5, 2.6), Color("7fb04a"))
			node.draw_colored_polygon(_blob(at + Vector2(4, -5), 4.5, 2.6), Color("8fc057"))
		"pick":
			node.draw_line(at + Vector2(-5, 6), at + Vector2(4, -4), Color("8a5a32"), 2.2, true)
			node.draw_arc(at + Vector2(3, -3), 7.0, PI * 1.05, PI * 1.95, 8, Color("7a8287"), 2.4, true)
		"hammer":
			node.draw_line(at + Vector2(-4, 7), at + Vector2(3, -3), Color("8a5a32"), 2.2, true)
			node.draw_rect(Rect2(at + Vector2(-1, -8), Vector2(9, 5)), Color("7a8287"))
		"bread":
			node.draw_colored_polygon(_blob(at + Vector2(0, 1), 8.0, 5.0), Color("c98a43"))
			for i in range(3): node.draw_line(at + Vector2(-4 + i * 4, -2), at + Vector2(-2 + i * 4, 3), Color("ecc890"), 1.2, true)
		"bee":
			node.draw_colored_polygon(_blob(at, 6.0, 4.2), Color("e3b02f"))
			node.draw_line(at + Vector2(-1, -4), at + Vector2(-1, 4), ink, 1.6)
			node.draw_line(at + Vector2(3, -3.5), at + Vector2(3, 3.5), ink, 1.6)
			node.draw_colored_polygon(_blob(at + Vector2(-2, -6), 3.0, 2.0), Color(1, 1, 1, 0.8))
		"leaf":
			node.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -8), at + Vector2(6, 0), at + Vector2(0, 8), at + Vector2(-6, 0)]), Color("6f9a5a"))
			node.draw_line(at + Vector2(0, -7), at + Vector2(0, 7), Color("b8d49a"), 1.0, true)
		"fish":
			node.draw_colored_polygon(PackedVector2Array([at + Vector2(-7, 0), at + Vector2(0, -4), at + Vector2(5, 0), at + Vector2(0, 4)]), Color("7f9fb8"))
			node.draw_colored_polygon(PackedVector2Array([at + Vector2(4, 0), at + Vector2(8, -4), at + Vector2(8, 4)]), Color("6f8a9c"))
			node.draw_circle(at + Vector2(-4, -1), 0.9, ink)
		"crate":
			node.draw_rect(Rect2(at - Vector2(6, 5), Vector2(12, 10)), Color("a07040"))
			node.draw_rect(Rect2(at - Vector2(6, 5), Vector2(12, 10)), ink, false, 1.2)
			node.draw_line(at + Vector2(-6, -5), at + Vector2(6, 5), ink, 1.0)
		"smoke":
			node.draw_colored_polygon(PackedVector2Array([at + Vector2(-6, 3), at + Vector2(0, 0), at + Vector2(5, 3), at + Vector2(0, 6)]), Color("b98a5a"))
			for i in range(3): node.draw_circle(at + Vector2(-2 + i * 3, -3 - i * 2), 2.0 + i * 0.6, Color(0.6, 0.6, 0.6, 0.8))
		"cheese":
			node.draw_colored_polygon(PackedVector2Array([at + Vector2(-7, 4), at + Vector2(7, 4), at + Vector2(5, -4), at + Vector2(-3, -6)]), Color("f0c84a"))
			for q in [Vector2(-2, 0), Vector2(3, 1), Vector2(0, -3)]: node.draw_circle(at + q, 1.1, Color("c99a2a"))
		# Phase 4 signs: lumps (coal, clay, ore, sand) and blocks.
		"coal", "clay", "ore", "sand":
			var lump: Color = {"coal": Color("3a3632"), "clay": Color("b5683c"), "ore": Color("7d8790"), "sand": Color("e3cf8f")}[sign]
			node.draw_colored_polygon(PackedVector2Array([at + Vector2(-7, 5), at + Vector2(-4, -3), at + Vector2(1, -6), at + Vector2(7, 0), at + Vector2(6, 5)]), lump)
			node.draw_circle(at + Vector2(-1, -1), 1.6, lump.lightened(0.35))
			if sign == "ore": node.draw_circle(at + Vector2(3, 2), 1.3, Color("d98a4a"))
		"brick", "ingot":
			var block: Color = Color("b5553a") if sign == "brick" else Color("c9ccd0")
			node.draw_colored_polygon(PackedVector2Array([at + Vector2(-7, 4), at + Vector2(7, 4), at + Vector2(5, -3), at + Vector2(-5, -3)]), block)
			node.draw_line(at + Vector2(-5, -3), at + Vector2(5, -3), block.lightened(0.4), 1.4)
		"glass":
			node.draw_colored_polygon(PackedVector2Array([at + Vector2(-4, 6), at + Vector2(4, 6), at + Vector2(5, -2), at + Vector2(2, -7), at + Vector2(-2, -7), at + Vector2(-5, -2)]), Color("9fd0d8"))
			node.draw_line(at + Vector2(-2, -3), at + Vector2(-2, 3), Color(1, 1, 1, 0.8), 1.2)
		"cloth":
			node.draw_rect(Rect2(at - Vector2(6, 5), Vector2(12, 10)), Color("7f9fd8"))
			for i in range(3): node.draw_line(at + Vector2(-6, -3 + i * 3), at + Vector2(6, -3 + i * 3), Color("d8e2f4"), 1.0)
		"gem":
			node.draw_colored_polygon(PackedVector2Array([at + Vector2(0, 7), at + Vector2(-7, -1), at + Vector2(-3, -6), at + Vector2(3, -6), at + Vector2(7, -1)]), Color("d94f7a"))
			node.draw_line(at + Vector2(-7, -1), at + Vector2(7, -1), Color("f6b8cc"), 1.2)
		"paper", "book":
			node.draw_rect(Rect2(at - Vector2(6, 5), Vector2(12, 10)), Color("f6efdf") if sign == "paper" else Color("8a4a3a"))
			if sign == "book": node.draw_rect(Rect2(at - Vector2(4, 3.5), Vector2(8, 7)), Color("f6efdf"))
			for i in range(2): node.draw_line(at + Vector2(-3, -1.5 + i * 3), at + Vector2(3, -1.5 + i * 3), ink, 0.9)
		"star":
			var star := PackedVector2Array()
			for i in range(10): star.append(at + Vector2(sin(i * PI / 5.0), -cos(i * PI / 5.0)) * (7.5 if i % 2 == 0 else 3.2))
			node.draw_colored_polygon(star, Color("e8b830"))
		"coin":
			node.draw_circle(at, 7.0, Color("d9aa2f"))
			node.draw_circle(at, 5.0, Color("efc94f"))
			node.draw_line(at + Vector2(0, -3), at + Vector2(0, 3), Color("a87a1a"), 1.6)
		"coal", "ore", "clay", "sand":
			# A small heap of lumps in the colour of the material.
			var heap: Color = {"coal": Color("3a3a3e"), "ore": Color("a8664a"), "clay": Color("b8774e"), "sand": Color("e2cf8f")}[sign]
			node.draw_colored_polygon(PackedVector2Array([at + Vector2(-8, 5), at + Vector2(-2, -5), at + Vector2(3, -2), at + Vector2(8, 5)]), heap)
			for q in [Vector2(-3, 2), Vector2(2, 1), Vector2(0, -2)]: node.draw_circle(at + q, 1.6, heap.lightened(0.3))
		"ingot":
			node.draw_colored_polygon(PackedVector2Array([at + Vector2(-7, 4), at + Vector2(7, 4), at + Vector2(4, -3), at + Vector2(-4, -3)]), Color("c9884a"))
			node.draw_line(at + Vector2(-3, -1), at + Vector2(3, -1), Color("f0c890"), 1.4, true)
		"anvil":
			node.draw_rect(Rect2(at + Vector2(-7, -5), Vector2(14, 4)), Color("5f666b"))
			node.draw_rect(Rect2(at + Vector2(-3, -1), Vector2(6, 4)), Color("5f666b"))
			node.draw_rect(Rect2(at + Vector2(-6, 3), Vector2(12, 3)), Color("4a5055"))
		"pot":
			node.draw_colored_polygon(_blob(at + Vector2(0, 1), 6.0, 5.5), Color("b8673a"))
			node.draw_rect(Rect2(at + Vector2(-4, -7), Vector2(8, 3)), Color("8f4e2a"))
		"glass":
			node.draw_colored_polygon(PackedVector2Array([at + Vector2(-4, -6), at + Vector2(4, -6), at + Vector2(3, 6), at + Vector2(-3, 6)]), Color(0.62, 0.85, 0.9, 0.9))
			node.draw_line(at + Vector2(-2, -4), at + Vector2(-1, 4), Color(1, 1, 1, 0.8), 1.2, true)
		"cloth":
			node.draw_rect(Rect2(at - Vector2(7, 5), Vector2(14, 10)), Color("7f9fd8"))
			for i in range(3): node.draw_line(at + Vector2(-7, -3 + i * 3), at + Vector2(7, -3 + i * 3), Color("d9e3f5"), 1.0)
		"gem":
			node.draw_colored_polygon(PackedVector2Array([at + Vector2(-6, -2), at + Vector2(-3, -6), at + Vector2(3, -6), at + Vector2(6, -2), at + Vector2(0, 7)]), Color("5fc0c8"))
			node.draw_line(at + Vector2(-6, -2), at + Vector2(6, -2), Color("d6f4f6"), 1.0, true)
		"book":
			node.draw_rect(Rect2(at - Vector2(7, 5), Vector2(14, 10)), Color("8a4a3a"))
			node.draw_rect(Rect2(at - Vector2(5, 4), Vector2(10, 8)), Color("f6eed8"))
			node.draw_line(at + Vector2(0, -4), at + Vector2(0, 4), ink, 1.0)
		"scale":
			node.draw_line(at + Vector2(0, -6), at + Vector2(0, 6), ink, 1.4)
			node.draw_line(at + Vector2(-7, -4), at + Vector2(7, -4), ink, 1.4)
			node.draw_arc(at + Vector2(-6, -1), 3.0, 0, PI, 6, Color("d9aa2f"), 1.6)
			node.draw_arc(at + Vector2(6, -1), 3.0, 0, PI, 6, Color("d9aa2f"), 1.6)
		"cart":
			node.draw_rect(Rect2(at + Vector2(-7, -4), Vector2(13, 6)), Color("a07040"))
			node.draw_circle(at + Vector2(-4, 4), 2.6, ink)
			node.draw_circle(at + Vector2(4, 4), 2.6, ink)

## Painted paddocks (assets/painted/gehege, no animals in the picture): the
## herd walks on the round yard of radius PEN_YARD cells and keeps out of the
## back (grid x + y below PEN_BACK), where the shelter stands.
const PEN_YARD := 1.0
const PEN_BACK := -0.72
var pen_art: Dictionary = {}

func pen_tex(kind: String) -> Texture2D:
	if not pen_art.has(kind):
		var path := "res://assets/painted/gehege/%s.png" % kind
		pen_art[kind] = load(path) if ResourceLoader.exists(path) else null
	return pen_art[kind]

## World rectangle of the paddock picture: the island ends before a road beside it.
func _pen_rect(c: Vector2i, kind: String) -> Rect2:
	var d := diamond(c, Model.DEFS[kind].size)
	var tex := pen_tex(kind)
	var w := (d[1].x - d[3].x) * 0.75
	var h := w * tex.get_height() / tex.get_width()
	return Rect2((d[1].x + d[3].x) * 0.5 - w * 0.5, d[2].y - 4.0 - h, w, h)

## Lower rim of the picture (front fence and rocks), drawn over the herd.
func _pen_front_pic(node: ObjectNode, kind: String, shift: Vector2) -> void:
	var tex := pen_tex(kind)
	var r := _pen_rect(node.cell, kind)
	var d := diamond(node.cell, Model.DEFS[kind].size)
	var mid := (d[0] + d[2]) * 0.5 + Vector2(0, -4)
	var radius := Vector2(r.size.x * 0.5, (d[2].y - d[0].y) * 0.4)
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	for i in range(17):
		var a := PI * i / 16.0
		pts.append(Vector2(mid.x + cos(a) * radius.x, minf(mid.y + sin(a) * radius.y * 0.86, r.end.y)))
	pts.append(Vector2(r.position.x, r.end.y))
	pts.append(r.end)
	for i in range(pts.size()):
		uvs.append((pts[i] - r.position) / r.size)
		pts[i] += shift
	node.draw_colored_polygon(pts, Color.WHITE, uvs, tex)
	node.rect = Rect2(r.position.x, mid.y, r.size.x, r.end.y - mid.y)

## Enclosure: pasture ground, back fence, little shelter and a hay rack.
func _pen_back(node: ObjectNode, b: Dictionary, shift: Vector2) -> void:
	var c := node.cell
	var size: Vector2i = Model.DEFS[b.type].size
	var d := diamond(c, size)
	var center := (d[0] + d[2]) * 0.5
	if pen_tex(b.type) != null:
		var r := _pen_rect(c, b.type)
		node.draw_texture_rect(pen_tex(b.type), Rect2(r.position + shift, r.size), false)
		node.rect = r
		node.pick_tex = pen_tex(b.type)
		if pulses.has(b.id):
			var glow: float = pulses[b.id]
			node.draw_circle(center + shift + Vector2(0, -30 - (1.0 - glow) * 30), 6 + (1.0 - glow) * 6, Color(1, 0.92, 0.55, glow * 0.6))
		if game.show_status and game.photo == null: _status_icon(node, b, d[0] + shift + Vector2(0, 90), true)
		if b.tier > 1:
			for i in range(b.tier): node.draw_circle(d[0] + shift + Vector2(i * 7 - 4, -6), 2.3, Color("ffe49b"))
		return
	var inner := PackedVector2Array()
	for p in d: inner.append(center + (p - center) * 0.94 + shift)
	var ground := Color("c9b77a") if b.type == "Huehnerhof" else Color("86a85a")
	node.draw_colored_polygon(inner, ground)
	var seed: int = b.id * 31
	for i in range(14):
		var t := Vector2(fmod(sin(seed + i * 1.7) * 43758.5, 1.0), fmod(sin(seed + i * 2.3) * 24634.6, 1.0)).abs()
		var p: Vector2 = inner[0].lerp(inner[1], t.x).lerp(inner[3].lerp(inner[2], t.x), t.y)
		node.draw_circle(p, 3.0, ground.darkened(0.12) if i % 2 else ground.lightened(0.1))
	_pen_fence(node, b.type, shift, false)
	# Shelter in the back corner.
	var top: Vector2 = d[0] + shift + Vector2(0, 26)
	var wall := PackedVector2Array([top + Vector2(-22, 0), top + Vector2(22, 0), top + Vector2(22, -18), top + Vector2(-22, -18)])
	node.draw_colored_polygon(wall, Color("9a6a3c"))
	node.draw_polyline(wall + PackedVector2Array([wall[0]]), Color("4b2f1e"), 1.2, true)
	node.draw_rect(Rect2(top + Vector2(-6, -12), Vector2(12, 12)), Color("4a3020"))
	var roof := PackedVector2Array([top + Vector2(-27, -16), top + Vector2(27, -16), top + Vector2(18, -30), top + Vector2(-18, -30)])
	node.draw_colored_polygon(roof, Color("7a8a4a") if b.type != "Huehnerhof" else Color("b0703a"))
	node.draw_polyline(roof + PackedVector2Array([roof[0]]), Color("4b2f1e"), 1.2, true)
	# Hay / feed.
	var hay := top + Vector2(30, 10)
	node.draw_colored_polygon(_blob(hay, 10, 6), Color("e2c76a"))
	for i in range(4): node.draw_line(hay + Vector2(-7 + i * 4, 2), hay + Vector2(-5 + i * 4, -5), Color("c9a84a"), 1.0, true)
	node.rect = Rect2(d[3] + shift + node.position + Vector2(0, -60), Vector2(d[1].x - d[3].x, d[2].y - d[0].y + 60))
	if pulses.has(b.id):
		var a: float = pulses[b.id]
		node.draw_circle(center + shift + Vector2(0, -30 - (1.0 - a) * 30), 6 + (1.0 - a) * 6, Color(1, 0.92, 0.55, a * 0.6))
	if game.show_status and game.photo == null: _status_icon(node, b, d[0] + shift + Vector2(0, 90), true)
	if b.tier > 1:
		for i in range(b.tier): node.draw_circle(d[0] + shift + Vector2(i * 7 - 4, -6), 2.3, Color("ffe49b"))

## Wooden fence along the back (left/top/right) or front edges.
func _pen_fence(node: ObjectNode, kind: String, shift: Vector2, front: bool) -> void:
	var c := node.cell
	var size: Vector2i = Model.DEFS[kind].size
	var d := diamond(c, size)
	var edges: Array = [[d[1], d[2]], [d[2], d[3]]] if front else [[d[3], d[0]], [d[0], d[1]]]
	var wood := Color("8a5a32")
	for e in edges:
		var a: Vector2 = e[0] + shift
		var b: Vector2 = e[1] + shift
		for rail in [8.0, 15.0]:
			node.draw_line(a + Vector2(0, -rail), b + Vector2(0, -rail), Color("4b2f1e"), 3.0, true)
			node.draw_line(a + Vector2(0, -rail), b + Vector2(0, -rail), wood.lightened(0.15), 1.8, true)
		var posts := size.x * 2
		for i in range(posts + 1):
			var p := a.lerp(b, float(i) / posts)
			node.draw_line(p, p + Vector2(0, -19), Color("4b2f1e"), 4.0, true)
			node.draw_line(p, p + Vector2(0, -19), wood, 2.6, true)
	if front:
		node.rect = Rect2(d[3] + shift + node.position + Vector2(0, -20), Vector2(d[1].x - d[3].x, 40))

## 0 by day, 1 at night, smooth at dusk (18-20 h) and dawn (5-7 h).
static func night_factor(hour: float) -> float:
	if hour >= 20.0 or hour < 5.0: return 1.0
	if hour >= 18.0: return (hour - 18.0) / 2.0
	if hour < 7.0: return 1.0 - (hour - 5.0) / 2.0
	return 0.0

func art_key(kind: String) -> String:
	var d: Dictionary = Model.DEFS.get(kind, {})
	return d.get("art", kind)

func _glow(ci: CanvasItem, at: Vector2, radius: float, col: Color, strength: float) -> void:
	for i in range(6):
		var t := float(i) / 6.0
		ci.draw_circle(at, radius * (1.0 - t * 0.82), Color(col.r, col.g, col.b, strength * (0.05 + t * 0.07)))

## Additive light: lit windows, lanterns, glowing ovens, woodlings' little
## lamps on night walks and fireflies.
func _paint_lights(ci: CanvasItem) -> void:
	if night < 0.02: return
	var v = village()
	var flicker := 0.92 + 0.08 * sin(visual_time * 7.3)
	var warm := Color(1.0, 0.72, 0.32)
	for node in building_nodes.values():
		if node.rect.size.x <= 0 or node.modulate.a < 0.5: continue
		var type: String = node.data.type
		if Model.DEFS.has(type) and Model.DEFS[type].has("centre"): _glow(ci, node.rect.get_center(), 120.0, Model.DEFS[type].get("light", warm), night * 0.6 * flicker)
		if type == "Erinnerungshain":
			# One small light for everybody who is remembered here.
			for i in range(mini(24, v.passed.size())):
				var turn := i * 2.4
				var spot: Vector2 = node.position + Vector2(cos(turn) * (18.0 + i % 3 * 9.0), 6.0 + sin(turn) * (8.0 + i % 3 * 4.0))
				_glow(ci, spot, 12.0, warm, night * (1.3 if Feasts.on(v, 3) else 0.8) * flicker)
				ci.draw_circle(spot, 1.6, Color(1.0, 0.9, 0.6, night))
		var key := type if Model.WINDOW_LIGHTS.has(type) else art_key(type)
		var lantern := key in ["Laterne", "Kristalllaterne"]
		# Own pictures have a night picture with lit windows; lanterns still cast light around.
		if not Model.WINDOW_LIGHTS.has(key) or (game.own_art.has(type) and not lantern): continue
		var light := Color(0.45, 0.95, 0.9) if key == "Kristalllaterne" else warm
		for uv in Model.WINDOW_LIGHTS[key]:
			var at: Vector2 = node.rect.position + uv * node.rect.size
			var phase: float = sin(visual_time * 2.1 + at.x * 0.05) * 0.06
			if lantern:
				_glow(ci, at, 46.0, light, night * flicker)
				ci.draw_set_transform(at + Vector2(0, 46), 0, Vector2(1, 0.45))
				_glow(ci, Vector2.ZERO, 60.0, light, night * 0.7)
				ci.draw_set_transform(Vector2.ZERO)
			else:
				_glow(ci, at, 20.0, warm, night * (0.9 + phase))
				ci.draw_circle(at, 3.2, Color(1.0, 0.85, 0.5, 0.55 * night))
	if feast_node != null and feast_node.visible and Feasts.info(v).get("lights", false):
		_glow(ci, feast_node.position + Vector2(0, -40), 150.0, warm, night * (0.35 if v.season() == 3 else 0.7) * flicker)
		for node in building_nodes.values():
			if Feasts.big(v) and node.rect.size.x > 0 and Model.DEFS.has(node.data.type) and Model.DEFS[node.data.type].size == Vector2i(2, 2) and game.own_art.has(node.data.type): _glow(ci, node.position + Vector2(0, 8), 46.0, warm, night * 0.5)
	for view in resident_nodes.values():
		if view.visible and view.resident.get("item", "") != "lantern" and (view.resident.anim in ["walk", "carry_walk"] or view.resident.task.get("type", "") == "feast"):
			_glow(ci, view.position + Vector2(8, -30), 22.0, warm, night * (0.2 if view.resident.task.get("type", "") == "feast" else 0.55))
	for view in resident_nodes.values():
		if view.visible and view.resident.get("item", "") == "lantern": _glow(ci, view.position + Vector2(0, -30), 34.0, Color(1.0, 0.6, 0.2), night * 0.32 * flicker)
	for i in range(fireflies.size()):
		var base: Vector2 = fireflies[i]
		var p := base + Vector2(sin(visual_time * 0.33 + i) * 30, cos(visual_time * 0.47 + i * 1.3) * 16)
		var blink := maxf(0.0, sin(visual_time * 1.6 + i * 2.1))
		if blink <= 0.05: continue
		ci.draw_circle(p, 5.0, Color(0.75, 1.0, 0.35, 0.12 * blink * night))
		ci.draw_circle(p, 1.8, Color(0.95, 1.0, 0.6, 0.8 * blink * night))

## Little hearts when the player says hello to an animal.
func hearts(at: Vector2) -> void:
	for i in range(4):
		particles.append({"pos": at + Vector2(randf_range(-8, 8), -24), "vel": Vector2(randf_range(-8, 8), -22), "t": 0.0, "life": 1.3, "col": Color("e8606a"), "size": 2.6, "grav": 0.0, "game": false, "heart": true})

## Small things beside a building that show its trade (the buildings
## themselves share painted pictures).
func _prop(node: ObjectNode, kind: String, p: Vector2) -> void:
	var at := p + Vector2(54, -2)
	var line := Color("4b2f1e")
	match kind:
		"Bergwerk", "Lehmgrube", "Sandgrube", "Koehlerei":
			# Heap of the material; the kiln's heap smokes while it works.
			var col: Color = {"Bergwerk": Color("a8664a"), "Lehmgrube": Color("b8774e"), "Sandgrube": Color("e2cf8f"), "Koehlerei": Color("3a3a3e")}[kind]
			node.draw_colored_polygon(PackedVector2Array([at + Vector2(-16, 4), at + Vector2(-6, -12), at + Vector2(4, -8), at + Vector2(16, 4)]), col)
			node.draw_polyline(PackedVector2Array([at + Vector2(-16, 4), at + Vector2(-6, -12), at + Vector2(4, -8), at + Vector2(16, 4)]), line, 1.2, true)
			for q in [Vector2(-6, -2), Vector2(3, -3), Vector2(-1, -8), Vector2(8, 1)]: node.draw_circle(at + q, 2.4, col.lightened(0.28))
			if kind == "Bergwerk":
				# Ore cart on short rails.
				var cart := at + Vector2(26, 2)
				node.draw_line(cart + Vector2(-12, 5), cart + Vector2(14, 5), Color("6f7468"), 1.6)
				node.draw_colored_polygon(PackedVector2Array([cart + Vector2(-9, -8), cart + Vector2(9, -8), cart + Vector2(6, 2), cart + Vector2(-6, 2)]), Color("7a5a3a"))
				node.draw_circle(cart + Vector2(-4, 3), 2.6, line)
				node.draw_circle(cart + Vector2(4, 3), 2.6, line)
				node.draw_circle(cart + Vector2(0, -9), 3.0, col)
		"Schmelze":
			for i in range(5):
				var q := at + Vector2(-8 + (i % 3) * 8 + (4 if i >= 3 else 0), 0 - (5 if i >= 3 else 0))
				node.draw_rect(Rect2(q - Vector2(4, 5), Vector2(8, 5)), Color("c9884a"))
				node.draw_rect(Rect2(q - Vector2(4, 5), Vector2(8, 5)), line, false, 1.0)
		"Schmiede":
			node.draw_rect(Rect2(at + Vector2(-5, -6), Vector2(10, 9)), Color("7a5a3a"))
			node.draw_rect(Rect2(at + Vector2(-10, -12), Vector2(20, 6)), Color("5f666b"))
			node.draw_colored_polygon(PackedVector2Array([at + Vector2(10, -12), at + Vector2(17, -10), at + Vector2(10, -8)]), Color("5f666b"))
			node.draw_rect(Rect2(at + Vector2(-10, -12), Vector2(20, 6)), line, false, 1.0)
		"Toepferei", "Glashuette":
			var col2 := Color("b8673a") if kind == "Toepferei" else Color(0.62, 0.85, 0.9, 0.9)
			for i in range(3):
				var q := at + Vector2(-10 + i * 10, 0)
				node.draw_colored_polygon(_blob(q + Vector2(0, -5), 4.2, 5.0), col2)
				node.draw_rect(Rect2(q + Vector2(-2, -13), Vector2(4, 4)), col2.darkened(0.2))
		"Weberei":
			node.draw_line(at + Vector2(-14, 2), at + Vector2(-14, -24), line, 2.0)
			node.draw_line(at + Vector2(14, 6), at + Vector2(14, -20), line, 2.0)
			node.draw_line(at + Vector2(-14, -22), at + Vector2(14, -18), line, 1.0)
			for i in range(3):
				var q := at + Vector2(-10 + i * 8, -21 + i * 1.2)
				node.draw_rect(Rect2(q, Vector2(6, 12 + sin(visual_time * 2.0 + i) * 1.0)), [Color("7f9fd8"), Color("d98a8a"), Color("e6d48a")][i])
		"Kontor":
			for i in range(3):
				var cr := at + Vector2(-10 + i * 10, -i * 3)
				node.draw_rect(Rect2(cr - Vector2(6, 10), Vector2(12, 10)), Color("a07040"))
				node.draw_rect(Rect2(cr - Vector2(6, 10), Vector2(12, 10)), line, false, 1.0)
			node.draw_colored_polygon(_blob(at + Vector2(24, -6), 6, 8), Color("8a5a32"))
			node.draw_line(at + Vector2(18, -8), at + Vector2(30, -8), line, 1.0)
		"Schule", "Rathaus", "Bibliothek", "Universitaet", "Akademie":
			# Flag pole; every house of the community flies its own colour.
			var flag: Color = {"Schule": Color("d9aa2f"), "Rathaus": Color("c0563f"), "Bibliothek": Color("5f8ac0"), "Universitaet": Color("8a5fc0"), "Akademie": Color("f2e6b0")}[kind]
			node.draw_line(at, at + Vector2(0, -58), line, 2.2)
			var wave := sin(visual_time * 2.4 + node.cell.x) * 2.5
			node.draw_colored_polygon(PackedVector2Array([at + Vector2(1, -57), at + Vector2(22, -53 + wave), at + Vector2(1, -44)]), flag)
			node.draw_circle(at + Vector2(0, -59), 2.2, Color("e8c64a"))

## Caravan cart on its way to or from the neighbours. The picture faces the
## lower left; mirrored for the right and tilted a little when driving uphill.
func _caravan(node: ObjectNode) -> void:
	var heading: Vector2 = node.data.heading
	var dir := -signf(heading.x)
	var tex: Texture2D = CART_ART
	var size := Vector2(CART_WIDTH, CART_WIDTH * tex.get_height() / tex.get_width())
	node.draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.4))
	node.draw_circle(Vector2.ZERO, CART_WIDTH * 0.42, Color(0.2, 0.25, 0.15, 0.25))
	var tilt := 0.3 if heading.y < 0.0 else 0.0
	node.draw_set_transform_matrix(Transform2D(Vector2(dir, tilt), Vector2(0, 1), Vector2(0, sin(visual_time * 9.0) * 0.6)))
	node.draw_texture_rect(tex, Rect2(Vector2(-size.x * 0.5, -size.y * 0.86), size), false)
	node.draw_set_transform(Vector2.ZERO)

## Carts are seen leaving over the village roads to the map edge and coming
## home the same way. Pure display: the travel time is the model's.
func _sync_caravans(v) -> void:
	for node in caravan_nodes.duplicate():
		if not v.caravans.any(func(car): return is_same(car, node.data.car)):
			caravan_nodes.erase(node)
			node.queue_free()
	var office := Vector2i(-1, -1)
	if not v.caravans.is_empty():
		for c in v.buildings:
			if v.buildings[c].type == "Kontor": office = c
	for i in range(v.caravans.size()):
		var car: Dictionary = v.caravans[i]
		# The model keeps the order and appends, so node i belongs to caravan i.
		if i == caravan_nodes.size():
			var fresh := ObjectNode.new()
			fresh.world = self
			fresh.data = {"type": "Caravan", "id": -1000 - i, "car": car, "heading": Vector2(-1, -0.5)}
			objects.add_child(fresh)
			caravan_nodes.append(fresh)
		var node: ObjectNode = caravan_nodes[i]
		node.visible = office.x >= 0
		if not node.visible: continue
		var home: bool = float(car.t) < float(car.total) * 0.5
		var d := node.data
		# One search per direction; again only if the office moved or something was built in the way.
		if d.get("home") != home or d.get("office") != office or (d.revision != v.revision and not d.cells.all(v.walkable)):
			d.home = home
			d.office = office
			d.cells = _caravan_cells(v, office, str(car.to))
			d.path = _caravan_path(v, d.cells, office)
			d.length = 0.0
			for k in range(1, d.path.size()): d.length += d.path[k - 1].distance_to(d.path[k])
		d.revision = v.revision
		# A very long way is driven faster, so the cart is always out of sight at half time.
		var speed := maxf(CART_SPEED, float(d.length) / (0.45 * maxf(1.0, float(car.total))))
		var left: float = (float(car.t) if home else float(car.total) - float(car.t)) * speed
		node.visible = left < float(d.length)
		if not node.visible: continue
		var k := 1
		while k < d.path.size() - 1 and left > d.path[k - 1].distance_to(d.path[k]):
			left -= d.path[k - 1].distance_to(d.path[k])
			k += 1
		var a: Vector2 = d.path[k - 1]
		var b: Vector2 = d.path[k]
		node.position = grid_to_screen(a.move_toward(b, left))
		var heading := grid_to_screen(a - b if home else b - a)
		# Straight up or down the screen keeps the side the cart was showing.
		if absf(heading.x) < 1.0: heading.x = signf(d.heading.x)
		d.heading = Vector2(heading.x, clampf(heading.y, -absf(heading.x) * 0.5, absf(heading.x) * 0.5))
		node.queue_redraw()

## Cells from the trade office to the map edge: to a road at the edge
## or to the western forest, whichever crosses less meadow. Empty if walled in.
func _caravan_cells(v, office: Vector2i, to: String) -> Array[Vector2i]:
	var best: Array[Vector2i] = []
	var doors: Array[Vector2i] = v.entrances(office)
	if doors.is_empty(): return best
	# Start on a road if one touches the office, otherwise on the side facing the player.
	var rank := func(c: Vector2i) -> int: return c.x + c.y + (1000 if v.has_road(c) else 0)
	var start: Vector2i = doors.reduce(func(m, c): return c if rank.call(c) > rank.call(m) else m)
	var row := office.y + 2 + (to.hash() % 5 - 2) * 2  # every neighbour has its own gap in the forest
	var west := Vector2i(-1, -1)
	var goals := {}  # map side -> nearest road cell there
	for y in range(v.SIZE.y):
		for x in range(v.SIZE.x):
			if x > 0 and y > 0 and x < v.SIZE.x - 1 and y < v.SIZE.y - 1: continue
			var c := Vector2i(x, y)
			if not Nav.reachable(v, start, c): continue
			if x == 0 and (west.x < 0 or absi(y - row) < absi(west.y - row)): west = c
			var side := _edge_side(c)
			if v.has_road(c) and (not goals.has(side) or start.distance_squared_to(c) < start.distance_squared_to(goals[side])): goals[side] = c
	if west.x == 0: goals.west = west
	var best_cost := INF
	for goal in goals.values():
		var cells: Array[Vector2i] = [start]
		cells.append_array(v.route(start, goal))
		var meadow := cells.filter(func(c): return not v.has_road(c)).size()
		if meadow * 1000 + cells.size() < best_cost:
			best_cost = meadow * 1000 + cells.size()
			best = cells
	return best

## Way points of a cart, ending beyond the map edge. Roads are followed
## cell by cell, meadow stretches are cut straight.
func _caravan_path(v, cells: Array[Vector2i], office: Vector2i) -> Array[Vector2]:
	# Walled in: straight to the western edge, rather than no cart at all.
	if cells.is_empty(): return [Vector2(office) + Vector2(0.5, 2.3), Vector2(-CART_BEYOND, office.y + 2.3)]
	var path: Array[Vector2] = [Vector2(cells[0])]
	var i := 0
	while i < cells.size() - 1:
		var j := i + 1
		while j < cells.size() - 1 and not v.has_road(cells[i]) and not v.has_road(cells[j]) and Nav.clear(v, cells[i], cells[j + 1]): j += 1
		path.append(Vector2(cells[j]))
		i = j
	var end: Vector2i = cells[-1]
	path.append(Vector2(end) + _edge_side(end) * CART_BEYOND)
	return path

## Direction in which a border cell leaves the map.
func _edge_side(c: Vector2i) -> Vector2:
	if c.x == 0: return Vector2.LEFT
	if c.y == 0: return Vector2.UP
	return Vector2.RIGHT if c.x == Model.SIZE.x - 1 else Vector2.DOWN

## Woodlings handing over goods (or resting) at the same spot stand side by
## side. Display only: the model keeps them on the exact spot.
func _spread(view: Node2D, game_delta: float) -> void:
	var r: Dictionary = view.resident
	var at := Vector2(r.x, r.y)
	var standing := true
	if r.anim in ["walk", "carry_walk"] and not r.path.is_empty():
		# The last steps already lead to the free place.
		standing = at.distance_to(r.path[-1]) < 0.7
		at = r.path[-1]
	var spot := Vector2i((at * 10.0).round())
	if not standing or view.place.x != spot.x or view.place.y != spot.y:
		spread_slots.erase(view.place)
		view.place = WoodlingView.NO_PLACE
		if standing:
			var n := 0
			while spread_slots.has(Vector3i(spot.x, spot.y, n)): n += 1
			view.place = Vector3i(spot.x, spot.y, n)
			spread_slots[view.place] = r.id
	var goal := Vector2.ZERO
	if standing:
		# Work spots are pulled from the cell centre towards their building.
		var pull := at - at.round()
		var wall := Vector2(signf(pull.x), 0) if absf(pull.x) > absf(pull.y) else Vector2(0, signf(pull.y) if pull.y != 0.0 else -1.0)
		var place: Vector2 = SPREAD[view.place.z % SPREAD.size()]
		goal = Vector2(wall.y, wall.x) * place.x - wall * place.y
	else: goal = _give_way(r)
	view.offset = view.offset.move_toward(goal, game_delta * (0.6 if standing else 1.4))

## Woodlings on their way keep to the right when somebody comes towards them;
## those going the same way side by side take their own lanes. Display only.
func _give_way(r: Dictionary) -> Vector2:
	var at := Vector2(r.x, r.y)
	var dir: Vector2 = (r.path[0] - at).normalized()
	if dir == Vector2.ZERO: return dir
	var meeting := false
	var lane := 0
	var home := Vector2i((at / 2.0).floor())
	for y in range(-1, 2):
		for x in range(-1, 2):
			for o in walkers.get(home + Vector2i(x, y), []):
				if o.id == r.id: continue
				var way := Vector2(o.x, o.y) - at
				if way.length_squared() > 4.0: continue
				var same := dir.dot((o.path[0] - Vector2(o.x, o.y)).normalized()) > 0.3
				if same:
					if o.id < r.id and way.length_squared() < 0.5: lane += 1
				elif way.dot(dir) > -0.5: meeting = true
	if not meeting and lane == 0: return Vector2.ZERO
	var side := (0.38 + 0.4 * (lane % 2)) if meeting else [0.0, 0.55, -0.55][lane % 3] as float
	var goal := Vector2(-dir.y, dir.x) * side
	return goal if village().walkable(Vector2i((at + goal).round())) else goal * 0.4

## Dresses a building up with small pictures that fit its neighbourhood
## (water, forest, road, other houses, rocks). Recomputed when the world changes.
func _surround(node: ObjectNode, b: Dictionary, p: Vector2) -> void:
	if not surround_cache.has(b.id):
		var s: Dictionary = village().surroundings(node.cell)
		var first: Array = []
		var second: Array = []
		for tag in Content.SURROUND_PROPS:
			if not s[tag]: continue
			var files: Array = Content.SURROUND_PROPS[tag]
			first.append(files[0])
			if files.size() > 1: second.append(files[1])
		# Only free cells in front of the house, never a road, bed or other building.
		var cells := front_cells(node.cell, int(b.id))
		var list: Array = []
		for file in first + second:
			if list.size() >= cells.size(): break
			var cell: Vector2i = cells[list.size()]
			surround_taken[cell] = b.id
			list.append([file, cell])
		surround_cache[b.id] = list
	for prop in surround_cache[b.id]:
		var tex: Texture2D = game.nature[prop[0]]
		var height := 24.0 if prop[0] in ["steg", "blumenkuebel", "steine_klein"] else 30.0
		var size := Vector2(height * tex.get_width() / tex.get_height(), height)
		var foot: Vector2 = p + cell_pos(prop[1]) - cell_pos(node.cell) + Vector2(0, 10)
		node.draw_texture_rect(tex, Rect2(foot - Vector2(size.x / 2, size.y), size), false)

## Free cells along the two front sides of a 2x2 building; the id varies the order.
func front_cells(c: Vector2i, id: int) -> Array[Vector2i]:
	var v = village()
	var result: Array[Vector2i] = []
	var all := [Vector2i(0, 2), Vector2i(2, 1), Vector2i(1, 2), Vector2i(2, 0)]
	for i in range(all.size()):
		var cell: Vector2i = c + all[(i + id) % all.size()]
		if v.inside(cell) and not v.water(cell) and not v.occupied.has(cell) and surround_taken.get(cell, id) == id: result.append(cell)
	return result

## Tree picture of the current season; the next season fades in over it.
func _tree(node: CanvasItem, rect: Rect2, tint: Color, c: Vector2i, sort := -1, ripe := 0.0, left := -1.0) -> void:
	if sort < 0:
		sort = Model.tree_sort(c)
		if village().wild_apples(c): ripe = 1.0
		elif village().buildings.has(c): left = Residents.picking(village(), village().buildings[c])
	var pictures: Array = game.tree_sorts[sort]
	# Lifted a little, so the dark crowns match the bright painted houses.
	tint *= Color(1.12, 1.12, 1.0) if sort == 0 else Color(0.96, 0.92, 0.92)
	# At night the trees sink back like the houses do into their night picture.
	tint = tint.darkened(0.3 * night)
	# The green cast that varies the trees must not colour the snow.
	tint = tint.lerp(Color(1, 1, 1, tint.a), season_w[3])
	# Nor grey the blossoms.
	if game.tree_fruits[sort] != null: tint = tint.lerp(Color(1, 1, 1, tint.a).darkened(0.3 * night), season_w[0])
	var main := 0
	for i in range(4):
		if season_w[i] > season_w[main]: main = i
	node.draw_texture_rect(pictures[main], rect, false, tint)
	for i in range(4):
		if i != main and season_w[i] > 0.01: node.draw_texture_rect(pictures[i], rect, false, Color(tint.r, tint.g, tint.b, season_w[i]))
	# Being picked: the ripe fruit fades as it goes into the basket.
	if left >= 0.0:
		node.draw_texture_rect(game.tree_fruits[sort], rect, false, Color(tint.r, tint.g, tint.b, left))
		return
	# The pictures are bare: first small green fruit fades in, then its ripe colour.
	if ripe > 0.0: node.draw_texture_rect(game.tree_unripe[sort], rect, false, Color(tint.r, tint.g, tint.b, smoothstep(0.35, 0.6, ripe)))
	if ripe > 0.65: node.draw_texture_rect(game.tree_fruits[sort], rect, false, Color(tint.r, tint.g, tint.b, 1.0 if ripe >= 1.0 else smoothstep(0.65, 1.0, ripe) * 0.5))

## Picture of a tree in the present season, for clicks and outlines.
func tree_tex(c: Vector2i) -> Texture2D:
	return game.tree_sorts[Model.tree_sort(c)][season_w.find(season_w.max())]

## Planted fruit tree: bare after planting and after every harvest.
func _orchard_tree(node: ObjectNode, b: Dictionary, kind: String, shift: Vector2) -> void:
	var rect := sprite_rect(kind, _tree_scale(node.cell))
	rect.position += cell_pos(node.cell) + shift
	var foot := Vector2(rect.get_center().x, rect.end.y)
	if shakes.has(b.id): node.draw_set_transform(foot, sin(visual_time * 45.0) * 0.01, Vector2.ONE)
	_tree(node, Rect2(rect.position - foot, rect.size) if shakes.has(b.id) else rect, Color.WHITE, node.cell, (Content.TREE_SORTS + Content.ORCHARD_SORTS).find(Model.DEFS[kind].tree), 0.0 if village().resting(b) else float(b.progress), Residents.picking(village(), b))
	node.draw_set_transform(Vector2.ZERO)
	node.rect = Rect2(rect.position + node.position, rect.size)
	node.pick_tex = game.art[kind]
	if village().is_ripe(b): _ripe_mark(node, Vector2(foot.x, rect.position.y + 8), b)

func _blob(c: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(14):
		var a := float(i) / 14.0 * TAU
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts

## Where a picture is drawn, relative to the centre of its first cell.
func sprite_rect(kind: String, tree_scale := 1.0) -> Rect2:
	var tex: Texture2D = game.art[kind]
	var size := Vector2(140, 163) * tree_scale
	if kind == "Baum" or Model.DEFS[kind].has("tree"): return Rect2(Vector2(-size.x / 2, 20.0 - size.y), size)
	if kind in Model.FIELD_TYPES: size = Vector2(73, 73.0 * tex.get_height() / tex.get_width())
	elif Model.DEFS[kind].has("file"):
		var tall: float = Model.DEFS[kind].get("tall", 54.0)
		size = Vector2(tall * tex.get_width() / tex.get_height(), tall)
	elif art_key(kind) == "Laterne": size = Vector2(76, 100)
	else:
		# Painted buildings: the stone base lies centred on the plot. Pictures of
		# 384 pixels keep a wider empty margin than those of 256.
		var cells: int = Model.DEFS[kind].size.x
		var base: float = BASE_WIDTH[cells]
		var part := Vector2(0.794, 0.9) if tex.get_width() > 300 else Vector2(0.91, 0.93)
		base *= float(Model.DEFS[kind].get("scale", 1.0))
		if kind == "Dorflinde": base *= 1.0 + 0.07 * village().rank  # grows with the village
		var side := base / part.x
		return Rect2(-side / 2, (cells - 1) * TILE.y / 2 + base * 0.235 - side * part.y, side, side)
	return Rect2(Vector2(-size.x / 2, 20.0 - size.y), size)

## Trees beside a road stay small enough to leave it free.
func _tree_scale(c: Vector2i) -> float:
	var v = village()
	for y in range(-1, 2):
		for x in range(-1, 2):
			if v.has_road(c + Vector2i(x, y)): return 0.68
	return 1.0

func _sprite_at(node: ObjectNode, c: Vector2i, kind: String, shift: Vector2, tint := Color.WHITE) -> void:
	var rect := sprite_rect(kind, _tree_scale(c) if kind == "Baum" else 1.0)
	rect.position += cell_pos(c) + shift
	var key: String = game.look(kind, int(node.data.get("id", 0)))
	if kind == "Baum": _tree(node, rect, tint, c)
	else:
		node.draw_texture_rect(game.art[key], rect, false, tint)
		if night > 0.0 and game.night_art.has(key): node.draw_texture_rect(game.night_art[key], rect, false, Color(1, 1, 1, night))
	node.rect = Rect2(rect.position + node.position, rect.size)
	node.pick_tex = game.art[key]

## Darkness at the given hour: dusk from 18:30 to 20:00, dawn from 5:00 to 6:30.
static func night_weight(hour: float) -> float:
	if hour >= 12.0: return smoothstep(18.5, 20.0, hour)
	return 1.0 - smoothstep(5.0, 6.5, hour)

func _sprite(node: ObjectNode, at: Vector2, kind: String, tint: Color, scale: float) -> void:
	var rect := sprite_rect(kind, scale)
	rect.position += at
	if kind == "Baum": _tree(node, rect, tint, node.cell)
	else: node.draw_texture_rect(game.art[kind], rect, false, tint)
	node.rect = Rect2(rect.position + node.position, rect.size)

func _wild_tree(node: ObjectNode, b: Dictionary, shift: Vector2) -> void:
	var p := cell_pos(node.cell) + shift + Vector2(0, 3)
	var variant: int = (b.id * 7919) % 5
	var tint: Color = [Color(0.86, 1.0, 0.82), Color(0.8, 0.95, 0.78), Color(0.92, 1.0, 0.86), Color(0.84, 0.98, 0.9), Color(0.95, 0.98, 0.8)][variant]
	var grown: bool = b.stock > 0
	var growth: float = 1.0 if grown else float(b.progress)
	# Stump stays visible under young trees: sustainable forestry made visible.
	if not grown: _prop_pic(node, "baumstumpf", p + Vector2(-10, 2), 30.0)
	var shake := 0.0
	if shakes.has(b.id): shake = sin(visual_time * 55.0) * shakes[b.id] * 6.0
	if growth < 0.15:
		# Fresh sapling.
		var s := p + Vector2(6, 0)
		node.draw_line(s, s + Vector2(0, -12), Color("6b4a2a"), 2.0, true)
		node.draw_colored_polygon(_blob(s + Vector2(-3, -12), 4.0, 2.6), Color("8fbf4f"))
		node.draw_colored_polygon(_blob(s + Vector2(3, -14), 4.0, 2.6), Color("79ab43"))
		node.rect = Rect2(node.position + s - Vector2(8, 20), Vector2(16, 20))
		node.pick_tex = null
		return
	var scale := 1.0 if grown else lerpf(0.32, 0.85, (growth - 0.15) / 0.85)
	var size := Vector2(140, 163) * scale * (0.92 + variant * 0.04) * _tree_scale(node.cell)
	var rect := Rect2(p - Vector2(size.x / 2, size.y - 17 * scale), size)
	if shake != 0.0:
		node.draw_set_transform(p, shake * 0.01, Vector2.ONE)
		rect.position -= p
	_tree(node, rect, tint, node.cell)
	node.draw_set_transform(Vector2.ZERO)
	node.rect = Rect2(p - Vector2(size.x / 2, size.y - 17 * scale) + node.position, size)
	node.pick_tex = tree_tex(node.cell)
	# A chopping block beside a tree that is being worked.
	if grown and b.stock < 3: _prop_pic(node, "hackklotz", p + Vector2(22, 8), 30.0)

## Painted nature picture standing on `foot`, `width` wide.
func _prop_pic(node: CanvasItem, file: String, foot: Vector2, width: float) -> void:
	var tex: Texture2D = game.nature[file]
	var dims := Vector2(width, width * tex.get_height() / tex.get_width())
	node.draw_texture_rect(tex, Rect2(foot - Vector2(dims.x / 2, dims.y), dims), false)

func _boulder(node: ObjectNode, b: Dictionary, shift: Vector2) -> void:
	var p := cell_pos(node.cell) + shift + Vector2(0, 8)
	var amount: float = float(b.stock) / 6.0
	var size: float = lerpf(0.45, 1.0, amount)
	var off := Vector2.ZERO
	if shakes.has(b.id): off = Vector2(sin(visual_time * 70.0) * 1.2, 0)
	p += off
	# Painted boulder (every third one a rocky outcrop); nearly used up it is a few loose stones.
	var file := "steine_klein" if amount <= 0.34 else ("felsnase" if b.id % 3 == 0 else "felsen")
	var tex: Texture2D = game.nature[file]
	var w := 66.0 * (1.0 if amount <= 0.34 else size)
	var dims := Vector2(w, w * tex.get_height() / tex.get_width())
	var rect := Rect2(p - Vector2(dims.x / 2, dims.y - 8), dims)
	node.draw_texture_rect(tex, rect, false)
	node.rect = Rect2(rect.position + node.position, rect.size)
	node.pick_tex = tex

## Bed with its crop: every variety has its own plants, growing in four
## stages. Overripe beds droop and turn brownish (half harvest).
func _field_crop(node: ObjectNode, b: Dictionary, p: Vector2) -> void:
	var v = village()
	node.rect = Rect2(p - Vector2(36, 34) + node.position, Vector2(72, 44))
	node.pick_tex = null
	# Harvested by the player: the plants stand until a woodling has cut them.
	var left: float = Residents.picking(v, b) if b.type == "Feld" and not b.get("sown", true) else -1.0
	if not b.get("sown", true) and left <= 0.0:
		for i in range(5):
			node.draw_circle(p + Vector2(-14 + i * 7, -2 + (i % 2) * 3), 1.2, Color("a98256"))
		return
	var bush: bool = b.type == "Beeren"
	var crop: String = b.get("crop", "korn")
	# Berry bushes keep their size; their berries are green until they are ripe.
	if bush: crop = "beeren" if b.progress >= 1.0 or Residents.picking(v, b) > 0.35 else "beeren_unreif"
	var stage := mini(3, int(b.progress * 4)) if left < 0.0 else 3
	var gone: bool = v.withered(b) and left < 0.0
	var old: bool = (v.overripe(b) or gone) and left < 0.0
	var sway := sin(visual_time * 1.6 + node.cell.x) * 0.03
	if shakes.has(b.id): sway += sin(visual_time * 45.0) * 0.06
	# Four painted plants, back to front; young ones small and green, overripe ones wilted.
	var tex := _crop_tex(crop)
	var grow: float = [0.38, 0.58, 0.8, 1.0][stage] if not bush else lerpf(0.75, 0.9, b.progress)
	var tint := Color(0.72, 1.0, 0.62) if stage < 2 and not bush else Color.WHITE
	if old: tint = Color(0.9, 0.78, 0.5)
	if gone: tint = Color(0.5, 0.4, 0.3)
	var h := 34.0 * grow
	var dims := Vector2(h * tex.get_width() / tex.get_height(), h)
	var spots := [Vector2(0, -13), Vector2(-15, -5), Vector2(15, -5), Vector2(0, 3)]
	for spot in spots if left < 0.0 else spots.slice(0, ceili(left * 4.0)):
		# Overripe plants hang, withered ones lie on the ground.
		var lean := (1.25 if gone else 0.35) * (1.0 if int(spot.x + spot.y) % 2 else -1.0) if old and not bush else 0.0
		node.draw_set_transform(p + spot, lean + sway * (1.0 + spot.x * 0.02), Vector2.ONE)
		node.draw_texture_rect(tex, Rect2(-dims.x / 2, -dims.y, dims.x, dims.y), false, tint)
	node.draw_set_transform(Vector2.ZERO)
	if b.get("tended", false) and stage < 3:
		node.draw_circle(p + Vector2(18, 2), 2.0, Color(0.6, 0.8, 0.95, 0.6))
	if b.progress >= 1.0 and not gone: _ripe_mark(node, p + Vector2(0, -42), b)

## Round board over everything ripe: the picture of the crop, the rim shows
## how long it stays fresh (green), then overripe (orange).
func _ripe_mark(node: CanvasItem, at: Vector2, b: Dictionary) -> void:
	if game.photo != null: return
	var v = village()
	var old: bool = v.overripe(b)
	at.y += sin(visual_time * 3) * 2
	node.draw_circle(at, 12.0, Color("3b2516"))
	node.draw_circle(at, 10.5, Color("fff6df") if not old else Color("f3d3a0"))
	var key: String = b.crop if b.type == "Feld" else Model.DEFS[b.type].harvest.keys()[0]
	Icons.draw_icon(node, key, Rect2(at - Vector2(8, 8), Vector2(16, 16)))
	node.draw_arc(at, 12.0, -PI / 2, -PI / 2 + TAU * clampf(v.fresh_left(b) / v.ripe_window(b), 0.0, 1.0), 24, Color("e07a2a") if old else Color("8fc24a"), 2.6, true)

# ------------------------------------------------------------- overlay

func _paint_overlay(ci: CanvasItem) -> void:
	if game.photo == null: _paint_marks(ci)
	_paint_air(ci)

## Cursor, signs, outlines and ways: everything a photograph leaves out.
func _paint_marks(ci: CanvasItem) -> void:
	var v = village()
	var hover: Vector2i = game.hover
	if v.inside(hover) and game.mode in ["Bauen", "Bewegen"]:
		var kind: String = v.buildings[game.moving].type if v.buildings.has(game.moving) else game.selected
		var valid: bool = v.can_place(hover, kind, game.moving) and (game.mode == "Bewegen" or v.placement_issue(hover, kind) == "")
		var color := Color("b5e8a080") if valid else Color("e7867588")
		ci.draw_colored_polygon(diamond(hover, Model.DEFS[kind].size), color)
		if not valid and game.mode == "Bauen":
			# Say why, right at the cursor.
			var why: String = v.placement_issue(hover, kind)
			if why != "": _sign(ci, cell_pos(hover) + Vector2(0, 19), why, Color("8a2f25"))
		if kind != "Weg" and game.art.has(kind):
			var rect := sprite_rect(kind)
			rect.position += cell_pos(hover)
			var id: int = v.buildings[game.moving].id if v.buildings.has(game.moving) else v.next_id
			ci.draw_texture_rect(game.art[game.look(kind, id)], rect, false, Color(1, 1, 1, 0.55))
	# What a click would hit: its ground and a sign with its name.
	var target: Vector2i = game.hover_cell
	if v.buildings.has(target):
		var ground_cells := diamond(target, Model.DEFS[v.buildings[target].type].size)
		ci.draw_colored_polygon(ground_cells, Color(game.mark_color(), 0.22))
		ci.draw_polyline(ground_cells + PackedVector2Array([ground_cells[0]]), Color(game.mark_color(), 0.8), 1.5, true)
	# How long until the harvest, also at the selected bed.
	for c in [game.inspected, target] if target != game.inspected else [target]:
		if not v.buildings.has(c): continue
		var info: String = game.sign_text(c, c == target)
		if info != "": _sign(ci, diamond(c, Model.DEFS[v.buildings[c].type].size)[2] + Vector2(0, 2), info)
	# Empty beds say in short when somebody comes.
	for c in v.buildings:
		if c == target or c == game.inspected or not Residents.wants_seed(v, v.buildings[c]): continue
		var short: String = game.sowing_short(v.buildings[c])
		if short != "": _sign(ci, cell_pos(c) + Vector2(0, -22), short)
	_paint_way(ci)
	if game.hover_resident >= 0 and resident_nodes.has(game.hover_resident):
		var feet: Vector2 = resident_nodes[game.hover_resident].position
		ci.draw_set_transform(feet, 0, Vector2(1, 0.5))
		ci.draw_arc(Vector2.ZERO, 17.0, 0, TAU, 32, game.mark_color(), 2.5, true)
		ci.draw_set_transform(Vector2.ZERO)
		for r in v.residents + v.walkers:
			if r.id == game.hover_resident: _sign(ci, feet + Vector2(0, 12), "%s: %s" % [game.resident_name(r), game.doing_text(r)])
	if v.buildings.has(game.inspected):
		var poly := diamond(game.inspected, Model.DEFS[v.buildings[game.inspected].type].size)
		ci.draw_polyline(poly + PackedVector2Array([poly[0]]), Color("fff1b2"), 2, true)
		# Work radius of foresters and stone collectors.
		var b: Dictionary = v.buildings[game.inspected]
		if b.type in ["Forsthaus", "Steinbruch", "Angler"]:
			var center := grid_to_screen(Vector2(game.inspected) + Vector2(0.5, 0.5))
			ci.draw_set_transform(center, 0, Vector2(1, 0.5))
			ci.draw_arc(Vector2.ZERO, 8.0 * 50.9, 0, TAU, 64, Color(1, 0.95, 0.7, 0.45), 2.0, true)
			ci.draw_set_transform(Vector2.ZERO)

## Particles, weather, light of the day.
func _paint_air(ci: CanvasItem) -> void:
	var v = village()
	for p in particles:
		var a: float = 1.0 - p.t / p.life
		if p.has("text"):
			if game.photo != null: continue
			ci.draw_string(ThemeDB.fallback_font, p.pos + Vector2(-40, 0), p.text, HORIZONTAL_ALIGNMENT_CENTER, 80, 13, Color(1, 0.97, 0.82, a))
			continue
		var col: Color = p.col
		if p.get("dust", false):
			ci.draw_circle(p.pos, p.size * (1.0 + p.t * 2.5), Color(col.r, col.g, col.b, col.a * a))
		elif p.get("leaf", false):
			var wob := sin(p.t * 6.0) * 6.0
			ci.draw_colored_polygon(PackedVector2Array([p.pos + Vector2(wob, 0), p.pos + Vector2(wob + 3, 1.5), p.pos + Vector2(wob, 3), p.pos + Vector2(wob - 3, 1.5)]), Color(col.r, col.g, col.b, a))
		elif p.get("heart", false):
			var hp: Vector2 = p.pos
			ci.draw_circle(hp + Vector2(-1.4, 0), 1.8, Color(col.r, col.g, col.b, a))
			ci.draw_circle(hp + Vector2(1.4, 0), 1.8, Color(col.r, col.g, col.b, a))
			ci.draw_colored_polygon(PackedVector2Array([hp + Vector2(-3.1, 0.6), hp + Vector2(3.1, 0.6), hp + Vector2(0, 4.0)]), Color(col.r, col.g, col.b, a))
		elif p.get("ring", false):
			if p.t < 0.0: continue
			ci.draw_set_transform(p.pos, 0, Vector2(1, 0.45))
			ci.draw_arc(Vector2.ZERO, 3.0 + p.t * 16.0, 0, TAU, 20, Color(col.r, col.g, col.b, a * 0.8), 1.2, true)
			ci.draw_set_transform(Vector2.ZERO)
		elif p.get("flake", false):
			var drift: float = sin(p.t * 1.7 + p.size * 3.0) * 8.0
			ci.draw_circle(p.pos + Vector2(drift, 0), p.size, Color(1, 1, 1, 0.85 * minf(1.0, a * 3.0)))
		elif p.get("butterfly", false):
			var flap: float = absf(sin(p.t * 16.0)) * 3.0
			var bp: Vector2 = p.pos + Vector2(sin(p.t * 2.0) * 10.0, cos(p.t * 2.6) * 6.0)
			ci.draw_colored_polygon(PackedVector2Array([bp, bp + Vector2(-flap - 1, -2.5), bp + Vector2(-flap, 1.5)]), col)
			ci.draw_colored_polygon(PackedVector2Array([bp, bp + Vector2(flap + 1, -2.5), bp + Vector2(flap, 1.5)]), col)
		elif p.get("bee", false):
			var bp: Vector2 = p.pos + Vector2(sin(p.t * 14.0) * 4.0, cos(p.t * 11.0) * 3.0)
			ci.draw_circle(bp, p.size, col)
			ci.draw_circle(bp + Vector2(-1, -1.5), 1.0, Color(1, 1, 1, 0.6))
		else:
			ci.draw_rect(Rect2(p.pos - Vector2(p.size, p.size) * 0.5, Vector2(p.size, p.size * 0.7)), Color(col.r, col.g, col.b, col.a * minf(1.0, a * 1.5)))
	var hour: float = fmod(v.elapsed / 240 * 24 + 7, 24)
	# Morning mist drifts over the pond between five and nine o'clock.
	var mist := clampf(minf(hour - 5.0, 9.0 - hour) / 1.5, 0.0, 1.0)
	if mist > 0.0:
		for y in range(0, 11, 2):
			for x in range(24, Model.SIZE.x, 2):
				if not v.water(Vector2i(x, y)): continue
				var drift := Vector2(sin(visual_time * 0.11 + x * 0.9 + y) * 26.0, cos(visual_time * 0.07 + x + y * 1.3) * 7.0)
				ci.draw_set_transform(cell_pos(Vector2i(x, y)) + drift + Vector2(0, -10), 0, Vector2(1, 0.34))
				ci.draw_circle(Vector2.ZERO, 58.0, Color(1, 1, 1, 0.055 * mist))
		ci.draw_set_transform(Vector2.ZERO)
	# Pale morning light and a warm golden evening before dark.
	var dawn := clampf(minf(hour - 5.0, 8.5 - hour) / 1.5, 0.0, 1.0)
	var dusk := clampf(minf(hour - 16.5, 20.0 - hour) / 1.5, 0.0, 1.0)
	if dawn > 0.0: ci.draw_rect(Rect2(Vector2(-2400, -1200), Vector2(5400, 4600)), Color(1.0, 0.93, 0.86, 0.09 * dawn))
	if dusk > 0.0: ci.draw_rect(Rect2(Vector2(-2400, -1200), Vector2(5400, 4600)), Color(1.0, 0.62, 0.28, 0.13 * dusk))
	_paint_rain(ci, v)
	if night > 0.01:
		# Dusk and night: a deep blue veil; the lights layer glows on top.
		var veil := night * (0.22 if game.dark else 0.5)
		ci.draw_rect(Rect2(Vector2(-2600, -1400), Vector2(5800, 5000)), Color(0.03, 0.06, 0.2, veil))
		# Enchanted decorations glow in their own colour.
		for c in v.buildings:
			if Model.DEFS[v.buildings[c].type].has("glow"):
				var col: Color = Model.DEFS[v.buildings[c].type].glow
				var pulse := 0.8 + 0.2 * sin(visual_time * 1.3 + c.x * 1.7 + c.y)
				for radius in range(5, 34, 5): ci.draw_circle(cell_pos(c) + Vector2(0, -24), radius, Color(col.r, col.g, col.b, 0.05 * pulse * night))
	_paint_lost(ci)
	if night < 0.5:
		for i in range(4):
			var bird := Vector2(fmod(visual_time * 18 + i * 370, 1600) - 800, 200 + i * 180 + sin(visual_time + i) * 12)
			var flap := sin(visual_time * 6 + i) * 4
			ci.draw_polyline(PackedVector2Array([bird + Vector2(-7, -flap), bird, bird + Vector2(7, -flap)]), Color("52694088"), 1.7, true)

## Slanting streaks over the visible part of the map, a darker sky and, if the
## player allows it, a soft flash now and then.
func _paint_rain(ci: CanvasItem, v) -> void:
	var kind: String = Weather.now(v)
	if not kind in ["regen", "gewitter"]:
		flash = 0.0
		return
	var much: float = Weather.strength(v)
	var half: Vector2 = get_viewport_rect().size / game.camera.zoom * 0.5
	var view := Rect2(game.camera.position - half, half * 2.0)
	ci.draw_rect(view.grow(60.0), Color(0.12, 0.18, 0.28, (0.34 if kind == "gewitter" else 0.2) * much))
	var lines := PackedVector2Array()
	for i in range(int((230 if kind == "gewitter" else 150) * much)):
		var speed := 1.5 + fmod(i * 0.37, 0.6)
		var fall := fposmod(i * 0.6180339 + visual_time * speed, 1.0)
		var at := view.position + Vector2(fposmod(i * 0.7548776 + floorf(i * 0.6180339 + visual_time * speed) * 0.317, 1.0), fall) * view.size * 1.1
		lines.append(at)
		lines.append(at + Vector2(-5.0, 19.0))
	if not lines.is_empty(): ci.draw_multiline(lines, Color(0.85, 0.92, 1.0, 0.6), 1.5)
	flash = 0.0
	if kind == "gewitter" and game.flashes:
		# One soft glow every few seconds, never a flicker.
		var beat := fmod(visual_time, 7.0)
		if beat < 1.0: flash = minf(beat / 0.25, (1.0 - beat) / 0.75) * much
		if flash > 0.0: ci.draw_rect(view.grow(60.0), Color(0.93, 0.95, 1.0, 0.22 * flash))

func mushroom_at(world_pos: Vector2) -> Vector2i:
	for n in mushroom_nodes:
		if world_pos.distance_to(n.position + Vector2(0, -6)) < 22.0: return n.cell
	return Vector2i(-1, -1)

## The selected woodling: its way to the goal, a thin line to its workplace
## and a sign with name and activity.
func _paint_way(ci: CanvasItem) -> void:
	if not resident_nodes.has(selected_resident): return
	var r: Dictionary = resident_nodes[selected_resident].resident
	var feet: Vector2 = resident_nodes[selected_resident].position
	var place: Vector2i = village().anchor_of(r.job)
	if place.x >= 0:
		var door := grid_to_screen(Vector2(place) + Vector2(Model.DEFS[village().buildings[place].type].size - Vector2i.ONE) * 0.5)
		ci.draw_dashed_line(feet, door, Color(1, 0.95, 0.75, 0.55), 1.5, 8.0)
		ci.draw_circle(door, 4.0, Color(1, 0.95, 0.75, 0.8))
	if not r.path.is_empty():
		var way := PackedVector2Array([feet])
		for p in r.path: way.append(grid_to_screen(p))
		ci.draw_polyline(way, Color(0.23, 0.15, 0.09, 0.5), 5.0, true)
		ci.draw_polyline(way, Color("ffd35c"), 2.5, true)
		ci.draw_circle(way[-1], 5.0, Color("ffd35c"))
	if game.hover_resident != selected_resident: _sign(ci, feet + Vector2(0, 12), "%s: %s" % [game.resident_name(r), game.doing_text(r)])

## Something a woodling has lost glitters in the grass, also at night.
func _paint_lost(ci: CanvasItem) -> void:
	for f in village().favors:
		if f.kind != "suchen" or not f.taken: continue
		var at := cell_pos(Vector2i(f.cell[0], f.cell[1])) + Vector2(0, -6)
		ci.draw_circle(at, 17.0 + sin(visual_time * 2.2) * 3.0, Color(1, 0.9, 0.5, 0.28))
		for i in range(3):
			var shine := absf(sin(visual_time * 2.2 + i * 1.1))
			var p := at + Vector2([-12, 11, 1][i], [2, -1, -13][i])
			for d in [Vector2(0, 12), Vector2(12, 0)]:
				ci.draw_line(p - d * shine, p + d * shine, Color(1, 0.88, 0.4, 0.5 + 0.5 * shine), 3.0, true)
				ci.draw_line(p - d * shine * 0.8, p + d * shine * 0.8, Color(1, 1, 0.92, shine), 1.2, true)

func lost_at(world_pos: Vector2) -> Dictionary:
	for f in village().favors:
		if f.kind == "suchen" and f.taken and world_pos.distance_to(cell_pos(Vector2i(f.cell[0], f.cell[1])) + Vector2(0, -6)) < 26.0: return f
	return {}

## Small sign on the map, centred below `at`.
func _sign(ci: CanvasItem, at: Vector2, text: String, color := Look.INK) -> void:
	var wide: float = ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 20.0
	var corner := at - Vector2(wide * 0.5, 0)
	Look.sign_board(ci, Rect2(corner, Vector2(wide, 24)))
	ci.draw_string(ThemeDB.fallback_font, corner + Vector2(10, 17), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, color)

## Outline along the painted picture of the selected object (0) and of the
## one a click would hit (1). Drawn on top, so hidden parts show as well.
func _paint_outline(ci: CanvasItem, which: int) -> void:
	if game.photo != null: return
	var c: Vector2i = game.inspected if which == 0 else game.hover_cell
	if which == 1 and c == game.inspected and game.mode == "Info": return
	var b: Dictionary = village().buildings.get(c, {})
	var node: ObjectNode = building_nodes.get(b.get("id", -1))
	if node == null or node.pick_tex == null or node.rect.size.x <= 0: return
	var tex: Texture2D = node.pick_tex
	var region := Rect2(Vector2.ZERO, Vector2.ONE)
	if tex is AtlasTexture:
		region = Rect2(tex.region.position / tex.atlas.get_size(), tex.region.size / tex.atlas.get_size())
		tex = tex.atlas
	var line := 5.0 / clampf(game.camera.zoom.x, 0.7, 1.6)
	var per_pixel := region.size / node.rect.size
	ci.material.set_shader_parameter("region", Vector4(region.position.x, region.position.y, region.size.x, region.size.y))
	ci.material.set_shader_parameter("reach", per_pixel * line)
	var r := node.rect.grow(line)
	var uv := Rect2(region.position - per_pixel * line, region.size + per_pixel * line * 2.0)
	var color := Color("ffd35c") if which == 0 else game.mark_color() as Color
	ci.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([color]), PackedVector2Array([uv.position, Vector2(uv.end.x, uv.position.y), uv.end, Vector2(uv.position.x, uv.end.y)]), tex)

## Building under the mouse, judged by its painted picture (roof, walls,
## tree crown) rather than only the ground cell. Front-most wins.
func building_at(world_pos: Vector2) -> Vector2i:
	var all := buildings_at(world_pos)
	return all[0] if not all.is_empty() else Vector2i(-1, -1)

## All buildings whose picture lies under the point, front to back.
func buildings_at(world_pos: Vector2) -> Array:
	var hit: Array = []
	for node in building_nodes.values():
		if node.rect.size.x <= 0 or not node.rect.has_point(world_pos): continue
		if node.pick_tex != null and not _opaque(node.pick_tex, node.rect, world_pos): continue
		# A flat bed is hit on its own ground cell only (the boxes of neighbouring beds overlap).
		if node.data.type in Model.FIELD_TYPES and game.world_cell(world_pos) != node.cell: continue
		hit.append(node)
	hit.sort_custom(func(a, b): return a.position.y > b.position.y)
	return hit.map(func(node): return node.cell)

var _pick_images: Dictionary = {}

## Pixel-exact hit test against the painted picture (alpha > 0.3).
func _opaque(tex: Texture2D, rect: Rect2, world_pos: Vector2) -> bool:
	var uv := (world_pos - rect.position) / rect.size
	var region := Rect2(Vector2.ZERO, tex.get_size())
	var source: Texture2D = tex
	if tex is AtlasTexture:
		region = tex.region
		source = tex.atlas
	if not _pick_images.has(source):
		var img: Image = source.get_image()
		if img == null: return true
		if img.is_compressed(): img.decompress()
		_pick_images[source] = img
	var image: Image = _pick_images[source]
	var px := Vector2i(region.position + uv * region.size)
	if px.x < 0 or px.y < 0 or px.x >= image.get_width() or px.y >= image.get_height(): return false
	return image.get_pixelv(px).a > 0.3

## Resident under the mouse (feet within the figure's silhouette).
func resident_at(world_pos: Vector2) -> int:
	var best := -1
	var best_d := 26.0
	for view in resident_nodes.values():
		if not view.visible: continue
		var feet: Vector2 = view.position
		var center := feet + Vector2(0, -30)
		var d := Vector2((world_pos.x - center.x), (world_pos.y - center.y) * 0.6).length()
		if d < best_d:
			best_d = d
			best = view.resident.id
	return best
