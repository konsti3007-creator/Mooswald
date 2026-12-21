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
const DAY := 240.0
const LEVEL := 3
const EVENING := [110.0, 150.0]  # 18 to 22 o'clock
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
	if v.feast_cells.get("revision", -1) == v.revision: return v.feast_cells.list
	var list: Array = []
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
	v.feast_cells = {"revision": v.revision, "list": list}
	return list

## Standing place of the n-th guest, two on each cell when it gets crowded;
## [] when there is none.
static func spot(v, n: int) -> Array:
	var list := cells(v)
	var two: bool = v.residents.size() >= list.size()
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
