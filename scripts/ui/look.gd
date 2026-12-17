extends RefCounted
## The moss-and-wood look of every window, button and sign. All parts are
## painted pictures from assets/painted/ui (tools/ui_teile.py cuts them).

const DIR := "res://assets/painted/ui/"
const INK := Color("3b2516")
const PALE := Color("fff3d6")
const PAPER := Color("fdf2d6")
const WARM := Color(1.0, 0.8, 0.62)  # boards that should stand out: leaving, pause

## A painted part that keeps its corners and repeats its sides mirrored, so
## the grain never smears however wide the window gets.
class Part extends StyleBox:
	var texture: Texture2D
	var from := Vector4()          # corner sizes in the picture: left, top, right, bottom
	var to := Vector4()            # the same corners on the screen; y = 0: follows the height
	var tint := Color.WHITE
	var paper := PAPER             # colour inside a frame
	var grow := Vector4()          # painted beyond the box: left, top, right, bottom
	var crest: Part                # title board on the upper edge
	var crest_height := 0.0

	func _outer(rect: Rect2) -> Rect2:
		return rect.grow_individual(grow.x, grow.y, grow.z, grow.w)

	func _get_draw_rect(rect: Rect2) -> Rect2:
		return _outer(rect).grow(crest_height)

	## Pieces along one axis: [screen start, screen length, picture start, picture length, mirrored].
	static func _cuts(size: float, picture: float, from_a: float, from_b: float, to_a: float, to_b: float, whole := false) -> Array:
		var k := minf(1.0, size / maxf(1.0, to_a + to_b))
		var a := to_a * k
		var b := to_b * k
		var out := []
		if a > 0.0: out.append([0.0, a, 0.0, from_a, false])
		var middle := size - a - b
		var source := picture - from_a - from_b
		if middle > 0.5:
			var natural := source * (a / from_a if from_a > 0.0 else middle / source)
			var n := 1 if whole else maxi(1, roundi(middle / natural))
			for i in range(n): out.append([a + middle * i / n, middle / n, from_a, source, i % 2 == 1])
		if b > 0.0: out.append([size - b, b, picture - from_b, from_b, false])
		return out

	func _draw(item: RID, rect: Rect2) -> void:
		var r := _outer(rect)
		var extent := texture.get_size()
		var on := to
		if to.y == 0.0:
			# A board: the ends keep their shape at every height.
			var k := r.size.y / extent.y
			on = Vector4(from.x * k, 0, from.z * k, 0)
		var columns := _cuts(r.size.x, extent.x, from.x, from.z, on.x, on.z)
		var rows := _cuts(r.size.y, extent.y, from.y, from.w, on.y, on.w)
		# The frame itself is open; its logs take a third of a corner.
		if to.y > 0.0: RenderingServer.canvas_item_add_rect(item, r.grow(-minf(on.x, minf(r.size.x, r.size.y) * 0.5) * 0.2), paper)
		for c in columns:
			for w in rows:
				if to.y > 0.0 and c[2] == from.x and w[2] == from.y: continue
				# A negative size mirrors the piece.
				var flip := Vector2(-1.0 if c[4] else 1.0, -1.0 if w[4] else 1.0)
				RenderingServer.canvas_item_add_texture_rect_region(item, Rect2(r.position + Vector2(c[0], w[0]), Vector2(c[1], w[1]) * flip), texture.get_rid(), Rect2(c[2], w[2], c[3], w[3]), tint)
		if crest != null:
			var wide := minf(r.size.x * 0.72, 420.0)
			crest._draw(item, Rect2(r.get_center().x - wide / 2, r.position.y - crest_height * 0.28, wide, crest_height))

static var _parts := {}

static func picture(file: String) -> Texture2D:
	return load(DIR + file + ".png")

## Frame of logs with moss corners; `corner` is the size of a corner on screen.
static func frame(corner: float, margin: float) -> Part:
	var p := Part.new()
	p.texture = sized("rahmen", roundi(corner * 2.0 / CORNER))
	p.from = Vector4.ONE * p.texture.get_width() * CORNER
	p.to = Vector4.ONE * corner
	p.set_content_margin_all(margin)
	return p

## Share of the frame picture that one corner takes.
const CORNER := 0.262

static func board(file: String, tint := Color.WHITE, side := 12.0, upright := 6.0) -> Part:
	var p := Part.new()
	p.texture = sized(file, 72 * picture(file).get_width() / picture(file).get_height())
	var cap := p.texture.get_height() * 0.5
	p.from = Vector4(cap, 0, cap, 0)
	p.tint = tint
	p.content_margin_left = side
	p.content_margin_right = side
	p.content_margin_top = upright
	p.content_margin_bottom = upright
	return p

## Parts for drawing by hand (map signs, cards of the mini-games).
static func part(key: String) -> Part:
	if not _parts.has(key):
		match key:
			"sign": _parts[key] = board("brett")
			"card": _parts[key] = frame(24, 8)
	return _parts[key]

## Card in the mini-games: log frame around a field of the given colour.
static func card(canvas: CanvasItem, rect: Rect2, color := PAPER) -> void:
	var p := part("card")
	p.paper = color
	p.to = Vector4.ONE * clampf(minf(rect.size.x, rect.size.y) * 0.26, 10.0, 28.0)
	p.draw(canvas.get_canvas_item(), rect.grow(4))

static func sign_board(canvas: CanvasItem, rect: Rect2) -> void:
	part("sign").draw(canvas.get_canvas_item(), rect)

static func flat(color: Color, radius := 6, side := 8.0, upright := 6.0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.content_margin_left = side
	box.content_margin_right = side
	box.content_margin_top = upright
	box.content_margin_bottom = upright
	return box

## Parchment slip with a thin wooden edge: catalog cards, list rows, fields.
static func slip(color := Color("f7e9c6"), edge := Color("b08a58"), width := 1, side := 8.0, upright := 6.0) -> StyleBoxFlat:
	var box := flat(color, 8, side, upright)
	box.border_color = edge
	box.set_border_width_all(width)
	return box

## Tile to choose from (crops, catalog); the chosen one is green with a thick edge.
static func tile(state: String, chosen := false) -> StyleBoxFlat:
	var color := Color({"normal": "f7e9c6", "hover": "fff5d8", "pressed": "dfe5b4", "disabled": "e6dcc4"}[state])
	return slip(Color("d9e3a8") if chosen else color, Color("6f9140") if chosen else Color("a98355"), 3 if chosen else 1, 6, 5)

static func theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 15
	t.set_stylebox("panel", "PanelContainer", frame(40, 20))
	t.set_stylebox("panel", "TooltipPanel", frame(22, 13))
	t.set_stylebox("panel", "PopupMenu", frame(26, 14))
	# Dialogs: the window frame with the title board is painted outside the
	# window itself, the inside stays empty so that the frame shows through.
	var inside := StyleBoxEmpty.new()
	inside.set_content_margin_all(8)
	t.set_stylebox("panel", "AcceptDialog", inside)
	for state in ["embedded_border", "embedded_unfocused_border"]:
		var border := frame(62, 0)
		border.grow = Vector4(24, 34, 24, 24)
		border.crest = board("schild")
		border.crest_height = 42.0
		t.set_stylebox(state, "Window", border)
	t.set_constant("title_height", "Window", 50)
	t.set_font_size("title_font_size", "Window", 18)
	t.set_color("title_color", "Window", PALE)
	t.set_color("title_outline_modulate", "Window", INK)
	t.set_constant("title_outline_size", "Window", 4)
	var close := small("zu", 34)
	t.set_icon("close", "Window", close)
	t.set_icon("close_pressed", "Window", close)
	t.set_constant("close_h_offset", "Window", 22)
	t.set_constant("close_v_offset", "Window", 42)
	for kind in ["Label", "TooltipLabel"]: t.set_color("font_color", kind, INK)
	# Buttons and lists to choose from are boards.
	for kind in ["Button", "OptionButton"]:
		t.set_stylebox("normal", kind, board("brett"))
		t.set_stylebox("hover", kind, board("brett", Color(1.1, 1.1, 1.02)))
		t.set_stylebox("pressed", kind, board("brett", Color(0.82, 0.95, 0.68)))
		t.set_stylebox("disabled", kind, board("brett_blass", Color.WHITE))
		var focus := flat(Color.TRANSPARENT, 8)
		focus.border_color = Color("6f9140")
		focus.set_border_width_all(2)
		t.set_stylebox("focus", kind, focus)
		for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: t.set_color(state, kind, INK)
		t.set_color("font_disabled_color", kind, Color("6a5843"))
	t.set_icon("arrow", "OptionButton", small("pfeil", 14))
	for state in ["up", "down"]:
		for how in ["", "_hover", "_pressed"]: t.set_color("%s%s_icon_modulate" % [state, how], "SpinBox", INK)
	# Check boxes
	for state in ["normal", "hover", "pressed", "disabled", "hover_pressed"]: t.set_stylebox(state, "CheckBox", flat(Color.TRANSPARENT, 6, 4, 4))
	t.set_stylebox("hover", "CheckBox", flat(Color("e4e2b8"), 6, 4, 4))
	t.set_stylebox("hover_pressed", "CheckBox", flat(Color("e4e2b8"), 6, 4, 4))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]: t.set_color(state, "CheckBox", INK)
	t.set_icon("unchecked", "CheckBox", small("kaestchen", 26))
	t.set_icon("checked", "CheckBox", small("kaestchen_an", 26))
	# Popup lists
	for state in ["font_color", "font_hover_color"]: t.set_color(state, "PopupMenu", INK)
	t.set_color("font_disabled_color", "PopupMenu", Color("9a8a72"))
	t.set_stylebox("hover", "PopupMenu", flat(Color("d5dfa8")))
	t.set_icon("radio_checked", "PopupMenu", small("blatt", 16))
	t.set_icon("radio_unchecked", "PopupMenu", small("leer", 16))
	# Tabs: plain boards, the open one carries moss.
	t.set_stylebox("panel", "TabContainer", _padded(StyleBoxEmpty.new(), 0, 10))
	for kind in ["TabBar", "TabContainer"]:
		t.set_font_size("font_size", kind, 12)
		t.set_stylebox("tab_selected", kind, board("schild", Color.WHITE, 7, 8))
		t.set_stylebox("tab_unselected", kind, board("brett", Color(0.97, 0.95, 0.92), 7, 8))
		t.set_stylebox("tab_hovered", kind, board("brett", Color(1.1, 1.1, 1.02), 7, 8))
		t.set_stylebox("tab_disabled", kind, board("brett_blass", Color.WHITE, 7, 8))
		t.set_stylebox("tab_focus", kind, StyleBoxEmpty.new())
		t.set_color("font_selected_color", kind, PALE)
		t.set_color("font_unselected_color", kind, INK)
		t.set_color("font_hovered_color", kind, INK)
	# Sliders, scroll bars, progress
	for kind in ["HSlider", "VSlider"]:
		t.set_stylebox("slider", kind, _trough(4))
		for state in ["grabber_area", "grabber_area_highlight"]: t.set_stylebox(state, kind, flat(Color("86a24b"), 5, 0, 4))
		for state in ["grabber", "grabber_highlight", "grabber_disabled"]: t.set_icon(state, kind, small("knauf", 26))
	for kind in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", kind, flat(Color("e3cfa2"), 5, 5, 5))
		t.set_stylebox("scroll_focus", kind, flat(Color("e3cfa2"), 5, 5, 5))
		for state in [["grabber", "9a6b3f"], ["grabber_highlight", "b07e4c"], ["grabber_pressed", "6f9140"]]:
			t.set_stylebox(state[0], kind, slip(Color(state[1]), Color("5a3a22"), 1, 5, 5))
	t.set_stylebox("background", "ProgressBar", flat(Color("6b4a30"), 4, 0, 0))
	t.set_stylebox("fill", "ProgressBar", flat(Color("8fb04a"), 4, 0, 0))
	# Number and text fields
	for state in ["normal", "focus", "read_only"]: t.set_stylebox(state, "LineEdit", slip(PAPER, Color("8a5f38"), 2, 8, 5))
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("caret_color", "LineEdit", INK)
	for kind in ["HSeparator", "VSeparator"]:
		var line := StyleBoxLine.new()
		line.color = Color("a98355")
		line.thickness = 2
		line.vertical = kind == "VSeparator"
		t.set_stylebox("separator", kind, line)
	return t

static func _padded(box: StyleBox, side: float, top: float) -> StyleBox:
	box.content_margin_left = side
	box.content_margin_right = side
	box.content_margin_top = top
	return box

static func _trough(half: float) -> StyleBoxFlat:
	return slip(Color("8a6543"), Color("5a3a22"), 1, 0, half)

## Painted picture shrunk to a width of about twice its size on the screen:
## windows draw without mipmaps, larger pictures would flicker at the edges.
static func sized(file: String, width: int) -> ImageTexture:
	var key := "%s_%d" % [file, width]
	if not _parts.has(key):
		var image := picture(file).get_image()
		if image.is_compressed(): image.decompress()
		image.resize(width, width * image.get_height() / image.get_width(), Image.INTERPOLATE_LANCZOS)
		_parts[key] = ImageTexture.create_from_image(image)
	return _parts[key]

## Painted picture as an icon of a fixed size.
static func small(file: String, size: int) -> Texture2D:
	var icon: ImageTexture = sized(file, size * 2)
	icon.set_size_override(Vector2i(size, size))
	return icon

## A dialog in this look: its inside lets the painted frame show through.
static func dress(dialog: Window, look: Theme) -> void:
	dialog.theme = look
	dialog.transparent_bg = true

## Opens a dialog so that frame and title board stay on the screen too.
static func open(dialog: Window, wanted: Vector2i, extent: Vector2) -> void:
	var room := Vector2i(extent) - Vector2i(60, 92)
	var size := wanted.max(Vector2i(dialog.get_contents_minimum_size())).min(room)
	dialog.popup(Rect2i(Vector2i(30, 62) + (room - size) / 2, size))
