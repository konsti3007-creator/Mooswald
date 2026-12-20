extends RefCounted
## Requests of single woodlings and the friendship they bring (pure model,
## deterministic, headless testable).
##
## Up to three woodlings ask for something at the same time. There is no
## time limit and no penalty; only what the village can already do is asked.
## Interface for the rest of the game:
##   step(v, dt)         new requests, finished decorations, houses gone
##   of(v, rid)          request of a woodling ({} = none)
##   text(f), task(f), progress(v, f)  words and progress for the windows
##   take(), drop()      accept; "another time" (or give up), free of charge
##   give(v, f)          hands over the goods
##   found(v, f)         the lost thing was clicked on the map
##   note(v, kind, key)  a crop was harvested, a mini-game won, a fish landed
##   hearts(v, rid), pace(v, rid)  friendship and what it does for the work
## State: v.favors (one row per request, at most one per woodling),
## v.hearts (rid -> 0..5), v.gifts, v.favor_count, v.favor_wait.

const Content = preload("res://scripts/data/content.gd")

const KINDS := ["bringen", "suchen", "verschoenern", "ernten", "minispiel"]
const MOST := 3
const PAUSE := 75.0     # seconds until the next woodling asks
const NEAR := 3         # cells between the house and a new decoration
const FULL := 5         # hearts
const IN_FRONT := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 3)]
const ZEAL := 3         # from here on friends work faster

static func step(v, dt: float) -> void:
	v.favor_wait -= dt
	var second := int(v.elapsed) != int(v.elapsed - dt)
	if not second: return
	for f in v.favors.duplicate():
		var r := _resident(v, f.rid)
		if r.is_empty():
			v.favors.erase(f)
			continue
		# Somebody built over the lost thing: it turns up elsewhere.
		if f.kind == "suchen" and not _free(v, Vector2i(f.cell[0], f.cell[1])):
			var c := _hiding_place(v, r)
			if c.x >= 0: f.cell = [c.x, c.y]
		if f.taken and f.kind == "verschoenern" and progress(v, f)[0] >= f.goal: _finish(v, f)
	if v.favor_wait <= 0.0 and v.favors.size() < MOST and v.level() >= 2:
		v.favor_wait = PAUSE
		_ask(v)

static func of(v, rid: int) -> Dictionary:
	for f in v.favors: if f.rid == rid: return f
	return {}

static func hearts(v, rid: int) -> int:
	return int(v.hearts.get(rid, 0))

static func pace(v, rid: int) -> float:
	return 1.1 if hearts(v, rid) >= ZEAL else 1.0

# ------------------------------------------------------------- asking

static func _roll(v, salt: int, n: int) -> int:
	return absi(hash([v.favor_count, salt])) % n

static func _ask(v) -> void:
	v.favor_count += 1
	var known := {}
	for f in v.favors: known[f.rid] = true
	var all: Array = v.residents.filter(func(r): return not r.trapped and not known.has(r.id) and r.id != v.favor_last)
	# Half of the time somebody comes back who is on the way to being a friend.
	var friends: Array = all.filter(func(r): return hearts(v, r.id) > 0 and hearts(v, r.id) < FULL)
	if not friends.is_empty() and _roll(v, 1, 2) == 0: all = friends
	if all.is_empty(): return
	var f := make(v, all[_roll(v, 2, all.size())])
	if not f.is_empty(): v.favors.append(f)

## Request of one woodling that the village can fulfil today; {} if there is none.
static func make(v, r: Dictionary) -> Dictionary:
	var options := {}
	for kind in KINDS:
		var list := _options(v, r, kind)
		if not list.is_empty(): options[kind] = list
	# Not the same kind twice at a time, if there is a choice.
	var kinds: Array = options.keys().filter(func(k): return not v.favors.any(func(f): return f.kind == k))
	if kinds.is_empty(): kinds = options.keys()
	if kinds.is_empty(): return {}
	var kind: String = kinds[_roll(v, 3, kinds.size())]
	var list: Array = options[kind]
	# What belongs to the own work comes up more often.
	var own: Array = list.filter(func(key): return _fits_job(v, r, kind, key))
	if not own.is_empty() and _roll(v, 4, 2) == 0: list = own
	var f := {"rid": r.id, "kind": kind, "key": list[_roll(v, 5, list.size())], "goal": 1, "done": 0, "since": 0, "taken": false}
	var l: int = v.level()
	f.coins = 20 + l * 6
	f.xp = 20 + l * 5
	match kind:
		"bringen":
			f.goal = _amount(v, f.key)
			f.coins += f.goal * int(v.PRICES.get(f.key, 1))
		"suchen":
			var c := _hiding_place(v, r)
			f.cell = [c.x, c.y]
		"minispiel":
			if f.key == "angeln": f.goal = 3
	return f

static func _amount(v, good: String) -> int:
	return mini(ceili(Content.FAVOR_GOODS[good][0] * (1.0 + v.level() * 0.04)), v.capacity(good) / 2)

static func _options(v, r: Dictionary, kind: String) -> Array:
	match kind:
		"bringen":
			var can := reachable(v)
			return Content.FAVOR_GOODS.keys().filter(func(k): return can.has(k) or int(v.resources[k]) >= _amount(v, k))
		"suchen":
			return Content.FAVOR_LOST.keys() if _hiding_place(v, r).x >= 0 else []
		"verschoenern":
			var can := reachable(v)
			return Content.FAVOR_DECO.keys().filter(func(k):
				if v.level() < v.DEFS[k].level or not v.DEFS[k].cost.keys().all(func(g): return can.has(g) or int(v.resources[g]) >= int(v.DEFS[k].cost[g])): return false
				return _around(v, r).any(func(c): return v.can_place(c, k)))
		"ernten":
			return v.CROPS.keys().filter(func(k): return v.level() >= v.CROPS[k].level) if v.count("Feld") > 0 else []
		"minispiel":
			var list: Array = []
			for game in Content.MINIGAMES:
				if not Content.MINIGAMES[game].buildings.any(func(b): return v.count(b) > 0): continue
				list.append(game)
				if game == "angeln":
					for fish in ["forelle", "hecht"]: if v.season() in Content.FISH[fish].seasons: list.append(fish)
			return list
	return []

static func _fits_job(v, r: Dictionary, kind: String, key: String) -> bool:
	var b: Dictionary = v.building_by_id(r.job)
	if b.is_empty(): return kind == "ernten"
	var d: Dictionary = v.DEFS[b.type]
	if kind == "bringen": return d.get("gather", "") == key or d.get("output", {}).has(key) or d.get("input", {}).has(key)
	if kind == "minispiel": return b.type in Content.MINIGAMES.get("angeln" if key in ["forelle", "hecht"] else key, {}).get("buildings", [])
	return false

## Every good the village can make right now, with the season and the
## buildings it has. Wood, stone, food and coins come from a walk in the forest.
static func reachable(v) -> Dictionary:
	var can := {"holz": true, "stein": true, "nahrung": true, "muenzen": true}
	var kinds := {}
	for b in v.buildings.values(): if not b.paused: kinds[b.type] = true
	if v.season() in [0, 2] and kinds.has("Wildbaum"): can.pilze = true  # after the rain
	var before := 0
	while can.size() > before:
		before = can.size()
		for kind in kinds:
			var d: Dictionary = v.DEFS[kind]
			if d.has("gather"): can[d.gather] = true
			if kind == "Angler": can.merge({"forelle": true, "hecht": true})
			if kind == "Feld":
				for crop in v.CROPS.values(): if v.level() >= crop.level: can.merge(_keys(crop.harvest))
			elif d.has("harvest") and not (d.has("tree") and v.season() == 3): can.merge(_keys(d.harvest))
			if d.has("output"):
				var need: Array = d.get("any", d.input.keys())
				if (need.any(func(g): return can.has(g)) if d.has("any") else need.all(func(g): return can.has(g))): can.merge(_keys(d.output))
	return can

static func _keys(goods: Dictionary) -> Dictionary:
	var out := {}
	for k in goods: out[k] = true
	return out

static func _resident(v, rid: int) -> Dictionary:
	for r in v.residents: if r.id == rid: return r
	return {}

static func _around(v, r: Dictionary) -> Array:
	var a: Vector2i = v.anchor_of(r.home)
	var list: Array = []
	if a.x < 0: return list
	var size: Vector2i = v.DEFS[v.buildings[a].type].size
	for y in range(-NEAR, size.y + NEAR):
		for x in range(-NEAR, size.x + NEAR): list.append(a + Vector2i(x, y))
	return list

static func _free(v, c: Vector2i) -> bool:
	return v.walkable(c) and not v.occupied.has(c)

## Free meadow within a short walk of the house.
static func _hiding_place(v, r: Dictionary) -> Vector2i:
	var a: Vector2i = v.anchor_of(r.home)
	var hidden := Vector2i(-1, -1)
	for i in range(80):
		var c := a + Vector2i(_roll(v, 100 + i * 2, 17) - 8, _roll(v, 101 + i * 2, 17) - 8)
		if not _free(v, c) or Vector2(c - a).length() <= 3.0: continue
		# Rather not behind a house or a tree.
		if not IN_FRONT.any(func(d): return v.occupied.has(c + d)): return c
		hidden = c
	return hidden

# ------------------------------------------------------------- words

static func text(f: Dictionary) -> String:
	match f.kind:
		"bringen": return Content.FAVOR_GOODS[f.key][1] % f.goal
		"suchen": return Content.FAVOR_LOST[f.key]
		"verschoenern": return Content.FAVOR_DECO[f.key]
		"ernten": return Content.FAVOR_HARVEST % Content.CROPS[f.key].label
	return Content.FAVOR_GAMES[f.key]

## What the player has to do, in one line.
static func task(f: Dictionary) -> String:
	match f.kind:
		"bringen": return "%d %s aus dem Lager geben" % [f.goal, Content.NAMES[f.key]]
		"suchen": return "%s: das Glitzern in der Nähe des Hauses finden und anklicken" % f.key
		"verschoenern": return "%s neu bauen, höchstens %d Felder vom Haus entfernt" % [Content.DEFS[f.key].label, NEAR]
		"ernten": return "%s auf einem Beet säen und ernten" % Content.CROPS[f.key].label
	if f.key == "angeln": return "Beim Angeln drei Fische fangen"
	if f.key in ["forelle", "hecht"]: return "Beim Angeln fangen: %s" % Content.FISH[f.key].label
	return "Minispiel %s: mindestens zwei Sterne" % Content.MINIGAMES[f.key].label

static func progress(v, f: Dictionary) -> Array:
	match f.kind:
		"bringen": return [mini(int(v.resources[f.key]), f.goal), f.goal]
		"verschoenern":
			if not f.taken: return [0, f.goal]
			var cells := _around(v, _resident(v, f.rid))
			var n := 0
			for b in v.buildings.values(): if b.type == f.key and b.id >= f.since and v.anchor_of(b.id) in cells: n += 1
			return [mini(n, f.goal), f.goal]
	return [mini(f.done, f.goal), f.goal]

# ------------------------------------------------------------- doing

static func take(v, f: Dictionary) -> void:
	f.taken = true
	f.since = v.next_id

## "Another time", before or after accepting. Somebody else asks next.
static func drop(v, f: Dictionary) -> void:
	v.favors.erase(f)
	v.favor_last = f.rid
	v.favor_wait = PAUSE

static func give(v, f: Dictionary) -> bool:
	var goods := {f.key: f.goal}
	if f.kind != "bringen" or not v.favors.has(f) or not v.afford(goods): return false
	v.exchange(goods, -1)
	_finish(v, f)
	return true

static func found(v, f: Dictionary) -> void:
	if f.kind == "suchen" and f.taken and v.favors.has(f): _finish(v, f)

static func note(v, kind: String, key: String) -> void:
	for f in v.favors.duplicate():
		if not f.taken or f.kind != kind or f.key != key: continue
		f.done += 1
		if f.done >= f.goal: _finish(v, f)

static func _finish(v, f: Dictionary) -> void:
	v.favors.erase(f)
	v.favor_last = f.rid
	v.resources.muenzen += f.coins
	v.xp += f.xp
	var before := hearts(v, f.rid)
	v.hearts[f.rid] = mini(FULL, before + 1)
	var more := ""
	if before + 1 == ZEAL: more = " Aus Freude wird ab jetzt 10 % schneller gearbeitet."
	if before + 1 == FULL:
		v.gifts += 1
		more = " Zum Dank gibt es einen Herzbaum: Er liegt im Baumenü unter Natur."
	v.notice = "Danke, das ist lieb von dir! +%d Münzen, +%d Erfahrung, Freundschaft %d von %d.%s" % [f.coins, f.xp, hearts(v, f.rid), FULL, more]
	v.events.append({"type": "friend", "rid": f.rid, "x": float(_resident(v, f.rid).get("x", 0.0)), "y": float(_resident(v, f.rid).get("y", 0.0))})

# ------------------------------------------------------------- persistence

static func serialize(v) -> Dictionary:
	var friends := {}
	for rid in v.hearts: friends[str(rid)] = v.hearts[rid]
	return {"open": v.favors.duplicate(true), "hearts": friends, "gifts": v.gifts, "count": v.favor_count, "wait": v.favor_wait, "last": v.favor_last}

## Invalid rows are dropped instead of rejecting the village; older saves
## start without requests and friends.
static func restore(v, data: Variant) -> void:
	v.favors = []
	v.hearts = {}
	v.gifts = 0
	v.favor_count = 0
	v.favor_wait = PAUSE
	v.favor_last = -1
	if not data is Dictionary: return
	if _number(data.get("gifts"), 0, 100000): v.gifts = int(data.gifts)
	if _number(data.get("count"), 0, 1000000000): v.favor_count = int(data.count)
	if _number(data.get("wait"), -1000000, PAUSE): v.favor_wait = float(data.wait)
	if _number(data.get("last"), -1, 1000000000): v.favor_last = int(data.last)
	var friends: Variant = data.get("hearts")
	if friends is Dictionary:
		for r in v.residents:
			if _number(friends.get(str(r.id)), 1, FULL): v.hearts[r.id] = int(friends[str(r.id)])
	var open: Variant = data.get("open")
	if not open is Array: return
	for row in open:
		if not row is Dictionary or v.favors.size() >= MOST or not _number(row.get("rid"), 0, 1000000000): continue
		var kind := str(row.get("kind", ""))
		var key := str(row.get("key", ""))
		var keys: Dictionary = {"bringen": Content.FAVOR_GOODS, "suchen": Content.FAVOR_LOST, "verschoenern": Content.FAVOR_DECO, "ernten": Content.CROPS, "minispiel": Content.FAVOR_GAMES}.get(kind, {})
		if not keys.has(key) or _resident(v, int(row.rid)).is_empty() or not of(v, int(row.rid)).is_empty(): continue
		if not _number(row.get("goal"), 1, 100000) or not _number(row.get("done"), 0, 100000) or not _number(row.get("since"), 0, 100000000) or not _number(row.get("coins"), 0, 1000000) or not _number(row.get("xp"), 0, 1000000): continue
		var f := {"rid": int(row.rid), "kind": kind, "key": key, "goal": int(row.goal), "done": int(row.done), "since": int(row.since), "taken": row.get("taken") == true, "coins": int(row.coins), "xp": int(row.xp)}
		if kind == "suchen":
			var cell: Variant = row.get("cell")
			if not cell is Array or cell.size() != 2 or not _number(cell[0], 0, v.SIZE.x - 1) or not _number(cell[1], 0, v.SIZE.y - 1): continue
			f.cell = [int(cell[0]), int(cell[1])]
		v.favors.append(f)

static func _number(value: Variant, low: float, high: float) -> bool:
	return (value is float or value is int) and is_finite(float(value)) and value >= low and value <= high
