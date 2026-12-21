extends "res://scripts/game.gd"
## Visual QA: a woodling picks the fruit tree and the berry bush the player
## has harvested; pictures in build/qa/.

func shot(label: String, frames := 6) -> void:
	for k in range(frames): await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("res://build/qa/pfluecken_%s.png" % label)

func _ready() -> void:
	super._ready()
	for k in range(2): await get_tree().process_frame
	tips.hide()
	village = Model.new()
	village.seed()
	village.quest = Model.QUESTS.size()
	village.xp = Model.xp_for_level(9)
	village.elapsed = Model.SEASON_LENGTH + 30.0
	for k in village.resources: village.resources[k] = 20
	village.insert(Vector2i(7, 13), "Haus")
	village.insert(Vector2i(10, 16), "Apfelbaum")
	village.insert(Vector2i(13, 16), "Beeren")
	Residents.sync_population(village)
	world.rebuild()
	for at in [Vector2i(10, 16), Vector2i(13, 16)]:
		var b: Dictionary = village.buildings[at]
		b.progress = 1.0
		for i in range(10): village.tick(0.1)
		camera.position = cell_pos(at)
		camera.zoom = Vector2.ONE * 2.6
		await shot("%s_reif" % b.type)
		village.harvest(at)
		var n := 0
		for i in range(400):
			village.tick(0.05)
			await get_tree().process_frame
			var left := Residents.picking(village, b)
			if left >= 0.0 and left < 1.0 and (n == 0 and left < 0.9 or n == 1 and left < 0.5 or n == 2 and left < 0.15):
				await shot("%s_%d" % [b.type, n], 1)
				n += 1
			if n == 3: break
	get_tree().quit()
