extends Control
## Common stage of the large mini-games: darkened village, painted picture
## fitted to the window, choice of difficulty, hints, result with stars.
## A game extends it and fills in the functions marked "for the game".
## Rules live in sim/<game>.gd and rewards in sim/progress.gd. One stage
## pixel is one pixel of the 1344 x 768 picture.

signal closed
signal sound(kind: String)

const Content = preload("res://scripts/data/content.gd")
const Progress = preload("res://scripts/sim/progress.gd")
const Rig = preload("res://scripts/anim/woodling_rig.gd")
const Icons = preload("res://scripts/ui/icons.gd")
const WorldView = preload("res://scripts/view/world_view.gd")

const SIZE := Vector2(1344, 768)
const Look = preload("res://scripts/ui/look.gd")
const INK := Look.INK
const PAPER := Look.PAPER
const GOOD := Color("2b6b3b")
const ALARM := Color("c8402f")

var village
var kind := ""
var hut: Dictionary = {}     # building the game belongs to
var tier := 1
var worker: Dictionary = {}  # woodling shown in the scene
var game = null              # rules object while a round is played
var level := "normal"
var season := 1
var night := false
var time := 0.0
var message := ""
var message_left := 0.0
var rig = Rig.new()
var figure := Node2D.new()
var overlay := Node2D.new()
var panel := PanelContainer.new()
var leave := Button.new()
var level_buttons: Dictionary = {}

func setup(model, game_kind: String, building := {}, resident := {}) -> void:
	village = model
	kind = game_kind
	hut = building
	tier = int(building.get("tier", 1))
	worker = resident
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	# Darkens the village and keeps clicks away from it: they go to the stage.
	var dim := ColorRect.new()
	dim.mouse_filter = Control.MOUSE_FILTER_PASS
	dim.color = Color(0.05, 0.08, 0.06, 0.72)
	dim.position = -SIZE * 3
	dim.size = SIZE * 7
	dim.show_behind_parent = true
	add_child(dim)
	figure.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	figure.draw.connect(_draw_figure)
	add_child(figure)
	overlay.draw.connect(_draw_front)
	add_child(overlay)
	add_child(panel)
	panel.resized.connect(_centre_panel)
	leave.position = Vector2(SIZE.x - 140, 18)
	leave.size = Vector2(120, 40)
	leave.pressed.connect(close)
	add_child(leave)
	_prepare()
	show_choice()

func _ready() -> void:
	get_viewport().size_changed.connect(fit)
	fit()

## Fills the window as far as the shape of the picture allows.
func fit() -> void:
	var room := get_viewport_rect().size
	scale = Vector2.ONE * minf(room.x * 0.97 / SIZE.x, room.y * 0.97 / SIZE.y)
	position = (room - SIZE * scale) / 2

## Season and time of day come from the village.
func look() -> void:
	season = village.season()
	night = WorldView.night_factor(fmod(village.elapsed / 240.0 * 24.0 + 7.0, 24.0)) > 0.5

func close() -> void:
	if game != null and not panel.visible: _leave_early()
	game = null
	closed.emit()

static func picture(file: String) -> Texture2D:
	var path := "res://assets/painted/mini/%s.png" % file
	return load(path) if ResourceLoader.exists(path) else null

# --------------------------------------------------------- for the game

func _prepare() -> void: pass             # load pictures
func _title() -> String: return ""
func _intro(_box: VBoxContainer) -> void: pass    # text and extra choices
func _notes() -> Dictionary: return {}    # one line for every difficulty
func _outro(_box: VBoxContainer) -> void: pass    # below the difficulty
func _begin(_seed_value: int) -> bool: return false  # creates `game`
func _step(_delta: float) -> void: pass
func _leave_early() -> void: pass         # pays what was earned so far
func press(_at: Vector2) -> void: pass
func drag(_at: Vector2) -> void: pass
func release(_at: Vector2) -> void: pass
func hint() -> String: return ""
func alarm() -> bool: return false        # highlights the hint
func _draw_figure() -> void: pass
func _draw_overlay() -> void: pass

# ------------------------------------------------------------------ panels

func label(text_value: String, parent: Node, font_size := 17) -> Label:
	var l := Label.new()
	l.text = text_value
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	parent.add_child(l)
	return l

## News of the daily task and the collection book, wrapped to the panel.
func gold(text_value: String, parent: Node) -> void:
	var l := label(text_value, parent, 15)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 600
	l.add_theme_color_override("font_color", Color("d99a1c"))

func row(parent: Node) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_theme_constant_override("separation", 10)
	parent.add_child(r)
	return r

func button(text_value: String, parent: Node, extent: Vector2, action: Callable) -> Button:
	var b := Button.new()
	b.text = text_value
	b.custom_minimum_size = extent
	b.add_theme_font_size_override("font_size", 15)
	b.pressed.connect(action)
	parent.add_child(b)
	return b

func fresh_panel() -> VBoxContainer:
	for child in panel.get_children():
		panel.remove_child(child)
		child.queue_free()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	panel.show()
	panel.size = Vector2.ZERO
	_centre_panel.call_deferred()
	return box

func _centre_panel() -> void:
	panel.position = (SIZE - panel.size) / 2

func show_choice() -> void:
	game = null
	look()
	var box := fresh_panel()
	label(_title(), box, 30)
	_intro(box)
	if Progress.daily(village, Progress.today()).kind == kind: gold(Progress.daily_text(village), box)
	label("Wie schwer soll es sein?", box)
	var levels := row(box)
	level_buttons = {}
	for key in Content.MINI_LEVELS:
		level_buttons[key] = button("%s\n%s\nBelohnung %d %%" % [Content.MINI_LEVELS[key].label, _notes().get(key, ""), roundi(Content.MINI_LEVELS[key].reward * 100)], levels, Vector2(210, 84), start.bind(key))
	_outro(box)
	leave.text = "Doch nicht"

func start(level_key: String, seed_value := -1) -> void:
	level = level_key
	message_left = 0.0
	village.round_pay = {}
	if not _begin(seed_value): return
	panel.hide()
	leave.text = "Aufhören"

func show_result(stars: int, headline: String, lines: Array) -> void:
	sound.emit("mini_done")
	var box := fresh_panel()
	label("★".repeat(stars) + "☆".repeat(3 - stars), box, 54).add_theme_color_override("font_color", Color("d99a1c"))
	label(headline, box, 24)
	for line in lines: label(line, box)
	if stars == 3 and Progress.boost_text(kind) != "": label(Progress.boost_text(kind), box, 15)
	for part in village.notice.split("  "):
		if part.begins_with("Tagesaufgabe") or part.begins_with("Sammelbuch"): gold(part, box)
	var buttons := row(box)
	if Progress.minigame_issue(village, kind) == "": button("Noch einmal", buttons, Vector2(190, 56), show_choice)
	button("Fertig", buttons, Vector2(190, 56), close)
	leave.text = "Fertig"

## "+8 Fisch, +30 Münzen (Lager voll, Rest verkauft)"
func pay_text(pay: Dictionary) -> String:
	var parts: Array[String] = []
	for k in pay.stored:
		if pay.stored[k] > 0: parts.append("+%d %s" % [pay.stored[k], village.NAMES[k]])
	if pay.coins > 0: parts.append("+%d Münzen (Lager voll, Rest verkauft)" % pay.coins)
	return ", ".join(parts) if not parts.is_empty() else "Diesmal nichts – beim nächsten Mal klappt es."

# ------------------------------------------------------------------- play

func say(text_value: String, seconds := 2.2) -> void:
	message = text_value
	message_left = seconds

func _process(delta: float) -> void:
	advance(minf(delta, 0.1))

func advance(delta: float) -> void:
	time += delta
	message_left -= delta
	if game != null and not panel.visible: _step(delta)
	queue_redraw()
	figure.queue_redraw()
	overlay.queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if game == null or panel.visible: return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed: press(event.position)
		else: release(event.position)
		accept_event()
	elif event is InputEventMouseMotion: drag(event.position)

# ---------------------------------------------------------------- drawing

func tint() -> Color:
	return Color(0.42, 0.5, 0.74) if night else Color.WHITE

func draw_backdrop(texture: Texture2D, color := Color.WHITE) -> void:
	draw_rect(Rect2(Vector2(-7, -7), SIZE + Vector2(14, 14)), INK)
	if texture != null: draw_texture_rect(texture, Rect2(Vector2.ZERO, SIZE), false, color)
	else: draw_rect(Rect2(Vector2.ZERO, SIZE), Color("8fae7a") * color)

func draw_worker(anim: String, frame: int, at: Vector2, facing: Vector2, extent: float, extra := {}) -> void:
	figure.position = at
	var pose: Dictionary = Rig.pose(anim, frame)
	if season == 3: pose.scarf = true
	pose.merge(extra, true)
	rig.draw(figure, pose, atan2(facing.x, facing.y), extent, int(worker.get("variant", 0)))

## Text with a dark rim, readable on every picture.
func write(at: Vector2, text_value: String, font_size: int, width := -1.0, color := PAPER, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var font := get_theme_default_font()
	overlay.draw_string_outline(font, at, text_value, align, width, font_size, maxi(6, font_size / 3), INK)
	overlay.draw_string(font, at, text_value, align, width, font_size, color)

func card(rect: Rect2, color := PAPER) -> void:
	Look.card(overlay, rect, color)

## Hollowed wood around a gauge.
func trough(rect: Rect2) -> void:
	overlay.draw_rect(rect.grow(5), Color("6b4a30"))
	overlay.draw_rect(rect.grow(5), INK, false, 2.5)

## Horizontal gauge, filled 0..1.
func gauge(rect: Rect2, filled: float, color: Color) -> void:
	trough(rect)
	overlay.draw_rect(Rect2(rect.position, Vector2(rect.size.x * clampf(filled, 0.0, 1.0), rect.size.y)), color)

## Picture fitted into a box, keeping its shape.
func fitted(texture: Texture2D, box: Rect2, canvas: CanvasItem = null, color := Color.WHITE) -> void:
	if texture == null: return
	var k := minf(box.size.x / texture.get_width(), box.size.y / texture.get_height())
	var extent := texture.get_size() * k
	(overlay if canvas == null else canvas).draw_texture_rect(texture, Rect2(box.get_center() - extent / 2, extent), false, color)

func _draw_front() -> void:
	if game == null or panel.visible: return
	_draw_overlay()
	var text_value := message if message_left > 0.0 else hint()
	if text_value == "": return
	var font := get_theme_default_font()
	var width := font.get_string_size(text_value, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 48
	var box := Rect2((SIZE.x - width) / 2, 18, width, 48)
	card(box, Color("ffd98a") if alarm() and message_left <= 0.0 else PAPER)
	overlay.draw_string(font, box.position + Vector2(0, 33), text_value, HORIZONTAL_ALIGNMENT_CENTER, width, 24, INK)
