extends RefCounted
## Feasts of the seasons (pure model): one on the middle day of every season.
## The day before brings a wish; fulfilled it makes the feast a big one and
## gives a decoration. In the evening everybody comes to the village centre.
## Tables: Content.FEASTS. State: v.feast {day, need, big}, v.feast_count
## (season -> big feasts), v.feast_gifts (decoration -> not yet placed).

const Content = preload("res://scripts/data/content.gd")
const Terrain = preload("res://scripts/sim/terrain.gd")
const Favors = preload("res://scripts/sim/favors.gd")
const Progress = preload("res://scripts/sim/progress.gd")
const Nav = preload("res://scripts/sim/navigation.gd")
const DAY := 240.0
const LEVEL := 3
const EVENING := [110.0, 150.0]  # 18 to 22 o'clock
const PARADE := 122.0            # the procession of lights starts
const PARADERS := 40             # more would only stand in each other's way
const ROUTE := 20.0              # cells, about as far as they get
const REACH := 8                 # cells around the centre where people stand

static func info(v) -> Dictionary:
	return Content.FEASTS[v.season()]

static func feast_day(v) -> bool:
	return int(v.elapsed / DAY) % 3 == 1 and v.guest == "" and v.xp >= v.xp_for_level(LEVEL)

## Is the feast of this season (0 spring .. 3 winter) today?
static func on(v, season: int) -> bool:
	return v.season() == season and feast_day(v)

static func gathering(v) -> bool:
	var t: float = fmod(v.elapsed, DAY)
	return t >= EVENING[0] and t < EVENING[1] and feast_day(v)

static func big(v) -> bool:
	return v.feast.get("big", false)

# ------------------------------------------------------------- the wish

## Beginning of a village day.
static func day_begin(v) -> void:
	var day := int(v.elapsed / DAY)
	if v.level() < LEVEL: return
	if day % 3 == 2: v.feast = {}
	elif day % 3 == 0:
		_announce(v, day + 1)
		v.notice = "Morgen ist %s! Festwunsch: %s (Reiter Aufträge)." % [info(v).label, wish_text(v)]
	else:
		if v.feast.get("day", -1) != day: _announce(v, day)
		v.notice = "Heute ist %s! %s Am Abend kommen alle zum Platz." % [info(v).label, info(v).effect]

## Only what the village can make; smaller villages give less.
static func _announce(v, day: int) -> void:
	var can := Favors.reachable(v)
	var share := clampf(v.population() / 20.0, 0.3, 1.0)
	var need: Array = []
	for row in Content.FEASTS[(day / 3) % 4].wish:
		var goods: Array = row[0].filter(func(g): return can.has(g))
		if row.size() > 2:
			# Several different goods of the same list, the fullest stores first.
			goods.sort_custom(func(a, b): return int(v.resources[a]) > int(v.resources[b]))
			for g in goods.slice(0, row[2]): need.append({"goods": [g], "amount": ceili(row[1] * share), "got": 0})
		elif not goods.is_empty(): need.append({"goods": goods, "amount": ceili(row[1] * share), "got": 0})
	v.feast = {"day": day, "need": need, "big": false}

static func flowers(v) -> int:
	var n := 0
	for b in v.buildings.values():
		if b.type in ["Blumenbeet", "Strauch"] or v.DEFS[b.type].has("tree"): n += 1
	return n

static func done(v) -> bool:
	if v.feast.is_empty(): return false
	if info(v).has("flowers"): return flowers(v) >= int(info(v).flowers)
	return v.feast.need.all(func(n): return int(n.got) >= int(n.amount))

static func wish_text(v) -> String:
	if v.feast.is_empty(): return ""
	if info(v).has("flowers"): return "%d Blumenbeete, Sträucher oder Obstbäume im Dorf (%d stehen)" % [info(v).flowers, flowers(v)]
	var parts: Array[String] = []
	for n in v.feast.need: parts.append("%s %d/%d" % [" oder ".join(n.goods.map(func(g): return v.NAMES[g])), n.got, n.amount])
	return ", ".join(parts)

static func can_give(v) -> bool:
	if v.feast.is_empty() or big(v): return false
	return v.feast.need.any(func(n): return int(n.got) < int(n.amount) and n.goods.any(func(g): return int(v.resources[g]) > 0))

## Hands over what the store holds; the rest can follow until the evening.
static func give(v) -> void:
	if v.feast.is_empty() or big(v): return
	for n in v.feast.need:
		for g in n.goods:
			var part := mini(int(n.amount) - int(n.got), int(v.resources[g]))
			v.resources[g] -= part
			n.got = int(n.got) + part
	v.notice = "Für das Fest abgegeben. Es fehlt noch: %s." % wish_text(v)
	check(v)

## Makes the feast big as soon as the wish is fulfilled.
static func check(v, anyway := false) -> void:
	if v.feast.is_empty() or big(v) or not (done(v) or anyway): return
	var f := info(v)
	var pages := Progress._pages(v)
	v.feast.big = true
	v.feast_count[v.season()] = int(v.feast_count.get(v.season(), 0)) + 1
	v.feast_gifts[f.gift] = int(v.feast_gifts.get(f.gift, 0)) + 1
	var xp: int = 60 + 10 * v.level()
	v.xp += xp
	v.notice = "Großes Fest: %s! +%d Erfahrung, Geschenk: %s (Baumenü, Natur)." % [f.short, xp, v.DEFS[f.gift].label]
	Progress._announce(v, pages)

# ------------------------------------------------------------- the place

## Where the village meets: centre, well, town hall, fountain, oldest house.
static func place(v) -> Vector2i:
	if v.centre().x >= 0: return v.centre()
	for kind in ["Dorfbrunnen", "Rathaus", "Brunnen", "Haus"]:
		var best := Vector2i(-1, -1)
		for c in v.buildings:
			if v.buildings[c].type == kind and (best.x < 0 or v.buildings[c].id < v.buildings[best].id): best = c
		if best.x >= 0: return best
	return Vector2i(-1, -1)

## Free cells around the place, nearest first. The first one carries the
## symbol of the feast, the others the guests. Worked out once per change.
static func cells(v) -> Array:
	if v.feast_cells.get("revision", -1) == v.revision and v.feast_cells.season == v.season(): return v.feast_cells.list
	var list: Array = []
	var table: Array = []
	var seats: Array = []
	var at := place(v)
	if at.x >= 0:
		var mid: Vector2 = Vector2(at) + Vector2(v.DEFS[v.buildings[at].type].size - Vector2i.ONE) * 0.5
		for y in range(-REACH, REACH + 2):
			for x in range(-REACH, REACH + 2):
				var c := at + Vector2i(x, y)
				if v.walkable(c) and not Terrain.pond(v, c): list.append(c)
		# The front counts as nearer, so trees and roofs hide nobody.
		var score := func(c: Vector2i) -> float: return Vector2(c).distance_to(mid) - 0.12 * (c.x + c.y - mid.x - mid.y) + (c.x * 7 + c.y * 13) % 5 * 0.01
		list.sort_custom(func(a, b): return score.call(a) < score.call(b))
		for i in range(list.size()):
			if v.has_road(list[i]) or Vector2(list[i]).distance_to(mid) < 1.6: continue
			list.push_front(list.pop_at(i))
			break
		# A ring stays free around the symbol.
		if not list.is_empty():
			var symbol: Vector2i = list[0]
			list = [symbol] + list.slice(1).filter(func(c): return maxi(absi(c.x - symbol.x), absi(c.y - symbol.y)) > 1)
			if v.season() == 2:
				for c in list.slice(1):
					var places := _seats(v, c, symbol)
					if places.is_empty(): continue
					table = [Vector2(c)]
					seats = places
					var used := {c: true, c + Vector2i(0, -1): true, c + Vector2i(0, 1): true}
					for s in seats: used[s[0]] = true
					list = list.filter(func(o): return not used.has(o))
					break
	v.feast_cells = {"revision": v.revision, "season": v.season(), "list": list, "table": table, "seats": seats, "route": _route(v, at) if at.x >= 0 and v.season() == 3 else []}
	return list

## The long table of the harvest feast stands along the y axis of the grid.
## Its seats: [cell, position, side]; [] when it does not fit here.
static func _seats(v, c: Vector2i, symbol: Vector2i) -> Array:
	for d in [Vector2i(0, -1), Vector2i.ZERO, Vector2i(0, 1)]:
		var o: Vector2i = c + d
		if not v.walkable(o) or v.has_road(o) or maxi(absi(o.x - symbol.x), absi(o.y - symbol.y)) < 2: return []
	var out: Array = []
	for i in range(5):
		for side in [-1, 1]:
			var p: Vector2 = Vector2(c) + Vector2(0.75 * side, (i - 2) * 0.5)
			var cell := Vector2i(roundi(p.x), roundi(p.y))
			if not v.walkable(cell) or Terrain.pond(v, cell): return []
			out.append([cell, p, side])
	return out

## Middle of the table, [] without one.
static func table(v) -> Array:
	cells(v)
	return v.feast_cells.table

## Doors the procession of the feast of lights passes, round the village.
static func route(v) -> Array:
	cells(v)
	return v.feast_cells.route

static func _route(v, at: Vector2i) -> Array:
	var from := at
	for d in [Vector2i(0, 2), Vector2i(2, 0), Vector2i(2, 2), Vector2i(-1, 0), Vector2i(0, -1)]: if v.walkable(at + d): from = at + d
	var doors: Array = []
	for c in v.buildings:
		if v.DEFS[v.buildings[c].type].size != Vector2i(2, 2) or c == at or Vector2(c - at).length() > 10.0: continue
		var free: Array = v.entrances(c)
		free.sort_custom(func(a, b): return a.x + a.y > b.x + b.y)  # in front, where they are seen
		if not free.is_empty() and Nav.reachable(v, from, free[0]): doors.append(free[0])
	doors.sort_custom(func(a, b): return Vector2(a - at).angle() < Vector2(b - at).angle())
	# Leave out the farthest door until the way is short enough.
	while doors.size() > 0:
		var length := 0.0
		var last := from
		for d in doors + [from]:
			length += Vector2(d - last).length()
			last = d
		if length <= ROUTE: break
		var far := 0
		for i in range(doors.size()): if Vector2(doors[i] - at).length() > Vector2(doors[far] - at).length(): far = i
		doors.remove_at(far)
	return doors + [from] if doors.size() >= 2 else []

## Has the n-th of the procession to start by now? Two walk side by side.
static func marches(v, n: int) -> bool:
	if not on(v, 3) or not gathering(v) or n >= PARADERS or route(v).is_empty(): return false
	return fmod(v.elapsed, DAY) >= PARADE + n / 2 * 0.7

## Standing place of the n-th guest, two on each cell when it gets crowded;
## [] when there is none.
static func spot(v, n: int) -> Array:
	var list := cells(v)
	var seats: Array = v.feast_cells.seats
	if n < seats.size(): return seats[n]
	n -= seats.size()
	var two: bool = v.residents.size() - seats.size() >= list.size()
	var i := 1 + (n / 2 if two else n)
	if i >= list.size(): return []
	var off := Vector2(0.24, -0.24) * (1.0 if n % 2 == 0 else -1.0) if two else Vector2(n * 37 % 11 - 5, n * 53 % 11 - 5) * 0.05
	return [list[i], Vector2(list[i]) + off]

# ------------------------------------------------------------- save

static func serialize(v) -> Dictionary:
	return {"now": v.feast.duplicate(true), "count": v.feast_count.duplicate(), "gifts": v.feast_gifts.duplicate()}

static func _whole(x: Variant, high: int) -> int:
	return clampi(int(x), 0, high) if (x is int or x is float) and is_finite(float(x)) else 0

static func restore(v, data: Variant) -> void:
	v.feast = {}
	v.feast_count = {}
	v.feast_gifts = {}
	if data is Dictionary:
		if data.get("count") is Dictionary:
			for k in data.count: if str(k).is_valid_int() and int(str(k)) in range(4): v.feast_count[int(str(k))] = _whole(data.count[k], 10000)
		if data.get("gifts") is Dictionary:
			for k in data.gifts: if v.DEFS.has(str(k)) and v.DEFS[str(k)].has("feast"): v.feast_gifts[str(k)] = _whole(data.gifts[k], 10000)
		var f: Variant = data.get("now")
		if f is Dictionary and f.get("need") is Array and f.need.all(func(n): return n is Dictionary and n.get("goods") is Array and not n.goods.is_empty() and n.goods.all(func(g): return v.NAMES.has(g))):
			v.feast = {"day": _whole(f.get("day"), 100000000), "big": f.get("big", false) == true, "need": f.need.map(func(n): return {"goods": n.goods.duplicate(), "amount": _whole(n.get("amount"), 1000), "got": _whole(n.get("got"), 1000)})}
	# Loaded on the eve or the day of a feast by a save without it.
	var day := int(v.elapsed / DAY)
	var next := day + 1 if day % 3 == 0 else day
	if day % 3 == 2: v.feast = {}
	elif v.level() >= LEVEL and v.feast.get("day", -1) != next: _announce(v, next)
