extends RefCounted
## Families and age (pure model): couples, children, growing up, farewell.
##
## A resident carries: mate (id), parents [ids], kids (number born), call (given
## name), school (went there), since (elapsed when grown up, may be negative),
## life (village days from then on). Children are walkers ("kind") with home,
## parents, call, born, lessons, lesson_day, hidden.
## Everything happens once per village day: at most one couple, one birth, one
## farewell. Nobody dies of anything but age, and never on a feast day.
## Residents.sync_population asks `heir` first when a bed is free and calls
## `tidy` when somebody has moved out.
## State: v.family = {day, births, generations}, v.passed = [{name, text, day}]

const Content = preload("res://scripts/data/content.gd")
const Residents = preload("res://scripts/sim/residents.gd")
const Walkers = preload("res://scripts/sim/walkers.gd")
const Feasts = preload("res://scripts/sim/feasts.gd")
const Weather = preload("res://scripts/sim/weather.gd")
const Favors = preload("res://scripts/sim/favors.gd")
const Nav = preload("res://scripts/sim/navigation.gd")
const DAY := 240.0
const CHILDHOOD := 12.0  # village days, one year
const SMALL := 4.0       # until then a child stays with its parents
const PER_CHILD := 6     # grown woodlings for each child
const MOST := 12
const LESSONS := 4       # mornings at school that make a pupil
const NIGHT := [140.0, 232.0]
const SCHOOL_ENDS := 55.0
const KEPT := 200        # names in the grove

static func fresh() -> Dictionary:
	return {"day": -1, "births": 0, "generations": 0}

static func name_of(v, r: Dictionary) -> String:
	if r.get("call", "") != "": return r.call
	if v.SPECIALISTS.has(r.get("special", "")): return v.SPECIALISTS[r.special].name
	var list: Array = Content.FIRST_NAMES
	return list[(int(r.id) * 7) % list.size()] + ("" if r.id < list.size() else " %d" % (r.id / list.size() + 1))

static func person(v, id: int) -> Dictionary:
	for r in v.residents: if r.id == id: return r
	for w in v.walkers: if w.id == id and w.walker == "kind": return w
	return {}

static func children(v) -> Array:
	return v.walkers.filter(func(w): return w.walker == "kind")

static func kids_of(v, id: int) -> Array:
	return (v.residents + children(v)).filter(func(r): return id in r.get("parents", []))

static func age(v, w: Dictionary) -> float:
	return (v.elapsed - float(w.born)) / DAY

static func grown(v, w: Dictionary) -> bool:
	return age(v, w) >= CHILDHOOD

# ------------------------------------------------------------- the day

static func step(v, _dt: float) -> void:
	var day := int(v.elapsed / DAY)
	if int(v.family.day) < 0: v.family.day = day  # first look at this village
	while int(v.family.day) < day:
		v.family.day = int(v.family.day) + 1
		_farewells(v, int(v.family.day))
		_couple(v, int(v.family.day))
		_birth(v, int(v.family.day))
		for w in children(v):
			if grown(v, w) and not w.told:
				w.told = true
				v.notice = "%s ist jetzt groß! %s" % [w.call, "Sobald ein Bett frei ist, wird mitgearbeitet." if v.elapsed > 0 else ""]
	for w in children(v): _guide(v, w)

static func _single(v, r: Dictionary) -> bool:
	return not r.has("special") and int(r.get("mate", -1)) < 0 and not r.trapped and not Residents.old(v, r)

static func related(a: Dictionary, b: Dictionary) -> bool:
	var pa: Array = a.get("parents", [])
	var pb: Array = b.get("parents", [])
	return a.id in pb or b.id in pa or pa.any(func(p): return p in pb)

## Two who live close to each other find together, one couple every other day.
static func _couple(v, day: int) -> void:
	for r in v.residents:
		var m := person(v, int(r.get("mate", -1)))
		if not m.is_empty() and m.home != r.home and r.id < m.id: _move_together(v, r, m)
	if day % 2 == 0: return
	var singles: Array = v.residents.filter(func(r): return _single(v, r))
	if singles.size() < 2: return
	var a: Dictionary = singles[absi(hash([day, 11])) % singles.size()]
	var at: Vector2i = v.anchor_of(a.home)
	var best := {}
	var near := INF
	for b in singles:
		if b.id == a.id or related(a, b): continue
		var d: float = Vector2(v.anchor_of(b.home) - at).length()
		if d < near:
			near = d
			best = b
	if best.is_empty(): return
	pair(v, a, best)

static func pair(v, a: Dictionary, b: Dictionary) -> void:
	a.mate = b.id
	b.mate = a.id
	a.wed = v.elapsed
	b.wed = v.elapsed
	_move_together(v, a, b)
	v.notice = "%s und %s sind jetzt ein Paar!" % [name_of(v, a), name_of(v, b)]
	for r in [a, b]: v.events.append({"type": "friend", "rid": r.id, "x": r.x, "y": r.y})

## A swap of beds: `b` moves in with `a`, or `a` with `b`; who makes room has
## no mate in that house.
static func _move_together(v, a: Dictionary, b: Dictionary) -> void:
	if a.home == b.home: return
	for turn in [[a, b], [b, a]]:
		for other in v.residents:
			if other.home != turn[0].home or other.id == turn[0].id or int(other.get("mate", -1)) >= 0 or other.has("special"): continue
			other.home = turn[1].home
			turn[1].home = turn[0].home
			for w in children(v): if turn[1].id in w.parents: w.home = turn[1].home
			return

static func _birth(v, day: int) -> void:
	var kids := children(v)
	if v.hungry or kids.size() >= mini(MOST, v.residents.size() / PER_CHILD): return
	var pairs: Array = v.residents.filter(func(r):
		var m := person(v, int(r.get("mate", -1)))
		if m.is_empty() or r.id > m.id or m.home != r.home or Residents.old(v, r) or Residents.old(v, m): return false
		if v.elapsed - maxf(float(r.get("wed", 0.0)), float(r.get("last", -INF))) < DAY * 3.0: return false
		return int(v.building_by_id(r.home).get("tier", 1)) >= 2 and not kids.any(func(w): return r.id in w.parents))
	if pairs.is_empty(): return
	born(v, pairs[absi(hash([day, 17])) % pairs.size()])

static func born(v, r: Dictionary) -> Dictionary:
	var m := person(v, int(r.mate))
	var doors: Array = v.entrances(v.anchor_of(r.home))
	if m.is_empty() or doors.is_empty(): return {}
	var used: Array = children(v).map(func(w): return w.call)
	var names: Array = Content.CHILD_NAMES.filter(func(n): return not n in used)
	var w := Walkers.add(v, "kind", doors[0], [int(r.variant), int(m.variant)][v.next_rid % 2] % 5, {"home": r.home, "parents": [r.id, m.id], "born": v.elapsed, "lessons": 0, "lesson_day": -1, "hidden": false, "told": false})
	w.call = names[absi(hash([w.id, 3])) % names.size()]
	for p in [r, m]:
		p.kids = int(p.get("kids", 0)) + 1
		p.last = v.elapsed
	v.family.births = int(v.family.births) + 1
	if not r.get("parents", []).is_empty() or not m.get("parents", []).is_empty(): v.family.generations = 1
	v.notice = "Nachwuchs! %s und %s haben ein Kind: %s." % [name_of(v, r), name_of(v, m), w.call]
	v.events.append({"type": "friend", "rid": w.id, "x": w.x, "y": w.y})
	return w

## Is there a newborn in this house? Then it wears a garland.
static func garland(v, id: int) -> bool:
	return v.walkers.any(func(w): return w.walker == "kind" and w.home == id and v.elapsed - float(w.born) < DAY)

# ------------------------------------------------------------- beds

## A grown child for a free bed: of this house, else of these parents, else the oldest.
static func heir(v, home_id: int, parent := -1) -> Dictionary:
	if v.guest != "" or v.building_by_id(home_id).get("type", "") != "Haus": return {}
	var ready: Array = children(v).filter(func(w): return grown(v, w))
	if ready.is_empty(): return {}
	var rank := func(w: Dictionary) -> Array: return [0 if parent in w.parents else 1, 0 if w.home == home_id else 1, w.born]
	ready.sort_custom(func(a, b): return rank.call(a) < rank.call(b))
	var w: Dictionary = ready[0]
	Walkers.remove(v, w)
	var next: int = v.next_rid
	var r := Residents._new_resident(v, home_id)
	v.next_rid = next  # it keeps its own number
	r.merge({"id": w.id, "x": w.x, "y": w.y, "variant": w.variant, "parents": w.parents, "call": w.call, "since": v.elapsed, "school": int(w.lessons) >= LESSONS, "trapped": false}, true)
	v.notice = "%s zieht ein und arbeitet ab heute mit.%s" % [w.call, " Die Schule hat sich gelohnt: 10 % schneller!" if r.school else ""]
	return r

## Nobody refers to somebody who is gone; children stay with a parent or go along.
static func tidy(v) -> void:
	if v.guest != "": return
	var known := {}
	for r in v.residents: known[r.id] = r
	for r in v.residents:
		if int(r.get("mate", -1)) >= 0 and not known.has(int(r.mate)): r.mate = -1
	for w in children(v):
		var left: Array = w.parents.filter(func(p): return known.has(p))
		if not v.anchor_of(w.home).x >= 0:
			if left.is_empty(): Walkers.remove(v, w)
			else: w.home = known[left[0]].home

## Family living in a house (for the warning before it is pulled down).
static func lives_in(v, id: int) -> bool:
	return children(v).any(func(w): return w.home == id)

# ------------------------------------------------------------- farewell

static func _farewells(v, day: int) -> void:
	if day % 3 == 1: return  # feast day
	var oldest := {}
	for r in v.residents:
		if not r.has("since") or v.elapsed - float(r.since) < float(r.life) * DAY: continue
		if Favors.of(v, r.id).get("taken", false): continue
		if oldest.is_empty() or r.since < oldest.since: oldest = r
	if not oldest.is_empty(): farewell(v, oldest)

## The words about a life, from work, family and friendship.
static func life_text(v, r: Dictionary) -> String:
	var parts: Array[String] = []
	if v.SPECIALISTS.has(r.get("special", "")): parts.append(v.SPECIALISTS[r.special].role)
	elif not v.building_by_id(int(r.job)).is_empty(): parts.append("zuletzt tätig: %s" % v.DEFS[v.building_by_id(int(r.job)).type].label)
	else: parts.append("half auf den Beeten")
	var m := person(v, int(r.get("mate", -1)))
	if not m.is_empty(): parts.append("mit %s ein Paar" % name_of(v, m))
	var kids := int(r.get("kids", 0))
	if kids > 0: parts.append("ein Kind" if kids == 1 else "%d Kinder" % kids)
	if Favors.hearts(v, r.id) >= Favors.ZEAL: parts.append("eng mit dir befreundet")
	return "%d Dorfjahre alt, %s" % [roundi(1.0 + (v.elapsed - float(r.since)) / DAY / 12.0), ", ".join(parts)]

## The only way a life ends. Work, goods, requests and family are settled here.
static func farewell(v, r: Dictionary) -> void:
	var who := name_of(v, r)
	var words := life_text(v, r)
	v.passed.append({"name": who, "text": words, "day": int(v.elapsed / DAY)})
	if v.passed.size() > KEPT: v.passed.pop_front()
	var kin: Array = kids_of(v, r.id).filter(func(k): return not k.has("walker")) + v.residents.filter(func(o): return o.id != r.id and (o.id == int(r.get("mate", -1)) or o.id in r.get("parents", []) or o.home == r.home))
	var hearts := Favors.hearts(v, r.id)
	Residents._drop_resident(v, r)
	for i in range(v.residents.size()):
		if v.residents[i].id == r.id:
			v.residents.remove_at(i)
			break
	v.hearts.erase(r.id)
	var f := Favors.of(v, r.id)
	if not f.is_empty(): v.favors.erase(f)
	var next := heir(v, r.home, r.id)
	if not next.is_empty():
		v.residents.append(next)
		if r.id in next.parents:
			v.hearts[next.id] = maxi(2, mini(hearts, 2))
			if int(r.get("pin", -1)) >= 0: next.pin = r.pin
	Residents.sync_population(v)
	if r.has("special"):
		for o in v.residents:
			if o.home == r.home:
				var names: Array = Content.CHILD_NAMES
				o.call = names[absi(hash([o.id, 5])) % names.size()]
				o.since = v.elapsed
				next = o
	v.notice = "%s ist heute Nacht friedlich eingeschlafen. %s.%s" % [who, words, " %s führt die Arbeit weiter." % next.call if not next.is_empty() else ""]
	_gather(v, r, kin)

## Family and housemates come together for a moment.
static func _gather(v, r: Dictionary, kin: Array) -> void:
	var at: Vector2i = v.anchor_of(r.home)
	for c in v.buildings: if v.buildings[c].type == "Erinnerungshain": at = c
	for o in kin:
		if o.trapped or person(v, o.id).is_empty(): continue
		var c := Walkers.near(v, Residents._cell(o), at + Vector2i(1, 1), 2, int(o.id))
		Residents.abort_task(v, o, "")
		Residents._start(v, o, {"type": "stroll", "time": 14.0, "spot_x": float(c.x), "spot_y": float(c.y)})

# ------------------------------------------------------------- children

static func _guide(v, w: Dictionary) -> void:
	var t: float = fmod(v.elapsed, DAY)
	var here := Walkers.cell(w)
	var home: Vector2i = v.anchor_of(w.home)
	var doors: Array = v.entrances(home) if home.x >= 0 else []
	if Feasts.gathering(v):
		w.hidden = false
		var spot := Feasts.spot(v, v.residents.size() + 2 + children(v).find(w))
		if w.status != "Feiert mit" and not spot.is_empty() and Nav.reachable(v, here, spot[0]):
			w.status = "Feiert mit"
			Walkers.send(w, spot[1], 60.0, "dance" if int(w.id) % 2 == 0 else "clap")
		return
	if t >= NIGHT[0] and t < NIGHT[1] or Weather.storm(v):
		if w.hidden or doors.is_empty(): return
		if here in doors and w.goal.is_empty(): w.hidden = true
		elif w.status != "Geht schlafen" or Walkers.idle(w):
			Walkers.send(w, Vector2(doors[0]), 0.0)
			if not Nav.reachable(v, here, doors[0]): w.hidden = true
		w.status = "Geht schlafen" if not w.hidden else "Schläft"
		return
	if w.hidden or w.status in ["Geht schlafen", "Feiert mit"]:
		w.hidden = false
		w.goal = []
		w.wait = 0.0
		w.status = "Wacht auf"
	if not Walkers.idle(w): return
	var salt := hash([w.id, int(v.elapsed)])
	var years := age(v, w)
	if years >= SMALL and years < CHILDHOOD and t < SCHOOL_ENDS - 15.0:
		for b in v.buildings.values():
			if b.type != "Schule": continue
			var gates: Array = v.entrances(v.anchor_of(b.id))
			if gates.is_empty() or not Nav.reachable(v, here, gates[int(w.id) % gates.size()]): continue
			w.status = "Lernt in der Waldschule"
			if int(w.lesson_day) != int(v.elapsed / DAY):
				w.lesson_day = int(v.elapsed / DAY)
				w.lessons = int(w.lessons) + 1
			Walkers.send(w, Vector2(gates[int(w.id) % gates.size()]), SCHOOL_ENDS - t, "look")
			return
	var mid := home
	if years < SMALL:
		w.status = "Bleibt bei den Eltern"
		for p in w.parents:
			var r := person(v, p)
			if not r.is_empty() and Vector2(r.x, r.y).distance_to(Vector2(home)) < 8.0: mid = Residents._cell(r)
	elif years < CHILDHOOD:
		w.status = "Spielt im Dorf"
		if not Feasts.cells(v).is_empty(): mid = Feasts.cells(v)[0]
	else: w.status = "Hilft zu Hause und wartet auf ein eigenes Bett"
	if mid.x < 0: mid = here
	var pose: String = ["idle", "look", "clap", "look"][absi(salt) % 4] if years < SMALL else ["dance", "clap", "look", "dance", "idle"][absi(salt) % 5]
	Walkers.send(w, Vector2(Walkers.near(v, here, mid, 2 if years < SMALL else 3, salt)), 3.0 + absi(salt) % 5, pose)

# ------------------------------------------------------------- save

static func serialize(v) -> Dictionary:
	return {"state": v.family.duplicate(), "passed": v.passed.duplicate(true)}

static func _is_number(x: Variant) -> bool:
	return (x is int or x is float) and is_finite(float(x))

static func clean_name(text: Variant) -> String:
	return str(text).strip_edges().replace("\n", " ").replace("%", "").left(16) if text is String else ""

## After residents and walkers are back: broken references go.
static func restore(v, data: Variant) -> void:
	v.family = fresh()
	v.passed = []
	if data is Dictionary:
		if data.get("state") is Dictionary:
			for k in v.family: if _is_number(data.state.get(k)): v.family[k] = clampi(int(data.state[k]), -1 if k == "day" else 0, 1000000000)
			v.family.day = mini(int(v.family.day), int(v.elapsed / DAY))
		if data.get("passed") is Array:
			for p in data.passed.slice(-KEPT):
				if p is Dictionary and p.get("name") is String and p.get("text") is String and _is_number(p.get("day")): v.passed.append({"name": clean_name(p.name), "text": p.text.left(300), "day": int(p.day)})
	for w in children(v):
		if not _is_number(w.get("born")) or not w.get("parents") is Array or not w.parents.all(_is_number) or clean_name(w.get("call")) == "" or v.anchor_of(int(w.home)).x < 0 or children(v).size() > MOST:
			Walkers.remove(v, w)
			continue
		w.parents = w.parents.slice(0, 2).map(func(p): return int(p))
		w.merge({"born": minf(float(w.born), v.elapsed), "call": clean_name(w.call), "lessons": clampi(int(w.lessons), 0, 100) if _is_number(w.get("lessons")) else 0, "lesson_day": int(w.lesson_day) if _is_number(w.get("lesson_day")) else -1, "hidden": w.get("hidden") == true, "told": w.get("told") == true}, true)
	for r in v.residents:
		var m := person(v, int(r.get("mate", -1)))
		if m.is_empty() or m.has("walker") or int(m.get("mate", -1)) != r.id: r.mate = -1
	tidy(v)
