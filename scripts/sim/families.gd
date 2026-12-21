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
## A special woodling takes an apprentice in the last year (pupil / learns), who
## inherits house, costume and effect. The old tell stories to the children in
## the afternoon. Tag and ball are played in v.games.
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

static func step(v, dt: float) -> void:
	var day := int(v.elapsed / DAY)
	if int(v.family.day) < 0: v.family.day = day  # first look at this village
	while int(v.family.day) < day:
		v.family.day = int(v.family.day) + 1
		_farewells(v, int(v.family.day))
		_apprentice(v)
		_couple(v, int(v.family.day))
		_birth(v, int(v.family.day))
		for w in children(v):
			if grown(v, w) and not w.told:
				w.told = true
				v.notice = "%s ist jetzt groß! %s" % [w.call, "Sobald ein Bett frei ist, wird mitgearbeitet." if v.elapsed > 0 else ""]
	for w in children(v): _guide(v, w)
	_play(v, dt)

static func _single(v, r: Dictionary) -> bool:
	return not r.has("special") and not r.has("learns") and int(r.get("mate", -1)) < 0 and not r.trapped and not Residents.old(v, r)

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
		if r.has("pupil") and (not r.has("special") or not known.has(int(r.pupil)) or int(known[int(r.pupil)].get("learns", -1)) != r.id): r.erase("pupil")
	for r in v.residents:
		if r.has("learns") and (r.has("special") or not known.has(int(r.learns)) or int(known[int(r.learns)].get("pupil", -1)) != r.id): r.erase("learns")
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
	var pupil := person(v, int(r.get("pupil", -1)))
	if not pupil.is_empty():
		Residents.abort_task(v, pupil, "")
		pupil.call = name_of(v, pupil)
		pupil.merge({"home": r.home, "special": r.special, "variant": v.SPECIALISTS[r.special].palette, "pin": -1}, true)
		pupil.erase("learns")
	var next := heir(v, r.home, r.id)
	if not next.is_empty():
		v.residents.append(next)
		if r.id in next.parents:
			v.hearts[next.id] = maxi(2, mini(hearts, 2))
			if int(r.get("pin", -1)) >= 0: next.pin = r.pin
	Residents.sync_population(v)
	if not pupil.is_empty(): next = pupil
	elif r.has("special"):
		for o in v.residents:
			if o.home == r.home:
				var names: Array = Content.CHILD_NAMES
				o.call = names[absi(hash([o.id, 5])) % names.size()]
				o.since = v.elapsed
				next = o
	v.notice = "%s ist heute Nacht friedlich eingeschlafen. %s.%s" % [who, words, " %s führt die Arbeit weiter." % name_of(v, next) if not next.is_empty() else ""]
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

# ------------------------------------------------------------- teaching

## The youngest single without children learns from a special woodling who has
## become old, one new apprentice a day.
static func _apprentice(v) -> void:
	for r in v.residents:
		if not r.has("special") or r.has("pupil") or not Residents.old(v, r): continue
		var best := {}
		for o in v.residents:
			if _single(v, o) and kids_of(v, o.id).is_empty() and (best.is_empty() or o.since > best.since): best = o
		if best.is_empty(): return
		r.pupil = best.id
		best.learns = r.id
		v.notice = "%s geht ab heute bei %s in die Lehre und übernimmt später das Haus." % [name_of(v, best), name_of(v, r)]
		return

## One lesson every morning beside the master.
static func lesson(v, r: Dictionary) -> bool:
	var today := int(v.elapsed / DAY)
	if not r.has("learns") or r.get("lesson", -1) == today or fmod(v.elapsed, DAY) > 60.0: return false
	var master := person(v, int(r.learns))
	if master.is_empty() or master.trapped: return false
	r.lesson = today
	var here := Residents._cell(r)
	var c := Walkers.near(v, here, Residents._cell(master), 1, int(r.id) + today)
	if c == here and Vector2(here).distance_to(Vector2(master.x, master.y)) > 2.0: return false
	return Residents._start(v, r, {"type": "learn", "time": 16.0, "spot_x": float(c.x), "spot_y": float(c.y)})

const STORY := 32.0

static func _teller(v) -> Dictionary:
	for r in v.residents: if r.task.get("type", "") == "tell": return r
	return {}

## One story each afternoon from every old woodling, one at a time.
static func tell(v, r: Dictionary) -> bool:
	var today := int(v.elapsed / DAY)
	if fmod(v.elapsed, DAY) > NIGHT[0] - 45.0 or r.get("told", -1) == today or not _teller(v).is_empty(): return false
	if not children(v).any(func(w): return not w.hidden and Walkers.cell(w).distance_squared_to(Residents._cell(r)) < 400): return false
	r.told = today
	var mid: Array = Feasts.cells(v)
	var here := Residents._cell(r)
	var c := Walkers.near(v, here, mid[0] + Vector2i(2, 2) if not mid.is_empty() else here, 2, int(v.elapsed))  # in front, where trees hide nobody
	return Residents._start(v, r, {"type": "tell", "time": STORY, "spot_x": float(c.x), "spot_y": float(c.y)})

## Children sit down in front of somebody who tells a story.
static func _listen(v, w: Dictionary) -> bool:
	var r := _teller(v)
	if r.is_empty() or int(r.task.step) != 1 or float(r.at) > 18.0: return false
	var at := Vector2(r.x, r.y)
	if at.distance_to(Vector2(w.x, w.y)) > 14.0: return false
	var taken: Array = children(v).filter(func(o): return o.id != w.id and o.status == "Hört eine Geschichte" and not Walkers.idle(o)).map(func(o): return Vector2(o.goal[0], o.goal[1]) if not o.goal.is_empty() else Vector2(o.x, o.y))
	for off in [Vector2(0.95, 0.25), Vector2(0.25, 0.95), Vector2(1.0, 1.0), Vector2(1.35, -0.4), Vector2(-0.4, 1.35)]:
		var p: Vector2 = at + off
		var c := Vector2i(roundi(p.x), roundi(p.y))
		if taken.any(func(o): return o.distance_to(p) < 0.4) or not v.walkable(c) or not Nav.reachable(v, Walkers.cell(w), c): continue
		w.status = "Hört eine Geschichte"
		w.watch = [at.x, at.y]
		# About 1.3 seconds for a cell of the way.
		Walkers.send(w, p, maxf(4.0, STORY - float(r.at) - at.distance_to(Vector2(w.x, w.y)) * 1.3), "sit")
		return true
	return false

# ------------------------------------------------------------- playing

static func _plays(v, w: Dictionary) -> bool:
	return not w.has("play") and not w.hidden and v.elapsed >= float(w.get("tired", 0.0)) and w.status == "Spielt im Dorf" and age(v, w) >= SMALL and not grown(v, w)

## Two throw a ball, up to four play tag.
static func _start_game(v, w: Dictionary, mid: Vector2i, salt: int) -> bool:
	var others: Array = children(v).filter(func(o): return o.id != w.id and _plays(v, o) and Vector2(o.x, o.y).distance_to(Vector2(w.x, w.y)) < 9.0)
	if others.is_empty() or v.elapsed < float(w.get("tired", 0.0)) or not _teller(v).is_empty() or absi(salt) % 4 == 0: return false
	var g := {"kind": "ball" if absi(salt) % 4 == 1 else "fangen", "kids": [w], "until": v.elapsed + 24.0, "since": -1.0, "it": w, "next": 0.0}
	if g.kind == "ball":
		var here := Walkers.cell(w)
		var a := Walkers.near(v, here, mid, 4, salt)
		for d in [Vector2i(2, -2), Vector2i(2, 0), Vector2i(0, 2)]:
			if not v.walkable(a + d) or not Residents._segment_free(v, Vector2(a), Vector2(a + d)): continue
			g.kids.append(others[0])
			Walkers.send(w, Vector2(a), 30.0)
			Walkers.send(others[0], Vector2(a + d), 30.0)
			w.watch = [a.x + d.x, a.y + d.y]
			others[0].watch = [a.x, a.y]
			break
		if g.kids.size() < 2: return false
	else: g.kids.append_array(others.slice(0, 3))
	for o in g.kids:
		o.play = true
		o.status = "Spielt Ball" if g.kind == "ball" else "Spielt Fangen"
	v.games.append(g)
	return true

static func _end_game(v, g: Dictionary) -> void:
	v.games.erase(g)
	for o in g.kids:
		for k in ["play", "hurry", "watch"]: o.erase(k)
		o.wait = 0.0
		o.goal = []
		o.path = []
		o.tired = v.elapsed + 14.0

static func _play(v, _dt: float) -> void:
	var t: float = fmod(v.elapsed, DAY)
	var teller := _teller(v)
	for g in v.games.duplicate():
		if not teller.is_empty() and int(teller.task.step) == 1 or v.elapsed >= g.until or t >= NIGHT[0] or Weather.storm(v) or Feasts.gathering(v) or not g.kids.all(func(o): return person(v, o.id).has("walker")):
			_end_game(v, g)
		elif g.kind == "ball": _ball(v, g)
		else: _tag(v, g)

const THROW := 1.5  # seconds from hand to hand

## Where the ball is: [from, to, 0..1], [] before the first throw.
static func ball(v, g: Dictionary) -> Array:
	if g.kind != "ball" or g.since < 0.0: return []
	var n: float = (v.elapsed - float(g.since)) / THROW
	var a: Dictionary = g.kids[int(n) % 2]
	var b: Dictionary = g.kids[1 - int(n) % 2]
	return [Vector2(a.x, a.y), Vector2(b.x, b.y), clampf(fmod(n, 1.0) / 0.75, 0.0, 1.0)]

static func _ball(v, g: Dictionary) -> void:
	if g.since < 0.0:
		if g.kids.any(func(o): return o.fails > 0): g.until = v.elapsed
		elif g.kids.all(func(o): return o.goal.is_empty()):
			g.since = v.elapsed
			g.until = v.elapsed + THROW * 12.0
		return
	var n: float = (v.elapsed - float(g.since)) / THROW
	g.kids[int(n) % 2].pose = "clap" if fmod(n, 1.0) < 0.2 else "idle"
	g.kids[1 - int(n) % 2].pose = "clap" if fmod(n, 1.0) > 0.6 else "idle"

static func _tag(v, g: Dictionary) -> void:
	var it: Dictionary = g.it
	var at := Vector2(it.x, it.y)
	var prey := {}
	for o in g.kids:
		if o.id == it.id: continue
		if prey.is_empty() or Vector2(o.x, o.y).distance_to(at) < Vector2(prey.x, prey.y).distance_to(at): prey = o
		if not Walkers.idle(o): continue
		o.hurry = 1.45
		var here := Walkers.cell(o)
		var best := here
		for i in range(4):
			var c := Walkers.near(v, here, here, 3, hash([o.id, i, int(v.elapsed * 10.0)]))
			if Vector2(c).distance_to(at) > Vector2(best).distance_to(at): best = c
		# Whoever runs too far from the place turns back.
		var mid: Array = Feasts.cells(v)
		if not mid.is_empty() and Vector2(best).distance_to(Vector2(mid[0])) > 9.0: best = Walkers.near(v, here, mid[0], 3, int(v.elapsed))
		Walkers.send(o, Vector2(best), 0.4, "clap")
	if v.elapsed < g.next: return
	if Vector2(prey.x, prey.y).distance_to(at) < 0.6:
		g.it = prey
		g.next = v.elapsed + 1.4
		Walkers.send(prey, Vector2(prey.x, prey.y), 1.4, "look")
		it.goal = []
		it.wait = 0.0
		return
	g.next = v.elapsed + 0.6
	it.hurry = 1.7
	Walkers.send(it, Vector2(Walkers.cell(prey)), 0.3, "look")

# ------------------------------------------------------------- children

## The children go first in the procession of lights.
static func _marches(v, w: Dictionary) -> bool:
	var today := int(v.elapsed / DAY)
	if w.item != "lantern":
		if w.get("marched", -1) == today or not Feasts.marches(v, children(v).find(w)): return false
		w.marched = today
		w.stop = -1
		w.item = "lantern"
		w.goal = []
		w.wait = 0.0
		w.status = "Zieht mit der Laterne"
	if not Walkers.idle(w): return true
	w.stop += 1
	var route := Feasts.route(v)
	if w.stop >= route.size() or not Nav.reachable(v, Walkers.cell(w), route[w.stop]):
		w.item = ""
		return false
	Walkers.send(w, Vector2(route[w.stop]), 0.0)
	return true

static func _guide(v, w: Dictionary) -> void:
	var t: float = fmod(v.elapsed, DAY)
	var here := Walkers.cell(w)
	var home: Vector2i = v.anchor_of(w.home)
	var doors: Array = v.entrances(home) if home.x >= 0 else []
	if Feasts.gathering(v):
		w.hidden = false
		if _marches(v, w): return
		var spot := Feasts.spot(v, v.residents.size() + 2 + children(v).find(w))
		if w.status != "Feiert mit" and not spot.is_empty() and Nav.reachable(v, here, spot[0]):
			w.status = "Feiert mit"
			Walkers.send(w, spot[1], 60.0, "dance" if int(w.id) % 2 == 0 else "clap")
		return
	if w.item != "": w.item = ""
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
	if w.has("play") or not Walkers.idle(w): return
	w.erase("watch")
	if _listen(v, w): return
	var salt := hash([w.id, int(v.elapsed)])
	var years := age(v, w)
	if years >= SMALL and years < CHILDHOOD and t < SCHOOL_ENDS - 15.0:
		for b in v.buildings.values():
			if b.type != "Schule": continue
			var gates: Array = v.entrances(v.anchor_of(b.id))
			# Everybody at the door that faces the viewer, so that the rows are seen.
			gates = gates.filter(func(g): return Nav.reachable(v, here, g))
			if gates.is_empty(): continue
			gates.sort_custom(func(a, b): return a.x + a.y > b.x + b.y)
			w.status = "Lernt in der Waldschule"
			if int(w.lesson_day) != int(v.elapsed / DAY):
				w.lesson_day = int(v.elapsed / DAY)
				w.lessons = int(w.lessons) + 1
			# In rows of three in front of the door, eyes on the school.
			var gate := Vector2(gates[0])
			var school: Vector2 = Vector2(v.anchor_of(b.id)) + Vector2(v.DEFS.Schule.size - Vector2i.ONE) * 0.5
			var to := (school - gate).normalized()
			var seat := children(v).find(w)
			Walkers.send(w, gate + Vector2(-to.y, to.x) * ((seat % 3) - 1.0) * 0.42 - to * (0.4 * (seat / 3 % 3) - 0.1), SCHOOL_ENDS - t, "sit")
			w.watch = [school.x, school.y]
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
		if _start_game(v, w, mid, salt): return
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
