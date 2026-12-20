extends "res://scripts/game.gd"
## Visual QA: the five landmarks finished and under construction, by day and
## night, with woodlings carrying the goods.

func shot(file: String) -> void:
	for k in range(8): await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("res://build/qa/%s.png" % file)

func _ready() -> void:
	super._ready()
	await get_tree().process_frame
	tips.hide()
	village = Model.new()
	village.seed()
	village.xp = Model.xp_for_level(20)
	village.quest = Model.QUESTS.size()
	for k in Model.INITIAL: village.resources[k] = 270
	village.resources.muenzen = 99999
	for c in village.buildings.keys():
		if c.x >= 3 and c.x <= 24 and c.y >= 13 and c.y <= 23: village.remove(c, false)
	var kinds := ["Dorfbrunnen", "Markthalle", "Handelstor", "Uhrturm", "Denkmal"]
	for i in range(5):
		village.insert(Vector2i(3 + i * 4, 14), kinds[i])
		village.insert(Vector2i(3 + i * 4, 19), kinds[i])
		var b: Dictionary = village.buildings[Vector2i(3 + i * 4, 19)]
		b.site = {"paid": 0, "got": {}}
		for k in Projects.needs(b): b.site.got[k] = int(Projects.needs(b)[k] * i * 0.24)
	for x in [5, 9, 13]: village.insert(Vector2i(x, 23), "Haus")
	village.insert(Vector2i(17, 23), "Lager")
	for x in range(3, 22): village.insert(Vector2i(x, 22), "Weg")
	world.rebuild()
	for i in range(220): village.tick(0.1)
	village.speed = 0
	camera.position = cell_pos(Vector2i(13, 18))
	camera.zoom = Vector2.ONE * 0.95
	for panel in layout_panels.values(): panel.visible = false
	village.elapsed = 1000.0
	await shot("projekte_tag")
	village.elapsed = 1150.0
	await shot("projekte_nacht")
	get_tree().quit()
