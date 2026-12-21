extends "res://scripts/game.gd"
## Visual QA: the four feasts by day and in the evening; pictures in build/qa/.

func shot(label: String, at: Vector2i, zoom: float, frames := 90) -> void:
	for k in range(frames):
		camera.zoom = Vector2.ONE * zoom
		camera.position = cell_pos(at)
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("res://build/qa/%s.png" % label)

func _ready() -> void:
	super._ready()
	for k in range(2): await get_tree().process_frame
	tips.hide()
	village = Model.new()
	village.seed()
	village.quest = 14
	village.xp = Model.xp_for_level(9)
	for spot in [[Vector2i(7, 13), "Haus"], [Vector2i(17, 13), "Haus"], [Vector2i(17, 10), "Baeckerei"], [Vector2i(7, 9), "Haus"], [Vector2i(13, 17), "Haus"]]: village.insert(spot[0], spot[1])
	for b in village.buildings.values(): if b.type == "Haus": b.tier = 2
	world.rebuild()
	for season in range(4):
		var day := season * 3 + 13
		village.speed = 1
		for k in village.resources: village.resources[k] = 60
		village.elapsed = (day - 1) * 240.0 + 100.0
		village.last_day = day - 1
		Feasts.day_begin(village)
		if season == 1:
			right_tabs.current_tab = 0
			_show_right(true)
			_update_ui()
			await shot("feste_auftrag", village.centre(), 1.0, 20)
		village.elapsed = day * 240.0 + 45.0
		village.last_day = day
		if season != 3: Feasts.check(village, true)
		await shot("feste_%d_tag" % season, village.centre(), 1.25, 20)
		village.elapsed = day * 240.0 + 108.0
		for i in range(260): village.tick(0.1)
		await shot("feste_%d_abend" % season, village.centre(), 1.25)
	# The dance itself, a few moments apart.
	village.elapsed = 13 * 240.0 + 125.0
	village.last_day = 13
	for i in range(20): village.tick(0.1)
	for k in range(4):
		for i in range(5): village.tick(0.1)
		await shot("feste_tanz_%d" % k, village.centre() + Vector2i(-2, 1), 2.4, 3)
	get_tree().quit()
