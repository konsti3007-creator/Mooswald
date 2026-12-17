extends SceneTree
## Who does what: icon and text for every activity, workplaces given by
## hand, the lists, following, and 180 woodlings at once.
const Model = preload("res://scripts/village.gd")
const Residents = preload("res://scripts/sim/residents.gd")
var checks := 0
var failures := 0

func verify(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func _initialize() -> void:
	by_hand()
	endless_changes()
	tired()
	every_activity()
	await in_the_game()
	print("MOOSWINKEL LEUTE: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

func village():
	var v = Model.new()
	v.xp = Model.xp_for_level(30)
	for k in Model.INITIAL: v.resources[k] = 200
	v.resources.nahrung = 100000
	return v

func crew(v, id: int) -> Array:
	return v.residents.filter(func(r): return r.job == id)

func by_hand() -> void:
	var v = village()
	for x in range(3): v.insert(Vector2i(2 + x * 3, 2), "Haus")
	v.insert(Vector2i(2, 8), "Saegewerk")
	v.insert(Vector2i(8, 8), "Muehle")
	v.tick(0.1)
	var saw: int = v.buildings[Vector2i(2, 8)].id
	var mill: int = v.buildings[Vector2i(8, 8)].id
	verify(v.residents.size() == 6 and crew(v, saw).size() == 1 and crew(v, mill).size() == 1, "The village fills both places itself")
	var helper: Dictionary = v.residents.filter(func(r): return r.job < 0)[0]
	var before: Dictionary = crew(v, saw)[0]
	for i in range(80): v.tick(0.1)
	verify(Residents.assign(v, helper, saw) == "" and helper.job == saw, "Given by hand")
	verify(crew(v, saw) == [helper] and before.job != saw, "The other one makes room")
	verify(Residents.assign(v, before, saw) != "" and before.job != saw, "No second one on a single place")
	verify(Residents.assign(v, helper, v.buildings[Vector2i(2, 2)].id) != "", "A house is no workplace")
	var copy = Model.new()
	verify(copy.restore(JSON.parse_string(JSON.stringify(v.serialize()))), "Saved and loaded")
	copy.tick(0.1)
	verify(crew(copy, saw).size() == 1 and crew(copy, saw)[0].id == helper.id and crew(copy, saw)[0].pin == saw, "The place survives saving")
	v.toggle_production(Vector2i(2, 8))
	v.tick(0.1)
	verify(crew(v, saw).is_empty() and helper.pin == saw, "Paused: free, the place is kept")
	v.toggle_production(Vector2i(2, 8))
	v.tick(0.1)
	verify(crew(v, saw) == [helper], "Back after the pause")
	Residents.assign(v, helper, mill)
	v.tick(0.1)
	verify(crew(v, mill) == [helper] and crew(v, saw).size() == 1, "Moved on, the old place is filled again")
	Residents.assign(v, helper, -1)
	verify(helper.pin == -1, "Back to automatic")
	Residents.assign(v, helper, mill)
	v.remove(Vector2i(8, 8))
	v.tick(0.1)
	verify(helper.pin == -1 and helper.job < 0 and v.residents.size() == 6, "Workplace gone, woodling free")

## Hundreds of changes in the middle of work: nobody stands on two places,
## no place is overfull, no goods get lost.
func endless_changes() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var v = village()
	for x in range(4): v.insert(Vector2i(2 + x * 3, 2), "Haus")
	var at := {Vector2i(2, 6): "Saegewerk", Vector2i(6, 6): "Muehle", Vector2i(10, 6): "Baeckerei", Vector2i(2, 10): "Forsthaus", Vector2i(14, 6): "Steinbruch"}
	for c in at: v.insert(c, at[c])
	for i in range(12): v.insert(Vector2i(1 + i, 14), "Wildbaum")
	for c in at: v.buildings[c].tier = 2
	v.resources.bretter = 0
	v.tick(0.1)
	var ids: Array = at.keys().map(func(c): return v.buildings[c].id)
	var ok := true
	for i in range(600):
		var r: Dictionary = v.residents[rng.randi() % v.residents.size()]
		Residents.assign(v, r, ids[rng.randi() % ids.size()] if rng.randf() < 0.8 else -1)
		for k in range(rng.randi() % 12): v.tick(0.25)
		for id in ids: if crew(v, id).size() > 2: ok = false
		for other in v.residents: if other.get("pin", -1) >= 0 and other.pin != other.job: ok = false
		for key in v.reserved:
			if not v.residents.any(func(o): return o.id == v.reserved[key] and not o.task.is_empty()): ok = false
	verify(ok, "Places, wishes and reservations stay right")
	verify(v.resources.bretter > 0, "The work goes on (%d)" % v.resources.bretter)

## A beekeeper needs no ingredients and still goes home when tired.
func tired() -> void:
	var v = village()
	v.insert(Vector2i(2, 2), "Haus")
	v.insert(Vector2i(6, 2), "Imkerei")
	v.tick(0.1)
	var keeper: Dictionary = v.residents.filter(func(r): return r.job >= 0)[0]
	var rested := false
	for i in range(3000):
		v.tick(0.1)
		if keeper.task.get("type", "") == "rest": rested = true
	verify(rested and keeper.energy > 0.0, "Beekeepers rest")

## Every task and every step has an icon that exists and a text of its own.
func every_activity() -> void:
	var source := FileAccess.get_file_as_string("res://scripts/ui/icons.gd")
	var v = village()
	v.insert(Vector2i(2, 2), "Haus")
	v.insert(Vector2i(6, 6), "Baeckerei")
	v.tick(0.1)
	var r: Dictionary = v.residents[0]
	for type in Residents.STEPS:
		for i in range(Residents.STEPS[type].size()):
			r.task = {"type": type, "step": i, "target": v.buildings[Vector2i(6, 6)].id, "kind": "mehl"}
			r.carry = {"holz": 8} if Residents.STEPS[type][i] in ["go_drop", "putdown"] else {}
			var what: Array = Residents.doing(v, r)
			verify('"%s"' % what[0] in source and str(what[1]).length() > 4 and not "%" in what[1], "%s/%d: %s" % [type, i, what])
	r.task = {"type": "fetch", "step": 0, "kind": "mehl"}
	verify(Residents.doing(v, r) == ["mehl", "Holt Mehl"], "Fetches flour")
	r.task = {"type": "stone", "step": 2, "good": "erz", "target": 0}
	verify(Residents.doing(v, r) == ["hacke", "Gräbt nach %s" % Model.NAMES.erz], "Digs for ore")
	r.task = {}
	r.blocked = 2
	verify(Residents.doing(v, r)[0] == "frage", "Finds no way")

func in_the_game() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var v = village()
	v.expansion = 4
	var homes := 0
	for y in range(1, 40, 3):
		for x in range(1, 52, 3):
			if homes < 30 and v.can_place(Vector2i(x, y), "Haus"):
				v.insert(Vector2i(x, y), "Haus")
				v.buildings[Vector2i(x, y)].tier = 3
				homes += 1
			elif homes >= 30 and v.count("Muehle") < 20 and v.can_place(Vector2i(x, y), "Muehle"): v.insert(Vector2i(x, y), "Muehle")
	game.village = v
	v.speed = 1
	v.tick(0.1)
	game.world.rebuild()
	for i in range(5): await process_frame
	verify(v.residents.size() == 180, "%d woodlings" % v.residents.size())
	var list = game.people_lists[0]
	game.right_tabs.current_tab = 2
	for i in range(2): await process_frame
	game._update_ui()
	verify(list.rows.size() == 180, "Everybody is in the list")
	var idle_seen := true
	var ok := true
	for r in list.rows:
		var idle: bool = Residents.doing(v, r)[0] in ["frei", "frage"]
		if idle and not idle_seen: ok = false
		idle_seen = idle
	verify(ok, "Idle ones first")
	list.order = "name"
	list.fill(v.residents)
	verify(game.resident_name(list.rows[0]) <= game.resident_name(list.rows[1]), "Sorted by name")
	# The row under the mouse stays where it is.
	list.order = "kraft"
	list.hovered = 3
	var ids: Array = list.rows.map(func(r): return r.id)
	v.residents[100].energy = 0.01
	list.fill(v.residents)
	verify(list.rows.map(func(r): return r.id) == ids, "No row slips away under the mouse")
	list.hovered = -1
	list.fill(v.residents)
	verify(list.rows[0].id == v.residents[100].id, "Tired ones first")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = Vector2(30, 20)
	list._gui_input(click)
	var rid: int = v.residents[100].id
	verify(game.inspected_resident == rid and game.world.selected_resident == rid, "A click selects")
	verify(game.camera.position.distance_to(game.world.resident_nodes[rid].position) < 60.0, "and jumps there")
	game.follow_button.button_pressed = true
	verify(game.following, "Follow")
	var r: Dictionary = v.residents[100]
	r.x += 6.0
	r.task = {}
	r.think = 100.0
	for i in range(90): await process_frame
	verify(game.camera.position.distance_to(game.world.resident_nodes[rid].position) < 120.0, "The camera follows")
	var drag := InputEventMouseMotion.new()
	drag.relative = Vector2(20, 0)
	game.dragging = true
	game._unhandled_input(drag)
	verify(not game.following, "Moving the map lets go")
	# Workplace through the list of the tab
	game._update_ui()
	verify(game.job_choice.item_count == 21, "All workplaces to choose from (%d)" % game.job_choice.item_count)
	game._choose_job(5)
	verify(r.job == game.job_choice.get_item_metadata(5) and r.pin == r.job, "Chosen workplace")
	game._update_ui()
	verify(game.job_choice.selected == 5 and "von dir gewählt" in game.people_label.text, "and it shows")
	var mill: Vector2i = v.anchor_of(r.job)
	v.buildings[mill].tier = 3
	v.revision += 1
	v.tick(0.1)
	game._inspect(mill)
	game._update_ui()
	verify(game.crew_list.visible and game.crew_list.rows.size() == 3 and game.crew_list.rows.has(r), "Building: who works here")
	v.toggle_production(mill)
	v.tick(0.1)
	game._update_ui()
	verify(game.crew_list.rows.is_empty(), "Paused: no free places")
	# Cost of the lists and of the icons over the heads
	game.right_tabs.current_tab = 2
	var start := Time.get_ticks_usec()
	for i in range(20): game._update_people_panel()
	var cost := (Time.get_ticks_usec() - start) / 20000.0
	print("Liste mit 180: %.1f ms je Aktualisierung (alle 300 ms)" % cost)
	verify(cost < 12.0, "The list is cheap (%.1f ms)" % cost)
	start = Time.get_ticks_usec()
	for i in range(20): for res in v.residents: Residents.doing(v, res)
	var per := (Time.get_ticks_usec() - start) / 20000.0
	print("Tätigkeit von 180: %.2f ms je Bild" % per)
	verify(per < 1.5, "Icons are cheap (%.2f ms)" % per)
	game.show_doing = false
	game._save_settings()
	game.show_doing = true
	game._load_settings()
	verify(not game.show_doing, "The icons can be switched off for good")
	game.show_doing = true
	game._save_settings()
	game.queue_free()
