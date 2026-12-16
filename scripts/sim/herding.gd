extends RefCounted
## Rules of the herding game, without drawing: the dog follows the pointer,
## the animals run from it and keep together; all of them must get through
## the gate of the pen. Positions are stage pixels.

signal event(kind: String)  # home, done, over

const FIELD := Rect2(60, 235, 1220, 470)
const PEN := Vector2(1130, 470)
const PEN_SIZE := Vector2(150, 105)  # half axes of the round pen
const GATE := 62.0                   # half height of the opening on the left
const KINDS := {
	"schaf": {"many": "Schafe", "speed": 135.0, "flock": 1.0, "shy": 150.0, "patience": 0.7, "good": "wolle", "amount": 1.0},
	"ziege": {"many": "Ziegen", "speed": 165.0, "flock": 0.55, "shy": 135.0, "patience": 1.0, "good": "milch", "amount": 1.4},
	"huhn": {"many": "Hühner", "speed": 120.0, "flock": 0.15, "shy": 120.0, "patience": 1.6, "good": "eier", "amount": 1.4},
}
## par: seconds for three stars, limit: end of the round; both are longer
## for animals that run apart (patience).
const LEVELS := {
	"leicht": {"count": 5, "rocks": 2, "par": 150.0, "limit": INF, "dog": 270.0},
	"normal": {"count": 7, "rocks": 4, "par": 75.0, "limit": 180.0, "dog": 260.0},
	"schwer": {"count": 10, "rocks": 6, "par": 110.0, "limit": 190.0, "dog": 260.0},
}

var rng := RandomNumberGenerator.new()
var level := "normal"
var species := "schaf"
var herd: Array = []   # {pos, vel, dist, home, goal, wait}
var rocks: Array = []  # [position, radius]
var dog := Vector2(300, 640)
var dog_vel := Vector2.ZERO
var dog_dist := 0.0
var goal := Vector2(300, 640)
var seconds := 0.0
var ended := false

func setup(level_key: String, animal: String, seed_value := -1) -> void:
	level = level_key
	species = animal
	if seed_value >= 0: rng.seed = seed_value
	else: rng.randomize()
	for i in range(int(LEVELS[level].rocks)):
		for attempt in range(30):
			var p := Vector2(rng.randf_range(230, 860), rng.randf_range(290, 660))
			if p.distance_to(dog) < 120.0 or rocks.any(func(r): return r[0].distance_to(p) < 150.0): continue
			rocks.append([p, rng.randf_range(34, 50)])
			break
	for i in range(int(LEVELS[level].count)):
		var p := Vector2(rng.randf_range(160, 760), rng.randf_range(260, 560))
		herd.append({"pos": _clear(p), "vel": Vector2.ZERO, "dist": rng.randf() * 10.0, "home": false, "goal": p, "wait": rng.randf_range(0.0, 3.0)})

func par() -> float: return float(LEVELS[level].par) * float(KINDS[species].patience)
func limit() -> float: return float(LEVELS[level].limit) * float(KINDS[species].patience)

func at_home() -> int:
	return herd.filter(func(a): return a.home).size()

## Position relative to the pen, 1 = on the fence.
static func ring(p: Vector2) -> float:
	return ((p - PEN) / PEN_SIZE).length()

static func in_gate(p: Vector2) -> bool:
	return p.x < PEN.x and absf(p.y - PEN.y) < GATE

func _clear(p: Vector2) -> Vector2:
	for r in rocks:
		var d: Vector2 = p - r[0]
		if d.length() < r[1] + 16.0: p = r[0] + (d.normalized() if d.length() > 0.1 else Vector2.UP) * (r[1] + 16.0)
	return p.clamp(FIELD.position, FIELD.end)

## Moves outside the fence; only the gate leads in. Inside stays inside.
func _move(from: Vector2, to: Vector2, may_enter: bool) -> Vector2:
	to = _clear(to)
	if ring(from) >= 1.0 and ring(to) < 1.0 and not (may_enter and in_gate(to)):
		var out := (to - PEN) / PEN_SIZE
		return PEN + out.normalized() * PEN_SIZE * 1.01
	return to

func advance(dt: float) -> void:
	if ended: return
	seconds += dt
	var way := goal - dog
	dog_vel = way.normalized() * minf(float(LEVELS[level].dog), way.length() * 6.0)
	var before := dog
	dog = _move(dog, dog + dog_vel * dt, false)
	dog_dist += dog.distance_to(before)
	var k: Dictionary = KINDS[species]
	var centre := Vector2.ZERO
	var free := herd.filter(func(a): return not a.home)
	for a in free: centre += a.pos
	if not free.is_empty(): centre /= free.size()
	for a in herd:
		var wish := Vector2.ZERO
		if a.home: wish = _graze(a, dt, 14.0) if ring(a.goal) < 0.7 else _send(a)
		else:
			var away: Vector2 = a.pos - dog
			var fear := clampf(1.0 - away.length() / float(k.shy), 0.0, 1.0)
			if fear > 0.0:
				wish = away.normalized() * float(k.speed) * (0.45 + 0.9 * fear)
				var together: Vector2 = centre - a.pos
				if together.length() > 50.0: wish += together.normalized() * 45.0 * float(k.flock)
				# Close to the gate the open pen attracts them.
				var to_gate := PEN - Vector2(PEN_SIZE.x * 0.6, 0) - (a.pos as Vector2)
				if to_gate.length() < 210.0 and a.pos.x < PEN.x - 60.0: wish += to_gate.normalized() * 75.0
			else: wish = _graze(a, dt, 22.0)
		for other in herd:
			var gap: Vector2 = a.pos - other.pos
			if not is_same(a, other) and gap.length() < 40.0 and gap.length() > 0.01: wish += gap.normalized() * (40.0 - gap.length()) * 3.0
		a.vel = (a.vel as Vector2).lerp(wish.limit_length(float(k.speed) * 1.25), minf(1.0, dt * 6.0))
		var old: Vector2 = a.pos
		a.pos = _move(old, old + a.vel * dt, true)
		if a.home and ring(a.pos) > 0.82: a.pos = PEN + ((a.pos - PEN) / PEN_SIZE).normalized() * PEN_SIZE * 0.82
		a.dist += old.distance_to(a.pos)
		if not a.home and ring(a.pos) < 0.8:
			a.home = true
			_send(a)
			event.emit("home")
	if at_home() == herd.size():
		ended = true
		event.emit("done")
	elif seconds > limit():
		ended = true
		event.emit("over")

func _send(a: Dictionary) -> Vector2:
	a.goal = PEN + Vector2.from_angle(rng.randf() * TAU) * PEN_SIZE * rng.randf_range(0.1, 0.6)
	return Vector2.ZERO

func _graze(a: Dictionary, dt: float, pace: float) -> Vector2:
	a.wait -= dt
	if a.wait > 0.0: return Vector2.ZERO
	var d: Vector2 = a.goal - a.pos
	if d.length() < 8.0 or a.wait < -5.0:
		a.wait = rng.randf_range(1.0, 4.0)
		if a.home: _send(a)
		else: a.goal = _clear(a.pos + Vector2(rng.randf_range(-70, 70), rng.randf_range(-45, 45)))
		return Vector2.ZERO
	return d.normalized() * pace

func stars() -> int:
	var home := at_home()
	if home == 0: return 0
	if home < herd.size(): return 1
	return 3 if seconds <= par() else 2

func goods(growth: float) -> Dictionary:
	if at_home() == 0: return {}
	var k: Dictionary = KINDS[species]
	return {k.good: maxi(1, roundi(at_home() * float(k.amount) * growth))}
