extends RefCounted
## Rules of the festival puzzle, without drawing: things for the village
## square are placed on a grid so that the wishes of the guests fit. Every
## puzzle is made from a finished square, so it can always be solved.

const COLS := 4
const ROWS := 3
const THINGS := {
	"saft": "Saftstand", "brot": "Brotstand", "musik": "Musik", "tanz": "Tanzboden", "laterne": "Laterne",
	"feuer": "Feuerschale", "bogen": "Blumenbogen", "bank": "Bank", "spiel": "Ringwurf",
}
const LEVELS := {
	"leicht": {"things": 5, "wishes": 5},
	"normal": {"things": 7, "wishes": 8},
	"schwer": {"things": 9, "wishes": 11},
}

var rng := RandomNumberGenerator.new()
var level := "normal"
var things: Array = []
var wishes: Array = []    # {kind, a, b}
var solution := {}        # thing -> cell
var placed := {}          # thing -> cell
var tries := 0
var solved := false

func setup(level_key: String, seed_value := -1) -> void:
	level = level_key
	if seed_value >= 0: rng.seed = seed_value
	else: rng.randomize()
	things = THINGS.keys()
	_shuffle(things)
	things = things.slice(0, int(LEVELS[level].things))
	var spots: Array = []
	for i in range(COLS * ROWS): spots.append(Vector2i(i % COLS, i / COLS))
	_shuffle(spots)
	for i in range(things.size()): solution[things[i]] = spots[i]
	# All true statements about the finished square, then a varied choice.
	var near: Array = []
	var rest: Array = []
	for i in range(things.size()):
		var a: String = things[i]
		for kind in ["ecke", "mitte", "oben", "unten"]:
			if holds({"kind": kind, "a": a, "b": ""}, solution): (near if kind in ["ecke", "mitte"] else rest).append({"kind": kind, "a": a, "b": ""})
		for j in range(i + 1, things.size()):
			for kind in ["neben", "fern", "reihe"]:
				var w := {"kind": kind, "a": a, "b": things[j]}
				if holds(w, solution): (near if kind == "neben" else rest).append(w)
	_shuffle(near)
	_shuffle(rest)
	# At most two wishes of one kind about the same thing keep it varied.
	var used := {}
	for w in near.slice(0, ceili(int(LEVELS[level].wishes) * 0.6)) + rest + near:
		if wishes.size() >= int(LEVELS[level].wishes): break
		if w in wishes or int(used.get(w.a + w.kind, 0)) >= 2: continue
		used[w.a + w.kind] = int(used.get(w.a + w.kind, 0)) + 1
		wishes.append(w)

func _shuffle(list: Array) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = list[i]
		list[i] = list[j]
		list[j] = t

static func holds(w: Dictionary, where: Dictionary) -> bool:
	if not where.has(w.a) or (w.b != "" and not where.has(w.b)): return false
	var a: Vector2i = where[w.a]
	var b: Vector2i = where.get(w.b, Vector2i.ZERO)
	var gap := absi(a.x - b.x) + absi(a.y - b.y)
	match w.kind:
		"neben": return gap == 1
		"fern": return gap > 1
		"reihe": return a.y == b.y
		"ecke": return a.x in [0, COLS - 1] and a.y in [0, ROWS - 1]
		"mitte": return a.y == 1 and a.x in [1, 2]
		"oben": return a.y == 0
		"unten": return a.y == ROWS - 1
	return false

static func wish_text(w: Dictionary) -> String:
	var a: String = THINGS[w.a]
	var b: String = THINGS.get(w.b, "")
	match w.kind:
		"neben": return "%s direkt neben %s" % [a, b]
		"fern": return "%s nicht neben %s" % [a, b]
		"reihe": return "%s in einer Reihe mit %s" % [a, b]
		"ecke": return "%s in eine Ecke" % a
		"mitte": return "%s in die Mitte des Platzes" % a
		"oben": return "%s in die hintere Reihe" % a
		"unten": return "%s in die vordere Reihe" % a
	return ""

func thing_at(c: Vector2i) -> String:
	for t in placed: if placed[t] == c: return t
	return ""

## Puts a thing on a cell; what stood there changes places with it.
func place(thing: String, c: Vector2i) -> void:
	if solved or c.x < 0 or c.y < 0 or c.x >= COLS or c.y >= ROWS: return
	var other := thing_at(c)
	if other == thing: return
	if other != "":
		if placed.has(thing): placed[other] = placed[thing]
		else: placed.erase(other)
	placed[thing] = c

func put_back(thing: String) -> void:
	if not solved: placed.erase(thing)

func complete() -> bool:
	return placed.size() == things.size()

func fulfilled() -> int:
	return wishes.filter(func(w): return holds(w, placed)).size()

## Opens the festival: counts as a try unless every wish is met.
func open() -> bool:
	if not complete() or solved: return solved
	tries += 1
	solved = fulfilled() == wishes.size()
	return solved

func stars() -> int:
	return clampi(4 - tries, 1, 3) if solved else 0

func goods(growth: float) -> Dictionary:
	return {"muenzen": roundi((12.0 + 8.0 * stars()) * growth)} if solved else {}
