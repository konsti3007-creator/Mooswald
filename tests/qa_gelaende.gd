extends "res://scripts/game.gd"
## Visual QA: the painted land in all seasons, in the village of the player if a
## copy is there. Run: --script res://tests/qa26.gd (-- prefix of the pictures)

func _ready() -> void:
	super._ready()
	for k in range(2): await get_tree().process_frame
	tips.hide()
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(1600, 900)
	var prefix: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "gelaende"
	var file := "res://.runtime/user_copy.json"
	village = Model.new()
	if not FileAccess.file_exists(file) or not village.restore(JSON.parse_string(FileAccess.get_file_as_string(file))): village.seed()
	for panel in layout_panels.values(): panel.visible = false
	village.speed = 0
	world.rebuild()
	var mid := Vector2.ZERO
	var count := 0
	for c in village.buildings:
		if not village.buildings[c].type in ["Wildbaum", "Felsen", "Weg"]:
			mid += Vector2(c)
			count += 1
	var home := Vector2i((mid / maxi(count, 1)).round())
	for shot in [["sommer", 1], ["fruehling", 0], ["herbst", 2], ["winter", 3]]:
		await _take("%s_dorf_%s" % [prefix, shot[0]], home, 1.0, shot[1])
		await _take("%s_see_%s" % [prefix, shot[0]], Vector2i(23, 7), 1.3, shot[1])
	await _take(prefix + "_weit", Vector2i(22, 14), 0.5, 1)
	await _take(prefix + "_nah", Vector2i(23, 7), 2.4, 1)
	village.expansion = 4
	village.revision += 1
	await _take(prefix + "_moor", Vector2i(13, 34), 1.1, 1)
	await _take(prefix + "_huegel", Vector2i(46, 19), 1.0, 1)
	get_tree().quit()

func _take(name: String, at: Vector2i, zoom: float, season: int) -> void:
	village.elapsed = Model.SEASON_LENGTH * season + 240.0 * 1.25
	for k in range(30):
		camera.zoom = Vector2.ONE * zoom
		camera.position = cell_pos(at)
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("res://build/qa/%s.png" % name)
