extends SceneTree
## Weather: calendar, rain on the beds, shelter in a thunderstorm, mushrooms.
const Model = preload("res://scripts/village.gd")
const Weather = preload("res://scripts/sim/weather.gd")
const Residents = preload("res://scripts/sim/residents.gd")
const Favors = preload("res://scripts/sim/favors.gd")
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
	v.xp = Model.xp_for_level(12)
	v.quest = Model.QUESTS.size()
	for k in v.resources: v.resources[k] = 60
	v.resources.muenzen = 5000
	v.resources.nahrung = 120
	for at in [[Vector2i(7, 13), "Haus"], [Vector2i(17, 13), "Haus"], [Vector2i(7, 9), "Saegewerk"], [Vector2i(17, 10), "Baeckerei"], [Vector2i(15, 13), "Steinbruch"]]:
		verify(v.place(at[0], at[1]), "%s stands" % at[1])
	for c in v.buildings: if v.buildings[c].type in ["Haus", "Saegewerk"]: v.buildings[c].tier = 2
	v.revision += 1
	return v

## First day with this weather.
func day_of(kind: String) -> int:
	for day in range(1, 400): if Weather.plan(day).kind == kind: return day
	return -1

func run_for(v, seconds: float) -> void:
	for i in range(int(seconds * 10.0)): v.tick(0.1)

func goods(v) -> int:
	var sum := 0
	for k in ["bretter", "mehl", "stein"]: sum += int(v.resources[k])
	return sum

func _initialize() -> void:
	calendar()
	rain()
	storm()
	print("MOOSWINKEL WETTER: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func calendar() -> void:
	var count := {"regen": [0, 0, 0, 0], "gewitter": [0, 0, 0, 0], "schnee": [0, 0, 0, 0], "sonne": [0, 0, 0, 0]}
	for day in range(0, 1200):
		var p := Weather.plan(day)
		var season := (day / 3) % 4
		count[p.kind][season] += 1
		verify(p.from + p.length < Weather.DAY, "Weather ends with the day")
		if day % 3 == 1: verify(p.kind == "sonne", "Feast days stay dry")
		if p.kind == "gewitter": verify(season == 1 and Weather.plan(day - day % 3 + 2 - day % 3).kind != "gewitter" or day % 3 == 1, "One storm per summer")
	verify(count.gewitter[1] > 60 and count.gewitter[1] <= 100, "Storms in most summers: %d" % count.gewitter[1])
	verify(count.regen[0] > 110 and count.regen[2] > 110 and count.regen[1] < 80 and count.regen[3] == 0, "Rain in spring and autumn")
	verify(count.schnee[3] > 100 and count.schnee[0] + count.schnee[1] + count.schnee[2] == 0, "Snow in winter only")

func rain() -> void:
	var v = town()
	var day := day_of("regen")
	var p := Weather.plan(day)
	v.elapsed = day * Weather.DAY + p.from - 1.0
	v.last_day = day
	v.mushroom_day = day - 1
	for c in v.buildings:
		if v.buildings[c].type == "Feld": v.buildings[c].merge({"sown": true, "progress": 0.1, "tended": false, "crop": "kuerbis"}, true)
	verify(Weather.forecast(v).contains("Regen"), "Forecast for today")
	run_for(v, 3.0)
	for c in v.buildings:
		if v.buildings[c].type == "Feld" and v.buildings[c].sown: verify(v.buildings[c].tended, "Rain waters every sown bed")
	run_for(v, p.length)
	verify(v.residents.all(func(r): return r.task.get("type", "") != "tend"), "Nobody waters in the rain")
	verify(v.mushrooms.size() >= 4 and v.mushrooms.size() <= 8, "Mushrooms after the rain: %d" % v.mushrooms.size())
	for m in v.mushrooms:
		var c := Vector2i(m[0], m[1])
		verify(v.walkable(c) and not v.occupied.has(c), "Mushrooms stand on free ground")
	var copy = Model.new()
	verify(copy.restore(JSON.parse_string(JSON.stringify(v.serialize()))) and copy.mushrooms.size() == v.mushrooms.size(), "Mushrooms are saved")
	var old: Dictionary = v.serialize()
	old.erase("weather")
	old.resources.erase("pilze")
	verify(copy.restore(old) and copy.mushrooms.is_empty() and copy.resources.pilze == 0, "Older saves load")
	old.weather = {"day": "x", "mushrooms": [[1], "x", [9999, 2, 3.0], [NAN, 1, 1]]}
	verify(copy.restore(old) and copy.mushrooms.is_empty(), "Nonsense is left out")
	# Picking and withering.
	var first := Vector2i(v.mushrooms[0][0], v.mushrooms[0][1])
	var before: int = v.resources.pilze
	verify(Weather.pick(v, first) and v.resources.pilze == before + 2 and not Weather.pick(v, first), "Picked once")
	var second := Vector2i(v.mushrooms[0][0], v.mushrooms[0][1])
	v.resources.pilze = v.capacity("pilze")
	verify(not Weather.pick(v, second) and Weather.mushroom_at(v, second), "A full store loses nothing")
	verify(v.can_place(second, "Laterne"), "Building on mushrooms is allowed")
	v.insert(second, "Laterne")
	run_for(v, 1.2)
	verify(not Weather.mushroom_at(v, second), "Built over")
	run_for(v, Weather.DAY)
	verify(v.mushrooms.is_empty() or Weather.plan(day + 1).kind == "regen", "Gone after a day")
	verify(v.PRICES.pilze > 0 and Favors.reachable(v).has("pilze") == (v.season() in [0, 2]), "Mushrooms are a good like others")

func storm() -> void:
	var v = town()
	var day := day_of("gewitter")
	var p := Weather.plan(day)
	v.elapsed = day * Weather.DAY + p.from - 30.0
	v.last_day = day
	run_for(v, 29.0)
	verify(not Weather.storm(v) and v.residents.size() >= 8, "Calm before the storm")
	var carried := 0
	for r in v.residents: for k in r.carry: carried += int(r.carry[k])
	run_for(v, 22.0)
	verify(Weather.storm(v), "Storm")
	for r in v.residents: verify(r.trapped or Residents._indoors(r), "Under a roof after 20 s: %s %s" % [r.task, r.get("status", "")])
	for r in v.residents: verify(r.task.get("type", "") != "shelter" or r.carry.is_empty(), "Nothing carried into the house")
	var copy = Model.new()
	verify(copy.restore(JSON.parse_string(JSON.stringify(v.serialize()))), "Saved in the storm")
	run_for(copy, 40.0)
	verify(copy.residents.all(func(r): return r.task.get("type", "") != "shelter"), "Everybody comes out again")
	run_for(v, 60.0)
	verify(v.residents.all(func(r): return r.task.get("type", "") != "shelter"), "Back outside")
	verify(v.residents.any(func(r): return r.task.get("type", "") in ["wood", "stone", "fetch", "work", "sow"]), "And back to work")
	for k in v.resources: verify(v.resources[k] >= 0, "No good below zero")
