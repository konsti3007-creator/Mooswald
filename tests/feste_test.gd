extends SceneTree
## Feasts of the seasons: calendar, wish, evening at the village centre,
## effects, gifts and saves.
const Model = preload("res://scripts/village.gd")
const Feasts = preload("res://scripts/sim/feasts.gd")
const Weather = preload("res://scripts/sim/weather.gd")
const Society = preload("res://scripts/sim/society.gd")
const Progress = preload("res://scripts/sim/progress.gd")
const Content = preload("res://scripts/data/content.gd")
const DAY := 240.0
var checks := 0
var failures := 0

func verify(ok: bool, text: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(text)

func town():
	var v = Model.new()
	v.seed()
	v.xp = Model.xp_for_level(8)
	v.quest = Model.QUESTS.size()
	for k in v.resources: v.resources[k] = 60
	v.resources.muenzen = 5000
	for at in [[Vector2i(7, 13), "Haus"], [Vector2i(17, 13), "Haus"], [Vector2i(17, 10), "Baeckerei"]]:
		verify(v.place(at[0], at[1]), "%s stands" % at[1])
	return v

## Puts the clock to a day, as if it had been reached by playing.
func jump(v, day: int, second := 0.0) -> void:
	v.elapsed = day * DAY + second
	v.last_day = day
	Feasts.day_begin(v)

func run_for(v, seconds: float) -> void:
	for i in range(int(seconds * 10.0)): v.tick(0.1)

func at_feast(v) -> int:
	return v.residents.filter(func(r): return r.task.get("type", "") == "feast").size()

func _initialize() -> void:
	calendar()
	wishes()
	evening()
	table_and_lights()
	effects()
	gifts()
	saves()
	print("MOOSWINKEL FESTE: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

## One year, played at different speeds and loaded again in the middle.
func calendar() -> void:
	for speed in [1, 4]:
		var v = town()
		v.speed = speed
		var seen: Array = []
		var evenings: Array = []
		var before := false
		var loaded := false
		while v.elapsed < 12 * DAY:
			v.resources.nahrung = 100
			v.tick(0.1)
			if Feasts.feast_day(v) and not before: seen.append(v.season())
			before = Feasts.feast_day(v)
			if before: verify(Weather.plan(int(v.elapsed / DAY)).kind == "sonne", "Feast days stay dry") if seen.size() > evenings.size() else null
			if Feasts.gathering(v) and evenings.size() < seen.size():
				evenings.append(v.season())
				if v.season() == 1 and not loaded:
					loaded = true
					var copy = Model.new()
					verify(copy.restore(JSON.parse_string(JSON.stringify(v.serialize()))), "Loads in the middle of a feast")
					verify(copy.feast.day == v.feast.day and Feasts.gathering(copy), "The feast goes on after loading")
					copy.speed = speed
					v = copy
		verify(seen == [0, 1, 2, 3], "Speed %d: every feast once a year: %s" % [speed, seen])
		verify(evenings == [0, 1, 2, 3], "Speed %d: every evening once: %s" % [speed, evenings])
	var small = Model.new()
	small.seed()
	jump(small, 1)
	verify(small.level() < 3 and not Feasts.feast_day(small) and small.feast.is_empty(), "No feasts below level 3")

func wishes() -> void:
	var v = town()
	jump(v, 3)
	verify(v.feast.day == 4 and v.notice.contains("Morgen") and v.feast.need.size() == 2, "The wish comes on the eve")
	for n in v.feast.need: for g in n.goods: verify(Model.NAMES.has(g), "%s is a good" % g)
	var held: Dictionary = v.resources.duplicate()
	for k in v.resources: v.resources[k] = 2
	Feasts.give(v)
	verify(not Feasts.big(v) and v.resources.values().min() >= 0, "A part can be given")
	v.resources = held
	verify(Feasts.can_give(v), "The rest can follow")
	var xp: int = v.xp
	Feasts.give(v)
	verify(Feasts.big(v) and v.feast_gifts.get("Lampionbaum", 0) == 1 and v.xp > xp, "A fulfilled wish makes a big feast")
	xp = v.xp
	Feasts.give(v)
	Feasts.check(v, true)
	verify(v.xp == xp and v.feast_gifts.Lampionbaum == 1, "The reward comes once")
	jump(v, 5)
	verify(v.feast.is_empty() and not Feasts.can_give(v), "The wish is over after the feast")
	# Spring counts flowers by itself.
	jump(v, 12)
	verify(v.feast.need.is_empty() and v.feast_count.get(0, 0) == 0, "Spring wishes for flowers")
	var n := Feasts.flowers(v)
	for c in Feasts.cells(v).slice(5):
		if Feasts.flowers(v) >= 6: break
		if v.placement_issue(c, "Blumenbeet") == "": v.place(c, "Blumenbeet")
	verify(Feasts.flowers(v) >= 6 and n < 6, "Six flowers stand")
	run_for(v, 12.0)
	verify(Feasts.big(v) and v.feast_count.get(0, 0) == 1, "The flowers count by themselves")
	# Harvest: three different kinds.
	jump(v, 6)
	verify(v.feast.need.size() <= 3 and v.feast.need.size() >= 1, "Harvest asks for up to three kinds")
	# The mini-game on the day itself.
	jump(v, 10)
	verify(not Feasts.big(v), "Small until something is given")
	Progress.game_end(v, "dorffest", "", 3, 100)
	verify(Feasts.big(v), "Three stars in the feast game make it big")

func evening() -> void:
	for centre in [true, false]:
		var v = town()
		if not centre: v.remove(v.centre(), false)
		verify((v.centre().x >= 0) == centre, "Village with and without the linden")
		jump(v, 4, 100.0)
		verify(at_feast(v) == 0, "Nobody is there in the afternoon")
		run_for(v, 40.0)
		var there: int = v.residents.filter(func(r): return r.task.get("type", "") == "feast" and r.anim in ["dance", "clap", "rest", "sit"]).size()
		verify(at_feast(v) >= v.residents.size() * 0.8, "%s: most come (%d of %d)" % [centre, at_feast(v), v.residents.size()])
		verify(there >= v.residents.size() * 0.6, "%s: they dance (%d of %d)" % [centre, there, v.residents.size()])
		var copy = Model.new()
		verify(copy.restore(JSON.parse_string(JSON.stringify(v.serialize()))), "Loads while everybody dances")
		run_for(copy, 5.0)
		verify(at_feast(copy) >= copy.residents.size() * 0.8, "They still dance after loading")
		run_for(v, 15.0)
		verify(at_feast(v) == 0, "Everybody goes home afterwards")
		run_for(v, 60.0)
		verify(v.residents.any(func(r): return not r.task.is_empty()), "Work goes on")
		jump(v, 5, 115.0)
		run_for(v, 10.0)
		verify(at_feast(v) == 0, "No gathering on other days")
	var empty = Model.new()
	empty.seed()
	empty.buildings.clear()
	empty.revision += 1
	verify(Feasts.cells(empty).is_empty() and Feasts.spot(empty, 3).is_empty(), "No building, no place")

## Autumn: they sit at the long table. Winter: they walk through the village.
func table_and_lights() -> void:
	var v = town()
	jump(v, 7, 100.0)
	verify(Feasts.table(v).size() == 1, "The table finds a place")
	run_for(v, 40.0)
	var seated: Array = v.residents.filter(func(r): return int(r.task.get("seat", 0)) != 0 and r.anim == "sit")
	verify(seated.size() >= mini(10, v.residents.size()) * 0.7, "They sit at the table: %d" % seated.size())
	for a in seated: for b in seated: verify(a.id == b.id or Vector2(a.x, a.y).distance_to(Vector2(b.x, b.y)) > 0.4, "Everybody has a seat")
	jump(v, 4)
	verify(Feasts.table(v).is_empty(), "No table in summer")
	jump(v, 10, 100.0)
	var route := Feasts.route(v)
	verify(route.size() >= 3 and route.all(func(c): return v.walkable(c)), "The procession has a way: %s" % [route])
	var most := 0
	var saved := false
	for i in range(49):
		run_for(v, 1.0)
		var on_way: int = v.residents.filter(func(r): return r.item == "lantern" and r.task.get("type", "") == "parade").size()
		most = maxi(most, on_way)
		if on_way >= 3 and not saved:
			saved = true
			var copy = Model.new()
			verify(copy.restore(JSON.parse_string(JSON.stringify(v.serialize()))), "Loads in the middle of the procession")
			run_for(copy, 40.0)
			verify(copy.residents.all(func(r): return r.item != "lantern"), "It ends after loading, too")
	verify(most >= v.residents.size() * 0.6, "Most walk with a lantern: %d" % most)
	run_for(v, 25.0)
	verify(v.residents.all(func(r): return r.item != "lantern" and r.task.get("type", "") != "parade"), "The lanterns are put away")

func effects() -> void:
	var v = town()
	jump(v, 2)
	var plain := Society.growth(v)
	jump(v, 13)
	verify(is_equal_approx(Society.growth(v), plain * 1.25), "Spring: everything grows faster")
	var bed: Dictionary = {}
	for b in v.buildings.values(): if b.type == "Feld": bed = b
	bed.merge({"sown": true, "progress": 1.0, "crop": "getreide", "ripe": 0.0}, true)
	jump(v, 6)
	var usual: Dictionary = v.harvest_yield(bed)
	jump(v, 7)
	var more: Dictionary = v.harvest_yield(bed)
	for k in usual: verify(more[k] == ceili(usual[k] * 1.25), "Harvest feast gives a quarter more")
	jump(v, 4, 20.0)
	for r in v.residents: r.energy = 0.6
	run_for(v, 20.0)
	verify(v.residents.all(func(r): return r.energy >= 0.6), "Nobody gets tired in the summer night")
	var eaten: Array = []
	for day in [9, 10]:
		jump(v, day, 55.0)
		var m: int = v.meals
		run_for(v, 10.0)
		eaten.append(v.meals - m)
	verify(eaten[1] < eaten[0] and eaten[1] > 0, "Half the food at the feast of lights: %s" % [eaten])

func gifts() -> void:
	var v = town()
	var free: Vector2i = Vector2i(-1, -1)
	for c in Feasts.cells(v): if v.placement_issue(c, "Blumenbeet") == "": free = c
	verify(v.placement_issue(free, "Bluetenbogen").contains("Geschenk") and not v.place(free, "Bluetenbogen"), "No gift, no arch")
	v.feast_gifts = {"Bluetenbogen": 1}
	verify(v.placement_issue(free, "Bluetenbogen") == "" and v.place(free, "Bluetenbogen") and v.feast_gifts.Bluetenbogen == 0, "The gift is placed")
	verify(v.remove(free) and v.feast_gifts.Bluetenbogen == 1, "Taking it away keeps the gift")
	verify(not Progress.page_done(v, "feste") and not v.place(free, "Festfeuer"), "The book page is open")
	for i in range(4): v.feast_count[i] = 1
	verify(Progress.page_done(v, "feste") and v.place(free, "Festfeuer"), "Four big feasts fill the page")
	for f in Content.FEASTS:
		verify(Model.DEFS.has(f.gift) and FileAccess.file_exists("res://assets/painted/natur/%s.png" % f.file) and FileAccess.file_exists("res://assets/painted/natur/%s.png" % Model.DEFS[f.gift].file), "%s has its pictures" % f.short)

func saves() -> void:
	var v = town()
	jump(v, 3)
	Feasts.give(v)
	var data: Dictionary = JSON.parse_string(JSON.stringify(v.serialize()))
	var copy = Model.new()
	verify(copy.restore(data) and Feasts.big(copy) and copy.feast_gifts == v.feast_gifts and copy.feast_count == v.feast_count, "Feasts are saved")
	data.erase("feasts")
	verify(copy.restore(data) and copy.feast.day == 4 and not Feasts.big(copy), "Older saves get a wish on the eve")
	for bad in ["x", 5, [], {"now": 3, "count": "x", "gifts": [1]}, {"now": {"need": [1]}, "count": {"9": 2, "a": 1, "1": NAN}, "gifts": {"Haus": 5, "Erntewagen": "viele"}}, {"now": {"day": "x", "need": [{"goods": ["gibtsnicht"], "amount": 3, "got": 0}]}}]:
		data.feasts = bad
		verify(copy.restore(data) and copy.feast.day == 4 and copy.feast_gifts.get("Haus", 0) == 0 and not copy.feast_count.has(9), "Broken feasts are left out: %s" % [bad])
		run_for(copy, 1.0)
