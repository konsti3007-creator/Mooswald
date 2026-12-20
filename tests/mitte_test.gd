extends SceneTree
## Village centre (linden, landmarks of the neighbours) and photo mode.
const Model = preload("res://scripts/village.gd")
const Residents = preload("res://scripts/sim/residents.gd")
const Neighbors = preload("res://scripts/sim/neighbors.gd")
const Game = preload("res://main.tscn")
var checks := 0
var failures := 0

func verify(ok: bool, text: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(text)

func key(game, code: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	game._unhandled_input(e)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var v = Model.new()
	v.seed()
	verify(v.centre() == Vector2i(12, 13), "A new village starts around the linden")
	verify(not v.place(Vector2i(4, 4), "Dorflinde"), "Only one linden")
	var tired: Dictionary = v.residents[0] if not v.residents.is_empty() else {}
	v.tick(0.1)
	tired = v.residents[0]
	var near: float = Residents._rest_time(v, tired)
	v.remove(v.centre())
	verify(v.centre().x < 0 and is_equal_approx(near, Residents._rest_time(v, tired) * 0.75), "Homes near the centre rest a quarter faster")
	verify(v.place(Vector2i(12, 13), "Dorflinde") and v.centre() == Vector2i(12, 13), "The linden costs nothing")
	verify(not v.can_upgrade(Vector2i(12, 13)) if v.has_method("can_upgrade") else true, "No upgrade")
	var copy = Model.new()
	verify(copy.restore(JSON.parse_string(JSON.stringify(v.serialize()))) and copy.centre() == v.centre(), "Saved with the village")
	# Idle woodlings come together there.
	var met := false
	for i in range(6000):
		v.tick(0.1)
		for r in v.residents:
			if r.task.get("type", "") == "stroll" and Vector2(r.task.spot_x, r.task.spot_y).distance_to(Vector2(12, 13)) < 5.0: met = true
	verify(met, "Strolls lead to the centre")
	for name in Model.Content.NEIGHBOR_VILLAGES:
		for friends in [0, 1000]:
			v.relations[name] = friends
			var m = Model.new()
			Neighbors.build(m, name, v)
			var plan: Dictionary = Model.Content.NEIGHBOR_VILLAGES[name]
			verify(m.centre() == plan.at and m.buildings[plan.at].type == plan.centre, "%s has its landmark in the middle" % name)
			verify(m.entrances(plan.at).any(m.has_road), "A way leads to the landmark of %s" % name)
			verify(m.residents.size() >= 4 and m.residents.filter(func(r): return r.trapped).is_empty(), "Nobody is stuck in %s" % name)
		verify(v.placement_issue(Vector2i(4, 4), Model.Content.NEIGHBOR_VILLAGES[name].centre) != "", "Landmarks of neighbours are not for sale")
	# Photo mode.
	var game = Game.instantiate()
	root.add_child(game)
	for i in range(3): await process_frame
	game.mode = "Bauen"
	var camera: Vector2 = game.camera.position
	key(game, KEY_F12)
	verify(game.photo != null and not game.ui_layer.visible, "F12 hides the interface")
	if game.photo != null:
		game.photo.folder = ProjectSettings.globalize_path("user://fotos")
		DirAccess.make_dir_recursive_absolute(game.photo.folder)
		var first: String = game.photo.free_name()
		FileAccess.open(first, FileAccess.WRITE).store_string("x")
		var second: String = game.photo.free_name()
		verify(not FileAccess.file_exists(second), "Two pictures in one second")
		DirAccess.remove_absolute(first)
		var buildings: int = game.village.buildings.size()
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		click.position = Vector2(400, 400)
		game._unhandled_input(click)
		verify(game.village.buildings.size() == buildings and game.dragging, "Clicks move the picture and build nothing")
		key(game, KEY_ESCAPE)
	verify(game.photo == null and game.ui_layer.visible and game.mode == "Bauen" and game.camera.position == camera, "Everything is back")
	game.queue_free()
	print("MOOSWINKEL MITTE: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
