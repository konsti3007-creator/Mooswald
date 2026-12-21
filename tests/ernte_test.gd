extends SceneTree
## Harvest from sowing to the store: every crop, whole fields, full stores,
## saving while growing, and the waiting time on a real clock.

const Model = preload("res://scripts/village.gd")
const Residents = preload("res://scripts/sim/residents.gd")
var checks := 0
var failures := 0

func verify(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", what)

func village():
	var v = Model.new()
	v.xp = Model.xp_for_level(12)
	v.elapsed = Model.SEASON_LENGTH + 1.0  # summer: growth factor 1
	v.resources.muenzen = 1000
	v.resources.nahrung = 60
	return v

func _initialize() -> void:
	crops()
	fields()
	stores()
	by_hand()
	saving()
	offline()
	orchard()
	press_house()
	pickers()
	await click_harvest()
	await free_roads()
	await real_clock()
	print("MOOSWINKEL ERNTE: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

func crops() -> void:
	for key in Model.CROPS:
		var crop: Dictionary = Model.CROPS[key]
		var v = village()
		var at := Vector2i(8, 6)
		verify(v.place(at, "Feld"), "%s: bed can be built" % key)
		var bed: Dictionary = v.buildings[at]
		bed.next_crop = key
		v.tick(5.0)
		verify(not bed.sown and bed.progress == 0.0, "%s: nothing grows before sowing" % key)
		var coins: int = v.resources.muenzen
		verify(v.harvest(at) and bed.sown and bed.crop == key, "%s: sown by hand" % key)
		verify(v.resources.muenzen == coins - int(crop.seed), "%s: seed is paid once" % key)
		verify(is_equal_approx(v.time_left(bed), crop.duration), "%s: the sign shows the growing time" % key)
		var waited := 0.0
		var noon: float = v.elapsed  # the season stays, an hour would pass several
		var step := maxf(0.1, crop.duration / 1200.0)
		while bed.progress < 1.0 and waited < crop.duration * 2.0:
			v.elapsed = noon
			if absf(waited - crop.duration * 0.5) < step * 0.4:
				verify(absf(v.time_left(bed) - (crop.duration - waited)) < 0.2, "%s: remaining time counts down evenly" % key)
				verify(not v.harvest(at) and bed.progress > 0.0, "%s: no harvest before it is ripe" % key)
			v.tick(step)
			waited += step
		verify(absf(waited - crop.duration) < step * 2.5, "%s: ripe after %d s (%.1f)" % [key, crop.duration, waited])
		var before: Dictionary = v.resources.duplicate()
		verify(v.harvest(at), "%s: ripe bed can be harvested" % key)
		verify(v.notice.begins_with(crop.label + " geerntet"), "%s: message names the crop" % key)
		for good in crop.harvest:
			verify(v.resources[good] == before[good] + crop.harvest[good], "%s: full harvest of %s" % [key, good])
		verify(not bed.sown, "%s: the harvested bed is empty" % key)
		# A woodling sows, but the harvest waits for the player.
		var w = village()
		w.insert(Vector2i(4, 4), "Haus")
		w.place(at, "Feld")
		w.buildings[at].next_crop = key
		var main_good: String = crop.harvest.keys()[0]
		var start: int = w.resources[main_good]
		for i in range(900):
			w.tick(0.1)
			if w.buildings[at].sown: break
		verify(w.buildings[at].sown and w.buildings[at].crop == key, "%s: a woodling sows" % key)
		w.buildings[at].progress = 1.0
		w.tick(60.0)
		verify(w.resources[main_good] == start and w.buildings[at].progress == 1.0, "%s: nobody but the player harvests" % key)

func fields() -> void:
	for n in [3, 5]:
		for kind in ["Feld"]:
			var v = village()
			for i in range(4): v.insert(Vector2i(2 + i * 3, 2), "Haus")
			for y in range(n):
				for x in range(n): v.insert(Vector2i(5 + x, 6 + y), kind)
			for b in v.buildings.values(): if b.type == "Feld": b.sown = false
			var seen := {}
			for i in range(6000):
				v.tick(0.1)
				for b in v.buildings.values(): if b.type == "Feld" and b.sown: seen[b.id] = true
				v.events.clear()
				if seen.size() == n * n: break
			verify(seen.size() == n * n, "%d x %d %s: every single one is sown (%d)" % [n, n, kind, seen.size()])
			for r in v.residents: verify(v.walkable(Vector2i(roundi(r.x), roundi(r.y))), "Nobody is stuck inside the field")

func stores() -> void:
	# An upgraded bed gives 18 grain, only 10 fit.
	var v = village()
	v.insert(Vector2i(4, 4), "Haus")
	v.insert(Vector2i(8, 6), "Feld", 1.0)
	var bed: Dictionary = v.buildings[Vector2i(8, 6)]
	bed.tier = 3
	v.resources.getreide = v.capacity("getreide") - 10
	verify(not v.harvest_all() and bed.progress == 1.0 and v.notice.contains("Kein Platz"), "The harvest button keeps it too and says why")
	v.resources.getreide = 0
	verify(v.harvest_all() and v.resources.getreide == 18, "With room again the whole harvest arrives")

func by_hand() -> void:
	var v = village()
	for x in range(3): v.insert(Vector2i(5 + x, 6), "Feld", 1.0)
	v.insert(Vector2i(5, 8), "Beeren", 1.0)
	v.insert(Vector2i(6, 8), "Feld", 0.5)
	var bed: Dictionary = v.buildings[Vector2i(5, 6)]
	bed.next_crop = "kuerbis"
	verify(v.harvest_all() and v.resources.getreide >= 18 and v.resources.beeren >= 5, "All ripe beds at once")
	verify(v.notice.contains("4 geerntet") and v.notice.contains("18 Korn"), "One message sums up the harvest")
	verify(not bed.sown and bed.progress == 0.0 and v.harvest(Vector2i(5, 6)) and bed.crop == "kuerbis", "The chosen crop follows")
	verify(v.buildings[Vector2i(6, 8)].progress == 0.5, "Growing beds are left alone")
	verify(not v.harvest_all(), "Nothing ripe, nothing harvested")
	# Without coins for the seed the bed stays empty instead of growing for free.
	bed.progress = 1.0
	v.resources.muenzen = 0
	bed.next_crop = "sonnenblumen"
	bed.crop = "flachs"
	v.harvest(Vector2i(5, 6))
	verify(not v.harvest(Vector2i(5, 6)) and not bed.sown and v.notice.contains("fehlen Münzen"), "No seed without coins")
	v.tick(5.0)
	verify(bed.progress == 0.0, "An empty bed does not grow")

func saving() -> void:
	var v = village()
	v.insert(Vector2i(8, 6), "Feld")
	v.buildings[Vector2i(8, 6)].crop = "kohl"
	v.tick(20.0)
	var again = Model.new()
	verify(again.restore(JSON.parse_string(JSON.stringify(v.serialize()))), "A growing bed can be saved")
	verify(absf(again.time_left(again.buildings[Vector2i(8, 6)]) - v.time_left(v.buildings[Vector2i(8, 6)])) < 0.01, "The remaining time survives saving")

## Closed game: beds catch up on real time (spoiling: saat_test.gd), broken stamps do no harm.
func offline() -> void:
	var v = village()
	for x in [8, 9, 10]: v.insert(Vector2i(x, 6), "Feld")
	v.insert(Vector2i(11, 6), "Beeren")
	v.buildings[Vector2i(9, 6)].crop = "kuerbis"
	v.buildings[Vector2i(10, 6)].sown = false
	verify(v.grow_offline(300.0).ripe == 2, "Corn and berries ripen in five minutes")
	v.grow_offline(900.0)
	var pumpkin: float = v.buildings[Vector2i(9, 6)].progress
	verify(pumpkin > 0.2 and pumpkin < 0.6, "Pumpkins are still growing (%.2f)" % pumpkin)
	verify(v.buildings[Vector2i(10, 6)].progress == 0.0, "An empty bed stays empty")
	v.grow_offline(-500.0)
	verify(v.buildings[Vector2i(9, 6)].progress == pumpkin, "Negative time changes nothing")
	for k in Model.CROPS:
		v.buildings[Vector2i(8, 6)].crop = k
		v.buildings[Vector2i(8, 6)].tier = 3
		verify(v.harvest_yield(v.buildings[Vector2i(8, 6)]).values()[0] <= Model.BASE_STORAGE, "A full-grown bed of %s fits into an empty store" % k)

## Fruit trees: bear again and again, keep growing offline, rest in winter; wild
## apple trees give their apples once a year.
func orchard() -> void:
	for kind in ["Apfelbaum", "Kirschbaum", "Pflaumenbaum"]:
		var d: Dictionary = Model.DEFS[kind]
		var good: String = d.harvest.keys()[0]
		var v = village()
		v.resources.holz = 100
		var at := Vector2i(8, 6)
		verify(v.place(at, kind), "%s can be planted" % kind)
		var tree: Dictionary = v.buildings[at]
		verify(not v.harvest(at) and v.resources[good] == 0, "%s bears nothing at first" % kind)
		verify(v.grow_offline(d.duration * 0.9).ripe == 0 and v.grow_offline(d.duration * 0.2).ripe == 1, "%s ripens while the game is closed" % kind)
		v.tick(1.0)
		for round in range(2):
			tree.progress = 1.0
			verify(v.harvest(at) and v.resources[good] == int(d.harvest[good]) * (round + 1) and tree.progress == 0.0, "%s: full harvest again and again" % kind)
		tree.tier = 3
		verify(v.harvest_yield(tree)[good] <= Model.BASE_STORAGE, "%s: the largest harvest fits into an empty store" % kind)
		tree.tier = 1
		# Winter: nothing grows, shows or can be picked; spring goes on.
		v = village()
		v.insert(at, kind)
		v.insert(Vector2i(4, 6), "Haus")
		tree = v.buildings[at]
		v.elapsed = Model.SEASON_LENGTH * 3 + 1.0
		tree.progress = 0.5
		for i in range(600): v.tick(0.1)
		verify(tree.progress == 0.5 and v.grow_offline(99999.0).ripe == 0 and tree.progress == 0.5, "%s: nothing grows in winter" % kind)
		tree.progress = 1.0
		for i in range(900): v.tick(0.1)
		v.harvest_all()
		verify(not v.harvest(at) and "Winter" in v.notice and v.resources[good] == 0 and tree.progress == 1.0, "%s: nobody picks in winter" % kind)
		v.elapsed = Model.SEASON_LENGTH * 4 + 1.0
		verify(v.harvest(at) and v.resources[good] == int(d.harvest[good]), "%s: spring brings the harvest back" % kind)
		tree.progress = 0.0
		v.elapsed = Model.SEASON_LENGTH * 3 - 10.0
		verify(v.time_left(tree) > Model.SEASON_LENGTH, "%s: the waiting time counts the winter" % kind)
		var old: Dictionary = v.serialize()
		for k in ["aepfel", "kirschen", "pflaumen", "saft"]: old.resources.erase(k)
		verify(Model.new().restore(JSON.parse_string(JSON.stringify(old))), "A save without fruit still loads")
	var w = village()
	var spot := Vector2i(-1, -1)
	for y in range(3, 12):
		for x in range(3, 12):
			if Model.Content.TREE_SORTS[Model.tree_sort(Vector2i(x, y))] == "apfel": spot = Vector2i(x, y)
	w.insert(spot, "Wildbaum")
	verify(w.wild_apples(spot) and w.harvest(spot) and w.resources.aepfel == 4, "Wild apples are picked in summer")
	verify(not w.wild_apples(spot) and not w.harvest(spot) and w.resources.aepfel == 4, "Only once a year")
	var again = Model.new()
	verify(again.restore(JSON.parse_string(JSON.stringify(w.serialize()))) and not again.wild_apples(spot), "Saving does not bring the apples back")
	w.elapsed += Model.SEASON_LENGTH * 4
	verify(w.wild_apples(spot) and w.harvest_all() and w.resources.aepfel == 8, "Next year the tree bears again")
	w.elapsed += Model.SEASON_LENGTH * 2
	verify(not w.wild_apples(spot), "No apples in winter")

## After a harvest by hand a woodling comes and picks; the goods are counted once.
func pickers() -> void:
	for kind in ["Apfelbaum", "Beeren", "Wildbaum", "Feld", "Feld2"]:
		var v = village()
		v.resources.holz = 100
		var at := Vector2i(8, 6)
		v.insert(Vector2i(4, 6), "Haus")
		Residents.sync_population(v)
		if kind == "Wildbaum":
			for y in range(3, 12):
				for x in range(3, 12):
					if Model.Content.TREE_SORTS[Model.tree_sort(Vector2i(x, y))] == "apfel" and not v.occupied.has(Vector2i(x, y)): at = Vector2i(x, y)
			v.insert(at, kind)
		else: verify(v.place(at, kind.left(4) if kind.begins_with("Feld") else kind), kind + " stands")
		for i in range(30): v.tick(0.1)
		var b: Dictionary = v.buildings[at]
		if b.type == "Feld": b.merge({"sown": true, "crop": "korn" if kind == "Feld" else "karotten"}, true)
		b.progress = 1.0
		var goods: Dictionary = v.resources.duplicate()
		verify(v.harvest(at), kind + " is harvested")
		var picker: int = b.get("picker", -1)
		var r: Dictionary = v.residents.filter(func(o): return o.id == picker)[0] if picker >= 0 else {}
		verify(not r.is_empty() and r.task.type == "gather", kind + ": somebody comes to pick")
		if r.is_empty(): continue
		var after: Dictionary = v.resources.duplicate()
		var seen := []
		var passes := 0
		for i in range(400):
			v.tick(0.1)
			var left := Residents.picking(v, b)
			if left >= 0.0 and (seen.is_empty() or seen[-1] != left): seen.append(left)
			if r.task.get("type", "") == "gather":
				passes = int(r.task.get("passes", 0))
				if b.type == "Feld": verify(not b.sown and r.anim in ["walk", "reap" if kind == "Feld" else "dig"], "Nobody sows while the bed is cut: " + r.anim)
			if r.task.get("type", "") != "gather": break
		verify(seen.size() > 5 and seen[0] == 1.0 and seen.max() == 1.0 and seen[-1] < 0.2, kind + ": the fruit goes into the basket: %s" % [seen.slice(-3)])
		verify(passes >= Residents.PICKS - 1 and r.anim != "pluck" and Residents.picking(v, b) < 0.0, kind + ": picked and done (%d)" % passes)
		if b.type == "Feld":
			for i in range(300): v.tick(0.1)
			verify(b.sown, "Afterwards the bed is sown again")
		var food_gone: int = after.nahrung - v.resources.nahrung
		for k in after: if k != "nahrung" and k != "werkzeug" and (k != "muenzen" or b.type != "Feld"): verify(v.resources[k] == after[k], "%s: %s counted once" % [kind, k])
		verify(after.nahrung > goods.nahrung or kind == "Beeren", kind + " brought food")
		if b.type == "Feld": continue
		verify(food_gone >= 0, "Food is only eaten")
	# Nobody free: the harvest stays as it was.
	var w = village()
	w.insert(Vector2i(4, 6), "Haus")
	Residents.sync_population(w)
	for r in w.residents: Residents._start(w, r, {"type": "rest"})
	var tree := Vector2i(8, 6)
	w.resources.holz = 100
	w.place(tree, "Apfelbaum")
	w.buildings[tree].progress = 1.0
	verify(w.harvest(tree) and Residents.picking(w, w.buildings[tree]) < 0.0, "Nobody free, nobody comes")

## The cider house presses whichever fruit the village has most of.
func press_house() -> void:
	for good in ["aepfel", "kirschen", "pflaumen"]:
		var v = village()
		v.insert(Vector2i(4, 6), "Haus")
		v.insert(Vector2i(8, 6), "Mosterei")
		v.resources[good] = 8
		verify(v.input_of("Mosterei") == {good: 4}, "The cider house chooses %s" % good)
		for i in range(1500):
			v.tick(0.1)
			if v.resources.saft >= 6: break
		verify(v.resources.saft == 6 and v.resources[good] == 0, "%s becomes juice (%d left, %d juice)" % [good, v.resources[good], v.resources.saft])
		v.tick(60.0)
		verify(v.resources.saft == 6, "No juice without fruit")

## Left click in the running game, through the real input handler.
func click_harvest() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var v = village()
	v.insert(Vector2i(8, 6), "Feld")
	v.insert(Vector2i(12, 6), "Feld")
	v.speed = 0
	game.village = v
	game.world.rebuild()
	game.mode = "Info"
	var bed: Dictionary = v.buildings[Vector2i(8, 6)]
	var other: Dictionary = v.buildings[Vector2i(12, 6)]
	bed.progress = 0.5
	var grain: int = v.resources.getreide
	await _click(game, Vector2i(8, 6))
	verify(game.inspected == Vector2i(8, 6) and bed.progress == 0.5, "A growing bed only shows its information")
	bed.progress = 1.0
	v.insert(Vector2i(16, 10), "Kirschbaum", 1.0)
	await _click(game, Vector2i(16, 10))
	verify(v.resources.kirschen == 20, "One click picks the ripe cherry tree")
	await _click(game, Vector2i(8, 6))
	verify(v.resources.getreide > grain and bed.progress == 0.0 and not bed.sown, "One click harvests the ripe bed")
	other.sown = false
	await _click(game, Vector2i(12, 6))
	verify(not other.sown, "First click on an empty bed lets you choose the crop")
	await _click(game, Vector2i(12, 6))
	verify(other.sown, "Second click sows")
	bed.sown = true
	bed.progress = 1.0
	v.resources.getreide = v.capacity("getreide")
	await _click(game, Vector2i(8, 6))
	verify(bed.progress == 1.0 and v.notice.contains("Platz"), "A full store: nothing is lost by a click")
	# Saving and returning half an hour later.
	v.resources.getreide = 0
	bed.progress = 0.0
	bed.crop = "tomaten"
	game.village.notice = ""
	game._welcome_back(Time.get_unix_time_from_system() - 1800.0)
	verify(bed.progress == 1.0 and v.notice.contains("30 Min."), "Back after 30 minutes: " + v.notice)
	for broken in [null, "x", -5, Time.get_unix_time_from_system() + 9999.0]: game._welcome_back(broken)
	verify(game._clock(3600.0) == "1:00 Std." and game._clock(59.0) == "0:59", "Long waits are shown in hours")
	game.queue_free()

func _click(game, c: Vector2i) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = game.get_canvas_transform() * game.cell_pos(c)
	game._unhandled_input(event)
	await process_frame

## Nothing painted around a building stands on or reaches over a road.
func free_roads() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var v = village()
	v.insert(Vector2i(8, 6), "Haus")
	v.insert(Vector2i(8, 9), "Haus")
	for x in range(7, 13): v.insert(Vector2i(x, 8), "Weg")
	game.village = v
	game.world.rebuild()
	for id in range(4):
		for c in game.world.front_cells(Vector2i(8, 6), id): verify(not v.occupied.has(c), "Props only on free cells")
	# Several versions of a building: chosen by its id, the same after saving.
	for entry in [["Haus", 4], ["Angler", 3], ["Forsthaus", 3], ["Baeckerei", 3], ["Saegewerk", 3], ["Schule", 1]]:
		var seen := {}
		for id in range(12): seen[game.look(entry[0], id)] = true
		verify(seen.size() == entry[1], "%s has %d versions (%d)" % [entry[0], entry[1], seen.size()])
		for key in seen: verify(game.art.has(key) and game.night_art.has(key), "%s has a day and a night picture" % key)
	for kind in Model.DEFS:
		if not ResourceLoader.exists("res://assets/painted/haus/%s.png" % kind) or Model.DEFS[kind].get("pen", false) or kind in ["Laterne", "Kristalllaterne"]: continue
		# Ellipse of the stone base against the edge of the road on the next cell.
		var cells: int = Model.DEFS[kind].size.x
		var rx: float = game.world.BASE_WIDTH[cells] / 2
		var center := Vector2(0, (cells - 1) * 18.0)
		for i in range(48):
			var a := TAU * i / 48.0
			var q := (Vector2(cos(a) * rx, sin(a) * rx * 0.47)).abs()
			verify(q.x / 2.0 + q.y <= (cells + 1) * 18.0 - 13.0 * 1.12, "%s leaves the road free" % kind)
		var rect: Rect2 = game.world.sprite_rect(kind)
		verify(rect.end.y > center.y and rect.position.x < -rx + 1.0, "%s is drawn around its plot" % kind)
	game.queue_free()

## The running game at normal speed: one second on the sign is one second.
func real_clock() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var v = village()
	v.insert(Vector2i(8, 6), "Feld")
	var bed: Dictionary = v.buildings[Vector2i(8, 6)]
	bed.progress = 1.0 - 5.0 / 24.0
	v.speed = 1
	game.village = v
	game.world.rebuild()
	verify(game.harvest_text(bed) == "Korn: reif in 0:05", "Sign: " + game.harvest_text(bed))
	var start := Time.get_ticks_msec()
	while bed.progress < 1.0 and Time.get_ticks_msec() - start < 15000: await process_frame
	var took := (Time.get_ticks_msec() - start) / 1000.0
	verify(absf(took - 5.0) < 0.5, "Five seconds on the sign took %.2f s on the clock" % took)
	verify(game.harvest_text(bed) == "Korn: reif, noch 10:00 frisch", "Sign when ripe: " + game.harvest_text(bed))
	v.speed = 4
	bed.progress = 0.0
	verify(game.harvest_text(bed) == "Korn: reif in 0:06", "Fourfold speed shows the shorter wait")
	game.queue_free()
