extends "res://scripts/ui/mini_stage.gd"
## The mining game: a cross-section of the mountain that scrolls down with
## the miner. A click walks and digs; the sign beside it shows the lamp oil.
## Rules: sim/mining.gd.

const Mining = preload("res://scripts/sim/mining.gd")
const TILE := 64.0
const SHAFT := 1088.0  # width of the mountain, the rest is the sign
const SKY := 230.0     # height of the meadow above the first row
const SOUNDS := {"dig": "pick", "find": "mini_hit", "oil": "lift", "support": "chop", "rockfall": "fall", "home": "done", "dark": "mini_miss"}

var camera := 0.0
var pointer := Vector2(-1, -1)
var meadow: Texture2D
var earth: Texture2D
var rock: Texture2D
var pictures := {}
var figure_at := Vector2.ZERO
var facing := Vector2(0, 1)

func _prepare() -> void:
	meadow = picture("bergwiese")
	earth = picture("erde")
	rock = picture("fels")
	for key in Mining.TREASURE.keys() + ["oel", "stuetze", "lampe"]: pictures[key] = picture("schatz_" + key)

func _title() -> String: return "Schürfen"
func _notes() -> Dictionary: return {"leicht": "Viel Öl, fester Berg", "normal": "Etwas lockeres Gestein", "schwer": "Wenig Öl, bröckelig"}

func _intro(box: VBoxContainer) -> void:
	label("Grabe dich in den Berg. Jeder Schritt und jeder Schlag kostet Lampenöl, und der Heimweg auch.\nJe tiefer, desto wertvoller. Geht das Licht aus, verlierst du die Hälfte deiner Funde.", box, 16)

func _outro(box: VBoxContainer) -> void:
	label("Bester Fund: %d Punkte. Es gibt kein Zeitlimit." % village.mini_best.get(kind, 0), box, 15)

func _begin(seed_value: int) -> bool:
	game = Mining.new()
	game.event.connect(_on_event)
	game.setup(level, tier, seed_value)
	camera = 0.0
	figure_at = _centre(game.miner)
	return true

func _on_event(what: String) -> void:
	if SOUNDS.has(what): sound.emit(SOUNDS[what])
	match what:
		"find": say("%s gefunden!" % Mining.TREASURE[game.found[-1]].label, 1.4)
		"oil": say("Eine Kanne Öl: +%d!" % Mining.CAN, 1.6)
		"support": say("Abgestützt. Hier fällt nichts mehr herunter.", 1.6)
		"rockfall": say("Steinschlag! Das kostet %d Öl." % Mining.ROCKFALL)
		"home", "dark": _show_result()

func _leave_early() -> void:
	# Going without climbing up counts like a lamp that went out.
	if game.ended == "" and not game.found.is_empty(): game._finish("home" if game.miner == Mining.EXIT else "dark")

func _show_result() -> void:
	var stars: int = game.stars()
	var pay: Dictionary = Progress.pay(village, game.goods(Progress.growth(village, tier, level)))
	Progress.note_treasures(village, game.found)
	var record: bool = Progress.game_end(village, kind, hut.get("type", "Bergwerk"), stars, game.value())
	var lines: Array = [pay_text(pay), "Wert der Funde: %d%s · tiefste Stelle: %d m" % [game.value(), " (neuer Bestwert)" if record else "", game.deepest * 2]]
	if stars < 3: lines.append("Für %d Sterne brauchst du %d." % [stars + 1, Mining.LEVELS[level].stars[stars]])
	show_result(stars, "Wieder am Tageslicht!" if game.ended == "home" else "Die Lampe ist ausgegangen. Im Dunkeln ging die Hälfte verloren.", lines)

func _step(delta: float) -> void:
	var before: Vector2i = game.miner
	game.advance(delta)
	if game == null or panel.visible: return
	if game.miner != before: facing = Vector2(game.miner - before)
	elif not game.plan.is_empty(): facing = Vector2(game.plan[0] - game.miner)
	figure_at = figure_at.move_toward(_centre(game.miner), delta * 620.0)
	camera = lerpf(camera, clampf(game.miner.y * TILE - 270.0, 0.0, Mining.ROWS * TILE + SKY - SIZE.y), minf(1.0, delta * 5.0))

func _centre(c: Vector2i) -> Vector2:
	return Vector2(c.x + 0.5, c.y + 0.5) * TILE + Vector2(0, SKY)

func cell_at(p: Vector2) -> Vector2i:
	if p.x < 0 or p.x >= SHAFT or p.y < 0 or p.y >= SIZE.y: return Vector2i(-1, -1)
	return Vector2i(int(p.x / TILE), floori((p.y + camera - SKY) / TILE))

func home_rect() -> Rect2: return Rect2(SHAFT + 26, 640, 204, 92)

func drag(at: Vector2) -> void:
	pointer = at

func press(at: Vector2) -> void:
	pointer = at
	if home_rect().has_point(at):
		game.go_home()
		return
	var c := cell_at(at)
	if Mining.inside(c) and game.plan.is_empty() and not game.go(c) and c != game.miner and not game.at(c).open: say("Da kommst du noch nicht hin: erst einen Weg graben.", 1.6)

func hint() -> String:
	var home: int = game.home_cost()
	if game.oil <= home + 6 and game.miner != Mining.EXIT: return "Das Öl wird knapp: Heimweg %d, übrig %d!" % [home, game.oil]
	if game.deepest == 0: return "Klicke auf die Erde neben oder unter dir, um zu graben."
	var c := cell_at(pointer)
	if Mining.inside(c) and game.visible(c) and not game.at(c).open and game.at(c).loose:
		return "Lockeres Gestein: Klick stützt es ab, sonst fällt es herunter." if game.supports > 0 else "Lockeres Gestein! Nicht direkt darunter graben."
	return ""

func alarm() -> bool:
	return game.oil <= game.home_cost() + 6

# ---------------------------------------------------------------- drawing

func _draw() -> void:
	draw_rect(Rect2(Vector2(-7, -7), SIZE + Vector2(14, 14)), INK)
	if game == null:
		_draw_choice()
		return
	draw_rect(Rect2(Vector2.ZERO, Vector2(SHAFT, SIZE.y)), Color("2a211c"))
	if camera < SKY and meadow != null:
		var shown := SKY - camera
		var k := meadow.get_height() / SKY
		draw_texture_rect_region(meadow, Rect2(0, 0, SHAFT, shown), Rect2(0, camera * k, meadow.get_width(), shown * k), tint())
	var first := maxi(0, floori((camera - SKY) / TILE))
	for y in range(first, mini(Mining.ROWS, first + 14)):
		for x in range(Mining.COLS):
			_draw_cell(Vector2i(x, y), Rect2(x * TILE, y * TILE + SKY - camera, TILE, TILE))
	_draw_light()

func _draw_cell(c: Vector2i, rect: Rect2) -> void:
	if rect.end.y < 0 or rect.position.y > SIZE.y: return
	var cell: Dictionary = game.at(c)
	var lit: bool = game.visible(c)
	var texture := rock if cell.kind == "stein" and not cell.open else earth
	var shade := Color(0.3, 0.25, 0.24) if cell.open else (Color.WHITE if lit else Color(0.2, 0.17, 0.18))
	var part := Rect2(Vector2(posmod(c.x, 16), posmod(c.y, 16)) * 64.0, Vector2(64, 64))
	if texture != null: draw_texture_rect_region(texture, rect, part, shade)
	else: draw_rect(rect, (Color("7d8a94") if cell.kind == "stein" and not cell.open else Color("a5764a")) * shade)
	if cell.open:
		for d in Mining.DIRS:
			var n: Vector2i = c + d
			if Mining.inside(n) and not game.at(n).open or n.y < 0 and c != Mining.EXIT:
				var a: Vector2 = rect.get_center() + (Vector2(d) + Vector2(d).orthogonal()) * TILE / 2
				var b: Vector2 = rect.get_center() + (Vector2(d) - Vector2(d).orthogonal()) * TILE / 2
				draw_line(a, b, Color("1c1512"), 5.0)
	elif lit:
		draw_rect(rect, Color(0.15, 0.08, 0.04, 0.35) if cell.kind == "erde" else INK, false, 2.0 if cell.kind == "erde" else 4.0)
		if cell.loot != "": fitted(pictures[cell.loot], rect.grow(-9), self)
		elif cell.oil: fitted(pictures.oel, rect.grow(-9), self)
		if cell.loose:
			var o := rect.position
			for crack in [[Vector2(8, 10), Vector2(26, 24), Vector2(20, 42), Vector2(34, 58)], [Vector2(26, 24), Vector2(46, 14), Vector2(58, 26)], [Vector2(20, 42), Vector2(6, 50)]]:
				var line := PackedVector2Array()
				for p in crack: line.append(o + p)
				draw_polyline(line, Color("1c1512"), 4.0)
				draw_polyline(line, Color("f0c060"), 1.5)
	elif game.glints(c):
		var k := 0.45 + 0.4 * sin(time * 4.0 + c.x * 2.0 + c.y)
		for d in [Vector2(9, 0), Vector2(0, 9)]: draw_line(rect.get_center() - d, rect.get_center() + d, Color(1, 0.95, 0.6, k), 2.5, true)

## Behind the choice: the mine entrance and what lies deep below it.
func _draw_choice() -> void:
	var top := SIZE.x * SKY / SHAFT
	for y in range(6):
		for x in range(11): if earth != null: draw_texture_rect_region(earth, Rect2(x * 128, top + y * 128, 128, 128).intersection(Rect2(Vector2.ZERO, SIZE)), Rect2(x * 64, y * 64, 64, minf(64, (SIZE.y - top - y * 128) / 2)), Color(0.8, 0.76, 0.72))
	if meadow != null: draw_texture_rect(meadow, Rect2(0, 0, SIZE.x, top), false, tint())
	var i := 0
	for key in Mining.TREASURE:
		fitted(pictures[key], Rect2([Vector2(70, 420), Vector2(110, 600), Vector2(1180, 440), Vector2(1120, 610), Vector2(330, 650), Vector2(900, 660)][i], Vector2(90, 90)), self)
		i += 1

## Warm light of the lamp, weaker with the last oil.
func _draw_light() -> void:
	var at := figure_at - Vector2(0, camera)
	var strength := clampf(float(game.oil) / game.oil_start * 1.4, 0.35, 1.0)
	for i in range(24): draw_circle(at, (190.0 - i * 7.5) * (0.7 + 0.3 * strength), Color(1.0, 0.75, 0.35, 0.009 * strength))

func _draw_figure() -> void:
	if game == null: return
	var anim := "idle"
	var frame := int(time * 4.0) % 8
	if not game.plan.is_empty():
		if game.at(game.plan[0]).open:
			anim = "walk"
			frame = int(time * 14.0) % 8
		else:
			anim = "mine"
			frame = int(time * 16.0) % 8
	draw_worker(anim, frame, figure_at + Vector2(0, TILE * 0.45 - camera), Vector2(facing.x, maxf(facing.y, 0.35)), 1.15)

func _draw_overlay() -> void:
	overlay.draw_rect(Rect2(SHAFT, 0, SIZE.x - SHAFT, SIZE.y), Color("6b4a30"))
	for i in range(5): overlay.draw_line(Vector2(SHAFT, 156 + i * 153), Vector2(SIZE.x, 156 + i * 153), Color("4b2f1e"), 3.0)
	overlay.draw_line(Vector2(SHAFT, 0), Vector2(SHAFT, SIZE.y), INK, 6.0)
	var x := SHAFT + 20
	var home: int = game.home_cost()
	write(Vector2(x, 100), "Lampenöl: %d" % game.oil, 24, 216)
	gauge(Rect2(x + 6, 116, 204, 22), float(game.oil) / game.oil_start, ALARM if game.oil <= home + 6 else Color("e8a92e"))
	# The share of the oil that the way home needs.
	overlay.draw_line(Vector2(x + 6 + 204.0 * minf(1.0, float(home) / game.oil_start), 112), Vector2(x + 6 + 204.0 * minf(1.0, float(home) / game.oil_start), 142), INK, 3.0)
	write(Vector2(x, 180), "Tiefe: %d m" % (game.miner.y * 2), 20, 216)
	write(Vector2(x, 222), "Stützen", 20, 216)
	for i in range(Mining.SUPPORTS): fitted(pictures.stuetze, Rect2(x + 10 + i * 66, 232, 60, 60), overlay, Color.WHITE if i < game.supports else Color(0, 0, 0, 0.3))
	write(Vector2(x, 340), "Funde: %d" % game.value(), 22, 216)
	var limits: Array = Mining.LEVELS[level].stars
	write(Vector2(x, 368), "★ %d   ★★ %d   ★★★ %d" % limits, 14, 216)
	var counts := {}
	for key in game.found: counts[key] = int(counts.get(key, 0)) + 1
	var i := 0
	for key in Mining.TREASURE:
		if not counts.has(key): continue
		var at := Vector2(x + 8 + i % 2 * 104, 384 + i / 2 * 76)
		fitted(pictures[key], Rect2(at, Vector2(58, 58)))
		write(at + Vector2(58, 42), "×%d" % counts[key], 20, -1, PAPER, HORIZONTAL_ALIGNMENT_LEFT)
		i += 1
	card(home_rect(), Color("ffd98a") if alarm() else PAPER)
	var font := get_theme_default_font()
	overlay.draw_string(font, home_rect().position + Vector2(0, 42), "Nach Hause", HORIZONTAL_ALIGNMENT_CENTER, 204, 24, INK)
	overlay.draw_string(font, home_rect().position + Vector2(0, 72), "kostet %d Öl" % home, HORIZONTAL_ALIGNMENT_CENTER, 204, 17, INK)
	# What a click here would do.
	var c := cell_at(pointer)
	if Mining.inside(c) and game.plan.is_empty() and c != game.miner:
		var price: int = game.cost(c)
		if price > 0:
			var rect := Rect2(c.x * TILE, c.y * TILE + SKY - camera, TILE, TILE)
			overlay.draw_rect(rect.grow(-2), Color(1, 0.95, 0.5, 0.95), false, 3.0)
			write(rect.position + Vector2(0, 58), "stützen" if not game.at(c).open and game.at(c).loose and game.supports > 0 else "−%d" % price, 16, TILE)
