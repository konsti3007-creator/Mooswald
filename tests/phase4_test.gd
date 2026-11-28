extends SceneTree
## Phase 4: pits and mine, charcoal, smelter, smithy, pottery, glass, cloth,
## jewellery, tools as a need, save migration from schema 6.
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
	digging()
	chain()
	workshops()
	tools()
	migration()
	print("MOOSWINKEL PHASE4: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

func run(v, seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		v.tick(0.1)
		t += 0.1

func village(level: int) -> Variant:
	var v = Model.new()
	v.xp = Model.xp_for_level(level)
	v.resources.nahrung = 100
	return v

func digging() -> void:
	var v = village(11)
	v.resources.muenzen = 1000
	v.resources.bretter = 100
	verify(v.placement_issue(Vector2i(4,20), "Lehmgrube") == "Braucht Wasser in der Nähe.", "Clay pit needs water nearby")
	verify(v.placement_issue(Vector2i(4,20), "Sandgrube") == "Braucht Wasser in der Nähe.", "Sand pit needs water nearby")
	verify(v.placement_issue(Vector2i(4,20), "Bergwerk") == "", "Mine can stand anywhere")
	verify(v.place(Vector2i(20,12), "Lehmgrube"), "Clay pit is built near the pond")
	v.insert(Vector2i(4,4), "Haus")
	v.insert(Vector2i(9,4), "Bergwerk")
	run(v, 40.0)
	var w = Model.new()
	verify(w.restore(JSON.parse_string(JSON.stringify(v.serialize()))), "Save while digging loads")
	run(v, 120.0)
	run(w, 120.0)
	verify(v.resources.erz >= 3 and v.resources.lehm >= 3, "Diggers bring ore and clay")
	verify(v.resources.erz % 3 == 0 and v.resources.stein == Model.INITIAL.stein, "Loads are whole and are not stone")
	verify(v.resources.erz == w.resources.erz and v.resources.lehm == w.resources.lehm, "Loaded digging trip pays the same")
	verify(int(v.produced.get("erz", 0)) == v.resources.erz, "Ore counts as production")
	run(v, 600.0)
	run(w, 600.0)
	var trips: int = v.resources.erz / 3
	verify(v.resources.gold >= 1 and v.resources.edelstein >= 1, "The mine sometimes yields gold and gems")
	verify(v.resources.gold < trips and v.resources.edelstein < v.resources.gold + 1, "Finds are rare, gems rarer than gold")
	verify(v.resources.gold == w.resources.gold and v.resources.edelstein == w.resources.edelstein, "Finds are the same after loading")
	verify(v.resources.lehm > 0 and int(v.produced.get("gold", 0)) == v.resources.gold, "Only the mine finds gold; finds count as production")
	v.resources.erz = v.capacity("erz")
	var before: int = v.resources.erz
	run(v, 60.0)
	verify(v.resources.erz == before, "Full store stops the mine")

func chain() -> void:
	# Ore -> ingots -> tools, with charcoal from wood: the whole chain runs
	# from raw wood and an empty store.
	var v = village(11)
	v.resources.holz = 120
	for i in range(3): v.insert(Vector2i(2 + i * 3, 2), "Haus")
	v.insert(Vector2i(2,6), "Bergwerk")
	v.insert(Vector2i(5,6), "Koehlerei")
	v.insert(Vector2i(8,6), "Schmelze")
	v.insert(Vector2i(11,6), "Schmiede")
	run(v, 900.0)
	verify(int(v.produced.get("holzkohle", 0)) >= 3, "Charcoal burner makes charcoal")
	verify(int(v.produced.get("barren", 0)) >= 2, "Smelter makes ingots from ore and charcoal")
	verify(int(v.produced.get("werkzeug", 0)) >= 2, "Smithy makes tools from ingots")
	verify(v.resources.holz < 120, "Charcoal uses wood")
	for k in v.resources: verify(v.resources[k] >= 0, "No negative stock: " + k)
	verify("Bergwerk" in Residents._producers(v, "erz") and "Schmelze" in Residents._producers(v, "barren"), "Carriers fetch goods where they are made")

func workshops() -> void:
	var v = village(16)
	for i in range(2): v.insert(Vector2i(2 + i * 3, 2), "Haus")
	v.insert(Vector2i(2,6), "Toepferei")
	v.insert(Vector2i(5,6), "Glashuette")
	v.insert(Vector2i(8,6), "Weberei")
	v.insert(Vector2i(11,6), "Goldschmiede")
	v.resources.lehm = 12; v.resources.holzkohle = 20; v.resources.sand = 12
	v.resources.wolle = 8; v.resources.flachs = 8; v.resources.gold = 4; v.resources.edelstein = 2
	run(v, 300.0)
	verify(v.resources.ziegel >= 3, "Pottery fires bricks")
	verify(int(v.produced.get("glas", 0)) >= 2, "Glassworks makes glass")
	verify(v.resources.stoff >= 2, "Weaving mill makes cloth from wool and flax")
	verify(v.resources.schmuck >= 1, "Goldsmith makes jewellery from gold and gems")
	verify(v.sell_good("schmuck", 1) == int(Model.PRICES.schmuck * v.sale_factor()), "Jewellery sells at its price")
	for kind in ["Koehlerei","Lehmgrube","Toepferei","Bergwerk","Schmelze","Schmiede","Sandgrube","Glashuette","Weberei","Goldschmiede"]:
		var d: Dictionary = Model.DEFS[kind]
		verify(Model.DEFS.has(d.art) and d.has("sign"), "Placeholder picture and sign: " + kind)
		for k in d.cost.keys() + d.get("input", {}).keys() + d.get("output", {}).keys():
			verify(Model.NAMES.has(k) and Model.INITIAL.has(k), "Known good %s in %s" % [k, kind])
	for k in Model.INITIAL:
		var grouped := false
		for group in Model.RESOURCE_GROUPS:
			if k in group[1]: grouped = true
		verify(grouped, "Good is shown in the store view: " + k)

func tools() -> void:
	var plain = village(5)
	var equipped = village(5)
	for v in [plain, equipped]:
		v.insert(Vector2i(4,4), "Haus")
		v.insert(Vector2i(9,4), "Imkerei")
	equipped.resources.werkzeug = 20
	run(plain, 300.0)
	run(equipped, 300.0)
	verify(equipped.resources.honig > plain.resources.honig, "Tools make workshops faster")
	verify(equipped.resources.werkzeug < 20 and equipped.resources.werkzeug >= 12, "Tools wear out slowly, one per minute")
	var idle = village(5)
	idle.resources.werkzeug = 5
	run(idle, 200.0)
	verify(idle.resources.werkzeug == 5, "No wear while nothing is produced")

func migration() -> void:
	var old = Model.new()
	old.seed()
	var data: Dictionary = JSON.parse_string(JSON.stringify(old.serialize()))
	data.version = 6
	for k in ["holzkohle","lehm","sand","erz","ziegel","barren","glas","werkzeug","stoff","schmuck","gold","edelstein"]: data.resources.erase(k)
	var n = Model.new()
	verify(n.restore(data), "Version 6 save loads")
	verify(n.resources.erz == 0 and n.resources.werkzeug == 0, "New goods start at zero")
	verify(int(n.serialize().version) == Model.SCHEMA, "Saved again in the current schema")
	data.version = 7
	verify(Model.new().restore(data), "Version 7 save (0.9) loads without gold and gems")
	var fresh: Dictionary = JSON.parse_string(JSON.stringify(n.serialize()))
	fresh.resources.erase("erz")
	verify(not Model.new().restore(fresh), "Current save without a good is rejected")
