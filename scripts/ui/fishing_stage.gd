extends "res://scripts/ui/mini_stage.gd"
## The fishing game on the painted pond: choice of bait, casting by pulling,
## the bite, the fight and the catch. Rules: sim/fishing.gd.

const Fishing = preload("res://scripts/sim/fishing.gd")

const FEET := Vector2(596, 748)
const FIGURE := 4.6
const SEASON_NAMES := ["Frühling", "Sommer", "Herbst", "Winter"]
const SOUNDS := {"cast": "swish", "splash": "splash", "nibble": "work_bubble", "bite": "mini_hit", "early": "mini_miss", "warn": "rustle", "landed": "done", "snap": "mini_miss", "shaken": "mini_miss", "gone": "mini_miss"}
const TROUBLE := {"snap": "Die Schnur ist gerissen!", "shaken": "Er hat sich losgeschüttelt. Die Schnur war zu locker.", "gone": "Zu spät: Fisch und Köder sind weg."}

var bait := "wurm"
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
var bait_buttons: Dictionary = {}

func _prepare() -> void:
	figure.position = FEET
	for species in Content.FISH: pictures[species] = picture("fisch_" + species)

func look() -> void:
	super.look()
	pond = picture("teich_" + Content.TREE_SEASONS[season])

func _leave_early() -> void:
	if game.phase != "end" and not haul.is_empty(): Progress.game_end(village, kind, "Angler", haul.size(), haul.size())

# ------------------------------------------------------------------ panels

func _names(kinds: Array) -> String:
	return ", ".join(kinds.map(func(k): return Content.FISH[k].label))

func _title() -> String: return "Angeln"
func _notes() -> Dictionary: return {"leicht": "Ohne Zeitdruck", "normal": "Zügig anschlagen", "schwer": "Dünne Schnur"}

func _intro(box: VBoxContainer) -> void:
	haul = []
	label("%s, %s. Jetzt beißen: %s." % [SEASON_NAMES[season], "Nacht" if night else "Tag", _names(Fishing.present(season, night))], box, 15)
	label("Welcher Köder? Er reicht für drei Würfe.", box)
	var baits := row(box)
	bait_buttons = {}
	for key in Content.BAITS:
		var d: Dictionary = Content.BAITS[key]
		var price := "kostenlos"
		for good in d.cost: price = "%d %s (Lager: %d)" % [d.cost[good], village.NAMES[good], village.resources[good]]
		var choice := button("%s\n%s\nlockt %s" % [d.label, price, _names(d.likes)], baits, Vector2(290, 84), func(): bait = key; _mark_bait())
		choice.toggle_mode = true
		choice.disabled = not village.afford(d.cost)
		if choice.disabled and bait == key: bait = "wurm"
		bait_buttons[key] = choice
	_mark_bait()

func _outro(box: VBoxContainer) -> void:
	label("Fischbuch: %d von %d Arten" % [village.fish_book.size(), Content.FISH.size()], box)
	var book := row(box)
	book.add_theme_constant_override("separation", 4)
	for species in Content.FISH:
		var entry: Array = village.fish_book.get(species, [])
		var entry_box := VBoxContainer.new()
		entry_box.add_theme_constant_override("separation", 0)
		book.add_child(entry_box)
		var shown := TextureRect.new()
		shown.texture = pictures.get(species)
		shown.custom_minimum_size = Vector2(112, 52)
		shown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		shown.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		if entry.is_empty(): shown.modulate = Color(0.1, 0.08, 0.05, 0.45)
		entry_box.add_child(shown)
		label("???\n" if entry.is_empty() else "%s\n%d cm" % [Content.FISH[species].label, entry[1]], entry_box, 13)
	label("Drei gefangene Fische: Die Anglerhütten arbeiten eine Stunde lang 25 % schneller.", box, 14)

func _mark_bait() -> void:
	for key in bait_buttons: bait_buttons[key].set_pressed_no_signal(key == bait)

func _begin(seed_value: int) -> bool:
	if not Progress.fishing_bait(village, bait): return false
	haul = []
	game = Fishing.new()
	game.event.connect(_on_event)
	game.setup(level, bait, season, night, seed_value)
	pulling = false
	return true

func _show_result() -> void:
	var stars := haul.size()
	Progress.game_end(village, kind, "Angler", stars, stars)
	var lines: Array = []
	for i in range(stars):
		var f: Dictionary = game.catches[i]
		lines.append("%s, %d cm: %s%s" % [Content.FISH[f.kind].label, f.cm, pay_text(haul[i]), "  (neuer Rekord)" if haul[i].record else ""])
	show_result(stars, ["Heute war nichts dabei.", "Ein Fisch ist im Korb!", "Zwei Fische sind im Korb!", "Drei von drei. Ein Meisterstück!"][stars], lines)

# ------------------------------------------------------------------- play

func _on_event(what: String) -> void:
	if SOUNDS.has(what): sound.emit(SOUNDS[what])
	match what:
		"splash", "nibble", "bite": rings.append([float_position(), 0.0])
		"early": say("Zu früh! Er hat nur geknabbert.")
		"landed":
			rings.append([Fishing.DOCK, 0.0])
			haul.append(Progress.fishing_catch(village, game.catches[-1], level, tier))
	if TROUBLE.has(what): say(TROUBLE[what])

func _step(delta: float) -> void:
	for ring in rings: ring[1] += delta
	rings = rings.filter(func(ring): return ring[1] < 1.4)
	game.advance(delta)
	since_reel += delta
	if game.phase == "fight" and game.holding and since_reel > 0.22:
		since_reel = 0.0
		sound.emit("work_press")
	if game.phase == "end": _show_result()

func drag(at: Vector2) -> void:
	if pulling: pull_to = at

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
	if _pull().length() < 24.0: say("Drücken, ziehen und dann loslassen.")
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

func _draw() -> void:
	draw_backdrop(pond, tint())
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
	figure.modulate = tint().lerp(Color.WHITE, 0.35)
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
	if pictures[f.kind] != null:
		var portrait: Texture2D = pictures[f.kind]
		# Large fish fill the card, small ones look small.
		var room := Vector2(500, 190) * lerpf(0.62, 1.0, f.part)
		var k := minf(room.x / portrait.get_width(), room.y / portrait.get_height())
		var extent := portrait.get_size() * k
		overlay.draw_set_transform(box.position + Vector2(280, 115), sin(time * 5.0) * 0.05)
		overlay.draw_texture_rect(portrait, Rect2(-extent / 2, extent), false)
		overlay.draw_set_transform(Vector2.ZERO)
	overlay.draw_string(font, box.position + Vector2(0, 244), "%s, %d cm" % [Content.FISH[f.kind].label, f.cm], HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 30, INK)
	var note := "Neue Art im Fischbuch! " if pay.first else ("Neuer Rekord! " if pay.record else "")
	overlay.draw_string(font, box.position + Vector2(0, 278), note + pay_text(pay), HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 19, Color("2b6b3b"))
	overlay.draw_string(font, box.position + Vector2(0, 312), "Klicken zum Weiterangeln" if game.baits > 0 else "Klicken für das Ergebnis", HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 16, INK)

func hint() -> String:
	match game.phase:
		"aim": return "Drücken, zurückziehen und loslassen. Wirf neben einen Schatten, nicht auf ihn."
		"fly": return "Und weg damit …"
		"wait": return "Er knabbert. Noch nicht!" if game.nibbles > 0 else "Warte, bis der Schwimmer untergeht."
		"bite": return "Jetzt klicken und festhalten!"
		"fight": return "Er zieht! Loslassen!" if game.running else "Achtung, gleich zieht er!" if game.warns() else "Festhalten holt ihn heran. Wird die Schnur rot: loslassen."
	return ""

func alarm() -> bool:
	return game.phase == "bite" or (game.phase == "fight" and (game.running or game.warns()))
