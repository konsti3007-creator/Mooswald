extends "res://scripts/game.gd"
## Visual QA of the mini-games except fishing (qa_angeln): choice, play and
## result, through the real game. Run in a window: res://tests/qa20.gd

const HOUSES := {"schuerfen": "Bergwerk", "backen": "Baeckerei", "schmieden": "Schmiede", "hueten": "Schafweide", "dorffest": "Rathaus"}

func _ready() -> void:
	super._ready()
	for k in range(2): await get_tree().process_frame
	tips.hide()
	village = Model.new()
	village.xp = Model.xp_for_level(14)
	village.insert(Vector2i(16, 12), "Haus")
	village.mini_best.rezepte = 7
	village.speed = 1
	world.rebuild()
	mode = "Info"
	village.elapsed = Model.SEASON_LENGTH * 5 + 60.0
	for kind in HOUSES:
		village.insert(Vector2i(20, 12), HOUSES[kind])
		village.tick(1.0)
		inspected = Vector2i(20, 12)
		_start_minigame()
		await _shot(kind + "_wahl")
		minigame.start("normal", 5)
		await _shot(kind + "_start")
		await call("_" + kind)
		await _shot(kind + "_ergebnis")
		minigame.close()
		await get_tree().process_frame
		village.remove(Vector2i(20, 12), false)
	for other in ["Ziegenstall", "Huehnerhof"]:
		village.elapsed = Model.SEASON_LENGTH * 5 + 150.0
		village.insert(Vector2i(20, 12), other)
		inspected = Vector2i(20, 12)
		_start_minigame()
		minigame.start("schwer", 8)
		minigame.game.goal = Vector2(500, 420)
		for i in range(90): minigame.advance(1.0 / 60.0)
		await _shot("hueten_" + other)
		minigame.close()
		await get_tree().process_frame
		village.remove(Vector2i(20, 12), false)
	get_tree().quit()

func _schuerfen() -> void:
	var g = minigame.game
	for c in [Vector2i(8, 1), Vector2i(8, 2), Vector2i(8, 3), Vector2i(7, 3), Vector2i(6, 3), Vector2i(6, 4), Vector2i(6, 5), Vector2i(7, 5), Vector2i(8, 5), Vector2i(8, 6), Vector2i(8, 7), Vector2i(9, 7), Vector2i(10, 7), Vector2i(10, 8), Vector2i(10, 9)]:
		minigame.pointer = minigame._centre(c) - Vector2(0, minigame.camera)
		g.go(c)
		if c == Vector2i(6, 4):
			minigame.advance(0.1)
			await _shot("schuerfen_graben")
		for i in range(60): minigame.advance(1.0 / 60.0)
	minigame.pointer = minigame._centre(Vector2i(10, 10)) - Vector2(0, minigame.camera)
	g.found.append_array(["rubin", "gold", "gold", "saphir"])
	await _shot("schuerfen_tief")
	g.go_home()
	for i in range(900): minigame.advance(1.0 / 60.0)

func _backen() -> void:
	var shots := {}
	for i in range(4000):
		var g = minigame.game
		if minigame.panel.visible: return
		for k in range(3):
			if g.state(k) == "golden":
				if not shots.has("gold"):
					shots.gold = true
					await _shot("backen_ofen")
				g.take(k)
		if g.mixed(): g.knead()
		elif g.active > 0: g.add(g.steps()[g.bowl.size()])
		if g.mixed() and g.kneaded == 2 and not shots.has("teig"):
			shots.teig = true
			await _shot("backen_teig")
		elif g.bowl.size() == 2 and not shots.has("schuessel"):
			shots.schuessel = true
			await _shot("backen_schuessel")
		for k in range(24): minigame.advance(1.0 / 60.0)

func _schmieden() -> void:
	var shots := {}
	for i in range(8000):
		var g = minigame.game
		if minigame.panel.visible: return
		if g.phase == "heat":
			if not g.blowing: minigame.press(Vector2.ZERO)
			elif g.heat > 0.76:
				if not shots.has("glut"):
					shots.glut = true
					await _shot("schmieden_glut")
				minigame.release(Vector2.ZERO)
		elif g.phase == "strike":
			for n in g.notes:
				if n.hit == "" and absf(n.at - g.clock) < 0.02:
					minigame.press(Vector2.ZERO)
					minigame.advance(0.05)
					if not shots.has(g.round_index):
						shots[g.round_index] = true
						await _shot("schmieden_schlag%d" % g.round_index)
		minigame.advance(1.0 / 60.0)

func _hueten() -> void:
	for i in range(20000):
		var g = minigame.game
		if minigame.panel.visible: return
		var gate := Vector2(980, 470)
		var free: Array = g.herd.filter(func(a): return not a.home)
		free.sort_custom(func(a, b): return a.pos.distance_to(gate) > b.pos.distance_to(gate))
		var far: Vector2 = free[0].pos
		var out := (far - gate).normalized()
		var side := out.orthogonal() * (1.0 if (g.dog - far).dot(out.orthogonal()) > 0.0 else -1.0)
		g.goal = far + (out * 75.0 if (g.dog - far).dot(out) > 20.0 else side * 170.0 + out * 60.0)
		minigame.advance(1.0 / 60.0)
		if i == 240 or g.at_home() == 3 and free.size() == 4 and i % 20 == 0: await _shot("hueten_%s" % ("treiben" if i == 240 else "tor"))

func _dorffest() -> void:
	var g = minigame.game
	for t in g.things.slice(0, 4): g.place(t, g.solution[t])
	minigame.held = g.things[4]
	minigame.lifted = true
	minigame.pointer = Vector2(760, 420)
	await _shot("dorffest_legen")
	minigame.held = ""
	for t in g.things: g.place(t, g.solution[t])
	g.place(g.things[0], g.solution[g.things[1]])
	minigame._open()
	await _shot("dorffest_falsch")
	for t in g.things: g.place(t, g.solution[t])
	minigame._open()
	for i in range(60): minigame.advance(1.0 / 60.0)
	await _shot("dorffest_offen")
	for i in range(120): minigame.advance(1.0 / 60.0)

func _shot(shot_name: String) -> void:
	minigame.set_process(false)
	minigame.advance(0.02)
	for k in range(3): await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("res://build/qa/mini_%s.png" % shot_name)
