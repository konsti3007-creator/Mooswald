extends "res://scripts/game.gd"
## Visual QA for the animals: every species beside each other in one step
## cycle (a_lauf), grazing (a_gras), lying and swimming (a_ruhe), and the
## herds on their paddocks (a_herde). Run: --script res://tests/qa12.gd

func _ready() -> void:
	super._ready()
	await get_tree().process_frame
	tips.hide()
	village = Model.new()
	village.xp = Model.xp_for_level(14)
	for k in Model.INITIAL: village.resources[k] = 5000
	for row in [[Vector2i(6, 8), "Huehnerhof"], [Vector2i(10, 8), "Schafweide"], [Vector2i(6, 12), "Ziegenstall"], [Vector2i(10, 12), "Eselstall"]]:
		if not village.place(row[0], row[1]): print("could not place ", row)
	village.elapsed = Model.SEASON_LENGTH + 60.0
	village.speed = 1
	world.rebuild()
	for panel in layout_panels.values(): panel.visible = false
	var sheet := Node2D.new()
	sheet.z_index = 100
	add_child(sheet)
	var ground := ColorRect.new()
	ground.color = Color("6f9a48")
	ground.size = Vector2(1200, 800)
	ground.position = Vector2(-600, -60)
	sheet.add_child(ground)
	var nodes: Array = []
	var kinds: Array = world.animals_view.AnimalNode.HEIGHT.keys()
	for i in range(kinds.size()):
		for j in range(8):
			var node = world.animals_view.AnimalNode.new()
			node.a = {"species": kinds[i], "anim": "walk", "t": 0.0, "dist": 0.0, "facing": [-1.0, -1.0, -1.0, 1.0, 2.4, 2.4, -2.4, -2.4][j]}
			node.position = Vector2(-200 + j * 56, i * 46)
			sheet.add_child(node)
			nodes.append([node, j])
	camera.zoom = Vector2.ONE * 2.4
	camera.position = Vector2(0, 170)
	for shot in ["a_lauf", "a_gras", "a_ruhe"]:
		for entry in nodes:
			var node = entry[0]
			if shot == "a_lauf": node.a.dist = entry[1] / 8.0 * node.height() * node.STRIDE[node.a.species] / node.PIXELS_PER_DIST
			else:
				node.a.anim = "graze" if shot == "a_gras" else ["idle", "sleep", "swim"][entry[1] % 3]
				node.a.t = 10.0 + entry[1] * 0.12
				node.last_t = 10.0
				node.head = 0.0
			node.refresh()
		for k in range(4): await get_tree().process_frame
		_shot(shot)
	sheet.queue_free()
	camera.position = cell_pos(Vector2i(9, 11))
	for n in range(3):
		for k in range(150): await get_tree().process_frame
		_shot("a_herde%d" % n)
	get_tree().quit()

func _shot(name: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/qa"))
	get_viewport().get_texture().get_image().save_png("res://build/qa/%s.png" % name)
