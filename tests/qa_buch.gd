extends "res://scripts/game.gd"
## Visual QA: research and project pages of the village book and the tip for a
## full purse. Run: --script res://tests/qa16.gd -- <save file>

func _ready() -> void:
	super._ready()
	await get_tree().process_frame
	tips.hide()
	village = Model.new()
	village.restore(JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0])))
	village.speed = 1
	world.rebuild()
	_update_ui()
	print("TIP: ", advice())
	village.insert(Vector2i(25, 3), "Rathaus")
	village.insert(Vector2i(25, 6), "Schule")
	village.resources.wissen = 60
	for i in range(2):
		book.popup_centered(Vector2i(760, 620))
		book_tabs.current_tab = i
		_update_ui()
		for k in range(12): await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("res://build/qa/buch_%d.png" % i)
	get_tree().quit()
