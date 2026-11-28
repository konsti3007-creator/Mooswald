extends RefCounted
## Long-term progress (pure model, deterministic, headless testable):
## research, timed village events, chronicle awards and mini-game rewards.
##
## Interface for the rest of the game:
##   bonus(v, key)        additive bonus from research and master levels
##   factor(v, key)       multiplier of the running event (1.0 = none)
##   research(v, id)      buy a research; research_issue() says why not
##   step(v, dt)          advances events
##   check_awards(v)      grants chronicle awards
##   minigame_reward()    pays a finished mini-game
## State lives in the village model (v.research, v.master, v.event ...).

const Content = preload("res://scripts/data/content.gd")

const SCHOOLS := ["Schule", "Bibliothek", "Universitaet", "Akademie"]
const MASTER_STEP := 0.02
const EVENT_GAP := 420.0
const MINIGAME_COOLDOWN := 90.0

# ------------------------------------------------------------- research

## Highest school rank in the village: 0 none, 1 Schule ... 4 Akademie.
static func school_rank(v) -> int:
	var rank := 0
	for b in v.buildings.values():
		rank = maxi(rank, SCHOOLS.find(b.type) + 1)
	return rank

static func master_cost(v, branch: String) -> int:
	return 150 * (int(v.master.get(branch, 0)) + 1)

## Why a research cannot be bought ("" = possible).
static func research_issue(v, id: String) -> String:
	if not Content.RESEARCH.has(id): return "Unbekannt."
	var d: Dictionary = Content.RESEARCH[id]
	if v.research.has(id): return "Bereits erforscht."
	var rank: int = SCHOOLS.find(d.at) + 1
	if school_rank(v) < rank: return "Braucht: %s." % v.DEFS[d.at].label
	for need in d.get("needs", []):
		if not v.research.has(need): return "Erst erforschen: %s." % Content.RESEARCH[need].label
	if int(v.resources.wissen) < int(d.cost): return "Es fehlen %d Wissen." % (int(d.cost) - int(v.resources.wissen))
	return ""

static func research(v, id: String) -> bool:
	var issue := research_issue(v, id)
	if issue != "":
		v.notice = "Forschung nicht möglich: " + issue
		return false
	var d: Dictionary = Content.RESEARCH[id]
	v.resources.wissen -= int(d.cost)
	v.research[id] = true
	v.xp += 40
	refresh(v)
	v.notice = "Erforscht: %s. %s" % [d.label, d.text]
	return true

## Endless master levels per branch (needs the academy).
static func master_issue(v, branch: String) -> String:
	if not Content.MASTER.has(branch): return "Unbekannt."
	if school_rank(v) < 4: return "Braucht: %s." % v.DEFS.Akademie.label
	var cost := master_cost(v, branch)
	if int(v.resources.wissen) < cost: return "Es fehlen %d Wissen." % (cost - int(v.resources.wissen))
	return ""

static func master(v, branch: String) -> bool:
	var issue := master_issue(v, branch)
	if issue != "":
		v.notice = "Meisterforschung nicht möglich: " + issue
		return false
	v.resources.wissen -= master_cost(v, branch)
	v.master[branch] = int(v.master.get(branch, 0)) + 1
	v.xp += 60
	refresh(v)
	v.notice = "Meisterstufe %d in %s: +%d %%." % [v.master[branch], branch, roundi(v.master[branch] * MASTER_STEP * 100.0)]
	return true

## Recomputes the bonus table. Called after research, loading and whenever
## the world changed (donkeys count as a carrying bonus).
static func refresh(v) -> void:
	var table := {}
	for id in v.research:
		var effect: Dictionary = Content.RESEARCH.get(id, {}).get("effect", {})
		for k in effect: table[k] = float(table.get(k, 0.0)) + float(effect[k])
	for branch in v.master:
		var key: String = Content.MASTER.get(branch, "")
		if key != "": table[key] = float(table.get(key, 0.0)) + int(v.master[branch]) * MASTER_STEP
	for b in v.buildings.values():
		if b.type == "Eselstall":
			table["carry"] = float(table.get("carry", 0.0)) + 0.1
			break
	v.bonuses = table

static func bonus(v, key: String) -> float:
	return float(v.bonuses.get(key, 0.0))

## Is a building or crop unlocked by research ("" = no research needed)?
static func unlocked(v, def: Dictionary) -> bool:
	return not def.has("research") or v.research.has(def.research)

# ------------------------------------------------------------- events

static func factor(v, key: String) -> float:
	if v.event.is_empty(): return 1.0
	return float(Content.EVENTS[v.event.id].get("effects", {}).get(key, 1.0))

static func step(v, dt: float) -> void:
	for k in v.mini_time: v.mini_time[k] = maxf(0.0, float(v.mini_time[k]) - dt)
	if not v.event.is_empty():
		v.event.left = float(v.event.left) - dt
		if v.event.left <= 0.0: _end_event(v)
		return
	v.event_wait -= dt
	if v.event_wait > 0.0 or v.level() < 3: return
	var order: Array = Content.EVENTS.keys()
	var id: String = order[v.events_seen % order.size()]
	var d: Dictionary = Content.EVENTS[id]
	v.events_seen += 1
	v.event = {"id": id, "left": float(d.time)}
	if id == "haendler": v.event.offer = _offer(v)
	v.notice = "%s! %s" % [d.label, d.text]

static func _end_event(v) -> void:
	var d: Dictionary = Content.EVENTS[v.event.id]
	v.event = {}
	v.event_wait = EVENT_GAP
	if d.has("gift"):
		v.receive(d.gift, true)
		v.notice = "%s ist vorbei. %s" % [d.label, d.get("after", "")]
	else:
		v.notice = "%s ist vorbei." % d.label

## The travelling merchant sells one crate of goods at their normal price -
## the only way to buy goods, so it never becomes a money machine.
static func _offer(v) -> Dictionary:
	var l: int = v.level()
	var kinds: Array = []
	for k in Content.MERCHANT_GOODS:
		if l >= int(Content.MERCHANT_GOODS[k]): kinds.append(k)
	var key: String = kinds[(v.events_seen * 7 + l) % kinds.size()]
	var coins: int = 40 + l * 10
	var amount: int = clampi(coins / int(v.PRICES[key]), 1, 40)
	return {"key": key, "amount": amount, "coins": amount * int(v.PRICES[key])}

static func accept_offer(v) -> bool:
	var offer: Dictionary = v.event.get("offer", {})
	if offer.is_empty():
		v.notice = "Gerade ist kein Wanderhändler im Dorf."
		return false
	if int(v.resources.muenzen) < int(offer.coins):
		v.notice = "Für die Kiste fehlen %d Münzen." % (int(offer.coins) - int(v.resources.muenzen))
		return false
	if not v.has_space(offer.key, int(offer.amount)):
		v.notice = "Im Lager ist kein Platz für %d %s." % [offer.amount, v.NAMES[offer.key]]
		return false
	v.resources.muenzen -= int(offer.coins)
	v.receive({offer.key: int(offer.amount)}, true)
	v.event.erase("offer")
	v.notice = "Gekauft: %d %s für %d Münzen." % [offer.amount, v.NAMES[offer.key], offer.coins]
	return true

static func event_text(v) -> String:
	if v.event.is_empty(): return ""
	var d: Dictionary = Content.EVENTS[v.event.id]
	var text := "%s (noch %d s): %s" % [d.label, ceili(float(v.event.left)), d.text]
	var offer: Dictionary = v.event.get("offer", {})
	if not offer.is_empty(): text += "\nAngebot: %d %s für %d Münzen." % [offer.amount, v.NAMES[offer.key], offer.coins]
	return text

## Counts mine and fishing trips; rare finds follow this saved counter
## instead of chance, so loading never changes the outcome.
static func next_trip(v, key: String) -> int:
	v.trips[key] = int(v.trips.get(key, 0)) + 1
	return int(v.trips[key])

# ------------------------------------------------------------- chronicle

static func award_progress(v, a: Dictionary) -> Array:
	match a.kind:
		"all":
			var have := 0
			for k in a.goods:
				if int(v.produced.get(k, 0)) > 0: have += 1
			return [have, a.goods.size()]
		"produced": return [mini(int(v.produced.get(a.key, 0)), int(a.goal)), int(a.goal)]
		"level": return [mini(v.level(), int(a.goal)), int(a.goal)]
		"population": return [mini(v.population(), int(a.goal)), int(a.goal)]
		"wishes": return [mini(int(v.wishes_done), int(a.goal)), int(a.goal)]
		"research": return [mini(v.research.size(), int(a.goal)), int(a.goal)]
		"minigames": return [mini(int(v.minigames), int(a.goal)), int(a.goal)]
		"specialists":
			var built := 0
			for kind in v.SPECIAL_HOUSES:
				if v.count(kind) > 0: built += 1
			return [built, v.SPECIAL_HOUSES.size()]
	return [0, 1]

static func check_awards(v) -> void:
	for a in Content.AWARDS:
		if v.awards.has(a.id): continue
		var p := award_progress(v, a)
		if p[0] < p[1]: continue
		v.awards[a.id] = true
		v.resources.muenzen += Content.AWARD_COINS
		v.xp += Content.AWARD_XP
		v.notice = "Auszeichnung: %s! +%d Münzen, +%d Erfahrung" % [a.title, Content.AWARD_COINS, Content.AWARD_XP]

## Village reputation in stars (0-5) from the share of awards earned.
static func stars(v) -> int:
	return int(floor(5.0 * v.awards.size() / float(Content.AWARDS.size())))

# ------------------------------------------------------------- mini-games

## Why a mini-game cannot start ("" = possible).
static func minigame_issue(v, kind: String) -> String:
	if not Content.MINIGAMES.has(kind): return "Unbekannt."
	var d: Dictionary = Content.MINIGAMES[kind]
	if v.count(d.building) == 0: return "Braucht: %s." % v.DEFS[d.building].label
	if float(v.mini_time.get(kind, 0.0)) > 0.001: return "Wieder möglich in %d Sekunden." % ceili(float(v.mini_time[kind]))
	return ""

## Pays a finished mini-game. score 0..1; a perfect game adds the bonus.
static func minigame_reward(v, kind: String, score: float) -> Dictionary:
	if minigame_issue(v, kind) != "": return {}
	var d: Dictionary = Content.MINIGAMES[kind]
	score = clampf(score, 0.0, 1.0)
	var goods := {}
	var amount := roundi(int(d.max) * score)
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
	return {"research": v.research.keys(), "master": v.master.duplicate(), "event": v.event.duplicate(true), "event_wait": v.event_wait, "events_seen": v.events_seen, "awards": v.awards.keys(), "minigames": v.minigames, "trips": v.trips.duplicate()}

## Restores progress. Unknown or invalid entries are dropped instead of
## rejecting the whole village (older saves simply have no progress).
static func restore(v, data: Variant) -> void:
	v.research = {}
	v.master = {}
	v.event = {}
	v.awards = {}
	v.event_wait = 300.0
	v.events_seen = 0
	v.minigames = 0
	v.mini_time = {}
	v.trips = {}
	if data is Dictionary:
		var trips: Variant = data.get("trips", {})
		if trips is Dictionary:
			for key in ["mine", "fish"]:
				if _number(trips.get(key), 0, 1000000000): v.trips[key] = int(trips[key])
		for id in data.get("research", []) if data.get("research", []) is Array else []:
			if Content.RESEARCH.has(str(id)): v.research[str(id)] = true
		var levels: Variant = data.get("master", {})
		if levels is Dictionary:
			for branch in levels:
				if Content.MASTER.has(str(branch)) and _number(levels[branch], 0, 100000): v.master[str(branch)] = int(levels[branch])
		for id in data.get("awards", []) if data.get("awards", []) is Array else []:
			for a in Content.AWARDS:
				if a.id == str(id): v.awards[a.id] = true
		if _number(data.get("event_wait"), 0, 100000): v.event_wait = float(data.event_wait)
		if _number(data.get("events_seen"), 0, 100000000): v.events_seen = int(data.events_seen)
		if _number(data.get("minigames"), 0, 100000000): v.minigames = int(data.minigames)
		var e: Variant = data.get("event", {})
		if e is Dictionary and Content.EVENTS.has(str(e.get("id", ""))) and _number(e.get("left"), 0, 100000):
			v.event = {"id": str(e.id), "left": float(e.left)}
			var o: Variant = e.get("offer", {})
			if o is Dictionary and v.PRICES.has(str(o.get("key", ""))) and _number(o.get("amount"), 1, 1000) and _number(o.get("coins"), 0, 1000000):
				v.event.offer = {"key": str(o.key), "amount": int(o.amount), "coins": int(o.coins)}
	refresh(v)

static func _number(value: Variant, low: float, high: float) -> bool:
	return (value is float or value is int) and is_finite(float(value)) and value >= low and value <= high
