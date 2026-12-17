extends "res://scripts/ui/mini_stage.gd"
## The baking game: customers at the hatch, ingredients on the shelf, the
## bowl on the table and three ovens. Rules: sim/baking.gd.

const Baking = preload("res://scripts/sim/baking.gd")
const BOWL := Vector2(640, 590)
const SOUNDS := {"order": "lift", "add": "drop", "wrong": "mini_miss", "knead": "work_stroke", "oven": "work_press", "golden": "mini_hit", "burnt": "mini_miss", "served": "done", "raw": "mini_miss", "left": "mini_miss"}

var room: Texture2D
var pictures := {}
var squeeze := 0.0      # the dough gives way when kneaded
var working := 0.0

func _prepare() -> void:
	room = picture("backstube")
	for key in Baking.RECIPES: pictures[key] = picture("gebaeck_" + key)

func recipes() -> int:
	return clampi(maxi(Baking.START_RECIPES, int(village.mini_best.get("rezepte", 0))), Baking.START_RECIPES, Baking.RECIPES.size())

func _title() -> String: return "Backen"
func _notes() -> Dictionary: return {"leicht": "Ohne Zeitdruck", "normal": "Gäste warten nicht ewig", "schwer": "Rezepte merken"}

func _intro(box: VBoxContainer) -> void:
	label("Sechs Gäste möchten etwas Frisches. Zutaten in der richtigen Reihenfolge in die Schüssel,\nkneten, backen und goldbraun herausholen. Drei Öfen gehen gleichzeitig.", box, 16)

func _outro(box: VBoxContainer) -> void:
	label("Rezepte: %d von %d. Ab zwei Sternen lernst du ein neues." % [recipes(), Baking.RECIPES.size()], box)
	var book := row(box)
	book.add_theme_constant_override("separation", 4)
	for i in range(Baking.RECIPES.size()):
		var key: String = Baking.RECIPES.keys()[i]
		var entry := VBoxContainer.new()
		book.add_child(entry)
		var shown := TextureRect.new()
		shown.texture = pictures[key]
		shown.custom_minimum_size = Vector2(104, 62)
		shown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		shown.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		if i >= recipes(): shown.modulate = Color(0.1, 0.08, 0.05, 0.45)
		entry.add_child(shown)
		label(Baking.RECIPES[key].label if i < recipes() else "???", entry, 12)

func _begin(seed_value: int) -> bool:
	game = Baking.new()
	game.event.connect(_on_event)
	game.setup(level, recipes(), seed_value)
	return true

func _on_event(what: String) -> void:
	if SOUNDS.has(what): sound.emit(SOUNDS[what])
	match what:
		"wrong": say("Das gehört nicht hinein! Noch einmal von vorn.")
		"burnt": say("Verbrannt! Nimm es heraus und back noch einmal.")
		"raw": say("Noch roh. Warte, bis es goldbraun ist.", 1.4)
		"served": say("Goldbraun und frisch, danke!" if game.served[-1][1] == 2 else "Danke! Nächstes Mal bitte goldbraun.", 1.6)
		"left": say("Ein Gast wollte nicht länger warten.")
		"knead": squeeze = 1.0
	if what in ["add", "knead"]: working = 0.6

func _pay() -> Dictionary:
	return Progress.pay(village, game.goods(Progress.growth(village, tier, level)))

func _leave_early() -> void:
	if not game.done() and not game.served.is_empty():
		_pay()
		Progress.game_end(village, kind, hut.get("type", "Baeckerei"), mini(2, game.stars()), game.points)

func _show_result() -> void:
	var stars: int = game.stars()
	var lines: Array = [pay_text(_pay()), "%d von %d Punkten, %d Gäste bedient" % [game.points, Baking.ORDERS * 2, game.served.size()]]
	var learned := ""
	if stars >= 2 and recipes() < Baking.RECIPES.size():
		learned = "Neues Rezept gelernt: %s!" % Baking.RECIPES[Baking.RECIPES.keys()[recipes()]].label
		Progress.learn_recipe(village, recipes() + 1)
	if Progress.game_end(village, kind, hut.get("type", "Baeckerei"), stars, game.points): lines[1] += " (neuer Bestwert)"
	if learned != "": lines.append(learned)
	show_result(stars, ["Das war nicht dein Tag.", "Ein paar Gäste gehen satt nach Hause.", "Die Backstube duftet!", "Das beste Brot im ganzen Wald!"][stars], lines)

func _step(delta: float) -> void:
	squeeze = maxf(0.0, squeeze - delta * 5.0)
	working -= delta
	game.advance(delta)
	if game.done(): _show_result()

# Places of everything that can be clicked.
func shelf_rect(i: int) -> Rect2:
	var line := [0, 0, 0, 1, 1, 1, 2, 2, 3, 3][i] as int
	var column := [0, 1, 2, 0, 1, 2, 0, 1, 0, 1][i] as int
	var wide := line < 2
	return Rect2(14 + column * (112 if wide else 168), [84, 212, 338, 464][line], 106 if wide else 160, 112)
func order_rect(i: int) -> Rect2: return Rect2(402 + i * 176, 78, 168, 112)
func oven_rect(i: int) -> Rect2: return Rect2(922 + i * 136, 330, 128, 150)

func press(at: Vector2) -> void:
	for i in range(Baking.INGREDIENTS.size()):
		if shelf_rect(i).has_point(at): game.add(Baking.INGREDIENTS[i]); return
	for i in range(game.orders.size()):
		if order_rect(i).has_point(at): game.choose(game.orders[i].id); return
	for i in range(Baking.OVENS):
		if oven_rect(i).has_point(at): game.take(i); return
	if at.distance_to(BOWL) < 150.0: game.knead()

func hint() -> String:
	for i in range(Baking.OVENS): if game.state(i) == "golden": return "Goldbraun! Schnell herausnehmen."
	if game.mixed(): return "Alle Öfen sind voll. Nimm erst etwas heraus." if game.kneaded >= Baking.KNEADS else "Jetzt kneten: Klicke %d-mal auf den Teig." % (Baking.KNEADS - game.kneaded)
	if game.active > 0: return "Wie war das Rezept? Die nächste Zutat bitte." if game.covered() else "Nächste Zutat: %s" % village.NAMES[game.steps()[game.bowl.size()]]
	return "Warte, bis es goldbraun ist." if game.ovens.any(func(b): return not b.is_empty()) else "Gleich kommt der nächste Gast."

func alarm() -> bool:
	return [0, 1, 2].any(func(i): return game.state(i) == "golden")

# ---------------------------------------------------------------- drawing

func _draw() -> void:
	draw_backdrop(room)

func _draw_figure() -> void:
	draw_worker("knead" if working > 0.0 else "idle", int(time * (9.0 if working > 0.0 else 4.0)) % 8, Vector2(1080, 748), Vector2(-1, 0.45), 4.2)

func _draw_overlay() -> void:
	var font := get_theme_default_font()
	for i in range(Baking.INGREDIENTS.size()):
		var rect := shelf_rect(i)
		var key: String = Baking.INGREDIENTS[i]
		var next: bool = game.active > 0 and not game.mixed() and not game.covered() and game.steps()[game.bowl.size()] == key
		overlay.draw_rect(rect, Color(1, 0.85, 0.45, 0.95) if next else Color(1, 0.96, 0.85, 0.82))
		overlay.draw_rect(rect, INK, false, 4.0 if next else 2.0)
		Icons.draw_icon(overlay, key, Rect2(rect.get_center() - Vector2(34, 46), Vector2(68, 68)))
		overlay.draw_string(font, rect.position + Vector2(0, 103), village.NAMES[key], HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 16, INK)
	for i in range(game.orders.size()):
		var o: Dictionary = game.orders[i]
		var rect := order_rect(i)
		# The guest looks through the hatch; sill and wall hide the feet.
		overlay.draw_set_transform(Vector2.ZERO)
		card(rect, Color("ffe7ad") if o.id == game.active else PAPER)
		fitted(pictures[o.recipe], Rect2(rect.position + Vector2(8, 4), Vector2(152, 66)))
		overlay.draw_string(font, rect.position + Vector2(0, 86), Baking.RECIPES[o.recipe].label, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 15, INK)
		var patience: float = Baking.LEVELS[level].patience
		if patience < INF: gauge(Rect2(rect.position + Vector2(12, 96), Vector2(144, 7)), 1.0 - o.waited / patience, ALARM if o.waited > patience * 0.7 else Color("7fb04a"))
	_draw_recipe(font)
	_draw_bowl()
	for i in range(Baking.OVENS): _draw_oven(i, font)
	write(Vector2(920, 320), "Öfen", 20, 400)
	card(Rect2(920, 92, 260, 44))
	overlay.draw_string(font, Vector2(920, 121), "Punkte: %d     Gäste: noch %d" % [game.points, game.to_come + game.orders.size()], HORIZONTAL_ALIGNMENT_CENTER, 260, 17, INK)

## The recipe as a strip of ingredients on the front of the table.
func _draw_recipe(font: Font) -> void:
	if game.active == 0: return
	var steps: Array = game.steps()
	var width := steps.size() * 92.0 + 190.0
	var strip := Rect2(640 - width / 2, 672, width, 84)
	card(strip)
	overlay.draw_string(font, strip.position + Vector2(8, 48), Baking.RECIPES[game.order(game.active).recipe].label, HORIZONTAL_ALIGNMENT_CENTER, 170, 18, INK)
	for i in range(steps.size()):
		var rect := Rect2(strip.position + Vector2(184 + i * 92, 8), Vector2(84, 68))
		var done: bool = i < game.bowl.size()
		overlay.draw_rect(rect, Color("cfe3a8") if done else (Color("ffd98a") if i == game.bowl.size() else Color("efe2c2")))
		overlay.draw_rect(rect, INK, false, 2.0)
		if done or not game.covered(): Icons.draw_icon(overlay, steps[i], Rect2(rect.get_center() - Vector2(28, 28), Vector2(56, 56)))
		else: overlay.draw_string(font, rect.position + Vector2(0, 48), "?", HORIZONTAL_ALIGNMENT_CENTER, 84, 38, INK)

func _draw_bowl() -> void:
	overlay.draw_set_transform(BOWL + Vector2(0, 46), 0, Vector2(1, 0.3))
	overlay.draw_circle(Vector2.ZERO, 112.0, Color(0.2, 0.12, 0.05, 0.25))
	overlay.draw_set_transform(Vector2.ZERO)
	if game.mixed():
		# A ball of dough that gives way under the hands.
		var flat := 1.0 + 0.28 * squeeze
		overlay.draw_set_transform(BOWL, 0.12 * sin(game.kneaded * 2.1), Vector2(flat, 0.72 / flat))
		overlay.draw_circle(Vector2.ZERO, 86.0, INK)
		overlay.draw_circle(Vector2.ZERO, 81.0, Color("ecd29a"))
		overlay.draw_circle(Vector2(-22, -26), 40.0, Color("f7e6bd"))
		overlay.draw_set_transform(Vector2.ZERO)
		return
	var bowl := PackedVector2Array()
	for i in range(21): bowl.append(BOWL + Vector2(cos(PI * i / 20.0) * 104.0, -18 + sin(PI * i / 20.0) * 74.0))
	overlay.draw_colored_polygon(bowl, Color("b98d5f"))
	overlay.draw_polyline(bowl, INK, 4.0, true)
	overlay.draw_set_transform(BOWL + Vector2(0, -18), 0, Vector2(1, 0.3))
	overlay.draw_circle(Vector2.ZERO, 108.0, INK)
	overlay.draw_circle(Vector2.ZERO, 103.0, Color("8d6540"))
	if not game.bowl.is_empty(): overlay.draw_circle(Vector2.ZERO, 60.0 + game.bowl.size() * 9.0, Color("f0dfb8"))
	overlay.draw_set_transform(Vector2.ZERO)
	for i in range(game.bowl.size()): Icons.draw_icon(overlay, game.bowl[i], Rect2(BOWL + Vector2(-26 + (i - (game.bowl.size() - 1) * 0.5) * 44, -58), Vector2(52, 52)))

func _draw_oven(i: int, font: Font) -> void:
	var rect := oven_rect(i)
	var state: String = game.state(i)
	overlay.draw_rect(rect, Color("3a241a"))
	overlay.draw_rect(rect, Color("ffd24a") if state == "golden" else INK, false, 6.0 if state == "golden" else 3.0)
	for k in range(6): overlay.draw_circle(rect.position + Vector2(64, 128), 52.0 - k * 7.0, Color(1.0, 0.45, 0.1, 0.07 + 0.02 * sin(time * 6.0 + i)))
	if state == "":
		overlay.draw_string(font, rect.position + Vector2(0, 82), "frei", HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 18, Color(1, 0.9, 0.7, 0.6))
		return
	var b: Dictionary = game.ovens[i]
	var tone := Color("fff0cf").lerp(Color.WHITE, clampf(b.t / Baking.GOLDEN, 0.0, 1.0))
	var color := {"raw": Color(1.5, 1.45, 1.3), "pale": Color(1.2, 1.15, 1.05), "golden": Color.WHITE, "burnt": Color(0.25, 0.2, 0.18)}[state] as Color
	fitted(pictures[b.recipe], Rect2(rect.position + Vector2(8, 20), Vector2(112, 84)), overlay, color * tone)
	overlay.draw_string(font, rect.position + Vector2(0, 124), {"raw": "roh", "pale": "blass", "golden": "goldbraun!", "burnt": "verbrannt"}[state], HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 17, PAPER)
	gauge(Rect2(rect.position + Vector2(12, 134), Vector2(104, 7)), b.t / Baking.GOLDEN, Color("ffd24a") if state == "golden" else Color("e88a3a"))
