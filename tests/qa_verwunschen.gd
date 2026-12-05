extends "res://scripts/game.gd"
## Visual QA: seasonal trees, enchanted decorations, buildings dressed up
## by their surroundings, morning mist and night glow.

func _ready() -> void:
	super._ready()
	await get_tree().process_frame
	await get_tree().process_frame
	tips.hide()
	village = Model.new()
	village.seed()
	village.xp = Model.xp_for_level(12)
	for k in Model.INITIAL: village.resources[k] = 5000
	# At the pond, at the forest, at the road with a neighbour, at boulders.
	for row in [[Vector2i(22,12),"Haus"],[Vector2i(7,6),"Haus"],[Vector2i(14,13),"Haus"],[Vector2i(17,13),"Muehle"],[Vector2i(22,15),"Saegewerk"],
		[Vector2i(11,15),"Leuchtpilze"],[Vector2i(12,16),"Laternenpilz"],[Vector2i(10,16),"Kristall"],[Vector2i(13,16),"Baum"],[Vector2i(9,14),"Leuchtpilze"]]:
		if not village.place(row[0], row[1]): print("could not place ", row, " ", village.notice)
	for name in ["Haus"]:
		for c in village.buildings:
			if village.buildings[c].type == name: print(c, " ", village.surroundings(c))
	world.rebuild()
	for panel in layout_panels.values(): panel.visible = false
	camera.zoom = Vector2.ONE * 0.85
	camera.position = cell_pos(Vector2i(15, 11))
	var day := Model.SEASON_LENGTH / 3.0
	# Summer noon, autumn, winter, spring morning mist, summer night.
	for shot in [["sommer", 1, 0.25], ["herbst", 2, 0.25], ["winter", 3, 0.25], ["fruehling_nebel", 0, 0.0], ["nacht", 1, 0.62]]:
		village.elapsed = Model.SEASON_LENGTH * shot[1] + day * 0.2 + 240.0 * shot[2]
		for k in range(40): await get_tree().process_frame
		_shot("v_" + shot[0])
	camera.zoom = Vector2.ONE * 1.7
	camera.position = cell_pos(Vector2i(22, 13))
	village.elapsed = Model.SEASON_LENGTH + day * 0.2 + 60.0
	for k in range(30): await get_tree().process_frame
	_shot("v_nah_wasser")
	camera.position = cell_pos(Vector2i(13, 15))
	for k in range(30): await get_tree().process_frame
	_shot("v_nah_dorf")
	get_tree().quit()

func _shot(name: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/qa"))
	get_viewport().get_texture().get_image().save_png("res://build/qa/%s.png" % name)
