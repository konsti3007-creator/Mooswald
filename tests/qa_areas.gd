extends "res://scripts/game.gd"
## Visual QA for the late areas: hill country and moor meadows.

func _ready() -> void:
	super._ready()
	await get_tree().process_frame
	await get_tree().process_frame
	tips.hide()
	village = Model.new()
	village.seed()
	village.xp = Model.xp_for_level(16)
	for k in Model.INITIAL: village.resources[k] = 5000
	for i in range(4): village.expand()
	for row in [[Vector2i(41,14),"Haus"],[Vector2i(44,14),"Bergwerk"],[Vector2i(41,18),"Haus"],[Vector2i(8,32),"Haus"],[Vector2i(12,32),"Forsthaus"]]:
		if not village.can_place(row[0], row[1]):
			for c in village.footprint(row[0], row[1]): village.remove(c, false)
		if not village.place(row[0], row[1]): print("could not place ", row, " ", village.notice)
	world.rebuild()
	village.tick(60.0)
	for panel in layout_panels.values(): panel.visible = false
	camera.zoom = Vector2.ONE * 0.6
	camera.position = cell_pos(Vector2i(44, 20))
	for k in range(60): await get_tree().process_frame
	_shot("p5_huegel")
	camera.position = cell_pos(Vector2i(14, 33))
	for k in range(60): await get_tree().process_frame
	_shot("p5_moor")
	camera.zoom = Vector2.ONE * 0.45
	camera.position = cell_pos(Vector2i(26, 20))
	for k in range(60): await get_tree().process_frame
	_shot("p5_karte")
	get_tree().quit()

func _shot(name: String) -> void:
	get_viewport().get_texture().get_image().save_png("res://build/qa/%s.png" % name)
