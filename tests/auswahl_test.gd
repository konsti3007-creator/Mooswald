extends SceneTree
## Selecting on the map: the marked object is the one a click hits, and in a
## dense forest every hidden tree is reached by clicking on the same spot.
var checks := 0
var failures := 0

func verify(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func _initialize() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	var game = preload("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	game.tips.hide()
	game.set_process(false)
	var Model = game.Model
	var v = Model.new()
	game.village = v
	for x in range(4, 12):
		for y in range(4, 12): v.insert(Vector2i(x, y), "Wildbaum")
	v.insert(Vector2i(14, 6), "Haus")
	v.insert(Vector2i(13, 10), "Feld")
	v.insert(Vector2i(14, 10), "Baum")
	v.residents.clear()
	game.mode = "Info"
	game.world.rebuild()
	for k in range(4):
		game.world.update(0.016, 0.0)
		await process_frame
	var most := 0
	for c in v.buildings.keys():
		var b: Dictionary = v.buildings[c]
		var node = game.world.building_nodes.get(b.id)
		if node == null: continue
		verify(node.rect.size.x > 0, "Object was drawn: %s" % b.type)
		# Look for a place where the picture of this object lies under the mouse.
		var reached: bool = b.type == "Feld"
		for part in [Vector2(0.5, 0.35), Vector2(0.5, 0.6), Vector2(0.35, 0.45), Vector2(0.65, 0.45), Vector2(0.5, 0.85)]:
			var at: Vector2 = node.rect.position + node.rect.size * part
			var all: Array = game.world.buildings_at(at)
			if not c in all: continue
			most = maxi(most, all.size())
			game.inspected = Vector2i(-1, -1)
			game.last_pick = Vector2(INF, INF)
			var seen: Array = []
			for click in range(all.size()):
				var marked: Vector2i = game.target_at(at)
				game.hover_cell = marked
				game.last_pick = at
				game._click_info(marked)
				verify(game.inspected == v.anchor(marked), "The click selects what was marked")
				seen.append(game.inspected)
			verify(c in seen, "%s at %s is reached within %d clicks" % [b.type, c, all.size()])
			reached = true
		verify(reached, "Some part of the picture can be clicked: %s %s" % [b.type, c])
	verify(most >= 3, "The forest is dense: %d pictures on one spot" % most)
	# Demolishing takes the selected tree although others stand in front.
	var hidden := Vector2i(6, 6)
	var tree = game.world.building_nodes[v.buildings[hidden].id]
	var spot: Vector2 = tree.rect.position + tree.rect.size * Vector2(0.5, 0.45)
	game.inspected = hidden
	for other in ["Abriss", "Bewegen"]:
		game.mode = other
		verify(game.target_at(spot) == hidden, "%s takes the selected tree" % other)
	game.mode = "Info"
	# The second click on an empty bed still sows it.
	var bed: Dictionary = v.buildings[Vector2i(13, 10)]
	bed.sown = false
	bed.progress = 0.0
	var middle: Vector2 = game.cell_pos(Vector2i(13, 10))
	game.inspected = Vector2i(13, 10)
	game.last_pick = middle
	verify(game.target_at(middle) == Vector2i(13, 10), "An empty bed keeps its second click")
	# With a real mouse movement the map is marked, behind a panel nothing is.
	game.camera.position = game.cell_pos(Vector2i(8, 8))
	await process_frame
	for place in [[root.get_visible_rect().size / 2, true], [game.right_tabs.get_global_rect().get_center(), false]]:
		var move := InputEventMouseMotion.new()
		move.position = root.get_final_transform() * (place[0] as Vector2)
		move.global_position = move.position
		Input.parse_input_event(move)
		Input.flush_buffered_events()
		await process_frame
		game._update_hover()
		verify((game.hover_cell.x >= 0) == place[1], "Mark follows the mouse, not through panels: %s" % [place])
	# Two woodlings meeting on the same line step aside, two walking together keep apart.
	for same in [false, true]:
		v.residents.clear()
		for i in range(2):
			var left: bool = same or i == 0
			v.residents.append({"id": 900 + i, "x": 14.0 if left else 22.0, "y": 14.0, "facing": 0.0, "anim": "walk", "at": 0.0, "walk": 0.0, "task": {}, "carry": {}, "item": "", "energy": 1.0, "job": -1, "home": -1, "variant": 0, "path": [Vector2(22, 14) if left else Vector2(14, 14)], "trapped": false})
		var closest := INF
		for k in range(60):
			for i in range(2): v.residents[i].x += 0.08 if same or i == 0 else -0.08
			game.world.update(0.05, 0.05)
			var views: Array = game.world.resident_nodes.values()
			if k > 15: closest = minf(closest, views[0].position.distance_to(views[1].position))
		verify(closest > 19.0, "Woodlings pass each other without overlapping: %.1f" % closest)
		print("Begegnung, Abstand mindestens %.1f Bildpunkte" % closest)
	v.residents.clear()
	# On the raised hills a click still finds the cell that is drawn there.
	v.expansion = 4
	game.world.sync()
	var highest := 0.0
	for x in range(38, 52):
		for y in range(8, 32):
			var c := Vector2i(x, y)
			highest = maxf(highest, game.Terrain.lift(Vector2(c)))
			verify(game.world_cell(game.cell_pos(c)) == c, "Cell on the hill is found: %s" % c)
			verify(game.cell_pos(c + Vector2i.ONE).y > game.cell_pos(c).y, "The slope does not fold over: %s" % c)
	verify(highest > 20.0, "The hills rise visibly")
	v.expansion = 0
	game.world.sync()
	verify(game.Terrain.lift(Vector2(45, 20)) == 0.0, "Without the hill country the land stays flat")
	print("MOOSWINKEL AUSWAHL: %d checks, %d failures (bis zu %d Bilder übereinander)" % [checks, failures, most])
	quit(0 if failures == 0 else 1)
