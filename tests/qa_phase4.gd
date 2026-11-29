extends "res://scripts/game.gd"
## Visual QA for phases 4-8: mining chain, community buildings and every
## page of the village book.

func _ready() -> void:
	super._ready()
	await get_tree().process_frame
	await get_tree().process_frame
	tips.hide()
	get_viewport().gui_embed_subwindows = true
	village = Model.new()
	village.seed()
	village.xp = Model.xp_for_level(16)
	for k in Model.INITIAL: village.resources[k] = 110
	village.resources.muenzen = 9000
	village.resources.wissen = 140
	var rows := [[Vector2i(7,14),"Haus"],[Vector2i(16,14),"Haus"],[Vector2i(19,14),"Haus"],[Vector2i(22,14),"Haus"],[Vector2i(4,14),"HausSchmied"],
		[Vector2i(8,17),"Bergwerk"],[Vector2i(11,17),"Koehlerei"],[Vector2i(14,17),"Schmelze"],[Vector2i(17,17),"Schmiede"],[Vector2i(20,17),"Toepferei"],
		[Vector2i(8,20),"Schule"],[Vector2i(11,20),"Rathaus"],[Vector2i(14,20),"Kontor"],[Vector2i(17,20),"Glashuette"],[Vector2i(20,20),"Weberei"],[Vector2i(21,9),"Lehmgrube"]]
	for row in rows:
		for k in ["holz","stein","bretter","ziegel","glas"]: village.resources[k] = 110
		if not village.place(row[0], row[1]): print("could not place ", row, " ", village.notice)
	for x in range(5, 24): village.place(Vector2i(x, 16), "Weg")
	for x in range(8, 23): village.place(Vector2i(x, 19), "Weg")
	village.research.saegen = 1
	Society.take_loan(village, 1)
	village.relations.schilfhafen = 500
	Society.send_caravan(village, "schilfhafen", "brot", 20, true)
	Society.add_route(village, "schilfhafen", "bretter", 10)
	village.produced.brot = 60
	village.event = {"key": "wanderhaendler", "until": village.elapsed + 200.0, "good": "glas", "amount": 8, "price": 134}
	village.quest = Model.QUESTS.size()
	world.rebuild()
	village.tick(90.0)
	camera.position = cell_pos(Vector2i(15, 17))
	camera.zoom = Vector2.ONE * 0.95
	_update_ui()
	for k in range(90): await get_tree().process_frame
	_shot("p4_overview")
	# A caravan just leaving the trade office.
	village.caravans.clear()
	Society.send_caravan(village, "rebenau", "kaese", 10)
	village.tick(12.0)
	for panel in layout_panels.values(): panel.visible = false
	camera.position = cell_pos(Vector2i(12, 20))
	camera.zoom = Vector2.ONE * 1.6
	for k in range(20): await get_tree().process_frame
	_shot("p4_karawane")
	for panel in layout_panels.values(): panel.visible = true
	camera.position = cell_pos(Vector2i(15, 17))
	camera.zoom = Vector2.ONE * 0.95
	inspected = Vector2i(11, 20)
	right_tabs.current_tab = 1
	category = "Bergbau"
	_catalog()
	_update_ui()
	for k in range(10): await get_tree().process_frame
	_shot("p4_panels")
	for i in range(5):
		book.popup_centered(Vector2i(760, 620))
		book_tabs.current_tab = i
		_update_ui()
		for k in range(12): await get_tree().process_frame
		_shot("p4_book_%d" % i)
	book.hide()
	options.popup_centered(Vector2i(520, 540))
	for k in range(12): await get_tree().process_frame
	_shot("p4_options")
	print("produced: ", village.produced)
	get_tree().quit()

func _shot(name: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/qa"))
	get_viewport().get_texture().get_image().save_png("res://build/qa/%s.png" % name)
