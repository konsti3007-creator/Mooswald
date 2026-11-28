extends "res://scripts/game.gd"
## Visual QA for phase 4: pits, mine, smelter, smithy and the other new
## workshops with their signs; store view with the new goods.

func _ready() -> void:
	super._ready()
	await get_tree().process_frame
	await get_tree().process_frame
	tips.hide()
	# The owner's example village must still load with the new schema.
	var real = Model.new()
	print("example save loads: ", real.restore(JSON.parse_string(FileAccess.get_file_as_string("res://saves/village_v1.json"))), " level ", real.level())
	village = Model.new()
	village.seed()
	village.elapsed = Model.SEASON_LENGTH + 30.0
	village.xp = Model.xp_for_level(16)
	for k in village.resources: village.resources[k] = 110
	village.resources.muenzen = 5000
	village.resources.holz = 600
	var rows := [[Vector2i(6,14),"Haus"],[Vector2i(9,14),"Haus"],[Vector2i(12,14),"Haus"],[Vector2i(15,14),"Haus"],[Vector2i(18,14),"Haus"],
		[Vector2i(6,17),"Koehlerei"],[Vector2i(9,17),"Toepferei"],[Vector2i(12,17),"Bergwerk"],[Vector2i(15,17),"Schmelze"],[Vector2i(15,20),"Schmiede"],
		[Vector2i(6,20),"Glashuette"],[Vector2i(18,20),"Weberei"],[Vector2i(12,20),"Goldschmiede"],[Vector2i(20,12),"Lehmgrube"],[Vector2i(21,9),"Sandgrube"]]
	for row in rows:
		if not village.place(row[0], row[1]): print("could not place ", row, " ", village.notice)
	for x in range(5, 22): village.place(Vector2i(x, 16), "Weg")
	for x in range(5, 21): village.place(Vector2i(x, 19), "Weg")
	world.rebuild()
	village.tick(60.0)
	for panel in layout_panels.values(): panel.visible = false
	camera.position = cell_pos(Vector2i(14, 17))
	camera.zoom = Vector2.ONE * 1.0
	for k in range(240): await get_tree().process_frame
	_shot("p4_overview")
	camera.position = world.grid_to_screen(Vector2(14, 18)) + Vector2(0, -20)
	camera.zoom = Vector2.ONE * 2.0
	for k in range(60): await get_tree().process_frame
	_shot("p4_schmelze")
	for panel in layout_panels.values(): panel.visible = true
	camera.zoom = Vector2.ONE * 1.0
	open_drawer("Handwerk")
	for k in range(30): await get_tree().process_frame
	_shot("p4_menu")
	print("produced ", village.produced)
	get_tree().quit()

func _shot(name: String) -> void:
	get_viewport().get_texture().get_image().save_png("res://build/qa/%s.png" % name)
