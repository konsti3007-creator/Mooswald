extends "res://scripts/game.gd"
## Visual QA: the middle of every village by day, night and season, and the photo mode.

func shot(label: String, at: Vector2i, zoom: float) -> void:
	for k in range(12):
		camera.zoom = Vector2.ONE * zoom
		camera.position = cell_pos(at)
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("res://build/qa/%s.png" % label)

func _ready() -> void:
	super._ready()
	for k in range(2): await get_tree().process_frame
	tips.hide()
	village = Model.new()
	village.seed()
	for i in range(300): village.tick(0.1)
	world.rebuild()
	for season in range(4):
		village.elapsed = Model.SEASON_LENGTH * season + 300.0
		village.speed = 0
		await shot("mitte_%d" % season, Vector2i(13, 12), 1.5)
	village.elapsed = Model.SEASON_LENGTH + 170.0
	village.rank = 3
	await shot("mitte_nacht", Vector2i(13, 12), 1.5)
	village.rank = 0
	village.elapsed = Model.SEASON_LENGTH + 300.0
	ui_layer.visible = false
	for key in Content.NEIGHBOR_VILLAGES:
		visit(key)
		village.speed = 0
		ui_layer.visible = false
		await shot("mitte_" + key, Content.NEIGHBOR_VILLAGES[key].at, 1.1)
		village.elapsed = Model.SEASON_LENGTH + 170.0
		await shot("mitte_%s_nacht" % key, Content.NEIGHBOR_VILLAGES[key].at, 1.1)
		go_home()
	ui_layer.visible = true
	inspected = Vector2i(10, 9)
	_open_photo()
	await shot("foto_leiste", Vector2i(13, 12), 1.2)
	photo.folder = ProjectSettings.globalize_path("res://build/qa/fotos")
	await photo.save_picture()
	await photo.save_picture()
	print(photo.note.text, DirAccess.get_files_at(photo.folder))
	await shot("foto_danach", Vector2i(13, 12), 1.2)
	photo.close()
	await shot("foto_zurueck", Vector2i(13, 12), 1.2)
	get_tree().quit()
