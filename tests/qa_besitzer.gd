extends "res://scripts/game.gd"
## Visual QA: the village of the player (copy in .runtime) with everything new.

func _ready() -> void:
	super._ready()
	for k in range(2): await get_tree().process_frame
	tips.hide()
	village = Model.new()
	if not village.restore(JSON.parse_string(FileAccess.get_file_as_string("res://.runtime/user_copy.json"))): village.seed()
	print("Rang ", village.rank, " Gebiet ", village.expansion)
	world.rebuild()
	for k in range(400): await get_tree().process_frame
	for shot in [[Vector2i(14, 11), 0.7, "besitzer"], [Vector2i(45, 20), 1.0, "besitzer_huegel"]]:
		for k in range(10):
			camera.zoom = Vector2.ONE * shot[1]
			camera.position = cell_pos(shot[0])
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("res://build/qa/%s.png" % shot[2])
	print("Bilder je Sekunde ", Engine.get_frames_per_second(), " Rang ", village.rank)
	get_tree().quit()
