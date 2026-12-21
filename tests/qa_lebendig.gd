extends "res://scripts/game.gd"
## Visual QA: groups of the quests, long table, procession of lights, games
## and stories of the children, apprentice; pictures in build/qa/.

func shot(label: String, frames := 20) -> void:
	for k in range(frames): await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("res://build/qa/lebendig_%s.png" % label)

func at(day: int, second: float) -> void:
	village.elapsed = day * 240.0 + second
	village.last_day = day
	village.family.day = day
	Feasts.day_begin(village)

func run(seconds: float) -> void:
	for i in range(int(seconds * 10.0)): village.tick(0.1)

func aim(c: Vector2, zoom: float) -> void:
	camera.position = world.grid_to_screen(c)
	camera.zoom = Vector2.ONE * zoom

func _ready() -> void:
	super._ready()
	for k in range(2): await get_tree().process_frame
	tips.hide()
	folded = {}
	village = Model.new()
	village.seed()
	village.quest = Model.QUESTS.size()
	village.xp = Model.xp_for_level(9)
	for k in village.resources: village.resources[k] = 60
	var special: String = Model.DEFS.keys().filter(func(k): return Model.DEFS[k].has("special"))[0]
	for spot in [[Vector2i(7, 13), "Haus"], [Vector2i(17, 13), "Haus"], [Vector2i(17, 10), "Baeckerei"], [Vector2i(9, 17), special]]: village.insert(spot[0], spot[1])
	for b in village.buildings.values(): if b.type == "Haus": b.tier = 2
	Residents.sync_population(village)
	village.elapsed = 490.0
	var people: Array = village.residents
	for r in people: r.since = village.elapsed
	for pair in [[0, 1], [2, 3]]: Families.pair(village, people[pair[0]], people[pair[1]])
	for i in range(4): Families.born(village, people[i % 2 * 2]).born = village.elapsed - 6.0 * 240.0
	var elder: Dictionary = people[5]
	elder.since = village.elapsed - (elder.life - 6.0) * 240.0
	var master: Dictionary = people.filter(func(r): return r.has("special"))[0]
	master.since = village.elapsed - (master.life - 6.0) * 240.0
	Families._apprentice(village)
	world.rebuild()
	at(2, 5.0)
	var got := {}
	for i in range(1250):
		village.tick(0.1)
		for g in village.games:
			var ball := Families.ball(village, g)
			var kind: String = g.kind
			if got.has(kind) or kind == "ball" and (ball.is_empty() or ball[2] < 0.4) or village.elapsed > float(g.until) - 6.0: continue
			got[kind] = true
			aim(Vector2(g.kids[0].x, g.kids[0].y), 2.4)
			await shot(kind, 12)
		if not got.has("lehre") and people.any(func(r): return r.task.get("type", "") == "learn" and int(r.task.step) == 1):
			got.lehre = true
			aim(Vector2(master.x, master.y), 2.4)
			await shot("lehre", 12)
		if not got.has("story") and village.walkers.filter(func(w): return w.pose == "sit" and w.goal.is_empty() and w.wait > 3.0).size() >= 2:
			got.story = true
			var teller := Families._teller(village)
			if not teller.is_empty(): aim(Vector2(teller.x, teller.y), 2.4)
			await shot("geschichte", 12)
	_select_resident(master.id, true)
	await shot("lehrling")
	_select_resident(-1, false)
	village.late = [3, 5]
	village.favors = []
	right_tabs.current_tab = 0
	at(3, 60.0)
	await shot("gruppen")
	for key in ["auftrag", "dorf"]: groups[key][0].pressed.emit()
	await shot("gruppen_zu")
	folded = {}
	village.favors = []
	at(7, 100.0)
	run(36.0)
	var table: Array = Feasts.table(village)
	if not table.is_empty(): aim(table[0], 2.0)
	await shot("tafel")
	at(10, 100.0)
	run(33.0)
	aim(Vector2(Feasts.place(village)) + Vector2(3, 0), 1.8)
	await shot("lichterzug")
	get_tree().quit()
