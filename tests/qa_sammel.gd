extends "res://scripts/game.gd"
## Visual QA: collection book page of the village book and a gift in the village.
## Run: --script res://tests/qa_sammel.gd -- <save file>

func _ready() -> void:
	super._ready()
	await get_tree().process_frame
	tips.hide()
	village = Model.new()
	village.restore(JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0])))
	village.speed = 0
	for f in ["rotauge", "barsch", "karpfen"]: Progress.fishing_catch(village, {"kind": f, "cm": 30, "part": 0.3}, "leicht", 1)
	Progress.note_treasures(village, ["kohle", "erz", "gold", "rubin", "saphir", "amethyst"])
	world.rebuild()
	book.popup_centered(Vector2i(760, 620))
	book_tabs.current_tab = book_tabs.get_tab_idx_from_control(book_tabs.get_node("Sammelbuch"))
	_update_ui()
	for k in range(12): await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("res://build/qa/sammelbuch.png")
	book.hide()
	# The four gifts side by side on free cells of a new village.
	village = Model.new()
	village.seed()
	village.speed = 0
	var spots: Array = []
	for y in range(4, 30):
		for x in range(2, 30):
			var c := Vector2i(x, y)
			if spots.size() < 4 and range(-1, 9).all(func(d): return range(-2, 3).all(func(e): return village.can_place(c + Vector2i(d, e), "Festbaum"))): spots = [c, c + Vector2i(2, 0), c + Vector2i(4, 0), c + Vector2i(6, 0)]
	for i in range(4): village.insert(spots[i], ["Karpfenbrunnen", "Kristallfelsen", "Backhaeuschen", "Festbaum"][i])
	world.rebuild()
	camera.position = cell_pos(spots[1] + Vector2i(1, 0))
	camera.zoom = Vector2.ONE * 1.6
	for k in range(12): await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("res://build/qa/geschenke.png")
	get_tree().quit()
