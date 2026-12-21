extends RefCounted
## Mini-games, donkeys and the trip counter for rare finds (pure model,
## deterministic, headless testable). Research, events and the chronicle
## live in sim/society.gd.
##
## Interface for the rest of the game:
##   step(v, dt)          counts down the mini-game pauses
##   next_trip(v, key)    saved counter for mine finds and special fish
##   donkeys(v)           a donkey pasture stands: loads do not slow down
##   minigame_issue()     why a mini-game cannot start ("" = possible)
##   pay(), growth()      goods of a mini-game, growing with the village
##   game_end()           end of a round: best score, faster work
##   fishing_bait(), fishing_catch()  bait and each landed fish
##   boost(v, building)   faster work after a three-star game
##   page(v, key), page_done()  collection book: found and missing entries
##   note_treasures()     treasures of a mining round go into the book
##   daily(v, day)        the daily task of a calendar day: game and stars
## The daily task pays the goods of the round a second time. Skipping a day
## costs nothing.
## State lives in the village model (v.minigames, v.mini_time, v.mini_best,
## v.mini_boost, v.fish_book, v.trips, v.mini_stars, v.treasures, v.daily_done).

const Content = preload("res://scripts/data/content.gd")
const Favors = preload("res://scripts/sim/favors.gd")
const Stories = preload("res://scripts/sim/stories.gd")
const Mining = preload("res://scripts/sim/mining.gd")
const Baking = preload("res://scripts/sim/baking.gd")

const BOOST_TIME := 3600.0

static func step(v, dt: float) -> void:
	for k in v.mini_time: v.mini_time[k] = maxf(0.0, float(v.mini_time[k]) - dt)
	for k in v.mini_boost: v.mini_boost[k] = maxf(0.0, float(v.mini_boost[k]) - dt)

## Pace of a kind of building: 25 % more for an hour after three stars.
static func boost(v, building: String) -> float:
	return 1.25 if float(v.mini_boost.get(building, 0.0)) > 0.0 else 1.0

## Counts mine and fishing trips; rare finds follow this saved counter
## instead of chance, so loading never changes the outcome.
static func next_trip(v, key: String) -> int:
	v.trips[key] = int(v.trips.get(key, 0)) + 1
	return int(v.trips[key])

static func donkeys(v) -> bool:
	return v.count("Eselstall") > 0

# ------------------------------------------------------------- mini-games

## Game that belongs to a kind of building ("" = none).
static func game_of(building: String) -> String:
	for kind in Content.MINIGAMES:
		if building in Content.MINIGAMES[kind].buildings: return kind
	return ""

## Why a mini-game cannot start ("" = possible).
static func minigame_issue(v, kind: String) -> String:
	if not Content.MINIGAMES.has(kind): return "Unbekannt."
	var names: Array = Content.MINIGAMES[kind].buildings
	if not names.any(func(b): return v.count(b) > 0): return "Braucht: %s." % " oder ".join(names.map(func(b): return v.DEFS[b].label))
	if float(v.mini_time.get(kind, 0.0)) > 0.001: return "Wieder möglich in %d Sekunden." % ceili(float(v.mini_time[kind]))
	return ""

## Rewards grow with the village level, the building and the difficulty, so
## that a game stays worthwhile in a large village.
static func growth(v, tier: int, level: String) -> float:
	return (1.0 + 0.1 * (v.level() - 1)) * (1.0 + 0.25 * (tier - 1)) * float(Content.MINI_LEVELS[level].reward)

## Puts goods into the store; what does not fit is sold.
static func pay(v, goods: Dictionary) -> Dictionary:
	var stored := {}
	var coins := 0
	for k in goods:
		var before: int = v.resources.get(k, 0)
		v.receive({k: int(goods[k])})
		stored[k] = int(v.resources[k]) - before
		coins += (int(goods[k]) - stored[k]) * int(v.PRICES.get(k, 0))
		v.round_pay[k] = int(v.round_pay.get(k, 0)) + int(goods[k])
	if coins > 0: v.receive({"muenzen": coins})
	return {"stored": stored, "coins": coins}

## A round is over. Three stars give the buildings of this kind an hour of
## zeal. Returns true for a new best score.
static func game_end(v, kind: String, building: String, stars: int, score: int) -> bool:
	var d: Dictionary = Content.MINIGAMES[kind]
	var pages := _pages(v)
	v.minigames += 1
	v.mini_stars[kind] = maxi(stars, int(v.mini_stars.get(kind, 0)))
	v.xp += 5
	if d.has("pause"): v.mini_time[kind] = float(d.pause)
	if stars >= 3 and d.has("crew"): v.mini_boost[building] = BOOST_TIME
	v.notice = "%s: %s%s" % [d.label, "★".repeat(stars) + "☆".repeat(3 - stars), "  " + boost_text(kind) if stars >= 3 else ""]
	var record: bool = score > int(v.mini_best.get(kind, 0))
	if record: v.mini_best[kind] = score
	if kind != "angeln" and stars >= 2:
		Favors.note(v, "minispiel", kind)
		Stories.note(v, "minispiel", kind)
	var task := daily(v, today())
	if task.kind == kind and stars >= task.stars and v.daily_done != task.date:
		v.daily_done = task.date
		var extra := pay(v, v.round_pay)
		var got: Array[String] = []
		for k in extra.stored: if int(extra.stored[k]) > 0: got.append("%d %s" % [extra.stored[k], v.NAMES.get(k, k)])
		if int(extra.coins) > 0: got.append("%d Münzen" % extra.coins)
		v.notice += "  Tagesaufgabe erfüllt: doppelter Lohn (%s)." % (", ".join(got) if not got.is_empty() else "nichts mehr frei im Lager")
	v.round_pay = {}
	_announce(v, pages)
	if kind == "dorffest" and stars >= 3 and v.Feasts.feast_day(v): v.Feasts.check(v, true)
	return record

# ------------------------------------------------------------- collection book

## Entries of a page: [[label, found], ...].
static func page(v, key: String) -> Array:
	var rows: Array = []
	match key:
		"fische":
			for f in Content.FISH: rows.append([Content.FISH[f].label, v.fish_book.has(f)])
		"schaetze":
			for t in Mining.TREASURE: rows.append([Mining.TREASURE[t].label, t in v.treasures])
		"rezepte":
			var known: int = maxi(Baking.START_RECIPES, int(v.mini_best.get("rezepte", 0)))
			var names: Array = Baking.RECIPES.keys()
			for i in range(names.size()): rows.append([Baking.RECIPES[names[i]].label, i < known])
		"sterne":
			for g in Content.MINIGAMES: rows.append([Content.MINIGAMES[g].label, int(v.mini_stars.get(g, 0)) >= 3])
		"feste":
			for i in range(4): rows.append([Content.FEASTS[i].short, int(v.feast_count.get(i, 0)) > 0])
	return rows

static func page_done(v, key: String) -> bool:
	return page(v, key).all(func(row): return row[1])

static func _pages(v) -> Array:
	return Content.BOOK_PAGES.keys().filter(func(k): return page_done(v, k))

## Tells about pages that became full since `before`.
static func _announce(v, before: Array) -> void:
	for key in _pages(v):
		if not key in before:
			var gift: String = Content.BOOK_PAGES[key].gift
			v.notice += "  Sammelbuch: Die Seite „%s“ ist voll! Geschenk: %s, im Baumenü unter Natur." % [Content.BOOK_PAGES[key].label, v.DEFS[gift].label]

static func note_treasures(v, found: Array) -> void:
	var pages := _pages(v)
	for t in found:
		if Mining.TREASURE.has(t) and not t in v.treasures: v.treasures.append(t)
	_announce(v, pages)

## Recipes learned in the bakery (goes through here for the book).
static func learn_recipe(v, count: int) -> void:
	var pages := _pages(v)
	v.mini_best.rezepte = count
	_announce(v, pages)

# ------------------------------------------------------------- daily task

## Today as a day number of the real calendar (local date).
static func today() -> int:
	return int(Time.get_unix_time_from_datetime_dict(Time.get_date_dict_from_system()) / 86400)

## The task of a day: a game the village can play and the stars it needs.
## {} when no game is possible yet.
static func daily(v, day: int) -> Dictionary:
	var open: Array = Content.MINIGAMES.keys().filter(func(k): return Content.MINIGAMES[k].buildings.any(func(b): return v.count(b) > 0))
	if open.is_empty(): return {"kind": "", "stars": 0, "date": str(day), "done": false}
	var kind: String = open[posmod(day * 7 + 3, open.size())]
	return {"kind": kind, "stars": 2 + posmod(day, 2), "date": str(day), "done": v.daily_done == str(day)}

static func daily_text(v) -> String:
	var task := daily(v, today())
	if task.kind == "": return "Tagesaufgabe: Sobald du ein Gebäude mit Minispiel hast, gibt es jeden Tag eine."
	if task.done: return "Tagesaufgabe erfüllt. Morgen wartet eine neue."
	return "Tagesaufgabe: %s mit mindestens %d Sternen – zahlt den Lohn der Runde doppelt. Auslassen kostet nichts." % [Content.MINIGAMES[task.kind].label, task.stars]

static func boost_text(kind: String) -> String:
	var d: Dictionary = Content.MINIGAMES[kind]
	return "%s arbeiten eine Stunde lang 25 %% schneller." % d.crew if d.has("crew") else ""

## Takes the bait of a round from the store; false if it is missing.
static func fishing_bait(v, bait: String) -> bool:
	var cost: Dictionary = Content.BAITS[bait].cost
	if not v.afford(cost): return false
	v.exchange(cost, -1)
	return true

## Goods for one fish: more for big ones, for a higher village level and for
## a larger hut, so that fishing stays worthwhile in a large village.
static func fish_goods(v, fish: Dictionary, level: String, tier: int) -> Dictionary:
	var d: Dictionary = Content.FISH[fish.kind]
	return {d.good: maxi(1, roundi(float(d.amount) * (0.75 + float(fish.part)) * growth(v, tier, level)))}

## Pays a landed fish at once (nothing is lost if the game is closed) and
## enters it in the fish book. What does not fit into the store is sold.
static func fishing_catch(v, fish: Dictionary, level: String, tier: int) -> Dictionary:
	var pages := _pages(v)
	var result := pay(v, fish_goods(v, fish, level, tier))
	var entry: Array = v.fish_book.get(fish.kind, [0, 0])
	var record: bool = int(fish.cm) > int(entry[1])
	v.fish_book[fish.kind] = [int(entry[0]) + 1, maxi(int(entry[1]), int(fish.cm))]
	for key in ["angeln", fish.kind]: Favors.note(v, "minispiel", key)
	Stories.note(v, "minispiel", "angeln")
	_announce(v, pages)
	result.merge({"record": record, "first": int(entry[0]) == 0})
	return result

# ------------------------------------------------------------- persistence

static func serialize(v) -> Dictionary:
	return {"minigames": v.minigames, "trips": v.trips.duplicate(), "fish_book": v.fish_book.duplicate(true), "boost": v.mini_boost.duplicate(), "best": v.mini_best.duplicate(), "stars": v.mini_stars.duplicate(), "treasures": v.treasures.duplicate(), "daily": v.daily_done}

## Restores the counters. Invalid entries are dropped instead of rejecting
## the whole village (older saves simply start at zero). Research, events
## and awards of 0.11 saves are not carried over: the society system
## replaced them.
static func restore(v, data: Variant) -> void:
	v.minigames = 0
	v.mini_time = {}
	v.trips = {}
	v.fish_book = {}
	v.mini_boost = {}
	v.mini_best = {}
	v.mini_stars = {}
	v.treasures = []
	v.daily_done = ""
	if not data is Dictionary: return
	var trips: Variant = data.get("trips", {})
	if trips is Dictionary:
		for key in ["mine", "fish"]:
			if _number(trips.get(key), 0, 1000000000): v.trips[key] = int(trips[key])
	if _number(data.get("minigames"), 0, 100000000): v.minigames = int(data.minigames)
	var book: Variant = data.get("fish_book")
	if book is Dictionary:
		for kind in Content.FISH:
			var entry: Variant = book.get(kind)
			if entry is Array and entry.size() == 2 and _number(entry[0], 1, 1000000000) and _number(entry[1], 1, int(Content.FISH[kind].cm[1])):
				v.fish_book[kind] = [int(entry[0]), int(entry[1])]
	var zeal: Variant = data.get("boost")
	if zeal is Dictionary:
		for kind in Content.MINIGAMES:
			for building in Content.MINIGAMES[kind].buildings:
				if _number(zeal.get(building), 0, BOOST_TIME): v.mini_boost[building] = float(zeal[building])
	var best: Variant = data.get("best")
	if best is Dictionary:
		for key in Content.MINIGAMES.keys() + ["rezepte"]:
			if _number(best.get(key), 1, 1000000): v.mini_best[key] = int(best[key])
	var stars: Variant = data.get("stars")
	if stars is Dictionary:
		for kind in Content.MINIGAMES:
			if _number(stars.get(kind), 0, 3): v.mini_stars[kind] = int(stars[kind])
	var found: Variant = data.get("treasures")
	if found is Array:
		for t in found:
			if t is String and Mining.TREASURE.has(t) and not t in v.treasures: v.treasures.append(t)
	if data.get("daily") is String and str(data.daily).is_valid_int(): v.daily_done = data.daily

static func _number(value: Variant, low: float, high: float) -> bool:
	return (value is float or value is int) and is_finite(float(value)) and value >= low and value <= high
