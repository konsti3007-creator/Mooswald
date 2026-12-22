extends RefCounted
## The neighbour villages as places: builds the village the player visits, big
## orders over several days, and buying their speciality on the spot.
## Friendship and caravans stay in society.gd.
##
## A visited village is an ordinary village model with `guest` set: its
## woodlings live and work, but it has no quests, treasury or events, and it is
## never saved. It looks the same on every visit and grows with the friendship.
##
## Orders: v.orders = [{"to", "good", "amount", "given", "until" (day), "why"}]

const Content = preload("res://scripts/data/content.gd")
const BASE := 8            # houses every neighbour village has
const ORDER_LEVEL := 8
const ORDER_DAYS := 8
const MAX_ORDERS := 2
const SHOP_PRICE := 1.6    # dearer than any sale, so nothing can be made by carrying it back
const SHOP_LIMIT := 30     # pieces a village sells per day
const STOCK := 60

static func data(key: String) -> Dictionary:
	for n in Content.NEIGHBORS:
		if n.key == key: return n
	return {}

static func friendship(v, key: String) -> int:
	return mini(5, int(sqrt(float(v.relations.get(key, 0)) / 40.0)))

# ------------------------------------------------------------- the place

## Fills the empty model `m` with the neighbour village as `home` finds it today.
static func build(m, key: String, home) -> void:
	var plan: Dictionary = Content.NEIGHBOR_VILLAGES[key]
	var friends := friendship(home, key)
	m.guest = key
	m.lake = plan.water
	m.expansion = plan.land
	m.quest = m.QUESTS.size()
	m.story = 1000  # no story of their own
	m.xp = home.xp
	m.elapsed = home.elapsed
	m.last_day = int(home.elapsed / 240.0)
	var mid: Vector2i = plan.at
	# A round way leads about the middle of the village; from there a crossroads,
	# longer with every level of friendship.
	m.insert(mid, plan.centre)
	for y in range(-1, 3):
		for x in range(-1, 3):
			if m.can_place(mid + Vector2i(x, y), "Weg"): m.insert(mid + Vector2i(x, y), "Weg")
	var reach := 7 + friends
	for i in range(-reach, reach + 1):
		for c in [mid + Vector2i(i, 0), mid + Vector2i(0, i)]:
			if m.can_place(c, "Weg"): m.insert(c, "Weg")
	var count := BASE + 2 * friends
	for i in range(mini(count, plan.houses.size())):
		var at := _room(m, plan.houses[i], mid, 1)
		if at.x < 0: continue
		m.insert(at, plan.houses[i])
		if plan.houses[i] == "Haus": m.buildings[at].tier = 2 + friends / 3
	for i in range(4 + friends):
		var at := _room(m, "Feld", mid, 0)
		if at.x < 0: continue
		m.insert(at, "Feld", float(i % 5) * 0.2)
		m.buildings[at].crop = plan.crop
		m.buildings[at].next_crop = plan.crop
	for kind in ["Blumenbeet", "Laterne", "Bank", "Strauch", "Laterne", "Blumenbeet"].slice(0, 2 + friends):
		var at := _room(m, kind, mid, 0)
		if at.x >= 0: m.insert(at, kind)
	m.add_wilderness(true)
	for area in range(3, m.expansion + 1): m.add_area_nature(area)
	tend(m)
	# Everybody is already on the way when the visitor arrives.
	for i in range(250): m.tick(0.1)
	m.events.clear()
	# Everybody keeps face and name from visit to visit: house by house.
	var homes: Array = []
	for b in m.buildings.values(): if b.type == "Haus" or m.DEFS[b.type].has("special"): homes.append(b.id)
	homes.sort()
	var beds := {}
	for r in m.residents:
		beds[r.home] = int(beds.get(r.home, -1)) + 1
		r.face = homes.find(r.home) * 6 + int(beds[r.home])
		if not r.has("special"): r.variant = r.face % 5

## Free place closest to the middle, `gap` cells away from other houses.
static func _room(m, kind: String, mid: Vector2i, gap: int) -> Vector2i:
	var size: Vector2i = m.DEFS[kind].size
	var best := Vector2i(-1, -1)
	var best_d := INF
	for y in range(mid.y - 13, mid.y + 13):
		for x in range(mid.x - 13, mid.x + 13):
			var c := Vector2i(x, y)
			var d := (Vector2(c) + Vector2(size) * 0.5).distance_to(Vector2(mid) + Vector2(0.5, 0.5))
			# Small things do not crowd into the very middle.
			if size == Vector2i.ONE: d = absf(d - 4.0) + d * 0.1
			if d >= best_d or not m.can_place(c, kind) or _crowded(m, c, size, gap): continue
			best_d = d
			best = c
	return best

static func _crowded(m, c: Vector2i, size: Vector2i, gap: int) -> bool:
	if gap == 0: return false
	for y in range(c.y - gap, c.y + size.y + gap):
		for x in range(c.x - gap, c.x + size.x + gap):
			var n := Vector2i(x, y)
			if m.occupied.has(n) and not m.has_road(n): return true
	return false

## Keeps a visited village going: the stores are never empty or full, and the
## neighbours bring in their own harvest.
static func tend(m) -> void:
	for k in m.INITIAL: m.resources[k] = STOCK
	m.resources.muenzen = 1000
	for b in m.buildings.values():
		if b.progress < 1.0 or not m.DEFS[b.type].has("harvest"): continue
		b.progress = 0.0
		if b.type == "Feld": b.sown = false

# ------------------------------------------------------------- shop

static func shop_price(v, key: String, amount: int) -> int:
	return ceili(float(v.PRICES[data(key).offers]) * SHOP_PRICE * amount)

static func shop_left(v, key: String) -> int:
	var day := int(v.elapsed / 240.0)
	var sold: Array = v.bought.get(key, [day, 0])
	return SHOP_LIMIT - (int(sold[1]) if int(sold[0]) == day else 0)

static func shop_issue(v, key: String, amount: int) -> String:
	var good: String = data(key).offers
	if shop_left(v, key) < amount: return "Für heute ausverkauft."
	if int(v.resources.muenzen) < shop_price(v, key, amount): return "Es fehlen %d Münzen." % (shop_price(v, key, amount) - int(v.resources.muenzen))
	if not v.has_space(good, amount): return "Kein Platz im Lager für %s." % v.NAMES[good]
	return ""

static func buy(v, key: String, amount: int) -> bool:
	var issue := shop_issue(v, key, amount)
	if issue != "":
		v.notice = issue
		return false
	var good: String = data(key).offers
	var price := shop_price(v, key, amount)
	v.bought[key] = [int(v.elapsed / 240.0), SHOP_LIMIT - shop_left(v, key) + amount]
	v.resources.muenzen -= price
	v.resources[good] += amount
	v.notice = "In %s gekauft: %d %s für %d Münzen." % [data(key).name, amount, v.NAMES[good], price]
	return true

# ------------------------------------------------------------- big orders

## Coins per piece: what the village likes to pay anyway, without the price
## falling with the amount.
static func order_coins(v, o: Dictionary, amount: int) -> int:
	return int(float(v.PRICES[o.good]) * float(data(o.to).wants.get(o.good, 1.0)) * amount)

static func order_bonus(v, o: Dictionary) -> int:
	return order_coins(v, o, int(o.amount)) / 2

static func days_left(v, o: Dictionary) -> int:
	return int(o.until) - int(v.elapsed / 240.0)

## End of a village day: old orders run out, every third day a new one comes.
static func day_end(v) -> void:
	var day := int(v.elapsed / 240.0)
	for o in v.orders.duplicate():
		if day < int(o.until): continue
		v.orders.erase(o)
		v.notice = "%s wartet nicht länger: %d von %d %s sind angekommen und bezahlt." % [data(o.to).name, o.given, o.amount, v.NAMES[o.good]]
	if v.level() >= ORDER_LEVEL and v.orders.size() < MAX_ORDERS and (day % 3 == 0 or v.orders.is_empty()): new_order(v, day)

static func new_order(v, day: int) -> bool:
	for i in range(Content.NEIGHBORS.size()):
		var n: Dictionary = Content.NEIGHBORS[(day * 5 + i) % Content.NEIGHBORS.size()]
		if v.orders.any(func(o): return o.to == n.key): continue
		# Only what the village has already made itself.
		var goods: Array = n.wants.keys().filter(func(k): return int(v.produced.get(k, 0)) > 0)
		if goods.is_empty(): continue
		var good: String = goods[(day * 7 + v.level()) % goods.size()]
		var worth := maxi(240, 60 * v.level() - 200)
		var amount := clampi(roundi(float(worth) / float(v.PRICES[good]) / 5.0) * 5, 10, 400)
		var o := {"to": n.key, "good": good, "amount": amount, "given": 0, "until": day + ORDER_DAYS, "why": day % Content.ORDER_REASONS.size()}
		v.orders.append(o)
		v.notice = "Großbestellung aus %s: %d %s %s. Waldkarte (K) öffnen." % [n.name, amount, v.NAMES[good], Content.ORDER_REASONS[o.why]]
		return true
	return false

## Everything in store goes to the village that ordered it.
static func deliver(v, o: Dictionary) -> bool:
	var amount: int = mini(int(v.resources.get(o.good, 0)), int(o.amount) - int(o.given))
	if amount <= 0 or not o in v.orders:
		v.notice = "Im Lager sind keine %s." % v.NAMES[o.good]
		return false
	var coins := order_coins(v, o, amount)
	v.resources[o.good] -= amount
	o.given = int(o.given) + amount
	if v.met.has(o.to): v.met[o.to].good = o.good  # they will talk about it
	v.notice = "%d %s nach %s geliefert: +%d Münzen." % [amount, v.NAMES[o.good], data(o.to).name, coins]
	if int(o.given) >= int(o.amount):
		coins += order_bonus(v, o)
		var value := order_coins(v, o, int(o.amount)) + order_bonus(v, o)
		v.relations[o.to] = int(v.relations.get(o.to, 0)) + value / 4
		v.xp += value / 6
		v.orders.erase(o)
		v.notice = "Großbestellung aus %s erfüllt! +%d Münzen, +%d Erfahrung, Freundschaft %d/5." % [data(o.to).name, coins, value / 6, friendship(v, o.to)]
	v.resources.muenzen += coins
	return true

# ------------------------------------------------------------- save

static func serialize(v) -> Dictionary:
	return {"orders": v.orders.duplicate(true), "bought": v.bought.duplicate(true)}

static func restore(v, saved: Variant) -> void:
	v.orders = []
	v.bought = {}
	if not saved is Dictionary: return
	var number := func(value: Variant, low: int, high: int) -> int: return clampi(int(value), low, high) if (value is float or value is int) and is_finite(float(value)) else low
	var day := int(v.elapsed / 240.0)
	if saved.get("orders") is Array:
		for o in saved.orders:
			if not o is Dictionary or data(str(o.get("to", ""))).is_empty() or not v.PRICES.has(str(o.get("good", ""))) or v.orders.size() >= MAX_ORDERS: continue
			var amount: int = number.call(o.get("amount"), 1, 400)
			v.orders.append({"to": str(o.to), "good": str(o.good), "amount": amount, "given": number.call(o.get("given"), 0, amount - 1), "until": number.call(o.get("until"), day, day + ORDER_DAYS), "why": number.call(o.get("why"), 0, Content.ORDER_REASONS.size() - 1)})
	if saved.get("bought") is Dictionary:
		for key in saved.bought:
			var row: Variant = saved.bought[key]
			if not data(str(key)).is_empty() and row is Array and row.size() == 2: v.bought[str(key)] = [number.call(row[0], 0, day), number.call(row[1], 0, SHOP_LIMIT)]
