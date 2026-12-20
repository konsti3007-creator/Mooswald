extends Node2D
## The painted land under the village: meadow, shore, lake and moor ponds.
## One quad with a shader draws the surfaces, small painted plants and stones
## stand on it. Everything is worked out again only when the shape of the water
## or the owned land changes.

const Model = preload("res://scripts/village.gd")
const Terrain = preload("res://scripts/sim/terrain.gd")
const SHEET: Texture2D = preload("res://assets/painted/gelaende/blatt.png")
const PART := 192.0  # one part of the sheet, standing on its lower edge
const COLUMNS := 6
const MARGIN := 12   # cells of forest floor around the land
# Parts of the sheet and their width on the map.
enum {REED, CATTAIL, STONES, BOULDER, LILY, PADS, LONGGRASS, FERN, WOOD, TUFT, DAISY, BUTTERCUP, CLOVER, BELLFLOWER, MUSHROOM, PEBBLES, HERB, POPPY}
const WIDTH := {REED: 34.0, CATTAIL: 32.0, STONES: 30.0, BOULDER: 30.0, LILY: 28.0, PADS: 26.0, LONGGRASS: 26.0, FERN: 28.0, WOOD: 34.0,
	TUFT: 20.0, DAISY: 22.0, BUTTERCUP: 22.0, CLOVER: 19.0, BELLFLOWER: 22.0, MUSHROOM: 14.0, PEBBLES: 15.0, HERB: 20.0, POPPY: 19.0}
const SHORE := [REED, CATTAIL, REED, STONES, LONGGRASS, CATTAIL, STONES, FERN, REED, WOOD, LONGGRASS, BOULDER]
const MEADOW := [TUFT, DAISY, HERB, TUFT, BUTTERCUP, PEBBLES, TUFT, CLOVER, HERB, BELLFLOWER, TUFT, MUSHROOM, POPPY]

const FOREST := Color("34502d")  # what lies beyond the land, also in winter
const SNOWY := Color("8b9aa8")

class Meadow extends Node2D:
	var items: Array = []  # [part, position, modulate]
	func _draw() -> void:
		for item in items: get_parent().part(self, item[0], item[1], item[2])

class Plant extends Node2D:
	var kind := 0
	var shade := Color.WHITE
	var view
	func _draw() -> void: view.part(self, kind, Vector2.ZERO, shade)

var surface := ShaderMaterial.new()
var flowers := Meadow.new()
var lilies: Array = []
var shore: Array = []
var key := 0
var revision := -1
var flow := 0.0

func _init() -> void:
	surface.shader = load("res://assets/shaders/terrain.gdshader")
	for pair in [["grass_tex", "rasen"], ["moss_tex", "moos"], ["autumn_tex", "herbst"], ["snow_tex", "schnee"], ["bank_tex", "ufer"], ["water_tex", "wasser"]]:
		surface.set_shader_parameter(pair[0], load("res://assets/painted/gelaende/%s.png" % pair[1]))
	surface.set_shader_parameter("margin", float(MARGIN))
	surface.set_shader_parameter("land", Vector2(Model.SIZE))
	material = surface
	add_child(flowers)

static func _screen(g: Vector2) -> Vector2:
	return Vector2((g.x - g.y) * 36.0, (g.x + g.y) * 18.0)

static func _ground(g: Vector2) -> Vector2:
	return _screen(g) - Vector2(0, Terrain.lift(g))

func _draw() -> void:
	var a := Vector2.ONE * (-MARGIN - 0.5)
	var b := Vector2(Model.SIZE) + Vector2.ONE * (MARGIN - 0.5)
	# The shader takes the flat place from UV, so the hills can be lifted.
	var flat := PackedVector2Array([_screen(a), _screen(Vector2(b.x, a.y)), _screen(b), _screen(Vector2(a.x, b.y))])
	draw_polygon(flat, PackedColorArray([Color.WHITE]), flat)
	if not Terrain.raised: return
	const STEP := 0.5
	var points := PackedVector2Array()
	var places := PackedVector2Array()
	var corners := PackedInt32Array()
	for y in range(39):
		for x in range(25):
			var g := Vector2(39.5 + x * STEP, 10.5 + y * STEP)
			points.append(_ground(g))
			places.append(_screen(g))
			if x < 24 and y < 38:
				var i := y * 25 + x
				corners.append_array([i, i + 1, i + 26, i, i + 26, i + 25])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), corners, points, PackedColorArray([Color.WHITE]), places)

func part(ci: CanvasItem, kind: int, at: Vector2, tint := Color.WHITE) -> void:
	var w: float = WIDTH[kind]
	ci.draw_texture_rect_region(SHEET, Rect2(at - Vector2(w * 0.5, w * 0.94), Vector2(w, w)), Rect2(kind % COLUMNS * PART, kind / COLUMNS * PART, PART, PART), tint)

## `ponds`: cells of the moor ponds, `light`: brightness of the hills per cell,
## `objects`: the y-sorted layer the shore plants stand in.
func sync(v, ponds: Dictionary, light: Callable, objects: Node2D, foliage: Material) -> void:
	if revision == v.revision: return
	revision = v.revision
	flowers.material = foliage
	var now := hash([v.expansion, v.lake, ponds.keys()])
	if now != key:
		key = now
		queue_redraw()
		_map(v, ponds, light)
		_plant_shore(v, ponds, objects, foliage)
	_plant_meadow(v, ponds)

func update(delta: float, season: Array, objects_time: float) -> void:
	flow += delta * (1.0 - season[3])
	for pair in [["spring", season[0]], ["autumn", season[2]], ["winter", season[3]], ["flow", flow]]: surface.set_shader_parameter(pair[0], pair[1])
	flowers.modulate.a = (1.0 - season[3]) * (1.0 - season[2] * 0.4)
	# The land fades into the window background: both take the same colour.
	var beyond := FOREST.lerp(SNOWY, season[3])
	surface.set_shader_parameter("beyond_color", beyond)
	RenderingServer.set_default_clear_color(beyond)
	for node in shore:
		if node.kind in [REED, CATTAIL, LONGGRASS]: node.rotation = sin(objects_time * 1.1 + node.position.x * 0.05) * 0.035
	for node in lilies:
		node.modulate.a = 1.0 - season[3]
		node.position.y = node.get_meta("y") + sin(objects_time * 0.9 + node.position.x * 0.07) * 0.9

## Cells to the shore for the whole picture, by two sweeps over the grid.
static func distances(wet: Dictionary, size: Vector2i) -> PackedFloat32Array:
	var far := PackedFloat32Array()  # distance to the nearest cell of the other kind
	far.resize(size.x * size.y)
	far.fill(8.0)
	for pass_no in range(2):
		for i in range(far.size()):
			var at := i if pass_no == 0 else far.size() - 1 - i
			var c := Vector2i(at % size.x, at / size.x)
			var mine := wet.has(c)
			var best := far[at]
			for step in ([Vector2i(-1, 0), Vector2i(0, -1), Vector2i(-1, -1), Vector2i(1, -1)] if pass_no == 0 else [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(-1, 1)]):
				var n: Vector2i = c + step
				if n.x < 0 or n.y < 0 or n.x >= size.x or n.y >= size.y: continue
				var way := 1.0 if step.x == 0 or step.y == 0 else 1.4
				best = minf(best, way if wet.has(n) != mine else far[n.y * size.x + n.x] + way)
			far[at] = best
	for i in range(far.size()):
		far[i] -= 0.5
		if wet.has(Vector2i(i % size.x, i / size.x)): far[i] = -far[i]
	return far

func _map(v, ponds: Dictionary, light: Callable) -> void:
	var size: Vector2i = Model.SIZE + Vector2i.ONE * MARGIN * 2
	var wet := {}
	for y in range(size.y):
		for x in range(size.x):
			var c := Vector2i(x, y) - Vector2i.ONE * MARGIN
			if v.water(c) or ponds.has(c): wet[Vector2i(x, y)] = true
	var far := distances(wet, size)
	var picture := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBAH)
	for y in range(size.y):
		for x in range(size.x):
			var c := Vector2i(x, y) - Vector2i.ONE * MARGIN
			picture.set_pixel(x, y, Color(far[y * size.x + x], 0.0 if v.unlocked(c) else 1.0, light.call(c)))
	surface.set_shader_parameter("mask", ImageTexture.create_from_image(picture))
	surface.set_shader_parameter("mask_size", Vector2(size))

static func _dice(c: Vector2i, salt: int) -> int:
	return absi(hash(Vector3i(c.x, c.y, salt)))

func _plant(kind: int, at: Vector2, shade: Color, parent: Node2D, foliage: Material) -> Plant:
	var node := Plant.new()
	node.view = self
	node.kind = kind
	node.shade = shade
	node.position = at
	node.material = foliage
	parent.add_child(node)
	return node

func _plant_shore(v, ponds: Dictionary, objects: Node2D, foliage: Material) -> void:
	for node in shore + lilies: node.queue_free()
	shore.clear()
	lilies.clear()
	for y in range(Model.SIZE.y):
		for x in range(Model.SIZE.x):
			var c := Vector2i(x, y)
			var pond := ponds.has(c)
			if not pond and not v.water(c): continue
			var shade := Color.WHITE if v.unlocked(c) else Color(0.76, 0.76, 0.76)
			var banks: Array = []
			for d in Model.DIRS:
				var n: Vector2i = c + d
				if v.inside(n) and not v.water(n) and not ponds.has(n): banks.append(d)
			for d in banks:
				var dice := _dice(c, d.x * 3 + d.y)
				if dice % 10 >= (3 if pond else 7): continue
				var kind: int = SHORE[dice / 10 % SHORE.size()]
				# Reeds stand in the water, everything else on the bank.
				var out := 0.34 if kind in [REED, CATTAIL] else 0.52
				var along := Vector2(d.y, d.x) * (dice / 200 % 7 - 3) * 0.08
				shore.append(_plant(kind, _screen(Vector2(c) + Vector2(d) * out + along) + Vector2(0, 3), shade, objects, foliage))
			if _dice(c, 5) % (3 if pond else 6) == 0 and (banks.size() < 2 or pond):
				var lily := _plant(LILY if _dice(c, 6) % 2 else PADS, _screen(Vector2(c)) + Vector2(_dice(c, 7) % 13 - 6, 8), shade, self, null)
				lily.set_meta("y", lily.position.y)
				lilies.append(lily)

func _plant_meadow(v, ponds: Dictionary) -> void:
	flowers.items.clear()
	for y in range(-2, Model.SIZE.y + 2):
		for x in range(-2, Model.SIZE.x + 2):
			var c := Vector2i(x, y)
			if v.water(c) or ponds.has(c) or v.occupied.has(c): continue
			var shade := Color.WHITE if v.unlocked(c) else Color(0.76, 0.76, 0.76)
			# Flowers grow in patches, with grass and herbs between them.
			var patch: int = MEADOW[_dice(c / 4, 1) % MEADOW.size()]
			for i in range(_dice(c, 2) % 8 - 4):
				var dice := _dice(c, 10 + i)
				var kind: int = patch if dice % 3 else MEADOW[dice / 3 % MEADOW.size()]
				var at := Vector2(c) + Vector2(dice / 50 % 9 - 4, dice / 500 % 9 - 4) * 0.09
				flowers.items.append([kind, _ground(at) + Vector2(0, 3), shade])
	flowers.items.sort_custom(func(a, b): return a[1].y < b[1].y)
	flowers.queue_redraw()
