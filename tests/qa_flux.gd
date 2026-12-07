extends "res://scripts/game.gd"
## Visual QA for the FLUX pictures: crop beds in every stage, pens with
## painted animals, boulders, worked trees, decorations, lanterns at night.

func _ready() -> void:
	super._ready()
	await get_tree().process_frame
	await get_tree().process_frame
	tips.hide()
	village = Model.new()
	village.seed()
	village.xp = Model.xp_for_level(14)
	for k in Model.INITIAL: village.resources[k] = 5000
	var crops := ["korn", "karotten", "kohl", "kartoffeln", "zwiebeln", "kuerbis", "flachs", "sonnenblumen", "tomaten", "erdbeeren", "kraeuter"]
	for i in range(crops.size()):
		var c := Vector2i(8 + i % 6, 12 + i / 6)
		if village.place(c, "Feld"):
			var b: Dictionary = village.buildings[c]
			b.crop = crops[i]
			b.progress = [0.1, 0.4, 0.6, 1.0][i % 4]
	for row in [[Vector2i(15,13),"HausBerg"],[Vector2i(17,15),"Eselstall"],[Vector2i(12,15),"Schafweide"],[Vector2i(8,15),"Brunnen"],[Vector2i(9,15),"Bank"],
		[Vector2i(10,15),"Laterne"],[Vector2i(11,15),"Kristalllaterne"],[Vector2i(8,16),"Blumenbeet"],[Vector2i(9,16),"Strauch"],
		[Vector2i(10,17),"Felsen"],[Vector2i(11,17),"Felsen"],[Vector2i(12,18),"Felsen"],[Vector2i(14,17),"Wildbaum"],[Vector2i(15,18),"Wildbaum"]]:
		if not village.place(row[0], row[1]): print("could not place ", row, " ", village.notice)
	var n := 0
	for c in village.buildings:
		var b: Dictionary = village.buildings[c]
		if b.type == "Felsen": b.stock = [6, 3, 1][n % 3]; n += 1
		if b.type == "Wildbaum" and c == Vector2i(14,17): b.stock = 2
		if b.type == "Wildbaum" and c == Vector2i(15,18): b.stock = 0; b.progress = 0.4
	world.rebuild()
	for panel in layout_panels.values(): panel.visible = false
	camera.zoom = Vector2.ONE * 1.5
	camera.position = cell_pos(Vector2i(11, 15))
	var day := Model.SEASON_LENGTH / 3.0
	for shot in [["f_tag", 1, 0.25], ["f_nacht", 1, 0.62]]:
		village.elapsed = Model.SEASON_LENGTH * shot[1] + day * 0.2 + 240.0 * shot[2]
		for k in range(60): await get_tree().process_frame
		_shot(shot[0])
	camera.position = cell_pos(Vector2i(16, 15))
	village.elapsed = Model.SEASON_LENGTH + day * 0.2 + 60.0
	for k in range(60): await get_tree().process_frame
	_shot("f_gehege")
	camera.zoom = Vector2.ONE * 3.0
	camera.position = cell_pos(Vector2i(13, 16))
	for k in range(30): await get_tree().process_frame
	_shot("f_tiere")
	get_tree().quit()

func _shot(name: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/qa"))
	get_viewport().get_texture().get_image().save_png("res://build/qa/%s.png" % name)
