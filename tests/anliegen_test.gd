extends SceneTree
## Requests of the woodlings: every kind played to the end, a thousand
## random villages without one that cannot be fulfilled, friendship and its
## effect, saving in the middle, damaged and old saves, the windows.
const Model = preload("res://scripts/village.gd")
const Favors = preload("res://scripts/sim/favors.gd")
const Progress = preload("res://scripts/sim/progress.gd")
const Content = preload("res://scripts/data/content.gd")
var checks := 0
var failures := 0

func verify(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func _initialize() -> void:
	words()
	every_kind()
	another_time()
	friendship()
	random_villages()
	saving()
	await in_the_game()
	print("MOOSWINKEL ANLIEGEN: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

func village(level := 12):
	var v = Model.new()
	v.xp = Model.xp_for_level(level)
	v.elapsed = Model.SEASON_LENGTH + 1.0
	for k in Model.INITIAL: v.resources[k] = 60
	v.resources.nahrung = 5000
	v.resources.muenzen = 1000
	v.insert(Vector2i(10, 6), "Haus")
	v.tick(0.1)
	return v

func request(v, kind: String, key: String, goal := 1) -> Dictionary:
	var f := {"rid": v.residents[0].id, "kind": kind, "key": key, "goal": goal, "done": 0, "since": 0, "taken": false, "coins": 50, "xp": 30}
	v.favors = [f]
	return f

func words() -> void:
	for kind in [["bringen", Content.FAVOR_GOODS], ["suchen", Content.FAVOR_LOST], ["verschoenern", Content.FAVOR_DECO], ["ernten", Content.CROPS], ["minispiel", Content.FAVOR_GAMES]]:
		for key in kind[1]:
			var f := {"kind": kind[0], "key": key, "goal": 4}
			verify(Favors.text(f).length() > 20 and not "%" in Favors.text(f) and not "%" in Favors.task(f), "%s %s: %s" % [kind[0], key, Favors.text(f)])
	for key in Content.FAVOR_GOODS: verify(Model.INITIAL.has(key) and Model.PRICES.has(key), "Good %s exists and has a price" % key)
	for key in Content.FAVOR_DECO: verify(key in Model.DECORATIONS and not Model.DEFS[key].has("gift"), "Decoration %s can be bought" % key)

func every_kind() -> void:
	# Goods
	var v = village()
	var rid: int = v.residents[0].id
	var f := request(v, "bringen", "pflaumen", 6)
	var xp: int = v.xp
	var coins: int = v.resources.muenzen
	Favors.take(v, f)
	v.resources.pflaumen = 5
	verify(not Favors.give(v, f) and v.resources.pflaumen == 5 and Favors.progress(v, f) == [5, 6], "Five plums are not six")
	v.resources.pflaumen = 8
	verify(Favors.give(v, f), "Six plums")
	verify(v.resources.pflaumen == 2 and v.resources.muenzen == coins + 50 and v.xp == xp + 30 and v.favors.is_empty() and Favors.hearts(v, rid) == 1, "Goods gone, reward and a heart")
	verify(not Favors.give(v, f) and v.resources.muenzen == coins + 50, "Only once")
	# Searching
	f = request(v, "suchen", "Laterne")
	f.cell = [14, 8]
	Favors.found(v, f)
	verify(v.favors.size() == 1, "Nothing to find before accepting")
	Favors.take(v, f)
	v.insert(Vector2i(14, 8), "Baum")
	v.tick(1.1)
	verify(f.cell != [14, 8] and not v.occupied.has(Vector2i(f.cell[0], f.cell[1])), "Built over: it lies elsewhere")
	Favors.found(v, f)
	verify(v.favors.is_empty() and Favors.hearts(v, rid) == 2, "Found")
	# Decoration
	v.insert(Vector2i(12, 8), "Bank")
	f = request(v, "verschoenern", "Bank")
	Favors.take(v, f)
	v.tick(1.1)
	verify(v.favors.size() == 1, "An old bench does not count")
	verify(v.place(Vector2i(18, 6), "Bank"), "Bench far away")
	v.tick(1.1)
	verify(v.favors.size() == 1, "Too far away")
	verify(v.place(Vector2i(9, 8), "Bank"), "Bench at the house")
	v.tick(1.1)
	verify(v.favors.is_empty() and Favors.hearts(v, rid) == 3, "Beautiful")
	# Harvest
	f = request(v, "ernten", "karotten")
	Favors.take(v, f)
	v.insert(Vector2i(16, 10), "Feld", 1.0)
	v.harvest(Vector2i(16, 10))
	verify(v.favors.size() == 1, "Grain is not a carrot")
	v.buildings[Vector2i(16, 10)].next_crop = "karotten"
	v.harvest(Vector2i(16, 10))
	v.buildings[Vector2i(16, 10)].progress = 1.0
	v.harvest(Vector2i(16, 10))
	verify(v.favors.is_empty() and Favors.hearts(v, rid) == 4, "Carrots")
	# Mini-games
	f = request(v, "minispiel", "backen")
	Progress.game_end(v, "backen", "Baeckerei", 3, 100)
	verify(f.done == 0, "Not accepted yet")
	Favors.take(v, f)
	Progress.game_end(v, "backen", "Baeckerei", 1, 10)
	Progress.game_end(v, "schuerfen", "Bergwerk", 3, 10)
	verify(v.favors.size() == 1, "One star or another game is not enough")
	Progress.game_end(v, "backen", "Baeckerei", 2, 50)
	verify(v.favors.is_empty() and Favors.hearts(v, rid) == 5, "Two stars")
	f = request(v, "minispiel", "angeln", 3)
	Favors.take(v, f)
	for i in range(3): Progress.fishing_catch(v, {"kind": "barsch", "cm": 30, "part": 0.4}, "leicht", 1)
	verify(v.favors.is_empty(), "Three fish")
	f = request(v, "minispiel", "hecht")
	Favors.take(v, f)
	Progress.fishing_catch(v, {"kind": "barsch", "cm": 30, "part": 0.4}, "leicht", 1)
	verify(v.favors.size() == 1, "A perch is no pike")
	Progress.fishing_catch(v, {"kind": "hecht", "cm": 80, "part": 0.4}, "leicht", 1)
	verify(v.favors.is_empty(), "A pike")

func another_time() -> void:
	var v = village()
	v.insert(Vector2i(20, 6), "Haus")
	v.tick(0.1)
	var seen := {}
	for i in range(4000):
		v.tick(0.5)
		if v.favors.size() > Favors.MOST: verify(false, "More than three")
		for f in v.favors: seen[f.kind] = true
	verify(v.favors.size() == 3, "Three at the same time (%d)" % v.favors.size())
	var who := {}
	for f in v.favors: who[f.rid] = true
	verify(who.size() == 3, "Three different ones")
	var f: Dictionary = v.favors[0]
	var coins: int = v.resources.muenzen
	Favors.drop(v, f)
	verify(v.favors.size() == 2 and v.resources.muenzen == coins and Favors.hearts(v, f.rid) == 0, "Another time costs nothing")
	for i in range(200): v.tick(0.5)
	verify(v.favors.size() == 3 and Favors.of(v, f.rid).is_empty(), "Somebody else asks next")
	# House gone: the request and the friendship leave with it.
	var rid: int = v.favors[0].rid
	for r in v.residents: if r.id == rid: v.remove(v.anchor_of(r.home))
	v.tick(1.1)
	verify(Favors.of(v, rid).is_empty(), "Nobody asks from a house that is gone")
	var young = village(1)
	for i in range(400): young.tick(0.5)
	verify(young.favors.is_empty(), "Level 1: peace and quiet")

func friendship() -> void:
	var times: Array = []
	for n in [0, 3]:
		var v = village()
		v.insert(Vector2i(16, 6), "Saegewerk")
		v.tick(0.1)
		for r in v.residents: if n > 0: v.hearts[r.id] = n
		var mill: Dictionary = v.buildings[Vector2i(16, 6)]
		mill.supply = 50
		for r in v.residents: if r.job != mill.id: v.hearts.erase(r.id)
		v.resources.holz = 0
		v.resources.bretter = 0
		v.resources.werkzeug = 0
		var done := 0
		for i in range(2400):
			v.tick(0.1)
			if v.resources.bretter > 0:
				done += 1
				v.resources.bretter = 0
		times.append(done)
	verify(times[1] > times[0] and times[1] <= ceili(times[0] * 1.15), "Friends work faster (%d against %d)" % [times[1], times[0]])
	var v = village()
	var rid: int = v.residents[0].id
	verify(not v.place(Vector2i(4, 4), "Herzbaum") and v.placement_issue(Vector2i(4, 4), "Herzbaum") != "", "Not for sale")
	for i in range(7):
		var f := request(v, "ernten", "korn")
		Favors.take(v, f)
		Favors.note(v, "ernten", "korn")
	verify(Favors.hearts(v, rid) == 5 and v.gifts == 1, "Five hearts, one present")
	verify(v.place(Vector2i(4, 4), "Herzbaum") and v.gifts == 0, "Planted")
	verify(not v.place(Vector2i(5, 4), "Herzbaum"), "Only one")
	v.remove(Vector2i(4, 4))
	verify(v.gifts == 1, "Dug out again")

## Goods that can be had, worked out a second way: building by building
## until nothing new turns up, only with what really stands there.
func possible(v, good: String, seen := {}) -> bool:
	if good == "pilze": return v.season() in [0, 2] and v.count("Wildbaum") > 0
	if good in ["holz", "stein", "nahrung", "muenzen"]: return true
	if seen.has(good): return false
	seen = seen.duplicate()
	seen[good] = true
	for b in v.buildings.values():
		var d: Dictionary = v.DEFS[b.type]
		if b.paused: continue
		if d.get("gather", "") == good or b.type == "Angler" and good in ["forelle", "hecht"]: return true
		if b.type == "Feld":
			for crop in v.CROPS.values(): if crop.level <= v.level() and crop.harvest.has(good): return true
		elif d.has("harvest") and d.harvest.has(good) and not (d.has("tree") and v.season() == 3): return true
		if d.get("output", {}).has(good):
			var any: bool = d.has("any")
			var ok: bool = not any
			for need in d.get("any", d.input.keys()):
				if possible(v, need, seen): ok = ok or any
				elif not any: ok = false
			if ok: return true
	return false

func random_villages() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var kinds: Array = Model.DEFS.keys()
	var asked := {}
	var keys := {}
	var bad := ""
	var none := 0
	for i in range(1000):
		var v = Model.new()
		v.xp = Model.xp_for_level(1 + rng.randi() % 25)
		v.elapsed = rng.randf() * Model.SEASON_LENGTH * 4
		v.expansion = rng.randi() % 5
		v.insert(Vector2i(10, 6), "Haus")
		for n in range(rng.randi() % 40):
			var kind: String = kinds[rng.randi() % kinds.size()]
			var c := Vector2i(rng.randi() % 40, rng.randi() % 30)
			if v.can_place(c, kind) and Model.DEFS[kind].level <= v.level(): v.insert(c, kind)
		for k in Model.INITIAL: v.resources[k] = rng.randi() % 60 if rng.randf() < 0.3 else 0
		for b in v.buildings.values(): if rng.randf() < 0.1 and v.is_workplace(b.type): b.paused = true
		v.favor_count = i
		v.tick(0.1)
		for r in v.residents.slice(0, 4):
			v.favor_count += 1000
			if r.trapped: continue
			var f: Dictionary = Favors.make(v, r)
			if f.is_empty():
				none += 1
				continue
			asked[f.kind] = asked.get(f.kind, 0) + 1
			keys[f.kind + f.key] = true
			var ok := false
			match f.kind:
				"bringen": ok = f.goal >= 1 and f.goal <= v.capacity(f.key) and (v.resources[f.key] >= f.goal or possible(v, f.key))
				"suchen": ok = v.walkable(Vector2i(f.cell[0], f.cell[1])) and not v.occupied.has(Vector2i(f.cell[0], f.cell[1]))
				"verschoenern":
					ok = Model.DEFS[f.key].level <= v.level()
					for k in Model.DEFS[f.key].cost: if v.resources[k] < Model.DEFS[f.key].cost[k] and not possible(v, k): ok = false
					# Really build it somewhere near the house.
					for k in Model.DEFS[f.key].cost: v.resources[k] += 100
					v.favors = [f]
					Favors.take(v, f)
					var built := false
					var home: Vector2i = v.anchor_of(r.home)
					for y in range(-3, 5):
						for x in range(-3, 5): if not built and v.can_place(home + Vector2i(x, y), f.key): built = v.place(home + Vector2i(x, y), f.key)
					ok = ok and built and Favors.progress(v, f)[0] == 1
					v.favors = []
				"ernten": ok = v.count("Feld") > 0 and Model.CROPS[f.key].level <= v.level()
				"minispiel":
					var game: String = "angeln" if f.key in ["forelle", "hecht"] else f.key
					ok = Progress.minigame_issue(v, game) == "" and (game == f.key or v.season() in Content.FISH[f.key].seasons)
			if not ok: bad = "%s %s" % [f.kind, f.key]
	verify(bad == "", "Cannot be fulfilled: " + bad)
	verify(asked.size() == 5 and keys.size() > 55, "All kinds, many different wishes: %s, %d" % [asked, keys.size()])
	print("1000 Dörfer: %s, %d verschiedene, %d ohne Anliegen" % [asked, keys.size(), none])

func saving() -> void:
	var v = village()
	v.insert(Vector2i(20, 6), "Haus")
	v.tick(0.1)
	var list: Array = v.residents
	var a := request(v, "minispiel", "angeln", 3)
	Favors.take(v, a)
	Favors.note(v, "minispiel", "angeln")
	var b := {"rid": list[1].id, "kind": "suchen", "key": "Korb", "goal": 1, "done": 0, "since": 0, "taken": true, "coins": 5, "xp": 5, "cell": [14, 9]}
	var c := {"rid": list[2].id, "kind": "verschoenern", "key": "Baum", "goal": 1, "done": 0, "since": v.next_id, "taken": true, "coins": 5, "xp": 5}
	v.favors = [a, b, c]
	v.hearts[list[1].id] = 4
	v.gifts = 2
	var data: Dictionary = JSON.parse_string(JSON.stringify(v.serialize()))
	var copy = Model.new()
	verify(copy.restore(data), "Loads")
	verify(copy.favors == v.favors and copy.hearts == v.hearts and copy.gifts == 2, "Everything is back")
	for i in range(2): Favors.note(copy, "minispiel", "angeln")
	Favors.found(copy, Favors.of(copy, list[1].id))
	copy.place(Vector2i(22, 9), "Baum")
	copy.tick(1.1)
	verify(copy.favors.is_empty() and copy.hearts[list[1].id] == 5 and copy.gifts == 3, "All three finished after loading")
	var old: Dictionary = data.duplicate(true)
	old.erase("favors")
	verify(copy.restore(old) and copy.favors.is_empty() and copy.hearts.is_empty(), "Older saves start without requests")
	for broken in [[], "x", {"open": 5}, {"open": [{}, 3, {"rid": list[0].id}]}, {"hearts": {"7": "a", str(list[0].id): 99}}, {"open": [{"rid": list[0].id, "kind": "suchen", "key": "Korb", "goal": 1, "done": 0, "since": 0, "coins": 1, "xp": 1, "cell": [-4, 900]}]}]:
		var bad: Dictionary = data.duplicate(true)
		bad.favors = broken
		verify(copy.restore(bad) and copy.favors.is_empty() and copy.hearts.is_empty(), "Damaged part is dropped: %s" % [broken])

func in_the_game() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var v = village()
	v.insert(Vector2i(16, 10), "Feld", 1.0)
	v.insert(Vector2i(4, 10), "Baeckerei")
	v.speed = 0
	game.village = v
	v.tick(0.1)
	game.world.rebuild()
	for i in range(3): await process_frame
	game.tips.hide()
	var rid: int = v.residents[0].id
	var f := request(v, "bringen", "honig", 70)
	game._update_ui()
	verify(game.favor_box.get_child(0).visible and "Anliegen" in game.favor_box.get_child(0).text, "Listed with the quests")
	game.favor_box.get_child(0).pressed.emit()
	verify(game.favor_window.visible and game.inspected_resident == rid, "The window opens")
	verify("70" in game.favor_parts.words.text and game.favor_parts.yes.text == "Mach ich", game.favor_parts.words.text)
	game.favor_parts.yes.pressed.emit()
	verify(f.taken and game.favor_window.visible and game.favor_parts.yes.disabled and game.favor_parts.yes.text == "Geben", "Accepted, goods are missing")
	v.resources.honig = 70
	game._update_ui()
	verify(not game.favor_parts.yes.disabled, "Now there is enough")
	game.favor_parts.yes.pressed.emit()
	verify(v.favors.is_empty() and v.resources.honig == 0 and not game.favor_window.visible, "Given")
	# A click on the glitter
	f = request(v, "suchen", "Korb")
	f.cell = [14, 12]
	game._open_favor(rid)
	game.favor_parts.yes.pressed.emit()
	verify(game.mode == "Info" and not game.favor_window.visible, "Off to search")
	for i in range(3): await process_frame
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = game.get_canvas_transform() * game.cell_pos(Vector2i(14, 12))
	game._unhandled_input(click)
	verify(v.favors.is_empty() and Favors.hearts(v, rid) == 2, "Found on the map")
	f = request(v, "verschoenern", "Bank")
	game._open_favor(rid)
	game.favor_parts.yes.pressed.emit()
	verify(game.mode == "Bauen" and game.selected == "Bank" and game.drawer_open, "The bench is already chosen")
	for pair in [["ernten", "korn", Vector2i(16, 10)], ["minispiel", "backen", Vector2i(4, 10)]]:
		f = request(v, pair[0], pair[1])
		game._open_favor(rid)
		game.favor_parts.yes.pressed.emit()
		verify(game.inspected == pair[2], "Leads to the place: " + pair[0])
	game._open_favor(rid)
	game.favor_parts.no.pressed.emit()
	verify(v.favors.is_empty() and not game.favor_window.visible, "No, after all")
	for i in range(3): await process_frame
	game.queue_free()
