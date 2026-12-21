extends SceneTree
## Living neighbours: the stories of the elders, what villagers remember, and
## visitors in the own village.
const Model = preload("res://scripts/village.gd")
const Content = preload("res://scripts/data/content.gd")
const Data = preload("res://scripts/data/stories.gd")
const Stories = preload("res://scripts/sim/stories.gd")
const Neighbors = preload("res://scripts/sim/neighbors.gd")
const Visits = preload("res://scripts/sim/visits.gd")
const Walkers = preload("res://scripts/sim/walkers.gd")
const Feasts = preload("res://scripts/sim/feasts.gd")
const Progress = preload("res://scripts/sim/progress.gd")
const DAY := 240.0
var checks := 0
var failures := 0

func verify(ok: bool, text: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(text)

func town(friends := 2):
	var v = Model.new()
	v.seed()
	v.xp = Model.xp_for_level(8)
	v.quest = Model.QUESTS.size()
	for k in v.resources: v.resources[k] = 60
	v.resources.muenzen = 5000
	for at in [[Vector2i(7, 13), "Haus"], [Vector2i(17, 13), "Haus"], [Vector2i(17, 10), "Baeckerei"]]: v.place(at[0], at[1])
	for n in Content.NEIGHBORS: v.relations[n.key] = 40 * friends * friends
	return v

func run_for(v, seconds: float) -> void:
	for i in range(int(seconds * 10.0)): v.tick(0.1)

func again(v):
	var copy = Model.new()
	verify(copy.restore(JSON.parse_string(JSON.stringify(v.serialize()))), "The village loads")
	return copy

func _initialize() -> void:
	texts()
	chapters()
	solvable()
	places()
	memory()
	visitors()
	saves()
	print("MOOSWINKEL NACHBARN: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func texts() -> void:
	for n in Content.NEIGHBORS:
		verify(Data.CHAPTERS[n.key].size() == 5, "%s: five chapters" % n.key)
		var lines: Array = Content.NEIGHBOR_VILLAGES[n.key].talk + Data.TALK[n.key]
		verify(lines.size() == 12 and Data.NEWS[n.key].size() == 3, "%s: twelve sentences" % n.key)
		for line in lines: verify(line.length() <= 130 and not line.contains("%"), "Fits the notice: " + line)
		for c in Data.CHAPTERS[n.key]:
			verify(c.thanks != "" and not c.tasks.is_empty(), "Chapter is complete")
			for t in c.tasks:
				verify(t[0] in ["bringen", "minispiel", "bauen", "suchen", "brief"] and (c.say + t[3]).length() < 420, "Task is known and its words fit: " + t[3])
				match t[0]:
					"bringen": verify(Model.PRICES.has(t[1]) or t[1] == "nahrung", "Good exists: " + t[1])
					"minispiel": verify(Content.MINIGAMES.has(t[1]), "Game exists: " + t[1])
					"bauen": verify(Model.DEFS[t[1]].category == "Natur" or Model.DEFS[t[1]].size == Vector2i.ONE, "Decoration exists: " + t[1])
					"brief": verify(t[1] != n.key and Data.CHAPTERS.has(t[1]), "Letter goes elsewhere")
			var last: Array = c.tasks[-1]
			verify(last[0] in ["suchen", "brief"] or last[0] == "bringen" and last[1] in ["holz", "stein", "nahrung"], "The last task is always possible: %s" % [last])
		verify(Model.DEFS[Stories.souvenir(n.key)].story == n.key, "%s has a keepsake" % n.key)

## Does the open task of a village the way a player would.
func do_task(v, key: String) -> void:
	var t := Stories.open(v, key)
	match t.kind:
		"bringen": v.resources[t.key] = maxi(int(v.resources[t.key]), int(t.goal))
		"minispiel":
			if t.key == "angeln": for i in range(3): Progress.fishing_catch(v, {"kind": "karpfen" if Content.FISH.has("karpfen") else Content.FISH.keys()[0], "cm": 20, "part": 0.2}, "leicht", 1)
			else:
				Progress.game_end(v, t.key, Content.MINIGAMES[t.key].buildings[0], 1, 1)
				verify(not Stories.ready(v, key), "One star is not enough")
				Progress.game_end(v, t.key, Content.MINIGAMES[t.key].buildings[0], 2, 1)
		"bauen":
			for k in v.resources: v.resources[k] = maxi(int(v.resources[k]), 60)
			var left := int(t.goal)
			for y in range(3, 22):
				for x in range(3, 28):
					if left > 0 and v.can_place(Vector2i(x, y), t.key) and v.place(Vector2i(x, y), t.key): left -= 1
		"suchen": Stories.found(v, key)
		"brief":
			verify(not Stories.letter(v, "nirgendwo"), "Only the right village takes the letter")
			verify(Stories.letter(v, t.key) and not Stories.letter(v, t.key), "The letter is delivered once")

func chapters() -> void:
	var v = town(0)
	v.xp = Model.xp_for_level(20)
	var kinds := {}
	for n in Content.NEIGHBORS:
		var key: String = n.key
		verify(not Stories.waiting(v, key), "Strangers hear no story")
		verify(not v.place(Vector2i(3, 3), Stories.souvenir(key)) and v.placement_issue(Vector2i(3, 3), Stories.souvenir(key)).contains("Andenken"), "No keepsake before the end")
		for i in range(5):
			v.relations[key] = 40 * (i + 1) * (i + 1)
			verify(Stories.waiting(v, key) and Stories.say(v, key) != "", "%s: chapter %d waits" % [key, i + 1])
			Stories.begin(v, key)
			kinds[Stories.open(v, key).kind] = true
			if not Stories.open(v, key).kind == "bringen":
				verify(not Stories.ready(v, key) and Stories.finish(v, key) == "", "Nothing for nothing")
			v = again(v)
			verify(not Stories.open(v, key).is_empty(), "The task is kept")
			do_task(v, key)
			var before: int = v.resources.muenzen
			verify(Stories.ready(v, key), "%s %d: done (%s)" % [key, i + 1, Stories.task_text(v, key)])
			verify(Stories.finish(v, key) != "" and v.resources.muenzen > before and int(Stories.row(v, key).done) == i + 1, "Thanks and reward: %s %d %s" % [key, i, Stories.row(v, key)])
			verify(Stories.finish(v, key) == "", "Rewarded once")
		verify(Stories.over(v, key) and not Stories.waiting(v, key), "The story is told")
		var free := Vector2i(-1, -1)
		for x in range(3, 28): if v.can_place(Vector2i(x, 20), "Bank"): free = Vector2i(x, 20)
		verify(v.place(free, Stories.souvenir(key)) and not v.place(free + Vector2i(0, 1), Stories.souvenir(key)), "The keepsake stands once")
	verify(kinds.size() >= 4, "Different kinds of tasks: %s" % [kinds.keys()])

## No village, however small, gets a task it cannot do.
func solvable() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var plain := ["Haus", "Feld", "Angler", "Baeckerei", "Muehle", "Ziegenstall", "Kaeserei", "Bergwerk", "Imkerei", "Kochhaus", "Gasthaus", "Schafweide", "Glashuette", "Saegewerk", "Beeren"]
	var bad := 0
	for i in range(1000):
		var v = Model.new()
		v.xp = Model.xp_for_level(rng.randi_range(1, 25))
		v.elapsed = rng.randf_range(0, 12) * DAY
		for k in range(rng.randi_range(1, 6)):
			var kind: String = plain[rng.randi_range(0, plain.size() - 1)]
			if Model.DEFS.has(kind): v.insert(Vector2i(2 + k * 4, 8), kind)
		var key: String = Content.NEIGHBORS[i % 6].key
		v.relations[key] = 1000
		Stories.row(v, key).done = i / 6 % 5
		var list := Stories.choices(v, key)
		if list.is_empty():
			bad += 1
			continue
		Stories.begin(v, key)
		for n in range(3):
			var t := Stories.open(v, key)
			var games: bool = t.kind == "minispiel" and not Content.MINIGAMES[t.key].buildings.any(func(b): return v.count(b) > 0)
			if games or t.kind == "bringen" and (int(t.goal) > v.capacity(t.key) or not Stories.Favors.reachable(v).has(t.key)): bad += 1
			Stories.swap(v, key)
	verify(bad == 0, "No unsolvable tasks in 1000 villages: %d" % bad)

## Same faces on every visit, a findable thing, a sign over the elder.
func places() -> void:
	var v = town(1)
	for n in Content.NEIGHBORS:
		var first: Array = []
		for round in range(2):
			var m = Model.new()
			Neighbors.build(m, n.key, v)
			Stories.arrive(v, n.key, m)
			var faces: Array = m.residents.map(func(r): return [r.face, r.variant])
			faces.sort()
			if round == 0: first = faces
			else: verify(first == faces, "%s: everybody looks the same again" % n.key)
			var known := {}
			for f in faces: known[f[0]] = true
			verify(known.size() == faces.size(), "Nobody shares a face")
			verify(m.favors.size() == 1 and m.favors[0].kind == "geschichte", "The elder waits")
			if round == 1:
				v.stories[n.key].task = {"which": 0, "kind": "suchen", "key": "Hut", "goal": 1, "done": 0, "since": 0}
				Stories.mark(v, n.key, m)
				var c: Array = m.favors[0].cell
				verify(m.walkable(Vector2i(c[0], c[1])) and not m.occupied.has(Vector2i(c[0], c[1])), "%s: the lost thing lies on free ground" % n.key)

func memory() -> void:
	var v = town(1)
	var m = Model.new()
	Stories.arrive(v, "rebenau", m)
	var last := ""
	for i in range(60):
		var line := Stories.chat(v, "rebenau", 7)
		verify(line != last and line != "", "Nobody says the same twice in a row")
		last = line
	v.elapsed += DAY
	Stories.arrive(v, "rebenau", m)
	verify(Stories.chat(v, "rebenau", 7) in Data.AGAIN, "They know the player again")
	verify(not Stories.chat(v, "rebenau", 7) in Data.AGAIN, "Said once per visit")
	v.elapsed += DAY * 8
	Stories.arrive(v, "rebenau", m)
	verify(Stories.chat(v, "rebenau", 7) in Data.LONG, "Long time no see")
	v.orders = [{"to": "rebenau", "good": "glas", "amount": 5, "given": 0, "until": 99, "why": 0}]
	Neighbors.deliver(v, v.orders[0])
	v = again(v)
	Stories.arrive(v, "rebenau", m)
	var said: Array = range(6).map(func(f): return Stories.chat(v, "rebenau", 20 + f))
	verify(said.any(func(s): return s.contains("Glas")), "They talk about the delivery: %s" % [said])

func visitors() -> void:
	verify(Visits.invite(town(1), 3).is_empty(), "Only friends come")
	var wants := {}
	for salt in range(24):
		var v = town()
		v.elapsed = 2 * DAY + 40.0
		v.last_day = 2
		v.visit_day = 2
		var w := Visits.invite(v, salt)
		verify(not w.is_empty(), "A visitor comes")
		if w.is_empty(): continue
		var start := Vector2(w.x, w.y)
		run_for(v, 45.0)
		verify(Vector2(w.x, w.y).distance_to(start) > 2.0 and v.walkable(Walkers.cell(w)), "The visitor walks about")
		wants[w.want] = true
		if salt % 4 == 0:
			v = again(v)
			verify(Visits.list(v).size() == 1, "The visitor is saved")
			w = Visits.list(v)[0]
		var liked: int = v.relations[w.from]
		var coins: int = v.resources.muenzen
		var words := Visits.talk(v, w)
		verify(words != "" and not words.contains("%"), "Words: " + words)
		if w.want == "kauf":
			var store: int = v.resources[w.good]
			verify(not w.done and Visits.sell(v, w) and v.resources[w.good] == store - w.amount and v.resources.muenzen == coins + Visits.price(v, w), "The visitor buys")
			verify(not Visits.sell(v, w), "Once")
		verify(w.done and v.relations[w.from] == liked + 5, "The matter is settled")
		Visits.talk(v, w)
		verify(v.relations[w.from] == liked + 5, "Talking again brings nothing")
		# Walled in, or simply on the way home: the visitor always leaves.
		if salt % 3 == 0:
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
				if v.can_place(Walkers.cell(w) + d, "Blumenbeet"): v.insert(Walkers.cell(w) + d, "Blumenbeet")
		run_for(v, 175.0)
		verify(Visits.list(v).all(func(o): return o.id != w.id), "The visitor has gone home")
	verify(wants.size() == 4, "All kinds of visitors: %s" % [wants.keys()])
	# Two on feast days, dancing in the evening, never in the way of the others.
	var v = town()
	v.elapsed = 4 * DAY
	v.last_day = 4
	v.visit_day = 3
	Feasts.day_begin(v)
	v.tick(0.1)
	var people: int = v.residents.size()
	run_for(v, 40.0)
	verify(Visits.list(v).size() == 2, "Two guests at the feast: %d" % Visits.list(v).size())
	run_for(v, 95.0)
	verify(Visits.list(v).any(func(w): return w.anim in ["dance", "clap"]), "They dance")
	run_for(v, 110.0)
	verify(Visits.list(v).is_empty() and v.residents.size() == people, "And leave: %s, %d of %d" % [Visits.list(v), v.residents.size(), people])
	var most := 0
	for i in range(int(DAY * 6)):
		v.tick(1.0)
		most = maxi(most, Visits.list(v).size())
	verify(most in [1, 2], "Never more than two: %d" % most)

func saves() -> void:
	var v = town()
	var data: Dictionary = v.serialize()
	for k in ["stories", "walkers", "visit_day"]: data.erase(k)
	var copy = Model.new()
	verify(copy.restore(data) and copy.stories.is_empty() and copy.walkers.is_empty(), "Older saves load")
	for bad in ["x", 3, [1, {}], {"stories": {"rebenau": 4, "nix": {}, "hochalm": {"done": NAN, "task": {"which": 99}}}, "met": {"hochalm": {"said": {"a": 1}, "good": "quatsch"}, "x": 1}}]:
		data.stories = bad
		data.walkers = bad if bad is Array else [{"walker": "besuch", "id": 1, "x": 3, "y": 3, "facing": 0, "variant": 0, "wait": 0}, {"walker": "kind", "id": 900, "x": NAN}, {"walker": "besuch", "id": 901, "x": 12, "y": 9, "facing": 0, "variant": 99, "wait": 1, "from": "nix"}]
		data.visit_day = "x"
		verify(copy.restore(data) and copy.walkers.is_empty(), "Nonsense is left out")
		run_for(copy, 2.0)
