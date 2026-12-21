extends "res://scripts/game.gd"
## Visual QA: children, old woodlings, the grove, windows; pictures in build/qa/.

func shot(label: String, frames := 25) -> void:
	for k in range(frames): await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("res://build/qa/familien_%s.png" % label)

func _ready() -> void:
	super._ready()
	for k in range(2): await get_tree().process_frame
	tips.hide()
	village = Model.new()
	village.seed()
	village.quest = Model.QUESTS.size()
	village.xp = Model.xp_for_level(9)
	for k in village.resources: village.resources[k] = 60
	for spot in [[Vector2i(7, 13), "Haus"], [Vector2i(17, 13), "Haus"], [Vector2i(17, 10), "Baeckerei"], [Vector2i(12, 18), "Erinnerungshain"]]: village.insert(spot[0], spot[1])
	for b in village.buildings.values(): if b.type == "Haus": b.tier = 2
	Residents.sync_population(village)
	village.elapsed = 60.0
	village.family.day = 0
	var people: Array = village.residents
	Families.pair(village, people[0], people[1])
	Families.pair(village, people[2], people[3])
	var kids: Array = []
	for i in range(4):
		var w := Families.born(village, people[i % 2 * 2])
		w.born = village.elapsed - [0.2, 3.0, 7.0, 11.5][i] * 240.0
		kids.append(w)
	village.notice = ""
	# In a row: four ages, a grown one, two old ones; one of each outfit.
	world.rebuild()
	var row: Array = kids + people.slice(4, 6) + people.slice(6, 8)
	for i in range(row.size()):
		row[i].x = 9.0 + i * 0.8
		row[i].y = 17.0 - i * 0.8
		row[i].facing = 0.6
		if i >= 6: row[i].since = village.elapsed - 60.0 * 240.0
	village.speed = 0
	camera.position = cell_pos(Vector2i(12, 14))
	camera.zoom = Vector2.ONE * 2.4
	for i in range(2): row[6 + i].y += 2.0; row[6 + i].x += 0.6
	row[7].facing = 2.4
	await shot("reihe")
	village.speed = 1
	var home_at: Vector2i = village.anchor_of(kids[0].home)
	camera.position = cell_pos(home_at)
	camera.zoom = Vector2.ONE * 1.5
	for i in range(120): village.tick(0.1)
	await shot("haus")
	_open_child(kids[2])
	await shot("kind")
	talk_window.hide()
	_select_resident(people[0].id, true)
	await shot("bewohner")
	_select_resident(-1, false)
	for i in range(9): Families.farewell(village, village.residents[-1])
	village.elapsed = 200.0
	camera.position = cell_pos(Vector2i(12, 18))
	camera.zoom = Vector2.ONE * 1.8
	await shot("hain")
	get_tree().quit()
