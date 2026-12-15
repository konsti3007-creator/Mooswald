extends SceneTree
## What 0.11 brought into the merged game: mini-games, gold and gems from
## the mine, trout and pike, new crops, donkeys, the crystal lantern and the
## miner. Research, events and the chronicle are tested in society_test.
const Model = preload("res://scripts/village.gd")
const Progress = preload("res://scripts/sim/progress.gd")
const Society = preload("res://scripts/sim/society.gd")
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
	minigame_rewards()
	for level in Content.MINI_LEVELS: minigame_play(level)
	mine_finds()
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
	for kind in Content.MINIGAMES:
		var m: Dictionary = Content.MINIGAMES[kind]
		verify(Model.DEFS.has(m.building) and Model.INITIAL.has(m.good) and Minigame.TITLES.has(kind), "Mini-game is complete: " + kind)
		for k in m.bonus: verify(Model.INITIAL.has(k), "Mini-game bonus is a good: " + k)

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
	# Difficulty: easy pays less and hard pays more at every possible score.
	for kind in Content.MINIGAMES:
		for hits in [1, 2, 3]:
			var paid := {}
			for level in Content.MINI_LEVELS:
				w.mini_time = {}
				if kind == "angeln" and w.count("Angler") == 0: w.insert(Vector2i(12,4), "Angler")
				paid[level] = Progress.minigame_reward(w, kind, hits / 3.0, level)[Content.MINIGAMES[kind].good]
			verify(paid.leicht < paid.normal and paid.normal < paid.schwer, "Difficulty scales the reward: %s %s" % [kind, paid])

func minigame_play(level: String) -> void:
	for kind in ["angeln", "backen", "schuerfen"]:
		var results: Array = []
		var sounds: Array = []
		# Perfect play: click when the marker is inside the zone / dig the nuggets.
		var g = Minigame.new()
		g.setup(kind, 7)
		g.sound.connect(func(sound_kind): sounds.append(sound_kind))
		g.advance(5.0)
		g.press(g.tile_rect(g.nuggets[0]).get_center() if kind == "schuerfen" else Vector2.ZERO)
		verify(g.time == 0.0 and g.hits == 0 and sounds.is_empty(), "Nothing happens before the difficulty is chosen: " + kind)
		g.start(level)
		g.finished.connect(func(score): results.append(score))
		var guard := 0
		while results.is_empty() and guard < 5000:
			guard += 1
			if g.over < 0.0 and not g.done:
				if kind == "schuerfen": g.press(g.tile_rect(g.nuggets[g.hits]).get_center())
				elif g.marker() >= g.zone.x + 0.02 and g.marker() <= g.zone.y - 0.02: g.press()
			g.advance(0.01)
		verify(results == [1.0], "Perfect play wins: %s %s" % [kind, level])
		verify(sounds == ["mini_hit", "mini_hit", "mini_hit"], "Hits are heard: " + kind)
		g.free()
		# Careless play: clicking at once (or only empty tiles) scores nothing.
		var bad = Minigame.new()
		bad.setup(kind, 7)
		bad.start(level)
		sounds.clear()
		bad.sound.connect(func(sound_kind): sounds.append(sound_kind))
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
		verify(lost == [0.0], "Careless play scores nothing: %s %s" % [kind, level])
		verify(not sounds.is_empty() and not "mini_hit" in sounds, "Misses are heard: " + kind)
		bad.free()
	var burnt = Minigame.new()
	burnt.setup("backen", 1)
	burnt.start(level)
	var out: Array = []
	burnt.finished.connect(func(score): out.append(score))
	for i in range(2000): burnt.advance(0.01)
	verify(out == [0.0], "Bread left in the oven burns")
	burnt.free()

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
	# Donkeys and the crystal lantern need no research any more.
	var d = village(12)
	d.resources.merge({"holz": 200, "bretter": 50, "glas": 5, "edelstein": 2, "muenzen": 500}, true)
	verify(d.placement_issue(Vector2i(6,6), "Eselstall") == "", "Donkey pasture can be built from level 9")
	verify(not Progress.donkeys(d) and d.place(Vector2i(6,6), "Eselstall") and Progress.donkeys(d), "Donkey pasture counts once built")
	verify(d.place(Vector2i(12,4), "Kristalllaterne") and d.resources.edelstein == 1, "Crystal lantern costs a gem")
	# Gold and gems are wanted by the market town.
	var eichenfurt: Dictionary = Society.neighbor("eichenfurt")
	verify(eichenfurt.wants.has("gold") and eichenfurt.wants.has("edelstein"), "Markt Eichenfurt buys gold and gems")

func persistence() -> void:
	var v = village(12)
	v.minigames = 3
	v.trips = {"mine": 17, "fish": 5}
	var data: Dictionary = JSON.parse_string(JSON.stringify(v.serialize()))
	verify(int(data.version) == Model.SCHEMA and Model.SCHEMA == 10, "Saves use schema 10")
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
