extends "res://scripts/game.gd"
## Visual QA for the 0.11 parts of the merged game: donkeys, crystal
## lantern, new crops, the miner, the village book and the three mini-games.

func _ready() -> void:
	super._ready()
	await get_tree().process_frame
	await get_tree().process_frame
	tips.hide()
	var real = Model.new()
	print("example save loads: ", real.restore(JSON.parse_string(FileAccess.get_file_as_string("res://saves/village_v1.json"))), " level ", real.level())
	village = Model.new()
	village.seed()
	village.elapsed = Model.SEASON_LENGTH + 30.0
	village.xp = Model.xp_for_level(22)
	for k in village.resources: village.resources[k] = 110
	village.resources.muenzen = 9000
	village.resources.holz = 900
	village.resources.bretter = 600
	village.resources.stein = 600
	village.resources.wissen = 400
	for id in ["bewaesserung", "karren"]: village.research[id] = 1
	var rows := [[Vector2i(6,14),"Haus"],[Vector2i(9,14),"Haus"],[Vector2i(12,14),"Haus"],[Vector2i(15,14),"HausBerg"],
		[Vector2i(6,17),"Rathaus"],[Vector2i(9,17),"Schule"],[Vector2i(12,17),"Bibliothek"],[Vector2i(15,17),"Akademie"],
		[Vector2i(6,20),"Eselstall"],[Vector2i(10,20),"Bergwerk"],[Vector2i(13,20),"Baeckerei"],[Vector2i(20,12),"Angler"],
		[Vector2i(10,23),"Kristalllaterne"],[Vector2i(12,23),"Laterne"],[Vector2i(14,22),"Feld"],[Vector2i(15,22),"Feld"],[Vector2i(16,22),"Feld"]]
	for row in rows:
		if not village.place(row[0], row[1]): print("could not place ", row, " ", village.notice)
	for i in range(3):
		var bed: Dictionary = village.buildings[Vector2i(14 + i, 22)]
		bed.crop = ["tomaten", "erdbeeren", "kraeuter"][i]; bed.sown = true; bed.progress = 0.95
	for x in range(5, 21): village.place(Vector2i(x, 16), "Weg")
	for x in range(5, 18): village.place(Vector2i(x, 19), "Weg")
	world.rebuild()
	village.tick(60.0)
	for panel in layout_panels.values(): panel.visible = false
	camera.position = cell_pos(Vector2i(13, 19))
	camera.zoom = Vector2.ONE * 1.0
	for k in range(240): await get_tree().process_frame
	_shot("p5_overview")
	camera.position = world.grid_to_screen(Vector2(9, 22)) + Vector2(0, -20)
	camera.zoom = Vector2.ONE * 2.0
	for k in range(60): await get_tree().process_frame
	_shot("p5_esel")
	village.elapsed = Model.SEASON_LENGTH + 240.0 * 0.62
	camera.position = world.grid_to_screen(Vector2(13, 23)) + Vector2(0, -20)
	for k in range(120): await get_tree().process_frame
	_shot("p5_nacht")
	village.elapsed = Model.SEASON_LENGTH + 30.0
	for panel in layout_panels.values(): panel.visible = true
	camera.zoom = Vector2.ONE * 1.0
	mode = "Info"
	inspected = Vector2i(10, 20)
	right_tabs.current_tab = 1
	_update_ui()
	for k in range(20): await get_tree().process_frame
	_shot("p5_panel")
	for kind in ["schuerfen", "angeln", "backen"]:
		inspected = {"schuerfen": Vector2i(10,20), "angeln": Vector2i(20,12), "backen": Vector2i(13,20)}[kind]
		_start_minigame()
		for k in range(20): await get_tree().process_frame
		_shot("p5_wahl_" + kind)
		minigame.start("normal")
		if kind == "schuerfen":
			minigame.press(minigame.tile_rect(minigame.nuggets[0]).get_center())
			for i in range(minigame.tiles.size()):
				if not i in minigame.nuggets:
					minigame.press(minigame.tile_rect(i).get_center())
					break
		for k in range(50): await get_tree().process_frame
		_shot("p5_mini_" + kind)
		var g = minigame
		for k in range(40):
			if minigame == null: break
			g.press(g.tile_rect(k % 12).get_center())
			for f in range(12): await get_tree().process_frame
		for k in range(200):
			if minigame == null: break
			await get_tree().process_frame
		print(kind, " finished: ", minigame == null, " · ", village.notice)
	right_tabs.current_tab = 0
	_update_ui()
	book.popup_centered(Vector2i(760,620))
	_update_ui()
	for k in range(30): await get_tree().process_frame
	_shot("p5_book")
	book.get_child(0, false)
	for child in book.get_children():
		if child is TabContainer: child.current_tab = 3
	for k in range(20): await get_tree().process_frame
	_shot("p5_chronik")
	print("event ", village.event, " chronicle ", village.achievements.keys())
	get_tree().quit()

func _shot(name: String) -> void:
	get_viewport().get_texture().get_image().save_png("res://build/qa/%s.png" % name)
