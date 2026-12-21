extends AcceptDialog
## Conversation with somebody who is not a resident: an elder, a visitor, a
## child. Picture on the left, words and up to three buttons on the right.
## `source` rebuilds the content, so the window can follow what happens.

var game
var picture: Control
var words: Label
var task: Label
var hearts: Label
var buttons: HFlowContainer
var rename: HBoxContainer      # only for children
var new_name: LineEdit
var variant := 0
var small := false
var source := Callable()

func setup(owner_game, layer: CanvasLayer, look) -> void:
	game = owner_game
	look.dress(self, game.ui_theme)
	get_ok_button().hide()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	add_child(row)
	picture = Control.new()
	picture.custom_minimum_size = Vector2(130, 190)
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	picture.draw.connect(func():
		picture.draw_style_box(look.slip(Color("dfe8c0"), Color("8a5f38"), 2), Rect2(Vector2.ZERO, picture.size))
		var pose: Dictionary = game.world.WoodlingView.Rig.pose("idle", 0)
		if small: pose.kid = true
		game.world.WoodlingView.rig.draw(picture, pose, 0.5, 2.0 if small else 2.7, variant, Vector2(65, 168)))
	row.add_child(picture)
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 10)
	row.add_child(side)
	hearts = game._label("", side, 14)
	words = game._label("", side, 17)
	task = game._label("", side, 14)
	for label in [hearts, words, task]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = 440
	rename = HBoxContainer.new()
	side.add_child(rename)
	new_name = LineEdit.new()
	new_name.max_length = 16
	new_name.custom_minimum_size.x = 180
	rename.add_child(new_name)
	game._button("Name ändern", rename, func(): source.call().rename.call(new_name.text); refresh(); game._update_ui())
	buttons = HFlowContainer.new()
	side.add_child(buttons)
	layer.add_child(self)

## `make` returns {title, variant, hearts, words, task, buttons}; a button is
## [text, what happens, why it is locked ("" = free)].
func talk(make: Callable) -> void:
	source = make
	refresh()
	var d: Dictionary = source.call()
	if d.has("rename"): new_name.text = d.title
	game._popup(self, Vector2i(640, 260))

func refresh() -> void:
	var d: Dictionary = source.call()
	if d.is_empty():
		hide()
		return
	title = d.title
	variant = d.variant
	small = d.get("small", false)
	rename.visible = d.has("rename")
	hearts.text = d.get("hearts", "")
	hearts.visible = hearts.text != ""
	words.text = "„%s“" % d.words
	task.text = d.get("task", "")
	task.visible = task.text != ""
	for b in buttons.get_children(): b.queue_free()
	for b in d.buttons:
		var button: Button = game._button(b[0], buttons, func(): b[1].call(); game._update_ui())
		button.disabled = b[2] != ""
		button.tooltip_text = b[2]
	picture.queue_redraw()
