extends RefCounted
## Rules of the forge, without drawing. Three times: heat the iron with the
## bellows until it glows brightly, then strike it in time with the beat.

signal event(kind: String)  # tick, perfect, good, miss, hot, burnt, done

const PIECES := ["axt", "schluessel", "glocke", "gabel", "laterne"]
const ROUNDS := 3
const BRIGHT := Vector2(0.66, 0.9)  # right heat; above 1 the iron burns
## Beats of each round; a half is struck between two beats.
const PATTERNS := {
	"leicht": [[0, 1, 2, 3], [0, 1, 3, 4, 5], [0, 1, 2, 4, 5, 6]],
	"normal": [[0, 1, 2, 4, 5, 6], [0, 1, 2.5, 3, 4, 5.5, 6], [0, 1, 1.5, 2, 4, 5, 5.5, 6]],
	"schwer": [[0, 0.5, 1, 2, 3, 3.5, 4], [0, 1, 1.5, 2, 3, 4, 4.5, 5, 6], [0, 0.5, 1, 2, 2.5, 3, 4.5, 5, 5.5, 6, 7]],
}
const LEVELS := {
	"leicht": {"beat": 0.95, "perfect": 0.16, "good": 0.32, "bellows": 0.34},
	"normal": {"beat": 0.78, "perfect": 0.1, "good": 0.2, "bellows": 0.44},
	"schwer": {"beat": 0.66, "perfect": 0.075, "good": 0.15, "bellows": 0.55},
}
const LEAD := 2  # beats counted in before the first blow

var rng := RandomNumberGenerator.new()
var level := "normal"
var piece := "axt"
var phase := "heat"  # heat, strike, end
var round_index := 0
var heat := 0.0
var blowing := false
var clock := 0.0     # seconds since the count-in began
var notes: Array = []  # {at, hit: "" | perfect | good | miss}
var points := 0.0
var most := 0.0
var counts := {"perfect": 0, "good": 0, "miss": 0}
var ticked := -1

func setup(level_key: String, seed_value := -1) -> void:
	level = level_key
	if seed_value >= 0: rng.seed = seed_value
	else: rng.randomize()
	piece = PIECES[rng.randi_range(0, PIECES.size() - 1)]
	for pattern in PATTERNS[level]: most += pattern.size() * 2.0

func beat() -> float:
	return LEVELS[level].beat

func press() -> void:
	if phase == "heat": blowing = true
	elif phase == "strike": _strike()

## Letting go of the bellows with bright iron starts the hammering.
func release() -> void:
	if phase != "heat" or not blowing: return
	blowing = false
	if heat >= BRIGHT.x: _start()

func _start() -> void:
	phase = "strike"
	clock = 0.0
	ticked = -1
	notes = []
	for b in PATTERNS[level][round_index]: notes.append({"at": (float(b) + LEAD) * beat(), "hit": ""})
	event.emit("hot")

func _strike() -> void:
	var best: Dictionary = {}
	for n in notes:
		if n.hit == "" and (best.is_empty() or absf(n.at - clock) < absf(best.at - clock)): best = n
	if best.is_empty() or clock < notes[0].at - float(LEVELS[level].good) - 0.1: return  # still counting in
	var off := absf(float(best.at) - clock)
	if off <= float(LEVELS[level].perfect): _mark(best, "perfect")
	elif off <= float(LEVELS[level].good): _mark(best, "good")
	else:
		# A blow beside the beat dents the piece, the note stays open.
		points -= 1.0
		counts.miss += 1
		event.emit("miss")

func _mark(note: Dictionary, how: String) -> void:
	note.hit = how
	counts[how] += 1
	points += {"perfect": 2.0, "good": 1.2, "miss": 0.0}[how]
	event.emit(how)

func advance(dt: float) -> void:
	match phase:
		"heat":
			heat = heat + float(LEVELS[level].bellows) * dt if blowing else maxf(0.0, heat - 0.06 * dt)
			if heat > 1.0:
				# Burnt: cool down and try again, at the cost of quality.
				heat = 0.35
				blowing = false
				points -= 2.0
				event.emit("burnt")
		"strike":
			clock += dt
			var b := int(clock / beat())
			if b != ticked:
				ticked = b
				event.emit("tick")
			for n in notes:
				if n.hit == "" and clock > n.at + float(LEVELS[level].good): _mark(n, "miss")
			if clock > float(notes[-1].at) + 0.6:
				round_index += 1
				heat = 0.2
				phase = "heat" if round_index < ROUNDS else "end"
				if phase == "end": event.emit("done")

func quality() -> float:
	return clampf(points / most, 0.0, 1.0)

func stars() -> int:
	var q := quality()
	return int(q >= 0.4) + int(q >= 0.65) + int(q >= 0.85)

func goods(growth: float) -> Dictionary:
	if stars() == 0: return {}
	return {"werkzeug": maxi(1, roundi(3.0 * quality() * growth)), "muenzen": maxi(1, roundi(12.0 * quality() * growth))}
