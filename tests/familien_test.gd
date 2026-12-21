extends SceneTree
## Families: couples, children, school, growing up, beds, demolition, saves.
const Model = preload("res://scripts/village.gd")
const Families = preload("res://scripts/sim/families.gd")
const Residents = preload("res://scripts/sim/residents.gd")
const Walkers = preload("res://scripts/sim/walkers.gd")
const DAY := 240.0
var checks := 0
var failures := 0

func verify(ok: bool, text: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(text)

static func town(tier := 2):
	var v = Model.new()
	v.seed()
	v.xp = Model.xp_for_level(12)
	v.quest = Model.QUESTS.size()
	for at in [[Vector2i(7, 13), "Haus"], [Vector2i(17, 13), "Haus"], [Vector2i(17, 10), "Baeckerei"]]: v.insert(at[0], at[1])
	for b in v.buildings.values(): if b.type == "Haus": b.tier = tier
	Residents.sync_population(v)
	v.resources.nahrung = 100
	return v

## Builds on the first free spot.
static func build(v, kind: String) -> void:
	for y in range(4, 24):
		for x in range(4, 28):
			if v.can_place(Vector2i(x, y), kind):
				v.insert(Vector2i(x, y), kind)
				Residents.sync_population(v)
				return
	push_error("No room for " + kind)

static func beds(v) -> int:
	var n := 0
	for b in v.buildings.values(): n += 2 * int(b.tier) if b.type == "Haus" else 1 if v.DEFS[b.type].has("special") else 0
	return n

## What must hold at any moment; returns the first thing that is wrong.
static func wrong(v) -> String:
	if v.residents.size() != beds(v): return "%d woodlings for %d beds" % [v.residents.size(), beds(v)]
	var known := {}
	for r in v.residents + v.walkers:
		if known.has(r.id): return "number %d twice" % r.id
		known[r.id] = r
		if r.id >= v.next_rid: return "number %d is given again" % r.id
	for r in v.residents:
		var m := int(r.get("mate", -1))
		if m >= 0 and (not known.has(m) or int(known[m].get("mate", -1)) != r.id): return "mate of %d" % r.id
		if v.anchor_of(r.home).x < 0: return "home of %d" % r.id
	var kids := Families.children(v)
	if kids.size() > Families.MOST: return "too many children"
	for w in kids:
		if v.anchor_of(w.home).x < 0: return "home of child %d" % w.id
	for f in v.favors: if f.has("rid") and not known.has(int(f.rid)): return "request of %d" % int(f.rid)
	return ""

func again(v):
	var copy = Model.new()
	verify(copy.restore(JSON.parse_string(JSON.stringify(v.serialize()))), "The village loads")
	return copy

## A couple of the first house with a child.
func family(v) -> Dictionary:
	var a: Dictionary = v.residents[0]
	for r in v.residents: if r.id != a.id and not r.has("special"):
		Families.pair(v, a, r)
		break
	return Families.born(v, a)

func _initialize() -> void:
	# Parts can be named on the command line, so that they can run side by side.
	var parts := OS.get_cmdline_user_args()
	for part in ["couples", "childhood", "beds_first", "demolition", "saves", "games", "years"]:
		if parts.is_empty() or part in parts[0].split(","): call(part)
	print("MOOSWINKEL FAMILIEN: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func couples() -> void:
	var v = town()
	var w := family(v)
	var a: Dictionary = v.residents[0]
	var b := Families.person(v, a.mate)
	verify(a.home == b.home and wrong(v) == "", "A couple shares a house: " + wrong(v))
	verify(w.parents == [a.id, b.id] and Families.kids_of(v, a.id) == [w], "The child knows its parents")
	verify(Families.garland(v, a.home) and Families.lives_in(v, a.home), "The house wears a garland")
	verify(Families.related(a, w) and not Families.related(a, b), "Relatives are known")
	verify(v.population() == beds(v), "A child takes no bed")
	v.hungry = true
	var before := Families.children(v).size()
	for d in range(12): Families._birth(v, d)
	verify(Families.children(v).size() == before, "No child while the village is hungry")
	v.hungry = false
	a.last = -INF
	b.last = -INF
	a.wed = -INF
	b.wed = -INF
	for d in range(12): Families._birth(v, d)
	verify(Families.children(v).size() == before, "One child at a time for each couple")

func childhood() -> void:
	var v = town(1)
	v.elapsed = DAY * 3.0
	v.family.day = 3
	build(v, "Schule")
	var w := family(v)
	var seen := {}
	for d in range(12):
		for i in range(240):
			v.tick(1.0)
			seen[w.status] = true
			if w.status == "Lernt in der Waldschule" and Walkers.idle(w) == false and w.goal.is_empty(): seen["sits"] = w.anim == "sit" and w.has("watch")
		verify(wrong(v) == "", "Day %d of childhood: %s" % [d, wrong(v)])
		var copy = again(v)
		var twin := Families.person(copy, w.id)
		verify(not twin.is_empty() and twin.call == w.call and twin.parents == w.parents and is_equal_approx(twin.born, w.born) and twin.lessons == w.lessons, "Day %d: the child is saved" % d)
		verify(is_equal_approx(copy.residents[0].since, v.residents[0].since) and copy.residents[0].life == v.residents[0].life, "Ages are saved")
	for s in ["Bleibt bei den Eltern", "Spielt im Dorf", "Schläft"]: verify(seen.has(s), "A child does: %s (%s)" % [s, seen.keys()])
	verify(seen.has("Lernt in der Waldschule") and w.lessons >= Families.LESSONS, "It goes to school: %d" % w.lessons)
	verify(seen.get("sits", false), "At school it sits and looks at the school")
	v.tick(1.0)
	verify(Families.grown(v, w) and w.told, "It has grown up")
	verify(Families.person(v, w.id).has("walker"), "Without a bed it waits at home")
	var house: Vector2i = v.anchor_of(w.home)
	var count: int = v.residents.size()
	v.buildings[house].tier = 2
	Residents.sync_population(v)
	var r := Families.person(v, w.id)
	verify(not r.has("walker") and r.call == w.call and r.school and r.home == w.home, "It moves into the new bed")
	verify(v.residents.size() == count + 2 and wrong(v) == "", "Newcomers take the rest: " + wrong(v))
	verify(is_equal_approx(Residents.zeal(v, r), 1.1), "School makes 10 % faster")
	for i in range(100): v.tick(1.0)
	verify(not r.task.is_empty() or r.status != "", "It works like everybody")

func beds_first() -> void:
	var v = town()
	var w := family(v)
	w.born = v.elapsed - DAY * 13.0
	build(v, "Haus")
	verify(not Families.person(v, w.id).has("walker"), "A grown child goes before newcomers")
	verify(wrong(v) == "", wrong(v))
	var special: String = Model.DEFS.keys().filter(func(k): return Model.DEFS[k].has("special"))[0]
	var second := Families.born(v, v.residents[0])
	second.born = v.elapsed - DAY * 13.0
	build(v, special)
	verify(Families.person(v, second.id).has("walker") and v.has_special(Model.DEFS[special].special), "A special house gets its special woodling")

func demolition() -> void:
	for years in [0.0, 5.0, 13.0]:
		for part in ["both", "one"]:
			var v = town()
			var w := family(v)
			w.born = v.elapsed - DAY * years
			var a: Dictionary = v.residents[0]
			var b := Families.person(v, a.mate)
			var house: int = a.home
			if part == "one": b.home = v.residents.filter(func(r): return r.home != house)[0].home
			if part == "one": Residents.sync_population(v)
			var stays: bool = part == "one" and not Families.person(v, b.id).is_empty()
			for i in range(30): v.tick(1.0)
			if Families.person(v, w.id).is_empty() or not Families.person(v, w.id).has("walker"): continue
			v.remove(v.anchor_of(house))
			v.tick(0.1)
			verify(v.anchor_of(house).x < 0, "The house is gone")
			verify(Families.person(v, w.id).is_empty() != stays, "Child with %s parents leaving, age %d" % [part, years])
			verify(wrong(v) == "", "After demolition: " + wrong(v))
			for i in range(60): v.tick(1.0)
			verify(wrong(v) == "", "A minute later: " + wrong(v))

func saves() -> void:
	var v = town()
	var w := family(v)
	var data: Dictionary = JSON.parse_string(JSON.stringify(v.serialize()))
	verify(Families.clean_name("  Ein viel zu langer Name\n%s ").length() <= 16 and Families.clean_name(5) == "", "Names are cut")
	# An older save knows neither families nor ages.
	var old: Dictionary = data.duplicate(true)
	old.erase("families")
	old.erase("walkers")
	for r in old.residents: for k in ["mate", "parents", "kids", "call", "school", "since", "life", "wed", "last"]: r.erase(k)
	old.elapsed = 5000.0
	var copy = Model.new()
	verify(copy.restore(old) and Families.children(copy).is_empty() and copy.passed.is_empty(), "An older save loads")
	for r in copy.residents:
		var spent: float = (copy.elapsed - r.since) / DAY
		verify(spent >= 12.0 and spent <= 43.0 and r.life - spent >= 12.0, "Scattered ages, a year at least is left: %.1f of %d" % [spent, r.life])
		verify(int(r.get("mate", -1)) < 0, "Nobody is a couple yet")
	# Broken parts must never stop the village from loading.
	for bad in [null, 5, [], {"state": 3, "passed": "x"}, {"state": {"day": "x", "births": -4}, "passed": [1, {}, {"name": 4, "text": "", "day": 0}]}]:
		var broken: Dictionary = data.duplicate(true)
		broken.families = bad
		var c = Model.new()
		verify(c.restore(broken) and c.passed.is_empty() and c.family.births >= 0, "Broken families: %s" % [bad])
	for field in {"born": "x", "parents": 7, "call": 3, "home": 99999, "lessons": "viel"}.keys():
		var broken: Dictionary = data.duplicate(true)
		for row in broken.walkers: if int(row.id) == w.id: row[field] = {"born": "x", "parents": 7, "call": 3, "home": 99999, "lessons": "viel"}[field]
		var c = Model.new()
		verify(c.restore(broken) and wrong(c) == "", "Broken child, %s: %s" % [field, wrong(c)])
		for i in range(20): c.tick(1.0)
	for field in ["mate", "since", "life", "parents", "call", "kids"]:
		for value in ["x", -5, 1e12, null, [], {}]:
			var broken: Dictionary = data.duplicate(true)
			broken.residents[0][field] = value
			var c = Model.new()
			verify(c.restore(broken) and wrong(c) == "", "Broken woodling, %s = %s: %s" % [field, value, wrong(c)])
			c.tick(1.0)

## Children play tag and ball and listen to the old.
func games() -> void:
	var v = town()
	v.elapsed = DAY * 2.0 + 10.0
	v.family.day = 2
	for r in v.residents: r.since = v.elapsed
	for i in range(4): family(v).born = v.elapsed - DAY * 6.0
	var elder: Dictionary = v.residents[-1]
	elder.since = v.elapsed - (elder.life - 6.0) * DAY
	var seen := {}
	var catchers := {}
	var bad := ""
	for i in range(1280):
		v.tick(0.1)
		for g in v.games:
			seen[g.kind] = true
			if g.kind == "fangen": catchers[g.it.id] = true
			if not Families.ball(v, g).is_empty(): seen.flies = true
			for w in g.kids: if not v.walkable(Walkers.cell(w)): bad = "child in a wall"
		if elder.task.get("type", "") == "tell" and v.walkers.any(func(w): return w.pose == "sit" and w.goal.is_empty() and w.status == "Hört eine Geschichte"): seen.story = true
		if i == 600:
			var copy = again(v)
			for k in range(300): copy.tick(0.1)
			verify(wrong(copy) == "", "Loads in the middle of a game: " + wrong(copy))
	for k in ["ball", "flies", "fangen", "story"]: verify(seen.has(k), "Seen: %s (%s)" % [k, seen.keys()])
	verify(catchers.size() >= 2, "Catching takes turns")
	verify(bad == "" and wrong(v) == "", bad + wrong(v))
	for i in range(300): v.tick(0.1)
	verify(v.games.is_empty() and not v.walkers.any(func(w): return w.has("play")), "Night ends the games")

## Five village years, every step simulated.
func years() -> void:
	var v = town()
	var most := 0
	var hungry := 0
	var last_births := 0
	var bad := ""
	for d in range(60):
		for i in range(240):
			v.tick(1.0)
			if bad == "": bad = wrong(v)
			if v.hungry: hungry += 1
		most = maxi(most, Families.children(v).size())
		verify(int(v.family.births) - last_births <= 1, "One birth a day at most")
		last_births = v.family.births
		if v.resources.nahrung < 40: v.resources.nahrung += 30  # the player's harvest
	verify(bad == "", "Always in order: " + bad)
	var grown: int = v.residents.filter(func(r): return r.has("parents")).size()
	print("  5 Jahre: %d Waldlinge, %d Geburten, höchstens %d Kinder, %d selbst großgezogen, %d Abschiede, %d s Hunger" % [v.residents.size(), v.family.births, most, grown, v.passed.size(), hungry])
	verify(v.family.births >= 5 and most <= maxi(1, v.residents.size() / 6), "Children are born, not too many")
	verify(grown >= 3, "Children took over places")
