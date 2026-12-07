extends "res://scripts/game.gd"
## Visual QA for the painted paddocks: all four with their herds, by day
## and at night, plus a close-up. Run: --script res://tests/qa10.gd

func _ready() -> void:
	super._ready()
	await get_tree().process_frame
	await get_tree().process_frame
	tips.hide()
	village = Model.new()
	village.xp = Model.xp_for_level(14)
	for k in Model.INITIAL: village.resources[k] = 5000
	var kinds := ["Huehnerhof", "Schafweide", "Ziegenstall", "Eselstall"]
	for i in range(4):
		var c := Vector2i(6 + i % 2 * 4, 8 + i / 2 * 4)
		if not village.place(c, kinds[i]): print("could not place ", kinds[i], " ", village.notice)
		else: village.buildings[c].tier = 1 + i % 3
	village.insert(Vector2i(5, 9), "Wildbaum")
	village.insert(Vector2i(13, 13), "Haus")
	village.speed = 1
	world.rebuild()
	for panel in layout_panels.values(): panel.visible = false
	camera.zoom = Vector2.ONE * 2.0
	camera.position = cell_pos(Vector2i(9, 11))
	var day := Model.SEASON_LENGTH / 3.0
	for shot in [["g_tag", 0.25], ["g_nacht", 0.62]]:
		village.elapsed = Model.SEASON_LENGTH + day * 0.2 + 240.0 * shot[1]
		for k in range(240): await get_tree().process_frame
		_shot(shot[0])
	village.elapsed = Model.SEASON_LENGTH + day * 0.2 + 60.0
	camera.zoom = Vector2.ONE * 3.5
	camera.position = cell_pos(Vector2i(7, 9))
	for k in range(120): await get_tree().process_frame
	_shot("g_nah")
	get_tree().quit()

func _shot(name: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/qa"))
	get_viewport().get_texture().get_image().save_png("res://build/qa/%s.png" % name)
