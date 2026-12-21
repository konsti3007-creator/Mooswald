extends SceneTree
## What 0.11 brought into the merged game: gold and gems from
## the mine, trout and pike, new crops, donkeys, the crystal lantern and the
## miner. Research, events and the chronicle are tested in society_test,
## mini-games in minispiele_test and angel_test.
const Model = preload("res://scripts/village.gd")
const Progress = preload("res://scripts/sim/progress.gd")
const Society = preload("res://scripts/sim/society.gd")
const Content = preload("res://scripts/data/content.gd")
var checks := 0
var failures := 0

func verify(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func _initialize() -> void:
	tables()
	mine_finds()
	content()
	persistence()
	collection()
	daily_task()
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
	return v

func tables() -> void:
	for kind in Model.DEFS:
		var d: Dictionary = Model.DEFS[kind]
		verify(not d.has("research"), "No research locks are left: " + kind)
		verify(not d.has("art") or Model.DEFS.has(d.art), "Placeholder picture exists: " + kind)
		for k in d.cost.keys() + d.get("input", {}).keys() + d.get("output", {}).keys(): verify(Model.INITIAL.has(k), "Known good %s in %s" % [k, kind])
	for k in Model.INITIAL:
		var grouped := false
		for group in Model.RESOURCE_GROUPS:
			if k in group[1]: grouped = true
		verify(grouped and Model.NAMES.has(k), "Good is shown in the store view: " + k)
	for k in ["gold", "edelstein", "tomaten", "erdbeeren", "kraeuter", "forelle", "hecht"]:
		verify(Model.PRICES.has(k) and Model.INITIAL.has(k), "Good from 0.11 can be sold: " + k)

## Miners now and then bring gold, more rarely a gem; the miner Stollo
## finds more often. The counter is saved, so loading changes nothing.
func mine(with_miner: bool) -> Variant:
	var v = village(12)
	v.insert(Vector2i(4,4), "Haus")
	v.insert(Vector2i(4,8), "Haus")
	v.insert(Vector2i(10,6), "Bergwerk")
	if with_miner: v.insert(Vector2i(14,9), "HausBerg")
	return v

func mine_finds() -> void:
	var v = mine(false)
	run(v, 400.0)
	verify(v.resources.erz > 0, "Miners dig ore")
	verify(v.resources.gold > 0 and v.resources.edelstein > 0, "The mine yields gold and gems")
	verify(v.resources.gold >= v.resources.edelstein, "Gems are not more common than gold")
	# Compared over a short time, before the full ore store stops both mines.
	var plain = mine(false)
	var m = mine(true)
	run(plain, 100.0)
	run(m, 100.0)
	verify(m.has_special("berg"), "Miner lives in the village")
	verify(m.resources.gold + m.resources.edelstein > plain.resources.gold + plain.resources.edelstein, "The miner finds more")
	var again = Model.new()
	again.restore(JSON.parse_string(JSON.stringify(v.serialize())))
	run(v, 200.0)
	run(again, 200.0)
	verify(v.resources.gold == again.resources.gold and v.resources.edelstein == again.resources.edelstein, "Finds are the same after loading")

func content() -> void:
	# New crops grow and are harvested.
	var v = village(9)
	v.insert(Vector2i(4,4), "Haus")
	for i in range(3):
		v.insert(Vector2i(8 + i, 4), "Feld", 1.0)
		v.buildings[Vector2i(8 + i, 4)].crop = ["tomaten", "erdbeeren", "kraeuter"][i]
	v.harvest_all()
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
	# Donkeys and the crystal lantern need no research any more.
	var d = village(12)
	d.resources.merge({"holz": 200, "bretter": 50, "glas": 5, "edelstein": 2, "muenzen": 500}, true)
	verify(d.placement_issue(Vector2i(6,6), "Eselstall") == "", "Donkey pasture can be built from level 9")
	verify(not Progress.donkeys(d) and d.place(Vector2i(6,6), "Eselstall") and Progress.donkeys(d), "Donkey pasture counts once built")
	verify(d.place(Vector2i(12,4), "Kristalllaterne") and d.resources.edelstein == 1, "Crystal lantern costs a gem")
	# Gold and gems are wanted by the market town.
	var eichenfurt: Dictionary = Society.neighbor("eichenfurt")
	verify(eichenfurt.wants.has("gold") and eichenfurt.wants.has("edelstein"), "Markt Eichenfurt buys gold and gems")

## Collection book: four pages, each gives one decoration that cannot be bought.
func collection() -> void:
	const Mining = preload("res://scripts/sim/mining.gd")
	const Baking = preload("res://scripts/sim/baking.gd")
	var v = village(5)
	for key in Content.BOOK_PAGES:
		var gift: String = Content.BOOK_PAGES[key].gift
		verify(not Progress.page_done(v, key) and Model.DEFS[gift].get("book") == key and Model.DEFS[gift].cost.is_empty(), "Page %s starts open" % key)
		verify(not v.place(Vector2i(6, 6), gift) and v.placement_issue(Vector2i(6, 6), gift) != "", "%s cannot be placed before the page is full" % gift)
		verify(ResourceLoader.exists("res://assets/painted/natur/%s.png" % Model.DEFS[gift].file), "Picture of %s" % gift)
	for f in Content.FISH: Progress.fishing_catch(v, {"kind": f, "cm": Content.FISH[f].cm[0], "part": 0.2}, "leicht", 1)
	verify(Progress.page_done(v, "fische") and v.notice.contains("Karpfenbrunnen"), "All fish fill the page and say so")
	verify(v.place(Vector2i(6, 6), "Karpfenbrunnen") and not v.place(Vector2i(8, 6), "Karpfenbrunnen"), "The fountain stands once")
	Progress.note_treasures(v, Mining.TREASURE.keys().slice(0, 3) + ["quatsch"])
	verify(not Progress.page_done(v, "schaetze") and v.treasures.size() == 3, "Unknown finds are ignored")
	Progress.note_treasures(v, Mining.TREASURE.keys())
	verify(Progress.page_done(v, "schaetze") and v.notice.contains("Kristallfelsen"), "All treasures fill the page")
	Progress.learn_recipe(v, Baking.RECIPES.size())
	verify(Progress.page_done(v, "rezepte"), "All recipes fill the page")
	for g in Content.MINIGAMES: Progress.game_end(v, g, Content.MINIGAMES[g].buildings[0], 2, 1)
	verify(not Progress.page_done(v, "sterne"), "Two stars are not enough")
	for g in Content.MINIGAMES: Progress.game_end(v, g, Content.MINIGAMES[g].buildings[0], 3, 1)
	Progress.game_end(v, "angeln", "Angler", 1, 1)
	verify(Progress.page_done(v, "sterne"), "Three stars everywhere fill the page, a worse round keeps them")
	for i in range(4): v.feast_count[i] = 1
	verify(Progress.page_done(v, "feste"), "Four big feasts fill the page")
	var copy = Model.new()
	verify(copy.restore(JSON.parse_string(JSON.stringify(v.serialize()))), "Village with a full book loads")
	for key in Content.BOOK_PAGES: verify(Progress.page_done(copy, key), "Page %s is kept" % key)
	var bad: Dictionary = JSON.parse_string(JSON.stringify(v.serialize()))
	bad.progress.stars = {"angeln": 9, "backen": "x"}
	bad.progress.treasures = ["gold", 4, "drache"]
	bad.progress.daily = {"x": 1}
	var odd = Model.new()
	verify(odd.restore(bad) and odd.mini_stars.is_empty() and odd.treasures == ["gold"] and odd.daily_done == "", "Broken book entries are dropped, the village loads")

## Daily task: one game a day with a star goal; it pays the round twice, once.
func daily_task() -> void:
	var v = village(5)
	verify(Progress.daily(v, 100).kind == "", "No task without a mini-game building")
	v.insert(Vector2i(6, 6), "Baeckerei")
	v.insert(Vector2i(10, 6), "Angler")
	var kinds := {}
	for day in range(20):
		var t: Dictionary = Progress.daily(v, day)
		kinds[t.kind] = true
		verify(t.stars in [2, 3] and Progress.daily(v, day) == t, "Day %d has a fixed task" % day)
	verify(kinds.keys().size() == 2 and kinds.has("backen") and kinds.has("angeln"), "Only games the village can play")
	var task := Progress.daily(v, Progress.today())
	var other: String = "angeln" if task.kind == "backen" else "backen"
	v.resources.mehl = 0
	Progress.pay(v, {"mehl": 5})
	Progress.game_end(v, other, "Angler", 3, 1)
	verify(v.resources.mehl == 5 and v.daily_done == "", "Another game does not count")
	Progress.pay(v, {"mehl": 5})
	Progress.game_end(v, task.kind, "Baeckerei", task.stars - 1, 1)
	verify(v.resources.mehl == 10 and v.daily_done == "", "Too few stars do not count")
	Progress.pay(v, {"mehl": 5})
	Progress.game_end(v, task.kind, "Baeckerei", task.stars, 1)
	verify(v.resources.mehl == 20 and v.daily_done == task.date and v.notice.contains("Tagesaufgabe"), "The task pays the round a second time")
	Progress.pay(v, {"mehl": 5})
	Progress.game_end(v, task.kind, "Baeckerei", 3, 1)
	verify(v.resources.mehl == 25, "Only once a day")
	verify(Progress.daily(v, Progress.today()).done and Progress.daily_text(v).contains("erfüllt"), "The book shows the task as done")
	var copy = Model.new()
	verify(copy.restore(JSON.parse_string(JSON.stringify(v.serialize()))) and copy.daily_done == task.date, "Done task is saved")

func persistence() -> void:
	var v = village(12)
	v.minigames = 3
	v.trips = {"mine": 17, "fish": 5}
	var data: Dictionary = JSON.parse_string(JSON.stringify(v.serialize()))
	verify(int(data.version) == Model.SCHEMA and Model.SCHEMA == 11, "Saves use schema 11")
	var w = Model.new()
	verify(w.restore(data) and w.minigames == 3 and int(w.trips.mine) == 17 and int(w.trips.fish) == 5, "Mini-game count and trip counters are saved")
	data.progress = {"minigames": "viel", "trips": {"mine": -4, "fish": "x", "quatsch": 3}}
	var x = Model.new()
	verify(x.restore(data) and x.minigames == 0 and x.trips.is_empty(), "Broken progress is dropped, the village still loads")
	# A 0.11 save (schema 9): its own research and awards are not taken
	# over, the rest of the village is.
	var old: Dictionary = JSON.parse_string(JSON.stringify(village(12).serialize()))
	old.version = 9
	old.erase("society")
	old.progress = {"research": ["bewaesserung"], "master": {"Handel": 2}, "awards": ["fische"], "event": {}, "event_wait": 30.0, "events_seen": 2, "minigames": 4, "trips": {"mine": 9}}
	old.resources.erase("kohle")
	old.resources["holzkohle"] = 7
	var o = Model.new()
	verify(o.restore(old) and o.minigames == 4 and int(o.trips.mine) == 9 and o.research.is_empty(), "0.11 save loads, keeps mini-games and finds")
	verify(o.resources.kohle == 0 and not o.resources.has("holzkohle"), "Unknown goods of 0.11 are dropped")
	# A 1.0 save (schema 7 with society) loads with its research.
	var ten: Dictionary = JSON.parse_string(JSON.stringify(village(12).serialize()))
	ten.version = 7
	ten.erase("progress")
	ten.society.research = {"bewaesserung": 1, "meister_ernte": 3}
	for k in ["gold", "edelstein", "tomaten", "erdbeeren", "kraeuter", "forelle", "hecht"]: ten.resources.erase(k)
	var t = Model.new()
	verify(t.restore(ten) and Society.researched(t, "bewaesserung") and int(t.research.meister_ernte) == 3, "1.0 save loads with its research")
	verify(t.resources.gold == 0 and t.minigames == 0, "1.0 save starts without finds and mini-games")
