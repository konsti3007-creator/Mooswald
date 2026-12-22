extends "res://scripts/game.gd"
## Visual QA: the page of the goods in the village book; picture in build/qa/.
## Uses a copy of a real village if one lies in .runtime, else a new one.

func _ready() -> void:
	super._ready()
	for k in range(2): await get_tree().process_frame
	tips.hide()
	village = Model.new()
	var copy := "res://.runtime/user_copy.json"
	if not FileAccess.file_exists(copy) or not village.restore(JSON.parse_string(FileAccess.get_file_as_string(copy))): village.seed()
	world.rebuild()
	for i in range(3300): village.tick(0.1)
	village.events.clear()
	_open_book()
	for i in range(book_tabs.get_tab_count()): if book_tabs.get_tab_title(i) == "Waren": book_tabs.current_tab = i
	_update_book()
	for k in range(6): await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("res://build/qa/bilanz.png")
	get_tree().quit()
