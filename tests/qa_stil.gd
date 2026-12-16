extends "res://scripts/game.gd"
## Visual QA: painted style in daylight, for comparing brightness, variants and
## props beside roads. Run: --script res://tests/qa15.gd -- name [save file]

func _ready() -> void:
	super._ready()
	await get_tree().process_frame
	await get_tree().process_frame
	tips.hide()
	var args := OS.get_cmdline_user_args()
	var title: String = args[0] if not args.is_empty() else "stil"
	for panel in layout_panels.values(): panel.visible = false
	mode = "Info"
	if args.size() > 1:
		village = Model.new()
		village.restore(JSON.parse_string(FileAccess.get_file_as_string(args[1])))
		village.elapsed = Model.SEASON_LENGTH * 37.0 + 100.0  # summer, late morning
		village.speed = 0
		await _look(Vector2i(13, 13), 0.8, title + "_dorf")
		await _look(Vector2i(13, 13), 1.4, title + "_nah")
	village = Model.new()
	village.elapsed = Model.SEASON_LENGTH + 100.0
	var kinds := ["Haus", "Haus", "Haus", "Angler", "Baeckerei", "Saegewerk", "Forsthaus", "Schule", "Gasthaus"]
	for i in range(kinds.size()):
		village.insert(Vector2i(2 + (i % 3) * 4, 3 + i / 3 * 4), kinds[i])
	for y in [5, 9, 13]:
		for x in range(1, 13): village.insert(Vector2i(x, y), "Weg")
	for x in [4, 8]:
		for y in range(2, 13): if not village.occupied.has(Vector2i(x, y)): village.insert(Vector2i(x, y), "Weg")
	for i in range(8): village.insert(Vector2i(13 + i % 2 * 2, 1 + i / 2 * 3), "Wildbaum")
	village.speed = 0
	await _look(Vector2i(7, 7), 1.15, title + "_wege")
	get_tree().quit()

func _look(c: Vector2i, zoom: float, name: String) -> void:
	world.rebuild()
	camera.zoom = Vector2.ONE * zoom
	camera.position = cell_pos(c)
	pause_sign.modulate.a = 0.0
	for k in range(20): await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/qa"))
	get_viewport().get_texture().get_image().save_png("res://build/qa/%s.png" % name)
