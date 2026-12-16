extends "res://scripts/ui/mini_stage.gd"
## The festival puzzle: stalls and lanterns go to their places on the
## village square until all wishes fit. Rules: sim/festival.gd.

const Festival = preload("res://scripts/sim/festival.gd")
const Society = preload("res://scripts/sim/society.gd")
const GRID := Rect2(424, 236, 600, 348)
const CELL := Vector2(150, 116)

var square: Texture2D
var pictures := {}
var held := ""            # thing on the pointer
var lifted := false       # dragged, not just picked by a tap
var pointer := Vector2.ZERO
var grabbed := Vector2.ZERO
var checked := false      # shows which wishes were met at the last try
var judged: Array = []
var celebrate := -1.0

func _prepare() -> void:
	square = picture("festplatz")
	for key in Festival.THINGS: pictures[key] = picture("fest_" + key)

func _title() -> String: return "Dorffest planen"
func _notes() -> Dictionary: return {"leicht": "5 Dinge, 5 Wünsche", "normal": "7 Dinge, 8 Wünsche", "schwer": "9 Dinge, 11 Wünsche"}

func _intro(box: VBoxContainer) -> void:
	label("Ein ruhiges Knobelspiel ohne Uhr: Stelle alles so auf den Dorfplatz, dass jeder Wunsch erfüllt ist.\nPasst es beim ersten Öffnen, gibt es drei Sterne, beim zweiten zwei.", box, 16)
	label("Drei Sterne: Das Dorffest findet wirklich statt, und einen Dorftag lang geht alles schneller.", box, 15)

func _begin(seed_value: int) -> bool:
	game = Festival.new()
	game.setup(level, seed_value)
	held = ""
	checked = false
	celebrate = -1.0
	return true

func _show_result() -> void:
	var stars: int = game.stars()
	var pay: Dictionary = Progress.pay(village, game.goods(Progress.growth(village, tier, level)))
	Progress.game_end(village, kind, "Rathaus", stars, stars)
	var lines: Array = [pay_text(pay)]
	if stars == 3 and Society.free_festival(village): lines.append("Das Dorffest beginnt: Einen Dorftag lang wächst und werkelt alles schneller!")
	show_result(stars, ["", "Geschafft, mit etwas Hin und Her.", "Ein schönes Fest!", "Alle Wünsche auf Anhieb erfüllt!"][stars], lines)

func _step(delta: float) -> void:
	if celebrate < 0.0: return
	celebrate += delta
	if celebrate > 2.6: _show_result()

func cell_rect(c: Vector2i) -> Rect2: return Rect2(GRID.position + Vector2(c) * CELL, CELL)
func stock_rect(i: int) -> Rect2: return Rect2(1344 / 2.0 - game.things.size() * 52.0 + i * 104.0, 640, 98, 112)
func open_rect() -> Rect2: return Rect2(1092, 560, 226, 66)

func cell_at(p: Vector2) -> Vector2i:
	return Vector2i(((p - GRID.position) / CELL).floor()) if GRID.has_point(p) else Vector2i(-1, -1)

func press(at: Vector2) -> void:
	if game.solved: return
	pointer = at
	grabbed = at
	lifted = false
	if open_rect().has_point(at):
		_open()
		return
	var c := cell_at(at)
	if held != "" and c.x >= 0:
		_put(c)
		return
	held = game.thing_at(c) if c.x >= 0 else ""
	for i in range(game.things.size()):
		if stock_rect(i).has_point(at): held = game.things[i]
	if held != "": sound.emit("lift")

func drag(at: Vector2) -> void:
	pointer = at
	if held != "" and at.distance_to(grabbed) > 14.0 and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): lifted = true

## Dragging drops here; a short tap keeps the thing for the next tap.
func release(at: Vector2) -> void:
	pointer = at
	if held == "" or at.distance_to(grabbed) < 14.0: return
	var c := cell_at(at)
	if c.x >= 0: _put(c)
	else:
		game.put_back(held)
		held = ""

func _put(c: Vector2i) -> void:
	game.place(held, c)
	held = ""
	checked = false
	sound.emit("drop")

func _open() -> void:
	if not game.complete():
		say("Erst muss alles auf dem Platz stehen.")
		return
	judged = game.wishes.map(func(w): return Festival.holds(w, game.placed))
	checked = true
	if game.open():
		celebrate = 0.0
		sound.emit("mini_done")
		say("Das Fest ist eröffnet!", 3.0)
	else:
		sound.emit("mini_miss")
		say("%d von %d Wünschen passen. Schau auf die Liste." % [game.fulfilled(), game.wishes.size()], 3.5)

func hint() -> String:
	if held != "": return "%s: Wohin damit?" % Festival.THINGS[held]
	return "Alles steht. Passt jeder Wunsch? Dann eröffne das Fest." if game.complete() else "Ziehe die Dinge auf den Platz oder tippe sie nacheinander an."

# ---------------------------------------------------------------- drawing

func _draw() -> void:
	draw_backdrop(square, tint().lerp(Color.WHITE, 0.4))

func _draw_figure() -> void:
	if game == null: return
	var happy := celebrate >= 0.0
	draw_worker("look" if not happy else "idle", int(time * (4.0 if not happy else 9.0)) % 8, Vector2(1204, 530) - Vector2(0, absf(sin(time * 8.0)) * 18.0 if happy else 0.0), Vector2(-0.8, 0.7), 4.0)

func _draw_overlay() -> void:
	var font := get_theme_default_font()
	var over := cell_at(pointer)
	for y in range(Festival.ROWS):
		for x in range(Festival.COLS):
			var rect := cell_rect(Vector2i(x, y)).grow(-5)
			overlay.draw_rect(rect, Color(1, 0.95, 0.7, 0.5) if held != "" and over == Vector2i(x, y) else Color(1, 0.97, 0.88, 0.2))
			overlay.draw_rect(rect, Color(0.3, 0.19, 0.12, 0.65), false, 2.5)
	for t in game.things:
		if game.placed.has(t) and not (t == held and lifted): _thing(t, cell_rect(game.placed[t]).grow(-6), held == t)
	for i in range(game.things.size()):
		var t: String = game.things[i]
		var rect := stock_rect(i)
		card(rect, Color("ffe7ad") if held == t else (Color("d9d3bd") if game.placed.has(t) else PAPER))
		if not game.placed.has(t) and not (t == held and lifted): fitted(pictures[t], Rect2(rect.position + Vector2(6, 5), Vector2(86, 76)))
		overlay.draw_string(font, rect.position + Vector2(0, 102), Festival.THINGS[t], HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 13, INK)
	# The wishes of the guests.
	var list := Rect2(18, 84, 388, 46 + game.wishes.size() * 36)
	card(list)
	overlay.draw_string(font, list.position + Vector2(0, 30), "Wünsche der Gäste", HORIZONTAL_ALIGNMENT_CENTER, list.size.x, 20, INK)
	for i in range(game.wishes.size()):
		var at := list.position + Vector2(16, 64 + i * 36)
		var mark := "•"
		var color := INK
		if checked:
			mark = "✓" if judged[i] else "✗"
			color = GOOD if judged[i] else ALARM
		overlay.draw_string(font, at, mark, HORIZONTAL_ALIGNMENT_LEFT, 20, 20, color)
		overlay.draw_string(font, at + Vector2(24, 0), Festival.wish_text(game.wishes[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, color)
	card(open_rect(), Color("ffd98a") if game.complete() else Color("d9d3bd"))
	overlay.draw_string(font, open_rect().position + Vector2(0, 42), "Fest eröffnen", HORIZONTAL_ALIGNMENT_CENTER, open_rect().size.x, 24, INK)
	if held != "" and lifted: _thing(held, Rect2(pointer - CELL / 2, CELL), true)
	if celebrate >= 0.0:
		for i in range(70):
			var fall := fmod(celebrate * (0.45 + i % 7 * 0.07) + i * 0.137, 1.0)
			overlay.draw_rect(Rect2(fmod(i * 197.0, 1344.0) + sin(celebrate * 4.0 + i) * 22.0, fall * 768.0, 12, 8), [Color("e0503e"), Color("f2c12e"), Color("5da04c"), Color("4f8fc0")][i % 4])

func _thing(t: String, rect: Rect2, marked: bool) -> void:
	overlay.draw_set_transform(Vector2(rect.get_center().x, rect.end.y - 12), 0, Vector2(1, 0.3))
	overlay.draw_circle(Vector2.ZERO, 50.0, Color(0.15, 0.1, 0.05, 0.3))
	overlay.draw_set_transform(Vector2.ZERO)
	fitted(pictures[t], rect, overlay, Color(1.15, 1.12, 0.95) if marked else Color.WHITE)
