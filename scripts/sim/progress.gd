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
## State lives in the village model (v.minigames, v.mini_time, v.trips).

const Content = preload("res://scripts/data/content.gd")

const MINIGAME_COOLDOWN := 90.0

static func step(v, dt: float) -> void:
	for k in v.mini_time: v.mini_time[k] = maxf(0.0, float(v.mini_time[k]) - dt)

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

# ------------------------------------------------------------- persistence

static func serialize(v) -> Dictionary:
	return {"minigames": v.minigames, "trips": v.trips.duplicate()}

## Restores the counters. Invalid entries are dropped instead of rejecting
## the whole village (older saves simply start at zero). Research, events
## and awards of 0.11 saves are not carried over: the society system
## replaced them.
static func restore(v, data: Variant) -> void:
	v.minigames = 0
	v.mini_time = {}
	v.trips = {}
	if not data is Dictionary: return
	var trips: Variant = data.get("trips", {})
	if trips is Dictionary:
		for key in ["mine", "fish"]:
			if _number(trips.get(key), 0, 1000000000): v.trips[key] = int(trips[key])
	if _number(data.get("minigames"), 0, 100000000): v.minigames = int(data.minigames)

static func _number(value: Variant, low: float, high: float) -> bool:
	return (value is float or value is int) and is_finite(float(value)) and value >= low and value <= high
