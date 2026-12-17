extends "res://scripts/game.gd"
## Visual QA: who does what — list, window, selected woodling, building.
## Run: res://tests/qa24.gd

func _ready() -> void:
	super._ready()
	for k in range(2): await get_tree().process_frame
	tips.hide()
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(1366, 824)
	var file := "res://.runtime/user_copy.json"
	village = Model.new()
	if not FileAccess.file_exists(file) or not village.restore(JSON.parse_string(FileAccess.get_file_as_string(file))): village.seed()
	world.rebuild()
	village.tick(20.0)
	village.speed = 1
	_show_right(true)
	var worker: Dictionary = village.residents[0]
	for r in village.residents: if not r.path.is_empty() and r.job >= 0: worker = r
	var shots := {
		"reiter": func(): right_tabs.current_tab = 2,
		"gewaehlt": func(): _select_resident(worker.id, true),
		"fenster": func(): _popup(people_window, Vector2i(820, 620)),
		"gebaeude": func(): people_window.hide(); _inspect(village.anchor_of(worker.job)),
	}
	for key in shots:
		shots[key].call()
		_update_ui()
		for k in range(12): await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("res://build/qa/leute_%s.png" % key)
	get_tree().quit()
