extends "res://scripts/game.gd"
## Visual QA: the new FLUX.2 buildings by day, in the golden evening, at dusk
## (blending into the night picture), at night and at dawn.

func _ready() -> void:
	super._ready()
	await get_tree().process_frame
	await get_tree().process_frame
	tips.hide()
	village = Model.new()
	village.seed()
	village.xp = Model.xp_for_level(24)
	for k in Model.INITIAL: village.resources[k] = 50000
	var rows := [[Vector2i(8,18),"Schmiede"],[Vector2i(11,18),"Rathaus"],[Vector2i(14,18),"Weberei"],[Vector2i(17,18),"Bibliothek"],
		[Vector2i(8,15),"Gasthaus"],[Vector2i(11,15),"Baeckerei"],[Vector2i(14,15),"Muehle"],[Vector2i(17,15),"Akademie"],
		[Vector2i(20,18),"Haus"],[Vector2i(5,15),"HausBaecker"],[Vector2i(4,18),"Huehnerhof"]]
	for row in rows:
		if not village.place(row[0], row[1]): print("could not place ", row, " ", village.notice)
	world.rebuild()
	for panel in layout_panels.values(): panel.visible = false
	camera.zoom = Vector2.ONE * 0.95
	camera.position = cell_pos(Vector2i(13, 16))
	var day := Model.SEASON_LENGTH / 3.0
	for shot in [["mittag", 12.0], ["goldabend", 18.0], ["daemmerung", 19.2], ["nacht", 23.0], ["morgen", 6.5]]:
		village.elapsed = floorf((Model.SEASON_LENGTH + day * 0.2) / 240.0) * 240.0 + fposmod(shot[1] - 7.0, 24.0) / 24.0 * 240.0
		for k in range(40): await get_tree().process_frame
		_shot("tn_" + shot[0])
	get_tree().quit()

func _shot(name: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/qa"))
	get_viewport().get_texture().get_image().save_png("res://build/qa/%s.png" % name)
