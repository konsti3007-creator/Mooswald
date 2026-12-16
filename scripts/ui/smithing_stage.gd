extends "res://scripts/ui/mini_stage.gd"
## The forge: hold for the bellows, then strike the glowing iron in time.
## A ring closes on the anvil for every blow. Rules: sim/smithing.gd.

const Smithing = preload("res://scripts/sim/smithing.gd")
const IRON := Vector2(682, 372)
const SOUNDS := {"tick": "work_press", "perfect": "pick", "good": "pick", "miss": "mini_miss", "hot": "mini_hit", "burnt": "mini_miss"}
const NAMES := {"axt": "Axt", "schluessel": "Schlüssel", "glocke": "Glocke", "gabel": "Heugabel", "laterne": "Laterne"}

var forge: Texture2D
var pictures := {}
var sparks: Array = []   # [position, velocity, age]
var blow := 0.0          # time left of the hammer blow
var verdict := ""
var verdict_left := 0.0

func _prepare() -> void:
	forge = picture("schmiede")
	for key in Smithing.PIECES: pictures[key] = picture("schmiede_" + key)

func _title() -> String: return "Schmieden"
func _notes() -> Dictionary: return {"leicht": "Ruhiger Takt", "normal": "Mit Zwischenschlägen", "schwer": "Schneller Takt"}

func _intro(box: VBoxContainer) -> void:
	label("Drei Durchgänge bis zum fertigen Werkstück: Halte gedrückt, bis das Eisen hell glüht,\nlass los und schlage dann im Takt zu: immer wenn der Ring die Linie trifft.", box, 16)

func _outro(box: VBoxContainer) -> void:
	label("Beste Güte: %d %%" % village.mini_best.get(kind, 0), box, 15)

func _begin(seed_value: int) -> bool:
	game = Smithing.new()
	game.event.connect(_on_event)
	game.setup(level, seed_value)
	sparks = []
	verdict_left = 0.0
	return true

func _on_event(what: String) -> void:
	if SOUNDS.has(what): sound.emit(SOUNDS[what])
	match what:
		"burnt": say("Zu heiß! Das Eisen ist angebrannt. Noch einmal, kürzer.")
		"perfect", "good":
			blow = 0.22
			for i in range(16 if what == "perfect" else 7): sparks.append([IRON + Vector2(randf_range(-50, 50), -6), Vector2(randf_range(-260, 260), randf_range(-330, -80)), 0.0])
	if what in ["perfect", "good", "miss"]:
		verdict = {"perfect": "Genau!", "good": "Gut", "miss": "Daneben"}[what]
		verdict_left = 0.5

func _show_result() -> void:
	var stars: int = game.stars()
	var quality := roundi(game.quality() * 100.0)
	var pay: Dictionary = Progress.pay(village, game.goods(Progress.growth(village, tier, level)))
	var record: bool = Progress.game_end(village, kind, hut.get("type", "Schmiede"), stars, quality)
	show_result(stars, ["Das wird noch einmal eingeschmolzen.", "%s: krumm, aber brauchbar.", "%s: gute Arbeit!", "%s: ein Meisterstück!"][stars] % ([] if stars == 0 else [NAMES[game.piece]]),
		[pay_text(pay), "Güte %d %%%s · %d genau, %d gut, %d daneben" % [quality, " (neuer Bestwert)" if record else "", game.counts.perfect, game.counts.good, game.counts.miss]])

func _step(delta: float) -> void:
	blow -= delta
	verdict_left -= delta
	for s in sparks:
		s[2] += delta
		s[1].y += 620.0 * delta
		s[0] += s[1] * delta
	sparks = sparks.filter(func(s): return s[2] < 0.7)
	game.advance(delta)
	if game.phase == "end" and blow < -0.5: _show_result()

func press(_at: Vector2) -> void:
	if game.phase == "strike": blow = maxf(blow, 0.16)
	game.press()

func release(_at: Vector2) -> void:
	game.release()

func hint() -> String:
	match game.phase:
		"heat":
			if not game.blowing and game.heat < Smithing.BRIGHT.x: return "Durchgang %d von %d: Halte gedrückt, der Blasebalg heizt." % [game.round_index + 1, Smithing.ROUNDS]
			return "Jetzt loslassen!" if game.heat >= Smithing.BRIGHT.x else "Weiter … das Eisen muss hell glühen."
		"strike": return "Hör auf den Takt …" if game.clock < game.notes[0].at - game.beat() * 0.6 else "Klicke, wenn der Ring die Linie trifft."
	return ""

func alarm() -> bool:
	return game.phase == "heat" and game.heat >= Smithing.BRIGHT.x

# ---------------------------------------------------------------- drawing

static func glow(heat: float) -> Color:
	if heat < 0.35: return Color("4a4a52").lerp(Color("8c2a1a"), heat / 0.35)
	if heat < 0.7: return Color("8c2a1a").lerp(Color("f07020"), (heat - 0.35) / 0.35)
	return Color("f07020").lerp(Color("ffe9a0"), (heat - 0.7) / 0.3)

func _draw() -> void:
	draw_backdrop(forge)
	if game == null: return
	# The hearth flares up with the bellows.
	var fire: float = 0.5 + (0.5 + 0.2 * sin(time * 12.0) if game.blowing else 0.12 * sin(time * 5.0))
	for i in range(20): draw_circle(Vector2(165, 560), 230.0 * fire * (1.0 - i / 22.0), Color(1.0, 0.5, 0.12, 0.018))

func _draw_figure() -> void:
	var anim := "idle"
	var frame := int(time * 4.0) % 8
	if game != null:
		if game.phase == "heat" and game.blowing:
			anim = "knead"
			frame = int(time * 10.0) % 8
		elif game.phase == "strike":
			anim = "knead"
			frame = 0
	draw_worker(anim, frame % 8, Vector2(905, 695), Vector2(-1, 0.35), 6.2)

func _draw_overlay() -> void:
	var font := get_theme_default_font()
	var heat: float = game.heat if game.phase == "heat" else 0.95 - 0.3 * clampf(game.clock / (float(game.notes[-1].at) + 0.6), 0.0, 1.0)
	if game.phase == "end": heat = 0.5
	_draw_iron(heat)
	_draw_hammer()
	for s in sparks: overlay.draw_circle(s[0], 4.0 * (1.0 - s[2] / 0.7) + 1.0, Color(1.0, 0.85, 0.4, 1.0 - s[2] / 0.7))
	if game.phase == "heat":
		var bar := Rect2(150, 250, 34, 260)
		card(bar.grow(7))
		for i in range(26): overlay.draw_rect(Rect2(bar.position.x, bar.end.y - (i + 1) * 10.0, 34, 9), glow((i + 0.5) / 26.0) if (i + 0.5) / 26.0 <= heat else Color("d9cba8"))
		var zone := Rect2(bar.position.x - 12, bar.end.y - Smithing.BRIGHT.y * 260.0, 58, (Smithing.BRIGHT.y - Smithing.BRIGHT.x) * 260.0)
		overlay.draw_rect(zone, GOOD, false, 5.0)
		write(Vector2(88, 232), "Glut", 20, 160)
	elif game.phase == "strike":
		# One closing ring for each of the next blows; the fixed ring is the mark.
		overlay.draw_arc(IRON, 62.0, 0, TAU, 48, INK, 10.0, true)
		overlay.draw_arc(IRON, 62.0, 0, TAU, 48, PAPER, 5.0, true)
		for n in game.notes:
			if n.hit != "": continue
			var left: float = n.at - game.clock
			if left > game.beat() * 1.6 or left < -0.35: continue
			var near := clampf(1.0 - left / (game.beat() * 1.6), 0.0, 1.0)
			overlay.draw_arc(IRON, maxf(10.0, 62.0 + left / game.beat() * 170.0), 0, TAU, 60, Color(1.0, 0.8, 0.25, 0.25 + 0.75 * near), 7.0, true)
		# The whole phrase as a row of dots.
		var last: float = game.notes[-1].at
		var line := Rect2(422, 640, 520, 46)
		card(line)
		for n in game.notes:
			var x: float = line.position.x + 24 + (line.size.x - 48) * n.at / last
			overlay.draw_circle(Vector2(x, line.get_center().y), 11.0, INK)
			overlay.draw_circle(Vector2(x, line.get_center().y), 8.0, {"": Color("efe2c2"), "perfect": Color("ffc93a"), "good": Color("8fc05a"), "miss": ALARM}[n.hit])
		var head: float = line.position.x + 24 + (line.size.x - 48) * minf(1.0, game.clock / last)
		overlay.draw_line(Vector2(head, line.position.y + 4), Vector2(head, line.end.y - 4), ALARM, 4.0)
	if verdict_left > 0.0: write(IRON + Vector2(-150, -96 - (0.5 - verdict_left) * 60), verdict, 38, 300, {"Genau!": Color("ffd24a"), "Gut": Color("c7e88f"), "Daneben": Color("ff9a86")}[verdict])
	card(Rect2(1120, 92, 196, 148))
	overlay.draw_string(font, Vector2(1120, 120), NAMES[game.piece], HORIZONTAL_ALIGNMENT_CENTER, 196, 19, INK)
	fitted(pictures[game.piece], Rect2(1150, 126, 136, 88))
	overlay.draw_string(font, Vector2(1120, 232), "Güte bisher: %d Punkte" % maxi(0, roundi(game.points)), HORIZONTAL_ALIGNMENT_CENTER, 196, 14, INK)

## The sledgehammer in the hands of the woodling: raised, down with a blow.
func _draw_hammer() -> void:
	if game.phase != "strike": return
	var hands := Vector2(858, 606)
	var down := clampf(blow / 0.08, 0.0, 1.0)
	overlay.draw_set_transform(hands, (IRON + Vector2(34, -26) - hands).angle() + 0.75 * (1.0 - down))
	for part in [[Rect2(-34, -8, 300, 16), Color("9a6a3c")], [Rect2(240, -44, 48, 88), Color("7d858c")]]:
		overlay.draw_rect(part[0], part[1])
		overlay.draw_rect(part[0], INK, false, 4.0)
	overlay.draw_rect(Rect2(246, -38, 12, 76), Color("a9b1b7"))
	overlay.draw_set_transform(Vector2.ZERO)

## From a bar to the finished piece: each round it takes more of its shape.
func _draw_iron(heat: float) -> void:
	var done: float = game.round_index
	if game.phase == "strike": done += clampf(game.clock / float(game.notes[-1].at), 0.0, 1.0)
	var color := glow(heat)
	if heat > 0.5:
		for i in range(10): overlay.draw_circle(IRON, 120.0 - i * 10.0, Color(1.0, 0.6, 0.2, 0.02 * heat))
	var flat := clampf(1.0 - done / 2.0, 0.0, 1.0)
	if flat > 0.0:
		var size := Vector2(96.0 + 30.0 * done, 26.0 - 6.0 * done)
		var bar := PackedVector2Array([IRON + Vector2(-size.x, -size.y / 2), IRON + Vector2(size.x, -size.y / 2), IRON + Vector2(size.x * 1.04, size.y / 2), IRON + Vector2(-size.x * 1.04, size.y / 2)])
		overlay.draw_colored_polygon(bar, Color(color, flat))
		bar.append(bar[0])
		overlay.draw_polyline(bar, Color(INK, flat), 3.5, true)
	if done > 0.8: fitted(pictures[game.piece], Rect2(IRON + Vector2(-84, -76), Vector2(168, 104)), overlay, Color(color * 1.25, clampf((done - 0.8) / 1.2, 0.0, 1.0)))
