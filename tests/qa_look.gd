extends "res://scripts/game.gd"
## Visual QA: every window in the wood-and-moss look, with a grown village.
## Run: res://tests/qa22.gd [-- name] (only pictures whose name contains it)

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
	var bed := Vector2i(-1, -1)
	for c in village.buildings: if village.buildings[c].type == "Feld": bed = c
	_show_right(true)
	var shots := {
		"auftraege": func(): right_tabs.current_tab = 0,
		"beet": func(): _inspect(bed),
		"bewohner": func(): right_tabs.current_tab = 2,
		"lager": func(): right_tabs.current_tab = 3,
		"baumenue": func(): open_drawer("Handwerk"),
		"pause": func(): drawer_open = false; drawer.visible = false; village.speed = 0,
		"menue": func(): village.speed = 1; _open_menu(),
		"optionen": func(): quit_dialog.hide(); _popup(options, Vector2i(540, 560)),
		"hilfe": func(): options.hide(); _popup(tips, Vector2i(720, 620)),
		"neues_dorf": func(): tips.hide(); _popup(reset_dialog, Vector2i(520, 150)),
		"buch0": func(): reset_dialog.hide(); _popup(book, Vector2i(760, 620)); book_tabs.current_tab = 0,
		"buch2": func(): book_tabs.current_tab = 2,
		"buch3": func(): book_tabs.current_tab = 3,
		"liste": func(): trade_good.show_popup(),
		"spielwahl": func(): trade_good.get_popup().hide(); book.hide(); inspected = _first("Angler"); _start_minigame(),
	}
	var only := OS.get_cmdline_user_args()
	for key in shots:
		shots[key].call()
		_update_ui()
		for k in range(12): await get_tree().process_frame
		if only.is_empty() or only[0] in key: get_viewport().get_texture().get_image().save_png("res://build/qa/look_%s.png" % key)
	get_tree().quit()

func _first(kind: String) -> Vector2i:
	for c in village.buildings: if village.buildings[c].type == kind: return c
	return Vector2i(-1, -1)
