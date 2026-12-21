extends RefCounted
## Figures in the village that do not work: visitors (sim/visits.gd) and
## children (sim/families.gd). They look and walk like woodlings and use the
## same way finding, but have no job, no bed and no task. v.walkers holds one
## row each: the fields of a resident plus "walker" (kind), "goal" ([] or
## [x, y]), "wait" (seconds to stay), "pose" (animation while staying) and
## "fails" (goals in a row without a way); "hurry" (times faster) and "watch" ([x, y] to
## look at) are optional. Whoever owns the figure gives it the
## next goal when `idle` is true.

const Residents = preload("res://scripts/sim/residents.gd")
const Nav = preload("res://scripts/sim/navigation.gd")
const AnimDefs = preload("res://scripts/anim/anim_defs.gd")

static func add(v, kind: String, at: Vector2i, variant: int, extra := {}) -> Dictionary:
	var w := {
		"walker": kind, "id": v.next_rid, "home": -1, "job": -1, "x": float(at.x), "y": float(at.y),
		"facing": 0.6, "anim": "idle", "at": 0.0, "walk": 0.0, "task": {}, "carry": {}, "item": "",
		"energy": 1.0, "think": 0.0, "variant": variant, "path": [], "rev": -1, "blocked": 0,
		"trapped": false, "status": "", "goal": [], "wait": 0.0, "pose": "idle", "fails": 0,
	}
	w.merge(extra, true)
	v.next_rid += 1
	v.walkers.append(w)
	return w

static func remove(v, w: Dictionary) -> void:
	for i in range(v.walkers.size()):
		if v.walkers[i].id == w.id:
			v.walkers.remove_at(i)
			return

static func idle(w: Dictionary) -> bool:
	return w.goal.is_empty() and w.wait <= 0.0

## Goes to a place and stays there for `wait` seconds in this pose.
static func send(w: Dictionary, to: Vector2, wait: float, pose := "idle") -> void:
	w.goal = [to.x, to.y]
	w.wait = wait
	w.pose = pose
	w.path = []

static func cell(w: Dictionary) -> Vector2i:
	return Vector2i(roundi(w.x), roundi(w.y))

static func step(v, dt: float, pace := 1.2) -> void:
	for w in v.walkers:
		if w.rev != v.revision:
			w.rev = v.revision
			w.path = []
			# Something was built on top of it.
			if not v.walkable(cell(w)):
				var free := Nav.nearest_walkable(v, cell(w))
				if free.x >= 0:
					w.x = float(free.x)
					w.y = float(free.y)
		if not w.goal.is_empty():
			var fails: int = w.blocked
			if Residents._move(v, w, Vector2(w.goal[0], w.goal[1]), dt * pace * w.get("hurry", 1.0)):
				w.goal = []
				w.task = {}
				w.fails = 0
				w.at = 0.0
			elif w.blocked > fails or not v.walkable(cell(w)):
				w.goal = []
				w.task = {}
				w.wait = 1.0
				w.pose = "idle"
				w.fails += 1
			continue
		w.wait -= dt
		w.at += dt
		if w.has("watch"): Residents._turn_towards(w, Residents.face_angle(Vector2(w.x, w.y), Vector2(w.watch[0], w.watch[1])), dt)
		Residents._set_anim(w, w.pose)

## Free cell near `mid` that can be reached from `from`; from itself if none.
static func near(v, from: Vector2i, mid: Vector2i, radius: int, salt: int) -> Vector2i:
	for i in range(24):
		var c := mid + Vector2i(absi(hash([salt, i, 1])) % (radius * 2 + 1) - radius, absi(hash([salt, i, 2])) % (radius * 2 + 1) - radius)
		if v.walkable(c) and Nav.reachable(v, from, c): return c
	return from

static func serialize(v) -> Array:
	return v.walkers.map(func(w):
		var out: Dictionary = w.duplicate(true)
		for k in ["path", "rev", "task", "carry", "item", "play", "hurry", "watch", "marched", "stop", "tired"]: out.erase(k)
		return out)

## Rows with a broken place are dropped; the owner checks its own fields.
static func restore(v, rows: Variant) -> void:
	v.walkers = []
	if not rows is Array: return
	var used := {}
	for r in v.residents: used[r.id] = true
	for row in rows:
		if not row is Dictionary or not str(row.get("walker", "")) in ["besuch", "kind"] or v.walkers.size() >= 40: continue
		var ok := true
		for k in ["id", "x", "y", "facing", "variant", "wait"]:
			if not (row.get(k) is int or row.get(k) is float) or not is_finite(float(row[k])): ok = false
		if not ok or used.has(int(row.id)) or not v.inside(Vector2i(roundi(row.x), roundi(row.y))): continue
		used[int(row.id)] = true
		var w := add(v, str(row.walker), Vector2i.ZERO, clampi(int(row.variant), 0, 4))
		for k in row: if not w.has(k) and not k in ["play", "hurry", "watch", "marched", "stop", "tired"]: w[k] = row[k]
		w.merge({"id": int(row.id), "x": float(row.x), "y": float(row.y), "facing": float(row.facing), "wait": clampf(float(row.wait), 0.0, 60.0)}, true)
		if row.get("home") is int or row.get("home") is float: w.home = int(row.home)
		if AnimDefs.ANIMS.has(str(row.get("pose", ""))): w.pose = str(row.pose)
		if row.get("status") is String: w.status = row.status
		v.next_rid = maxi(v.next_rid, int(row.id) + 1)
