extends "res://scripts/game.gd"
## Visual QA for snow on roofs, the ponds of the moor meadows and the slopes
## of the hill country. Run: --script res://tests/qa13.gd (-- part of a name)

const HILLS := Vector2i(46, 19)
const MOOR := Vector2i(13, 34)

func _ready() -> void:
	super._ready()
	await get_tree().process_frame
	await get_tree().process_frame
	tips.hide()
	mode = "Auswahl"
	village = Model.new()
	village.xp = Model.xp_for_level(30)
	for k in Model.INITIAL: village.resources[k] = 100000
	village.expansion = 2
	village.expand()
	village.expand()
	for panel in layout_panels.values(): panel.visible = false
	world.rebuild()
	world.ground.painter = func(ci: CanvasItem) -> void:
		var start := Time.get_ticks_usec()
		world._paint_ground(ci)
		print("Bodenebene: %.1f ms (Gebiet %d)" % [(Time.get_ticks_usec() - start) / 1000.0, village.expansion + 1])
	# Empty late areas first, then the same places built over.
	for season in [["sommer", 1], ["winter", 3]]:
		await _take("w_huegel_leer_" + season[0], HILLS, 1.0, season[1], 0.25)
		await _take("w_moor_leer_" + season[0], MOOR, 1.0, season[1], 0.25)
	var x := 4
	var y := 2
	for kind in Model.DEFS:
		var d: Dictionary = Model.DEFS[kind]
		if d.size == Vector2i.ONE and not kind in ["Brunnen", "Bank", "Laterne", "Kristalllaterne", "Kristall", "Laternenpilz", "Leuchtpilze", "Strauch", "Blumenbeet", "Felsen"]: continue
		_put(Vector2i(x, y), kind)
		x += d.size.x + 1
		if x > 16: x = 4; y += 4 if y in [2, 6] else 3
	for row in [[Vector2i(43, 16), "Haus"], [Vector2i(47, 18), "Bergwerk"], [Vector2i(44, 21), "Schafweide"], [Vector2i(49, 22), "Schmiede"],
		[Vector2i(9, 32), "Haus"], [Vector2i(13, 33), "Muehle"], [Vector2i(17, 33), "Huehnerhof"], [Vector2i(12, 36), "Rathaus"]]: _put(row[0], row[1])
	for i in range(8):
		_put(Vector2i(41 + i, 20), "Weg")
		_put(Vector2i(9 + i, 35), "Weg")
	world.rebuild()
	for season in [["sommer", 1], ["winter", 3]]:
		await _take("w_huegel_" + season[0], HILLS, 0.8, season[1], 0.25)
		await _take("w_moor_" + season[0], MOOR, 0.8, season[1], 0.25)
		await _take("w_dorf_" + season[0], Vector2i(11, 15), 0.6, season[1], 0.25)
		for i in range(4): await _take("w_nah%d_%s" % [i, season[0]], Vector2i(10, 5 + i * 6), 1.4, season[1], 0.25)
	await _take("w_dorf_winter_nacht", Vector2i(11, 15), 0.6, 3, 0.62)
	await _take("w_nah1_winter_nacht", Vector2i(10, 11), 1.4, 3, 0.62)
	await _take("w_huegel_nacht", HILLS, 0.8, 1, 0.62)
	await _take("w_moor_nacht", MOOR, 0.8, 1, 0.62)
	await _take("w_uebergang", Vector2i(10, 11), 1.4, 2, 2.85)
	for areas in [2, 4, 2, 4]:
		village.expansion = areas
		world.ground.queue_redraw()
		for k in range(3): await get_tree().process_frame
	get_tree().quit()

func _put(c: Vector2i, kind: String) -> void:
	for f in village.footprint(c, kind):
		if village.occupied.has(f): village.remove(village.occupied[f], false)
	if not village.place(c, kind): village.insert(c, kind)

func _take(name: String, at: Vector2i, zoom: float, season: int, days: float) -> void:
	var only := OS.get_cmdline_user_args()
	if not only.is_empty() and not name.contains(only[0]): return
	camera.zoom = Vector2.ONE * zoom
	camera.position = cell_pos(at)
	village.elapsed = Model.SEASON_LENGTH * season + 240.0 * days
	for k in range(40): await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/qa"))
	get_viewport().get_texture().get_image().save_png("res://build/qa/%s.png" % name)
