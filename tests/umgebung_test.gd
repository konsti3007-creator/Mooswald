extends SceneTree
## Buildings know what lies around them (water, forest, road, neighbours,
## rocks) and the enchanted decorations and seasonal pictures exist.
const Terrain = preload("res://scripts/sim/terrain.gd")
const Model = preload("res://scripts/village.gd")
const Content = preload("res://scripts/data/content.gd")
var checks := 0
var failures := 0

func verify(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

## Effort of ponds and slopes on the way that is really walked.
func _effort(nav, v, from: Vector2i, to: Vector2i) -> float:
	var sum := 0.0
	var at := from
	for p in nav.waypoints(v, from, to):
		sum += nav._effort(v, at, Vector2i(p))
		at = Vector2i(p)
	return sum

func _initialize() -> void:
	var m = Model.new()
	m.insert(Vector2i(10, 15), "Haus")
	var s: Dictionary = m.surroundings(Vector2i(10, 15))
	verify(not s.water and not s.forest and not s.road and not s.neighbour and not s.rock, "A house on an empty meadow has no special surroundings")
	m.insert(Vector2i(12, 15), "Haus")
	verify(m.surroundings(Vector2i(10, 15)).neighbour and m.surroundings(Vector2i(12, 15)).neighbour, "Touching houses are neighbours")
	m.insert(Vector2i(10, 17), "Weg")
	verify(m.surroundings(Vector2i(10, 15)).road and not m.surroundings(Vector2i(12, 15)).neighbour == false, "A touching road is noticed")
	m.insert(Vector2i(8, 13), "Wildbaum")
	verify(not m.surroundings(Vector2i(10, 15)).forest, "One tree is not a forest")
	m.insert(Vector2i(8, 14), "Wildbaum")
	verify(m.surroundings(Vector2i(10, 15)).forest, "Two trees nearby are a forest")
	m.insert(Vector2i(9, 18), "Felsen")
	verify(m.surroundings(Vector2i(10, 15)).rock, "A boulder nearby is noticed")
	m.insert(Vector2i(21, 9), "Haus")
	verify(m.surroundings(Vector2i(21, 9)).water and not m.surroundings(Vector2i(10, 15)).water, "Only houses at the pond are at the water")
	m.insert(Vector2i(30, 20), "Haus")
	m.insert(Vector2i(33, 20), "Weg")
	verify(not m.surroundings(Vector2i(30, 20)).road, "A road two cells away does not touch")
	verify(m.surroundings(Vector2i(0, 0)).size() == 5, "Empty cell gives the neutral answer")
	# Pictures and tables fit together.
	for tag in Content.SURROUND_PROPS:
		verify(s.has(tag), "Prop table uses a known surrounding: %s" % tag)
		for file in Content.SURROUND_PROPS[tag]: verify(file in Content.NATURE_FILES, "Prop picture is loaded: %s" % file)
	for file in Content.NATURE_FILES: verify(FileAccess.file_exists("res://assets/painted/natur/%s.png" % file), "Nature picture exists: %s" % file)
	var View = load("res://scripts/view/world_view.gd")
	for sort in ["apfel"] + Content.ORCHARD_SORTS:
		for part in ["reif", "unreif", "fruechte"]: verify(FileAccess.file_exists("res://assets/painted/baum/%s_%s.png" % [sort, part]), "Fruit picture exists: %s %s" % [sort, part])
	for sort in Content.TREE_SORTS + Content.ORCHARD_SORTS:
		for season in Content.TREE_SEASONS: verify(FileAccess.file_exists("res://assets/painted/baum/%s_%s.png" % [sort, season]), "Tree picture exists: %s %s" % [sort, season])
	var grown := {}
	for x in range(-3, 40):
		for y in range(-3, 30):
			var sort: int = Model.tree_sort(Vector2i(x, y))
			grown[sort] = grown.get(sort, 0) + 1
	for i in range(Content.TREE_SORTS.size()): verify(grown.get(i, 0) > 100, "Tree sort %s grows in the forest (%d)" % [Content.TREE_SORTS[i], grown.get(i, 0)])
	verify(grown.keys().max() < Content.TREE_SORTS.size() and grown.keys().min() >= 0, "Only known tree sorts")
	for kind in Model.DEFS:
		if Model.DEFS[kind].has("file"):
			verify(Model.DEFS[kind].file in Content.NATURE_FILES and kind in Model.DECORATIONS, "Decoration %s has a loaded picture and no upgrade" % kind)
	var d = Model.new()
	d.xp = Model.xp_for_level(6)
	d.resources.muenzen = 500
	d.resources.stein = 50
	verify(d.place(Vector2i(5, 12), "Leuchtpilze") and d.place(Vector2i(6, 12), "Kristall") and d.place(Vector2i(7, 12), "Laternenpilz"), "Enchanted decorations can be placed")
	var copy = Model.new()
	verify(copy.restore(JSON.parse_string(JSON.stringify(d.serialize()))) and copy.count("Kristall") == 1, "Decorations are saved and loaded")
	# Buildings fade into their night picture at dusk and back at dawn.
	verify(View.night_weight(12.0) == 0.0 and View.night_weight(17.0) == 0.0 and View.night_weight(7.0) == 0.0, "Daytime shows the day picture")
	verify(View.night_weight(21.0) == 1.0 and View.night_weight(0.0) == 1.0 and View.night_weight(4.5) == 1.0, "Night shows the night picture")
	verify(View.night_weight(19.2) > 0.0 and View.night_weight(19.2) < 1.0 and View.night_weight(5.8) > 0.0 and View.night_weight(5.8) < 1.0, "Dusk and dawn blend softly")
	for kind in Model.DEFS:
		if ResourceLoader.exists("res://assets/painted/haus/nacht/%s.png" % kind):
			verify(ResourceLoader.exists("res://assets/painted/haus/%s.png" % kind), "Night picture of %s has its day picture" % kind)
	# Every animal has its sheet of step and grazing pictures and uses all of it.
	var Animal = load("res://scripts/view/animals_view.gd").AnimalNode
	for species in Animal.HEIGHT:
		var tex: Texture2D = load("res://assets/painted/tiere/%s.png" % species)
		verify(tex != null and tex.get_width() % Animal.COLS == 0 and tex.get_height() % 2 == 0, "Sheet of %s has whole cells" % species)
		var back: Texture2D = load("res://assets/painted/tiere/%s_hinten.png" % species)
		verify(back != null and back.get_width() % Animal.COLS == 0 and back.get_height() % 2 == 0, "%s has a sheet from behind" % species)
		var animal = Animal.new()
		animal.a = {"species": species, "anim": "walk", "t": 0.0, "dist": 0.0, "facing": 0.0}
		var steps := {}
		for i in range(400):
			steps[animal.cell()] = true
			animal.a.dist += 0.1
		verify(steps.size() == Animal.COLS, "%s shows every step while walking" % species)
		animal.a.anim = "graze"
		animal.a.t = 2.0
		animal.refresh()
		verify(animal.cell().y == 1 and animal.cell().x >= 4, "%s lowers its head to graze" % species)
		animal.a.facing = PI
		var off: bool = animal.away()
		animal.a.facing = 0.4
		verify(off and not animal.away(), "%s shows its back only when it walks away" % species)
		animal.free()
	# Ponds of the moor are only a drawing on free cells of the bought area.
	var moor = Model.new()
	verify(Terrain.ponds(moor).is_empty(), "No ponds before the moor meadows are bought")
	moor.expansion = 4
	moor.add_area_nature(4)
	var before := JSON.stringify(moor.serialize())
	var ponds: Dictionary = Terrain.ponds(moor)
	verify(ponds.size() > 20 and ponds.keys().all(func(c): return c.y >= 30 and moor.unlocked(c) and not moor.occupied.has(c)), "Ponds lie on free cells of the moor")
	verify(JSON.stringify(moor.serialize()) == before, "Ponds do not change the village")
	var pond: Vector2i = ponds.keys()[0]
	verify(moor.can_place(pond, "Weg"), "A pond cell can be built on")
	moor.insert(pond, "Weg")
	verify(not Terrain.ponds(moor).has(pond) and Terrain.ponds(moor).size() == ponds.size() - 1, "A pond gives way where something is built")
	# Distance map of the shore: negative in the water, the shore half a cell from each centre.
	var lake := {Vector2i(3, 2): true, Vector2i(4, 2): true, Vector2i(3, 3): true, Vector2i(4, 3): true, Vector2i(5, 3): true}
	var far: PackedFloat32Array = load("res://scripts/view/terrain_view.gd").distances(lake, Vector2i(9, 7))
	for i in range(far.size()): verify((far[i] < 0.0) == lake.has(Vector2i(i % 9, i / 9)), "Only water lies beyond the shore")
	verify(is_equal_approx(far[2 * 9 + 2], 0.5) and is_equal_approx(far[2 * 9 + 3], -0.5) and is_equal_approx(far[2 * 9], 2.5), "Distances to the shore are counted in cells")
	# Residents walk around ponds and prefer gentle slopes, but nobody is cut off.
	const Nav = preload("res://scripts/sim/navigation.gd")
	var wet := 0.0
	var dry_pairs := 0
	for y in range(31, 39, 2):
		var from := Vector2i(1, y)
		var to := Vector2i(50, 70 - y)
		if Terrain.pond(moor, from) or Terrain.pond(moor, to) or not Nav.reachable(moor, from, to): continue
		dry_pairs += 1
		wet += _effort(Nav, moor, from, to) / Terrain.POND_ROUGH
	verify(dry_pairs > 0 and wet < 0.1 * dry_pairs, "Paths lead around the ponds (%.2f cells of water in %d paths)" % [wet, dry_pairs])
	var basin: Vector2i = Terrain.ponds(moor).keys()[5]
	verify(not Nav.waypoints(moor, basin, Vector2i(1, 35)).is_empty(), "Who stands in a pond still gets out")
	var bare = Model.new()
	bare.expansion = 3
	var direct := 0.0
	var walked := 0.0
	for y in range(12, 28, 3):
		if not Nav.reachable(bare, Vector2i(40, y), Vector2i(51, y)): continue
		direct += Nav._effort(bare, Vector2i(40, y), Vector2i(51, y))
		walked += _effort(Nav, bare, Vector2i(40, y), Vector2i(51, y))
	verify(direct > 0.0 and walked < direct * 0.7, "Paths avoid steep slopes (%.1f instead of %.1f)" % [walked, direct])
	# The hills run out before the borders of their area.
	verify(Terrain.hill_height(Vector2(39.5, 20)) == 0.0 and Terrain.hill_height(Vector2(45, 29.5)) == 0.0 and Terrain.hill_height(Vector2(45, 10.5)) == 0.0 and Terrain.hill_height(Vector2(51.5, 20)) == 0.0, "Hills end at the borders of the hill country")
	print("MOOSWINKEL UMGEBUNG: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
