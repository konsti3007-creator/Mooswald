extends SceneTree
## Phase 4: mining, charcoal, smelting, tools, clay, glass, cloth.
const Model = preload("res://scripts/village.gd")
const Residents = preload("res://scripts/sim/residents.gd")
var checks := 0
var failures := 0

func verify(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func _initialize() -> void:
	data()
	chain()
	diggers()
	tools()
	saves()
	print("MOOSWINKEL PHASE4: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

func run(v, seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		v.tick(0.1)
		t += 0.1
		v.events.clear()

func rich(level := 14):
	var m = Model.new()
	m.xp = Model.xp_for_level(level)
	for k in ["holz", "stein", "bretter", "ziegel", "glas"]: m.resources[k] = 400
	m.resources.muenzen = 5000
	m.resources.nahrung = 100
	return m

func data() -> void:
	for kind in Model.DEFS:
		var d: Dictionary = Model.DEFS[kind]
		for table in [d.get("cost", {}), d.get("input", {}), d.get("output", {})]:
			for k in table: verify(Model.INITIAL.has(k), "%s uses known good %s" % [kind, k])
		if d.has("gather"): verify(Model.INITIAL.has(d.gather), "%s gathers a known good" % kind)
	for k in Model.INITIAL:
		verify(Model.NAMES.has(k), "Good %s has a name" % k)
		verify(k in ["nahrung", "muenzen", "wissen"] or Model.PRICES.has(k), "Good %s has a price" % k)
	var grouped := {}
	for group in Model.RESOURCE_GROUPS:
		for k in group[1]: grouped[k] = true
	for k in Model.INITIAL: verify(grouped.has(k), "Good %s is shown in the store view" % k)

## The whole chain ore -> tool, carried and worked by woodlings.
func chain() -> void:
	var m = rich()
	for i in range(4): verify(m.place(Vector2i(4 + i * 2, 4), "Haus"), "House %d" % i)
	for x in range(3, 22): m.place(Vector2i(x, 6), "Weg")
	verify(m.place(Vector2i(4, 7), "Bergwerk"), "Mine built")
	verify(m.place(Vector2i(7, 7), "Koehlerei"), "Charcoal kiln built")
	verify(m.place(Vector2i(10, 7), "Schmelze"), "Smelter built")
	verify(m.place(Vector2i(13, 7), "Schmiede"), "Smithy built")
	run(m, 400.0)
	verify(int(m.produced.get("erz", 0)) > 0, "Miners deliver ore")
	verify(int(m.produced.get("kohle", 0)) > 0, "Kiln makes charcoal")
	verify(int(m.produced.get("barren", 0)) > 0, "Smelter makes ingots")
	verify(int(m.produced.get("werkzeug", 0)) > 0, "Smithy makes tools")
	for k in m.resources: verify(int(m.resources[k]) >= 0, "No negative stock of %s" % k)

func diggers() -> void:
	var m = rich()
	m.place(Vector2i(20, 12), "Haus")
	verify(not m.place(Vector2i(4, 20), "Lehmgrube"), "Clay pit needs water nearby")
	verify(m.place(Vector2i(21, 8), "Lehmgrube"), "Clay pit at the pond")
	run(m, 60.0)
	verify(int(m.resources.lehm) >= Residents.LOAD_DIG, "Digger brings clay")
	# A full store stops the digger.
	var lehm: int = m.capacity("lehm")
	m.resources.lehm = lehm
	run(m, 40.0)
	verify(m.resources.lehm == lehm, "No digging into a full store")

func tools() -> void:
	var times := []
	for with_tools in [false, true]:
		var m = rich()
		m.place(Vector2i(4, 4), "Haus")
		m.place(Vector2i(4, 7), "Koehlerei")
		m.resources.werkzeug = 50 if with_tools else 0
		var t := 0.0
		while int(m.produced.get("kohle", 0)) == 0 and t < 300.0:
			m.tick(0.1)
			m.events.clear()
			t += 0.1
		times.append(t)
	verify(times[1] < times[0], "Tools speed up workshops (%.1f s < %.1f s)" % [times[1], times[0]])
	var w = rich()
	w.place(Vector2i(4, 4), "Haus")
	w.resources.werkzeug = 3
	run(w, 61.0)
	verify(w.resources.werkzeug == 2, "Tools wear out slowly")
	run(w, 200.0)
	verify(w.resources.werkzeug == 0, "Tools never go negative")

func saves() -> void:
	var m = rich()
	m.place(Vector2i(4, 4), "Haus")
	m.place(Vector2i(4, 7), "Bergwerk")
	run(m, 8.0)
	var copy = Model.new()
	verify(copy.restore(JSON.parse_string(JSON.stringify(m.serialize()))), "Save with mine loads")
	verify(copy.count("Bergwerk") == 1 and copy.residents.size() == 2, "Mine and residents restored")
	run(copy, 60.0)
	verify(int(copy.resources.erz) > 0, "Mining continues after loading")
	# A save from before phase 4 (schema 6, without the new goods) is taken over.
	var old: Dictionary = JSON.parse_string(JSON.stringify(m.serialize()))
	old.version = 6
	for k in ["kohle", "erz", "lehm", "sand", "barren", "werkzeug", "ziegel", "glas", "stoff", "schmuck"]: old.resources.erase(k)
	old.buildings = old.buildings.filter(func(row): return row.type != "Bergwerk")
	old.residents = []
	var migrated = Model.new()
	verify(migrated.restore(old), "Schema 6 save loads")
	verify(migrated.resources.erz == 0, "New goods start at zero")
