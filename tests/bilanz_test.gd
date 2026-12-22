extends SceneTree
## Balance of goods: what came into the store and what left it, per village day.
const Model = preload("res://scripts/village.gd")
var checks := 0
var failures := 0

func verify(ok: bool, text: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(text)

func row(v, good: String) -> Dictionary:
	for r in v.balance(): if r.good == good: return r
	return {}

func _initialize() -> void:
	var v = Model.new()
	v.seed()
	v.tick(0.1)
	verify(v.flow.is_empty() and row(v, "holz").stock == v.resources.holz and row(v, "mehl").is_empty(), "A new village: the store is listed, nothing has moved, empty goods are left out")
	v.receive({"holz": 7})
	v.resources.stein -= 5
	v.tick(0.1)
	verify(v.flow.holz == [7, 0] and v.flow.stein == [0, 5], "Coming and going are counted apart: %s" % [v.flow])
	v.receive({"holz": 3})
	v.resources.holz -= 4
	v.tick(0.1)
	v.resources.holz -= 2
	v.tick(0.1)
	verify(v.flow.holz == [7, 3] and row(v, "holz").today == [7, 3], "Every use counts, whoever took it: %s" % [v.flow.holz])
	verify(not row(v, "stein").short, "Five stones less with forty in store are no shortage")
	v.resources.stein = 3
	v.tick(0.1)
	verify(row(v, "stein").short and v.balance()[0].good == "stein", "What does not last the day runs short and comes first")
	v.resources.holz = v.capacity("holz")
	verify(row(v, "holz").full and row(v, "muenzen").room == -1, "A full store is marked, coins have no limit")
	# The next village day: today becomes yesterday.
	var today: Dictionary = v.flow.duplicate(true)
	v.tick(0.1)
	today = v.flow.duplicate(true)
	v.elapsed = 241.0
	v.tick(0.1)
	verify(v.flow_last == today and v.flow.is_empty() and row(v, "stein").last == today.stein, "After midnight the day is kept as yesterday")
	v.receive({"getreide": 4})
	v.tick(0.1)
	var copy = Model.new()
	verify(copy.restore(JSON.parse_string(JSON.stringify(v.serialize()))) and copy.flow == v.flow and copy.flow_last == v.flow_last and copy.flow_day == v.flow_day, "The balance is saved")
	copy.tick(0.1)
	verify(copy.flow == v.flow, "Loading counts nothing twice")
	var old: Dictionary = JSON.parse_string(JSON.stringify(v.serialize()))
	old.flow = [1, {"holz": "viel", "unsinn": [1, 2], "stein": [2, -1]}, 7]
	copy = Model.new()
	verify(copy.restore(old) and copy.flow.is_empty() and copy.flow_last.is_empty(), "Broken numbers are dropped")
	old.erase("flow")
	copy = Model.new()
	verify(copy.restore(old) and copy.flow.is_empty(), "An older save starts an empty balance")
	v.elapsed = 240.0 * 5.0
	v.tick(0.1)
	verify(v.flow_last.is_empty(), "After days away there is no yesterday")
	print("MOOSWINKEL BILANZ: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
