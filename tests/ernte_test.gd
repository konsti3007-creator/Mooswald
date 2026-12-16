extends SceneTree
## Harvest from sowing to the store: every crop, whole fields, full stores,
## saving while growing, and the waiting time on a real clock.

const Model = preload("res://scripts/village.gd")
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
		while bed.progress < 1.0 and waited < 200.0:
			if absf(waited - crop.duration * 0.5) < 0.04:
				verify(absf(v.time_left(bed) - (crop.duration - waited)) < 0.2, "%s: remaining time counts down evenly" % key)
				verify(not v.harvest(at) and bed.progress > 0.0, "%s: no harvest before it is ripe" % key)
			v.tick(0.1)
			waited += 0.1
		verify(absf(waited - crop.duration) < 0.25, "%s: ripe after %d s (%.1f)" % [key, crop.duration, waited])
		var before: Dictionary = v.resources.duplicate()
		verify(v.harvest(at), "%s: ripe bed can be harvested" % key)
		verify(v.notice.begins_with(crop.label + " geerntet"), "%s: message names the crop" % key)
		for good in crop.harvest:
			var seed: int = crop.seed if good == "muenzen" else 0
			verify(v.resources[good] == before[good] + crop.harvest[good] - seed, "%s: full harvest of %s" % [key, good])
		# The same once more by a woodling.
		var w = village()
		w.insert(Vector2i(4, 4), "Haus")
		w.place(at, "Feld")
		w.buildings[at].next_crop = key
		var main_good: String = crop.harvest.keys()[0]
		var start: int = w.resources[main_good]
		for i in range(2500):
			w.tick(0.1)
			if w.resources[main_good] > start: break
		verify(w.resources[main_good] == start + int(crop.harvest[main_good]), "%s: a woodling sows, harvests and delivers" % key)

func fields() -> void:
	for n in [3, 5]:
		for kind in ["Feld", "Beeren"]:
			var v = village()
			for i in range(4): v.insert(Vector2i(2 + i * 3, 2), "Haus")
			for y in range(n):
				for x in range(n): v.insert(Vector2i(5 + x, 6 + y), kind)
			for b in v.buildings.values(): if b.type == "Feld": b.sown = false
			var seen := {}
			for i in range(6000):
				v.tick(0.1)
				v.resources.getreide = 0
				v.resources.beeren = 0
				for e in v.events: if e.type == "harvested": seen[e.bid] = true
				v.events.clear()
				if seen.size() == n * n: break
			verify(seen.size() == n * n, "%d x %d %s: every single one is harvested (%d)" % [n, n, kind, seen.size()])
			for r in v.residents: verify(v.walkable(Vector2i(roundi(r.x), roundi(r.y))), "Nobody is stuck inside the field")

func stores() -> void:
	# An upgraded bed gives 18 grain: nobody cuts it while only 10 fit.
	var v = village()
	v.insert(Vector2i(4, 4), "Haus")
	v.insert(Vector2i(8, 6), "Feld", 1.0)
	var bed: Dictionary = v.buildings[Vector2i(8, 6)]
	bed.tier = 3
	v.resources.getreide = v.capacity("getreide") - 10
	v.tick(40.0)
	verify(bed.progress == 1.0, "A harvest that does not fit stays on the bed")
	verify(not v.harvest_all() and bed.progress == 1.0 and v.notice.contains("Kein Platz"), "The harvest button keeps it too and says why")
	v.resources.getreide = 0
	for i in range(400):
		v.tick(0.1)
		if v.resources.getreide > 0: break
	verify(v.resources.getreide == 18, "With room again the whole harvest arrives")
	# Ripe beds keep the full harvest for at least a minute.
	var o = village()
	o.insert(Vector2i(8, 6), "Feld", 1.0)
	o.tick(59.0)
	verify(not o.overripe(o.buildings[Vector2i(8, 6)]), "Grain waits a minute for the player")
	o.tick(2.0)
	verify(o.overripe(o.buildings[Vector2i(8, 6)]) and o.harvest_yield(o.buildings[Vector2i(8, 6)]).getreide == 3, "After that it is overripe")

func by_hand() -> void:
	var v = village()
	for x in range(3): v.insert(Vector2i(5 + x, 6), "Feld", 1.0)
	v.insert(Vector2i(5, 8), "Beeren", 1.0)
	v.insert(Vector2i(6, 8), "Feld", 0.5)
	var bed: Dictionary = v.buildings[Vector2i(5, 6)]
	bed.next_crop = "kuerbis"
	verify(v.harvest_all() and v.resources.getreide >= 18 and v.resources.beeren >= 5, "All ripe beds at once")
	verify(v.notice.contains("4 geerntet") and v.notice.contains("18 Korn"), "One message sums up the harvest")
	verify(bed.crop == "kuerbis" and bed.sown and bed.progress == 0.0, "The chosen crop follows")
	verify(v.buildings[Vector2i(6, 8)].progress == 0.5, "Growing beds are left alone")
	verify(not v.harvest_all(), "Nothing ripe, nothing harvested")
	# Without coins for the seed the bed stays empty instead of growing for free.
	bed.progress = 1.0
	v.resources.muenzen = 0
	bed.next_crop = "sonnenblumen"
	bed.crop = "flachs"
	v.harvest(Vector2i(5, 6))
	verify(not bed.sown and v.notice.contains("fehlen Münzen"), "No seed without coins")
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
	verify(game.harvest_text(bed) == "Korn: reif!", "Sign when ripe: " + game.harvest_text(bed))
	v.speed = 4
	bed.progress = 0.0
	verify(game.harvest_text(bed) == "Korn: reif in 0:06", "Fourfold speed shows the shorter wait")
	game.queue_free()
