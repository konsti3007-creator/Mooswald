extends "res://scripts/game.gd"
## Visual QA: rain, lightning, mushrooms, snowfall; pictures in build/qa/.

func shot(label: String, at: Vector2i, zoom: float, frames := 20) -> void:
	for k in range(frames):
		camera.zoom = Vector2.ONE * zoom
		camera.position = cell_pos(at)
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("res://build/qa/%s.png" % label)

func at_day(kind: String, seconds: float) -> void:
	for day in range(1, 400):
		var p := Weather.plan(day)
		if p.kind != kind: continue
		village.elapsed = day * 240.0 + p.from - 2.0
		village.last_day = day
		village.mushroom_day = day - 1
		for i in range(int((seconds + 2.0) * 10)): village.tick(0.1)
		return

func _ready() -> void:
	super._ready()
	for k in range(2): await get_tree().process_frame
	tips.hide()
	village = Model.new()
	village.seed()
	village.quest = 14
	for spot in [[Vector2i(7, 13), "Haus"], [Vector2i(17, 13), "Haus"]]: village.insert(spot[0], spot[1])
	village.speed = 0
	world.rebuild()
	at_day("regen", 20.0)
	await shot("wetter_regen", Vector2i(16, 10), 1.0)
	at_day("regen", 110.0)
	_update_ui()
	await shot("wetter_pilze", Vector2i(village.mushrooms[0][0], village.mushrooms[0][1]), 1.6)
	print(village.mushrooms, village.notice)
	at_day("gewitter", 15.0)
	world.visual_time = 0.0
	for k in range(10):
		world.visual_time = 7.0 * k + 0.2
		await get_tree().process_frame
	await shot("wetter_gewitter", Vector2i(13, 12), 1.0, 2)
	world.visual_time = 3.0
	await shot("wetter_gewitter2", Vector2i(13, 12), 1.0, 2)
	at_day("schnee", 60.0)
	await shot("wetter_schnee", Vector2i(13, 12), 1.0, 200)
	get_tree().quit()
