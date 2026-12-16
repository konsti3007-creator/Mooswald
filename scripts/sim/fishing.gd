extends RefCounted
## Rules of the fishing game, without drawing: fish swim in the pond, the
## player casts near one, waits for the bite and brings it in by holding
## and releasing the line. ui/fishing_stage.gd shows it; tests play it with
## cast(), press(), release() and advance().
##
## Phases: aim -> fly -> wait -> bite -> fight -> landed or lost -> aim ...
## until the three baits are used up -> end.

signal event(kind: String)  # cast, splash, nibble, bite, early, warn, landed, snap, shaken, gone

const Content = preload("res://scripts/data/content.gd")

const BAITS := 3
const FISH_COUNT := 5
const DOCK := Vector2(668, 636)  # where a fish is landed, stage pixels
## Open water of the painted pond (1344 x 768).
const WATER: PackedVector2Array = [Vector2(470, 240), Vector2(900, 240), Vector2(1060, 330), Vector2(1170, 420), Vector2(1090, 520), Vector2(890, 618), Vector2(450, 618), Vector2(300, 520), Vector2(170, 420), Vector2(300, 330)]
## bite: seconds to strike (easy waits for ever), strain: how fast the line
## tightens, grace: seconds a line holds at its limit, slack: seconds until
## a fish shakes off a loose hook (0 = never).
const LEVELS := {
	"leicht": {"bite": INF, "strain": 0.45, "grace": 3.0, "slack": 0.0},
	"normal": {"bite": 1.8, "strain": 1.1, "grace": 0.6, "slack": 3.0},
	"schwer": {"bite": 1.0, "strain": 1.5, "grace": 0.4, "slack": 2.0},
}

var rng := RandomNumberGenerator.new()
var level := "normal"
var bait := "wurm"
var season := 1
var night := false
var phase := "aim"
var baits := BAITS
var fish: Array = []    # {kind, cm, part (0 small .. 1 huge), pos, dir, goal, shy}
var catches: Array = []
var target := Vector2.ZERO
var hooked: Dictionary = {}  # the fish at the bait or on the line
var timer := 0.0
var waited := 0.0
var nibbles := 0
# The fight: tension 0..1, distance 1 (far) .. 0 (at the jetty).
var holding := false
var tension := 0.0
var distance := 1.0
var running := false
var run_left := 0.0
var strained := 0.0
var loose := 0.0

func setup(level_key: String, bait_key: String, season_index: int, at_night: bool, seed_value := -1) -> void:
	level = level_key
	bait = bait_key
	season = season_index
	night = at_night
	if seed_value >= 0: rng.seed = seed_value
	else: rng.randomize()
	while fish.size() < FISH_COUNT: fish.append(_new_fish())

## Species that bite at this season and time of day.
static func present(season_index: int, at_night: bool) -> Array:
	return Content.FISH.keys().filter(func(k):
		var d: Dictionary = Content.FISH[k]
		return season_index in d.seasons and (d.time == "" or (d.time == "nacht") == at_night))

static func chance(kind: String, bait_key: String) -> float:
	return float(Content.FISH[kind].weight) * (4.0 if kind in Content.BAITS[bait_key].likes else 1.0)

func _new_fish() -> Dictionary:
	var kinds := present(season, night)
	var total := 0.0
	for k in kinds: total += chance(k, bait)
	var pick := rng.randf() * total
	var kind: String = kinds[-1]
	for k in kinds:
		pick -= chance(k, bait)
		if pick <= 0.0:
			kind = k
			break
	# Large fish are rare: the power keeps most of them small.
	var part := pow(rng.randf(), 1.6)
	var cm: Array = Content.FISH[kind].cm
	return {"kind": kind, "part": part, "cm": roundi(lerpf(cm[0], cm[1], part)), "pos": _spot(), "dir": rng.randf() * TAU, "goal": _spot(), "shy": 0.0}

func _spot() -> Vector2:
	for i in range(40):
		var p := Vector2(rng.randf_range(170, 1170), rng.randf_range(255, 570))
		if in_water(p): return p
	return Vector2(670, 400)

static func in_water(p: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(p, WATER)

## Size factor of things on the water: small at the far shore.
static func depth_scale(y: float) -> float:
	return remap(clampf(y, 235.0, 640.0), 235.0, 640.0, 0.5, 1.15)

## Distance on the water surface, which is seen at a flat angle.
static func gap(a: Vector2, b: Vector2) -> float:
	return Vector2(a.x - b.x, (a.y - b.y) * 1.7).length()

## Nearest reachable point on the way from the jetty to `p`.
static func reach(p: Vector2) -> Vector2:
	for i in range(60):
		var q := DOCK.lerp(p, 1.0 - i / 60.0)
		if in_water(q): return q
	return Vector2(668, 600)

func cast(p: Vector2) -> void:
	if phase != "aim": return
	target = reach(p)
	phase = "fly"
	timer = 0.0
	event.emit("cast")

func press() -> void:
	match phase:
		"wait":
			# Too early: the fish takes fright, the bait is still there.
			if nibbles > 0 and not hooked.is_empty():
				_scare(hooked)
				event.emit("early")
			_next()
		"bite":
			phase = "fight"
			holding = true
			tension = 0.3
			distance = 1.0
			running = false
			run_left = rng.randf_range(1.2, 2.4)
			strained = 0.0
			loose = 0.0
			fish.erase(hooked)
			event.emit("splash")
		"fight": holding = true
		"landed", "lost":
			if timer > 0.4: _next()

func release() -> void:
	holding = false

## Half a second before the fish runs: time to let go.
func warns() -> bool:
	return phase == "fight" and not running and run_left < 0.5

## Pulling strength of the hooked fish.
func power() -> float:
	return float(Content.FISH[hooked.kind].power) * (0.85 + 0.35 * float(hooked.part))

func _next() -> void:
	hooked = {}
	nibbles = 0
	waited = 0.0
	timer = 0.0
	holding = false
	phase = "aim" if baits > 0 else "end"
	while fish.size() < FISH_COUNT: fish.append(_new_fish())

func _lose(kind: String) -> void:
	baits -= 1
	phase = "lost"
	timer = 0.0
	holding = false
	event.emit(kind)

func _scare(f: Dictionary) -> void:
	f.shy = 5.0
	f.goal = _spot()

func advance(dt: float) -> void:
	if phase == "end": return
	timer += dt
	for f in fish: _swim(f, dt)
	match phase:
		"fly":
			if timer >= 0.7:
				phase = "wait"
				waited = 0.0
				timer = 0.0
				event.emit("splash")
				# A bait right on the head frightens the fish.
				for f in fish:
					if gap(f.pos, target) < 38.0: _scare(f)
		"wait": _wait(dt)
		"bite":
			if timer > float(LEVELS[level].bite):
				fish.erase(hooked)
				_lose("gone")
		"fight": _fight(dt)
		"lost":
			if timer > 2.2: _next()

func _swim(f: Dictionary, dt: float) -> void:
	f.shy = maxf(0.0, f.shy - dt)
	var at_bait: bool = not hooked.is_empty() and is_same(f, hooked)
	var goal: Vector2 = target if at_bait else f.goal
	var way: Vector2 = goal - f.pos
	if way.length() < 10.0:
		if at_bait: return
		f.goal = _spot()
		return
	f.dir = rotate_toward(f.dir, way.angle(), dt * (5.0 if at_bait or f.shy > 0.0 else 1.6))
	var speed: float = (150.0 if f.shy > 3.0 else (80.0 if at_bait else 26.0)) * depth_scale(f.pos.y)
	# Near the goal straight on, otherwise along the nose: soft curves.
	var step: Vector2 = way.normalized() if way.length() < 60.0 or at_bait else Vector2.from_angle(f.dir)
	var to: Vector2 = f.pos + step * speed * dt
	if in_water(to): f.pos = to
	else:
		f.goal = _spot()
		f.pos = (f.pos as Vector2).move_toward(Vector2(670, 420), speed * dt)

func _wait(dt: float) -> void:
	waited += dt
	if hooked.is_empty():
		# The nearest calm fish in sight; the longer the bait lies there,
		# the further away fish notice it.
		if waited < 0.8: return
		var sight := 130.0 + waited * 45.0
		for f in fish:
			var d := gap(f.pos, target)
			if f.shy <= 0.0 and d < sight:
				sight = d
				hooked = f
		return
	if gap(hooked.pos, target) > 22.0:
		timer = 0.0
		return
	if nibbles == 0:
		nibbles = rng.randi_range(1, 3)
		timer = 0.0
		run_left = rng.randf_range(0.5, 1.0)
		event.emit("nibble")
	elif timer >= run_left:
		timer = 0.0
		nibbles -= 1
		run_left = rng.randf_range(0.6, 1.3)
		if nibbles > 0: event.emit("nibble")
		else:
			phase = "bite"
			event.emit("bite")

func _fight(dt: float) -> void:
	var p := power()
	var strain: float = LEVELS[level].strain
	run_left -= dt
	if run_left <= 0.0:
		running = not running
		run_left = rng.randf_range(0.9, 1.6) if running else rng.randf_range(1.6, 3.2)
		if running: event.emit("splash")
	elif not running and run_left < 0.5 and run_left + dt >= 0.5: event.emit("warn")
	if holding:
		tension += (1.5 if running else 0.28) * p * strain * dt
		distance -= (0.03 if running else 0.16 / (0.6 + 0.4 * p)) * dt
	else:
		tension -= (0.45 if running else 0.8) * dt
		if running: distance = minf(1.0, distance + 0.04 * p * dt)
	tension = clampf(tension, 0.0, 1.0)
	strained = strained + dt if tension >= 1.0 else 0.0
	loose = loose + dt if tension <= 0.02 else 0.0
	var side := sin(timer * (4.5 if running else 1.7)) * (70.0 if running else 34.0) * distance
	var before: Vector2 = hooked.pos
	hooked.pos = DOCK.lerp(target, distance) + Vector2(side, 0)
	if (hooked.pos - before).length() > 0.01: hooked.dir = rotate_toward(hooked.dir, (hooked.pos - before).angle(), dt * 7.0)
	if distance <= 0.0:
		baits -= 1
		phase = "landed"
		timer = 0.0
		holding = false
		catches.append(hooked)
		event.emit("landed")
	elif strained > float(LEVELS[level].grace): _lose("snap")
	elif float(LEVELS[level].slack) > 0.0 and loose > float(LEVELS[level].slack): _lose("shaken")
