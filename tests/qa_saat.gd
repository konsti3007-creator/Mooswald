extends "res://scripts/game.gd"
## Visual QA: fresh, overripe and withered beds, berries and fruit, signs at
## empty beds. Run: res://tests/qa23.gd

func _ready() -> void:
	super._ready()
	for k in range(2): await get_tree().process_frame
	tips.hide()
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(1366, 824)
	village = Model.new()
	village.xp = Model.xp_for_level(12)
	village.resources.muenzen = 300
	village.elapsed = Model.SEASON_LENGTH + 60.0
	village.insert(Vector2i(6, 6), "Haus")
	var crops: Array = Model.CROPS.keys()
	for x in range(crops.size()):
		for row in range(3):
			village.insert(Vector2i(6 + x, 9 + row), "Feld", 1.0)
			var bed: Dictionary = village.buildings[Vector2i(6 + x, 9 + row)]
			bed.crop = crops[x]
			bed.ripe_time = village.ripe_window(bed) * [0.3, 1.4, 2.5][row]
	for i in range(3):
		village.insert(Vector2i(10 + i * 2, 5), ["Apfelbaum", "Kirschbaum", "Beeren"][i], 1.0)
		village.buildings[Vector2i(10 + i * 2, 5)].ripe_time = 500.0
	for x in range(3):
		village.insert(Vector2i(7 + x, 14), "Feld")
		village.buildings[Vector2i(7 + x, 14)].sown = false
	world.rebuild()
	camera.zoom = Vector2.ONE * 1.15
	camera.position = cell_pos(Vector2i(11, 10))
	_inspect(Vector2i(8, 14))
	_show_right(true)
	for k in range(60): await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("res://build/qa/saat.png")
	get_tree().quit()
