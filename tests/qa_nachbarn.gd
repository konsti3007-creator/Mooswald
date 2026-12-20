extends "res://scripts/game.gd"
## Visual QA: the forest map and a visit to every neighbour village.

func shot(file: String) -> void:
	for k in range(10): await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("res://build/qa/%s.png" % file)

func _ready() -> void:
	super._ready()
	await get_tree().process_frame
	tips.hide()
	village = Model.new()
	village.seed()
	village.xp = Model.xp_for_level(20)
	village.elapsed = 1000.0
	village.resources.brot = 70
	village.relations = {"schilfhafen": 400, "rebenau": 1000, "nebelmoor": 100, "eichenfurt": 700}
	village.orders = [{"to": "schilfhafen", "good": "brot", "amount": 125, "given": 20, "until": 10, "why": 0}]
	world.rebuild()
	_open_map()
	await shot("waldkarte")
	for n in Content.NEIGHBORS:
		visit(n.key)
		camera.zoom = Vector2.ONE * 0.8
		for k in range(40): await get_tree().process_frame
		await shot("besuch_" + n.key)
		go_home()
	get_tree().quit()
