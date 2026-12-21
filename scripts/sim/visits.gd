extends RefCounted
## Visitors from befriended villages (from two hearts on): they come in over the
## edge of the land, look around for half a village day and go home again. One
## every other day, two on feast days, never more than two at a time.
## A visitor (walker "besuch") carries: from (village), face, want ("geschenk",
## "kauf", "schauen", "neues"), good, amount, sight (building id), until
## (elapsed), exit [x, y], done (its matter is settled), talks.

const Content = preload("res://scripts/data/content.gd")
const Data = preload("res://scripts/data/stories.gd")
const Walkers = preload("res://scripts/sim/walkers.gd")
const Neighbors = preload("res://scripts/sim/neighbors.gd")
const Stories = preload("res://scripts/sim/stories.gd")
const Feasts = preload("res://scripts/sim/feasts.gd")
const Weather = preload("res://scripts/sim/weather.gd")
const Nav = preload("res://scripts/sim/navigation.gd")
const DAY := 240.0
const HEARTS := 2
const MOST := 2
const COMES := 30.0   # second of the day
const STAYS := 120.0
const PRICE := 1.5    # times the usual price
const WANTS := ["geschenk", "kauf", "schauen", "neues"]

static func list(v) -> Array:
	return v.walkers.filter(func(w): return w.walker == "besuch")

static func step(v, _dt: float) -> void:
	var day := int(v.elapsed / DAY)
	if v.visit_day < day and fmod(v.elapsed, DAY) >= COMES:
		v.visit_day = day
		var feast := Feasts.feast_day(v)
		if feast or day % 2 == 0 and Weather.plan(day).kind != "gewitter":
			for i in range(MOST if feast else 1): invite(v, day * 3 + i)
	for w in list(v): _guide(v, w)

## Friends in an order that changes with `salt`; {} when nobody can come.
static func invite(v, salt: int) -> Dictionary:
	var here := list(v)
	var friends: Array = Content.NEIGHBORS.filter(func(n): return Neighbors.friendship(v, n.key) >= HEARTS and not here.any(func(w): return w.from == n.key))
	if friends.is_empty() or here.size() >= MOST: return {}
	var from: String = friends[salt % friends.size()].key
	var gate := _gate(v, salt)
	if gate.x < 0: return {}
	var face: int = 6 + absi(hash([from, salt])) % 18  # 0-5 is the elder's house
	var w := Walkers.add(v, "besuch", gate, face % 5, {"from": from, "face": face, "want": "neues", "good": "", "amount": 0, "sight": -1, "done": false, "talks": 0, "exit": [gate.x, gate.y],
		"until": v.elapsed + STAYS if not Feasts.feast_day(v) else (floorf(v.elapsed / DAY)) * DAY + Feasts.EVENING[1] + 2.0})
	var n := Neighbors.data(from)
	for i in range(WANTS.size()):
		w.want = WANTS[(salt + i) % WANTS.size()]
		match w.want:
			"geschenk":
				w.good = n.offers
				w.amount = 2 + 2 * Neighbors.friendship(v, from)
			"kauf":
				var goods: Array = n.wants.keys().filter(func(g): return int(v.resources[g]) >= 5)
				if goods.is_empty(): continue
				w.good = goods[salt % goods.size()]
				w.amount = clampi(int(v.resources[w.good]) / 4, 5, 20)
			"schauen":
				var sights: Array = v.buildings.values().filter(func(b): return v.DEFS[b.type].size == Vector2i(2, 2) and b.type != "Haus" and not v.DEFS[b.type].has("special") and not v.DEFS[b.type].get("wild", false) and not v.entrances(v.anchor_of(b.id)).is_empty())
				if sights.is_empty(): continue
				w.sight = sights[salt % sights.size()].id
		break
	w.status = "Kommt aus %s zu Besuch" % n.name
	v.notice = "Besuch aus %s ist unterwegs zu euch. Sag doch Hallo!" % n.name
	return w

## A cell on the edge of the opened land with a way to the village centre.
static func _gate(v, salt: int) -> Vector2i:
	var cells: Array = Feasts.cells(v)
	if cells.is_empty(): return Vector2i(-1, -1)
	var mid: Vector2i = cells[0]
	var edge: Array = []
	for y in range(v.SIZE.y):
		for x in range(v.SIZE.x):
			var c := Vector2i(x, y)
			if not v.walkable(c) or not [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT].any(func(d): return not v.unlocked(c + d)): continue
			if Nav.reachable(v, mid, c): edge.append(c)
	if edge.is_empty(): return Vector2i(-1, -1)
	edge.sort_custom(func(a, b): return a.distance_squared_to(mid) < b.distance_squared_to(mid))
	return edge[absi(hash([salt, 5])) % maxi(1, edge.size() / 3)]

static func _guide(v, w: Dictionary) -> void:
	if v.elapsed >= float(w.until):
		var out := Vector2(w.exit[0], w.exit[1])
		# Home at the edge, or nobody finds the way out any more.
		if Vector2(w.x, w.y).distance_to(out) < 0.1 or v.elapsed > float(w.until) + 90.0 or not Nav.reachable(v, Walkers.cell(w), Vector2i(out)):
			Walkers.remove(v, w)
			return
		if w.goal.is_empty() or w.goal[0] != out.x or w.goal[1] != out.y:
			w.status = "Macht sich auf den Heimweg"
			Walkers.send(w, out, 0.0)
		return
	if Feasts.gathering(v):
		var spot := Feasts.spot(v, v.residents.size() + int(w.id) % 2)
		if not spot.is_empty() and w.status != "Feiert mit" and Nav.reachable(v, Walkers.cell(w), spot[0]):
			w.status = "Feiert mit"
			Walkers.send(w, spot[1], 60.0, "dance" if int(w.id) % 2 == 0 else "clap")
		return
	if not Walkers.idle(w): return
	var place: Array = Feasts.cells(v)
	if place.is_empty(): return
	var salt := hash([w.id, int(v.elapsed)])
	var sight: Vector2i = v.anchor_of(int(w.sight))
	if not w.done and sight.x >= 0 and w.fails == 0:
		var doors: Array = v.entrances(sight)
		if not doors.is_empty() and Vector2(doors[0]).distance_to(Vector2(w.x, w.y)) > 0.1 and Nav.reachable(v, Walkers.cell(w), doors[0]):
			w.status = "Schaut sich um: %s" % v.DEFS[v.buildings[sight].type].label
			Walkers.send(w, Vector2(doors[0]), 12.0, "look")
			return
	w.status = "Schaut sich im Dorf um"
	Walkers.send(w, Vector2(Walkers.near(v, Walkers.cell(w), place[0], 5, salt)), 4.0 + salt % 6, "look" if salt % 2 == 0 else "idle")

# ------------------------------------------------------------- talking

static func price(v, w: Dictionary) -> int:
	return ceili(float(v.PRICES[w.good]) * PRICE * int(w.amount))

## Words for the window; gifts and praise are settled by listening.
static func talk(v, w: Dictionary) -> String:
	var n: int = int(w.id) + int(w.talks)
	w.talks = int(w.talks) + 1
	if w.done: return Data.VISIT_BYE[n % 4]
	match w.want:
		"geschenk":
			w.done = true
			var got: int = v._add(w.good, int(w.amount))
			_like(v, w)
			v.notice = "Geschenk aus %s: %d %s%s." % [Neighbors.data(w.from).name, got, v.NAMES[w.good], "" if got == int(w.amount) else " (mehr passt nicht ins Lager)"]
			return Data.VISIT_GIFT[n % 3] % ("%d %s" % [w.amount, v.NAMES[w.good]])
		"kauf": return Data.VISIT_BUY[n % 3] % ("%d %s" % [w.amount, v.NAMES[w.good]])
		"schauen":
			var b: Dictionary = v.building_by_id(int(w.sight))
			if not b.is_empty():
				w.done = true
				_like(v, w)
				v.notice = "%s macht euch in %s berühmt." % [v.DEFS[b.type].label, Neighbors.data(w.from).name]
				return Data.VISIT_SEE[n % 3] % ("„%s“" % v.DEFS[b.type].label)
	w.done = true
	_like(v, w)
	return Data.NEWS[w.from][[0, 0, 1, 1, 1, 2][int(Stories.row(v, w.from).done)]]

## The visitor buys; false if the goods are gone.
static func sell(v, w: Dictionary) -> bool:
	if w.done or w.want != "kauf" or int(v.resources[w.good]) < int(w.amount): return false
	v.resources[w.good] -= int(w.amount)
	v.resources.muenzen += price(v, w)
	w.done = true
	_like(v, w)
	v.notice = "%d %s an den Besuch verkauft: +%d Münzen." % [w.amount, v.NAMES[w.good], price(v, w)]
	return true

static func _like(v, w: Dictionary) -> void:
	v.relations[w.from] = int(v.relations.get(w.from, 0)) + 5
	v.xp += 10 + 2 * v.level()

## After loading: visitors with nonsense in their pockets go.
static func check(v) -> void:
	for w in list(v):
		var number := func(k: String) -> bool: return (w.get(k) is int or w.get(k) is float) and is_finite(float(w[k]))
		var ok: bool = Content.NEIGHBOR_VILLAGES.has(str(w.get("from", ""))) and str(w.get("want", "")) in WANTS and ["face", "amount", "sight", "until", "talks"].all(number) and w.get("exit") is Array and w.exit.size() == 2 and w.exit.all(func(x): return (x is int or x is float) and is_finite(float(x)))
		if ok and w.want in ["geschenk", "kauf"]: ok = v.PRICES.has(str(w.good)) and int(w.amount) in range(1, 101)
		if not ok or float(w.until) > v.elapsed + DAY:
			Walkers.remove(v, w)
			continue
		for k in ["face", "amount", "sight", "talks"]: w[k] = int(w[k])
		w.done = w.get("done") == true
