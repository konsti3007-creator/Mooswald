extends Control
## Three short skill games, drawn in code and played with the left mouse
## button: fishing (hit the moving float), baking (take the bread out when
## it is golden) and digging (find three nuggets with a few picks).
##
## The window opens with the choice of difficulty; `start()` begins the game.
## The game only produces a score from 0 to 1 and emits `finished`; the
## reward is paid by sim/progress.gd. `start()`, `press()` and `advance()` are
## public so tests can play a game without a mouse or real time. Touch works
## through Godot's emulated mouse.

signal finished(score: float)
signal sound(kind: String)

const Content = preload("res://scripts/data/content.gd")

const SIZE := Vector2(460, 320)
const ROUNDS := 3
const GRID := Vector2i(4, 3)
const TITLES := {"angeln": "Angeln", "backen": "Backen", "schuerfen": "Schürfen"}
const HELP := {
	"angeln": "Klicke, wenn der Schwimmer im hellen Feld ist.",
	"backen": "Klicke, wenn das Brot goldbraun ist – nicht zu früh, nicht zu spät.",
	"schuerfen": "Finde 3 Nuggets. Zahl = Abstand zum nächsten.",
}
const INK := Color("4b2f1e")

var kind := "angeln"
var round_index := 0
var hits := 0
var time := 0.0
var zone := Vector2(0.4, 0.6)
var over := -1.0
var message := ""
var rng := RandomNumberGenerator.new()
var tiles: Array = []
var nuggets: Array = []
var picks := 0
var level := ""  # key of Content.MINI_LEVELS, "" = not chosen yet
var choice: HBoxContainer
var done := false

func setup(game_kind: String, seed_value := -1) -> void:
	kind = game_kind
	if seed_value >= 0: rng.seed = seed_value
	else: rng.randomize()
	custom_minimum_size = SIZE
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	if kind == "schuerfen":
		for i in range(GRID.x * GRID.y): tiles.append(0)
		while nuggets.size() < ROUNDS:
			var cell := rng.randi_range(0, tiles.size() - 1)
			if not cell in nuggets: nuggets.append(cell)
	choice = HBoxContainer.new()
	choice.position = Vector2(0, 136)
	choice.size.x = SIZE.x
	choice.alignment = BoxContainer.ALIGNMENT_CENTER
	choice.add_theme_constant_override("separation", 14)
	add_child(choice)
	for key in Content.MINI_LEVELS:
		var button := Button.new()
		button.text = "%s\nBelohnung %d %%" % [Content.MINI_LEVELS[key].label, roundi(Content.MINI_LEVELS[key].reward * 100)]
		button.custom_minimum_size = Vector2(124, 64)
		button.add_theme_font_size_override("font_size", 13)
		button.pressed.connect(start.bind(key))
		choice.add_child(button)

func start(level_key: String) -> void:
	level = level_key
	picks = Content.MINI_LEVELS[level].picks
	choice.hide()
	_new_round()
	queue_redraw()

func score() -> float:
	return float(hits) / ROUNDS

## Position of the float or of the browning, 0..1.
func marker() -> float:
	var speed: float = Content.MINI_LEVELS[level].speed
	if kind == "angeln": return 0.5 + 0.5 * sin(time * speed * (2.2 + round_index * 0.7))
	return clampf(time * speed / (2.6 - round_index * 0.5), 0.0, 1.0)

func _new_round() -> void:
	time = 0.0
	var width: float = Content.MINI_LEVELS[level].width
	if kind == "angeln":
		var start := rng.randf_range(0.08, 0.7)
		zone = Vector2(start, start + 0.2 * width)
	elif kind == "backen":
		zone = Vector2(0.72 - 0.1 * width, 0.72 + 0.1 * width)

func _process(delta: float) -> void:
	advance(delta)

func advance(delta: float) -> void:
	if done or level == "": return
	if over >= 0.0:
		over -= delta
		if over <= 0.0:
			done = true
			set_process(false)
			finished.emit(score())
		return
	if kind != "schuerfen":
		time += delta
		if kind == "backen" and marker() >= 1.0: _result(false, "Verbrannt!")
	queue_redraw()

func tile_rect(i: int) -> Rect2:
	return Rect2(Vector2(70 + (i % GRID.x) * 82, 92 + (i / GRID.x) * 56), Vector2(76, 50))

## Left click (or a test): at `pos` for digging, anywhere for the others.
func press(pos := Vector2.ZERO) -> void:
	if done or over >= 0.0 or level == "": return
	if kind == "schuerfen":
		for i in range(tiles.size()):
			if tiles[i] == 0 and tile_rect(i).has_point(pos):
				picks -= 1
				if i in nuggets:
					tiles[i] = 2
					hits += 1
					message = "Ein Nugget!"
				else:
					tiles[i] = 1
					message = "Nur Gestein."
				sound.emit("mini_hit" if tiles[i] == 2 else "mini_miss")
				if picks <= 0 or hits >= ROUNDS: _end()
				break
	else:
		var hit: bool = marker() >= zone.x and marker() <= zone.y
		_result(hit, ("Angebissen!" if kind == "angeln" else "Goldbraun!") if hit else ("Daneben." if kind == "angeln" else "Noch zu blass."))
	queue_redraw()

func _result(hit: bool, text: String) -> void:
	if hit: hits += 1
	sound.emit("mini_hit" if hit else "mini_miss")
	message = text
	round_index += 1
	if round_index >= ROUNDS: _end()
	else: _new_round()

func _end() -> void:
	over = 1.4
	message = "%s  %d von %d" % [message, hits, ROUNDS]
	queue_redraw()

## Steps to the nearest hidden nugget (shown on an empty tile).
func _distance(i: int) -> int:
	var best := 99
	for n in nuggets:
		if tiles[n] == 2: continue
		best = mini(best, maxi(absi(n % GRID.x - i % GRID.x), absi(n / GRID.x - i / GRID.x)))
	return best

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		press(event.position)
		accept_event()

func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color("fff4d9"))
	draw_rect(Rect2(Vector2.ZERO, SIZE), INK, false, 3.0)
	draw_string(font, Vector2(0, 34), TITLES[kind], HORIZONTAL_ALIGNMENT_CENTER, SIZE.x, 22, INK)
	draw_string(font, Vector2(16, 62), HELP[kind], HORIZONTAL_ALIGNMENT_CENTER, SIZE.x - 32, 13, INK)
	if level == "":
		draw_string(font, Vector2(0, 112), "Wie schwer soll es sein?", HORIZONTAL_ALIGNMENT_CENTER, SIZE.x, 16, INK)
		return
	if kind == "schuerfen":
		for i in range(tiles.size()):
			var rect := tile_rect(i)
			draw_rect(rect, [Color("9ea3a0"), Color("d8cdb4"), Color("e8b830")][tiles[i]])
			draw_rect(rect, INK, false, 1.5)
			if tiles[i] == 1 and _distance(i) < 99: draw_string(font, rect.position + Vector2(0, 32), str(_distance(i)), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 18, INK)
		draw_string(font, Vector2(0, 306), "Schläge: %d" % picks, HORIZONTAL_ALIGNMENT_CENTER, SIZE.x, 13, INK)
	else:
		var bar := Rect2(40, 130, SIZE.x - 80, 34)
		if kind == "angeln":
			draw_rect(bar, Color("7fb8c8"))
		else:
			# Bread browns from pale over golden to burnt.
			for i in range(40):
				var f := i / 39.0
				var col := Color("f2e2b8").lerp(Color("c98a43"), clampf(f / 0.72, 0.0, 1.0)).lerp(Color("3a2a20"), clampf((f - 0.82) / 0.18, 0.0, 1.0))
				draw_rect(Rect2(bar.position.x + bar.size.x * i / 40.0, bar.position.y, bar.size.x / 40.0 + 1.0, bar.size.y), col)
		draw_rect(Rect2(bar.position.x + bar.size.x * zone.x, bar.position.y - 5, bar.size.x * (zone.y - zone.x), bar.size.y + 10), Color(1, 1, 1, 0.45))
		draw_rect(bar, INK, false, 2.0)
		var x := bar.position.x + bar.size.x * marker()
		draw_line(Vector2(x, bar.position.y - 12), Vector2(x, bar.end.y + 12), Color("b0433a"), 4.0)
		draw_circle(Vector2(x, bar.position.y - 12), 6.0, Color("b0433a"))
		for i in range(ROUNDS):
			draw_circle(Vector2(SIZE.x / 2 - 30 + i * 30, 205), 9.0, INK if i >= round_index else Color("7fa65a"))
	draw_string(font, Vector2(0, 284 if kind == "schuerfen" else 250), message, HORIZONTAL_ALIGNMENT_CENTER, SIZE.x, 16, Color("2b493b"))
