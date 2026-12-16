extends SceneTree
## Fishing game: played without a mouse by players of different skill, then
## rewards, fish book, bait, saving and the real stage with touch events.
const Model = preload("res://scripts/village.gd")
const Progress = preload("res://scripts/sim/progress.gd")
const Fishing = preload("res://scripts/sim/fishing.gd")
const Content = preload("res://scripts/data/content.gd")
const Stage = preload("res://scripts/ui/fishing_stage.gd")
const STEP := 1.0 / 60.0
var checks := 0
var failures := 0

func verify(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func _initialize() -> void:
	tables()
	skill()
	mistakes()
	rewards()
	persistence()
	await stage()
	print("MOOSWINKEL ANGELN: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

func tables() -> void:
	for kind in Content.FISH:
		var d: Dictionary = Content.FISH[kind]
		verify(Model.INITIAL.has(d.good) and Model.PRICES.has(d.good) and d.cm[0] < d.cm[1], "Fish is complete: " + kind)
		verify(ResourceLoader.exists("res://assets/painted/mini/fisch_%s.png" % kind), "Fish has a picture: " + kind)
		verify(Content.BAITS.values().any(func(b): return kind in b.likes), "Some bait attracts it: " + kind)
	var seen := {}
	for season in range(4):
		verify(ResourceLoader.exists("res://assets/painted/mini/teich_%s.png" % Content.TREE_SEASONS[season]), "Pond picture for season %d" % season)
		for night in [false, true]:
			var kinds: Array = Fishing.present(season, night)
			verify(kinds.size() >= 3, "Enough species bite in season %d" % season)
			for k in kinds: seen[k] = true
	verify(seen.size() == 8, "Every species can be caught some time")
	verify("aal" in Fishing.present(1, true) and not "aal" in Fishing.present(1, false), "Eels bite at night only")
	for level in Fishing.LEVELS: verify(float(Fishing.LEVELS[level].bite) >= 0.3 and float(Fishing.LEVELS[level].grace) >= 0.3, "No reaction below 0.3 s: " + level)

## Plays one round. delay: reaction time, limit: lets go above this
## tension, heed: lets go while the fish runs. Returns [game, seconds].
func play(level: String, seed_value: int, delay: float, limit: float, heed: bool, season := 1, night := false) -> Array:
	var g = Fishing.new()
	g.setup(level, "wurm", season, night, seed_value)
	var seconds := 0.0
	var seen: Array = []  # what the player sees now happened `delay` ago
	while g.phase != "end" and seconds < 600.0:
		seen.append([g.phase, g.tension, g.running])
		var past: Array = seen[maxi(0, seen.size() - 1 - int(delay / STEP))]
		match g.phase:
			"aim":
				var goal: Dictionary = g.fish[0]
				g.cast(goal.pos + Vector2(55, 0))
			"bite":
				if past[0] == "bite": g.press()
			"fight":
				if past[0] == "fight":
					if past[1] > limit or (heed and past[2]): g.release()
					elif past[1] < limit - 0.15: g.press()
			"landed", "lost": g.press()
		g.advance(STEP)
		seconds += STEP
	return [g, seconds]

func skill() -> void:
	for level in Fishing.LEVELS:
		var landed := {"careful": 0, "sloppy": 0, "greedy": 0}
		var time := 0.0
		var rounds := 60
		for i in range(rounds):
			var good := play(level, i, 0.3, 0.7, true, i % 4, i % 2 == 0)
			verify(good[0].phase == "end" and good[0].baits == 0, "A round always comes to its end: %s %d" % [level, i])
			landed.careful += good[0].catches.size()
			time += good[1]
			landed.sloppy += play(level, i, 0.65, 0.8, false, i % 4, i % 2 == 0)[0].catches.size()
			landed.greedy += play(level, i, 0.3, 9.0, false, i % 4, i % 2 == 0)[0].catches.size()
		print("  %s: aufmerksam %d von %d, nachlässig %d, nur gezogen %d, %.0f s je Runde" % [level, landed.careful, rounds * 3, landed.sloppy, landed.greedy, time / rounds])
		verify(landed.careful >= rounds * 3 * 0.9, "Careful play lands the fish: %s %s" % [level, landed])
		if level == "leicht": verify(landed.sloppy >= rounds * 3 * 0.9, "Easy forgives mistakes: %s" % [landed])
		else: verify(landed.greedy <= landed.careful * 0.4, "Only pulling tears the line: %s %s" % [level, landed])
		verify(time / rounds > 25.0 and time / rounds < 180.0, "A round takes one to three minutes at most: %s" % level)

func wait_for(g, phase: String) -> bool:
	for i in range(6000):
		if g.phase == phase: return true
		g.advance(STEP)
	return false

func mistakes() -> void:
	var g = Fishing.new()
	g.setup("normal", "wurm", 1, false, 5)
	g.advance(3.0)
	verify(g.phase == "aim" and g.baits == 3, "Nothing is lost before the cast")
	g.cast(Vector2(-900, -900))
	verify(Fishing.in_water(g.target), "Every cast lands in the water")
	verify(wait_for(g, "wait"), "The bait lands")
	g.press()
	verify(g.phase == "aim" and g.baits == 3, "Reeling in an untouched bait is free")
	g.cast(Vector2(600, 400))
	for i in range(6000):
		if g.nibbles > 0: break
		g.advance(STEP)
	g.press()
	verify(g.phase == "aim" and g.baits == 3 and g.catches.is_empty(), "Striking too early scares the fish but keeps the bait")
	g.cast(Vector2(600, 400))
	verify(wait_for(g, "lost") and g.baits == 2, "Missing the bite costs the bait")
	verify(wait_for(g, "aim"), "After a loss the next cast follows by itself")
	g.cast(Vector2(600, 400))
	verify(wait_for(g, "bite"), "The next fish bites")
	g.press()
	g.release()
	verify(wait_for(g, "lost") and g.baits == 1, "A slack line loses the fish")
	var easy = Fishing.new()
	easy.setup("leicht", "wurm", 1, false, 5)
	easy.cast(Vector2(600, 400))
	verify(wait_for(easy, "bite"), "Easy: the fish bites")
	for i in range(3000): easy.advance(STEP)
	verify(easy.phase == "bite", "Easy: the fish waits for the player")
	easy.press()
	easy.release()
	for i in range(3000): easy.advance(STEP)
	verify(easy.phase == "fight", "Easy: a slack line loses nothing")
	# The right bait attracts its fish.
	var counts := {}
	for bait in ["wurm", "fisch"]:
		counts[bait] = 0
		for i in range(80):
			var p = Fishing.new()
			p.setup("normal", bait, 3, false, i)
			for f in p.fish: if f.kind == "hecht": counts[bait] += 1
	verify(counts.fisch > counts.wurm * 2, "Small fish attract pike: %s" % [counts])

func village(level: int) -> Variant:
	var v = Model.new()
	v.xp = Model.xp_for_level(level)
	v.insert(Vector2i(20, 12), "Angler")
	return v

func rewards() -> void:
	var small := {"kind": "barsch", "cm": 20, "part": 0.1}
	var large := {"kind": "barsch", "cm": 45, "part": 0.9}
	var v = village(5)
	verify(Progress.fish_goods(v, small, "normal", 1).fisch < Progress.fish_goods(v, large, "normal", 1).fisch, "Large fish bring more")
	verify(Progress.fish_goods(v, large, "leicht", 1).fisch < Progress.fish_goods(v, large, "schwer", 1).fisch, "Hard pays more")
	verify(Progress.fish_goods(v, large, "normal", 1).fisch < Progress.fish_goods(v, large, "normal", 3).fisch, "A larger hut pays more")
	verify(Progress.fish_goods(v, large, "normal", 1).fisch * 2 < Progress.fish_goods(village(30), large, "normal", 1).fisch, "A large village earns more")
	var pay: Dictionary = Progress.fishing_catch(v, large, "normal", 1)
	verify(pay.first and pay.record and pay.stored.fisch > 0 and v.resources.fisch == pay.stored.fisch and v.fish_book.barsch == [1, 45], "Catch is stored and entered: %s" % [pay])
	pay = Progress.fishing_catch(v, small, "normal", 1)
	verify(not pay.first and not pay.record and v.fish_book.barsch == [2, 45], "A smaller fish is no record")
	v.resources.fisch = v.capacity("fisch")
	var coins: int = v.resources.muenzen
	pay = Progress.fishing_catch(v, large, "normal", 1)
	verify(pay.stored.fisch == 0 and pay.coins > 0 and v.resources.muenzen == coins + pay.coins, "With a full store the fish is sold")
	verify(Progress.fishing_bait(v, "wurm"), "Worms are free")
	v.resources.brot = 0
	verify(not Progress.fishing_bait(v, "brot"), "No bread, no bread bait")
	v.resources.brot = 1
	verify(Progress.fishing_bait(v, "brot") and v.resources.brot == 0, "Bread bait costs one bread")
	Progress.game_end(v, "angeln", "Angler", 2, 2)
	verify(Progress.boost(v, "Angler") == 1.0 and v.minigames == 1, "Two stars give no zeal")
	Progress.game_end(v, "angeln", "Angler", 3, 3)
	verify(Progress.boost(v, "Angler") == 1.25 and Progress.boost(v, "Bergwerk") == 1.0, "Three stars speed up the huts")
	Progress.step(v, 3601.0)
	verify(Progress.boost(v, "Angler") == 1.0, "Zeal ends after an hour")
	verify(Progress.minigame_issue(v, "angeln") == "", "Fishing has no pause")

func persistence() -> void:
	var v = village(8)
	Progress.fishing_catch(v, {"kind": "karpfen", "cm": 70, "part": 0.5}, "normal", 1)
	Progress.game_end(v, "angeln", "Angler", 3, 3)
	var data: Dictionary = JSON.parse_string(JSON.stringify(v.serialize()))
	var w = Model.new()
	verify(w.restore(data) and w.fish_book == {"karpfen": [1, 70]} and w.mini_boost.Angler == 3600.0, "Fish book and zeal are saved")
	data.progress.fish_book = {"karpfen": [1, 9000], "barsch": "x", "drache": [1, 5], "aal": [2, 60]}
	data.progress.boost = {"Angler": 1e9, "Haus": 5}
	var x = Model.new()
	verify(x.restore(data) and x.fish_book == {"aal": [2, 60]} and x.mini_boost.is_empty(), "Broken entries are dropped, the village still loads")
	data.progress.erase("fish_book")
	data.progress.erase("boost")
	var y = Model.new()
	verify(y.restore(data) and y.fish_book.is_empty(), "Saves from before the fish book load")

func touch(at: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = root.get_final_transform() * at
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await process_frame

## The real stage: chosen, cast and struck with touch events only.
func stage() -> void:
	var v = village(6)
	var s = Stage.new()
	s.setup(v, "angeln", {"tier": 2}, {})
	root.add_child(s)
	s.set_process(false)
	await process_frame
	await process_frame
	var button: Button = s.level_buttons.normal
	for pressed in [true, false]: await touch(button.get_global_transform() * (button.size / 2), pressed)
	verify(s.game != null and s.level == "normal" and not s.panel.visible, "Finger chooses the difficulty")
	if s.game == null: s.start("normal", 3)
	var from: Vector2 = s.get_global_transform() * Vector2(668, 420)
	await touch(from, true)
	verify(s.pulling, "Finger holds the rod")
	await touch(from, false)
	verify(s.game.phase == "aim" and s.message_left > 0.0, "A tap does not cast but explains")
	await touch(from, true)
	var drag := InputEventScreenDrag.new()
	drag.position = s.get_global_transform() * Vector2(620, 520)
	drag.relative = drag.position - from
	var released := drag.position
	drag.position = root.get_final_transform() * released
	drag.relative = root.get_final_transform().basis_xform(drag.relative)
	Input.parse_input_event(drag)
	Input.flush_buffered_events()
	await process_frame
	var goal: Vector2 = s.aim()
	verify(goal.x > 700.0 and goal.y < 600.0 and Fishing.in_water(goal), "Pulling back left aims right and far: %s" % goal)
	await touch(released, false)
	verify(s.game.phase == "fly" and s.game.target.distance_to(goal) < 1.0, "Letting go casts to the shown place")
	s.pull_from = Vector2(668, 500)
	s.pull_to = Vector2(720, 400)
	verify(s.aim().x > 700.0, "Pulling towards the water points there")
	for i in range(6000):
		if s.game.phase == "bite": break
		s.advance(STEP)
	verify(s.game.phase == "bite", "A fish bites on the stage")
	await touch(from, true)
	verify(s.game.phase == "fight" and s.game.holding, "Finger strikes and holds")
	await touch(from, false)
	verify(not s.game.holding, "Lifting the finger lets go")
	for i in range(6000):
		if s.game.phase != "fight": break
		if s.game.tension > 0.65 or s.game.running: s.game.release()
		elif s.game.tension < 0.5: s.game.press()
		s.advance(STEP)
	verify(s.game.phase == "landed" and s.haul.size() == 1 and v.fish_book.size() == 1, "The fish is landed and paid at once")
	var closed: Array = []
	s.closed.connect(func(): closed.append(true))
	s.close()
	verify(closed.size() == 1 and v.minigames == 1, "Leaving early keeps the catch")
	s.free()
