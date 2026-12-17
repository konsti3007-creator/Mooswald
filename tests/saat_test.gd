extends SceneTree
## Sowing, harvesting by hand and spoiling: who comes to an empty bed and
## when, every reason why nobody does, how long ripe things keep.
const Model = preload("res://scripts/village.gd")
const Residents = preload("res://scripts/sim/residents.gd")
var checks := 0
var failures := 0

func verify(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func village():
	var v = Model.new()
	v.xp = Model.xp_for_level(10)
	v.elapsed = Model.SEASON_LENGTH + 1.0
	v.resources.muenzen = 500
	v.resources.nahrung = 400
	return v

func empty_bed(v, at: Vector2i, crop := "korn") -> Dictionary:
	v.insert(at, "Feld")
	var bed: Dictionary = v.buildings[at]
	bed.sown = false
	bed.next_crop = crop
	return bed

func _initialize() -> void:
	arrivals()
	reasons()
	priority()
	spoiling()
	fruit()
	away()
	old_save()
	lazy_player()
	await in_the_game()
	print("MOOSWINKEL SAAT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

## The announced arrival against the real one, on many ways.
func arrivals() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261217
	var worst := 0.0
	var ways := 0
	for round in range(40):
		var v = village()
		v.hungry = round % 5 == 0
		if v.hungry: v.resources.nahrung = 0
		if round % 4 == 1: v.research["karren"] = true
		v.insert(Vector2i(4, 4), "Haus")
		for i in range(25):
			var c := Vector2i(rng.randi_range(2, 20), rng.randi_range(7, 18))
			if v.can_place(c, "Weg"): v.insert(c, "Weg" if rng.randf() < 0.6 else "Strauch")
		var at := Vector2i(rng.randi_range(3, 20), rng.randi_range(8, 18))
		if not v.can_place(at, "Feld"): continue
		var bed := empty_bed(v, at)
		var told := []
		v.tick(0.1)
		if round % 3 == 0: for r in v.residents: v.hearts[r.id] = 3  # friends walk faster
		for i in range(1200):
			v.tick(0.1)
			var s: Dictionary = Residents.sowing(v, bed)
			if s.kind == "coming": told.append([v.elapsed, s.time])
			elif not told.is_empty(): break
		if told.is_empty(): continue
		ways += 1
		for t in told: worst = maxf(worst, absf(t[0] + t[1] - v.elapsed))
	verify(ways > 25, "Enough ways were walked (%d)" % ways)
	verify(worst <= 2.0, "Arrival differs at most 2 s (%.2f)" % worst)
	print("  Ankunft: %d Wege, größte Abweichung %.2f s" % [ways, worst])

func reasons() -> void:
	var v = village()
	var bed := empty_bed(v, Vector2i(8, 6), "kuerbis")
	verify(Residents.sowing(v, bed).kind == "nobody", "No woodlings yet")
	v.insert(Vector2i(4, 4), "Haus")
	v.tick(0.1)
	v.resources.muenzen = 2
	var s: Dictionary = Residents.sowing(v, bed)
	verify(s.kind == "coins" and s.missing == 3, "Three coins of seed are missing")
	v.tick(30.0)
	verify(not bed.sown, "Nobody sows without coins")
	v.resources.muenzen = 100
	var seen := {}
	for i in range(600):
		v.tick(0.1)
		seen[Residents.sowing(v, bed).kind] = true
		if bed.sown: break
	verify(seen.has("coming") and seen.has("sowing") and seen.has(""), "On the way, sowing, sown: %s" % [seen.keys()])
	verify(bed.crop == "kuerbis" and v.resources.muenzen == 95, "The chosen crop, paid once")
	# Closed in on every side.
	var w = village()
	w.insert(Vector2i(4, 4), "Haus")
	var shut := empty_bed(w, Vector2i(12, 12))
	for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]: w.insert(Vector2i(12, 12) + d, "Strauch")
	w.tick(1.0)
	verify(Residents.sowing(w, shut).kind == "no_way", "No way to the bed")
	# Everybody works: the estimate names a time and is roughly right.
	var b = village()
	b.insert(Vector2i(4, 4), "Haus")
	b.insert(Vector2i(8, 8), "Forsthaus")
	b.insert(Vector2i(8, 12), "Forsthaus")
	for i in range(6): b.insert(Vector2i(3 + i * 2, 15), "Wildbaum")
	b.tick(25.0)
	var busy := empty_bed(b, Vector2i(12, 6))
	s = Residents.sowing(b, busy)
	verify(s.kind == "busy" and s.time < INF, "Everybody is busy, with an estimate (%s)" % s.kind)
	var from: float = b.elapsed
	while not busy.sown and b.elapsed < from + 200.0: b.tick(0.1)
	verify(busy.sown and absf(b.elapsed - from - s.time) < 25.0, "The estimate is roughly right (%.0f, was %.0f)" % [s.time, b.elapsed - from])

## An empty bed goes before the fixed workplace; afterwards work goes on.
func priority() -> void:
	var v = village()
	v.insert(Vector2i(4, 4), "Haus")
	v.insert(Vector2i(8, 8), "Forsthaus")
	v.insert(Vector2i(8, 12), "Forsthaus")
	for i in range(8): v.insert(Vector2i(3 + i * 2, 15), "Wildbaum")
	v.tick(5.0)
	for r in v.residents: verify(r.job >= 0, "Everybody has a workplace")
	var jobs := []
	for r in v.residents: jobs.append(r.job)
	var beds := []
	for x in range(4): beds.append(empty_bed(v, Vector2i(12 + x, 6)))
	for i in range(2400):
		v.tick(0.1)
		if beds.all(func(b): return b.sown): break
	verify(beds.all(func(b): return b.sown), "All beds are sown although everybody has a job")
	for i in range(v.residents.size()): verify(v.residents[i].job == jobs[i], "The workplace stays")
	v.resources.holz = 0
	var wood: int = v.resources.holz
	v.tick(120.0)
	verify(v.resources.holz > wood, "The woodcutters go on working (%d, %d, %s)" % [wood, v.resources.holz, v.residents.map(func(r): return [r.task.get("type"), r.get("status", ""), r.energy])])
	for b in beds: verify(b.progress == 1.0 or b.progress > 0.0, "The beds grow")

func spoiling() -> void:
	for key in Model.CROPS:
		var v = village()
		v.insert(Vector2i(8, 6), "Feld", 1.0)
		var bed: Dictionary = v.buildings[Vector2i(8, 6)]
		bed.crop = key
		var window := maxf(600.0, Model.CROPS[key].duration)
		verify(v.ripe_window(bed) == window, "%s keeps %d s" % [key, window])
		var full: Dictionary = v.harvest_yield(bed)
		bed.ripe_time = window - 1.0
		v.tick(0.5)
		verify(v.is_ripe(bed) and not v.overripe(bed) and v.harvest_yield(bed) == full, "%s: full harvest until the end" % key)
		v.tick(1.0)
		verify(v.overripe(bed) and v.harvest_yield(bed).values()[0] == ceili(full.values()[0] / 2.0), "%s: then half" % key)
		bed.ripe_time = window * 2.0 - 1.0
		v.tick(0.5)
		verify(v.overripe(bed), "%s: overripe until the end" % key)
		v.tick(1.0)
		verify(v.withered(bed) and not v.is_ripe(bed) and not v.overripe(bed), "%s: then withered" % key)
		var before: Dictionary = v.resources.duplicate()
		verify(not v.harvest_all() and v.harvest(Vector2i(8, 6)) and v.resources == before and not bed.sown, "%s: withered gives nothing and is cleared" % key)
		verify(v.harvest(Vector2i(8, 6)) and bed.sown, "%s: and can be sown again" % key)
	# Fast speeds do not shorten the time.
	var f = village()
	f.insert(Vector2i(8, 6), "Feld", 1.0)
	f.speed = 4.0
	f.tick(400.0)
	verify(is_equal_approx(f.buildings[Vector2i(8, 6)].ripe_time, 100.0), "Fourfold speed: 400 game seconds are 100 real ones")
	# A withered bed is sown again by a woodling.
	var w = village()
	w.insert(Vector2i(4, 4), "Haus")
	w.insert(Vector2i(8, 6), "Feld", 1.0)
	var old: Dictionary = w.buildings[Vector2i(8, 6)]
	old.ripe_time = 5000.0
	for i in range(600):
		w.tick(0.1)
		if old.progress < 1.0: break
	verify(old.sown and old.progress < 1.0 and old.ripe_time == 0.0, "A woodling sows the withered bed")
	w.research["haltbarkeit"] = true
	verify(w.ripe_window(old) == 1800.0, "Dry barns: three times as long")

## Berries and fruit fall, the plant starts again by itself.
func fruit() -> void:
	for kind in ["Beeren", "Apfelbaum", "Kirschbaum", "Pflaumenbaum"]:
		var v = village()
		v.insert(Vector2i(8, 6), kind, 1.0)
		var b: Dictionary = v.buildings[Vector2i(8, 6)]
		var window: float = v.ripe_window(b)
		var full: int = v.harvest_yield(b).values()[0]
		b.ripe_time = window + 1.0
		verify(v.overripe(b) and v.harvest_yield(b).values()[0] == ceili(full / 2.0), "%s: overripe gives half" % kind)
		b.ripe_time = window * 2.0 - 0.5
		v.tick(1.0)
		verify(b.progress < 0.1 and b.ripe_time == 0.0 and not v.withered(b), "%s: fruit falls, the plant starts again" % kind)
		v.tick(5.0)
		verify(b.progress > 0.0, "%s: grows again without sowing" % kind)
		if kind == "Beeren": continue
		b.progress = 1.0
		b.ripe_time = 10.0
		v.elapsed = Model.SEASON_LENGTH * 3 + 5.0
		v.tick(100.0)
		v.grow_offline(86400.0)
		verify(b.progress == 1.0 and b.ripe_time == 10.0, "%s: winter rest stays" % kind)

## The same while the game is closed, and the same result in one or many parts.
func away() -> void:
	var v = village()
	v.insert(Vector2i(8, 6), "Feld", 0.5)
	var bed: Dictionary = v.buildings[Vector2i(8, 6)]
	verify(v.grow_offline(12.0 + 599.0).ripe == 1 and not v.overripe(bed), "Ripe after a short break")
	verify(v.grow_offline(5.0).old == 1 and v.overripe(bed), "Overripe after a longer one")
	verify(v.grow_offline(600.0).gone == 1 and v.withered(bed), "Withered after twenty minutes")
	verify(v.grow_offline(86400.0 * 30.0).gone == 1, "Withered stays withered")
	var one = village()
	var many = village()
	for w in [one, many]:
		w.insert(Vector2i(8, 6), "Apfelbaum")
		w.insert(Vector2i(10, 6), "Beeren")
	one.grow_offline(10000.0)
	for i in range(1000): many.grow_offline(10.0)
	for c in [Vector2i(8, 6), Vector2i(10, 6)]:
		var p: Dictionary = one.buildings[c]
		var q: Dictionary = many.buildings[c]
		verify(absf(p.progress - q.progress) < 0.02 and absf(p.ripe_time - q.ripe_time) < 1.0, "%s: one long break equals many short ones (%.2f/%.2f)" % [p.type, p.progress, q.progress])
	for c in one.buildings: one.buildings[c].progress = 0.0; one.buildings[c].ripe_time = 0.0
	verify(one.grow_offline(86400.0 * 20.0).size() == 4, "Weeks away do no harm")
	for c in one.buildings: verify(one.buildings[c].progress >= 0.0 and one.buildings[c].progress <= 1.0, "Progress stays valid")
	var again = Model.new()
	bed.sown = true
	bed.progress = 1.0
	bed.ripe_time = 700.0
	verify(again.restore(JSON.parse_string(JSON.stringify(v.serialize()))) and again.overripe(again.buildings[Vector2i(8, 6)]), "Freshness survives saving")

## Villages of the version before: the time limit starts with the first load.
func old_save() -> void:
	var v = village()
	v.insert(Vector2i(4, 4), "Haus")
	v.insert(Vector2i(8, 6), "Feld", 1.0)
	v.insert(Vector2i(10, 6), "Kirschbaum", 0.5)
	v.tick(1.0)
	var data: Dictionary = JSON.parse_string(JSON.stringify(v.serialize()))
	data.version = 10
	for row in data.buildings: if row.type == "Feld": row.ripe_time = 90000.0
	# One woodling was just bringing grain home from the harvest.
	var r: Dictionary = data.residents[0]
	r.task = {"type": "reap", "step": 2, "target": 2}
	r.carry = {"getreide": 6}
	r.item = "basket_grain"
	var w = Model.new()
	verify(w.restore(data), "A save of version 10 loads")
	verify(w.resources.getreide == v.resources.getreide + 6, "Its harvest is not lost")
	verify(w.residents[0].task.is_empty() and w.residents[0].carry.is_empty(), "The old task is gone")
	var found: Dictionary = w.grow_offline(86400.0 * 3.0)
	verify(found.ripe == 2 and found.gone == 0 and w.buildings[Vector2i(8, 6)].ripe_time == 0.0, "Nothing spoiled before the first load")
	verify(w.grow_offline(86400.0).gone == 1, "From then on it does")
	w.tick(5.0)

## Nobody harvests for an hour: everything withers, the village gets slower
## but does not stop, and a single round of harvesting feeds it again.
func lazy_player() -> void:
	var v = village()
	for i in range(3): v.insert(Vector2i(2 + i * 4, 3), "Haus")
	v.insert(Vector2i(8, 8), "Forsthaus")
	v.insert(Vector2i(14, 8), "Saegewerk")
	for i in range(8): v.insert(Vector2i(3 + i * 2, 15), "Wildbaum")
	for x in range(6): empty_bed(v, Vector2i(6 + x, 6))
	v.resources.nahrung = 5
	var food := false
	for part in range(6):
		v.resources.bretter = 0
		v.tick(600.0)
		food = food or v.resources.nahrung > 5
		verify(v.resources.bretter > 0, "Ten minutes without harvest: the sawmill still works (%d)" % part)
	verify(v.hungry and not food, "The village is hungry")
	v.tick(60.0)
	var ripe := 0
	for b in v.buildings.values(): if b.type == "Feld" and v.is_ripe(b): ripe += 1
	verify(ripe > 0, "Withered beds were sown again (%d ripe)" % ripe)
	v.harvest_all()
	v.tick(61.0)
	verify(not v.hungry, "One round of harvesting feeds the village")

## Signs, tiles and the sweep with the pressed mouse in the running game.
func in_the_game() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var v = village()
	v.insert(Vector2i(4, 4), "Haus")
	for x in range(5): v.insert(Vector2i(8 + x, 8), "Feld", 1.0)
	v.insert(Vector2i(13, 8), "Beeren", 1.0)
	v.buildings[Vector2i(9, 8)].progress = 0.5
	v.speed = 0
	v.tick(0.1)
	game.village = v
	game.world.rebuild()
	game.mode = "Info"
	for i in range(3): await process_frame
	var camera: Vector2 = game.camera.position
	_mouse(game, Vector2i(8, 8), true)
	for x in range(9, 14): _drag(game, Vector2i(x, 8))
	_mouse(game, Vector2i(13, 8), false)
	verify(v.resources.getreide == 24 and v.resources.beeren == 5, "One sweep harvests four beds and the berries (%d, %d)" % [v.resources.getreide, v.resources.beeren])
	verify(v.buildings[Vector2i(9, 8)].progress < 0.6 and v.buildings[Vector2i(9, 8)].progress >= 0.5, "The growing bed is left alone")
	verify(game.camera.position == camera, "The map stays where it is")
	_drag(game, Vector2i(8, 8))
	verify(not v.buildings[Vector2i(8, 8)].sown, "Nothing happens after letting go")
	var bed: Dictionary = v.buildings[Vector2i(8, 8)]
	game.sow_notes.clear()
	verify(game.sowing_text(bed).begins_with("Pausiert"), "Paused: " + game.sowing_text(bed))
	v.speed = 1
	v.resources.muenzen = 0
	bed.next_crop = "kuerbis"
	game.sow_notes.clear()
	verify(game.sowing_text(bed) == "Es fehlen 5 Münzen Saatgut", game.sowing_text(bed))
	v.resources.muenzen = 100
	v.tick(3.0)
	game.sow_notes.clear()
	verify("ist unterwegs, da in 0:" in game.sowing_text(bed) or "Kein Waldling frei: alle 2" in game.sowing_text(bed), game.sowing_text(bed))
	game._inspect(Vector2i(8, 8))
	game._update_ui()
	verify(game.crop_tiles.visible and game.crop_tiles.get_child_count() == Model.CROPS.size(), "One tile per crop")
	var locked := 0
	for tile in game.crop_tiles.get_children():
		if tile.disabled: locked += 1
		if tile.get_meta("crop") == "tomaten": tile.pressed.emit()
	verify(bed.next_crop == "tomaten", "A tile chooses the crop")
	verify(locked == 0, "Level 10: every crop is open")
	v.xp = 0
	game._update_ui()
	locked = 0
	for tile in game.crop_tiles.get_children(): if tile.disabled: locked += 1
	verify(locked == Model.CROPS.size() - 1, "Level 1: only grain (%d locked)" % locked)
	bed.crop = "korn"
	bed.sown = true
	bed.progress = 1.0
	bed.ripe_time = 0.0
	verify(game.harvest_text(bed) == "Korn: reif, noch 10:00 frisch", game.harvest_text(bed))
	bed.ripe_time = 660.0
	verify(game.harvest_text(bed) == "Korn: überreif, noch 9:00", game.harvest_text(bed))
	bed.ripe_time = 1200.0
	verify(game.harvest_text(bed).begins_with("Korn: verwelkt. "), game.harvest_text(bed))
	game._welcome_back(Time.get_unix_time_from_system() - 7200.0)
	verify("verwelkt" in v.notice, v.notice)
	for i in range(3): await process_frame
	game.queue_free()

func _mouse(game, c: Vector2i, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = game.get_canvas_transform() * game.cell_pos(c)
	game._unhandled_input(event)

func _drag(game, c: Vector2i) -> void:
	var event := InputEventMouseMotion.new()
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	event.position = game.get_canvas_transform() * game.cell_pos(c)
	game._unhandled_input(event)
