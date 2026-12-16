extends RefCounted
## Rules of the mining game, without drawing. A cross-section of the mountain:
## every step and every blow burns lamp oil, the best finds lie deepest, and
## the way home must still be affordable. Nothing runs against the clock.

signal event(kind: String)  # step, dig, find, oil, support, rockfall, home, dark

const COLS := 17
const ROWS := 26
const EXIT := Vector2i(8, 0)
const DIRS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const SUPPORTS := 3
const DIG_COST := {"erde": 1, "stein": 3}
const ROCKFALL := 8  # oil lost when loose rock comes down
const CAN := 14      # oil in a found can
## value counts for the stars, from/to: rows where it lies, veins: how many.
const TREASURE := {
	"kohle": {"label": "Kohle", "value": 1, "from": 2, "to": 14, "veins": 5, "good": "kohle", "amount": 2.0},
	"erz": {"label": "Erz", "value": 2, "from": 3, "to": 20, "veins": 7, "good": "erz", "amount": 2.0},
	"gold": {"label": "Gold", "value": 5, "from": 8, "to": 25, "veins": 5, "good": "gold", "amount": 0.7},
	"rubin": {"label": "Rubin", "value": 9, "from": 13, "to": 25, "veins": 3, "good": "edelstein", "amount": 0.5},
	"saphir": {"label": "Saphir", "value": 13, "from": 17, "to": 25, "veins": 2, "good": "edelstein", "amount": 0.8},
	"amethyst": {"label": "Amethyst", "value": 18, "from": 21, "to": 25, "veins": 2, "good": "edelstein", "amount": 1.2},
}
const LEVELS := {
	"leicht": {"oil": 110, "loose": 0.04, "stars": [10, 35, 65]},
	"normal": {"oil": 90, "loose": 0.09, "stars": [10, 28, 50]},
	"schwer": {"oil": 76, "loose": 0.15, "stars": [8, 20, 42]},
}

var rng := RandomNumberGenerator.new()
var level := "normal"
var cells: Array = []  # rows of {kind, open, loot, loose, oil}
var miner := EXIT
var oil := 0
var oil_start := 0
var supports := SUPPORTS
var found: Array = []  # keys of TREASURE
var deepest := 0
var ended := ""        # "", "home" or "dark"
var plan: Array = []   # cells still to walk to or dig
var timer := 0.0

func setup(level_key: String, tier := 1, seed_value := -1) -> void:
	level = level_key
	if seed_value >= 0: rng.seed = seed_value
	else: rng.randomize()
	oil_start = int(LEVELS[level].oil) + 8 * (tier - 1)
	oil = oil_start
	for y in range(ROWS):
		var line: Array = []
		for x in range(COLS):
			var stone := rng.randf() < remap(y, 1, ROWS, 0.08, 0.5)
			line.append({"kind": "stein" if stone else "erde", "open": false, "loot": "", "loose": y > 3 and rng.randf() < float(LEVELS[level].loose), "oil": false})
		cells.append(line)
	at(EXIT).open = true
	for x in range(COLS): cells[0][x].loose = false
	for key in TREASURE:
		var t: Dictionary = TREASURE[key]
		for i in range(int(t.veins)):
			var c := Vector2i(rng.randi_range(0, COLS - 1), rng.randi_range(t.from, t.to))
			for k in range(rng.randi_range(1, 3)):
				if at(c).loot == "" and not at(c).open: at(c).loot = key
				var next: Vector2i = c + DIRS[rng.randi_range(0, 3)]
				if inside(next) and next.y >= t.from: c = next
	for y in [5, 9, 13, 17, 21]:
		var c := Vector2i(rng.randi_range(1, COLS - 2), y + rng.randi_range(0, 2))
		at(c).oil = true
		at(c).loot = ""

static func inside(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < COLS and c.y < ROWS

func at(c: Vector2i) -> Dictionary:
	return cells[c.y][c.x]

## The lamp shows the cells around every tunnel.
func visible(c: Vector2i) -> bool:
	if c.y == 0: return true
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var n := c + Vector2i(dx, dy)
			if inside(n) and at(n).open: return true
	return false

## A glint in the dark: something lies here, but not yet what.
func glints(c: Vector2i) -> bool:
	return (at(c).loot != "" or at(c).oil) and not at(c).open and not visible(c) and Vector2(c).distance_to(Vector2(miner)) < 4.3

## Shortest way through open cells from the miner to `goal`, or next to it
## when it is still closed. [] = not reachable.
func way(goal: Vector2i, from := Vector2i(-1, -1)) -> Array:
	var start := miner if from.x < 0 else from
	if goal == start: return []
	var came := {start: start}
	var queue: Array = [start]
	var head := 0
	while head < queue.size():
		var c: Vector2i = queue[head]
		head += 1
		for d in DIRS:
			var n: Vector2i = c + d
			if not inside(n) or came.has(n): continue
			if not at(n).open and n != goal: continue
			came[n] = c
			if n == goal:
				var path: Array = [n]
				while came[path[0]] != start: path.push_front(came[path[0]])
				return path
			queue.append(n)
	return []

func home_cost() -> int:
	return way(EXIT).size()

## Oil for walking to `goal` and digging it; -1 = not reachable.
func cost(goal: Vector2i) -> int:
	if goal == miner: return 0
	var path := way(goal)
	if path.is_empty(): return -1
	return path.size() + (0 if at(goal).open else int(DIG_COST[at(goal).kind]))

## A click: prop up loose rock next to the tunnel, otherwise go and dig.
func go(goal: Vector2i) -> bool:
	if ended != "" or not plan.is_empty() or not inside(goal): return false
	var c := at(goal)
	if not c.open and c.loose and visible(goal) and supports > 0:
		supports -= 1
		c.loose = false
		event.emit("support")
		return true
	plan = way(goal)
	return not plan.is_empty()

func go_home() -> void:
	if ended != "" or not plan.is_empty(): return
	if miner == EXIT: _finish("home")
	else: plan = way(EXIT)

func advance(dt: float) -> void:
	timer += dt
	while ended == "" and not plan.is_empty():
		var next: Vector2i = plan[0]
		var needed := 0.11 if at(next).open else (0.3 if at(next).kind == "erde" else 0.55)
		if timer < needed: return
		timer -= needed
		_step(next)
	timer = minf(timer, 0.1)

func _step(next: Vector2i) -> void:
	var c := at(next)
	if not c.open:
		oil -= int(DIG_COST[c.kind])
		c.open = true
		c.loose = false
		event.emit("dig")
		if c.loot != "":
			found.append(c.loot)
			event.emit("find")
		if c.oil:
			oil += CAN
			event.emit("oil")
		c.loot = ""
		c.oil = false
		# Loose rock above comes down into the new hole.
		var up := next + Vector2i.UP
		if inside(up) and not at(up).open and at(up).loose:
			at(up).loose = false
			c.open = false
			c.kind = "stein"
			oil -= ROCKFALL
			plan = []
			event.emit("rockfall")
			if oil <= 0: _finish("dark")
			return
	oil -= 1
	miner = next
	plan.pop_front()
	deepest = maxi(deepest, miner.y)
	event.emit("step")
	# The last drop is enough for the last step into the daylight.
	if miner == EXIT and plan.is_empty() and not found.is_empty(): _finish("home")
	elif oil <= 0: _finish("home" if miner == EXIT else "dark")

## In the dark half of the finds get lost, the cheap ones first stay behind.
func _finish(how: String) -> void:
	plan = []
	ended = how
	if how == "dark":
		found.sort_custom(func(a, b): return TREASURE[a].value < TREASURE[b].value)
		found = found.slice(0, floori(found.size() / 2.0))
	event.emit(how)

func value() -> int:
	var sum := 0
	for key in found: sum += int(TREASURE[key].value)
	return sum

func stars() -> int:
	var n := 0
	for limit in LEVELS[level].stars:
		if value() >= limit: n += 1
	return n

## Finds as goods of the store.
func goods(growth: float) -> Dictionary:
	var sum := {}
	for key in found: sum[TREASURE[key].good] = float(sum.get(TREASURE[key].good, 0.0)) + float(TREASURE[key].amount) * growth
	for k in sum: sum[k] = maxi(1, roundi(sum[k]))
	return sum
