extends "res://scripts/game.gd"
## Visual QA: fruit trees just picked, with green fruit and ripe through the year, wild
## apple trees before and after picking. Run: --script res://tests/qa18.gd

func _ready() -> void:
	super._ready()
	await get_tree().process_frame
	await get_tree().process_frame
	tips.hide()
	for panel in layout_panels.values(): panel.visible = false
	mode = "Info"
	village = Model.new()
	village.xp = Model.xp_for_level(12)
	var kinds := ["Apfelbaum", "Kirschbaum", "Pflaumenbaum"]
	for i in range(3):
		for k in range(3): village.insert(Vector2i(4 + k * 3, 4 + i * 3), kinds[i], [0.0, 0.6, 1.0][k])
	for x in range(3, 14): village.insert(Vector2i(x, 12), "Weg")
	village.insert(Vector2i(13, 5), "Haus")
	village.insert(Vector2i(16, 5), "Mosterei")
	for k in range(3): village.insert(Vector2i(4 + k * 3, 13), kinds[k], 1.0)
	var wild := 0
	for x in range(13, 22):
		for y in range(8, 12):
			if wild < 4 and Content.TREE_SORTS[Model.tree_sort(Vector2i(x, y))] == "apfel" and not village.occupied.has(Vector2i(x, y)):
				village.insert(Vector2i(x, y), "Wildbaum")
				if wild % 2 == 0: village.buildings[Vector2i(x, y)].picked = 2
				wild += 1
	village.speed = 0
	for s in [["fruehling", 0, 100.0], ["sommer", 1, 100.0], ["herbst", 2, 100.0], ["winter", 3, 100.0], ["nacht", 1, 150.0]]:
		village.elapsed = Model.SEASON_LENGTH * (4 + s[1]) + s[2]
		inspected = Vector2i(10, 4)
		world.rebuild()
		camera.zoom = Vector2.ONE * 1.15
		camera.position = cell_pos(Vector2i(10, 9))
		pause_sign.modulate.a = 0.0
		for k in range(20): await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("res://build/qa/obst_%s.png" % s[0])
	for panel in layout_panels.values(): panel.visible = true
	village.elapsed = Model.SEASON_LENGTH + 100.0
	village.resources.muenzen = 900
	open_drawer("Ernte")
	_inspect(Vector2i(10, 4))
	_update_ui()
	for k in range(20): await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("res://build/qa/obst_menue.png")
	get_tree().quit()
