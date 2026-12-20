extends "res://scripts/game.gd"
## Visual QA: raised hills with a small settlement, and six woodlings at one spot.

func _ready() -> void:
	super._ready()
	for k in range(2): await get_tree().process_frame
	tips.hide()
	village = Model.new()
	village.seed()
	village.expansion = 4
	village.xp = Model.xp_for_level(25)
	for k in village.resources: village.resources[k] = 5000
	for x in range(40, 51): village.place(Vector2i(x, 20), "Weg")
	for y in range(13, 28): village.place(Vector2i(45, y), "Weg")
	for spot in [[Vector2i(43, 18), "Wohnhaus"], [Vector2i(46, 18), "Wohnhaus"], [Vector2i(43, 21), "Steinbruch"], [Vector2i(47, 22), "Wohnhaus"], [Vector2i(46, 15), "Baeckerei"]]:
		for dy in range(2):
			for dx in range(2): village.buildings.erase(spot[0] + Vector2i(dx, dy))
		print(spot[1], " ", village.placement_issue(spot[0], spot[1]), " ", village.place(spot[0], spot[1]))
	for y in range(24, 27):
		for x in range(41, 45): village.place(Vector2i(x, y), "Feld")
	for panel in layout_panels.values(): panel.visible = false
	for i in range(village.residents.size()):
		var r: Dictionary = village.residents[i]
		r.x = 42.0 + i * 1.5
		r.y = 20.0
	world.rebuild()
	village.tick(0.1)
	print("Waldlinge ", village.residents.size())
	for i in range(12): village.residents.append(village.residents[0].duplicate(true)); village.residents[-1].merge({"id": 900 + i, "x": 45.0, "y": 24.0, "path": [], "anim": "idle"}, true)
	village.speed = 0
	for shot in [["huegel_sommer", 1, 1.0], ["huegel_winter", 3, 1.0], ["huegel_nah", 1, 1.8]]:
		village.elapsed = Model.SEASON_LENGTH * shot[1] + 300.0
		for k in range(20):
			camera.zoom = Vector2.ONE * shot[2]
			camera.position = cell_pos(Vector2i(45, 20))
			await get_tree().process_frame
		for view in world.resident_nodes.values(): world._spread(view, 10.0)
		await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("res://build/qa/%s.png" % shot[0])
	get_tree().quit()
