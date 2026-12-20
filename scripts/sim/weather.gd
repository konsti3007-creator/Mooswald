extends RefCounted
## Weather (pure model). The weather of a day follows from its number alone, so
## it can be forecast and needs no saving. Rain waters the beds, a
## thunderstorm sends everybody under a roof, mushrooms grow after rain.
## Saved are only the mushrooms that still stand.

const Terrain = preload("res://scripts/sim/terrain.gd")

const DAY := 240.0
const FADE := 8.0            # seconds until rain is at full strength
const PER_PICK := 2
const LABELS := {"sonne": "Sonnig", "regen": "Regen", "gewitter": "Gewitter", "schnee": "Schneefall"}

static func _roll(day: int, salt: int) -> float:
	return fposmod(sin(day * 12.9898 + salt * 78.233) * 43758.5453, 1.0)

## Weather of a village day: {kind, from, length}, seconds within the day. The
## middle day of a season belongs to the feasts and stays dry.
static func plan(day: int) -> Dictionary:
	var sunny := {"kind": "sonne", "from": 0.0, "length": 0.0}
	if day < 1 or day % 3 == 1: return sunny
	var season := (day / 3) % 4
	var from := 30.0 + _roll(day, 2) * 80.0
	if season == 3: return {"kind": "schnee", "from": from * 0.5, "length": 150.0} if _roll(day, 1) < 0.7 else sunny
	if season == 1:
		var summer := day / 12
		if _roll(summer, 5) < 0.8 and day % 3 == (0 if _roll(summer, 6) < 0.5 else 2): return {"kind": "gewitter", "from": from, "length": 45.0}
		return {"kind": "regen", "from": from, "length": 60.0} if _roll(day, 1) < 0.3 else sunny
	return {"kind": "regen", "from": from, "length": 60.0 + _roll(day, 3) * 40.0} if _roll(day, 1) < 0.75 else sunny

static func now(v) -> String:
	var p := plan(int(v.elapsed / DAY))
	var t: float = fmod(v.elapsed, DAY) - p.from
	return p.kind if t >= 0.0 and t < p.length else "sonne"

## 0..1 for the picture and the sound: comes and goes softly.
static func strength(v) -> float:
	var p := plan(int(v.elapsed / DAY))
	var t: float = fmod(v.elapsed, DAY) - p.from
	return clampf(minf(t, p.length - t) / FADE, 0.0, 1.0)

static func storm(v) -> bool:
	return now(v) == "gewitter"

## "Heute ab 14 Uhr Regen. Morgen: Sonnig."
static func forecast(v) -> String:
	var day := int(v.elapsed / DAY)
	var p := plan(day)
	var text: String = LABELS[now(v)]
	if p.length > 0.0 and fmod(v.elapsed, DAY) < p.from: text = "%s, gegen %d Uhr %s" % [text, int(p.from / 10.0 + 7.0) % 24, LABELS[p.kind]]
	return "%s\nMorgen: %s" % [text, LABELS[plan(day + 1).kind]]

static func step(v, delta: float) -> void:
	# Once a second is enough for everything here.
	if int(v.elapsed) == int(v.elapsed - delta): return
	var kind := now(v)
	if kind in ["regen", "gewitter"]:
		for b in v.buildings.values():
			if b.type == "Feld" and b.sown and b.progress < 1.0: b.tended = true
	if v.guest != "": return
	var day := int(v.elapsed / DAY)
	var p := plan(day)
	var t: float = fmod(v.elapsed, DAY)
	if not v.mushrooms.is_empty():
		v.mushrooms = v.mushrooms.filter(func(m): return float(m[2]) > v.elapsed and not v.occupied.has(Vector2i(m[0], m[1])))
	if p.kind == "gewitter" and t >= p.from and t < p.from + 1.0: _windfall(v, day)
	if p.kind in ["regen", "gewitter"] and t >= p.from + p.length and v.mushroom_day < day:
		v.mushroom_day = day
		_grow(v, day)

## The storm blows over a few forest trees; the wood is gathered, the forest grows back.
static func _windfall(v, day: int) -> void:
	var felled := 0
	for c in v.buildings:
		var b: Dictionary = v.buildings[c]
		if b.type == "Wildbaum" and int(b.stock) > 0 and felled < 3 and (c.x * 5 + c.y * 3 + day) % 4 == 0:
			b.stock = 0
			b.progress = 0.0
			felled += 1
	var wood: int = v._add("holz", felled * 6)
	v.notice = "Ein Gewitter! Alle laufen unter das nächste Dach." + (" Umgewehte Bäume bringen %d Holz." % wood if wood > 0 else "")

static func _grow(v, day: int) -> void:
	var spots: Array = []
	for c in v.buildings:
		if v.buildings[c].type != "Wildbaum": continue
		for d in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 0), Vector2i(0, 2)]:
			var at: Vector2i = c + d
			if v.walkable(at) and not v.occupied.has(at) and not Terrain.pond(v, at) and not spots.has(at): spots.append(at)
	var wanted := 4 + int(_roll(day, 4) * 5.0)
	for i in range(mini(wanted, spots.size())):
		var pick: Vector2i = spots.pop_at(int(_roll(day, 20 + i) * spots.size()))
		v.mushrooms.append([pick.x, pick.y, v.elapsed + DAY])
	if not v.mushrooms.is_empty(): v.notice = "Nach dem Regen stehen Pilze am Waldrand. Anklicken sammelt sie."

static func mushroom_at(v, c: Vector2i) -> bool:
	return v.mushrooms.any(func(m): return int(m[0]) == c.x and int(m[1]) == c.y)

static func pick(v, c: Vector2i) -> bool:
	if not mushroom_at(v, c): return false
	if not v.has_space("pilze", PER_PICK):
		v.notice = "Kein Platz im Lager für Pilze."
		return false
	v.mushrooms = v.mushrooms.filter(func(m): return int(m[0]) != c.x or int(m[1]) != c.y)
	v._add("pilze", PER_PICK)
	v._add("nahrung", PER_PICK)
	v.produced.pilze = int(v.produced.get("pilze", 0)) + PER_PICK
	v.xp += 2
	v.notice = "Pilze gefunden: +%d Pilze, +%d Nahrung." % [PER_PICK, PER_PICK]
	return true

static func serialize(v) -> Dictionary:
	return {"mushrooms": v.mushrooms.duplicate(true), "day": v.mushroom_day}

## Broken entries are left out.
static func restore(v, data: Variant) -> void:
	v.mushrooms = []
	v.mushroom_day = int(v.elapsed / DAY)
	if not data is Dictionary: return
	if data.get("day") is int or data.get("day") is float: v.mushroom_day = int(data.day)
	if not data.get("mushrooms") is Array: return
	for m in data.mushrooms:
		if not m is Array or m.size() != 3 or not m.all(func(x): return (x is int or x is float) and is_finite(float(x))): continue
		var c := Vector2i(int(m[0]), int(m[1]))
		if v.walkable(c) and not v.occupied.has(c) and not mushroom_at(v, c) and v.mushrooms.size() < 12: v.mushrooms.append([c.x, c.y, minf(float(m[2]), v.elapsed + DAY)])
