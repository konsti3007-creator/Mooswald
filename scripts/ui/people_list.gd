extends Control
## List of woodlings: picture, name, workplace, what they are doing, strength.
## One control draws all rows, and only those that are in sight, so a village
## of 180 costs no more than one of ten. Lives inside a ScrollContainer.

signal chosen(rid: int)

const Look = preload("res://scripts/ui/look.gd")
const Icons = preload("res://scripts/ui/icons.gd")
const Residents = preload("res://scripts/sim/residents.gd")
const Favors = preload("res://scripts/sim/favors.gd")
const WoodlingView = preload("res://scripts/view/woodling_view.gd")
const ROW := 56.0
const WIDE := 480.0  # from here on everything stands side by side
const ORDERS := {"frei": "Untätige zuerst", "arbeit": "Nach Arbeitsplatz", "tun": "Nach Tätigkeit", "name": "Nach Name", "kraft": "Müde zuerst"}

var game
var order := "frei"
var rows: Array = []       # residents; an empty dictionary is a free place
var hovered := -1

func _ready() -> void:
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_exited.connect(func(): hovered = -1; queue_redraw())
	var scroll := _scroll()
	if scroll != null: scroll.get_v_scroll_bar().value_changed.connect(func(_value): queue_redraw())

func _scroll() -> ScrollContainer:
	var up := get_parent()
	while up != null and not up is ScrollContainer: up = up.get_parent()
	return up

## Shows these woodlings, followed by free places. Under the mouse the order
## stays, so no row slips away before the click.
func fill(people: Array, free := 0) -> void:
	var known := {}
	for r in rows: if not r.is_empty(): known[r.id] = known.size()
	var same := known.size() == people.size()
	for r in people: if not known.has(r.id): same = false
	var list := people.duplicate()
	if same and hovered >= 0: list.sort_custom(func(a, b): return known[a.id] < known[b.id])
	else:
		var keys := {}
		for r in list: keys[r.id] = _key(r)
		list.sort_custom(func(a, b): return keys[a.id] < keys[b.id])
	rows = list
	for i in range(free): rows.append({})
	custom_minimum_size.y = rows.size() * ROW
	queue_redraw()

func _key(r: Dictionary) -> Array:
	var what: Array = Residents.doing(game.village, r)
	var first: Variant = 0
	match order:
		"frei": first = 0 if what[0] in ["frei", "frage"] else 1
		"arbeit": first = game.workplace_name(r) if r.job >= 0 else "~"
		"tun": first = what[1]
		"kraft": first = float(r.energy)
	return [first, game.resident_name(r), r.id]

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var at := int(event.position.y / ROW)
		if at != hovered:
			hovered = at
			queue_redraw()
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var i := int(event.position.y / ROW)
		if i >= 0 and i < rows.size() and not rows[i].is_empty(): chosen.emit(int(rows[i].id))
		accept_event()

func _draw() -> void:
	var from := 0
	var to := rows.size()
	var scroll := _scroll()
	if scroll != null:
		var hidden_above := scroll.global_position.y - global_position.y
		from = clampi(int(hidden_above / ROW), 0, rows.size())
		to = clampi(ceili((hidden_above + scroll.size.y) / ROW), from, rows.size())
	for i in range(from, to): _row(i)

func _write(at: Vector2, text: String, width: float, font_size: int, color := Look.INK) -> void:
	draw_string(get_theme_default_font(), at, text, HORIZONTAL_ALIGNMENT_LEFT, width, font_size, color)

func _row(i: int) -> void:
	var r: Dictionary = rows[i]
	var box := Rect2(0, i * ROW + 2, size.x, ROW - 4)
	if r.is_empty():
		draw_style_box(Look.slip(Color("efe3c6"), Color("cdb791")), box)
		_write(box.position + Vector2(12, 22), "Freier Platz", size.x - 20, 14, Color("6a5843"))
		_write(box.position + Vector2(12, 40), "Wird besetzt, sobald jemand frei ist", size.x - 20, 11, Color("6a5843"))
		return
	draw_style_box(Look.tile("hover" if i == hovered else "normal", r.id == game.inspected_resident), box)
	# Picture
	WoodlingView.rig.draw(self, WoodlingView.Rig.pose("idle", 0), 0.6, 0.8, int(r.variant), box.position + Vector2(25, 48))
	draw_set_transform(Vector2.ZERO)
	var f: Dictionary = Favors.of(game.village, r.id)
	if not f.is_empty(): Icons.draw_icon(self, "anliegen_an" if f.taken else "anliegen", Rect2(box.position + Vector2(33, 3), Vector2(16, 16)))
	var what: Array = Residents.doing(game.village, r)
	var x := 50.0
	var y := box.position.y
	var soft := Color("6a5843")
	if size.x >= WIDE:
		var part := (size.x - x - 70) / 3.0
		_write(Vector2(x, y + 31), game.resident_name(r), part - 8, 15)
		_write(Vector2(x + part, y + 31), game.workplace_name(r), part - 8, 13, soft)
		if what[0] != "": Icons.draw_icon(self, what[0], Rect2(x + part * 2, y + 15, 22, 22))
		_write(Vector2(x + part * 2 + 28, y + 31), what[1], part - 32, 13)
		_strength(Rect2(size.x - 66, y + 22, 54, 8), r.energy)
	else:
		_write(Vector2(x, y + 17), game.resident_name(r), size.x - x - 52, 14)
		_strength(Rect2(size.x - 44, y + 9, 34, 6), r.energy)
		_write(Vector2(x, y + 31), game.workplace_name(r), size.x - x - 8, 11, soft)
		if what[0] != "": Icons.draw_icon(self, what[0], Rect2(x, y + 34, 15, 15))
		_write(Vector2(x + 19, y + 46), what[1], size.x - x - 27, 12)

func _strength(bar: Rect2, share: float) -> void:
	draw_rect(bar.grow(1), Color("5a3a22"))
	draw_rect(bar, Color("cdb791"))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * share, bar.size.y)), Color("8fb04a") if share >= 0.25 else Color("d08a3a"))
