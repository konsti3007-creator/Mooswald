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
##   minigame_reward()    pays a finished mini-game
##   fishing_bait/_catch/_end()  bait, each landed fish and the end of a round
##   boost(v, building)   faster work after a three-star game
## State lives in the village model (v.minigames, v.mini_time, v.trips,
## v.fish_book, v.mini_boost).

const Content = preload("res://scripts/data/content.gd")

const MINIGAME_COOLDOWN := 90.0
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

## Why a mini-game cannot start ("" = possible).
static func minigame_issue(v, kind: String) -> String:
	if not Content.MINIGAMES.has(kind): return "Unbekannt."
	var d: Dictionary = Content.MINIGAMES[kind]
	if v.count(d.building) == 0: return "Braucht: %s." % v.DEFS[d.building].label
	if float(v.mini_time.get(kind, 0.0)) > 0.001: return "Wieder möglich in %d Sekunden." % ceili(float(v.mini_time[kind]))
	return ""

## Pays a finished mini-game. score 0..1; a perfect game adds the bonus.
## `level` is a key of Content.MINI_LEVELS and scales the goods.
static func minigame_reward(v, kind: String, score: float, level := "normal") -> Dictionary:
	if minigame_issue(v, kind) != "": return {}
	var d: Dictionary = Content.MINIGAMES[kind]
	if not d.has("good"): return {}
	score = clampf(score, 0.0, 1.0)
	var goods := {}
	var amount := roundi(int(d.max) * score * Content.MINI_LEVELS[level].reward)
	if amount > 0: goods[d.good] = amount
	if score >= 0.99:
		for k in d.bonus: goods[k] = int(goods.get(k, 0)) + int(d.bonus[k])
	v.mini_time[kind] = MINIGAME_COOLDOWN
	v.minigames += 1
	v.receive(goods)
	v.xp += 5
	var parts: Array[String] = []
	for k in goods: parts.append("%d %s" % [goods[k], v.NAMES[k]])
	v.notice = "%s: %s" % [d.label, ("+" + ", ".join(parts)) if not parts.is_empty() else "Diesmal nichts – beim nächsten Mal klappt es."]
	return goods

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
	var growth: float = (1.0 + 0.1 * (v.level() - 1)) * (1.0 + 0.25 * (tier - 1))
	return {d.good: maxi(1, roundi(float(d.amount) * (0.75 + float(fish.part)) * growth * float(Content.MINI_LEVELS[level].reward)))}

## Pays a landed fish at once (nothing is lost if the game is closed) and
## enters it in the fish book. What does not fit into the store is sold.
static func fishing_catch(v, fish: Dictionary, level: String, tier: int) -> Dictionary:
	var goods := fish_goods(v, fish, level, tier)
	var good: String = goods.keys()[0]
	var before: int = v.resources.get(good, 0)
	v.receive(goods)
	var stored: int = v.resources[good] - before
	var coins: int = (goods[good] - stored) * int(v.PRICES[good])
	if coins > 0: v.receive({"muenzen": coins})
	var entry: Array = v.fish_book.get(fish.kind, [0, 0])
	var record: bool = int(fish.cm) > int(entry[1])
	v.fish_book[fish.kind] = [int(entry[0]) + 1, maxi(int(entry[1]), int(fish.cm))]
	return {"good": good, "stored": stored, "coins": coins, "record": record, "first": int(entry[0]) == 0}

## A round is over: three landed fish give the huts an hour of zeal.
static func fishing_end(v, stars: int) -> void:
	v.minigames += 1
	v.xp += 5
	if stars >= 3: v.mini_boost.Angler = BOOST_TIME
	v.notice = "Angeln: %s" % (["Diesmal nichts – beim nächsten Mal klappt es.", "1 Fisch gefangen.", "2 Fische gefangen."][stars] if stars < 3 else "3 Fische gefangen! Die Anglerhütten arbeiten eine Stunde lang 25 % schneller.")

# ------------------------------------------------------------- persistence

static func serialize(v) -> Dictionary:
	return {"minigames": v.minigames, "trips": v.trips.duplicate(), "fish_book": v.fish_book.duplicate(true), "boost": v.mini_boost.duplicate()}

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
	if zeal is Dictionary and _number(zeal.get("Angler"), 0, BOOST_TIME): v.mini_boost.Angler = float(zeal.Angler)

static func _number(value: Variant, low: float, high: float) -> bool:
	return (value is float or value is int) and is_finite(float(value)) and value >= low and value <= high
