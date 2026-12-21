extends "res://scripts/game.gd"
## Visual QA: every workshop movement of its own and the woodling who brings
## in a bed the player has harvested; pictures in build/qa/.

const AnimDefs = preload("res://scripts/anim/anim_defs.gd")

func shot(label: String, frames := 2) -> void:
	for k in range(frames): await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("res://build/qa/bewegung_%s.png" % label)

func fresh(kind: String) -> Dictionary:
	village = Model.new()
	village.seed()
	village.quest = Model.QUESTS.size()
	village.xp = Model.xp_for_level(20)
	village.elapsed = Model.SEASON_LENGTH + 30.0
	for k in village.resources: village.resources[k] = 30
	village.insert(Vector2i(7, 13), "Haus")
	village.insert(Vector2i(11, 15), kind)
	Residents.sync_population(village)
	world.rebuild()
	camera.zoom = Vector2.ONE * 3.2
	return village.buildings[Vector2i(11, 15)]

func _ready() -> void:
	super._ready()
	for k in range(2): await get_tree().process_frame
	tips.hide()
	var kinds: Array = OS.get_cmdline_user_args().slice(1)
	if kinds.is_empty(): kinds = ["Schafweide", "Ziegenstall", "Weberei", "Toepferei", "Mosterei", "Koehlerei", "Raeucherei", "korn", "karotten", "Schule", "Nacht"]
	for kind in kinds:
		if Model.CROPS.has(kind):
			var b := fresh("Feld")
			b.merge({"sown": true, "crop": kind, "progress": 1.0}, true)
			for i in range(10): village.tick(0.1)
			village.harvest(Vector2i(11, 15))
			var n := 0
			for i in range(500):
				village.tick(0.05)
				await get_tree().process_frame
				var left := Residents.picking(village, b)
				camera.position = cell_pos(Vector2i(11, 15))
				if left >= 0.0 and (n == 0 and left < 0.9 or n == 1 and left < 0.4):
					await shot("%s_%d" % [kind, n], 1)
					n += 1
				if n == 2: break
			if n < 2: print("QA nobody reaped ", kind)
			continue
		if kind in ["Schule", "Nacht"]:
			fresh("Schule")
			village.insert(Vector2i(4, 13), "Haus")
			Residents.sync_population(village)
			var people: Array = village.residents
			village.elapsed = Model.SEASON_LENGTH + (2.0 if kind == "Schule" else 150.0)
			if kind == "Schule":
				Families.pair(village, people[0], people[1])
				for i in range(5): Families.born(village, people[0]).born = village.elapsed - (5.0 + i) * 240.0
			world.rebuild()
			camera.zoom = Vector2.ONE * 2.4
			camera.position = cell_pos(Vector2i(12, 16) if kind == "Schule" else Vector2i(6, 14)) + Vector2(0, 40)
			for i in range(700 if kind == "Schule" else 500):
				village.tick(0.05)
				await get_tree().process_frame
			for w in Families.children(village): print("QA ", w.status, " ", w.anim, " ", Vector2(w.x, w.y), " ", Families.age(village, w))
			await shot(kind)
			continue
		fresh(kind)
		var want: String = AnimDefs.WORK_ANIM[kind]
		var seen := 0
		for i in range(1500):
			village.tick(0.05)
			var who := {}
			for r in village.residents: if r.anim == want: who = r
			if who.is_empty(): continue
			camera.position = cell_pos(Vector2i(roundi(who.x), roundi(who.y)))
			for step in range(4): village.tick(0.05)
			await shot("%s_%d" % [kind, seen])
			seen += 1
			if seen == 3: break
		if seen < 3: print("QA nobody worked at ", kind)
	get_tree().quit()
