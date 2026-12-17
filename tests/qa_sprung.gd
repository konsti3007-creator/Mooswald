extends "res://scripts/game.gd"
## Visual QA: hare and squirrel leaping across the meadow, picture by picture.
## Run: --script res://tests/qa27.gd (-- prefix of the pictures)

func _ready() -> void:
	super._ready()
	for k in range(2): await get_tree().process_frame
	tips.hide()
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(1100, 620)
	var prefix: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "sprung"
	village = Model.new()
	village.elapsed = Model.SEASON_LENGTH + 300.0
	village.speed = 0
	for panel in layout_panels.values(): panel.visible = false
	world.rebuild()
	var Animal = world.animals_view.AnimalNode
	var runners: Array = []
	for row in [["eichhoernchen", 0.0], ["hase", 34.0]]:
		var node = Animal.new()
		node.a = {"species": row[0], "anim": "walk", "t": 0.0, "dist": 0.0, "facing": 1.0}
		node.z_index = 30
		world.add_child(node)
		runners.append([node, row[1]])
	var start := cell_pos(Vector2i(13, 13))
	for shot in range(48):
		for row in runners:
			# 24 pictures a second at the walking speed of both animals.
			row[0].a.dist = shot / 24.0 * 0.9 * 50.91 / 1.3
			row[0].position = start + Vector2(-50 + row[0].a.dist * Animal.PIXELS_PER_DIST, row[1])
			row[0].refresh()
		camera.zoom = Vector2.ONE * 5.0
		camera.position = start + Vector2(0, 8)
		await get_tree().process_frame
		await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("res://build/qa/%s_%02d.png" % [prefix, shot])
	get_tree().quit()
