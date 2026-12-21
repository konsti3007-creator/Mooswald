extends RefCounted
## The stories of the six elders and what the neighbours remember (pure model).
##
## One chapter per heart of friendship: talk, task, thanks. No time limit, one
## open task per village. Texts and tasks: data/stories.gd.
## Interface:
##   waiting(v, key)      the elder has something to tell
##   say(v, key)          words for the window, open task included
##   begin / swap         take the task / ask for another one
##   progress(v, key)     [have, goal]; finish(v, key) hands over and thanks
##   note, found, letter  a mini-game won, a thing found, a letter delivered
##   arrive(v, key, m)    the player enters the village model `m`
##   chat(v, key, face)   a sentence of a villager who remembers the player
## State: v.stories[key] = {done, task}, v.met[key] = {visits, day, gap, good, said}

const Content = preload("res://scripts/data/content.gd")
const Data = preload("res://scripts/data/stories.gd")
const Favors = preload("res://scripts/sim/favors.gd")
const Neighbors = preload("res://scripts/sim/neighbors.gd")
const CHAPTERS := 5
const LONG_AGO := 6  # village days
const THINGS := ["suchen", "brief"]  # kinds whose progress is remembered in "done"

static func row(v, key: String) -> Dictionary:
	if not v.stories.has(key): v.stories[key] = {"done": 0, "task": {}}
	return v.stories[key]

static func chapter(v, key: String) -> Dictionary:
	return Data.CHAPTERS[key][mini(int(row(v, key).done), CHAPTERS - 1)]

static func over(v, key: String) -> bool:
	return int(row(v, key).done) >= CHAPTERS

static func open(v, key: String) -> Dictionary:
	return row(v, key).task

## The next chapter needs one more heart than chapters told.
static func waiting(v, key: String) -> bool:
	return not over(v, key) and (not open(v, key).is_empty() or Neighbors.friendship(v, key) > int(row(v, key).done))

# ------------------------------------------------------------- tasks

static func _possible(v, t: Array) -> bool:
	match t[0]:
		"bringen": return Favors.reachable(v).has(t[1]) and int(t[2]) <= v.capacity(t[1]) / 2
		"minispiel": return t[1] in Favors._options(v, {}, "minispiel")
		"bauen":
			var can := Favors.reachable(v)
			var d: Dictionary = v.DEFS[t[1]]
			return v.level() >= int(d.level) and d.cost.keys().all(func(g): return can.has(g))
	return true

## Numbers of the tasks of this chapter the village can do today.
static func choices(v, key: String) -> Array:
	var tasks: Array = chapter(v, key).tasks
	return range(tasks.size()).filter(func(i): return _possible(v, tasks[i]))

static func begin(v, key: String) -> void:
	if not over(v, key): _take(v, key, choices(v, key)[0])

## The next possible task of the chapter instead of the open one.
static func swap(v, key: String) -> void:
	var list := choices(v, key)
	if open(v, key).is_empty(): return
	_take(v, key, list[(list.find(int(open(v, key).which)) + 1) % list.size()])

static func _take(v, key: String, which: int) -> void:
	var t: Array = chapter(v, key).tasks[which]
	row(v, key).task = {"which": which, "kind": t[0], "key": t[1], "goal": t[2], "done": 0, "since": v.next_id}
	v.notice = "Angenommen: %s." % task_text(v, key)

static func progress(v, key: String) -> Array:
	var t := open(v, key)
	if t.is_empty(): return [0, 1]
	var have := int(t.done)
	if t.kind == "bringen": have = int(v.resources[t.key])
	elif t.kind == "bauen":
		have = 0
		for b in v.buildings.values(): if b.type == t.key and b.id >= int(t.since): have += 1
	return [mini(have, int(t.goal)), int(t.goal)]

static func ready(v, key: String) -> bool:
	var p := progress(v, key)
	return not open(v, key).is_empty() and p[0] >= p[1]

static func reward(v, key: String) -> Array:
	var n: int = int(row(v, key).done) + 1
	return [60 * n + 10 * v.level(), 40 * n + 8 * v.level()]

## Hands over the goods, says thanks and ends the chapter. Returns the thanks.
static func finish(v, key: String) -> String:
	if not ready(v, key): return ""
	var t := open(v, key)
	if t.kind == "bringen": v.resources[t.key] -= int(t.goal)
	var thanks: String = chapter(v, key).thanks
	var pay := reward(v, key)
	v.resources.muenzen += pay[0]
	v.xp += pay[1]
	v.relations[key] = int(v.relations.get(key, 0)) + 20
	row(v, key).done = int(row(v, key).done) + 1
	row(v, key).task = {}
	v.notice = "%s freut sich: +%d Münzen, +%d Erfahrung.%s" % [Content.NEIGHBOR_VILLAGES[key].elder_name, pay[0], pay[1], " Andenken im Baumenü (Natur): %s." % v.DEFS[souvenir(key)].label if over(v, key) else ""]
	return thanks

static func souvenir(key: String) -> String:
	return "Andenken" + key.capitalize()

## One line for lists and windows.
static func task_text(v, key: String) -> String:
	var t := open(v, key)
	if t.is_empty(): return ""
	var place: String = Neighbors.data(key).name
	match t.kind:
		"bringen": return "%d %s nach %s bringen" % [t.goal, Content.NAMES[t.key], place]
		"suchen": return "%s in %s suchen: auf das Glitzern klicken" % [t.key, place]
		"brief": return "Brief nach %s bringen und dort mit %s sprechen" % [Neighbors.data(t.key).name, Content.NEIGHBOR_VILLAGES[t.key].elder_name]
		"bauen": return "Zu Hause bauen: %s" % (Content.DEFS[t.key].label if int(t.goal) == 1 else "%d mal %s" % [t.goal, Content.DEFS[t.key].label])
	if t.key == "angeln": return "Beim Angeln %d Fische fangen" % t.goal
	return "Minispiel %s: mindestens zwei Sterne" % Content.MINIGAMES[t.key].label

static func say(v, key: String) -> String:
	var c := chapter(v, key)
	var t := open(v, key)
	var which: int = choices(v, key)[0] if t.is_empty() else int(t.which)
	return "%s %s" % [c.say, c.tasks[which][3]]

# ------------------------------------------------------------- what happens

static func note(v, kind: String, key: String) -> void:
	for village in v.stories:
		var t := open(v, village)
		if not t.is_empty() and t.kind == kind and t.key == key: _count(v, village)

static func found(v, key: String) -> void:
	var t := open(v, key)
	if not t.is_empty() and t.kind == "suchen": _count(v, key)

## Delivers every letter addressed to this village; true if there was one.
static func letter(v, to: String) -> bool:
	var any := false
	for village in v.stories:
		var t := open(v, village)
		if not t.is_empty() and t.kind == "brief" and t.key == to and int(t.done) < int(t.goal):
			_count(v, village)
			any = true
	return any

static func _count(v, key: String) -> void:
	var t := open(v, key)
	if int(t.done) >= int(t.goal): return
	t.done = int(t.done) + 1
	if ready(v, key): v.notice = "Geschafft: %s. %s in %s freut sich auf dich." % [task_text(v, key), Content.NEIGHBOR_VILLAGES[key].elder_name, Neighbors.data(key).name]

# ------------------------------------------------------------- visiting

## The player comes to the village: counts the visit and marks the elder and
## the lost thing in its model.
static func arrive(v, key: String, m) -> void:
	var day := int(v.elapsed / 240.0)
	var known: bool = v.met.has(key)
	var seen: Dictionary = v.met.get(key, {"visits": 0, "day": day, "good": "", "said": {}})
	seen.gap = day - int(seen.day) if known else 0
	seen.visits = int(seen.visits) + 1
	seen.day = day
	seen.spoken = {}
	v.met[key] = seen
	mark(v, key, m)

## The signs over the elder and in the grass; `m.favors` of a visited village
## holds nothing else.
static func mark(v, key: String, m) -> void:
	m.favors = []
	var elder := -1
	for r in m.residents: if r.has("special"): elder = r.id
	if elder < 0 or not waiting(v, key): return
	var t := open(v, key)
	if not t.is_empty() and t.kind == "suchen" and int(t.done) < int(t.goal):
		var c := _hiding_place(m, key)
		m.favors.append({"rid": elder, "kind": "suchen", "key": t.key, "taken": true, "cell": [c.x, c.y], "goal": 1, "done": 0})
	else: m.favors.append({"rid": elder, "kind": "geschichte", "key": key, "taken": not t.is_empty() and not ready(v, key), "goal": 1, "done": 0})

static func _hiding_place(m, key: String) -> Vector2i:
	var mid: Vector2i = Content.NEIGHBOR_VILLAGES[key].at
	var good := mid
	for i in range(200):
		var c := mid + Vector2i(absi(hash([key, i, 1])) % 17 - 8, absi(hash([key, i, 2])) % 17 - 8)
		if not Favors._free(m, c) or Vector2(c - mid).length() < 3.0: continue
		good = c
		if not Favors.IN_FRONT.any(func(d): return m.occupied.has(c + d)): return c
	return good

## A villager says something; nobody says the same twice in a row. The first
## words of a visit remember the last one.
static func chat(v, key: String, face: int) -> String:
	var seen: Dictionary = v.met[key]
	var general: Array = Content.NEIGHBOR_VILLAGES[key].talk + Data.TALK[key]
	var lists: Array = [general, Data.AGAIN, Data.LONG, Data.GOOD, Data.FRIEND]
	var which := 0
	if not seen.spoken.has(face):
		var before: bool = seen.said.has(face)
		var options: Array = []
		if before and int(seen.gap) >= LONG_AGO: options.append(2)
		elif before: options.append(1)
		if str(seen.good) != "": options.append(3)
		if Neighbors.friendship(v, key) >= 3: options.append(4)
		if not options.is_empty(): which = options[(face + int(seen.visits)) % options.size()]
	seen.spoken[face] = int(seen.spoken.get(face, 0)) + 1
	var list: Array = lists[which]
	var i: int = (face * 5 + int(seen.visits) + int(seen.spoken[face])) % list.size()
	var code := which * 100 + i
	if int(seen.said.get(face, -1)) == code:
		i = (i + 1) % list.size()
		code = which * 100 + i
	seen.said[face] = code
	var line: String = list[i]
	return line % v.NAMES[seen.good] if which == 3 else line

# ------------------------------------------------------------- save

static func serialize(v) -> Dictionary:
	return {"stories": v.stories.duplicate(true), "met": v.met.duplicate(true)}

static func _whole(x: Variant, high: int) -> int:
	return clampi(int(x), 0, high) if (x is int or x is float) and is_finite(float(x)) else 0

static func restore(v, data: Variant) -> void:
	v.stories = {}
	v.met = {}
	if not data is Dictionary: return
	var told: Variant = data.get("stories")
	if told is Dictionary:
		for key in told:
			if not Data.CHAPTERS.has(str(key)) or not told[key] is Dictionary: continue
			var s := row(v, str(key))
			s.done = _whole(told[key].get("done"), CHAPTERS)
			var t: Variant = told[key].get("task")
			if not t is Dictionary or t.is_empty() or over(v, str(key)): continue
			var tasks: Array = chapter(v, str(key)).tasks
			var which := _whole(t.get("which"), tasks.size() - 1)
			s.task = {"which": which, "kind": tasks[which][0], "key": tasks[which][1], "goal": tasks[which][2], "done": _whole(t.get("done"), tasks[which][2]), "since": _whole(t.get("since"), 100000000)}
	var met: Variant = data.get("met")
	if met is Dictionary:
		for key in met:
			if not Data.CHAPTERS.has(str(key)) or not met[key] is Dictionary: continue
			var m: Dictionary = met[key]
			var said := {}
			if m.get("said") is Dictionary:
				for face in m.said: if str(face).is_valid_int(): said[int(str(face))] = _whole(m.said[face], 1000)
			v.met[str(key)] = {"visits": _whole(m.get("visits"), 1000000), "day": _whole(m.get("day"), int(v.elapsed / 240.0)), "gap": 0, "good": str(m.get("good", "")) if v.NAMES.has(str(m.get("good", ""))) else "", "said": said, "spoken": {}}
