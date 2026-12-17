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
## State lives in the village model (v.minigames, v.mini_time, v.mini_best,
## v.mini_boost, v.fish_book, v.trips).

const Content = preload("res://scripts/data/content.gd")
const Favors = preload("res://scripts/sim/favors.gd")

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
	if coins > 0: v.receive({"muenzen": coins})
	return {"stored": stored, "coins": coins}

## A round is over. Three stars give the buildings of this kind an hour of
## zeal. Returns true for a new best score.
static func game_end(v, kind: String, building: String, stars: int, score: int) -> bool:
	var d: Dictionary = Content.MINIGAMES[kind]
	v.minigames += 1
	v.xp += 5
	if d.has("pause"): v.mini_time[kind] = float(d.pause)
	if stars >= 3 and d.has("crew"): v.mini_boost[building] = BOOST_TIME
	v.notice = "%s: %s%s" % [d.label, "★".repeat(stars) + "☆".repeat(3 - stars), "  " + boost_text(kind) if stars >= 3 else ""]
	var record: bool = score > int(v.mini_best.get(kind, 0))
	if record: v.mini_best[kind] = score
	if kind != "angeln" and stars >= 2: Favors.note(v, "minispiel", kind)
	return record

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
	var result := pay(v, fish_goods(v, fish, level, tier))
	var entry: Array = v.fish_book.get(fish.kind, [0, 0])
	var record: bool = int(fish.cm) > int(entry[1])
	v.fish_book[fish.kind] = [int(entry[0]) + 1, maxi(int(entry[1]), int(fish.cm))]
	for key in ["angeln", fish.kind]: Favors.note(v, "minispiel", key)
	result.merge({"record": record, "first": int(entry[0]) == 0})
	return result

# ------------------------------------------------------------- persistence

static func serialize(v) -> Dictionary:
	return {"minigames": v.minigames, "trips": v.trips.duplicate(), "fish_book": v.fish_book.duplicate(true), "boost": v.mini_boost.duplicate(), "best": v.mini_best.duplicate()}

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

static func _number(value: Variant, low: float, high: float) -> bool:
	return (value is float or value is int) and is_finite(float(value)) and value >= low and value <= high
