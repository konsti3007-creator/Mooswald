extends "res://scripts/game.gd"
## Visual QA: crop beds side by side. Run: --script res://tests/qa14.gd
## Optional: -- a save file to look at (only read, never written).

func _ready() -> void:
	super._ready()
	await get_tree().process_frame
	await get_tree().process_frame
	tips.hide()
	for panel in layout_panels.values(): panel.visible = false
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		village = Model.new()
		print("restored ", village.restore(JSON.parse_string(FileAccess.get_file_as_string(args[0]))))
		village.speed = 0
		await _look(Vector2i(15, 11), 1.8, "f_dorf_beete")
		await _look(Vector2i(19, 27), 1.8, "f_dorf_beeren")
		await _look(Vector2i(15, 17), 1.8, "f_dorf_beete2")
	village = Model.new()
	var keys: Array = Model.CROPS.keys()
	# 3 x 3, an L, a row, a ring and a single bed.
	var cells: Array = [Vector2i(12, 12)]
	for i in range(9): cells.append(Vector2i(3 + i % 3, 4 + i / 3))
	for c in [Vector2i(8, 4), Vector2i(8, 5), Vector2i(8, 6), Vector2i(9, 6), Vector2i(10, 6)]: cells.append(c)
	for i in range(4): cells.append(Vector2i(3 + i, 9))
	for i in range(9):
		if i != 4: cells.append(Vector2i(8 + i % 3, 8 + i / 3))
	for i in range(cells.size()):
		village.insert(cells[i], "Feld", [0.1, 0.4, 0.7, 1.0][i % 4])
		village.buildings[cells[i]].crop = keys[i % keys.size()]
		village.buildings[cells[i]].sown = i % 5 != 4
	for x in range(3, 13): village.insert(Vector2i(x, 13), "Weg")
	village.speed = 0
	await _look(Vector2i(7, 8), 1.7, "f_probe")
	# The countdown at a selected bed, with the panel that goes with it.
	for panel in layout_panels.values(): panel.visible = true
	village.speed = 1
	village.resources.muenzen = 100
	_inspect(Vector2i(4, 6))
	open_drawer("Ernte")
	await _look(Vector2i(6, 7), 1.7, "f_anzeige")
	get_tree().quit()

func _look(c: Vector2i, zoom: float, name: String) -> void:
	world.rebuild()
	camera.zoom = Vector2.ONE * zoom
	camera.position = cell_pos(c)
	for k in range(20): await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/qa"))
	get_viewport().get_texture().get_image().save_png("res://build/qa/%s.png" % name)
