extends SceneTree
## Age and farewell: when, how it is settled, special woodlings, twenty years.
const Model = preload("res://scripts/village.gd")
const Families = preload("res://scripts/sim/families.gd")
const Residents = preload("res://scripts/sim/residents.gd")
const Favors = preload("res://scripts/sim/favors.gd")
const Help = preload("res://tests/familien_test.gd")
const DAY := 240.0
var checks := 0
var failures := 0

func verify(ok: bool, text: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(text)

func _initialize() -> void:
	var parts := OS.get_cmdline_user_args()
	for part in ["ageing", "rules", "any_time", "heirs", "special", "apprentice", "twenty_years"]:
		if parts.is_empty() or part in parts[0].split(","): call(part)
	print("MOOSWINKEL ALTER: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func ageing() -> void:
	var v = Help.town()
	var r: Dictionary = v.residents[0]
	r.since = v.elapsed
	verify(not Residents.old(v, r) and is_equal_approx(Residents.zeal(v, r), 1.0), "Young")
	r.since = v.elapsed - (r.life - 11.0) * DAY
	verify(Residents.old(v, r) and is_equal_approx(Residents.zeal(v, r), 0.75), "Slower in the last year")
	v.elapsed = DAY * 2.0 + 90.0
	v.family.day = 2
	Residents.abort_task(v, r, "")
	for i in range(20): v.tick(1.0)
	verify(not r.task.get("type", "") in ["work", "wood", "stone", "fish"], "No work in the afternoon: %s" % r.task.get("type", ""))

func rules() -> void:
	var v = Help.town()
	for r in v.residents: r.since = v.elapsed - 100.0 * DAY
	v.elapsed = DAY * 3.0 - 1.0
	v.family.day = 2
	for d in range(3, 9):
		var before: int = v.passed.size()
		v.elapsed = DAY * d + 1.0
		Families.step(v, 0.1)
		verify(v.passed.size() - before == (0 if d % 3 == 1 else 1), "Day %d: one farewell at most, none on a feast day" % d)
		verify(Help.wrong(v) == "", Help.wrong(v))
	var last: Dictionary = v.passed[-1]
	verify(last.name != "" and last.text.contains("Dorfjahre alt"), "There are words for it: " + last.text)
	# Hunger and storms never end a life.
	v = Help.town()
	for r in v.residents: r.since = v.elapsed
	v.resources.nahrung = 0
	for i in range(1200):
		v.resources.nahrung = 0
		v.tick(1.0)
	verify(v.passed.is_empty(), "Nobody starves")
	# An accepted request protects.
	v = Help.town()
	for r in v.residents: r.since = v.elapsed
	var r: Dictionary = v.residents[1]
	r.since = v.elapsed - 100.0 * DAY
	v.favors = [{"rid": r.id, "taken": true}]
	Families._farewells(v, 2)
	verify(v.passed.is_empty(), "Not while you do a favour")
	v.favors[0].taken = false
	Families._farewells(v, 2)
	verify(v.passed.size() == 1 and v.favors.is_empty(), "An open wish goes quietly")
	while v.passed.size() < Families.KEPT: v.passed.append({"name": "A", "text": "b", "day": 1})
	Families.farewell(v, v.residents[0])
	verify(v.passed.size() == Families.KEPT, "The list stays short")

## A farewell in the middle of anything: nothing is lost, nothing stays reserved.
func any_time() -> void:
	var seen := {}
	var v = Help.town()
	for kind in ["Forsthaus", "Steinbruch"]: Help.build(v, kind)
	for k in ["holz", "stein", "nahrung"]: v.resources[k] = 40
	Residents.sync_population(v)
	for i in range(1700):
		v.tick(0.7)
		if v.resources.nahrung < 20: v.resources.nahrung = 60
		if i % 5: continue
		for r in v.residents:
			var what := "%s/%s%s" % [r.task.get("type", "-"), str(r.task.get("step", 0)), "+" if not r.carry.is_empty() else ""]
			if seen.has(what): continue
			seen[what] = true
			var copy = Model.new()
			copy.restore(JSON.parse_string(JSON.stringify(v.serialize())))
			var twin := Families.person(copy, r.id)
			var had := {}
			for k in twin.carry: had[k] = int(copy.resources.get(k, 0)) + int(twin.carry[k])
			var room := {}
			for k in had: room[k] = copy.capacity(k)
			var wishes: int = copy.wishes_done  # a wish may take the goods from the store at once
			Families.farewell(copy, twin)
			for k in had: verify(copy.wishes_done > wishes or int(copy.resources.get(k, 0)) >= mini(had[k], room[k]), "%s: carried %s reaches the store" % [what, k])
			verify(Families.person(copy, r.id).is_empty() and Help.wrong(copy) == "", "%s: %s" % [what, Help.wrong(copy)])
			for j in range(15): copy.tick(1.0)
			verify(Help.wrong(copy) == "", "%s, later: %s" % [what, Help.wrong(copy)])
			var saved = Model.new()
			verify(saved.restore(JSON.parse_string(JSON.stringify(copy.serialize()))) and saved.passed.size() == copy.passed.size(), "Saved afterwards")
			break
	print("  Abschied bei %d Tätigkeiten, davon %d mit Ware" % [seen.size(), seen.keys().filter(func(k): return k.ends_with("+")).size()])
	verify(seen.size() >= 12, "Many situations: %s" % [seen.keys()])
	verify(seen.keys().any(func(k): return k.ends_with("+")), "Also while carrying")

func heirs() -> void:
	var v = Help.town()
	var a: Dictionary = v.residents[0]
	var b: Dictionary = v.residents[1]
	Families.pair(v, a, b)
	var w := Families.born(v, a)
	w.born = v.elapsed - 13.0 * DAY
	var job := -1
	for x in v.buildings.values(): if v.is_workplace(x.type): job = x.id
	verify(Residents.assign(v, a, job) == "", "A fixed place")
	v.hearts[a.id] = 4
	var home: int = a.home
	Families.farewell(v, a)
	var next := Families.person(v, w.id)
	verify(not next.has("walker") and next.home == home, "The child takes the bed")
	verify(int(next.get("pin", -1)) == job and Favors.hearts(v, next.id) == 2, "It takes over place and friendship")
	verify(int(b.get("mate", -1)) < 0 and not v.hearts.has(a.id), "Nothing points at the dead")
	verify(b.task.get("type", "") == "stroll", "The family comes together")
	verify(v.passed[-1].text.contains("Paar") and v.passed[-1].text.contains("ein Kind") and v.passed[-1].text.contains("befreundet"), v.passed[-1].text)
	verify(Help.wrong(v) == "", Help.wrong(v))

func special() -> void:
	for kind in Model.DEFS:
		if not Model.DEFS[kind].has("special"): continue
		var v = Help.town()
		Help.build(v, kind)
		var key: String = Model.DEFS[kind].special
		var r: Dictionary = v.residents.filter(func(o): return o.get("special", "") == key)[0]
		var was := Families.name_of(v, r)
		Families.farewell(v, r)
		var next: Array = v.residents.filter(func(o): return o.get("special", "") == key)
		verify(next.size() == 1 and v.has_special(key) and next[0].id != r.id, kind + ": somebody follows at once")
		verify(next[0].call != "" and Families.name_of(v, next[0]) != was, kind + ": with a name of their own")
		verify(Help.wrong(v) == "", Help.wrong(v))

func apprentice() -> void:
	var v = Help.town()
	var kind: String = Model.DEFS.keys().filter(func(k): return Model.DEFS[k].has("special"))[0]
	Help.build(v, kind)
	for r in v.residents: r.since = v.elapsed
	var master: Dictionary = v.residents.filter(func(r): return r.has("special"))[0]
	Families._apprentice(v)
	verify(not master.has("pupil"), "Not while the master is young")
	master.since = v.elapsed - (master.life - 11.0) * DAY
	v.elapsed = DAY * 2.0 - 0.5
	v.family.day = 1
	for i in range(20): v.tick(0.1)
	var pupil := Families.person(v, int(master.get("pupil", -1)))
	verify(not pupil.is_empty() and pupil.learns == master.id, "In the last year somebody learns")
	var learned := false
	for i in range(550):
		v.tick(0.1)
		learned = learned or pupil.task.get("type", "") == "learn" and int(pupil.task.step) == 1
	verify(learned, "A lesson in the morning")
	var copy = Model.new()
	verify(copy.restore(JSON.parse_string(JSON.stringify(v.serialize()))) and int(Families.person(copy, master.id).get("pupil", -1)) == pupil.id, "The apprentice is saved")
	var called := Families.name_of(v, pupil)
	var home: int = master.home
	Families.farewell(v, master)
	verify(pupil.home == home and pupil.special == master.special and Families.name_of(v, pupil) == called and not pupil.has("learns"), "The apprentice takes over with the own name")
	verify(pupil.variant == Model.SPECIALISTS[pupil.special].palette and v.has_special(pupil.special), "Costume and effect go on")
	verify(Help.wrong(v) == "", Help.wrong(v))
	# An apprentice who moves away is replaced.
	var second: Dictionary = Families.person(copy, int(Families.person(copy, master.id).pupil))
	copy.remove(copy.anchor_of(second.home))
	copy.tick(0.2)
	verify(not Families.person(copy, master.id).has("pupil"), "Nobody learns from far away")
	Families._apprentice(copy)
	verify(Families.person(copy, master.id).has("pupil") and Help.wrong(copy) == "", "Somebody else takes the place")

## Twenty years: ten seconds of every village day are simulated, the rest is skipped.
func twenty_years() -> void:
	var v = Help.town(3)
	for kind in Model.DEFS: if Model.DEFS[kind].has("special"):
		Help.build(v, kind)
		break
	var special: String = v.residents.filter(func(r): return r.has("special"))[0].special
	var young := 0
	var gap := false
	var bad := ""
	for d in range(240):
		var before: int = v.passed.size()
		v.elapsed = (d + 1) * DAY - 0.5
		v.resources.nahrung = 100
		v.hungry = false
		for i in range(100):
			v.tick(0.1)
			gap = gap or not v.has_special(special)
		if bad == "": bad = Help.wrong(v)
		verify(v.passed.size() - before <= (0 if (d + 1) % 3 == 1 else 1), "Day %d: one farewell at most" % (d + 1))
		if d % 20 == 0:
			var copy = Model.new()
			verify(copy.restore(JSON.parse_string(JSON.stringify(v.serialize()))) and copy.passed.size() == mini(200, v.passed.size()) and Help.wrong(copy) == "", "Year %d loads: %s" % [d / 12, Help.wrong(copy)])
	for r in v.residents: if r.has("parents"): young += 1
	print("  20 Jahre: %d Waldlinge, %d Geburten, %d Abschiede, %d im Dorf geboren" % [v.residents.size(), v.family.births, v.passed.size(), young])
	verify(bad == "", "Always in order: " + bad)
	verify(not gap, "The special effect never lapses")
	verify(v.passed.size() > v.residents.size() * 2 and int(v.family.generations) == 1, "Generations follow each other")
	verify(v.residents.all(func(r): return v.elapsed - r.since < (r.life + 20.0) * DAY), "Nobody is forgotten")
