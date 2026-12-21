extends "res://scripts/game.gd"
## Visual QA: story window, map, visitor and keepsakes; pictures in build/qa/.

func shot(label: String, frames := 25) -> void:
	for k in range(frames): await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("res://build/qa/nachbarn_%s.png" % label)

func _ready() -> void:
	super._ready()
	for k in range(2): await get_tree().process_frame
	tips.hide()
	village = Model.new()
	village.seed()
	village.quest = 14
	village.xp = Model.xp_for_level(9)
	for k in village.resources: village.resources[k] = 60
	for spot in [[Vector2i(7, 13), "Haus"], [Vector2i(17, 13), "Haus"], [Vector2i(17, 10), "Baeckerei"]]: village.insert(spot[0], spot[1])
	for n in Content.NEIGHBORS: village.relations[n.key] = 200
	village.elapsed = 500.0
	village.last_day = 2
	village.visit_day = 2
	world.rebuild()
	var w := Visits.invite(village, 1)
	for i in range(250): village.tick(0.1)
	camera.position = cell_pos(Vector2i(roundi(w.x), roundi(w.y)))
	camera.zoom = Vector2.ONE * 1.3
	_open_walker(w)
	await shot("besuch")
	talk_window.hide()
	Stories.begin(village, "nebelmoor")
	Stories.begin(village, "schilfhafen")
	_open_map()
	await shot("karte")
	map_window.hide()
	visit("rebenau")
	await shot("dorf")
	_open_story("rebenau")
	await shot("frage")
	Stories.begin(home, "rebenau")
	_story_changed("rebenau")
	await shot("aufgabe")
	talk_window.hide()
	var c: Array = village.favors[0].cell
	camera.position = cell_pos(Vector2i(c[0], c[1]))
	await shot("suchen")
	Stories.found(home, "rebenau")
	_open_story("rebenau")
	talk_window.source.call()
	await shot("fertig")
	talk_window.hide()
	go_home()
	var x := 5
	for n in Content.NEIGHBORS:
		village.insert(Vector2i(x, 20), Stories.souvenir(n.key))
		x += 2
	camera.position = cell_pos(Vector2i(10, 20))
	camera.zoom = Vector2.ONE * 1.6
	await shot("andenken")
	get_tree().quit()
