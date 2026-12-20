extends "res://scripts/game.gd"
## Visual QA: woodlings meeting on a path, and hen, duck and hedgehog from behind.

func _ready() -> void:
	super._ready()
	for k in range(2): await get_tree().process_frame
	tips.hide()
	village = Model.new()
	if not village.restore(JSON.parse_string(FileAccess.get_file_as_string("res://.runtime/user_copy.json"))): village.seed()
	for panel in layout_panels.values(): panel.visible = false
	world.rebuild()
	village.speed = 1
	for k in range(6):
		for i in range(70): await get_tree().process_frame
		camera.zoom = Vector2.ONE * 1.4
		camera.position = cell_pos(Vector2i(14, 11))
		await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("res://build/qa/begegnung_%d.png" % k)
	get_tree().quit()
