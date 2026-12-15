extends "res://scripts/game.gd"
## Visual QA: caravans on the village roads (leaving, coming home, without
## roads) and carriers side by side at one door. Run: --script res://tests/qa11.gd

func _ready() -> void:
	super._ready()
	await get_tree().process_frame
	await get_tree().process_frame
	tips.hide()
	for panel in layout_panels.values(): panel.visible = false
	for roads in [true, false]:
		village = Model.new()
		village.insert(Vector2i(12, 8), "Kontor")
		village.insert(Vector2i(5, 8), "Haus")
		village.insert(Vector2i(8, 4), "Haus")
		if roads:
			for x in range(0, 16): village.insert(Vector2i(x, 11), "Weg")
			for y in range(0, 11): village.insert(Vector2i(10, y), "Weg")
			village.insert(Vector2i(12, 10), "Weg")
			for y in range(5, 11): village.remove(Vector2i(10, y), false)
		else:
			for y in range(6, 13): village.insert(Vector2i(8, y), "Wildbaum")
		village.speed = 0
		world.rebuild()
		camera.zoom = Vector2.ONE * 1.6
		camera.position = cell_pos(Vector2i(7, 9))
		# Seconds since departure: several carts in one picture, the last one coming home.
		for t in [4.0, 9.0, 14.0, 109.0]:
			village.caravans.append({"to": "schilfhafen", "good": "brot", "amount": 5, "coins": 10, "t": 120.0 - t, "total": 120.0, "back": {}})
		for k in range(20): await get_tree().process_frame
		_shot("k_wege" if roads else "k_wiese")
		for node in world.caravan_nodes: print(roads, " ", node.visible, " ", node.data.path)
	# Carriers at one door: without and with spreading.
	village = Model.new()
	village.insert(Vector2i(10, 9), "Haus")
	village.buildings[Vector2i(10, 9)].tier = 2
	village.tick(0.01)
	for r in village.residents:
		r.x = 10.0
		r.y = 10.7
		r.facing = -2.4
		r.anim = "putdown"
		r.item = "logs"
	village.speed = 0
	world.rebuild()
	camera.zoom = Vector2.ONE * 2.2
	camera.position = cell_pos(Vector2i(10, 10))
	for k in range(20): await get_tree().process_frame
	_shot("k_tuer_vorher")
	for k in range(60): world.update(0.016, 0.05)
	for k in range(5): await get_tree().process_frame
	_shot("k_tuer")
	get_tree().quit()

func _shot(name: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/qa"))
	get_viewport().get_texture().get_image().save_png("res://build/qa/%s.png" % name)
