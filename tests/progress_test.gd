extends SceneTree
## Research, village events, chronicle awards, mini-games, new crops and
## fish, donkeys, the miner and the crystal lantern (0.11).
const Model = preload("res://scripts/village.gd")
const Progress = preload("res://scripts/sim/progress.gd")
const Content = preload("res://scripts/data/content.gd")
const Minigame = preload("res://scripts/ui/minigame.gd")
var checks := 0
var failures := 0

func verify(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func _initialize() -> void:
	tables()
	research()
	effects()
	schools()
	events()
	awards()
	minigame_rewards()
	minigame_play()
	content()
	persistence()
	print("MOOSWINKEL PROGRESS: %d checks, %d failures" % [checks, failures])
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
	v.event_wait = 100000.0  # no random event unless a test asks for one
	return v

func tables() -> void:
	for id in Content.RESEARCH:
		var d: Dictionary = Content.RESEARCH[id]
		verify(d.at in Progress.SCHOOLS and Content.MASTER.has(d.branch), "Research has a school and a branch: " + id)
		for need in d.get("needs", []): verify(Content.RESEARCH.has(need), "Prerequisite exists: " + need)
	for kind in Model.DEFS:
		var d: Dictionary = Model.DEFS[kind]
		verify(not d.has("research") or Content.RESEARCH.has(d.research), "Research lock exists: " + kind)
		verify(not d.has("art") or Model.DEFS.has(d.art), "Placeholder picture exists: " + kind)
		for k in d.cost.keys() + d.get("input", {}).keys() + d.get("output", {}).keys(): verify(Model.INITIAL.has(k), "Known good %s in %s" % [k, kind])
	for k in Model.INITIAL:
		var grouped := false
		for group in Model.RESOURCE_GROUPS:
			if k in group[1]: grouped = true
		verify(grouped and Model.NAMES.has(k), "Good is shown in the store view: " + k)
	for a in Content.AWARDS:
		for k in a.get("goods", []) + ([a.key] if a.has("key") else []): verify(Model.INITIAL.has(k), "Award good exists: " + k)
	for kind in Content.MINIGAMES:
		var m: Dictionary = Content.MINIGAMES[kind]
		verify(Model.DEFS.has(m.building) and Model.INITIAL.has(m.good) and Minigame.TITLES.has(kind), "Mini-game is complete: " + kind)

func research() -> void:
	var v = village(12)
	verify(Progress.research_issue(v, "bewaesserung") == "Braucht: Waldschule.", "Research needs a school")
	v.insert(Vector2i(4,4), "Schule")
	verify(Progress.research_issue(v, "bewaesserung") == "Es fehlen 20 Wissen.", "Research names the missing knowledge")
	v.resources.wissen = 1000
	verify(Progress.research_issue(v, "fruchtwechsel").begins_with("Erst erforschen"), "Prerequisite is required")
	verify(Progress.research_issue(v, "futter") == "Braucht: Bibliothek.", "Higher research needs the library")
	verify(Progress.research(v, "bewaesserung") and v.resources.wissen == 980, "Research costs knowledge")
	verify(not Progress.research(v, "bewaesserung") and v.resources.wissen == 980, "Research cannot be bought twice")
	verify(is_equal_approx(Progress.bonus(v, "growth"), 0.15), "Research gives its bonus")
	verify(Progress.research(v, "fruchtwechsel"), "Prerequisite fulfilled")
	verify(Progress.master_issue(v, "Handwerk") == "Braucht: Akademie.", "Master research needs the academy")
	v.insert(Vector2i(8,4), "Akademie")
	verify(Progress.master_cost(v, "Handwerk") == 150 and Progress.master(v, "Handwerk"), "First master level")
	verify(Progress.master_cost(v, "Handwerk") == 300 and Progress.master(v, "Handwerk"), "Master levels get more expensive")
	verify(is_equal_approx(Progress.bonus(v, "workshop"), 0.04) and v.resources.wissen == 1000 - 20 - 60 - 150 - 300, "Master levels add 2 % each")
	v.resources.wissen = 0
	verify(not Progress.master(v, "Handwerk") and int(v.master.Handwerk) == 2, "No knowledge, no master level")
	verify(v.capacity("wissen") > 1000000 and v.has_space("wissen", 100000), "Knowledge has no storage limit")

func effects() -> void:
	# Growth: an irrigated village ripens its beds earlier.
	var plain = village(5)
	var wet = village(5)
	wet.research["bewaesserung"] = true
	Progress.refresh(wet)
	for v in [plain, wet]:
		v.insert(Vector2i(6,6), "Feld")
		run(v, 10.0)
	verify(wet.buildings[Vector2i(6,6)].progress > plain.buildings[Vector2i(6,6)].progress, "Irrigation makes beds grow faster")
	# Harvest, storage, sale.
	var v = village(8)
	v.insert(Vector2i(6,6), "Feld", 1.0)
	var base: int = v.harvest_yield(v.buildings[Vector2i(6,6)]).getreide
	var room: int = v.capacity("holz")
	v.resources.bretter = 50
	var price: int = v.sell_good("bretter", 10)
	for id in ["bewaesserung", "fruchtwechsel", "regale", "marktkunde"]: v.research[id] = true
	Progress.refresh(v)
	verify(v.harvest_yield(v.buildings[Vector2i(6,6)]).getreide == base + 1, "Crop rotation adds one piece")
	verify(v.capacity("holz") == room + 60, "Shelves add storage")
	verify(v.sell_good("bretter", 10) == int(price * 1.1), "Market knowledge raises sales")
	# Mine: research and the miner raise loads and finds.
	var m = village(12)
	m.insert(Vector2i(4,4), "Haus")
	m.insert(Vector2i(9,4), "Bergwerk")
	run(m, 100.0)
	var n = village(12)
	n.insert(Vector2i(4,4), "Haus")
	n.insert(Vector2i(9,4), "Bergwerk")
	n.insert(Vector2i(14,4), "HausBerg")
	for id in ["aexte", "stollenbau", "prospektion"]: n.research[id] = true
	run(n, 100.0)
	verify(n.resources.erz > m.resources.erz and n.resources.erz % 6 == 0, "Miner and research bring 6 ore per trip instead of 3")
	verify(n.resources.gold >= 2 and n.resources.gold % 2 == 0, "Prospecting doubles every find")
	var miner := false
	for r in n.residents:
		if r.get("special", "") == "berg" and r.job == n.buildings[Vector2i(9,4)].id: miner = true
	verify(miner, "The miner works in the mine")
	# Donkeys and hand carts: carriers are no longer slowed down.
	var d = village(9)
	verify(d.placement_issue(Vector2i(10,10), "Eselstall").begins_with("Erst erforschen"), "Donkey pasture needs research")
	d.research["lasttiere"] = true
	d.resources.muenzen = 1000; d.resources.bretter = 50
	verify(d.place(Vector2i(10,10), "Eselstall"), "Donkey pasture can be built after research")
	run(d, 1.0)
	verify(is_equal_approx(Progress.bonus(d, "carry"), 0.1), "Donkeys help carrying")
	verify(not d.is_workplace("Eselstall"), "Donkey pasture needs no worker")
	var l = village(12)
	l.resources.glas = 5; l.resources.edelstein = 2
	verify(not l.place(Vector2i(10,10), "Kristalllaterne"), "Crystal lantern needs research")
	l.research["kristallschliff"] = true
	verify(l.place(Vector2i(10,10), "Kristalllaterne") and l.resources.edelstein == 1, "Crystal lantern costs glass and a gem")
	verify(not l.upgrade(Vector2i(10,10)), "Crystal lantern is a decoration")

func schools() -> void:
	var v = village(12)
	for i in range(2): v.insert(Vector2i(2 + i * 3, 2), "Haus")
	v.insert(Vector2i(2,6), "Papiermuehle")
	v.insert(Vector2i(5,6), "Schule")
	v.resources.holz = 60; v.resources.beeren = 40
	run(v, 300.0)
	verify(int(v.produced.get("papier", 0)) >= 2, "Paper mill makes paper from wood")
	verify(v.resources.wissen >= 2, "School turns paper and berries into knowledge")
	verify(Progress.school_rank(v) == 1, "School rank")
	v.insert(Vector2i(8,6), "Universitaet")
	verify(Progress.school_rank(v) == 3, "Highest school counts")

func events() -> void:
	var v = village(5)
	v.event_wait = 5.0
	v.resources.bretter = 100
	var normal: int = int(Model.PRICES.bretter) * 10
	run(v, 6.0)
	verify(v.event.get("id", "") == "markttag", "First event is the market day")
	verify(v.sell_good("bretter", 10) == int(normal * 1.5), "Market day raises sales by half")
	run(v, 121.0)
	verify(v.event.is_empty() and is_equal_approx(v.sale_factor(), 1.0), "Event ends")
	verify(v.event_wait > 400.0, "Next event comes after a pause")
	v.event_wait = 0.5
	run(v, 1.0)
	verify(v.event.get("id", "") == "erntefest" and is_equal_approx(Progress.factor(v, "growth"), 1.5), "Harvest festival speeds growth")
	run(v, 121.0)
	v.event_wait = 0.5
	v.resources.muenzen = 1000
	run(v, 1.0)
	var offer: Dictionary = v.event.get("offer", {})
	verify(v.event.get("id", "") == "haendler" and not offer.is_empty(), "Travelling merchant brings an offer")
	var before: int = int(v.resources.get(offer.key, 0))
	var made: int = int(v.produced.get(offer.key, 0))
	verify(Progress.accept_offer(v) and int(v.resources[offer.key]) == before + int(offer.amount), "Offer delivers the goods")
	verify(v.resources.muenzen == 1000 - int(offer.coins) and int(offer.coins) == int(offer.amount) * int(Model.PRICES[offer.key]), "Offer costs the normal price")
	verify(int(v.produced.get(offer.key, 0)) == made, "Bought goods are not production")
	verify(not Progress.accept_offer(v), "Offer can be taken once")
	run(v, 151.0)
	v.event_wait = 0.5
	run(v, 1.0)
	verify(v.event.get("id", "") == "sturm" and is_equal_approx(Progress.factor(v, "speed"), 0.8), "Storm slows everyone")
	var wood: int = v.resources.holz
	run(v, 91.0)
	verify(v.event.is_empty() and v.resources.holz == wood + 12, "Storm leaves fallen wood")
	var young = village(1)
	young.event_wait = 1.0
	run(young, 5.0)
	verify(young.event.is_empty(), "No events before level 3")

func awards() -> void:
	var v = village(1)
	var coins: int = v.resources.muenzen
	Progress.check_awards(v)
	verify(v.awards.is_empty() and Progress.stars(v) == 0, "No awards at the start")
	v.produced = {"fisch": 4, "forelle": 2, "hecht": 1}
	v.tick(0.1)
	verify(v.awards.has("fische") and v.resources.muenzen == coins + Content.AWARD_COINS, "Award is granted with its reward")
	v.tick(0.1)
	verify(v.resources.muenzen == coins + Content.AWARD_COINS, "Award is granted once")
	verify(Progress.award_progress(v, Content.AWARDS[0]) == [0, 11], "Award progress counts crops")
	var all = village(20)
	for a in Content.AWARDS: all.awards[a.id] = true
	verify(Progress.stars(all) == 5, "All awards are five stars")

func minigame_rewards() -> void:
	var v = village(5)
	verify(Progress.minigame_issue(v, "angeln") == "Braucht: Anglerhütte.", "Mini-game needs its building")
	verify(Progress.minigame_reward(v, "angeln", 1.0).is_empty() and v.resources.fisch == 0, "No reward without the building")
	v.insert(Vector2i(20,12), "Angler")
	verify(Progress.minigame_reward(v, "angeln", 1.0) == {"fisch": 8, "hecht": 1}, "Perfect game pays everything and the bonus")
	verify(v.resources.fisch == 8 and v.resources.hecht == 1 and v.minigames == 1, "Reward arrives in the store")
	verify(Progress.minigame_issue(v, "angeln").begins_with("Wieder möglich") and Progress.minigame_reward(v, "angeln", 1.0).is_empty(), "Mini-game has a cooldown")
	run(v, 91.0)
	verify(Progress.minigame_issue(v, "angeln") == "", "Cooldown ends")
	var fish: int = v.resources.fisch
	verify(Progress.minigame_reward(v, "angeln", 0.0).is_empty() and v.resources.fisch == fish, "A lost game pays nothing")
	var w = village(12)
	w.insert(Vector2i(4,4), "Bergwerk")
	w.insert(Vector2i(8,4), "Baeckerei")
	verify(Progress.minigame_reward(w, "schuerfen", 2.0 / 3.0) == {"erz": 4}, "Partial score pays a share, no bonus")
	verify(Progress.minigame_reward(w, "backen", 1.0) == {"brot": 6, "nahrung": 3}, "Baking pays bread")

func minigame_play() -> void:
	for kind in ["angeln", "backen", "schuerfen"]:
		var results: Array = []
		# Perfect play: click when the marker is inside the zone / dig the nuggets.
		var g = Minigame.new()
		g.setup(kind, 7)
		g.finished.connect(func(score): results.append(score))
		var guard := 0
		while results.is_empty() and guard < 5000:
			guard += 1
			if g.over < 0.0 and not g.done:
				if kind == "schuerfen": g.press(g.tile_rect(g.nuggets[g.hits]).get_center())
				elif g.marker() >= g.zone.x + 0.02 and g.marker() <= g.zone.y - 0.02: g.press()
			g.advance(0.01)
		verify(results == [1.0], "Perfect play wins: " + kind)
		g.free()
		# Careless play: clicking at once (or only empty tiles) scores nothing.
		var bad = Minigame.new()
		bad.setup(kind, 7)
		var lost: Array = []
		bad.finished.connect(func(score): lost.append(score))
		guard = 0
		while lost.is_empty() and guard < 5000:
			guard += 1
			if bad.over < 0.0 and not bad.done:
				if kind == "schuerfen":
					for i in range(bad.tiles.size()):
						if bad.tiles[i] == 0 and not i in bad.nuggets:
							bad.press(bad.tile_rect(i).get_center())
							break
				elif kind == "backen" and bad.time < 0.05: bad.press()
				elif kind == "angeln" and (bad.marker() < bad.zone.x - 0.03 or bad.marker() > bad.zone.y + 0.03): bad.press()
			bad.advance(0.01)
		verify(lost == [0.0], "Careless play scores nothing: " + kind)
		bad.free()
	var burnt = Minigame.new()
	burnt.setup("backen", 1)
	var out: Array = []
	burnt.finished.connect(func(score): out.append(score))
	for i in range(2000): burnt.advance(0.01)
	verify(out == [0.0], "Bread left in the oven burns")
	burnt.free()

func content() -> void:
	# New crops grow and are harvested by a helper.
	var v = village(9)
	v.insert(Vector2i(4,4), "Haus")
	for i in range(3):
		v.insert(Vector2i(8 + i, 4), "Feld", 1.0)
		v.buildings[Vector2i(8 + i, 4)].crop = ["tomaten", "erdbeeren", "kraeuter"][i]
	run(v, 120.0)
	verify(v.resources.tomaten >= 5 and v.resources.erdbeeren >= 5 and v.resources.kraeuter >= 4, "New crops are harvested")
	# Better fish bite now and then; plain fish stay the main catch.
	var f = village(5)
	f.insert(Vector2i(4,4), "Haus")
	f.insert(Vector2i(20,12), "Angler")
	run(f, 900.0)
	verify(f.resources.forelle >= 2 and f.resources.hecht >= 1, "Anglers also catch trout and pike")
	verify(f.resources.fisch > f.resources.forelle and f.resources.forelle > f.resources.hecht, "Pike is the rarest fish")
	var again = Model.new()
	again.restore(JSON.parse_string(JSON.stringify(f.serialize())))
	run(f, 200.0)
	run(again, 200.0)
	verify(f.resources.hecht == again.resources.hecht and f.resources.forelle == again.resources.forelle, "Catch is the same after loading")
	verify(Model.SPECIALISTS.has("berg") and Model.DEFS.HausBerg.special == "berg", "Miner is a special resident")

func persistence() -> void:
	var v = village(22)
	v.insert(Vector2i(4,4), "Akademie")
	v.resources.wissen = 2000
	Progress.research(v, "bewaesserung")
	Progress.research(v, "werkbaenke")
	Progress.master(v, "Handel")
	v.awards["fische"] = true
	v.minigames = 3
	v.event_wait = 0.5
	run(v, 1.0)
	var data: Dictionary = JSON.parse_string(JSON.stringify(v.serialize()))
	var w = Model.new()
	verify(w.restore(data), "Save with progress loads")
	verify(w.research.has("bewaesserung") and w.research.has("werkbaenke") and int(w.master.Handel) == 1, "Research and master levels are saved")
	verify(is_equal_approx(Progress.bonus(w, "growth"), 0.15) and is_equal_approx(Progress.bonus(w, "sell"), 0.02), "Bonuses work right after loading")
	verify(w.awards.has("fische") and w.minigames == 3, "Awards and mini-game count are saved")
	verify(w.event.get("id", "") == v.event.id and is_equal_approx(float(w.event.left), float(v.event.left)), "Running event is saved")
	verify(w.resources.wissen == v.resources.wissen and w.events_seen == v.events_seen, "Knowledge and event order are saved")
	data.progress = {"research": ["bewaesserung", "gibtesnicht", 5], "master": {"Handel": "viel", "Quatsch": 3}, "awards": ["nix"], "event": {"id": "unsinn", "left": 5}, "event_wait": "x"}
	var x = Model.new()
	verify(x.restore(data) and x.research.size() == 1 and x.master.is_empty() and x.awards.is_empty() and x.event.is_empty(), "Broken progress is dropped, the village still loads")
	var old: Dictionary = JSON.parse_string(JSON.stringify(Model.new().serialize()))
	old.version = 8
	old.erase("progress")
	for k in ["tomaten", "erdbeeren", "kraeuter", "forelle", "hecht", "papier", "wissen"]: old.resources.erase(k)
	var o = Model.new()
	verify(o.restore(old) and o.research.is_empty() and o.resources.wissen == 0, "Version 8 save (0.10) loads without progress")
