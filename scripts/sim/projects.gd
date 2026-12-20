extends RefCounted
## Large projects of the town hall as landmarks on the map. The player picks
## the place and pays the coins, the woodlings carry the goods there. The
## effect (v.research[key], see society.gd) starts when everything has arrived.
## A building under construction holds
##   site = {"paid": coins, "got": {good: amount}}
## without a site it is finished. Functions are static like society.gd.

const Content = preload("res://scripts/data/content.gd")
const CARRIERS := 4  # woodlings at once; everybody else keeps working
const LOAD := 10     # pieces a woodling carries at once

static func kind_of(key: String) -> String:
	for kind in Content.DEFS:
		if Content.DEFS[kind].get("project", "") == key: return kind
	return ""

static func building(v, key: String) -> Dictionary:
	var kind := kind_of(key)
	for b in v.buildings.values():
		if b.type == kind: return b
	return {}

static func needs(b: Dictionary) -> Dictionary:
	return Content.RESEARCH[Content.DEFS[b.type].project].goods

static func coins(v, key: String) -> int:
	var d: Dictionary = Content.RESEARCH[key]
	return int(d.coins) * (int(v.research.get(key, 0)) + 1 if d.get("repeat", false) else 1)

## Finished once, but not standing in the village (older save, demolished):
## it can be put up again for nothing.
static func _owed(v, key: String) -> bool:
	return int(v.research.get(key, 0)) > 0 and building(v, key).is_empty()

## Why the project cannot begin ("" = possible; the place is checked elsewhere).
static func issue(v, key: String) -> String:
	var d: Dictionary = Content.RESEARCH[key]
	var b := building(v, key)
	if b.has("site"): return "Im Bau: %d %%." % int(progress(b) * 100)
	if _owed(v, key): return ""
	if not b.is_empty() and not d.get("repeat", false): return "Fertiggestellt."
	if v.count(d.needs) == 0: return "Braucht: %s." % v.DEFS[d.needs].label
	if d.get("after", "") != "" and int(v.research.get(d.after, 0)) == 0: return "Erst: %s." % Content.RESEARCH[d.after].label
	var gap: int = coins(v, key) - int(v.resources.muenzen)
	return "Es fehlen %d Münzen." % gap if gap > 0 else ""

## A landmark was just placed: opens its site.
static func begin(v, b: Dictionary) -> void:
	var key: String = Content.DEFS[b.type].project
	if int(v.research.get(key, 0)) > 0:
		v.notice = "%s steht jetzt im Dorf. Das Projekt war schon abgeschlossen." % Content.RESEARCH[key].label
	else: _open(v, b, key)

static func _open(v, b: Dictionary, key: String) -> void:
	var price := coins(v, key)
	v.resources.muenzen -= price
	b.site = {"paid": price, "got": {}}
	v.notice = "Grundstein gelegt: %s. Die Waldlinge tragen jetzt die Waren zur Baustelle." % Content.RESEARCH[key].label

## Next level of a landmark that can grow.
static func extend(v, key: String) -> bool:
	var b := building(v, key)
	var why := issue(v, key)
	if why == "" and b.is_empty(): why = "Wähle zuerst einen Bauplatz (Baumenü, Kategorie Gemeinde)."
	if why != "":
		v.notice = "Nicht möglich: %s" % why
		return false
	_open(v, b, key)
	return true

## Goods still missing at the site, without those on their way.
static func missing(b: Dictionary, under_way := {}) -> Dictionary:
	var open := {}
	if not b.has("site"): return open
	var need := needs(b)
	for k in need:
		var gap: int = int(need[k]) - int(b.site.got.get(k, 0)) - int(under_way.get(k, 0))
		if gap > 0: open[k] = gap
	return open

static func progress(b: Dictionary) -> float:
	if not b.has("site"): return 1.0
	var all := 0
	var have := 0
	for k in needs(b):
		all += int(needs(b)[k])
		have += int(b.site.got.get(k, 0))
	return float(have) / all

## Goods arrive at the site. Returns what was too much.
static func deliver(v, b: Dictionary, goods: Dictionary) -> Dictionary:
	var rest := {}
	var open := missing(b)
	for k in goods:
		var used: int = mini(int(goods[k]), int(open.get(k, 0)))
		if used > 0: b.site.got[k] = int(b.site.got.get(k, 0)) + used
		if int(goods[k]) > used: rest[k] = int(goods[k]) - used
	if b.has("site") and missing(b).is_empty(): _finish(v, b)
	return rest

static func _finish(v, b: Dictionary) -> void:
	var key: String = Content.DEFS[b.type].project
	var d: Dictionary = Content.RESEARCH[key]
	b.erase("site")
	v.research[key] = int(v.research.get(key, 0)) + 1
	v.xp += int(d.xp)
	v.revision += 1
	v.notice = "Fertiggestellt: %s%s. %s" % [d.label, " (Stufe %d)" % v.research[key] if d.get("repeat", false) else "", d.text]
	var at: Vector2i = v.anchor_of(b.id)
	v.events.append({"type": "landmark", "bid": b.id, "x": at.x + 0.5, "y": at.y + 0.5})

## Demolished while under construction: everything paid comes back.
static func refund(v, b: Dictionary) -> void:
	if not b.has("site"): return
	v.resources.muenzen += int(b.site.paid)
	v.receive(b.site.got, true)

## Site from a save; nonsense becomes an empty site.
static func restore_site(b: Dictionary, data: Variant) -> void:
	if not data is Dictionary: return
	var number := func(value: Variant, top: int) -> int: return clampi(int(value), 0, top) if (value is float or value is int) and is_finite(float(value)) else 0
	b.site = {"paid": number.call(data.get("paid"), 10000000), "got": {}}
	if not data.get("got") is Dictionary: return
	for k in needs(b):
		var got: int = number.call(data.got.get(k), int(needs(b)[k]))
		if got > 0: b.site.got[k] = got

## A landmark that is neither finished nor under construction (damaged save).
static func repair(v) -> void:
	for b in v.buildings.values():
		if Content.DEFS[b.type].has("project") and not b.has("site") and int(v.research.get(Content.DEFS[b.type].project, 0)) == 0:
			b.site = {"paid": 0, "got": {}}
