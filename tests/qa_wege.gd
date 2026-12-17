extends "res://scripts/game.gd"
## Visual QA: the village paths in all four seasons.
## Run: --script res://tests/qa_wege_start.gd (-- prefix of the pictures)

func _ready() -> void:
	super._ready()
	for k in range(2): await get_tree().process_frame
	tips.hide()
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(1600, 900)
	var prefix: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "wege"
	village = Model.new()
	village.seed()
	for panel in layout_panels.values(): panel.visible = false
	village.speed = 0
	world.rebuild()
	var mid := Vector2.ZERO
	for c in village.road_masks: mid += Vector2(c)
	var home := Vector2i((mid / maxi(village.road_masks.size(), 1)).round())
	for shot in [["fruehling", 0], ["sommer", 1], ["herbst", 2], ["winter", 3]]:
		await _take("%s_%s" % [prefix, shot[0]], home, 1.6, shot[1])
	await _take(prefix + "_nah", home, 3.0, 1)
	get_tree().quit()

func _take(name: String, at: Vector2i, zoom: float, season: int) -> void:
	village.elapsed = Model.SEASON_LENGTH * season + 240.0 * 1.25
	for k in range(30):
		camera.zoom = Vector2.ONE * zoom
		camera.position = cell_pos(at)
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("res://build/qa/%s.png" % name)
