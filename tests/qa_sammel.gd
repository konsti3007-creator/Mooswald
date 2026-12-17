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
	get_tree().quit()
