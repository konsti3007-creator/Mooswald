extends RefCounted
## Village society (pure model, deterministic): research, treasury with
## loans, trade with neighbouring villages, seasonal events and the
## chronicle. State lives in the village model (v.research, v.loans ...),
## the tables in data/content.gd. Functions are static like residents.gd.

const Content = preload("res://scripts/data/content.gd")
const Projects = preload("res://scripts/sim/projects.gd")
const Neighbors = preload("res://scripts/sim/neighbors.gd")
const DAY := 240.0
const CARAVAN_LOAD := 30

# ------------------------------------------------------------- research

static func researched(v, key: String) -> bool:
	return int(v.research.get(key, 0)) > 0

static func research_cost(v, key: String) -> int:
	var d: Dictionary = Content.RESEARCH[key]
	return int(d.cost) * (int(v.research.get(key, 0)) + 1) if d.get("repeat", false) else int(d.cost)

## Coins for a research; repeated ones cost more with every level.
static func research_coins(v, key: String) -> int:
	var d: Dictionary = Content.RESEARCH[key]
	return int(d.get("coins", 0)) * (int(v.research.get(key, 0)) + 1 if d.get("repeat", false) else 1)

## Why a research cannot be started ("" = possible).
static func research_issue(v, key: String) -> String:
	if not Content.RESEARCH.has(key): return "Unbekannt."
	var d: Dictionary = Content.RESEARCH[key]
	if d.has("goods"): return Projects.issue(v, key)
	if researched(v, key) and not d.get("repeat", false): return "Bereits erforscht."
	if v.count(d.needs) == 0: return "Braucht: %s." % v.DEFS[d.needs].label
	if d.get("after", "") != "" and not researched(v, d.after): return "Erst: %s." % Content.RESEARCH[d.after].label
	var cost := research_cost(v, key)
	if int(v.resources.wissen) < cost: return "Es fehlen %d Wissen." % (cost - int(v.resources.wissen))
	if int(v.resources.muenzen) < research_coins(v, key): return "Es fehlen %d Münzen." % (research_coins(v, key) - int(v.resources.muenzen))
	return ""

static func do_research(v, key: String) -> bool:
	if Content.RESEARCH.has(key) and Content.RESEARCH[key].has("goods"): return Projects.extend(v, key)
	var issue := research_issue(v, key)
	if issue != "":
		v.notice = "Nicht möglich: %s" % issue
		return false
	v.resources.wissen -= research_cost(v, key)
	v.resources.muenzen -= research_coins(v, key)
	var d: Dictionary = Content.RESEARCH[key]
	v.research[key] = int(v.research.get(key, 0)) + 1
	v.xp += 40
	v.revision += 1
	v.notice = "Erforscht: %s%s. %s" % [d.label, " (Stufe %d)" % v.research[key] if d.get("repeat", false) else "", d.text]
	return true

## Workshop pace from research and the state of the treasury.
static func pace(v) -> float:
	var f := 1.0
	if researched(v, "werkbank"): f *= 1.1
	if researched(v, "meisterbrief"): f *= 1.15
	if researched(v, "uhrturm"): f *= 1.1
	f *= 1.0 + 0.02 * int(v.research.get("meister_handwerk", 0)) + 0.01 * int(v.research.get("denkmal", 0))
	if overindebted(v): f *= 0.9
	if event_active(v, "dorffest"): f *= 1.1
	return f

static func growth(v) -> float:
	var f := 1.0
	if researched(v, "bewaesserung"): f *= 1.15
	if researched(v, "grosser_brunnen"): f *= 1.1
	f *= 1.0 + 0.02 * int(v.research.get("meister_ernte", 0)) + 0.01 * int(v.research.get("denkmal", 0))
	if event_active(v, "erntefest") or event_active(v, "fruehlingsfest") or event_active(v, "dorffest"): f *= 1.25
	return f

# ------------------------------------------------------------- treasury

static func day(v) -> int:
	return int(v.elapsed / DAY)

static func debt(v) -> int:
	var total := 0
	for l in v.loans: total += int(l.rest)
	return total

static func credit_limit(v) -> int:
	var limit: float = (200.0 + v.level() * 120.0) * float(v.bonitaet) / 50.0
	if researched(v, "kreditrahmen"): limit *= 1.5
	return int(limit)

static func overindebted(v) -> bool:
	return v.arrears or int(v.bonitaet) < 30

static func loan_rate(v, index: int) -> float:
	return float(Content.LOANS[index].rate) * (0.75 if researched(v, "buchhaltung") else 1.0)

static func loan_issue(v, index: int) -> String:
	if index < 0 or index >= Content.LOANS.size(): return "Unbekannt."
	if v.count("Rathaus") == 0: return "Kredite vergibt die Waldsparkasse im Rathaus."
	if overindebted(v): return "Die Waldsparkasse gibt bei Zahlungsverzug oder schlechter Bonität keinen Kredit."
	if v.loans.size() >= 3: return "Mehr als drei Kredite gleichzeitig gibt es nicht."
	if debt(v) + int(Content.LOANS[index].amount) > credit_limit(v): return "Kreditrahmen von %d Münzen überschritten." % credit_limit(v)
	return ""

static func take_loan(v, index: int) -> bool:
	var issue := loan_issue(v, index)
	if issue != "":
		v.notice = issue
		return false
	var l: Dictionary = Content.LOANS[index]
	v.loans.append({"label": l.label, "rest": int(l.amount), "rate": loan_rate(v, index), "installment": ceili(float(l.amount) / float(l.days))})
	v.resources.muenzen += int(l.amount)
	v.notice = "%s aufgenommen: +%d Münzen. Tilgung %d Münzen je Tag plus Zinsen." % [l.label, l.amount, ceili(float(l.amount) / float(l.days))]
	return true

## Pays a loan off early (no further interest).
static func repay(v, index: int) -> bool:
	if index < 0 or index >= v.loans.size(): return false
	var rest: int = v.loans[index].rest
	if int(v.resources.muenzen) < rest:
		v.notice = "Zum Ablösen fehlen %d Münzen." % (rest - int(v.resources.muenzen))
		return false
	v.resources.muenzen -= rest
	v.loans.remove_at(index)
	v.bonitaet = mini(100, int(v.bonitaet) + 3)
	v.notice = "Kredit abgelöst. Die Bonität steigt."
	return true

## Wishes of the current village size: [{label, good, amount, met}].
static func needs(v) -> Array:
	var list: Array = []
	var pop: int = v.population()
	for n in Content.NEEDS:
		if pop < int(n.pop): continue
		var amount := ceili(pop / 12.0)
		list.append({"label": n.label, "good": n.good, "amount": amount, "met": int(v.resources.get(n.good, 0)) >= amount})
	return list

static func festival_cost(v) -> int:
	return 150 + v.population() * 12

## A village festival paid from the treasury: a day of faster growth and
## work, and experience for everyone.
static func hold_festival(v) -> bool:
	if v.count("Rathaus") == 0:
		v.notice = "Feste richtet das Rathaus aus."
		return false
	if not v.event.is_empty() and float(v.event.get("until", 0.0)) > v.elapsed:
		v.notice = "Im Dorf ist heute schon etwas los."
		return false
	var cost := festival_cost(v)
	if int(v.resources.muenzen) < cost:
		v.notice = "Für das Dorffest fehlen %d Münzen." % (cost - int(v.resources.muenzen))
		return false
	v.resources.muenzen -= cost
	v.xp += cost / 3
	v.event = {"key": "dorffest", "until": v.elapsed + DAY}
	v.notice = "Dorffest! Musik und Lichter auf dem Dorfplatz: +%d Erfahrung, einen Tag lang wächst und werkelt alles schneller." % (cost / 3)
	return true

## The same festival as a prize for three stars in the planning game.
static func free_festival(v) -> bool:
	if not v.event.is_empty() and float(v.event.get("until", 0.0)) > v.elapsed: return false
	v.event = {"key": "dorffest", "until": v.elapsed + DAY}
	v.notice = "Dorffest! Einen Tag lang wächst und werkelt alles schneller."
	return true

static func tax_income(v) -> int:
	if v.count("Rathaus") == 0: return 0
	var tax: float = v.population() * 2.0 * (0.5 if v.hungry else 1.0)
	for n in needs(v):
		if n.met: tax *= 1.25
	if v.has_special("kasse"): tax *= 1.5
	if researched(v, "ordnung"): tax *= 1.25
	return int(tax)

static func upkeep(v) -> int:
	if v.count("Rathaus") == 0: return 0
	var n := 0
	for b in v.buildings.values():
		if v.is_workplace(b.type) and not b.paused: n += 1
	return n

## End of a village day: taxes, upkeep, interest and repayment. Unpaid
## instalments seize spare goods at half price and lower the credit
## rating - the game never ends because of debt.
static func _day_end(v) -> void:
	var ledger := {"tag": day(v), "steuern": tax_income(v), "unterhalt": upkeep(v), "zinsen": 0, "tilgung": 0, "pfand": 0}
	v.resources.muenzen += int(ledger.steuern)
	# Fulfilled wishes are used up and make the village proud.
	if v.count("Rathaus") > 0:
		for n in needs(v):
			if n.met:
				v.resources[n.good] -= int(n.amount)
				v.xp += v.population()
	# Upkeep is never a debt: it takes what is there.
	ledger.unterhalt = mini(int(ledger.unterhalt), int(v.resources.muenzen))
	v.resources.muenzen -= int(ledger.unterhalt)
	var late := false
	for l in v.loans:
		var interest := ceili(float(l.rest) * float(l.rate))
		var due: int = mini(int(l.installment), int(l.rest)) + interest
		if int(v.resources.muenzen) < due: ledger.pfand += _seize(v, due - int(v.resources.muenzen))
		var paid: int = mini(due, int(v.resources.muenzen))
		v.resources.muenzen -= paid
		ledger.zinsen += mini(paid, interest)
		ledger.tilgung += maxi(0, paid - interest)
		# Unpaid interest is added to the debt.
		l.rest = int(l.rest) - (paid - interest)
		if paid < due: late = true
	v.loans = v.loans.filter(func(l): return int(l.rest) > 0)
	if not v.loans.is_empty() or v.arrears:
		v.bonitaet = clampi(int(v.bonitaet) + (-10 if late else 2), 0, 100)
	v.arrears = late
	v.ledger = ledger
	if late: v.notice = "Zahlungsverzug bei der Waldsparkasse! Die Bonität sinkt, Werkstätten arbeiten langsamer, bis wieder pünktlich gezahlt wird."
	# Demand in the neighbour villages recovers day by day.
	for key in v.saturation:
		for good in v.saturation[key].keys():
			v.saturation[key][good] = float(v.saturation[key][good]) * 0.6
			if v.saturation[key][good] < 0.02: v.saturation[key].erase(good)

## Sells the fullest goods at half price until `needed` coins are raised.
static func _seize(v, needed: int) -> int:
	var raised := 0
	while raised < needed:
		var best := ""
		for k in v.PRICES:
			if int(v.resources.get(k, 0)) > 0 and (best == "" or int(v.resources[k]) * int(v.PRICES[k]) > int(v.resources[best]) * int(v.PRICES[best])): best = k
		if best == "": break
		var unit: int = maxi(1, int(v.PRICES[best]) / 2)
		var amount: int = mini(int(v.resources[best]), ceili(float(needed - raised) / unit))
		v.resources[best] -= amount
		raised += amount * unit
	v.resources.muenzen += raised
	return raised

# ------------------------------------------------------------- neighbours

static func neighbor(key: String) -> Dictionary:
	for n in Content.NEIGHBORS:
		if n.key == key: return n
	return {}

## Friendship level 0..5 from delivered value.
static func relation_level(v, key: String) -> int:
	return Neighbors.friendship(v, key)

static func caravan_slots(v) -> int:
	var slots := 0
	for b in v.buildings.values():
		if b.type == "Kontor": slots += int(b.tier)
	return slots

## Coins a neighbour pays for `amount` of a good right now. Every piece
## sold lowers the price of the next one; demand recovers over days.
static func quote(v, key: String, good: String, amount: int) -> int:
	var n := neighbor(key)
	if n.is_empty() or not v.PRICES.has(good) or amount <= 0: return 0
	var want: float = float(n.wants.get(good, 0.7))
	if n.get("winter_food", false) and v.season() == 3 and good in Content.FOODS: want *= 1.2
	var base: float = float(v.PRICES[good]) * want * (1.0 + 0.05 * relation_level(v, key))
	if v.has_special("handel"): base *= 1.15
	if researched(v, "marktrecht"): base *= 1.1
	if researched(v, "handelsstrasse"): base *= 1.1
	base *= 1.0 + 0.01 * int(v.research.get("meister_handel", 0))
	if event_active(v, "markttag"): base *= 1.2
	var s0: float = float(v.saturation.get(key, {}).get(good, 0.0))
	var total := 0.0
	for i in range(amount):
		total += base / (1.0 + s0 + float(i) / 25.0)
	return int(total)

static func caravan_issue(v, key: String, good: String, amount: int) -> String:
	if caravan_slots(v) == 0: return "Karawanen brauchen ein Handelskontor."
	if v.caravans.size() >= caravan_slots(v): return "Alle Karawanen sind unterwegs."
	if neighbor(key).is_empty() or not v.PRICES.has(good): return "Unbekanntes Ziel oder Ware."
	if amount <= 0 or amount > CARAVAN_LOAD: return "Eine Karawane trägt 1 bis %d Stück." % CARAVAN_LOAD
	if int(v.resources.get(good, 0)) < amount: return "Es fehlen %d %s." % [amount - int(v.resources.get(good, 0)), v.NAMES[good]]
	return ""

## Sends goods to a neighbour. With `bring` half of the proceeds buy the
## neighbour's own speciality, which comes home with the caravan.
static func send_caravan(v, key: String, good: String, amount: int, bring := false) -> bool:
	var issue := caravan_issue(v, key, good, amount)
	if issue != "":
		v.notice = issue
		return false
	var n := neighbor(key)
	var coins := quote(v, key, good, amount)
	v.resources[good] -= amount
	if not v.saturation.has(key): v.saturation[key] = {}
	v.saturation[key][good] = float(v.saturation[key].get(good, 0.0)) + float(amount) / 25.0
	var travel: float = float(n.time) * (0.75 if researched(v, "kartographie") else 1.0)
	var c := {"to": key, "good": good, "amount": amount, "coins": coins, "t": travel, "total": travel, "back": {}}
	if bring:
		var offer: String = n.offers
		var unit: int = ceili(float(v.PRICES[offer]) * 1.2)
		var count: int = mini(CARAVAN_LOAD, (coins / 2) / unit)
		if count > 0:
			c.back = {offer: count}
			c.coins = coins - count * unit
	v.caravans.append(c)
	v.notice = "Karawane nach %s unterwegs: %d %s für %d Münzen%s." % [n.name, amount, v.NAMES[good], c.coins, "" if c.back.is_empty() else " und %d %s" % [c.back.values()[0], v.NAMES[c.back.keys()[0]]]]
	return true

static func _arrive(v, c: Dictionary) -> void:
	var n := neighbor(c.to)
	v.resources.muenzen += int(c.coins)
	for k in c.back:
		# What does not fit into the store is sold on the way home.
		var stored: int = v._add(k, int(c.back[k]))
		v.resources.muenzen += (int(c.back[k]) - stored) * int(v.PRICES[k])
	var value: int = int(c.coins)
	for k in c.back: value += int(c.back[k]) * int(v.PRICES[k])
	var before := relation_level(v, c.to)
	v.relations[c.to] = int(v.relations.get(c.to, 0)) + maxi(1, value / 4)
	v.trade_runs += 1
	v.xp += 6 + int(c.amount) / 3
	v.notice = "Die Karawane aus %s ist zurück: +%d Münzen." % [n.get("name", "der Ferne"), c.coins]
	if relation_level(v, c.to) > before:
		v.notice += " %s schließt Mooswinkel ins Herz (Freundschaft %d)." % [n.name, relation_level(v, c.to)]

## Trade routes repeat a delivery whenever a caravan is free and the
## store keeps a reserve. Needs friendship level 2.
static func route_issue(v, key: String) -> String:
	if relation_level(v, key) < 2: return "Handelsrouten ab Freundschaft 2."
	if v.routes.size() >= 4: return "Höchstens vier Handelsrouten."
	return ""

static func add_route(v, key: String, good: String, amount: int, bring := false) -> bool:
	var issue := route_issue(v, key)
	if issue == "" and (neighbor(key).is_empty() or not v.PRICES.has(good) or amount <= 0 or amount > CARAVAN_LOAD): issue = "Unbekanntes Ziel oder Ware."
	if issue != "":
		v.notice = issue
		return false
	v.routes.append({"to": key, "good": good, "amount": amount, "bring": bring})
	v.notice = "Handelsroute nach %s eingerichtet: %d %s, sobald Vorrat und Karawane frei sind." % [neighbor(key).name, amount, v.NAMES[good]]
	return true

static func _run_routes(v) -> void:
	for i in range(v.routes.size()):
		if v.caravans.size() >= caravan_slots(v): return
		var r: Dictionary = v.routes[(i + v.route_next) % v.routes.size()]
		# Keep a reserve of 20 so routes never starve the village.
		if int(v.resources.get(r.good, 0)) >= int(r.amount) + 20:
			var note: String = v.notice
			if send_caravan(v, r.to, r.good, int(r.amount), r.bring):
				v.route_next = (i + v.route_next + 1) % v.routes.size()
			v.notice = note

# ------------------------------------------------------------- events

static func event_active(v, key: String) -> bool:
	return v.event.get("key", "") == key and float(v.event.get("until", 0.0)) > v.elapsed

## Every second day something happens in the village (deterministic).
static func _maybe_event(v) -> void:
	var d := day(v)
	if d < 2 or d % 2 != 0: return
	var list: Array = []
	for e in Content.EVENTS:
		if e.get("manual", false): continue
		if not e.has("season") or int(e.season) == v.season(): list.append(e)
	var e: Dictionary = list[(d * 7 + int(v.wishes_done) + v.level()) % list.size()]
	v.event = {"key": e.key, "until": v.elapsed + DAY}
	match e.key:
		"sturm":
			# The storm fells a few forest trees; the wood is gathered.
			var felled := 0
			for c in v.buildings:
				var b: Dictionary = v.buildings[c]
				if b.type == "Wildbaum" and int(b.stock) > 0 and felled < 3 and (c.x * 5 + c.y * 3 + d) % 4 == 0:
					b.stock = 0
					b.progress = 0.0
					felled += 1
			v._add("holz", felled * 6)
		"sternschnuppen":
			v.xp += 30 + v.level() * 5
		"wanderhaendler":
			var goods: Array = ["werkzeug", "glas", "stoff", "ziegel", "barren", "kaese", "marmelade"]
			var good: String = goods[(d / 2 + v.level()) % goods.size()]
			v.event.good = good
			v.event.amount = 8
			v.event.price = int(v.PRICES[good]) * 8 * 12 / 10
	v.notice = "%s: %s" % [e.label, e.text]
	v.events.append({"type": "village_event", "key": e.key, "x": 0.0, "y": 0.0})

## The travelling merchant's offer of the day (once).
static func buy_offer(v) -> bool:
	if not event_active(v, "wanderhaendler") or not v.event.has("good"):
		v.notice = "Heute ist kein Wanderhändler im Dorf."
		return false
	if int(v.resources.muenzen) < int(v.event.price):
		v.notice = "Für das Angebot fehlen %d Münzen." % (int(v.event.price) - int(v.resources.muenzen))
		return false
	v.resources.muenzen -= int(v.event.price)
	v._add(v.event.good, int(v.event.amount))
	v.notice = "Vom Wanderhändler gekauft: %d %s." % [v.event.amount, v.NAMES[v.event.good]]
	v.event.erase("good")
	return true

# ------------------------------------------------------------- chronicle

static func achievement_progress(v, a: Dictionary) -> Array:
	var have := 0
	match a.type:
		"produced": have = int(v.produced.get(a.key_of, 0))
		"count": have = v.count(a.key_of)
		"level": have = v.level()
		"population": have = v.population()
		"research": have = v.research.size()
		"trade": have = int(v.trade_runs)
		"friends":
			for n in Content.NEIGHBORS:
				if relation_level(v, n.key) >= 3: have += 1
		"crops":
			for k in v.CROPS:
				if int(v.produced.get(v.CROPS[k].harvest.keys()[0], 0)) > 0: have += 1
		"wishes": have = int(v.wishes_done)
		"days": have = day(v)
	return [mini(have, int(a.goal)), int(a.goal)]

static func _check_achievements(v) -> void:
	for a in Content.ACHIEVEMENTS:
		if v.achievements.has(a.key): continue
		var p := achievement_progress(v, a)
		if p[0] < p[1]: continue
		v.achievements[a.key] = day(v)
		v.resources.muenzen += int(a.coins)
		v.xp += int(a.coins)
		v.notice = "Dorfchronik: „%s“ erreicht! +%d Münzen, +%d Erfahrung." % [a.label, a.coins, a.coins]

## What the next rank asks for: [[key, have, goal]]; empty at the top.
static func rank_progress(v) -> Array:
	if v.rank + 1 >= Content.RANKS.size(): return []
	var rows: Array = []
	var needs: Dictionary = Content.RANKS[v.rank + 1].needs
	for k in needs:
		var have := 0
		match k:
			"volk": have = v.population()
			"stufe": have = v.level()
			"freunde":
				for n in Content.NEIGHBORS: have += relation_level(v, n.key)
			_:
				for r in v.research:
					if Content.RESEARCH[r].has("goods") == (k == "bauwerke"): have += 1
		rows.append([k, mini(have, int(needs[k])), int(needs[k])])
	return rows

static func _check_rank(v) -> void:
	var rows := rank_progress(v)
	if rows.is_empty() or rows.any(func(r): return r[1] < r[2]): return
	v.rank += 1
	var r: Dictionary = Content.RANKS[v.rank]
	v.resources.muenzen += int(r.coins)
	v.xp += int(r.coins) / 4
	v.notice = "Mooswinkel ist jetzt: %s! +%d Münzen, +%d Erfahrung und 20 Lagerplatz mehr je Ware." % [r.name, r.coins, int(r.coins) / 4]

## Village reputation in stars (0..5) from the chronicle.
static func stars(v) -> int:
	return int(floor(5.0 * v.achievements.size() / maxf(1.0, Content.ACHIEVEMENTS.size()) + 0.0001))

# ------------------------------------------------------------- step / save

static func step(v, delta: float) -> void:
	if not v.caravans.is_empty():
		for c in v.caravans: c.t = float(c.t) - delta
		for c in v.caravans.filter(func(c): return float(c.t) <= 0.0): _arrive(v, c)
		v.caravans = v.caravans.filter(func(c): return float(c.t) > 0.0)
	v.society_time -= delta
	if v.society_time <= 0.0:
		v.society_time = 5.0
		if not v.routes.is_empty(): _run_routes(v)
		_check_achievements(v)
		_check_rank(v)
	while int(v.last_day) < day(v):
		v.last_day = int(v.last_day) + 1
		_day_end(v)
		_maybe_event(v)
		Neighbors.day_end(v)

static func serialize(v) -> Dictionary:
	return {"research": v.research.duplicate(), "loans": v.loans.duplicate(true), "bonitaet": v.bonitaet, "arrears": v.arrears, "ledger": v.ledger.duplicate(), "last_day": v.last_day, "caravans": v.caravans.duplicate(true), "relations": v.relations.duplicate(), "saturation": v.saturation.duplicate(true), "routes": v.routes.duplicate(true), "trade_runs": v.trade_runs, "event": v.event.duplicate(), "achievements": v.achievements.duplicate()}

static func _int(value: Variant, low: int, high: int, fallback: int) -> int:
	if not (value is int or value is float) or not is_finite(float(value)): return fallback
	return clampi(int(value), low, high)

## Restores society state. Like residents: invalid parts fall back to
## safe defaults instead of rejecting the whole village.
static func restore(v, data: Variant) -> void:
	v.research = {}
	v.loans = []
	v.bonitaet = 60
	v.arrears = false
	v.ledger = {}
	v.caravans = []
	v.relations = {}
	v.saturation = {}
	v.routes = []
	v.route_next = 0
	v.trade_runs = 0
	v.event = {}
	v.achievements = {}
	v.society_time = 0.0
	v.last_day = day(v)
	if not data is Dictionary: return
	var research: Variant = data.get("research", {})
	if research is Dictionary:
		for k in research:
			if Content.RESEARCH.has(k) and _int(research[k], 0, 100000, 0) > 0: v.research[k] = _int(research[k], 1, 100000, 1) if Content.RESEARCH[k].get("repeat", false) else 1
	var loans: Variant = data.get("loans", [])
	if loans is Array:
		for l in loans:
			if l is Dictionary and _int(l.get("rest"), 1, 10000000, 0) > 0 and (l.get("rate") is float or l.get("rate") is int) and v.loans.size() < 3:
				v.loans.append({"label": str(l.get("label", "Kredit")), "rest": _int(l.rest, 1, 10000000, 1), "rate": clampf(float(l.rate), 0.0, 1.0), "installment": _int(l.get("installment"), 1, 10000000, 1)})
	v.bonitaet = _int(data.get("bonitaet"), 0, 100, 60)
	v.arrears = data.get("arrears", false) == true
	var ledger: Variant = data.get("ledger", {})
	if ledger is Dictionary:
		for k in ["tag", "steuern", "unterhalt", "zinsen", "tilgung", "pfand"]:
			if ledger.has(k): v.ledger[k] = _int(ledger[k], 0, 100000000, 0)
	v.last_day = _int(data.get("last_day"), 0, day(v), day(v))
	var caravans: Variant = data.get("caravans", [])
	if caravans is Array:
		for c in caravans:
			if not c is Dictionary or neighbor(str(c.get("to", ""))).is_empty() or not v.PRICES.has(str(c.get("good", ""))): continue
			var back := {}
			var raw: Variant = c.get("back", {})
			if raw is Dictionary:
				for k in raw:
					if v.INITIAL.has(k): back[k] = _int(raw[k], 0, 1000, 0)
			var total: float = maxf(1.0, float(_int(c.get("total"), 1, 100000, 120)))
			var left: float = clampf(float(c.get("t", total)) if (c.get("t") is float or c.get("t") is int) else total, 0.0, total)
			v.caravans.append({"to": str(c.to), "good": str(c.good), "amount": _int(c.get("amount"), 0, 1000, 0), "coins": _int(c.get("coins"), 0, 10000000, 0), "t": left, "total": total, "back": back})
	var relations: Variant = data.get("relations", {})
	if relations is Dictionary:
		for k in relations:
			if not neighbor(str(k)).is_empty(): v.relations[k] = _int(relations[k], 0, 100000000, 0)
	var saturation: Variant = data.get("saturation", {})
	if saturation is Dictionary:
		for k in saturation:
			if neighbor(str(k)).is_empty() or not saturation[k] is Dictionary: continue
			v.saturation[k] = {}
			for good in saturation[k]:
				var s: Variant = saturation[k][good]
				if v.PRICES.has(good) and (s is float or s is int) and is_finite(float(s)): v.saturation[k][good] = clampf(float(s), 0.0, 1000.0)
	var routes: Variant = data.get("routes", [])
	if routes is Array:
		for r in routes:
			if r is Dictionary and not neighbor(str(r.get("to", ""))).is_empty() and v.PRICES.has(str(r.get("good", ""))) and v.routes.size() < 4:
				v.routes.append({"to": str(r.to), "good": str(r.good), "amount": _int(r.get("amount"), 1, CARAVAN_LOAD, 10), "bring": r.get("bring", false) == true})
	v.trade_runs = _int(data.get("trade_runs"), 0, 100000000, 0)
	var event: Variant = data.get("event", {})
	if event is Dictionary and (event.get("until") is float or event.get("until") is int):
		for e in Content.EVENTS:
			if e.key == str(event.get("key", "")):
				v.event = {"key": e.key, "until": float(event.until)}
				if v.PRICES.has(str(event.get("good", ""))):
					v.event.good = str(event.good)
					v.event.amount = _int(event.get("amount"), 1, 100, 8)
					v.event.price = _int(event.get("price"), 0, 1000000, 100)
	var achievements: Variant = data.get("achievements", {})
	if achievements is Dictionary:
		for a in Content.ACHIEVEMENTS:
			if achievements.has(a.key): v.achievements[a.key] = _int(achievements[a.key], 0, 100000000, 0)
