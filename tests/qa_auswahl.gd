extends "res://scripts/game.gd"
## Visual QA: marked and selected objects in a dense forest. Run: res://tests/qa21.gd

func _ready() -> void:
	super._ready()
	for k in range(2): await get_tree().process_frame
	tips.hide()
	village = Model.new()
	village.xp = Model.xp_for_level(12)
	for x in range(5, 11):
		for y in range(4, 10): village.insert(Vector2i(x, y), "Wildbaum")
	village.insert(Vector2i(12, 7), "Haus")
	village.insert(Vector2i(12, 10), "Feld", 1.0)
	village.insert(Vector2i(11, 10), "Feld")
	village.insert(Vector2i(14, 10), "Apfelbaum", 1.0)
	village.elapsed = Model.SEASON_LENGTH + 60.0
	village.speed = 0
	world.rebuild()
	camera.zoom = Vector2.ONE * 1.3
	camera.position = cell_pos(Vector2i(10, 8))
	set_process(false)
	for s in [["wald", "Info", Vector2i(7, 7), Vector2i(8, 8)], ["haus", "Info", Vector2i(12, 7), Vector2i(12, 10)], ["obst", "Info", Vector2i(-1, -1), Vector2i(14, 10)], ["abriss", "Abriss", Vector2i(-1, -1), Vector2i(8, 8)], ["bewegen", "Bewegen", Vector2i(-1, -1), Vector2i(12, 7)]]:
		mode = s[1]
		inspected = s[2]
		hover_cell = s[3]
		hover_resident = village.residents[0].id if s[0] == "obst" and not village.residents.is_empty() else -1
		for k in range(30):
			world.update(0.05, 0.05 if k < 5 else 0.0)
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("res://build/qa/wahl_%s.png" % s[0])
	get_tree().quit()
