extends SceneTree
## Quests put off, landmarks built by the woodlings, large orders, the rank
## of the village and the visit to a neighbour village.
const Model = preload("res://scripts/village.gd")
const Content = preload("res://scripts/data/content.gd")
const Society = preload("res://scripts/sim/society.gd")
var checks := 0
var failures := 0

func verify(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func _initialize() -> void:
	later()
	print("MOOSWINKEL PROJEKTE: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

## Saves and loads through JSON, like the game does.
func copy_of(v):
	var copy = Model.new()
	verify(copy.restore(JSON.parse_string(JSON.stringify(v.serialize()))), "Village loads again")
	return copy

func later() -> void:
	var v = Model.new()
	v.seed()
	verify(v.postpone_quest() and v.quest == 1 and v.late == [0], "First quest put off, second one starts")
	verify(copy_of(v).late == [0], "Put off quests are saved")
	var coins: int = v.resources.muenzen
	v.insert(Vector2i(20, 14), "Haus")
	v.check_quests()
	verify(v.late.is_empty() and v.resources.muenzen == coins + Model.QUESTS[0].coins, "A quest put off pays once it is done")
	v.check_quests()
	verify(v.resources.muenzen == coins + Model.QUESTS[0].coins, "It pays only once")
	while v.quest < Model.QUESTS.size(): v.postpone_quest()
	verify(not v.postpone_quest() and not v.wish.is_empty(), "With every quest put off the wishes begin")
	var old: Dictionary = JSON.parse_string(JSON.stringify(v.serialize()))
	old.erase("late")
	verify(Model.new().restore(old), "Older saves without the list load")
	old.late = [99, "x", -1]
	var odd = Model.new()
	verify(odd.restore(old) and odd.late.is_empty(), "Nonsense in the list is dropped")
	# Deliveries.
	verify(not v.skip_contract() and v.contract_time == 0.0, "A small village has only one delivery")
	v.xp = Model.xp_for_level(8)
	var first: Dictionary = v.contract()
	verify(v.skip_contract() and v.contract() != first, "Another delivery")
	verify(not v.skip_contract(), "Not twice in a row")
