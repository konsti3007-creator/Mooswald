extends "res://scripts/game.gd"
## Visual QA of the fishing stage: choice, aiming, waiting, bite, fight,
## catch and result through the seasons. Run: --script res://tests/qa19.gd

func _ready() -> void:
	super._ready()
	await get_tree().process_frame
	await get_tree().process_frame
	tips.hide()
	village = Model.new()
	village.xp = Model.xp_for_level(14)
	village.insert(Vector2i(20, 12), "Angler")
	village.insert(Vector2i(16, 12), "Haus")
	for k in ["brot", "fisch"]: village.resources[k] = 20
	village.fish_book = {"rotauge": [4, 31], "karpfen": [1, 72], "barsch": [2, 40]}
	village.speed = 1
	world.rebuild()
	village.tick(20.0)
	mode = "Info"
	var n := 0
	for s in [["sommer", 1, 60.0], ["nacht", 1, 150.0], ["fruehling", 0, 60.0], ["herbst", 2, 60.0], ["winter", 3, 60.0]]:
		village.elapsed = Model.SEASON_LENGTH * (4 + s[1]) + s[2]
		inspected = Vector2i(20, 12)
		_start_minigame()
		await _shot(s[0] + "_wahl")
		minigame.start("normal", 11 + n)
		n += 1
		await _shot(s[0] + "_teich")
		for round_index in range(3):
			var f: Dictionary = minigame.game.fish[0]
			minigame.press(Vector2(668, 380))
			minigame.pull_to = Vector2(668, 380) - (f.pos + Vector2(50, 0) - Vector2(668, 636)) / 2.2
			if round_index == 0: await _shot(s[0] + "_wurf")
			minigame.release(minigame.pull_to)
			var shots := {}
			for k in range(20000):
				var g = minigame.game
				if g.phase == "aim" and k > 5: break
				if minigame.panel.visible: break
				if round_index == 0 and not shots.has(g.phase) and g.phase in ["wait", "bite", "landed"]:
					shots[g.phase] = true
					if g.phase == "landed": minigame.advance(0.5)
					await _shot(s[0] + "_" + g.phase)
				if round_index == 0 and g.phase == "fight" and g.distance < 0.6 and not shots.has("fight"):
					shots.fight = true
					await _shot(s[0] + "_drill")
				match g.phase:
					"bite", "landed": g.press()
					"fight":
						if g.running or g.warns() or g.tension > 0.65: g.release()
						elif g.tension < 0.5: g.press()
				minigame.advance(1.0 / 60.0)
		await _shot(s[0] + "_ergebnis")
		minigame.close()
		await get_tree().process_frame
	get_tree().quit()

func _shot(shot_name: String) -> void:
	if minigame != null: minigame.set_process(false)
	if minigame != null: minigame.advance(0.02)
	for k in range(3): await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("res://build/qa/angel_%s.png" % shot_name)
