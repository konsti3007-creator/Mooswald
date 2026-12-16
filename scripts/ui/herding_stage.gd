extends "res://scripts/ui/mini_stage.gd"
## The herding game: the dog runs to the pointer and drives the animals of
## this pen through the gate. Rules: sim/herding.gd.

const Herding = preload("res://scripts/sim/herding.gd")
const ANIMALS := {"Schafweide": "schaf", "Ziegenstall": "ziege", "Huehnerhof": "huhn"}
const HEIGHT := {"schaf": 80.0, "ziege": 88.0, "huhn": 54.0}
const COLS := 12  # columns of an animal sheet, see animals_view.gd

var meadow: Texture2D
var dog: Texture2D
var sheet: Texture2D
var stone: Texture2D
var species := "schaf"
var dog_left := true
var barked := 0.0

func _prepare() -> void:
	species = ANIMALS.get(hut.get("type", ""), "schaf")
	meadow = picture("wiese")
	dog = picture("hund")
	stone = picture("stein")
	sheet = load("res://assets/painted/tiere/%s.png" % species)

func _many() -> String: return Herding.KINDS[species].many
func _title() -> String: return "%s hüten" % _many()
func _notes() -> Dictionary: return {"leicht": "5 Tiere, ohne Zeitdruck", "normal": "7 Tiere", "schwer": "10 Tiere, viele Steine"}

func _intro(box: VBoxContainer) -> void:
	label("Die %s sind ausgebüxt! Der Hund läuft dorthin, wohin du zeigst.\nDie Tiere weichen ihm aus: Geh hinter sie und treibe sie durch das offene Tor." % _many(), box, 16)
	label({"schaf": "Schafe bleiben gern beisammen.", "ziege": "Ziegen sind schnell und eigensinnig.", "huhn": "Hühner laufen gern auseinander."}[species], box, 15)

func _begin(seed_value: int) -> bool:
	game = Herding.new()
	game.event.connect(_on_event)
	game.setup(level, species, seed_value)
	return true

func _on_event(what: String) -> void:
	if what == "home": sound.emit("mini_hit")
	else: _show_result()

func _pay(stars: int) -> Array:
	var pay: Dictionary = Progress.pay(village, game.goods(Progress.growth(village, tier, level)))
	# Score: animals first, then speed, so that a better round counts more.
	var score: int = game.at_home() * 100 + maxi(0, 300 - int(game.seconds))
	return [pay, Progress.game_end(village, kind, hut.get("type", "Schafweide"), stars, score)]

func _leave_early() -> void:
	if not game.ended and game.at_home() > 0: _pay(1)

func _show_result() -> void:
	var stars: int = game.stars()
	var result := _pay(stars)
	var lines: Array = [pay_text(result[0]), "%d von %d Tieren in %d Sekunden%s" % [game.at_home(), game.herd.size(), int(game.seconds), " (neuer Bestwert)" if result[1] else ""]]
	if stars == 2: lines.append("Drei Sterne gibt es bis %d Sekunden." % int(game.par()))
	show_result(stars, ["Alle noch draußen. Morgen klappt es.", "Einige sind schon daheim.", "Alle sind daheim!", "Alle daheim, und so schnell!"][stars], lines)

func _step(delta: float) -> void:
	game.advance(delta)
	if game == null or panel.visible: return
	if absf(game.dog_vel.x) > 12.0: dog_left = game.dog_vel.x < 0.0
	barked -= delta
	if barked <= 0.0 and game.dog_vel.length() > 120.0:
		barked = 0.45
		sound.emit("rustle")

func press(at: Vector2) -> void: game.goal = at
func drag(at: Vector2) -> void: game.goal = at

func hint() -> String:
	if game.seconds < 7.0: return "Geh mit dem Hund hinter die Tiere und treibe sie nach rechts zum Tor."
	return "Noch %d draußen." % (game.herd.size() - game.at_home())

# ---------------------------------------------------------------- drawing

func _draw() -> void:
	draw_backdrop(meadow, tint())

func _draw_overlay() -> void:
	var shade := tint().lerp(Color.WHITE, 0.3)
	# The back of the fence, then everything on the meadow by depth.
	_draw_pen(false, shade)
	var things: Array = []
	for r in game.rocks: things.append([r[0].y, "rock", r])
	for a in game.herd: things.append([a.pos.y, "animal", a])
	things.append([game.dog.y, "dog", null])
	things.sort_custom(func(a, b): return a[0] < b[0])
	for t in things:
		match t[1]:
			"rock": _draw_rock(t[2], shade)
			"animal": _draw_animal(t[2], shade)
			"dog": _draw_dog(shade)
	_draw_pen(true, shade)
	card(Rect2(24, 18, 190, 48))
	var limit: float = game.limit()
	var font := get_theme_default_font()
	overlay.draw_string(font, Vector2(24, 50), "Zeit: %d s%s" % [int(game.seconds), "" if limit == INF else " / %d" % int(limit)], HORIZONTAL_ALIGNMENT_CENTER, 190, 20, INK)

func _shadow(at: Vector2, width: float) -> void:
	overlay.draw_set_transform(at, 0, Vector2(1, 0.35))
	overlay.draw_circle(Vector2.ZERO, width, Color(0.05, 0.12, 0.03, 0.28))
	overlay.draw_set_transform(Vector2.ZERO)

## Further up on the meadow everything is a little smaller.
static func size_at(y: float) -> float:
	return remap(y, 200.0, 720.0, 0.78, 1.15)

func _draw_animal(a: Dictionary, shade: Color) -> void:
	var h: float = HEIGHT[species] * size_at(a.pos.y)
	var part := sheet.get_size() / Vector2(COLS, 2)
	var moving: bool = a.vel.length() > 8.0
	var column := int(fposmod(a.dist / (h * 0.5), 1.0) * COLS) % COLS if moving else 0
	var extent := Vector2(part.x / part.y, 1.0) * h * 1.12
	_shadow(a.pos, h * 0.42)
	overlay.draw_set_transform(a.pos, 0, Vector2(-1.0 if a.vel.x > 4.0 or (not moving and int(a.goal.x) % 2 == 0) else 1.0, 1.0))
	overlay.draw_texture_rect_region(sheet, Rect2(Vector2(-extent.x / 2, -extent.y), extent), Rect2(Vector2(column * part.x, 0.0 if moving else part.y), part), shade)
	overlay.draw_set_transform(Vector2.ZERO)

func _draw_dog(shade: Color) -> void:
	var at: Vector2 = game.dog
	var h := 84.0 * size_at(at.y)
	var running: bool = game.dog_vel.length() > 40.0
	var swing: float = game.dog_dist / 46.0
	var hop := absf(sin(swing)) * 13.0 if running else 0.0
	_shadow(at, h * 0.6)
	if dog == null: return
	var extent := Vector2(dog.get_width() * h / dog.get_height(), h)
	overlay.draw_set_transform(at - Vector2(0, hop), (sin(swing * 2.0) * 0.07 if running else 0.0) * (1.0 if dog_left else -1.0), Vector2(1.0 if dog_left else -1.0, 1.0))
	overlay.draw_texture_rect(dog, Rect2(Vector2(-extent.x / 2, -extent.y), extent), false, shade)
	overlay.draw_set_transform(Vector2.ZERO)

func _draw_rock(r: Array, shade: Color) -> void:
	var s: float = r[1]
	_shadow(r[0], s * 1.1)
	if stone == null: return
	var extent := Vector2(s * 2.5, s * 2.5 * stone.get_height() / stone.get_width())
	overlay.draw_texture_rect(stone, Rect2(r[0] + Vector2(-extent.x / 2, s * 0.35 - extent.y), extent), false, shade)

## Round wooden fence with an open gate on the left; front = nearer half.
func _draw_pen(front: bool, shade: Color) -> void:
	var count := 34
	var posts: Array = []
	for i in range(count + 1):
		var angle := TAU * i / count - PI
		var p := Herding.PEN + Vector2.from_angle(angle) * Herding.PEN_SIZE
		if Herding.in_gate(p) or (sin(angle) > 0.0) != front:
			posts.append(null)
			continue
		posts.append(p)
	if not front:
		overlay.draw_set_transform(Herding.PEN, 0, Vector2(1, Herding.PEN_SIZE.y / Herding.PEN_SIZE.x))
		overlay.draw_circle(Vector2.ZERO, Herding.PEN_SIZE.x, Color(0.72, 0.6, 0.36, 0.35))
		overlay.draw_set_transform(Vector2.ZERO)
	for i in range(count):
		if posts[i] == null or posts[i + 1] == null: continue
		for h in [16.0, 34.0]:
			overlay.draw_line(posts[i] - Vector2(0, h), posts[i + 1] - Vector2(0, h), INK, 10.0)
			overlay.draw_line(posts[i] - Vector2(0, h), posts[i + 1] - Vector2(0, h), Color("a87442") * shade, 6.0)
	for p in posts:
		if p == null: continue
		overlay.draw_line(p + Vector2(0, 4), p - Vector2(0, 46), INK, 13.0)
		overlay.draw_line(p + Vector2(0, 2), p - Vector2(0, 44), Color("8a5a32") * shade, 8.0)
