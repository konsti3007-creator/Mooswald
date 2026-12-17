extends "res://scripts/game.gd"
## Visual QA: requests of the woodlings. Run: res://tests/qa25.gd

func _ready() -> void:
	super._ready()
	for k in range(2): await get_tree().process_frame
	tips.hide()
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(1366, 824)
	var file := "res://.runtime/user_copy.json"
	village = Model.new()
	if not FileAccess.file_exists(file) or not village.restore(JSON.parse_string(FileAccess.get_file_as_string(file))): village.seed()
	village.tick(20.0)
	for i in range(3): Favors._ask(village)
	var r: Dictionary = village.residents[0]
	village.hearts[r.id] = 3
	village.gifts = 1
	var bring := {"rid": r.id, "kind": "bringen", "key": "brot", "goal": 6, "done": 0, "since": 0, "taken": false, "coins": 120, "xp": 90}
	village.favors = [bring] + village.favors.slice(0, 2)
	var home: Vector2i = village.anchor_of(r.home)
	var spot := home
	for y in range(2, 6): for x in range(-3, 4): if village.can_place(home + Vector2i(x, y), "Herzbaum"): spot = home + Vector2i(x, y)
	village.place(spot, "Herzbaum")
	world.rebuild()
	village.speed = 1
	_show_right(true)
	var search := {"rid": village.residents[5].id, "kind": "suchen", "key": "Laterne", "goal": 1, "done": 0, "since": 0, "taken": true, "coins": 120, "xp": 90, "cell": [home.x, home.y]}
	var lost: Vector2i = Favors._hiding_place(village, r)
	search.cell = [lost.x, lost.y]
	var shots := {
		"karte": func(): right_tabs.current_tab = 0; camera.position = cell_pos(home),
		"fenster": func(): _select_resident(r.id, true); _open_favor(r.id),
		"angenommen": func(): Favors.take(village, bring),
		"suche": func(): favor_window.hide(); village.favors.append(search); camera.position = cell_pos(lost),
		"natur": func(): open_drawer("Natur"),
	}
	for key in shots:
		shots[key].call()
		_update_ui()
		for k in range(14): await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("res://build/qa/anliegen_%s.png" % key)
	get_tree().quit()
