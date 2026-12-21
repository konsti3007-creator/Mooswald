extends SceneTree
## Performance of the simulation with a large village: all five areas,
## about 80 woodlings, every production chain. Measures the cost of one
## game second and fails if 4x speed would eat more than a third of a
## 60 fps frame budget on this machine.
const Model = preload("res://scripts/village.gd")
const BUDGET_MS := 5.5 * 60.0 / 4.0  # 4 game seconds per real second, 60 frames

func _initialize() -> void:
	var v = Model.new()
	v.seed()
	v.xp = Model.xp_for_level(30)
	v.expansion = 2
	for k in Model.INITIAL: v.resources[k] = 100000
	v.expand()
	v.expand()
	var kinds: Array = []
	for kind in Model.DEFS:
		var d: Dictionary = Model.DEFS[kind]
		if d.size == Vector2i(2, 2) and not d.has("near_water") and not d.get("wild", false): kinds.append(kind)
	var placed := 0
	var index := 0
	for y in range(13, 38, 3):
		for x in range(1, 50, 3):
			var c := Vector2i(x, y)
			var kind: String = "Haus" if (x + y) % 2 == 0 else kinds[index % kinds.size()]
			if kind != "Haus": index += 1
			if v.can_place(c, kind) and v.place(c, kind): placed += 1
	for y in range(12, 38, 3):
		for x in range(0, 51):
			if v.can_place(Vector2i(x, y), "Weg"): v.place(Vector2i(x, y), "Weg")
	for i in range(40):
		var c := Vector2i(2 + i % 20, 2 + i / 20)
		if v.can_place(c, "Feld"): v.place(c, "Feld")
	for i in range(300): v.tick(0.1)  # warm up: jobs assigned, paths cached
	v.events.clear()
	var seconds := 120
	var start := Time.get_ticks_usec()
	var worst := 0
	for s in range(seconds):
		var t0 := Time.get_ticks_usec()
		for i in range(10): v.tick(0.1)
		worst = maxi(worst, Time.get_ticks_usec() - t0)
		v.events.clear()
	var per_second: float = float(Time.get_ticks_usec() - start) / 1000.0 / seconds
	var working := 0
	for r in v.residents:
		if not r.task.is_empty() and r.task.type != "idle": working += 1
	print("MOOSWINKEL PERF: %d Gebäude, %d Waldlinge (%d beschäftigt), %.2f ms je Spielsekunde (schlechteste %.1f ms), Budget %.1f ms" % [v.buildings.size(), v.residents.size(), working, per_second, worst / 1000.0, BUDGET_MS])
	# Everybody at the feast of the evening.
	v.elapsed = 4 * 240.0 + 108.0
	v.last_day = 4
	var party := Time.get_ticks_usec()
	for i in range(300): v.tick(0.1)
	var feast: float = float(Time.get_ticks_usec() - party) / 1000.0 / 30.0
	print("Fest: %d Waldlinge am Platz, %.2f ms je Spielsekunde" % [v.residents.filter(func(r): return r.task.get("type", "") == "feast").size(), feast])
	per_second = maxf(per_second, feast)
	if v.residents.size() < 60 or per_second > BUDGET_MS:
		push_error("Large village too slow or too small")
		quit(1)
		return
	quit(0)
