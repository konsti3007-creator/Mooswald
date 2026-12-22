extends SceneTree
## Integration with the real main scene: UI signals, mouse building,
## picking a house by its picture, real save files, backup recovery,
## residents walking on legal ground and the quit dialog.
const Game = preload("res://main.tscn")
var failures := 0

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func _initialize() -> void:
	call_deferred("run")

func click(game, button: int, world_pos: Vector2) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = true
	e.position = game.get_canvas_transform() * world_pos
	game._unhandled_input(e)

## Exact integers and identities; timers/positions compared rounded
## (JSON stores decimal fractions with finite precision).
func summary(v) -> String:
	var rows: Array = []
	for r in v.residents: rows.append([r.id, r.home, r.job, snappedf(r.x, 0.001), snappedf(r.y, 0.001), r.task.get("type", ""), r.task.get("step", -1), r.carry])
	var bs: Array = []
	for c in v.buildings: bs.append([c, v.buildings[c].type, v.buildings[c].id, v.buildings[c].tier, snappedf(v.buildings[c].progress, 0.001)])
	return JSON.stringify([v.resources, v.xp, v.quest, rows, bs, snappedf(v.elapsed, 0.01)])

## A child in its window, a house with a family, a farewell with open windows.
func check_family(game) -> void:
	var kept = game.village
	var v = game.Model.new()
	v.seed()
	v.insert(Vector2i(7, 13), "Haus")
	game.village = v
	game.Residents.sync_population(v)
	game.world.rebuild()
	var a: Dictionary = v.residents[0]
	game.Families.pair(v, a, v.residents[1])
	var w: Dictionary = game.Families.born(v, a)
	await process_frame
	game._open_child(w)
	check(game.talk_window.visible and game.talk_window.new_name.text == w.call, "The child talks")
	game.talk_window.new_name.text = " Emmi\n"
	game.talk_window.rename.get_child(1).pressed.emit()
	check(w.call == "Emmi", "The child gets a new name: " + w.call)
	game._select_resident(a.id, true)
	game._update_ui()
	check(game.family_row.get_child_count() >= 2, "The window shows the family")
	var mate := int(a.mate)
	game.Families.farewell(v, a)
	game._update_ui()
	await process_frame
	check(game.Families.person(v, a.id).is_empty() and game.world.selected_resident != a.id or not game.people_label.text.contains(game.Families.name_of(v, a) + "\n"), "The window lets go")
	game._show_person(mate)
	game._show_person(w.id)
	game.talk_window.hide()
	game.mode = "Abriss"
	var house: Vector2i = v.anchor_of(w.home)
	click(game, MOUSE_BUTTON_LEFT, game.cell_pos(house))
	check(v.buildings.has(house) and v.notice.contains("Familie"), "A warning before the family has to go")
	click(game, MOUSE_BUTTON_LEFT, game.cell_pos(house))
	check(not v.buildings.has(house), "The second click pulls the house down")
	v.tick(0.2)
	game._update_ui()
	await process_frame
	game.mode = "Info"
	game.village = kept
	game.world.rebuild()
	game._update_ui()

## Carts drive over the roads to the map edge and back, without a new
## search every frame, and leave travel time and save file alone.
func check_caravan(game) -> void:
	var old = game.village
	var v = game.Model.new()
	game.village = v
	v.insert(Vector2i(14, 20), "Kontor")
	v.insert(Vector2i(8, 19), "Haus")  # in the way of the straight line
	for x in range(4, 18): v.insert(Vector2i(x, 23), "Weg")
	for y in range(0, 23): v.insert(Vector2i(4, y), "Weg")
	v.insert(Vector2i(14, 22), "Weg")
	var car := {"to": "rebenau", "good": "brot", "amount": 5, "coins": 10, "t": 160.0, "total": 160.0, "back": {}}
	v.caravans.append(car)
	var saved := JSON.stringify(v.serialize())
	game.world.rebuild()
	var node = game.world.caravan_nodes[0]
	var out: Array = []
	var sides := {}
	var cells: Array = node.data.cells
	check(cells[-1] == Vector2i(4, 0) and cells.all(v.has_road), "Cart takes the road to the map edge")
	for i in range(161):
		car.t = 160.0 - i
		game.world.sync()
		if i == 10: check(is_same(node.data.cells, cells), "Cart way is searched once, not every frame")
		if not node.visible: continue
		var at := Vector2(node.position.x / 72.0 + node.position.y / 36.0, node.position.y / 36.0 - node.position.x / 72.0)
		var c := Vector2i(at.round())
		check(not v.inside(c) or v.has_road(c), "Cart stays on the road: %s" % at)
		if i < 80: out.append(at)
		elif i > 120: sides[signf(node.data.heading.x)] = true
	check(out.size() > 30 and out[-1].y < -1.0, "Cart leaves over the map edge")
	check(sides.size() == 2, "Cart turns with the road")
	car.t = 160.0
	check(JSON.stringify(v.serialize()) == saved, "Cart display leaves the save file alone")
	# Without roads: around buildings and water.
	for c in v.buildings.keys(): if v.has_road(c): v.remove(c, false)
	for y in range(12, 30): v.insert(Vector2i(10, y), "Wildbaum")
	game.world.rebuild()
	node = game.world.caravan_nodes[0]
	check(node.data.cells[-1].x == 0 and node.data.cells.all(v.walkable), "Without roads the cart drives around obstacles")
	for k in range(1, node.data.path.size() - 1):
		for s in range(21):
			var at: Vector2 = node.data.path[k - 1].lerp(node.data.path[k], s / 20.0)
			check(v.walkable(Vector2i(at.round())), "Straightened way stays on free ground: %s" % at)
	var turn: Vector2i = node.data.cells[node.data.cells.size() / 2]
	v.insert(turn, "Wildbaum")
	game.world.sync()
	check(not node.data.cells.has(turn), "A new obstacle leads to a new way")
	game.village = old
	game.world.rebuild()

## Woodlings on the very same spot are drawn side by side; the model stays.
func check_spread(game) -> void:
	var old = game.village
	var v = game.Model.new()
	game.village = v
	v.insert(Vector2i(10, 10), "Haus")
	v.buildings[Vector2i(10, 10)].tier = 2
	v.tick(0.01)
	for r in v.residents:
		r.x = 10.0
		r.y = 11.7
		r.anim = "putdown"
	game.world.rebuild()
	for i in range(60): game.world.update(0.016, 0.05)
	var views: Array = game.world.resident_nodes.values()
	check(views.size() == 4, "Four woodlings share the spot")
	for a in views:
		check(a.resident.x == 10.0 and a.resident.y == 11.7, "Spreading does not move the model")
		check(a.offset.length() < 0.6, "Spread stays next to the spot")
		for b in views: check(a == b or a.position.distance_to(b.position) > 12.0, "Woodlings at one spot do not overlap")
	game.village = old
	game.world.rebuild()
## The music starts with the sound switch; its loop has no click and no clipping.
func check_music(game) -> void:
	check(AudioServer.get_bus_index("Music") > 0 and game.volumes.has("Music"), "Music has its own bus and volume")
	check(game.music.stream == null, "No music is generated while the sound is off")
	game.sound_on = true
	game._apply_audio()
	for i in range(2000):
		if game.music.stream != null: break
		OS.delay_msec(10)
		await process_frame
	check(game.music.stream != null and game.music.playing, "Music plays once it is generated")
	if game.music.stream == null: return
	var data: PackedByteArray = game.music.stream.data
	var count: int = data.size() / 2
	check(game.music.stream.get_length() >= 55.0 and game.music.stream.loop_end == count, "Music loops over about a minute")
	var peak := 0
	var largest_step := 0
	for i in range(1, count):
		var value := data.decode_s16(i * 2)
		peak = maxi(peak, absi(value))
		largest_step = maxi(largest_step, absi(value - data.decode_s16(i * 2 - 2)))
	var seam := absi(data.decode_s16(0) - data.decode_s16(data.size() - 2))
	check(peak > 8000 and peak < 30000, "Music is audible and does not clip: %d" % peak)
	check(largest_step < 6000 and seam * 4 < largest_step, "Music has no clicks, seam %d, largest step %d" % [seam, largest_step])
	print("Music: %.1f s, peak %.2f, seam %.4f, largest step %.4f" % [game.music.stream.get_length(), peak / 32768.0, seam / 32768.0, largest_step / 32768.0])
	game.sound_on = false
	game._apply_audio()
	check(not game.music.playing and not game.ambient.playing, "The sound switch also stops the music")
	# Settings written before there was music still load.
	var old := ConfigFile.new()
	old.set_value("audio", "SFX", 0.3)
	old.save(game.SETTINGS)
	game._load_settings()
	check(is_equal_approx(game.volumes.SFX, 0.3) and is_equal_approx(game.volumes.Music, 0.5), "Old settings load, music keeps its default")
	game.volumes.Music = 0.25
	game._save_settings()
	game.volumes.Music = 0.9
	game._load_settings()
	check(is_equal_approx(game.volumes.Music, 0.25), "Music volume is saved")
	game.options.popup_centered()
	var shown: Array = []
	for slider in game.options.find_children("*", "HSlider", true, false): shown.append(snappedf(slider.value, 0.01))
	check(shown.slice(0, 4) == [0.8, 0.25, 0.6, 0.3], "Sliders show the loaded volumes: %s" % [shown])
	game.options.hide()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.SETTINGS))

func tap(screen_pos: Vector2) -> void:
	for pressed in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.position = root.get_final_transform() * screen_pos
		touch.pressed = pressed
		Input.parse_input_event(touch)
		Input.flush_buffered_events()
		await process_frame

## Mini-games open from their buildings, taps stay on the stage.
func check_mini_touch(game) -> void:
	var cell := Vector2i(30, 14)
	game.village.insert(cell, "Bergwerk")
	game.inspected = cell
	game._start_minigame()
	await process_frame
	await process_frame
	var mini = game.minigame
	var b: Button = mini.level_buttons.schwer
	await tap(b.get_global_transform() * (b.size / 2))
	check(mini.level == "schwer" and mini.game != null and not mini.panel.visible, "Finger chooses the difficulty")
	check(game.touches.is_empty(), "Taps in the mini-game do not reach the world")
	mini.close()
	await process_frame
	check(game.minigame == null, "Mini-game closes")
	game.village.remove(cell, false)
	# The fishing stage opens from its hut and Esc leaves it, not the village.
	game.village.insert(cell, "Angler")
	game.inspected = cell
	game._start_minigame()
	await process_frame
	check(game.minigame != null and game.minigame.panel.visible, "Fishing stage opens")
	for pressed in [true, false]:
		var key := InputEventKey.new()
		key.keycode = KEY_ESCAPE
		key.pressed = pressed
		Input.parse_input_event(key)
		Input.flush_buffered_events()
		await process_frame
	check(game.minigame == null and not game.quit_dialog.visible, "Esc leaves the fishing stage")
	game.village.remove(cell, false)
	game.inspected = Vector2i(-1, -1)

func run() -> void:
	for path in ["user://village_v1.json", "user://village_v1.json.bak", "user://village_v1.json.tmp", "user://settings.cfg"]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var game = Game.instantiate()
	root.add_child(game)
	await process_frame
	check(game.mode == "Info" and not game.drawer_open, "Starts without a building tool in hand")
	game.tips.hide()
	game.village = game.Model.new()
	game.village.seed()
	game.world.rebuild()
	game._update_ui()
	for y in range(game.Model.SIZE.y):
		for x in range(game.Model.SIZE.x):
			var c := Vector2i(x, y)
			check(game.world_cell(game.cell_pos(c)) == c, "Isometric coordinate round trip")
	game.category = "Wohnen"
	game._catalog()
	game.catalog.get_child(0).pressed.emit()
	check(game.selected == "Haus", "Catalog selection signal")
	click(game, MOUSE_BUTTON_LEFT, game.cell_pos(Vector2i(3, 10)))
	check(game.village.buildings.has(Vector2i(3, 10)), "Mouse event builds the selected house")
	game.category = "Bewohner"
	game._catalog()
	check(game.catalog.get_child_count() == game.Model.SPECIAL_HOUSES.size(), "Special houses listed in their own category")
	# Picking: clicking high up on the roof (a different ground cell) still
	# selects the house.
	game.world.update(0.016, 0.0)
	await process_frame
	game.mode = "Info"
	var roof: Vector2 = game.world.sort_point(Vector2i(10, 9), "Haus") + Vector2(0, -70)
	check(game.world_cell(roof) != Vector2i(10, 9) and game.village.anchor(game.world_cell(roof)) != Vector2i(10, 9), "Roof point lies over another ground cell")
	click(game, MOUSE_BUTTON_LEFT, roof)
	check(game.inspected == Vector2i(10, 9) and game.right_tabs.current_tab == 1, "Clicking the roof selects the house")
	click(game, MOUSE_BUTTON_RIGHT, game.cell_pos(Vector2i(3, 10)))
	check(game.inspected == Vector2i(3, 10), "Right click selects and opens building info")
	game._paint_roads(Vector2i(8, 0), Vector2i(12, 3))
	for x in range(8, 13): check(game.village.has_road(Vector2i(x, 0)), "Drag drawing fills horizontal gaps")
	for y in range(4): check(game.village.has_road(Vector2i(12, y)), "Drag drawing fills vertical gaps")
	check(game.ambient.stream.data.size() > 0, "Generated ambient sound contains samples")
	check(game.sfx.streams.has("chop") and game.sfx.streams.has("pick"), "Action sounds synthesised")
	await check_music(game)
	await check_mini_touch(game)
	check(game.quit_dialog != null and game.quit_dialog.ok_button_text.begins_with("Speichern"), "Quit dialog saves before closing")
	# Touch: one finger pans, two fingers zoom.
	game.mode = "Info"
	var cam_before: Vector2 = game.camera.position
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.pressed = true
	touch.position = Vector2(400, 400)
	game._unhandled_input(touch)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = Vector2(440, 400)
	drag.relative = Vector2(40, 0)
	game._unhandled_input(drag)
	check(is_equal_approx(game.camera.position.x, cam_before.x - 40.0 / game.camera.zoom.x), "One finger drags the camera")
	var second := InputEventScreenTouch.new()
	second.index = 1
	second.pressed = true
	second.position = Vector2(540, 400)
	game._unhandled_input(second)
	var zoom_before: float = game.camera.zoom.x
	var pinch := InputEventScreenDrag.new()
	pinch.index = 1
	pinch.position = Vector2(640, 400)
	pinch.relative = Vector2(100, 0)
	game._unhandled_input(pinch)
	check(is_equal_approx(game.camera.zoom.x, zoom_before * 2.0) or is_equal_approx(game.camera.zoom.x, 2.2), "Two fingers zoom")
	for finger in [touch, second]:
		finger.pressed = false
		game._unhandled_input(finger)
	check(game.touches.is_empty(), "Lifted fingers are forgotten")
	game.camera.zoom = Vector2.ONE * zoom_before
	game.camera.position = cam_before
	# Guidance: "show me how" selects the building of the current quest.
	game.selected = "Weg"
	game._guide()
	var wanted: String = game.Model.QUESTS[game.village.quest].kind
	check(game.selected == wanted and game.category == game.Model.DEFS[wanted].category and game.mode == "Bauen", "Guide selects the quest building")
	# The box under the top bar: first steps, then the story, and a tip by itself after a while.
	game.village.tutorial = 0
	game.guide_view = []
	game._guide_tick(0.1)
	game._update_ui()
	check(game.layout_panels.guide.visible and game.guide_chapter.text.begins_with("Einführung") and game.guide_text.text.contains("Uhla"), "A new village begins with the first steps")
	game.camera.position.x += 200.0
	game._guide_tick(0.1)
	game._inspect(Vector2i(10, 9))
	game._guide_tick(0.1)
	game.drawer_open = true
	game._guide_tick(0.1)
	game.drawer_open = false
	game._guide_tick(0.1)
	game._update_ui()
	check(game.village.tutorial == 3 and game.guide_chapter.text.begins_with("Kapitel 1") and game.guide_text.text.begins_with("Uhla erzählt") and game.village.story_seen == game.village.quest, "After them the story begins: %s" % game.guide_chapter.text)
	game._guide_tick(game.TIP_AFTER - 1.0)
	check(not game.guide_text.text.begins_with("Uhlas Tipp"), "No tip before the time is up")
	game._guide_tick(1.5)
	var first_tip: String = game.guide_text.text
	check(first_tip.begins_with("Uhlas Tipp") and game.guide_text.visible, "Without progress a tip comes by itself: %s" % first_tip)
	game._guide_tick(game.TIP_AFTER * 2.0 + 1.0)
	check(game.guide_text.text.begins_with("Uhlas Tipp") and game.guide_text.text != first_tip, "Later another one")
	game.folded["leitfaden"] = true
	game._update_ui()
	check(not game.guide_text.visible and game.guide_task.visible, "Folded, the task stays in view")
	game._guide_tick(game.TIP_SLOWEST + 1.0)
	check(game.guide_text.visible, "A tip opens the box again")
	game.camera.position.x -= 200.0
	game.village.hungry = true
	check(game.advice().contains("Nahrung"), "Advice names the most urgent problem")
	game.village.hungry = false
	# Village book: every page fills without errors and its buttons act.
	game.book.popup_centered(Vector2i(760, 620))
	game._update_ui()
	check(game.research_buttons.size() == game.Content.RESEARCH.size() and game.research_buttons["saegen"].disabled, "Research page lists every research, locked without a school")
	check(game.book_labels.chronicle.text.contains("Dorfruf"), "Chronicle page filled")
	check(game.trade_send.disabled, "No caravan without a trade office")
	game.village.insert(Vector2i(30, 14), "Kontor")
	game.village.resources.brot = 30
	game.trade_good.select(game.Model.PRICES.keys().find("brot"))
	game._update_ui()
	check(not game.trade_send.disabled, "Caravan can be sent with office and goods")
	game.trade_send.pressed.emit()
	check(game.village.caravans.size() == 1 and game.village.resources.brot == 20, "Send button dispatches the caravan")
	game.village.caravans.clear()
	game.village.remove(Vector2i(30, 14), false)
	check_caravan(game)
	check_spread(game)
	game.book.hide()
	# Residents walk and work for 60 game seconds on legal ground.
	var saw_work := false
	for i in range(600):
		game.village.tick(0.1)
		game.world.update(0.016, 0.1)
		for r in game.village.residents:
			if not r.trapped and not game.village.walkable(Vector2i(roundi(r.x), roundi(r.y))): check(false, "Resident stays on legal ground: %s at %.2f,%.2f %s step %s" % [r.anim, r.x, r.y, r.task.get("type",""), str(r.task.get("step",""))])
			if r.anim in ["chop", "reap", "sow", "water"]: saw_work = true
	check(saw_work, "Residents perform real work actions")
	check(game.world.resident_nodes.size() == game.village.residents.size(), "Every resident has a view")
	# Visiting a neighbour: talking, saving the own village and coming home.
	var own = game.village
	game.visit("rebenau")
	await process_frame
	check(game.village != own and game.own_village() == own, "The neighbour village is shown")
	var host = game.world.resident_nodes.values()[0]
	game.camera.position = host.position + Vector2(0, -30)
	game.camera.force_update_scroll()
	await process_frame
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = game.get_canvas_transform() * (host.position + Vector2(0, -30))
	game._unhandled_input(click)
	check(not own.met.is_empty() and game.village.notice.contains("„"), "A neighbour answers")
	var day: float = own.elapsed
	for i in range(5): await process_frame
	check(own.elapsed >= day, "The own village goes on")
	game._save()
	var kept: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(game.SAVE))
	check(kept.buildings.size() == own.serialize().buildings.size() and int(kept.xp) == own.xp, "Saving on a visit keeps the own village")
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	game._unhandled_input(esc)
	check(game.village == own and game.home == null and not game.layout_panels.visit.visible, "Esc leads home")
	await check_family(game)
	game._update_ui()
	game.groups.auftrag[0].pressed.emit()
	check(not game.groups.auftrag[1].visible and game.groups.auftrag[0].visible, "A group closes")
	game.folded = {}
	game._load_settings()
	game._update_ui()
	check(game.folded.has("auftrag"), "Closed groups are remembered")
	game.groups.auftrag[0].pressed.emit()
	check(game.groups.auftrag[1].visible, "A group opens")
	# Real files: save, load, backup recovery.
	game.dark = true
	game._save()
	check(FileAccess.file_exists(game.SAVE), "Save file created")
	var snapshot: String = summary(game.village)
	game.village.resources.holz = 999
	game.dark = false
	check(game._load(true), "Load file")
	check(game.dark, "Display settings restored")
	check(summary(game.village) == snapshot, "Actual file round trip including residents")
	game.village.tick(2)
	game._save()
	check(FileAccess.file_exists(game.SAVE + ".bak"), "Backup created")
	var corrupt := FileAccess.open(game.SAVE, FileAccess.WRITE)
	corrupt.store_string("{broken")
	corrupt.close()
	check(game._load(true), "Corrupt primary falls back to backup")
	check(summary(game.village) == snapshot, "Backup state intact")
	for path in [game.SAVE, game.SAVE + ".bak", game.SAVE + ".tmp"]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("MOOSWINKEL RUNTIME: picking, building, residents, save/load, backup: %d failures" % failures)
	game.queue_free()
	await process_frame
	quit(0 if failures == 0 else 1)
