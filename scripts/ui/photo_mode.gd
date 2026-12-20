extends CanvasLayer
## Photo mode: the whole interface and every mark in the world is gone (the
## views ask `game.photo`), only a small bar is left, which no picture shows.

var game
var folder := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES).path_join("Mooswinkel")
var bar: PanelContainer
var note: Label
var open_button: Button
var old_mode := ""
var busy := false

func setup(owner_game) -> void:
	game = owner_game
	old_mode = game.mode
	game.mode = "Info"
	game.ui_layer.visible = false
	game.world.ground_revision = -1
	bar = PanelContainer.new()
	bar.theme = game.ui_theme
	add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 14)
	bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	bar.add_child(row)
	note = game._label("Ziehen und Mausrad: Ausschnitt wählen", row, 14)
	open_button = game._button("Ordner öffnen", row, func(): OS.shell_open(folder))
	open_button.visible = false
	game._button("Bild speichern (Eingabe)", row, save_picture)
	game._button("Zurück (Esc)", row, close)
	for button in row.get_children():
		if button is Button: button.focus_mode = Control.FOCUS_NONE

func close() -> void:
	if busy: return
	game.mode = old_mode
	game.ui_layer.visible = true
	game.world.ground_revision = -1
	game.photo = null
	game.dragging = false
	queue_free()

## True when the village must not see the event; moving and zooming stay with it.
func handle(event: InputEvent) -> bool:
	if event is InputEventKey:
		if not event.pressed or event.echo: return true
		match event.keycode:
			KEY_ESCAPE, KEY_F12: close()
			KEY_ENTER, KEY_KP_ENTER: save_picture()
			KEY_SPACE: game.village.speed = 1 if game.village.speed == 0 else 0
			KEY_F11: game._set_fullscreen(not game._is_fullscreen())
		return true
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT: game.dragging = event.pressed
		return event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]
	return false

func save_picture() -> void:
	if busy: return
	busy = true
	bar.visible = false
	# One frame without the bar.
	for i in range(2): await RenderingServer.frame_post_draw
	var picture := get_viewport().get_texture().get_image()
	bar.visible = true
	busy = false
	var path := free_name()
	DirAccess.make_dir_recursive_absolute(folder)
	var ok := picture.save_png(path) == OK
	note.text = "Gespeichert: Bilder/Mooswinkel/%s" % path.get_file() if ok else "Das Bild ließ sich nicht speichern: %s ist nicht beschreibbar." % folder
	open_button.visible = ok

## Never an existing file, also not for two pictures in one second.
func free_name() -> String:
	var stem := folder.path_join("Mooswinkel " + Time.get_datetime_string_from_system(false, true).replace(":", "-"))
	var path := stem + ".png"
	var number := 2
	while FileAccess.file_exists(path):
		path = "%s (%d).png" % [stem, number]
		number += 1
	return path
