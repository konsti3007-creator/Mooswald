extends "res://scripts/game.gd"
## Visual QA: every house in all seasons and at night, and the same village in
## three brightness levels. Run: --script res://tests/qa17.gd

const KINDS := ["Haus", "Haus", "Haus", "Haus", "Angler", "Baeckerei", "Saegewerk", "Forsthaus", "Schule", "Gasthaus", "Schmiede", "Muehle", "Rathaus", "Universitaet", "Goldschmiede", "Weberei", "Kaeserei", "Imkerei", "Toepferei", "Glashuette", "Bibliothek", "Lager", "Kontor", "Steinbruch", "Bergwerk"]

func _ready() -> void:
	super._ready()
	await get_tree().process_frame
	await get_tree().process_frame
	tips.hide()
	for panel in layout_panels.values(): panel.visible = false
	mode = "Info"
	village = Model.new()
	village.expansion = 2
	for i in range(KINDS.size()): village.insert(Vector2i(3 + (i % 5) * 4, 3 + i / 5 * 4), KINDS[i])
	for y in range(5, 24, 4):
		for x in range(2, 23): if not village.occupied.has(Vector2i(x, y)): village.insert(Vector2i(x, y), "Weg")
	village.speed = 0
	for s in [["fruehling", 0, 100.0], ["sommer", 1, 100.0], ["herbst", 2, 100.0], ["winter", 3, 100.0], ["nacht", 1, 150.0]]:
		village.elapsed = Model.SEASON_LENGTH * (4 + s[1]) + s[2]
		await _look(Vector2i(12, 12), 0.62, "h_" + s[0])
	for s in [["sommer", 1], ["winter", 3]]:
		village.elapsed = Model.SEASON_LENGTH * (4 + s[1]) + 100.0
		for i in range(2): await _look(Vector2i(9 + i * 6, 7 + i * 10), 1.3, "h_nah%d_%s" % [i, s[0]])
	for s in [["sommer", 1, 100.0], ["winter", 3, 100.0], ["nacht", 1, 150.0]]:
		village.elapsed = Model.SEASON_LENGTH * (4 + s[1]) + s[2]
		for shade in [1.0, 0.88, 0.76]:
			world.mat_house.set_shader_parameter("shade", shade)
			await _look(Vector2i(10, 9), 1.0, "hell_%s_%d" % [s[0], roundi(shade * 100)])
	get_tree().quit()

func _look(c: Vector2i, zoom: float, name: String) -> void:
	world.rebuild()
	camera.zoom = Vector2.ONE * zoom
	camera.position = cell_pos(c)
	pause_sign.modulate.a = 0.0
	for k in range(20): await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("res://build/qa/%s.png" % name)
