extends Control
## The fishing game on a large painted stage: choice of bait and difficulty,
## casting by pulling, the bite, the fight and the result with stars. The
## rules live in sim/fishing.gd, rewards in sim/progress.gd. One stage pixel
## is one pixel of the 1344 x 768 pond picture; the stage is scaled to fit.

signal closed
signal sound(kind: String)

const Content = preload("res://scripts/data/content.gd")
const Fishing = preload("res://scripts/sim/fishing.gd")
const Progress = preload("res://scripts/sim/progress.gd")
const Rig = preload("res://scripts/anim/woodling_rig.gd")
const AnimDefs = preload("res://scripts/anim/anim_defs.gd")
const WorldView = preload("res://scripts/view/world_view.gd")

const SIZE := Vector2(1344, 768)
const FEET := Vector2(596, 748)
const FIGURE := 4.6
const SEASON_NAMES := ["Frühling", "Sommer", "Herbst", "Winter"]
const INK := Color("4b2f1e")
const PAPER := Color("fff4d9")
const SOUNDS := {"cast": "swish", "splash": "splash", "nibble": "work_bubble", "bite": "mini_hit", "early": "mini_miss", "warn": "rustle", "landed": "done", "snap": "mini_miss", "shaken": "mini_miss", "gone": "mini_miss"}
const TROUBLE := {"snap": "Die Schnur ist gerissen!", "shaken": "Er hat sich losgeschüttelt. Die Schnur war zu locker.", "gone": "Zu spät: Fisch und Köder sind weg."}

var village
var tier := 1
var worker: Dictionary = {}
var game = null              # sim/fishing.gd while a round is played
var level := "normal"
var bait := "wurm"
var season := 1
var night := false
var time := 0.0
var message := ""
var message_left := 0.0
var pulling := false
var pull_from := Vector2.ZERO
var pull_to := Vector2.ZERO
var rings: Array = []        # [position, age]
var haul: Array = []         # what the landed fish of this round brought
var tip := Vector2(660, 470)  # end of the rod, stage pixels
var grip := Vector2(640, 640)
var since_reel := 0.0
var pond: Texture2D
var pictures: Dictionary = {}
var rig = Rig.new()
var figure := Node2D.new()
var overlay := Node2D.new()
var panel := PanelContainer.new()
var leave := Button.new()
var level_buttons: Dictionary = {}
var bait_buttons: Dictionary = {}

func setup(model, hut_tier := 1, resident := {}) -> void:
	village = model
	tier = hut_tier
	worker = resident
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = false
	# Darkens the village and keeps clicks away from it: they go to the stage.
	var dim := ColorRect.new()
	dim.mouse_filter = Control.MOUSE_FILTER_PASS
	dim.color = Color(0.05, 0.08, 0.06, 0.72)
	dim.position = -SIZE * 3
	dim.size = SIZE * 7
	dim.show_behind_parent = true
	add_child(dim)
	figure.position = FEET
	figure.draw.connect(_draw_figure)
	add_child(figure)
	overlay.draw.connect(_draw_overlay)
	add_child(overlay)
	add_child(panel)
	panel.resized.connect(_centre_panel)
	leave.text = "Aufhören"
	leave.position = Vector2(SIZE.x - 140, 18)
	leave.size = Vector2(120, 40)
	leave.pressed.connect(close)
	add_child(leave)
	for kind in Content.FISH:
		var path := "res://assets/painted/mini/fisch_%s.png" % kind
		if ResourceLoader.exists(path): pictures[kind] = load(path)
	_look()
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
func _look() -> void:
	season = village.season()
	night = WorldView.night_factor(fmod(village.elapsed / 240.0 * 24.0 + 7.0, 24.0)) > 0.5
	pond = load("res://assets/painted/mini/teich_%s.png" % Content.TREE_SEASONS[season])

func close() -> void:
	if game != null and game.phase != "end" and not haul.is_empty(): Progress.fishing_end(village, haul.size())
	game = null
	closed.emit()

# ------------------------------------------------------------------ panels

func _label(text_value: String, parent: Node, font_size := 17) -> Label:
	var l := Label.new()
	l.text = text_value
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	parent.add_child(l)
	return l

func _fresh_panel() -> VBoxContainer:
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

func _row(parent: Node) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	return row

func _names(kinds: Array) -> String:
	return ", ".join(kinds.map(func(k): return Content.FISH[k].label))

func show_choice() -> void:
	game = null
	haul = []
	_look()
	var box := _fresh_panel()
	_label("Angeln", box, 30)
	_label("%s, %s. Jetzt beißen: %s." % [SEASON_NAMES[season], "Nacht" if night else "Tag", _names(Fishing.present(season, night))], box, 15)
	_label("Welcher Köder? Er reicht für drei Würfe.", box)
	var row := _row(box)
	bait_buttons = {}
	for key in Content.BAITS:
		var d: Dictionary = Content.BAITS[key]
		var button := Button.new()
		var price := "kostenlos"
		for good in d.cost: price = "%d %s (Lager: %d)" % [d.cost[good], village.NAMES[good], village.resources[good]]
		button.text = "%s\n%s\nlockt %s" % [d.label, price, _names(d.likes)]
		button.toggle_mode = true
		button.disabled = not village.afford(d.cost)
		if button.disabled and bait == key: bait = "wurm"
		button.custom_minimum_size = Vector2(290, 84)
		button.add_theme_font_size_override("font_size", 14)
		button.pressed.connect(func(): bait = key; _mark_bait())
		row.add_child(button)
		bait_buttons[key] = button
	_mark_bait()
	_label("Wie schwer soll es sein?", box)
	row = _row(box)
	level_buttons = {}
	var notes := {"leicht": "Ohne Zeitdruck", "normal": "Zügig anschlagen", "schwer": "Dünne Schnur"}
	for key in Content.MINI_LEVELS:
		var button := Button.new()
		button.text = "%s\n%s\nBelohnung %d %%" % [Content.MINI_LEVELS[key].label, notes[key], roundi(Content.MINI_LEVELS[key].reward * 100)]
		button.custom_minimum_size = Vector2(210, 84)
		button.add_theme_font_size_override("font_size", 15)
		button.pressed.connect(start.bind(key))
		row.add_child(button)
		level_buttons[key] = button
	_label("Fischbuch: %d von %d Arten" % [village.fish_book.size(), Content.FISH.size()], box)
	row = _row(box)
	row.add_theme_constant_override("separation", 4)
	for kind in Content.FISH:
		var entry: Array = village.fish_book.get(kind, [])
		var card := VBoxContainer.new()
		card.add_theme_constant_override("separation", 0)
		row.add_child(card)
		var picture := TextureRect.new()
		picture.texture = pictures.get(kind)
		picture.custom_minimum_size = Vector2(112, 52)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		if entry.is_empty(): picture.modulate = Color(0.1, 0.08, 0.05, 0.45)
		card.add_child(picture)
		_label("???\n" if entry.is_empty() else "%s\n%d cm" % [Content.FISH[kind].label, entry[1]], card, 13)
	_label("Drei gefangene Fische: Die Anglerhütten arbeiten eine Stunde lang 25 % schneller.", box, 14)
	leave.text = "Doch nicht"

func _mark_bait() -> void:
	for key in bait_buttons: bait_buttons[key].set_pressed_no_signal(key == bait)

func start(level_key: String, seed_value := -1) -> void:
	if not Progress.fishing_bait(village, bait): return
	level = level_key
	haul = []
	game = Fishing.new()
	game.event.connect(_on_event)
	game.setup(level, bait, season, night, seed_value)
	panel.hide()
	pulling = false
	leave.text = "Aufhören"

func _show_result() -> void:
	var stars := haul.size()
	Progress.fishing_end(village, stars)
	sound.emit("mini_done")
	var box := _fresh_panel()
	_label("★".repeat(stars) + "☆".repeat(3 - stars), box, 54).add_theme_color_override("font_color", Color("d99a1c"))
	_label(["Heute war nichts dabei.", "Ein Fisch ist im Korb!", "Zwei Fische sind im Korb!", "Drei von drei. Ein Meisterstück!"][stars], box, 24)
	for i in range(stars):
		var f: Dictionary = game.catches[i]
		_label("%s, %d cm: %s%s" % [Content.FISH[f.kind].label, f.cm, _pay_text(haul[i]), "  (neuer Rekord)" if haul[i].record else ""], box)
	if stars == 3: _label("Die Anglerhütten arbeiten jetzt eine Stunde lang 25 % schneller.", box, 15)
	var row := _row(box)
	for entry in [["Noch einmal", show_choice], ["Fertig", close]]:
		var button := Button.new()
		button.text = entry[0]
		button.custom_minimum_size = Vector2(190, 56)
		button.pressed.connect(entry[1])
		row.add_child(button)
	leave.text = "Fertig"

func _pay_text(pay: Dictionary) -> String:
	var parts: Array[String] = []
	if pay.stored > 0: parts.append("+%d %s" % [pay.stored, village.NAMES[pay.good]])
	if pay.coins > 0: parts.append("+%d Münzen (Lager voll, Rest verkauft)" % pay.coins)
	return ", ".join(parts)

# ------------------------------------------------------------------- play

func _on_event(kind: String) -> void:
	if SOUNDS.has(kind): sound.emit(SOUNDS[kind])
	match kind:
		"splash", "nibble", "bite": rings.append([float_position(), 0.0])
		"early": _say("Zu früh! Er hat nur geknabbert.")
		"landed":
			rings.append([Fishing.DOCK, 0.0])
			haul.append(Progress.fishing_catch(village, game.catches[-1], level, tier))
	if TROUBLE.has(kind): _say(TROUBLE[kind])

func _say(text_value: String) -> void:
	message = text_value
	message_left = 2.2

func _process(delta: float) -> void:
	advance(minf(delta, 0.1))

func advance(delta: float) -> void:
	time += delta
	message_left -= delta
	for ring in rings: ring[1] += delta
	rings = rings.filter(func(ring): return ring[1] < 1.4)
	if game != null and not panel.visible:
		game.advance(delta)
		since_reel += delta
		if game.phase == "fight" and game.holding and since_reel > 0.22:
			since_reel = 0.0
			sound.emit("work_press")
		if game.phase == "end": _show_result()
	queue_redraw()
	figure.queue_redraw()
	overlay.queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if game == null or panel.visible: return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed: press(event.position)
		else: release(event.position)
		accept_event()
	elif event is InputEventMouseMotion and pulling:
		pull_to = event.position

func press(at: Vector2) -> void:
	if game.phase == "aim":
		pulling = true
		pull_from = at
		pull_to = at
	else: game.press()

func release(at: Vector2) -> void:
	game.release()
	if not pulling: return
	pulling = false
	pull_to = at
	if game.phase != "aim": return
	if _pull().length() < 24.0: _say("Drücken, ziehen und dann loslassen.")
	else: game.cast(aim())

## Pulling back works like a sling, pulling towards the water like pointing.
func _pull() -> Vector2:
	var d := pull_from - pull_to
	return d if d.y <= 0.0 else -d

func aim() -> Vector2:
	return Fishing.reach(Fishing.DOCK + _pull() * 2.2)

func float_position() -> Vector2:
	if game == null: return Fishing.DOCK
	if game.phase == "fight": return game.hooked.pos
	return game.target

# ---------------------------------------------------------------- drawing

func _tint() -> Color:
	return Color(0.42, 0.5, 0.74) if night else Color.WHITE

func _draw() -> void:
	draw_rect(Rect2(Vector2(-7, -7), SIZE + Vector2(14, 14)), INK)
	draw_texture_rect(pond, Rect2(Vector2.ZERO, SIZE), false, _tint())
	if game != null:
		for f in game.fish: _draw_shadow(f, 0.5)
		if game.phase == "fight": _draw_shadow(game.hooked, 0.62)
	for ring in rings:
		var k: float = ring[1] / 1.4
		var s := Fishing.depth_scale(ring[0].y)
		draw_set_transform(ring[0], 0, Vector2(1, 0.45))
		for i in range(2): draw_arc(Vector2.ZERO, (12.0 + k * 62.0 - i * 12.0) * s, 0, TAU, 40, Color(1, 1, 1, (1.0 - k) * 0.7), 2.5, true)
		draw_set_transform(Vector2.ZERO)
	if night:
		# Lantern light on the jetty and a few fireflies.
		for i in range(40): draw_circle(Vector2(700, 716), 200.0 - i * 5.0, Color(1.0, 0.78, 0.4, 0.008))
		for i in range(12):
			var p := Vector2(90 + i * 107, 190 + 60 * sin(i * 2.4)) + Vector2(sin(time * 0.6 + i * 1.7) * 26, cos(time * 0.8 + i) * 14)
			draw_circle(p, 3.0, Color(0.85, 1.0, 0.5, 0.35 + 0.35 * sin(time * 2.0 + i * 2.1)))

## A fish from above as a dark shape below the surface, the body swaying.
func _draw_shadow(f: Dictionary, strength: float) -> void:
	var d: Dictionary = Content.FISH[f.kind]
	var s := Fishing.depth_scale(f.pos.y)
	var length := (62.0 + float(f.cm) * 1.05) * s
	var along := Vector2.from_angle(f.dir)
	var across := along.orthogonal()
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var widths := [0.12, 0.62, 0.95, 1.0, 0.85, 0.62, 0.4, 0.2, 0.75]
	for i in range(widths.size()):
		var t := i / float(widths.size() - 1)
		var sway := sin(time * (9.0 if f.shy > 0.0 else 4.5) - t * 4.0 + f.cm) * length * 0.07 * t * t
		var p: Vector2 = along * (0.5 - t) * length + across * sway
		var half: float = maxf(1.2, widths[i] * length * float(d.slim) * 0.5)
		left.append(p + across * half)
		right.append(p - across * half)
	right.reverse()
	left.append_array(right)
	draw_set_transform(f.pos, 0, Vector2(1, 0.62))
	draw_colored_polygon(left, Color(0.02, 0.13, 0.17, strength))
	draw_set_transform(Vector2.ZERO)

func _draw_figure() -> void:
	var anim := "idle"
	var frame := int(time * 4.0) % 8
	var look := Vector2(0.25, -1.0)
	if game != null:
		look = (float_position() if game.phase != "aim" else (aim() if pulling else Vector2(668, 380))) - FEET
		match game.phase:
			"aim":
				anim = "cast" if pulling else "fish_wait"
				frame = 3 if pulling else 0
			"fly":
				anim = "cast"
				frame = 4 + mini(3, int(game.timer * 8.0))
			"wait", "bite", "lost":
				anim = "fish_wait"
				frame = int(time * 3.0) % 8
			"fight":
				anim = "reel" if game.holding else "fish_wait"
				frame = int(time * 8.0) % 4 if game.holding else 0
			"landed":
				anim = "reel"
				frame = 7
	var pose: Dictionary = Rig.pose(anim, frame)
	pose.line = false
	pose.hooked = false
	if season == 3: pose.scarf = true
	# Seen from behind the rod would hide behind the body: the right hand
	# holds it out to the side and the stage draws a long, bending rod.
	if game != null:
		pose.tool = ""
		pose.hr = Vector3(7.6, 3.0, 6.5 + (0.5 * sin(time * 9.0) if game.phase == "fight" and game.holding else 0.0))
		pose.hl = Vector3(5.6, 4.6, 4.4) if game.phase == "fight" else Vector3(-5.9, 1.0, 3.2)
	figure.modulate = _tint().lerp(Color.WHITE, 0.35)
	rig.draw(figure, pose, atan2(look.x, look.y), FIGURE, int(worker.get("variant", 0)))
	if game == null: return
	grip = FEET + rig.P(rig.T(pose.hr))
	var side: float = clampf((float_position().x - grip.x) * 0.22, -90.0, 90.0)
	var lift := Vector2(26.0 + side, -215.0)
	if game.phase == "aim": lift = Vector2(105, -120) if pulling else Vector2(40, -205)
	elif game.phase == "fly" and game.timer < 0.25: lift = Vector2(side, -190)
	elif game.phase == "fight": lift += Vector2(side * 0.5, 70.0 * game.tension)
	tip = tip.lerp(grip + lift, 0.35)

func _draw_overlay() -> void:
	if game == null or panel.visible: return
	var font := get_theme_default_font()
	var in_water: bool = game.phase in ["wait", "bite"]
	_draw_rod()
	match game.phase:
		"aim":
			if pulling and _pull().length() >= 24.0:
				var to := aim()
				for i in range(1, 14):
					var t := i / 14.0
					overlay.draw_circle(tip.lerp(to, t) + Vector2(0, -90.0 * sin(PI * t)), 4.0, Color(1, 1, 1, 0.75))
				overlay.draw_set_transform(to, 0, Vector2(1, 0.45))
				overlay.draw_arc(Vector2.ZERO, 38.0 * Fishing.depth_scale(to.y), 0, TAU, 36, Color(1, 0.95, 0.5, 0.95), 4.0, true)
				overlay.draw_set_transform(Vector2.ZERO)
		"fly":
			var t: float = clampf(game.timer / 0.7, 0.0, 1.0)
			_draw_float(tip.lerp(game.target, t) + Vector2(0, -90.0 * sin(PI * t)), 0.0)
		"fight":
			var bend: float = (1.0 - game.tension) * 46.0
			var col := Color.WHITE.lerp(Color("e0301e"), smoothstep(0.55, 0.95, game.tension))
			_draw_line(tip, game.hooked.pos, bend, col, 2.0 + game.tension * 1.5)
			if game.running and int(time * 12.0) % 2 == 0: overlay.draw_circle(game.hooked.pos + Vector2(sin(time * 31) * 16, cos(time * 23) * 7), 4.0, Color(1, 1, 1, 0.85))
			_draw_tension(font)
		"landed": _draw_catch(font)
	if in_water:
		var dip := 0.0
		if game.phase == "bite": dip = 15.0
		elif game.nibbles > 0 and game.timer < 0.3: dip = 7.0 * sin(game.timer / 0.3 * PI)
		_draw_line(tip, game.target, 40.0, Color(1, 1, 1, 0.8), 1.6)
		_draw_float(game.target, dip)
		if game.phase == "bite":
			overlay.draw_string_outline(font, game.target + Vector2(-60, -34 - absf(sin(time * 9.0)) * 10), "!", HORIZONTAL_ALIGNMENT_CENTER, 120, 64, 12, PAPER)
			overlay.draw_string(font, game.target + Vector2(-60, -34 - absf(sin(time * 9.0)) * 10), "!", HORIZONTAL_ALIGNMENT_CENTER, 120, 64, Color("c8402f"))
	_draw_banner(font)
	overlay.draw_string_outline(font, Vector2(28, 62), "Köder", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 8, INK)
	overlay.draw_string(font, Vector2(28, 62), "Köder", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, PAPER)
	for i in range(Fishing.BAITS):
		overlay.draw_circle(Vector2(40 + i * 34, 86), 12.0, Color("c8402f") if i < game.baits else Color(0, 0, 0, 0.3))
		overlay.draw_arc(Vector2(40 + i * 34, 86), 12.0, 0, TAU, 24, PAPER, 2.5, true)

func _draw_rod() -> void:
	var straight := tip - grip
	var bow: float = 26.0 + (40.0 * game.tension if game.phase == "fight" else 0.0)
	var points := PackedVector2Array()
	for i in range(13):
		var t := i / 12.0
		points.append(grip - straight.normalized() * 22.0 + straight * t + Vector2(0, -bow * sin(PI * t) * 0.6))
	points[-1] = tip
	for i in range(12):
		overlay.draw_line(points[i], points[i + 1], INK, lerpf(11.0, 4.0, i / 11.0), true)
	for i in range(12):
		overlay.draw_line(points[i], points[i + 1], Color("8a5a32") if i < 3 else Color("c79a5c"), lerpf(7.0, 2.0, i / 11.0), true)
	overlay.draw_circle(grip, 9.0, INK)
	overlay.draw_circle(grip, 6.0, Color("9aa3a8"))

func _draw_line(from: Vector2, to: Vector2, sag: float, col: Color, width: float) -> void:
	var points := PackedVector2Array()
	for i in range(15):
		var t := i / 14.0
		points.append(from.lerp(to, t) + Vector2(0, sag * sin(PI * t)))
	overlay.draw_polyline(points, col, width, true)

func _draw_float(p: Vector2, dip: float) -> void:
	var s := Fishing.depth_scale(p.y) * 1.2
	var h := maxf(0.0, 17.0 - dip) * s
	overlay.draw_line(p, p + Vector2(0, -h - 8.0 * s), INK, 2.0 * s, true)
	if h > 0.5:
		overlay.draw_circle(p + Vector2(0, -h * 0.45), minf(9.0 * s, h * 0.6), Color("c8402f"))
		overlay.draw_circle(p + Vector2(0, -h * 0.75), minf(6.0 * s, h * 0.4), PAPER)

## Upright gauge beside the woodling: green is good, red tears the line.
func _draw_tension(font: Font) -> void:
	var bar := Rect2(942, 420, 34, 250)
	overlay.draw_rect(bar.grow(7), PAPER)
	overlay.draw_rect(bar.grow(7), INK, false, 3.0)
	for i in range(25):
		var t := (i + 0.5) / 25.0
		var col := Color("7fb04a") if t < 0.62 else (Color("e8b23a") if t < 0.84 else Color("d0452f"))
		if t > game.tension: col = col.lerp(PAPER, 0.75)
		overlay.draw_rect(Rect2(bar.position.x, bar.end.y - (i + 1) * 10.0, bar.size.x, 9.0), col)
	var y: float = bar.end.y - game.tension * bar.size.y
	overlay.draw_colored_polygon(PackedVector2Array([Vector2(bar.end.x + 4, y), Vector2(bar.end.x + 22, y - 10), Vector2(bar.end.x + 22, y + 10)]), INK)
	overlay.draw_string_outline(font, Vector2(890, 404), "Schnur", HORIZONTAL_ALIGNMENT_CENTER, 138, 20, 8, INK)
	overlay.draw_string(font, Vector2(890, 404), "Schnur", HORIZONTAL_ALIGNMENT_CENTER, 138, 20, PAPER)
	# The way to the jetty.
	var way := Rect2(1010, 644, 190, 18)
	overlay.draw_rect(way.grow(5), PAPER)
	overlay.draw_rect(way.grow(5), INK, false, 3.0)
	overlay.draw_rect(Rect2(way.position, Vector2(way.size.x * (1.0 - game.distance), way.size.y)), Color("4f9fb0"))
	overlay.draw_string_outline(font, Vector2(1010, 630), "Herangeholt", HORIZONTAL_ALIGNMENT_CENTER, 190, 18, 8, INK)
	overlay.draw_string(font, Vector2(1010, 630), "Herangeholt", HORIZONTAL_ALIGNMENT_CENTER, 190, 18, PAPER)

func _draw_catch(font: Font) -> void:
	var f: Dictionary = game.catches[-1]
	var pay: Dictionary = haul[-1]
	var rise := ease(minf(1.0, game.timer / 0.45), 0.3)
	var box := Rect2(392, lerpf(330, 170, rise), 560, 330)
	overlay.draw_rect(box, PAPER)
	overlay.draw_rect(box, INK, false, 4.0)
	if pictures.has(f.kind):
		var picture: Texture2D = pictures[f.kind]
		# Large fish fill the card, small ones look small.
		var room := Vector2(500, 190) * lerpf(0.62, 1.0, f.part)
		var k := minf(room.x / picture.get_width(), room.y / picture.get_height())
		var extent := picture.get_size() * k
		overlay.draw_set_transform(box.position + Vector2(280, 115), sin(time * 5.0) * 0.05)
		overlay.draw_texture_rect(picture, Rect2(-extent / 2, extent), false)
		overlay.draw_set_transform(Vector2.ZERO)
	overlay.draw_string(font, box.position + Vector2(0, 244), "%s, %d cm" % [Content.FISH[f.kind].label, f.cm], HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 30, INK)
	var note := "Neue Art im Fischbuch! " if pay.first else ("Neuer Rekord! " if pay.record else "")
	overlay.draw_string(font, box.position + Vector2(0, 278), note + _pay_text(pay), HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 19, Color("2b6b3b"))
	overlay.draw_string(font, box.position + Vector2(0, 312), "Klicken zum Weiterangeln" if game.baits > 0 else "Klicken für das Ergebnis", HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 16, INK)

func hint() -> String:
	if message_left > 0.0: return message
	match game.phase:
		"aim": return "Drücken, zurückziehen und loslassen. Wirf neben einen Schatten, nicht auf ihn."
		"fly": return "Und weg damit …"
		"wait": return "Er knabbert. Noch nicht!" if game.nibbles > 0 else "Warte, bis der Schwimmer untergeht."
		"bite": return "Jetzt klicken und festhalten!"
		"fight": return "Er zieht! Loslassen!" if game.running else "Achtung, gleich zieht er!" if game.warns() else "Festhalten holt ihn heran. Wird die Schnur rot: loslassen."
	return ""

func _draw_banner(font: Font) -> void:
	var text_value := hint()
	if text_value == "": return
	var width := font.get_string_size(text_value, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 48
	var box := Rect2((SIZE.x - width) / 2, 18, width, 48)
	var alarm: bool = game.phase == "bite" or (game.phase == "fight" and (game.running or game.warns()))
	overlay.draw_rect(box, Color("ffd98a") if alarm else PAPER)
	overlay.draw_rect(box, INK, false, 3.0)
	overlay.draw_string(font, box.position + Vector2(0, 33), text_value, HORIZONTAL_ALIGNMENT_CENTER, width, 24, INK)
