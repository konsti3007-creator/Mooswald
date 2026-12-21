extends SceneTree
## Mining, baking, smithing, herding and festival: rules played by computer
## players of different skill, rewards, and the real stages by finger.
## Fishing has its own test (angel_test).
const Model = preload("res://scripts/village.gd")
const Progress = preload("res://scripts/sim/progress.gd")
const Society = preload("res://scripts/sim/society.gd")
const Content = preload("res://scripts/data/content.gd")
const Mining = preload("res://scripts/sim/mining.gd")
const Baking = preload("res://scripts/sim/baking.gd")
const Smithing = preload("res://scripts/sim/smithing.gd")
const Herding = preload("res://scripts/sim/herding.gd")
const Festival = preload("res://scripts/sim/festival.gd")
const Icons = preload("res://scripts/ui/icons.gd")
const STAGES := {
	"schuerfen": preload("res://scripts/ui/mining_stage.gd"), "backen": preload("res://scripts/ui/baking_stage.gd"),
	"schmieden": preload("res://scripts/ui/smithing_stage.gd"), "hueten": preload("res://scripts/ui/herding_stage.gd"),
	"dorffest": preload("res://scripts/ui/festival_stage.gd"),
}
const STEP := 1.0 / 30.0
var checks := 0
var failures := 0

func verify(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func _initialize() -> void:
	# Parts named on the command line ("-- baking dig=leicht"), otherwise all of them.
	var parts: Array = Array(OS.get_cmdline_user_args())
	if parts.is_empty(): parts = ["tables", "dig=leicht", "dig=normal", "dig=schwer", "mining", "baking", "smithing", "herding", "festival", "rewards", "zeal", "stages"]
	for part in parts: await callv(part.get_slice("=", 0), Array(part.split("=")).slice(1))
	print("MOOSWINKEL MINISPIELE: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

func tables() -> void:
	for kind in Content.MINIGAMES:
		for b in Content.MINIGAMES[kind].buildings: verify(Model.DEFS.has(b) and Progress.game_of(b) == kind, "Game has its building: %s %s" % [kind, b])
	var files: Array = ["bergwiese", "erde", "fels", "backstube", "schmiede", "wiese", "festplatz", "hund", "schatz_oel", "schatz_stuetze"]
	for k in Mining.TREASURE:
		files.append("schatz_" + k)
		verify(Model.INITIAL.has(Mining.TREASURE[k].good), "Find is a good: " + k)
	for k in Baking.RECIPES:
		files.append("gebaeck_" + k)
		for step in Baking.RECIPES[k].steps: verify(step in Baking.INGREDIENTS and Model.NAMES.has(step), "Ingredient stands on the shelf: " + step)
	for k in Smithing.PIECES: files.append("schmiede_" + k)
	for k in Festival.THINGS: files.append("fest_" + k)
	for f in files: verify(ResourceLoader.exists("res://assets/painted/mini/%s.png" % f), "Picture exists: " + f)
	for k in Herding.KINDS: verify(Model.INITIAL.has(Herding.KINDS[k].good), "Herd pays a good: " + k)
	for level in Smithing.LEVELS: verify(float(Smithing.LEVELS[level].good) * 2.0 >= 0.3, "No reaction below 0.3 s: " + level)

func average(list: Array) -> float:
	return list.reduce(func(a, b): return a + b, 0.0) / list.size()

# ---------------------------------------------------------------- mining

## Cheapest way through rock: [cost, first cells] to every cell.
func dig_ways(g) -> Dictionary:
	var cost := {g.miner: 0}
	var came := {}
	var open: Array = [g.miner]
	while not open.is_empty():
		var c: Vector2i = open.pop_front()
		for d in Mining.DIRS:
			var n: Vector2i = c + d
			if not Mining.inside(n): continue
			var price: int = cost[c] + 1 + (0 if g.at(n).open else int(Mining.DIG_COST[g.at(n).kind]))
			var up := n + Vector2i.UP
			if not g.at(n).open and Mining.inside(up) and g.visible(up) and g.at(up).loose and not g.at(up).open: price += 9
			if not cost.has(n) or price < cost[n]:
				cost[n] = price
				came[n] = c
				open.append(n)
	return {"cost": cost, "came": came}

## careful: keeps enough oil for the way home.
func play_mine(level: String, seed_value: int, careful: bool) -> Variant:
	var g = Mining.new()
	g.setup(level, 1, seed_value)
	for turn in range(4000):
		if g.ended != "": return g
		if not g.plan.is_empty():
			g.advance(0.6)
			continue
		var ways := dig_ways(g)
		var best := Vector2i(-1, -1)
		var score := 0.0
		for y in range(Mining.ROWS):
			for x in range(Mining.COLS):
				var c := Vector2i(x, y)
				var cell: Dictionary = g.at(c)
				if cell.open or not (cell.loot != "" or cell.oil) or not (g.visible(c) or g.glints(c)): continue
				var worth := 3.0 + y * 0.2
				if g.visible(c): worth = 6.0 if cell.oil else float(Mining.TREASURE[cell.loot].value)
				var price: int = ways.cost[c]
				if careful and price * 2 + g.home_cost() > g.oil: continue
				if worth / price > score:
					score = worth / price
					best = c
		if score < 0.35 and g.miner.y < Mining.ROWS - 1 and (not careful or g.home_cost() + 16 < g.oil): best = g.miner + Vector2i.DOWN
		if best.x < 0:
			g.go_home()
			continue
		while ways.came.has(best) and ways.came[best] != g.miner: best = ways.came[best]
		if not g.go(best): g.go_home()
	verify(false, "Mining round ends")
	return g

## Forty careful and forty greedy rounds at one level.
func dig(level: String) -> void:
	verify(Mining.LEVELS.has(level), "Level exists: " + level)
	var values: Array = []
	var greedy: Array = []
	var stars := [0, 0, 0, 0]
	var home := 0
	# Every round has its own seed and state, so they can run side by side.
	var rounds: Array = []
	rounds.resize(80)
	var group := WorkerThreadPool.add_group_task(func(i: int): rounds[i] = play_mine(level, i / 2, i % 2 == 0), 80, 4)
	WorkerThreadPool.wait_for_group_task_completion(group)
	for i in range(40):
		var g = rounds[i * 2]
		values.append(g.value())
		stars[g.stars()] += 1
		home += int(g.ended == "home")
		greedy.append(rounds[i * 2 + 1].value())
	values.sort()
	print("  Schürfen %s: Wert %d/%d/%d (Viertel/Mitte/Viertel), gierig %.0f, Sterne %s, heim %d von 40" % [level, values[10], values[20], values[30], average(greedy), stars, home])
	verify(home >= 38, "Careful miners come home: " + level)
	verify(average(values) > average(greedy), "Greed does not pay: " + level)
	verify(stars[3] >= 2 and stars[3] <= 24 and stars[2] + stars[3] >= 16, "Stars are reachable but not free: %s %s" % [level, stars])

func mining() -> void:
	verify(Mining.LEVELS.size() == 3, "All levels are played")
	var g = Mining.new()
	g.setup("normal", 1, 1)
	verify(g.cost(Vector2i(8, 1)) > 0 and g.cost(Vector2i(2, 9)) == -1, "Only cells beside the tunnel can be dug")
	var oil: int = g.oil
	for i in range(100): g.advance(1.0)
	verify(g.oil == oil and g.ended == "", "Waiting costs nothing")
	g.go(Vector2i(8, 1))
	while not g.plan.is_empty(): g.advance(0.1)
	verify(g.miner == Vector2i(8, 1) and g.oil < oil, "Digging costs oil")
	g.at(Vector2i(8, 2)).merge({"kind": "erde", "loose": false}, true)
	g.at(Vector2i(9, 1)).merge({"open": false, "loose": true}, true)
	g.go(Vector2i(8, 2))
	while not g.plan.is_empty(): g.advance(0.1)
	oil = g.oil
	g.go(Vector2i(9, 2))
	while not g.plan.is_empty(): g.advance(0.1)
	verify(g.miner == Vector2i(8, 2) and g.oil <= oil - Mining.ROCKFALL, "Loose rock comes down")
	g.at(Vector2i(9, 1)).loose = true
	g.go(Vector2i(9, 1))
	verify(not g.at(Vector2i(9, 1)).loose and g.supports == Mining.SUPPORTS - 1, "A prop holds loose rock")
	g.found = ["kohle", "gold", "rubin", "erz"]
	g.oil = 1
	g.go(Vector2i(8, 1))
	while not g.plan.is_empty(): g.advance(0.1)
	verify(g.ended == "dark" and g.found.size() == 2, "Without oil half of the finds are lost")

# ---------------------------------------------------------------- baking

## delay: seconds per hand movement; slips: every n-th ingredient is wrong.
func play_baking(level: String, seed_value: int, delay: float, slips: int, recipes := 4) -> Array:
	var g = Baking.new()
	g.setup(level, recipes, seed_value)
	var seconds := 0.0
	var wait := 0.0
	var moves := 0
	while not g.done() and seconds < 900.0:
		g.advance(STEP)
		seconds += STEP
		wait -= STEP
		if wait > 0.0: continue
		wait = delay
		var ready: Array = range(Baking.OVENS).filter(func(i): return g.state(i) in ["golden", "burnt"])
		if not ready.is_empty(): g.take(ready[0])
		elif g.mixed():
			g.knead()
			wait = minf(delay, 0.35)
		elif g.active > 0:
			moves += 1
			g.add("mehl" if slips > 0 and moves % slips == 0 and not g.bowl.is_empty() else g.steps()[g.bowl.size()])
	return [g, seconds]

func baking() -> void:
	for level in Baking.LEVELS:
		var good: Array = []
		var bad: Array = []
		var time: Array = []
		for i in range(30):
			var r := play_baking(level, i, 0.9, 0, 4 + i % 6)
			verify(r[0].done(), "Baking ends")
			good.append(r[0].points)
			time.append(r[1])
			bad.append(play_baking(level, i, 2.6, 5, 4 + i % 6)[0].points)
		print("  Backen %s: flink %.1f Punkte, langsam mit Fehlern %.1f von 12, %.0f s je Runde" % [level, average(good), average(bad), average(time)])
		verify(average(good) >= 10.5, "Good bakers get three stars: " + level)
		verify(average(bad) < average(good) - 1.5, "Mistakes cost points: " + level)
		verify(average(time) > 40.0 and average(time) < 200.0, "A round has a sensible length: " + level)
	var g = Baking.new()
	g.setup("normal", 4, 2)
	g.add("kuerbis")
	verify(g.bowl.is_empty() and g.order(g.active).flawed, "A wrong ingredient spoils the dough")
	for step in g.steps(): g.add(step)
	for i in range(Baking.KNEADS): g.knead()
	verify(g.state(0) == "raw", "Kneaded dough goes into the oven")
	g.take(0)
	verify(not g.ovens[0].is_empty(), "Raw bread stays in the oven")
	g.advance(Baking.GOLDEN + 0.1)
	g.take(0)
	verify(g.points == 1, "A spoilt start costs one point")
	var burnt = Baking.new()
	burnt.setup("schwer", 4, 2)
	for step in burnt.steps(): burnt.add(step)
	for i in range(Baking.KNEADS): burnt.knead()
	burnt.advance(20.0)
	verify(burnt.state(0) == "burnt", "Forgotten bread burns")
	burnt.take(0)
	verify(burnt.points == 0 and burnt.active > 0, "After burning the order is mixed again")

# -------------------------------------------------------------- smithing

## spread: how far the blows miss the beat (seconds, normal distribution).
func play_forge(level: String, seed_value: int, spread: float) -> Variant:
	var g = Smithing.new()
	g.setup(level, seed_value)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var dt := 1.0 / 60.0
	var blows: Array = []
	for i in range(40000):
		if g.phase == "end": return g
		if g.phase == "heat":
			blows = []
			if not g.blowing: g.press()
			elif g.heat > 0.74: g.release()
		else:
			if blows.is_empty(): for n in g.notes: blows.append(n.at + rng.randfn(0.0, spread))
			for b in blows: if b > g.clock - dt and b <= g.clock: g.press()
		g.advance(dt)
	verify(false, "Forge ends")
	return g

func smithing() -> void:
	for level in Smithing.LEVELS:
		var line := "  Schmieden %s:" % level
		var all := {}
		for spread in [0.04, 0.09, 0.2]:
			var q: Array = []
			for i in range(30): q.append(play_forge(level, i, spread).quality())
			all[spread] = average(q)
			line += " Streuung %.2f s → %d %%," % [spread, roundi(average(q) * 100)]
		print(line)
		verify(all[0.04] >= 0.85 and all[0.04] > all[0.09] and all[0.09] > all[0.2], "Rhythm decides: %s %s" % [level, all])
		verify(all[0.09] >= 0.5, "Ordinary players get a usable piece: " + level)
		# Hammering without listening must not win.
		var g = Smithing.new()
		g.setup(level, 3)
		for i in range(40000):
			if g.phase == "end": break
			if g.phase == "heat":
				if not g.blowing: g.press()
				elif g.heat > 0.74: g.release()
			elif i % 8 == 0: g.press()
			g.advance(1.0 / 60.0)
		verify(g.phase == "end" and g.stars() == 0, "Wild hammering ruins the piece: %s %.2f" % [level, g.quality()])
	var g = Smithing.new()
	g.setup("normal", 1)
	g.press()
	g.advance(0.3)
	g.release()
	verify(g.phase == "heat" and g.round_index == 0, "Cold iron cannot be forged")
	g.press()
	for i in range(200): g.advance(0.02)
	verify(g.phase == "heat" and not g.blowing and g.points < 0.0, "Overheated iron burns")

# --------------------------------------------------------------- herding

## Walks behind the stray that is farthest from the gate and drives it.
func play_herd(level: String, species: String, seed_value: int) -> Variant:
	var g = Herding.new()
	g.setup(level, species, seed_value)
	var gate := Herding.PEN - Vector2(Herding.PEN_SIZE.x, 0)
	while not g.ended and g.seconds < 400.0:
		var free: Array = g.herd.filter(func(a): return not a.home)
		if not free.is_empty():
			free.sort_custom(func(a, b): return a.pos.distance_to(gate) > b.pos.distance_to(gate))
			var far: Vector2 = free[0].pos
			var out := (far - gate).normalized()
			var behind := far + out * 75.0
			# Around the animals instead of through them.
			if (g.dog - far).dot(out) < 20.0:
				var side := out.orthogonal() * (1.0 if (g.dog - far).dot(out.orthogonal()) > 0.0 else -1.0)
				behind = far + side * 170.0 + out * 60.0
			g.goal = behind.clamp(Herding.FIELD.position, Herding.FIELD.end)
		g.advance(STEP)
	return g

func herding() -> void:
	for level in Herding.LEVELS:
		for species in Herding.KINDS:
			var stars := [0, 0, 0, 0]
			var times: Array = []
			for i in range(16):
				var g = play_herd(level, species, i)
				stars[g.stars()] += 1
				times.append(g.seconds)
			times.sort()
			print("  Hüten %s %s: %.0f/%.0f/%.0f s, Sterne %s" % [level, species, times[4], times[8], times[12], stars])
			verify(stars[2] + stars[3] >= 12, "The herd can be brought home: %s %s %s" % [level, species, stars])
	var g = Herding.new()
	g.setup("normal", "schaf", 4)
	for i in range(600): g.advance(STEP)
	verify(g.at_home() == 0, "Without the dog nobody goes home")
	verify(g.herd.all(func(a): return Herding.FIELD.grow(1).has_point(a.pos)), "Animals stay on the meadow")
	for i in range(12000): g.advance(STEP)
	verify(g.ended and g.stars() == 0 and g.goods(1.0).is_empty(), "Doing nothing brings nothing")
	for angle in range(0, 360, 10):
		var p := Herding.PEN + Vector2.from_angle(deg_to_rad(angle)) * Herding.PEN_SIZE * 1.3
		var q: Vector2 = g._move(p, p.lerp(Herding.PEN, 0.35), true)
		verify(Herding.ring(q) >= 1.0 or Herding.in_gate(q), "Only the gate leads into the pen: %d" % angle)

# -------------------------------------------------------------- festival

func festival() -> void:
	for level in Festival.LEVELS:
		for i in range(60):
			var g = Festival.new()
			g.setup(level, i)
			verify(g.wishes.size() == int(Festival.LEVELS[level].wishes) and g.wishes.all(func(w): return Festival.wish_text(w) != ""), "Enough wishes: %s %d %d" % [level, i, g.wishes.size()])
			verify(not g.open() and g.tries == 0, "An empty square cannot be opened")
			for t in g.things: g.place(t, g.solution[t])
			verify(g.open() and g.stars() == 3, "Every puzzle can be solved: %s %d" % [level, i])
	var lucky := 0
	for i in range(200):
		var g = Festival.new()
		g.setup("leicht", i)
		for k in range(g.things.size()): g.place(g.things[k], Vector2i(k % 4, k / 4))
		lucky += int(g.open())
	verify(lucky <= 10, "Placing blindly rarely fits: %d" % lucky)
	var g = Festival.new()
	g.setup("normal", 1)
	var a: String = g.things[0]
	var b: String = g.things[1]
	g.place(a, Vector2i(0, 0))
	g.place(b, Vector2i(1, 0))
	g.place(a, Vector2i(1, 0))
	verify(g.placed[a] == Vector2i(1, 0) and g.placed[b] == Vector2i(0, 0), "Things change places")
	g.put_back(a)
	verify(not g.placed.has(a), "Things can be taken back")

# --------------------------------------------------------------- rewards

func village(level: int) -> Variant:
	var v = Model.new()
	v.xp = Model.xp_for_level(level)
	return v

func rewards() -> void:
	var v = village(5)
	verify(Progress.minigame_issue(v, "schuerfen") == "Braucht: Bergwerk.", "Game needs its building")
	verify("oder" in Progress.minigame_issue(v, "hueten"), "Any animal building will do")
	v.insert(Vector2i(20, 12), "Bergwerk")
	verify(Progress.minigame_issue(v, "schuerfen") == "", "Game is open with its building")
	verify(Progress.growth(v, 1, "leicht") < Progress.growth(v, 1, "normal") and Progress.growth(v, 1, "normal") < Progress.growth(v, 1, "schwer"), "Hard pays more")
	verify(Progress.growth(v, 3, "normal") > Progress.growth(v, 1, "normal") and Progress.growth(village(30), 1, "normal") > 2.0 * Progress.growth(v, 1, "normal"), "Pay grows with village and building")
	var room: int = v.capacity("erz") - int(v.resources.erz)
	var pay: Dictionary = Progress.pay(v, {"erz": room + 10})
	verify(pay.stored.erz == room and pay.coins == 10 * int(Model.PRICES.erz), "What does not fit is sold: %s" % [pay])
	verify(Progress.game_end(v, "schuerfen", "Bergwerk", 3, 40) and not Progress.game_end(v, "schuerfen", "Bergwerk", 1, 20) and v.mini_best.schuerfen == 40, "Only better scores are records")
	verify(Progress.boost(v, "Bergwerk") == 1.25 and Progress.boost(v, "Schmiede") == 1.0, "Three stars speed up this building only")
	v.mini_best.rezepte = 6
	var w = Model.new()
	verify(w.restore(JSON.parse_string(JSON.stringify(v.serialize()))) and w.mini_best == {"schuerfen": 40, "rezepte": 6}, "Records and recipes are saved")
	v.insert(Vector2i(10, 12), "Rathaus")
	v.event = {}
	verify(Society.free_festival(v) and Society.event_active(v, "dorffest") and not Society.free_festival(v), "A perfect plan starts the real festival once")
	Progress.game_end(v, "dorffest", "Rathaus", 3, 3)
	verify(Progress.minigame_issue(v, "dorffest").begins_with("Wieder möglich"), "The next festival has to wait")

# ---------------------------------------------------------------- stages

func touch(at: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = root.get_final_transform() * at
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await process_frame

func tap(s, at: Vector2) -> void:
	for pressed in [true, false]: await touch(s.get_global_transform() * at, pressed)

func open(kind: String, building: String, level := "normal") -> Variant:
	var v = village(8)
	v.insert(Vector2i(20, 12), building)
	var s = STAGES[kind].new()
	s.setup(v, kind, {"tier": 2, "type": building}, {})
	root.add_child(s)
	s.set_process(false)
	await process_frame
	await process_frame
	var b: Button = s.level_buttons[level]
	for pressed in [true, false]: await touch(b.get_global_transform() * (b.size / 2), pressed)
	verify(s.game != null and s.level == level and not s.panel.visible, "Finger chooses the difficulty: " + kind)
	if s.game == null: s.start(level, 3)
	s.advance(0.05)
	return s

func result(s, kind: String, building: String) -> void:
	verify(s.panel.visible and s.village.minigames == 1, "Result is shown and counted: " + kind)
	s.close()
	verify(s.village.minigames == 1, "Closing the result pays nothing again: " + kind)
	s.free()

func stages() -> void:
	var s = await open("schuerfen", "Bergwerk")
	var below: Vector2 = s._centre(Vector2i(8, 1))
	await tap(s, below)
	for i in range(40): s.advance(STEP)
	verify(s.game.miner == Vector2i(8, 1), "Finger digs: %s" % s.game.miner)
	s.game.found = ["gold", "gold"]
	await tap(s, s.home_rect().get_center())
	for i in range(40): s.advance(STEP)
	verify(int(s.village.resources.gold) > 0, "Finds arrive in the store")
	result(s, "schuerfen", "Bergwerk")

	s = await open("backen", "Baeckerei", "leicht")
	for i in range(6000):
		if s.panel.visible: break
		var g = s.game
		var ready: Array = range(3).filter(func(k): return g.state(k) == "golden")
		if not ready.is_empty(): await tap(s, s.oven_rect(ready[0]).get_center())
		elif g.mixed(): await tap(s, s.BOWL)
		elif g.active > 0: await tap(s, s.shelf_rect(Baking.INGREDIENTS.find(g.steps()[g.bowl.size()])).get_center())
		s.advance(0.1)
	verify(int(s.village.resources.brot) > 0 and s.recipes() == 5, "Baking by finger pays bread and teaches a recipe")
	result(s, "backen", "Baeckerei")

	s = await open("schmieden", "Schmiede")
	for i in range(8000):
		if s.panel.visible: break
		var g = s.game
		if g.phase == "heat":
			if not g.blowing: await touch(s.get_global_transform() * Vector2(600, 400), true)
			elif g.heat > 0.74: await touch(s.get_global_transform() * Vector2(600, 400), false)
		elif g.phase == "strike":
			for n in g.notes: if n.hit == "" and absf(n.at - g.clock) < 0.02: await tap(s, Vector2(600, 400))
		s.advance(1.0 / 60.0)
	verify(int(s.village.resources.werkzeug) > 0 and Progress.boost(s.village, "Schmiede") == 1.25, "A masterpiece pays tools and zeal")
	result(s, "schmieden", "Schmiede")

	for building in ["Schafweide", "Ziegenstall", "Huehnerhof"]:
		s = await open("hueten", building)
		await tap(s, Vector2(500, 600))
		verify(s.game.goal.distance_to(Vector2(500, 600)) < 2.0, "The dog follows the finger")
		for a in s.game.herd: a.pos = Herding.PEN
		for i in range(10): s.advance(STEP)
		verify(int(s.village.resources[Herding.KINDS[s.species].good]) > 0, "The herd pays: " + building)
		result(s, "hueten", building)

	s = await open("dorffest", "Rathaus")
	s.village.event = {}
	for t in s.game.things:
		await tap(s, s.stock_rect(s.game.things.find(t)).get_center())
		await tap(s, s.cell_rect(s.game.solution[t]).get_center())
	verify(s.game.complete() and s.game.placed == s.game.solution, "Finger places everything: %s" % [s.game.placed])
	await tap(s, s.open_rect().get_center())
	for i in range(120): s.advance(STEP)
	verify(s.game.solved and Society.event_active(s.village, "dorffest"), "The festival begins")
	result(s, "dorffest", "Rathaus")

## The zeal after three stars is felt in every building with a game.
func zeal() -> void:
	for kind in Content.MINIGAMES:
		if not Content.MINIGAMES[kind].has("crew"): continue
		for b in Content.MINIGAMES[kind].buildings:
			if b in ["Angler", "Bergwerk"]: continue  # work through residents' trips
			# A real woodling goes to work; then one step without and one with zeal.
			var v = village(12)
			v.insert(Vector2i(14, 12), "Haus")
			v.insert(Vector2i(20, 12), b)
			v.resources.nahrung = 100
			for k in Model.DEFS[b].input: v.resources[k] = 50
			var hut: Dictionary = v.buildings[Vector2i(20, 12)]
			var turns := 0
			while not (hut.crew > 0 and hut.working and hut.progress > 0.0 and hut.progress < 0.9) and turns < 3000:
				v.tick(0.1)
				turns += 1
			var done: Array = []
			for fast in [false, true]:
				if fast: v.mini_boost[b] = 3600.0
				var before: float = hut.progress
				v.tick(0.1)
				done.append(hut.progress - before)
			verify(done[0] > 0.0 and absf(done[1] / maxf(done[0], 0.0001) - 1.25) < 0.01, "Zeal speeds up %s: %s" % [b, done])
