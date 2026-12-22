extends SceneTree
## Storyline and tips: every part of the story has a goal that can be
## reached, a text, and tips that say what to do next.
const Model = preload("res://scripts/village.gd")
const Guide = preload("res://scripts/sim/guide.gd")
const Storyline = preload("res://scripts/data/storyline.gd")
var checks := 0
var failures := 0

func verify(ok: bool, text: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(text)

func _initialize() -> void:
	var total := Model.QUESTS.size() + Storyline.STEPS.size()
	verify(Storyline.TEXTS.size() == total and Storyline.TUTORIAL.size() == 3, "A text for each of the %d parts" % total)
	verify(Storyline.CHAPTERS[0].from == 0 and Storyline.CHAPTERS[-1].from < total, "Chapters lie inside the story")
	for i in range(Storyline.STEPS.size()):
		var s: Dictionary = Storyline.STEPS[i]
		verify(s.has("title") and s.has("hint") and int(s.coins) > 0 and int(s.xp) > 0 and int(s.goal) > 0, "Step %d is complete" % i)
		if s.has("kind"):
			verify(Model.DEFS.has(s.kind), "Step %d builds something that exists" % i)
		if s.has("product"): verify(Model.DEFS.values().any(func(d): return d.get("output", {}).has(s.product)), "Step %d: %s can be made" % [i, s.get("product", "")])
		if s.has("expansion"): verify(int(s.expansion) <= Model.AREAS.size(), "Step %d: the land exists" % i)
	# A new village: every part has a task line and tips, and none of them is broken.
	var v = Model.new()
	v.seed()
	verify(v.tutorial == 0 and v.story == 0 and v.story_seen == -1, "A new village starts with the first steps")
	for i in range(total + 1):
		v.quest = mini(i, Model.QUESTS.size())
		v.story = maxi(0, i - Model.QUESTS.size())
		for rich in [false, true]:
			for k in v.resources: v.resources[k] = 500 if rich else 0
			v.xp = Model.xp_for_level(30 if rich else 1)
			var tips: Array = Guide.tips(v)
			verify(Guide.index(v) == i and not Guide.task(v).is_empty() and not Guide.story(v).is_empty(), "Part %d has a task and a text" % i)
			verify(tips.size() >= 2 and tips.all(func(t): return t is String and t.length() > 20 and not "%" in t), "Part %d has tips (%s)" % [i, tips])
			if i < total and not rich: verify(tips[0].contains("Dorfstufe") or tips[0].contains("fehl") or tips[0].contains("bekommst du hier") or tips[0].contains("bauen") or tips[0].contains("Ackerbeet") or tips[0].contains("wartet") or tips[0].contains("erntest"), "Part %d: the first tip names the next step: %s" % [i, tips[0]])
	verify(Guide.chapter(v)[0] == Storyline.CHAPTERS.size() and Guide.goal(v).is_empty(), "After the last part the story is told")
	# Blockers come first.
	v.quest = 0
	v.story = 0
	v.speed = 0
	verify(Guide.tips(v)[0].contains("pausiert"), "A paused game is the first tip")
	v.speed = 1
	v.hungry = true
	verify(Guide.tips(v)[0].contains("Nahrung"), "Hunger is the first tip")
	v.hungry = false
	# The story goes on after the introduction, pays, and is saved.
	v = Model.new()
	v.seed()
	v.quest = Model.QUESTS.size()
	v.xp = Model.xp_for_level(3)
	for k in v.resources: v.resources[k] = 200
	var coins: int = v.resources.muenzen
	v.check_quests()
	verify(v.story == 0 and v.resources.muenzen == coins, "Nothing is paid before the goal is reached")
	var before: Array = Guide.progress(v)
	verify(v.place(Vector2i(18, 14), "Lager"), "The barn of the first step stands")
	verify(v.story == 1 and v.resources.muenzen >= coins - int(Model.DEFS.Lager.cost.get("muenzen", 0)) + int(Storyline.STEPS[0].coins), "The step pays and the next one starts")
	for k in v.resources: v.resources[k] = 0  # no village wish may pay in between
	v.check_quests()
	coins = v.resources.muenzen
	v.check_quests()
	verify(v.story == 1 and v.resources.muenzen == coins, "It pays only once")
	verify(Guide.progress(v) != before and Guide.goal(v).kind == "HausHolz", "Progress is noticed")
	v.story_seen = Guide.index(v)
	v.tutorial = 3
	var copy = Model.new()
	verify(copy.restore(JSON.parse_string(JSON.stringify(v.serialize()))) and copy.story == 1 and copy.story_seen == v.story_seen and copy.tutorial == 3, "The place in the story is saved")
	var old: Dictionary = JSON.parse_string(JSON.stringify(v.serialize()))
	for k in ["story", "story_seen", "tutorial"]: old.erase(k)
	copy = Model.new()
	verify(copy.restore(old) and copy.story == 0 and copy.story_seen == -1 and copy.tutorial == 3, "An older save starts the story without the first steps")
	old.story = 999
	copy = Model.new()
	verify(copy.restore(old) and copy.story == 0, "A broken number does no harm")
	print("MOOSWINKEL LEITFADEN: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
