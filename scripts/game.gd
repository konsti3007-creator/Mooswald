extends Node2D
## Game shell: input, user interface, audio and save files.
## Simulation: village.gd (+ sim/), rendering: view/world_view.gd.
const Model = preload("res://scripts/village.gd")
const WorldView = preload("res://scripts/view/world_view.gd")
const Residents = preload("res://scripts/sim/residents.gd")
const Sfx = preload("res://scripts/audio/sfx.gd")
const Icons = preload("res://scripts/ui/icons.gd")
const Look = preload("res://scripts/ui/look.gd")
const ForestMap = preload("res://scripts/ui/forest_map.gd")
const Neighbors = preload("res://scripts/sim/neighbors.gd")
const PeopleList = preload("res://scripts/ui/people_list.gd")
const PhotoMode = preload("res://scripts/ui/photo_mode.gd")
const Feasts = preload("res://scripts/sim/feasts.gd")
const Weather = preload("res://scripts/sim/weather.gd")
const Stories = preload("res://scripts/sim/stories.gd")
const Visits = preload("res://scripts/sim/visits.gd")
const Families = preload("res://scripts/sim/families.gd")
const StoryData = preload("res://scripts/data/stories.gd")
const TalkWindow = preload("res://scripts/ui/talk_window.gd")
const Society = preload("res://scripts/sim/society.gd")
const Projects = preload("res://scripts/sim/projects.gd")
const Progress = preload("res://scripts/sim/progress.gd")
const Favors = preload("res://scripts/sim/favors.gd")
const Terrain = preload("res://scripts/sim/terrain.gd")
const Content = preload("res://scripts/data/content.gd")
const Guide = preload("res://scripts/sim/guide.gd")
const Storyline = preload("res://scripts/data/storyline.gd")
const TIP_AFTER := 60.0     # seconds without progress until a tip comes by itself
const TIP_SLOWEST := 300.0  # each further tip takes twice as long, up to this
const STAGES := {
	"angeln": preload("res://scripts/ui/fishing_stage.gd"),
	"schuerfen": preload("res://scripts/ui/mining_stage.gd"),
	"backen": preload("res://scripts/ui/baking_stage.gd"),
	"schmieden": preload("res://scripts/ui/smithing_stage.gd"),
	"hueten": preload("res://scripts/ui/herding_stage.gd"),
	"dorffest": preload("res://scripts/ui/festival_stage.gd"),
}
const TOP_GOODS := ["muenzen","nahrung","holz","stein","bretter","getreide","mehl","brot"]
const CATEGORY_ICONS := {"Wohnen":"wohnen","Bewohner":"bewohner","Ernte":"ernte","Tiere":"tiere","Handwerk":"handwerk","Bergbau":"bergbau","Gemeinde":"gemeinde","Wege":"wege","Natur":"natur"}
const TOOL_ICONS := {"Bauen":"bauen","Info":"info","Bewegen":"bewegen","Abriss":"abriss"}
const HELP_TEXT := "BERGBAU (ab Stufe 6): Köhlerei macht aus Holz Holzkohle. Lehmgrube und Sandgrube stehen am Wasser, das Bergwerk überall. Schmelze: Erz + Kohle → Barren. Schmiede: Barren → Werkzeug. Solange Werkzeug im Lager liegt, arbeiten alle Werkstätten 20 % schneller; es nutzt sich langsam ab. Töpferei, Glashütte, Weberei und Schmuckwerkstatt liefern Baustoffe und Handelsware.\n\nFORSCHUNG (ab Stufe 8): Die Waldschule schafft Wissen aus Beeren (Tinte) und Holz (Papier). Im Dorfbuch gibst du Wissen für Forschungen aus. Bibliothek, Universität und Akademie schalten weitere frei; die Meisterforschung der Akademie endet nie.\n\nGEMEINDEKASSE (ab Stufe 8): Mit dem Rathaus zahlen die Waldlinge Abgaben, jeder laufende Betrieb kostet 1 Münze Unterhalt je Dorftag. Die Waldsparkasse vergibt bis zu drei Kredite. Wer nicht zahlen kann, verliert entbehrliche Waren zum halben Preis und Bonität – aber nie das Dorf.\n\nNACHBARDÖRFER (ab Stufe 9): Das Handelskontor schickt Karawanen. Jedes Dorf zahlt für bestimmte Waren mehr; große Mengen drücken den Preis, die Nachfrage erholt sich über Tage. Lieferungen bringen Freundschaft: bessere Preise und ab Stufe 2 feste Handelsrouten.\n\nFAMILIEN UND ALTER: Waldlinge finden sich zu Paaren und bekommen in einem Haus ab Stufe 2 Kinder, solange alle satt sind. Kinder werden in einem Dorfjahr groß und ziehen in das nächste freie Bett; mit Waldschule arbeiten sie später schneller. Nach etwa fünf Dorfjahren schläft ein Waldling friedlich ein, nur vor Alter, nie vor Hunger. Der Erinnerungshain (Baumenü Gemeinde, kostenlos) bewahrt die Namen.\n\nEREIGNISSE: Alle zwei Dorftage geschieht etwas – Markttag, Fest, Sturm, Wanderhändler, Sternschnuppen.\n\nCHRONIK: Besondere Leistungen werden belohnt und ergeben den Dorfruf in Sternen."
const TILE := Vector2(72,36)
const SAVE := "user://village_v1.json"
const SETTINGS := "user://settings.cfg"
const NAMES := Content.FIRST_NAMES
const CATEGORIES := ["Wohnen","Bewohner","Ernte","Tiere","Handwerk","Bergbau","Gemeinde","Wege","Natur"]
var village = Model.new()  # the village on the screen
var home = null            # the own village while the player visits a neighbour
var home_view: Array = []  # camera place and zoom to come back to
var talk_window
var family_row: HFlowContainer  # mate, parents and children of the selected woodling
var doomed := -1                # family house that was clicked once for demolition
var story_box: VBoxContainer   # open tasks of the elders in the tab of the quests
var map_window: AcceptDialog
var forest_map: ForestMap
var visit_bar: ForestMap
var world: WorldView
var camera: Camera2D
var art: Dictionary = {}
var selected := "Weg"
var mode := "Info"  # nothing is built until the player opens the build menu
var category := "Wege"
var last_road := Vector2i(-1,-1)
var hover := Vector2i(-1,-1)
var hover_cell := Vector2i(-1,-1)  # building the next click would hit
var hover_resident := -1
var last_pick := Vector2(INF, INF)  # place of the last click, for going through hidden objects
var moving := Vector2i(-1,-1)
var inspected := Vector2i(-1,-1)
var inspected_resident := -1
var stats: Label
var status: Label
var quest_label: Label
var late_label: Label           # postponed quests
var groups := {}                # tab of the quests: key -> [heading, box]
var folded := {}                # keys of the groups the player has closed
var detail: Label
var people_label: Label
var people_tools: Control      # follow and workplace, for the selected woodling
var follow_button: CheckBox
var job_choice: OptionButton
var people_lists: Array = []   # in the tab and in the window of their own
var people_window: AcceptDialog
var crew_list: Control         # who works in the selected building
var friend_row: HBoxContainer  # hearts of the selected woodling
var talk_button: Button
var feast_button: Button
var favor_box: VBoxContainer   # open requests in the tab of the quests
var favor_window: AcceptDialog
var favor_rid := -1            # who is speaking in the window
var favor_parts := {}
var following := false         # the camera stays with the selected woodling
var flashes := true           # lightning lights up the picture
var rain: AudioStreamPlayer
var thundered := false
var show_doing := true         # what everybody does, as an icon over the head
var catalog: VBoxContainer
var xp_bar: ProgressBar
var clock_label: Label
var speed_buttons: Dictionary = {}
var grid := false
var dragging := false
var ui_timer := 0.0
var save_timer := 0.0
var dark := false
var show_status := true
var reset_dialog: ConfirmationDialog
var tips: AcceptDialog
var options: AcceptDialog
var quit_dialog: ConfirmationDialog
var wish_button: Button
var stock_label: Label
var crop_tiles: GridContainer  # one tile per crop, shown at a selected bed
var crop_all_button: Button
var catalog_info: Label
var sell_rows: Dictionary = {}
var crop_shown := ""          # what the tiles show now; they are rebuilt when it changes
var sweeping := false         # the pressed mouse or finger harvests what it passes
var last_sweep := Vector2.ZERO
var sow_notes := {}           # bed id: [time, state]; the search is not repeated every frame
var ui_theme: Theme
var catalog_level := 0
var category_selector: OptionButton
var right_tabs: TabContainer
var top_goods: HBoxContainer
var top_controls: HBoxContainer
var logo: TextureRect
var left_flow: VFlowContainer
var pause_sign: Button
var trade_label: Label
var upgrade_button: Button
var production_button: Button
var ambient: AudioStreamPlayer
var music: AudioStreamPlayer
var music_task := -1
var sfx: Node
var volumes := {"Master": 0.8, "Music": 0.5, "Ambience": 0.6, "SFX": 0.8}
var sound_on := false
var panels_visible := true
var layout_panels: Dictionary = {}
var main_panels: Array[Control] = []
var atlas: Texture2D
var happiness_label: Label
var first_start := false
var balance_table: RichTextLabel  # village book, page of the goods
var guide_chapter: Label
var guide_task: Label
var guide_text: Label
var guide_row: HBoxContainer
var guide_fold: Button
var guide_body := ""        # story or tip on show
var guide_state: Array = []  # progress when the tips last started over
var guide_view: Array = []   # camera at the start of the first steps
var stuck := 0.0             # seconds since the last progress or tip
var tip_wait := TIP_AFTER
var tip_level := 0
var res_labels: Dictionary = {}
var res_chips: Dictionary = {}
var level_label: Label
var pop_label: Label
var season_icon: Control
var weather_icon: Control
var tool_buttons: Dictionary = {}
var cat_buttons: Dictionary = {}
var drawer: Control
var drawer_title: Label
var drawer_open := false
var toast: Control
var toast_time := 0.0
var last_notice := ""
var ui_layer: CanvasLayer
var mini_button: Button
var minigame: Control
var photo: CanvasLayer       # open while the player takes pictures
var trees: Array = []  # tree picture per season (spring, summer, autumn, winter)
var tree_unripe: Array = []  # per sort: small green fruit, or null
var tree_fruits: Array = []  # per sort: the ripe fruit to draw over any season, or null
var tree_sorts: Array = []  # per sort: four season pictures; the first one is `trees`
var nature: Dictionary = {}  # small nature pictures by file name
var looks: Dictionary = {}  # kind -> picture keys of its versions
var night_art: Dictionary = {}  # night picture (same shapes, lit windows) for buildings with their own picture
var own_art: Dictionary = {}  # buildings with their own picture in assets/painted/haus
var site_art: Texture2D = preload("res://assets/painted/haus/Baustelle.png")
var book: AcceptDialog
var advice_label: Label
var festival_button: Button
var ui_scale := 1.0
var touches: Dictionary = {}  # finger index -> screen position
var book_tabs: TabContainer
var book_labels: Dictionary = {}
var research_buttons: Dictionary = {}
var loan_buttons: Array = []
var repay_buttons: Array = []
var trade_to: OptionButton
var trade_good: OptionButton
var trade_amount: SpinBox
var trade_bring: CheckBox
var trade_send: Button
var trade_route: Button
var offer_button: Button

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("34502d"))
	atlas = load("res://assets/painted/village-atlas.png")
	var ordering := ["Haus","Forsthaus","Saegewerk","Muehle","Baeckerei","Steinbruch","Imkerei","Beeren","Kochhaus","Gasthaus","Baum","Blumenbeet","Brunnen","Bank","Laterne","Strauch"]
	var cell_size := Vector2(atlas.get_size())/4.0
	for index in range(ordering.size()):
		var texture := AtlasTexture.new()
		texture.atlas = atlas
		texture.region = Rect2(Vector2(index%4,index/4)*cell_size,cell_size)
		texture.filter_clip = true
		art[ordering[index]] = texture
	art.Feld = load("res://assets/painted/feld/beet.png")
	art.Beeren = load("res://assets/painted/feld/beerengarten.png")
	own_art.Beeren = true
	for sort in Content.TREE_SORTS + Content.ORCHARD_SORTS:
		var fruit := "res://assets/painted/baum/%s_fruechte.png" % sort
		tree_fruits.append(load(fruit) if ResourceLoader.exists(fruit) else null)
		tree_unripe.append(load("res://assets/painted/baum/%s_unreif.png" % sort) if tree_fruits[-1] != null else null)
		tree_sorts.append(Content.TREE_SEASONS.map(func(season): return load("res://assets/painted/baum/%s_%s.png" % [sort, season])))
	trees = tree_sorts[0]
	for file in Content.NATURE_FILES: nature[file] = load("res://assets/painted/natur/%s.png" % file)
	art.Baum = trees[1]
	art.Wildbaum = art.Baum
	# Every specialist has an own painted house (AiFlix-generated, see docs/ART.md).
	var houses: Texture2D = load("res://assets/painted/special-houses.png")
	var house_cell := Vector2(houses.get_size()) / Vector2(4, 2)
	for index in range(8):
		var house_tex := AtlasTexture.new()
		house_tex.atlas = houses
		house_tex.region = Rect2(Vector2(index % 4, index / 4) * house_cell, house_cell)
		house_tex.filter_clip = true
		art[Model.SPECIAL_HOUSES[index]] = house_tex
	for kind in Model.DEFS:
		if Model.DEFS[kind].has("file"): art[kind] = nature[Model.DEFS[kind].file]
		if Model.DEFS[kind].has("own"):
			art[kind] = load("res://assets/painted/haus/%s.png" % Model.DEFS[kind].own)
			night_art[kind] = load("res://assets/painted/haus/nacht/%s.png" % Model.DEFS[kind].own)
			own_art[kind] = true
		if Model.DEFS[kind].has("tree"):
			art[kind] = load("res://assets/painted/baum/%s_reif.png" % Model.DEFS[kind].tree)
			own_art[kind] = true
		# A building's own picture replaces the borrowed one (and its colour cast and sign).
		var own := "res://assets/painted/haus/%s.png" % kind
		if ResourceLoader.exists(own):
			art[kind] = load(own)
			own_art[kind] = true
			var night := "res://assets/painted/haus/nacht/%s.png" % kind
			if ResourceLoader.exists(night): night_art[kind] = load(night)
			# Further versions of the same building: Haus_2.png, Haus_3.png ...
			looks[kind] = [kind]
			while ResourceLoader.exists("res://assets/painted/haus/%s_%d.png" % [kind, looks[kind].size() + 1]):
				var key := "%s_%d" % [kind, looks[kind].size() + 1]
				art[key] = load("res://assets/painted/haus/%s.png" % key)
				if ResourceLoader.exists("res://assets/painted/haus/nacht/%s.png" % key): night_art[key] = load("res://assets/painted/haus/nacht/%s.png" % key)
				looks[kind].append(key)
	for season in Content.TREE_SEASONS:
		var leaves := "res://assets/painted/haus/Dorflinde_%s.png" % season
		if not ResourceLoader.exists(leaves): continue
		art["Dorflinde_" + season] = load(leaves)
		night_art["Dorflinde_" + season] = load("res://assets/painted/haus/nacht/Dorflinde_%s.png" % season)
	for kind in Model.SPECIAL_HOUSES:
		if not art.has(kind): art[kind] = art.Haus
	# Placeholder pictures until own paintings exist (marked by their sign).
	for kind in Model.DEFS:
		if Model.DEFS[kind].has("art") and not own_art.has(kind): art[kind] = art[Model.DEFS[kind].art]
	camera = Camera2D.new()
	camera.position = cell_pos(Vector2i(14,11))
	camera.zoom = Vector2(1.0,1.0)
	add_child(camera)
	world = WorldView.new()
	add_child(world)
	world.setup(self)
	_setup_audio()
	_theme()
	_setup_ui()
	get_viewport().size_changed.connect(_layout_ui)
	# Wrapping bars settle a frame later; follow them.
	layout_panels.top.resized.connect(func(): _layout_ui.call_deferred())
	layout_panels.left.resized.connect(func(): _layout_ui.call_deferred())
	_layout_ui()
	_load_settings()
	if not _load(false):
		village.seed()
		first_start = true
	world.rebuild()
	_update_ui()
	var capture := ""
	var wait := 2.0
	for argument in OS.get_cmdline_user_args():
		if argument == "--capture": capture = "res://build/screenshot.png"
		elif argument.begins_with("--capture="): capture = argument.trim_prefix("--capture=")
		elif argument.begins_with("--zoom="): camera.zoom = Vector2.ONE * float(argument.trim_prefix("--zoom="))
		elif argument.begins_with("--focus="):
			var xy := argument.trim_prefix("--focus=").split(",")
			camera.position = world.grid_to_screen(Vector2(float(xy[0]), float(xy[1])))
		elif argument.begins_with("--wait="): wait = float(argument.trim_prefix("--wait="))
		elif argument == "--hide-ui":
			for panel in layout_panels.values(): panel.visible = false
		elif argument.begins_with("--speed="): village.speed = float(argument.trim_prefix("--speed="))
	if not capture.is_empty():
		await get_tree().create_timer(wait).timeout
		get_viewport().get_texture().get_image().save_png(capture)
		get_tree().quit()

func cell_pos(c: Vector2i) -> Vector2:
	return WorldView.grid_to_screen(Vector2(c))

func flat_grid(p: Vector2) -> Vector2:
	return Vector2(p.x / TILE.x + p.y / TILE.y, p.y / TILE.y - p.x / TILE.x)

## Place on the ground under a point of the picture, also on the hills.
func ground_at(p: Vector2) -> Vector2:
	var g := flat_grid(p)
	for i in range(12): g = flat_grid(p + Vector2(0, Terrain.lift(g)))
	return g

func world_cell(p: Vector2) -> Vector2i:
	return Vector2i((ground_at(p) + Vector2(0.5, 0.5)).floor())

# ------------------------------------------------------------------ theme/UI

func _theme() -> void:
	ui_theme = Look.theme()

func _panel(at: Vector2, size: Vector2, parent: Node, key: String) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.theme = ui_theme
	panel.position = at
	panel.custom_minimum_size = size
	parent.add_child(panel)
	layout_panels[key] = panel
	if key in ["left","right"]: main_panels.append(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation",7)
	panel.add_child(box)
	return box

func _label(text_value: String, parent: Node, font_size := 15) -> Label:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size",font_size)
	parent.add_child(label)
	return label

func _button(text_value: String, parent: Node, action: Callable) -> Button:
	var b := Button.new()
	b.text = text_value
	b.pressed.connect(action)
	parent.add_child(b)
	return b

## Round icon button with tooltip (toolbar, speed, menu).
func _icon_button(kind: String, tip: String, parent: Node, action: Callable, size_px := 40.0) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(size_px, size_px)
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(action)
	var icon := Icons.make(kind, size_px - 14.0)
	icon.position = Vector2(7, 7)
	b.add_child(icon)
	parent.add_child(b)
	return b

## Icon with a number (goods, population).
func _chip(kind: String, parent: Node) -> Label:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	parent.add_child(box)
	box.add_child(Icons.make(kind, 26))
	var l := _label("0", box, 16)
	l.custom_minimum_size.x = 30
	res_chips[kind] = box
	return l

## Narrow frame for bars and messages.
func _tight(panel_box: VBoxContainer, margin := 12) -> void:
	panel_box.get_parent().add_theme_stylebox_override("panel", Look.frame(26, margin))

func open_drawer(cat: String) -> void:
	if drawer_open and category == cat:
		drawer_open = false
	else:
		category = cat
		drawer_open = true
		mode = "Bauen"
		moving = Vector2i(-1,-1)
		_catalog()
	drawer.visible = drawer_open and panels_visible
	_update_ui()

func _setup_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	ui_layer = layer
	# --- top bar: logo, goods as icons with numbers, level, time, controls
	var top := _panel(Vector2(10,8),Vector2(1346,56),layer,"top")
	_tight(top, 13)
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	top.add_child(flow)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	flow.add_child(row)
	top_goods = row
	logo = TextureRect.new()
	logo.texture = load("res://assets/branding/logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(118, 50)
	row.add_child(logo)
	for k in TOP_GOODS: res_labels[k] = _chip(k, row)
	var more := _icon_button("lager", "Alle Waren und Verkauf (Reiter Lager)", row, func(): right_tabs.current_tab = 3; _show_right(true), 40)
	more.modulate = Color(1, 1, 1, 0.9)
	row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.alignment = BoxContainer.ALIGNMENT_END
	flow.add_child(row)
	top_controls = row
	var lvl := VBoxContainer.new()
	lvl.add_theme_constant_override("separation", 2)
	row.add_child(lvl)
	level_label = _label("Stufe 1", lvl, 15)
	xp_bar = ProgressBar.new()
	xp_bar.custom_minimum_size = Vector2(96, 7)
	xp_bar.show_percentage = false
	lvl.add_child(xp_bar)
	pop_label = _chip("waldlinge", row)
	var season_box := HBoxContainer.new()
	row.add_child(season_box)
	season_icon = Icons.make("fruehling", 26)
	season_box.add_child(season_icon)
	clock_label = _label("", season_box, 15)
	weather_icon = Icons.make("sonne", 26)
	season_box.add_child(weather_icon)
	for value in [0,1,2,4]:
		speed_buttons[value] = _icon_button("pause" if value == 0 else "x%d" % value, "Pause (Leertaste)" if value == 0 else "%d-fache Geschwindigkeit" % value, row, func(): village.speed = value; _update_ui(), 36)
	_icon_button("buch", "Dorfbuch: Forschung, Gemeindekasse, Nachbardörfer, Chronik und Hilfe (B)", row, _open_book, 36)
	_icon_button("karte", "Waldkarte: Nachbardörfer besuchen und Großbestellungen (K)", row, _open_map, 36)
	_icon_button("optionen", "Optionen", row, func(): _popup(options, Vector2i(540,560)), 36)
	# The way out carries its name and a colour of its own.
	var leave := _icon_button("beenden", "Speichern, Hilfe, Optionen und Spiel beenden (Esc oder Strg+Q)", row, _open_menu, 36)
	leave.text = "Beenden"
	leave.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	leave.custom_minimum_size.x = 112
	leave.add_theme_stylebox_override("normal", Look.board("brett", Look.WARM))
	# --- left tool bar: modes, building categories, quick actions
	var left: Container = _panel(Vector2(10,84),Vector2(52,0),layer,"left")
	_tight(left, 11)
	# Wraps into further columns where the screen is too low for one.
	left_flow = VFlowContainer.new()
	left_flow.add_theme_constant_override("v_separation", 3)
	left_flow.add_theme_constant_override("h_separation", 3)
	left.add_child(left_flow)
	left = left_flow
	for tool in ["Bauen","Info","Bewegen","Abriss"]:
		var tip: String = {"Bauen":"Bauen: Baumenü öffnen","Info":"Info: Gebäude, Waldlinge und Tiere anklicken","Bewegen":"Bewegen: Gebäude anklicken, dann Zielplatz","Abriss":"Abriss: Gebäude entfernen (Hälfte der Kosten zurück)"}[tool]
		tool_buttons[tool] = _icon_button(TOOL_ICONS[tool], tip, left, func():
			if tool == "Bauen":
				open_drawer(category)
			else:
				mode = tool
				doomed = -1
				moving = Vector2i(-1,-1)
				drawer_open = false
				drawer.visible = false
			_update_ui())
	left.add_child(HSeparator.new())
	for cat in CATEGORIES:
		cat_buttons[cat] = _icon_button(CATEGORY_ICONS[cat], "Baumenü: " + cat, left, func(): open_drawer(cat))
	left.add_child(HSeparator.new())
	_icon_button("ernten", "Alle reifen Beete, Beerengärten und Obstbäume sofort ernten", left, func(): village.harvest_all(); _update_ui())
	_icon_button("sammeln", "Waldspaziergang: Holz, Stein, Nahrung und Münzen sammeln", left, func(): village.gather(); _update_ui())
	_icon_button("verkaufen", "Händler: die vollste Ware verkaufen", left, func(): village.sell(); _update_ui())
	# --- fold-out build menu
	var drawer_box := _panel(Vector2(76,84),Vector2(272,600),layer,"drawer")
	drawer = drawer_box.get_parent()
	main_panels.append(drawer)
	var head := HBoxContainer.new()
	drawer_box.add_child(head)
	drawer_title = _label("", head, 18)
	drawer_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var close := _button("×", head, func(): drawer_open = false; drawer.visible = false)
	close.tooltip_text = "Baumenü einklappen"
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(262,120)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	drawer_box.add_child(scroll)
	catalog = VBoxContainer.new()
	catalog.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(catalog)
	# Always visible: what the chosen building does / who moves in.
	var info_panel := PanelContainer.new()
	info_panel.add_theme_stylebox_override("panel", Look.slip())
	drawer_box.add_child(info_panel)
	catalog_info = _label("", info_panel, 12)
	catalog_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	catalog_info.custom_minimum_size = Vector2(240, 96)
	drawer.visible = false
	var right := _panel(Vector2(1040,84),Vector2(300,0),layer,"right")
	var tabs := TabContainer.new()
	right_tabs = tabs
	tabs.custom_minimum_size.x = 284
	tabs.tab_changed.connect(func(_tab): _layout_ui.call_deferred())
	right.add_child(tabs)
	for page in ["Aufträge","Gebäude","Bewohner","Lager"]:
		# Long pages scroll instead of running off the screen.
		var page_scroll := ScrollContainer.new()
		page_scroll.name = page
		page_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		tabs.add_child(page_scroll)
		var content := VBoxContainer.new()
		content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		content.add_theme_constant_override("separation",9)
		content.minimum_size_changed.connect(func(): _layout_ui.call_deferred())
		page_scroll.add_child(content)
		if page == "Aufträge":
			var page_content := content
			content = _group("auftrag", page_content)
			quest_label = _label("",content)
			quest_label.custom_minimum_size.x = 209
			quest_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_button("Zeig mir, wie",content,func(): _guide(); _update_ui()).tooltip_text = "Wählt das passende Gebäude aus und erklärt den nächsten Schritt."
			wish_button = _button("",content,func():
				if village.quest < Model.QUESTS.size(): village.postpone_quest()
				else: village.skip_wish()
				_update_ui())
			wish_button.add_theme_font_size_override("font_size",12)
			late_label = _label("", _group("spaeter", page_content), 13)
			late_label.custom_minimum_size.x = 209
			late_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			feast_button = _button("", _group("fest", page_content), func(): Feasts.give(village); _update_ui())
			feast_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			feast_button.custom_minimum_size.x = 250
			feast_button.add_theme_font_size_override("font_size", 12)
			favor_box = VBoxContainer.new()
			_group("anliegen", page_content).add_child(favor_box)
			story_box = VBoxContainer.new()
			_group("geschichten", page_content).add_child(story_box)
			content = _group("dorf", page_content)
			advice_label = _label("",content,13)
			advice_label.custom_minimum_size.x = 209
			advice_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			advice_label.add_theme_color_override("font_color", Color("8a5a2a"))
			happiness_label = _label("",content,14)
			happiness_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_button("Neues Land erschließen",content,func(): village.expand(); _update_ui())
		elif page == "Gebäude":
			detail = _label("",content,14)
			detail.custom_minimum_size = Vector2(209,220)
			detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			upgrade_button = _button("Gebäude ausbauen",content,func(): village.upgrade(inspected); _update_ui())
			# Long cost lists wrap instead of widening the panel off the screen.
			upgrade_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			upgrade_button.custom_minimum_size.x = 250
			production_button = _button("Betrieb pausieren / fortsetzen",content,func(): village.toggle_production(inspected); _update_ui())
			production_button.add_theme_font_size_override("font_size",12)
			crew_list = PeopleList.new()
			crew_list.game = self
			crew_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			crew_list.chosen.connect(_select_resident.bind(true))
			content.add_child(crew_list)
			mini_button = _button("Minispiel",content,_start_minigame)
			mini_button.add_theme_font_size_override("font_size",12)
			crop_tiles = GridContainer.new()
			crop_tiles.columns = 2
			content.add_child(crop_tiles)
			crop_all_button = _button("Diese Sorte für alle Beete", content, func():
				if not village.buildings.has(inspected) or not village.buildings[inspected].has("next_crop"): return
				var crop: String = village.buildings[inspected].next_crop
				for b in village.buildings.values():
					if b.type == "Feld": b.next_crop = crop
				village.notice = "Nächste Aussaat auf allen Beeten: %s." % Model.CROPS[crop].label
				_update_ui())
			crop_all_button.add_theme_font_size_override("font_size",12)
		elif page == "Bewohner":
			people_label = _label("",content,14)
			people_label.custom_minimum_size.x = 209
			people_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			people_tools = VBoxContainer.new()
			content.add_child(people_tools)
			friend_row = _hearts_row(people_tools)
			family_row = HFlowContainer.new()
			people_tools.add_child(family_row)
			talk_button = _button("Anliegen ansehen",people_tools,func(): _open_favor(inspected_resident))
			follow_button = CheckBox.new()
			follow_button.text = "Folgen"
			follow_button.tooltip_text = "Die Ansicht bleibt bei diesem Waldling, bis du sie selbst verschiebst."
			follow_button.toggled.connect(func(on): following = on)
			people_tools.add_child(follow_button)
			_label("Arbeitsplatz",people_tools,12)
			job_choice = OptionButton.new()
			job_choice.tooltip_text = "Automatisch: Das Spiel verteilt die Waldlinge selbst. Ein gewählter Arbeitsplatz bleibt, bis du ihn änderst."
			job_choice.fit_to_longest_item = false
			job_choice.clip_text = true
			job_choice.custom_minimum_size.x = 240
			job_choice.add_theme_font_size_override("font_size",12)
			job_choice.item_selected.connect(_choose_job)
			people_tools.add_child(job_choice)
			_button("Alle Waldlinge groß zeigen",content,func(): _popup(people_window, Vector2i(820,620)); _update_ui())
			_people_list(content, Vector2(250, 230))
		else:
			stock_label = _label("",content,13)
			stock_label.custom_minimum_size.x = 209
			stock_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			# Direct sale per good: 10 pieces or everything above half the store.
			var sell_scroll := ScrollContainer.new()
			sell_scroll.custom_minimum_size = Vector2(250, 190)
			sell_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
			content.add_child(sell_scroll)
			var grid := GridContainer.new()
			grid.columns = 3
			grid.add_theme_constant_override("h_separation", 4)
			sell_scroll.add_child(grid)
			for k in Model.PRICES:
				var name_l := _label("", grid, 12)
				name_l.custom_minimum_size.x = 112
				var b10 := _button("10", grid, func(): village.sell_good(k, 10); _update_ui())
				b10.add_theme_font_size_override("font_size", 11)
				var bmore := _button("Überschuss", grid, func(): village.sell_good(k, int(village.resources.get(k,0)) - village.capacity(k) / 2); _update_ui())
				bmore.add_theme_font_size_override("font_size", 11)
				sell_rows[k] = [name_l, b10, bmore]
			_label("WALDHANDEL",content,16)
			trade_label = _label("",content,13)
			trade_label.custom_minimum_size = Vector2(209,120)
			trade_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_button("Auftrag liefern",content,func(): village.deliver(); _update_ui())
			_button("Andere Lieferung",content,func(): village.skip_contract(); _update_ui()).tooltip_text = "Tauscht den Auftrag gegen den nächsten. Danach dauert es 30 Sekunden."
			_button("Erzeugnisse verkaufen",content,func(): village.sell(); _update_ui())
	# --- short-lived message at the bottom instead of a permanent bar
	var bottom := _panel(Vector2(400,744),Vector2(560,40),layer,"bottom")
	_tight(bottom, 15)
	toast = bottom.get_parent()
	status = _label("",bottom,15)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.custom_minimum_size.x = 540
	# Story, first steps and tips: always in view under the top bar.
	var guide_box := _panel(Vector2.ZERO, Vector2(400, 0), layer, "guide")
	var guide_head := HBoxContainer.new()
	guide_box.add_child(guide_head)
	guide_chapter = _label("", guide_head, 12)
	guide_chapter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	guide_chapter.add_theme_color_override("font_color", Color("7a3f14"))
	guide_fold = _button("–", guide_head, func():
		if folded.has("leitfaden"): folded.erase("leitfaden")
		else: folded["leitfaden"] = true
		_save_settings()
		_update_ui())
	guide_fold.tooltip_text = "Auf- und zuklappen"
	guide_fold.add_theme_font_size_override("font_size", 12)
	guide_task = _label("", guide_box, 15)
	guide_text = _label("", guide_box, 13)
	for label in [guide_task, guide_text]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = 376
	guide_row = HBoxContainer.new()
	guide_box.add_child(guide_row)
	for entry in [["Zeig mir, wie", func(): _guide(); _show_tip(0), "Wählt das passende Gebäude aus und erklärt den nächsten Schritt."], ["Noch ein Tipp", func(): _show_tip(), "Uhla weiß meistens noch etwas."], ["Geschichte", func(): guide_body = "Uhla erzählt: " + Guide.story(village); folded.erase("leitfaden"); _update_ui(), "Liest den Teil der Geschichte noch einmal vor."]]:
		var guide_button := _button(entry[0], guide_row, entry[1])
		guide_button.tooltip_text = entry[2]
		guide_button.add_theme_font_size_override("font_size", 12)
	pause_sign = _button("Pausiert – hier klicken oder Leertaste, dann geht es weiter", layer, func(): village.speed = 1; _update_ui())
	pause_sign.theme = ui_theme
	pause_sign.focus_mode = Control.FOCUS_NONE
	pause_sign.add_theme_font_size_override("font_size", 20)
	pause_sign.add_theme_stylebox_override("normal", Look.board("brett", Look.WARM, 24, 10))
	reset_dialog = ConfirmationDialog.new()
	Look.dress(reset_dialog, ui_theme)
	reset_dialog.title = "Ein neues Dorf?"
	reset_dialog.dialog_text = "Das aktuelle Dorf wird zurückgesetzt. Der gespeicherte Stand bleibt bis zum nächsten Speichern erhalten."
	reset_dialog.ok_button_text = "Neu beginnen"
	reset_dialog.cancel_button_text = "Abbrechen"
	reset_dialog.confirmed.connect(func():
		go_home()
		village = Model.new()
		village.seed()
		moving = Vector2i(-1,-1)
		inspected = moving
		inspected_resident = -1
		world.rebuild()
		_update_ui())
	layer.add_child(reset_dialog)
	quit_dialog = ConfirmationDialog.new()
	Look.dress(quit_dialog, ui_theme)
	quit_dialog.title = "Menü"
	var menu_box := VBoxContainer.new()
	menu_box.add_theme_constant_override("separation", 8)
	quit_dialog.add_child(menu_box)
	for entry in [["Jetzt speichern (F5)", _save], ["Foto machen (F12)", _open_photo], ["Optionen", func(): _popup(options, Vector2i(540,560))], ["Hilfe", func(): _popup(tips, Vector2i(720,620))]]:
		var entry_button := _button(entry[0], menu_box, func(): quit_dialog.hide(); entry[1].call(); _update_ui())
		entry_button.custom_minimum_size = Vector2(360, 44)
	_label("Beim Beenden wird dein Dorf automatisch gespeichert.", menu_box, 13)
	quit_dialog.ok_button_text = "Speichern und beenden"
	quit_dialog.cancel_button_text = "Weiterspielen"
	quit_dialog.confirmed.connect(quit_game)
	layer.add_child(quit_dialog)
	tips = AcceptDialog.new()
	Look.dress(tips, ui_theme)
	tips.title = "Willkommen in Mooswinkel"
	tips.ok_button_text = "Los geht's"
	var tips_text := "Baue dein eigenes kleines Walddorf – ganz ohne Echtgeld.\n\nDEINE WALDLINGE arbeiten selbst: Holzfäller gehen von der Forsthütte zu den Bäumen,\nfällen sie Schlag für Schlag und tragen das Holz zurück. Kieselsammler holen Stein\nvon Findlingen. Leere Beete ruft der nächste\nfreie Waldling zum Säen, gegossen wird auch. Werkstätten brauchen einen Waldling, der Rohstoffe holt\nund dort arbeitet. Gefällte Bäume wachsen nach; Förster pflanzen neue.\n\nBAUEN: Kategorie und Motiv links wählen, dann in die Welt klicken.\nGrüne Vorschau: frei und bezahlbar. Waldwege zieht man mit gedrückter Maustaste.\nINFO: Gebäude oder Waldlinge anklicken. \nERNTEN ist deine Aufgabe: Reifes anklicken oder mit gedrückter Maus darüberziehen.\nAlles wächst weiter, auch wenn das Spiel geschlossen ist. Reifes bleibt so lange frisch,\nwie es zum Wachsen brauchte (mindestens 10 Minuten), danach gibt es halben Ertrag,\nund am Ende verwelkt das Beet oder das Obst fällt ab.\nSymbole über Gebäuden: ? kein Arbeiter · … wartet auf Waren · II pausiert · ! kein Weg.\n\nMehr Häuser = mehr Waldlinge. Jede Ausbaustufe einer Werkstatt schafft einen\nweiteren Arbeitsplatz. Ab Dorfstufe 14 und 20 gibt es Meisterausbauten\n(Stufe 4 und 5) mit Ziegeln, Glas und Werkzeug. Waldlinge brauchen Nahrung, sonst werden sie langsamer.\nDer Waldspaziergang hilft jederzeit aus einer Flaute.\n\nSPÄTER kommen Bergbau, Forschung, Rathaus und Handel mit Nachbardörfern dazu.\nDie WALDKARTE (K) zeigt die Nachbarn: besuchen, einkaufen und Großbestellungen abgeben.\nDas DORFBUCH (Knopf oben oder Taste B) erklärt jedes System; „Zeig mir, wie“ im\nReiter Aufträge hilft beim nächsten Schritt.\n\nPause: Leertaste · Zoom: Mausrad · Kamera: WASD · Speichern: F5 · Vollbild: F11 · Foto: F12"
	var tips_scroll := ScrollContainer.new()
	tips_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tips.add_child(tips_scroll)
	_label(tips_text, tips_scroll)
	layer.add_child(tips)
	_setup_options(layer)
	people_window = AcceptDialog.new()
	Look.dress(people_window, ui_theme)
	people_window.title = "Wer macht was?"
	people_window.ok_button_text = "Schließen"
	var people_box := VBoxContainer.new()
	people_window.add_child(people_box)
	_label("Ein Klick springt zum Waldling.", people_box, 13)
	_people_list(people_box, Vector2(560, 300))
	layer.add_child(people_window)
	_setup_favor(layer)
	talk_window = TalkWindow.new()
	talk_window.setup(self, layer, Look)
	_setup_book(layer)
	_setup_map(layer)
	_catalog()

func _hearts_row(box: Container) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	for i in range(Favors.FULL): row.add_child(Icons.make("herz_leer", 20))
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	row.tooltip_text = "Freundschaft: Jedes erfüllte Anliegen bringt ein Herz. Ab drei Herzen wird 10 % schneller gearbeitet, bei fünf gibt es einen Herzbaum geschenkt."
	box.add_child(row)
	return row

func _fill_hearts(row: HBoxContainer, rid: int) -> void:
	var n: int = Favors.hearts(village, rid)
	for i in range(row.get_child_count()):
		var icon: Control = row.get_child(i)
		icon.kind = "herz" if i < n else "herz_leer"
		icon.queue_redraw()

## Window in which a woodling asks for something.
func _setup_favor(layer: CanvasLayer) -> void:
	favor_window = AcceptDialog.new()
	Look.dress(favor_window, ui_theme)
	favor_window.get_ok_button().hide()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	favor_window.add_child(row)
	var picture := Control.new()
	picture.custom_minimum_size = Vector2(130, 190)
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	picture.draw.connect(func():
		picture.draw_style_box(Look.slip(Color("dfe8c0"), Color("8a5f38"), 2), Rect2(Vector2.ZERO, picture.size))
		for r in village.residents:
			if r.id != favor_rid: continue
			world.WoodlingView.rig.draw(picture, world.WoodlingView.Rig.pose("idle", 0), 0.5, 2.7, int(r.variant), Vector2(65, 168)))
	row.add_child(picture)
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 10)
	row.add_child(side)
	favor_parts = {"picture": picture, "hearts": _hearts_row(side), "words": _label("", side, 17), "task": _label("", side, 14)}
	for key in ["words", "task"]:
		favor_parts[key].autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		favor_parts[key].custom_minimum_size.x = 380
	var buttons := HBoxContainer.new()
	side.add_child(buttons)
	favor_parts.yes = _button("", buttons, _favor_yes)
	favor_parts.no = _button("", buttons, func():
		var f: Dictionary = Favors.of(village, favor_rid)
		if not f.is_empty(): Favors.drop(village, f)
		favor_window.hide()
		_update_ui())
	layer.add_child(favor_window)

func _open_favor(rid: int) -> void:
	if Favors.of(village, rid).is_empty(): return
	favor_rid = rid
	_update_favor()
	favor_parts.picture.queue_redraw()
	_popup(favor_window, Vector2i(580, 250))

## Accept, hand over the goods, or be shown the place.
func _favor_yes() -> void:
	var f: Dictionary = Favors.of(village, favor_rid)
	if f.is_empty(): return
	if not f.taken:
		Favors.take(village, f)
		village.notice = "Angenommen: %s." % Favors.task(f)
		if f.kind == "bringen":
			_update_ui()
			return
	elif f.kind == "bringen":
		if Favors.give(village, f): favor_window.hide()
		_update_ui()
		return
	favor_window.hide()
	_show_favor(f)

## Leads to the place where the request can be fulfilled.
func _show_favor(f: Dictionary) -> void:
	var at := Vector2i(-1, -1)
	for r in village.residents: if r.id == f.rid: at = village.anchor_of(r.home)
	mode = "Info"
	if f.kind == "verschoenern":
		open_drawer("Natur")
		selected = f.key
		mode = "Bauen"
		_catalog()
	elif f.kind in ["ernten", "minispiel"]:
		var kinds: Array = ["Feld"] if f.kind == "ernten" else Content.MINIGAMES["angeln" if f.key in ["forelle", "hecht"] else f.key].buildings
		for c in village.buildings: if village.buildings[c].type in kinds: at = c
		_inspect(at)
		village.notice = Favors.task(f) + "."
	if at.x >= 0: camera.position = cell_pos(at)
	following = false
	_update_ui()

func _update_favor() -> void:
	var f: Dictionary = Favors.of(village, favor_rid)
	if f.is_empty():
		favor_window.hide()
		return
	for r in village.residents: if r.id == favor_rid: favor_window.title = resident_name(r)
	_fill_hearts(favor_parts.hearts, favor_rid)
	favor_parts.words.text = "„%s“" % Favors.text(f)
	var p: Array = Favors.progress(village, f)
	var lines := "%s%s\nBelohnung: %d Münzen · %d Erfahrung · 1 Herz\nEs eilt nicht." % [Favors.task(f), " (%d von %d)" % p if f.taken or f.kind == "bringen" else "", f.coins, f.xp]
	favor_parts.task.text = lines
	favor_parts.yes.text = "Mach ich" if not f.taken else "Geben" if f.kind == "bringen" else "Zeig mir, wo"
	favor_parts.yes.disabled = f.taken and f.kind == "bringen" and p[0] < p[1]
	favor_parts.yes.tooltip_text = "Im Lager fehlen noch %d %s." % [p[1] - p[0], Model.NAMES[f.key]] if favor_parts.yes.disabled else ""
	favor_parts.no.text = "Doch nicht" if f.taken else "Ein andermal"

## A part of the tab of the quests that opens and closes with its heading.
func _group(key: String, parent: Node) -> VBoxContainer:
	var head := _button("", parent, func():
		if folded.has(key): folded.erase(key)
		else: folded[key] = true
		_save_settings()
		_update_ui())
	head.alignment = HORIZONTAL_ALIGNMENT_LEFT
	head.flat = true  # a heading, not one more plank
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: head.add_theme_color_override(state, Color("7a3f14") if state != "font_hover_color" else Color("b0601f"))
	head.add_theme_font_size_override("font_size", 16)
	head.tooltip_text = "Auf- und zuklappen"
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	parent.add_child(box)
	groups[key] = [head, box]
	return box

## Headings say how much waits inside; empty groups disappear.
func _update_groups(quest: String) -> void:
	var fresh_favors: int = village.favors.filter(func(f): return not f.taken).size()
	var stories: int = story_box.get_children().filter(func(b): return b.visible).size()
	var titles := {
		"auftrag": quest,
		"spaeter": "Zurückgestellt (%d)" % village.late.size() if not village.late.is_empty() else "",
		"fest": "Fest" if feast_button.visible else "",
		"anliegen": "Anliegen (%d%s)" % [village.favors.size(), ", %d neu" % fresh_favors if fresh_favors > 0 else ""] if not village.favors.is_empty() else "",
		"geschichten": "Geschichten (%d)" % stories if stories > 0 else "",
		"dorf": "Dorf und Tipps",
	}
	for key in groups:
		groups[key][0].visible = titles[key] != ""
		groups[key][0].text = ("+  " if folded.has(key) else "–  ") + titles[key]
		groups[key][1].visible = titles[key] != "" and not folded.has(key)

## Short lines in the tab of the quests.
func _update_favor_box() -> void:
	while favor_box.get_child_count() < village.favors.size():
		var b := _button("", favor_box, func(): pass)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size.x = 250
		b.add_theme_font_size_override("font_size", 12)
		b.pressed.connect(func():
			var rid: int = b.get_meta("rid")
			_select_resident(rid, true)
			_open_favor(rid))
	for i in range(favor_box.get_child_count()):
		var b: Button = favor_box.get_child(i)
		b.visible = i < village.favors.size()
		if not b.visible: continue
		var f: Dictionary = village.favors[i]
		b.set_meta("rid", f.rid)
		var who := ""
		for r in village.residents: if r.id == f.rid: who = resident_name(r)
		b.text = "%s: %s (%d von %d)" % ([who, Favors.task(f)] + Favors.progress(village, f)) if f.taken else "! %s hat ein Anliegen" % who

## Choice of the order and the list below it.
func _people_list(box: Container, extent: Vector2) -> void:
	var order := OptionButton.new()
	for key in PeopleList.ORDERS: order.add_item(PeopleList.ORDERS[key])
	order.add_theme_font_size_override("font_size",12)
	box.add_child(order)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = extent
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var list := PeopleList.new()
	list.game = self
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.chosen.connect(_select_resident.bind(true))
	scroll.add_child(list)
	people_lists.append(list)
	order.item_selected.connect(func(i): list.order = PeopleList.ORDERS.keys()[i]; _update_ui())

func _setup_options(layer: CanvasLayer) -> void:
	options = AcceptDialog.new()
	Look.dress(options, ui_theme)
	options.title = "Optionen"
	options.ok_button_text = "Fertig"
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation",10)
	var options_scroll := ScrollContainer.new()
	options_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	options.add_child(options_scroll)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	options_scroll.add_child(box)
	var sound := CheckBox.new()
	sound.text = "Klang einschalten"
	sound.button_pressed = sound_on
	sound.toggled.connect(func(on): sound_on = on; _apply_audio(); _save_settings())
	box.add_child(sound)
	for bus in [["Master","Gesamtlautstärke"],["Music","Musik"],["Ambience","Waldatmosphäre"],["SFX","Arbeitsgeräusche"]]:
		_label(bus[1],box,14)
		var slider := HSlider.new()
		slider.min_value = 0
		slider.max_value = 1
		slider.step = 0.05
		slider.value = volumes[bus[0]]
		slider.custom_minimum_size.x = 420
		slider.value_changed.connect(func(value): volumes[bus[0]] = value; _apply_audio(); _save_settings())
		# The settings file is read after this dialog is built.
		options.about_to_popup.connect(func(): slider.set_value_no_signal(volumes[bus[0]]))
		box.add_child(slider)
	var save_row := HBoxContainer.new()
	box.add_child(save_row)
	_button("Spielstand laden", save_row, func():
		if _load(true): world.rebuild()
		options.hide()
		_update_ui())
	_button("Neues Dorf beginnen", save_row, func(): options.hide(); _popup(reset_dialog, Vector2i(520, 150)))
	_label("Größe der Oberfläche",box,14)
	var scale_slider := HSlider.new()
	scale_slider.min_value = 0.8
	scale_slider.max_value = 1.5
	scale_slider.step = 0.1
	scale_slider.value = ui_scale
	scale_slider.custom_minimum_size.x = 420
	# Applied when the slider is released, so the dialog does not jump while dragging.
	scale_slider.drag_ended.connect(func(_changed): ui_scale = scale_slider.value; _apply_scale(); _save_settings())
	box.add_child(scale_slider)
	options.about_to_popup.connect(func(): scale_slider.set_value_no_signal(ui_scale))
	for flag in [["Vollbild (F11)","fullscreen"],["Nachtlicht: Nächte bleiben hell","dark"],["Raster anzeigen (G)","grid"],["Statussymbole über Gebäuden","status"],["Tätigkeit über den Waldlingen","doing"],["Blitze bei Gewitter (sanftes Aufhellen)","flashes"]]:
		var check := CheckBox.new()
		check.text = flag[0]
		check.set_meta("flag",flag[1])
		box.add_child(check)
		check.toggled.connect(func(on):
			match flag[1]:
				"fullscreen": _set_fullscreen(on)
				"dark": dark = on
				"grid": grid = on; world.ground_revision = -1
				"status": show_status = on
				"doing": show_doing = on
				"flashes": flashes = on
			_save_settings())
	options.about_to_popup.connect(func():
		sound.set_pressed_no_signal(sound_on)
		for child in box.get_children():
			if child is CheckBox and child.has_meta("flag"):
				var value := false
				match child.get_meta("flag"):
					"fullscreen": value = _is_fullscreen()
					"dark": value = dark
					"grid": value = grid
					"status": value = show_status
					"doing": value = show_doing
					"flashes": value = flashes
				child.set_pressed_no_signal(value))
	layer.add_child(options)

func _catalog() -> void:
	catalog_level = village.level()
	if category_selector != null:
		category_selector.select(CATEGORIES.find(category))
	for child in catalog.get_children():
		catalog.remove_child(child)
		child.queue_free()
	for kind in Model.DEFS:
		var d: Dictionary = Model.DEFS[kind]
		if d.category != category: continue
		var unlocked: bool = village.level() >= d.level
		var b := Button.new()
		b.custom_minimum_size = Vector2(246,104)
		b.pressed.connect(func(): selected = kind; mode = "Bauen"; moving = Vector2i(-1,-1); _catalog(); _update_ui())
		b.disabled = not unlocked
		b.tooltip_text = _describe(kind)
		for look_state in ["normal", "hover", "pressed", "disabled"]: b.add_theme_stylebox_override(look_state, Look.tile(look_state, selected == kind))
		catalog.add_child(b)
		var row := HBoxContainer.new()
		row.position = Vector2(6,5)
		row.size = Vector2(232,94)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(row)
		if art.has(kind):
			var icon := TextureRect.new()
			icon.texture = art[kind]
			icon.modulate = Color.WHITE if own_art.has(kind) else Content.TINTS.get(kind, Color.WHITE)
			icon.custom_minimum_size = Vector2(48,56)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(icon)
		var labels := VBoxContainer.new()
		labels.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		labels.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(labels)
		var name_label := _label(("› " if selected == kind else "")+d.label,labels,13)
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_label.custom_minimum_size.x = 140
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var does := _label(_summary(kind),labels,11)
		does.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		does.mouse_filter = Control.MOUSE_FILTER_IGNORE
		does.add_theme_color_override("font_color", Color("4f6a3a"))
		var sub: String = ("Geschenk: Seite „%s“ ist voll" if Progress.page_done(village, d.book) else "Geschenk des Sammelbuchs (Seite „%s“)") % Content.BOOK_PAGES[d.book].label if d.has("book") else ("Geschenk: %d zum Aufstellen" % village.feast_gifts[kind] if int(village.feast_gifts.get(kind, 0)) > 0 else "Geschenk für ein großes Fest: " + Content.FEASTS[d.feast].short) if d.has("feast") else ("Geschenk: %d zum Pflanzen" % village.gifts if village.gifts > 0 else "Geschenk von Waldlingen mit fünf Herzen") if d.has("gift") else _project_price(d) if d.has("project") and unlocked else _cost(d.cost) if unlocked else "Ab Stufe %d" % d.level
		if d.has("special") and village.count(kind) > 0: sub = "%s wohnt schon hier." % Model.SPECIALISTS[d.special].name
		var cost_label := _label(sub,labels,11)
		cost_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cost_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if unlocked and not village.afford(d.cost): cost_label.add_theme_color_override("font_color", Color("b0433a"))
		if not unlocked: b.modulate = Color(0.65,0.7,0.62)

## One line on the catalog card: what it makes or who moves in.
func _summary(kind: String) -> String:
	var d: Dictionary = Model.DEFS[kind]
	if d.has("special"):
		var sp: Dictionary = Model.SPECIALISTS[d.special]
		return "Bringt %s, %s" % [sp.name, sp.role]
	match kind:
		"Haus": return "2 Waldlinge je Ausbaustufe"
		"Feld": return "%d Sorten: Korn, Gemüse, Flachs …" % Model.CROPS.size()
		"Beeren": return "→ 5 Beeren, 2 Nahrung"
		"Forsthaus": return "Holzfäller: 8 Holz je Gang"
		"Steinbruch": return "Steinsammler: 5 Stein je Gang"
		"Angler": return "Angler: 4 Fisch je Fang"
		"Lager": return "+150 Platz je Ware"
		"Weg": return "Waldlinge gehen schneller"
		"Wildbaum": return "Wächst für Holzfäller nach"
		"Gasthaus": return "Brot + Marmelade → Münzen"
		"Rathaus": return "Abgaben, Kredite, Haushalt"
		"Kontor": return "Karawanen zu den Nachbarn"
		"Huehnerhof": return "Hühner: 2 Korn → 4 Eier"
		"Schafweide": return "Schafe: 2 Korn → 3 Wolle"
		"Ziegenstall": return "Ziegen: 1 Korn → 3 Milch"
		"Eselstall": return "Lasten bremsen nicht mehr"
	if d.has("project"): return "Großprojekt: " + Content.RESEARCH[d.project].text
	if d.has("tree"): return "Alle %d Minuten: %s" % [int(d.duration / 60), _cost(d.harvest)]
	if d.has("gather"): return "Liefert %s je Arbeitsgang" % Model.NAMES[d.gather]
	if d.has("output"):
		var ins := _input_text(d)
		return "%s → %s" % [ins, _cost(d.output)]
	return "Schmuck für das Dorf"

func _describe(kind: String) -> String:
	var d: Dictionary = Model.DEFS[kind]
	var text := "%s · %d × %d Bauplatz · ab Dorfstufe %d" % [d.label,d.size.x,d.size.y,d.level]
	if d.has("special"):
		var sp: Dictionary = Model.SPECIALISTS[d.special]
		return text + "\nBringt %s, %s, ins Dorf.\n%s\nNur einmal baubar." % [sp.name,sp.role,sp.effect]
	match kind:
		"Haus": text += "\nPlatz für 2 Waldlinge pro Ausbaustufe."
		"Feld": text += "\nWaldlinge säen und gießen, ernten musst du selbst, bevor es verdirbt. Sorte im Info-Feld wählbar: %s. Beete nebeneinander wachsen zu einem Feld zusammen." % ", ".join(Model.CROPS.values().map(func(crop): return crop.label))
		"Angler": text += "\nAngler fangen Fische am Ufer (im Sommer schneller, im Winter langsamer). Nur in Wassernähe baubar."
		"Lager": text += "\nJede Ausbaustufe schafft Platz für 150 weitere Stück jeder Ware."
		"Rathaus": text += "\nGemeindekasse: Abgaben der Waldlinge, Unterhalt der Betriebe und Kredite der Waldsparkasse (Dorfbuch). Nur einmal baubar."
		"Kontor": text += "\nSchickt Karawanen zu sechs Nachbardörfern (Dorfbuch). Eine Karawane je Ausbaustufe. Nur einmal baubar."
		"Huehnerhof", "Schafweide", "Ziegenstall":
			text += "\nGehege 3 × 3. Eine Hirtin oder ein Hirte holt Futter und versorgt die Tiere: %s → %s in %d Sekunden. Mehr Tiere und Arbeitsplätze je Ausbaustufe." % [_cost(d.input), _cost(d.output), int(d.duration)]
		"Beeren": text += "\nFreie Waldlinge pflücken reife Beeren: 5 Beeren, 2 Nahrung."
		"Forsthaus": text += "\nHolzfäller fällen Bäume im Umkreis von 8 Feldern und pflanzen nach. 8 Holz pro Gang."
		"Steinbruch": text += "\nSammelt Stein an Findlingen in der Nähe, sonst am eigenen Fels."
		"Wildbaum": text += "\nWächst zu einem Baum heran, den Holzfäller ernten können."
		"Dorflinde": text += "\nDie Mitte deines Dorfes. Waldlinge treffen sich hier, und wer höchstens %d Felder entfernt wohnt, ist ein Viertel schneller ausgeruht. Die Linde wächst mit dem Dorfrang und lässt sich jederzeit versetzen." % int(Model.CENTRE_RADIUS)
		"Eselstall": text += "\nGehege 3 × 3 mit Eseln. Solange eine Eselweide steht, gehen Waldlinge mit Last so schnell wie ohne."
		"Kristalllaterne": text += "\nEine Laterne aus Glas und einem Edelstein. Leuchtet nachts."
		"Dorfbrunnen", "Markthalle", "Handelstor", "Uhrturm", "Denkmal":
			var plan: Dictionary = Content.RESEARCH[d.project]
			text += "\nGroßprojekt des Rathauses: %s\nDu zahlst %d Münzen, dann bringen Waldlinge %s zur Baustelle. Nur einmal baubar." % [plan.text, Projects.coins(village, d.project), _cost(plan.goods)]
		"Schule", "Bibliothek", "Universitaet", "Akademie": text += "\n%s → %s, %d Sekunden. Wissen bezahlt die Forschung im Dorfbuch (Taste B)." % [_input_text(d, "nichts"), _cost(d.output), int(d.duration)]
		"Leuchtpilze", "Laternenpilz", "Kristall": text += "\nLeuchtet in der Nacht."
		"Bergwerk": text += "\nEin Waldling schürft hier Erz: %d je Gang, im Hügelland 2 mehr. Manchmal findet er dabei Gold, seltener einen Edelstein: wertvolle Handelsware, die Kristalllaterne braucht einen Edelstein." % Residents.LOAD_DIG
		"Lehmgrube", "Sandgrube": text += "\nEin Waldling gräbt hier %s: %d je Gang." % [Model.NAMES[d.gather], Residents.LOAD_DIG]
		_:
			if d.has("tree"): text += "\nTrägt etwa alle %d Minuten %s, ganz ohne Aussaat. Im Winter ruht der Baum und trägt nichts. Wächst auch weiter, wenn das Spiel geschlossen ist." % [int(d.duration / 60), _cost(d.harvest)]
			if d.has("output"): text += "\n%s → %s, %d Sekunden. Braucht einen Waldling." % [_input_text(d), _cost(d.output), int(d.duration)]
	return text

## Inputs of a workshop in words; "any" lists the goods it can choose from.
func _input_text(d: Dictionary, nothing := "Wiese") -> String:
	if d.input.is_empty(): return nothing
	if not d.has("any"): return _cost(d.input)
	var names: Array = d.any.map(func(k): return Model.NAMES[k])
	return "%d %s oder %s" % [d.input.values()[0], ", ".join(names.slice(0, -1)), names[-1]]

func _project_price(d: Dictionary) -> String:
	if Society.researched(village, d.project): return "Schon gebaut" if village.count(Projects.kind_of(d.project)) > 0 else "Schon bezahlt: kostenlos aufstellen"
	var issue: String = Projects.issue(village, d.project)
	return issue if issue != "" else "%d Münzen, dazu Waren" % Projects.coins(village, d.project)

func _cost(items: Dictionary) -> String:
	var parts: Array[String] = []
	for k in items: parts.append("%d %s" % [items[k],Model.NAMES.get(k,k.capitalize())])
	return ", ".join(parts) if not parts.is_empty() else "kostenlos"

func resident_name(r: Dictionary) -> String:
	if r.has("born"): return r.call
	if r.has("walker"): return "%s aus %s" % [NAMES[_face_name(r.face, r.from)], Neighbors.data(r.from).name]
	if village.guest != "": return visitor_name(r)
	if Model.SPECIALISTS.has(r.get("special","")):
		var sp: Dictionary = Model.SPECIALISTS[r.special]
		return "%s, %s" % [Families.name_of(village, r),sp.role]
	return Families.name_of(village, r)

func doing_text(r: Dictionary) -> String:
	return Residents.doing(village, r)[1]

## Label of the workplace; several of the same kind are numbered.
func workplace_name(r: Dictionary) -> String:
	if r.job < 0 and r.has("special"):
		var trade: String = Model.SPECIALISTS[r.special].job
		return "Pflegt die Beete" if r.special == "garten" else "Wirkt durch Rat, ohne Werkstatt" if trade == "" else "Wartet auf: %s" % Model.DEFS[trade].label
	return _place_name(int(r.job)) if r.job >= 0 else "Hilft auf den Beeten"

func _place_name(id: int) -> String:
	var b: Dictionary = village.building_by_id(id)
	if b.is_empty(): return ""
	var n := 1
	for other in village.buildings.values():
		if other.type == b.type and other.id < id: n += 1
	return "%s%s" % [Model.DEFS[b.type].label, " %d" % n if village.count(b.type) > 1 else ""]

## Shows a woodling; from a list the camera jumps there as well.
func _select_resident(rid: int, jump := false) -> void:
	if rid != inspected_resident: following = false
	inspected_resident = rid
	world.selected_resident = rid
	inspected = Vector2i(-1,-1)
	right_tabs.current_tab = 2
	if jump and world.resident_nodes.has(rid):
		people_window.hide()
		camera.position = world.resident_nodes[rid].position
		camera.zoom = Vector2.ONE * maxf(camera.zoom.x, 1.0)
	_update_ui()

func _choose_job(index: int) -> void:
	for r in village.residents:
		if r.id != inspected_resident: continue
		var id: int = job_choice.get_item_metadata(index)
		var issue: String = Residents.assign(village, r, id)
		if issue != "": village.notice = issue
		elif id < 0: village.notice = "%s bekommt die Arbeit wieder vom Dorf zugeteilt." % resident_name(r)
		else: village.notice = "%s arbeitet ab jetzt hier: %s." % [resident_name(r), _place_name(id)]
	_update_ui()

func _workers_of(id: int) -> Array:
	var list: Array = []
	for r in village.residents:
		if r.job == id: list.append(r)
	return list

## Places taken: special woodlings work there on top and take none.
func _places_taken(crew: Array) -> int:
	return crew.filter(func(r): return not r.has("special")).size()

## Building state shown as an icon in the world and in the info panel.
func building_state(b: Dictionary) -> String:
	if village.is_house(b.type):
		return "trapped" if village.entrances(village.anchor_of(b.id)).is_empty() else ""
	# A ripe bed or berry garden nobody harvests because the store has no room.
	if Model.DEFS[b.type].has("harvest") and village.is_ripe(b) and b.get("sown", true):
		var main_good: String = village.harvest_yield(b).keys()[0]
		if not village.has_space(main_good, int(village.harvest_yield(b)[main_good])): return "full"
	if not village.is_workplace(b.type): return ""
	if b.paused: return "paused"
	var d0: Dictionary = Model.DEFS[b.type]
	var goods: Array = [d0.gather] if d0.has("gather") else d0.get("output", {}).keys()
	for k in goods:
		if k != "muenzen" and not village.has_space(k, 3): return "full"
	var crew := _workers_of(b.id)
	if crew.is_empty(): return "no_worker"
	for r in crew:
		if r.get("blocked",0) > 1 and r.task.is_empty(): return "blocked"
	if b.get("crew",0) > 0 or b.working: return "working"
	var d: Dictionary = Model.DEFS[b.type]
	if d.has("input") and not d.input.is_empty() and b.supply <= 0:
		if not village.afford(village.input_of(b.type)): return "waiting"
	return ""

func _update_ui() -> void:
	if catalog_level != village.level(): _catalog()
	# The bar always shows the own stores, also on a visit.
	var r: Dictionary = own_village().resources
	for k in res_labels:
		var full: bool = k != "muenzen" and int(r.get(k,0)) >= own_village().capacity(k)
		res_labels[k].text = str(int(r.get(k,0)))
		res_labels[k].add_theme_color_override("font_color", Color("b0433a") if full else Color("2b493b"))
		res_chips[k].tooltip_text = "%s: %d%s" % [Model.NAMES[k], int(r.get(k,0)), "" if k == "muenzen" else " / %d Lagerplatz%s" % [village.capacity(k), " – voll!" if full else ""]]
	level_label.text = "Stufe %d" % village.level()
	level_label.tooltip_text = "%s · Dorfstufe %d · %d / %d Erfahrung" % [Content.RANKS[village.rank].name, village.level(), village.xp, Model.xp_for_level(village.level()+1)]
	pop_label.text = str(village.population())
	res_chips["waldlinge"].tooltip_text = "%d Waldlinge" % village.population()
	var season_kind: String = ["fruehling","sommer","herbst","winter"][village.season()]
	if season_icon.kind != season_kind:
		season_icon.kind = season_kind
		season_icon.queue_redraw()
	var sky: String = Weather.now(village)
	if weather_icon.kind != sky:
		weather_icon.kind = sky
		weather_icon.queue_redraw()
	weather_icon.tooltip_text = Weather.forecast(village)
	season_icon.tooltip_text = Model.SEASONS[village.season()].name
	for t in tool_buttons:
		tool_buttons[t].modulate = Color(0.78,0.95,0.7) if (mode == t and (t != "Bauen" or drawer_open)) else Color.WHITE
	for cname in cat_buttons:
		cat_buttons[cname].modulate = Color(0.78,0.95,0.7) if (drawer_open and category == cname) else Color.WHITE
	drawer_title.text = category
	if village.notice != last_notice:
		last_notice = village.notice
		toast_time = 5.0
	xp_bar.value = village.level_progress() * 100.0
	var happening: String = " · " + Feasts.info(village).short if Feasts.feast_day(village) else ""
	for e in Content.EVENTS:
		if Society.event_active(village, e.key): happening = " · " + e.label
	clock_label.text = "Tag %d · %02d:%02d%s" % [village.season_day(),int(fmod(village.elapsed/240*24+7,24)),int(fmod(village.elapsed,10)*6),happening]
	pause_sign.visible = village.speed == 0
	_update_guide()
	for value in speed_buttons:
		speed_buttons[value].modulate = Color(0.75,0.95,0.7) if float(value) == village.speed else Color.WHITE
	status.text = village.notice
	var heading := "Auftrag"
	if village.quest < Model.QUESTS.size():
		var q: Dictionary = Model.QUESTS[village.quest]
		heading = "Auftrag (%d/%d)" % [mini(village.quest_progress(q), q.goal), q.goal]
		var n: int = village.quest_progress(q)
		quest_label.text = "%d / %d · %s\n%s\n\nFortschritt: %d / %d\nBelohnung: %d Münzen · %d Erfahrung" % [village.quest+1,Model.QUESTS.size(),q.title,q.hint,mini(n,q.goal),q.goal,q.coins,q.xp]
	elif not village.wish.is_empty():
		var p: Array = village.wish_progress()
		heading = "Dorfwunsch (%d/%d)" % [maxi(0, p[0]), p[1]]
		quest_label.text = "Dorfwunsch Nr. %d\n%s\n\nFortschritt: %d / %d\nBelohnung: %d Münzen · %d Erfahrung" % [village.wishes_done+1,village.wish.title,maxi(0,p[0]),p[1],village.wish.coins,village.wish.xp]
		var chapter: Dictionary = Guide.goal(village)
		if not chapter.is_empty(): quest_label.text = "Geschichte · %s\nBelohnung: %d Münzen · %d Erfahrung\n\n%s" % [Guide.task(village), chapter.coins, chapter.xp, quest_label.text]
	else: quest_label.text = "Ein Dorf voller Leben"
	feast_button.visible = home == null and not village.feast.is_empty()
	if feast_button.visible:
		var when := "Heute" if Feasts.feast_day(village) else "Morgen"
		feast_button.disabled = Feasts.big(village) or not Feasts.can_give(village)
		feast_button.text = "%s: %s\n%s" % [when, Feasts.info(village).short, "Es wird ein großes Fest!" if Feasts.big(village) else "Festwunsch: " + Feasts.wish_text(village)]
		feast_button.tooltip_text = "%s Ein erfüllter Festwunsch macht das Fest groß und schenkt dir: %s." % [Feasts.info(village).effect, Model.DEFS[Feasts.info(village).gift].label]
	wish_button.text = "Später erledigen" if village.quest < Model.QUESTS.size() else "Anderer Dorfwunsch"
	wish_button.tooltip_text = "Der nächste Auftrag kommt sofort. Dieser bleibt offen und zahlt, sobald er geschafft ist." if village.quest < Model.QUESTS.size() else ""
	late_label.text = "\n".join(village.late.map(func(i): return "· %s (%d/%d)" % [Model.QUESTS[i].title, mini(village.quest_progress(Model.QUESTS[i]), Model.QUESTS[i].goal), Model.QUESTS[i].goal]))
	var tip := advice()
	advice_label.text = "Tipp: " + tip if tip != "" else ""
	advice_label.visible = tip != ""
	var lines: Array[String] = ["LAGER · Platz je Ware: %d" % village.capacity("holz")]
	for group in Model.RESOURCE_GROUPS:
		var parts: Array[String] = []
		for k in group[1]: parts.append("%s %d" % [Model.NAMES[k],r.get(k,0)])
		lines.append("%s: %s" % [group[0],", ".join(parts)])
	stock_label.text = "\n".join(lines)
	for k in sell_rows:
		var row: Array = sell_rows[k]
		var have: int = int(r.get(k, 0))
		var price: int = int(Model.PRICES[k]) * (13 if village.has_special("handel") else 10) / 10
		row[0].text = "%s %d (%d/St.)" % [Model.NAMES[k], have, price]
		row[1].disabled = have <= 0
		row[2].disabled = have <= village.capacity(k) / 2
	_update_catalog_info()
	_update_building_panel()
	_update_people_panel()
	_update_favor_box()
	_update_story_box()
	_update_groups(heading)
	if favor_window.visible: _update_favor()
	if map_window.visible: forest_map.update()
	if home != null: visit_bar.update()
	_update_book()
	var q: Dictionary = village.contract()
	trade_label.text = "%s\n\nLieferung: %d %s\nBelohnung: %d Münzen + %d Erfahrung\n\n%s\n\nDer freie Verkauf kauft jeweils drei Waren." % [q.title,q.amount,Model.NAMES[q.kind],q.coins,q.xp,"Bereit zur Lieferung" if village.contract_time <= 0 else "Neue Lieferung in %ds" % ceili(village.contract_time)]
	var idle := 0
	for res in village.residents:
		if res.job < 0 and not res.has("special"): idle += 1
	happiness_label.text = "%d Waldlinge, davon %d Arbeitskräfte · %d frei für Beete\n%d Nahrung pro Minute\n%s\nGebiet %d/5\nNächstes Land (ab Stufe %d): %s" % [village.population(),Residents.hands(village),idle,ceili(village.population()/2.0),"Alle sind satt." if not village.hungry else "Zu wenig Nahrung: Die Waldlinge arbeiten langsamer.",village.expansion+1,Model.AREAS[mini(village.expansion,Model.AREAS.size()-1)].level,("%s – %s" % [Model.AREAS[village.expansion].name,_cost(village.expansion_cost())]) if village.expansion < Model.AREAS.size() else "Alles erschlossen"]

func _update_catalog_info() -> void:
	var d: Dictionary = Model.DEFS[selected]
	var text := _describe(selected) + "\nKosten: " + (_project_price(d) if d.has("project") else _cost(d.cost))
	var gap: String = village.missing_text(d.cost)
	if village.level() < d.level: text += "\nNoch gesperrt (ab Dorfstufe %d)." % d.level
	elif gap != "": text += "\n" + gap
	catalog_info.text = text

func _update_building_panel() -> void:
	var mini := _minigame_kind()
	mini_button.visible = mini != ""
	if mini != "":
		var mini_issue: String = Progress.minigame_issue(village, mini)
		mini_button.disabled = mini_issue != "" or minigame != null
		mini_button.text = ("Minispiel: %s" % Content.MINIGAMES[mini].label) if mini_issue == "" else mini_issue
	upgrade_button.disabled = not village.buildings.has(inspected)
	upgrade_button.text = "Gebäude ausbauen"
	if village.buildings.has(inspected):
		var bb: Dictionary = village.buildings[inspected]
		if bb.type in Model.DECORATIONS or Model.DEFS[bb.type].has("special"):
			upgrade_button.disabled = true
			upgrade_button.text = "Kein Ausbau möglich"
		elif bb.tier >= Model.MAX_TIER:
			upgrade_button.disabled = true
			upgrade_button.text = "Höchste Stufe erreicht"
		else:
			var uc: Dictionary = village.upgrade_cost(inspected)
			upgrade_button.text = "Ausbauen: " + _cost(uc)
			if village.level() < Model.UPGRADE_LEVEL[int(bb.tier)]: upgrade_button.text = "Ausbau ab Dorfstufe %d" % Model.UPGRADE_LEVEL[int(bb.tier)]
			elif not village.afford(uc): upgrade_button.text = village.missing_text(uc)
	var is_bed: bool = village.buildings.has(inspected) and village.buildings[inspected].type == "Feld"
	crop_tiles.visible = is_bed
	var is_work: bool = village.buildings.has(inspected) and village.is_workplace(village.buildings[inspected].type)
	detail.custom_minimum_size.y = 0 if is_bed or is_work else 220
	crew_list.visible = is_work
	if is_work:
		var hands := _workers_of(village.buildings[inspected].id)
		crew_list.fill(hands, 0 if village.buildings[inspected].paused else maxi(0, int(village.buildings[inspected].tier) - _places_taken(hands)))
	crop_all_button.visible = is_bed and village.count("Feld") > 1
	if is_bed: _fill_crop_tiles(village.buildings[inspected])
	production_button.disabled = not village.buildings.has(inspected) or not village.is_workplace(village.buildings[inspected].type)
	if not village.buildings.has(inspected):
		detail.text = "%s: %s\n%s\n\nKlicke im Info-Modus auf ein Gebäude oder einen Waldling." % [mode,Model.DEFS[selected].label,_cost(Model.DEFS[selected].cost)]
		return
	var b: Dictionary = village.buildings[inspected]
	var d: Dictionary = Model.DEFS[b.type]
	var text := "%s · Ausbau %d/%d\n" % [d.label,b.tier,Model.MAX_TIER]
	var state := building_state(b)
	match ("Hain" if b.type == "Erinnerungshain" else "Projekt" if d.has("project") else "Besonders" if d.has("special") else b.type):
		"Hain":
			text = "%s\n" % d.label
			text += "Hier leuchtet ein Licht für jeden, der das Dorf verlassen hat." if village.passed.is_empty() else "Wir denken an %d Waldlinge:" % village.passed.size()
			for i in range(village.passed.size() - 1, maxi(-1, village.passed.size() - 31), -1): text += "\n\n%s\n%s" % [village.passed[i].name, village.passed[i].text]
		"Projekt":
			var plan: Dictionary = Content.RESEARCH[d.project]
			text = "%s%s\n" % [d.label, " · Stufe %d" % village.research.get(d.project, 0) if plan.get("repeat", false) else ""]
			if b.has("site"):
				text += "Im Bau: %d %%\n" % int(Projects.progress(b) * 100)
				for k in plan.goods: text += "\n%s: %d von %d (im Lager: %d)" % [Model.NAMES[k], b.site.got.get(k, 0), plan.goods[k], village.resources.get(k, 0)]
				text += "\n\nBis zu %d Waldlinge tragen die Waren her. Abreißen gibt alles zurück." % Projects.CARRIERS
			else:
				text += plan.text
				if plan.get("repeat", false): text += "\n\nNächste Stufe: Dorfbuch (B), Reiter Großprojekte."
		"Feld":
			var crop: Dictionary = village.crop_of(b)
			text += "Sorte: %s\n" % crop.label
			if village.withered(b): text += "Verwelkt: kein Ertrag mehr. Anklicken räumt das Beet ab."
			elif b.sown and b.progress >= 1.0: text += _ripe_hint(b)
			elif b.sown: text += "Reif in %s%s" % [_real_time(village.time_left(b)), " · gegossen" if b.get("tended",false) else ""]
			if Residents.wants_seed(village, b): text += "%s%s.\nEin weiterer Klick %s." % ["\n" if village.withered(b) else "", sowing_text(b), "räumt ab, noch einer sät von Hand" if village.withered(b) else "sät sofort von Hand"]
			else: text += "\nErtrag: %s" % _cost(village.harvest_yield(b))
			text += "\n\nNächste Aussaat: %s" % Model.CROPS[b.get("next_crop","korn")].label
		"Beeren", "Apfelbaum", "Kirschbaum", "Pflaumenbaum":
			text += "Winterruhe: Im Winter wachsen keine Früchte. Frühling in %s." % _real_time(village.time_to_spring()) if village.resting(b) else _ripe_hint(b) if b.progress >= 1.0 else "Reif in %s" % _real_time(village.time_left(b))
			text += "\nErtrag: %s" % _cost(village.harvest_yield(b))
		"Wildbaum":
			text = "Waldbaum\n" + ("Holz für %d Gänge." % b.stock if b.stock > 0 else "Wächst nach: %d%%" % int(b.progress*100))
			if village.wild_apples(inspected): text += "\nTrägt wilde Äpfel: anklicken zum Pflücken."
		"Felsen":
			text = "Findling\nStein für %d Gänge. Wächst langsam nach." % b.stock
		"Haus":
			var homes := 0
			for res in village.residents:
				if res.home == b.id: homes += 1
			text += "Zuhause für %d Waldlinge." % homes
			if state == "trapped": text += "\nKein Ausgang! Lege einen Weg oder räume Platz frei."
		"Weg":
			text += "Verbindungen: %d\nWaldlinge gehen auf Wegen schneller." % village.mask(inspected)
		"Rathaus":
			text += "Abgaben je Dorftag: +%d Münzen\nUnterhalt der Betriebe: −%d Münzen\nSchulden: %d Münzen · Bonität %d\n\nKredite und Abschluss: Dorfbuch (B), Reiter Gemeindekasse." % [Society.tax_income(village), Society.upkeep(village), Society.debt(village), village.bonitaet]
		"Kontor":
			text += "Karawanen: %d von %d unterwegs.\nJede Ausbaustufe erlaubt eine weitere Karawane.\n\nHandel: Dorfbuch (B), Reiter Nachbardörfer." % [village.caravans.size(), Society.caravan_slots(village)]
		"Lager":
			text += "Lagerplatz je Ware im Dorf: %d." % village.capacity("holz")
		"Besonders":
			var sp: Dictionary = Model.SPECIALISTS[d.special]
			text = "%s\nHier wohnt %s, %s.\n\n%s" % [d.label,sp.name,sp.role,sp.effect]
			if state == "trapped": text += "\n\nKein Ausgang! Lege einen Weg oder räume Platz frei."
		_:
			if village.is_workplace(b.type):
				var crew := _workers_of(b.id)
				text += "Arbeitsplätze: %d/%d\n" % [_places_taken(crew),b.tier]
				for r in crew: if r.has("special"): text += "Dazu arbeitet hier %s.\n" % resident_name(r)
				if d.has("gather"):
					text += "Liefert %s durch Arbeitsgänge.\n" % Model.NAMES[d.gather]
				else:
					text += "%s → %s · %d s\nVorrat: %d Zyklen · %d%%\n" % [_input_text(d),_cost(d.output),int(d.duration),b.supply,int(b.progress*100)]
				if Progress.boost(village, b.type) > 1.0: text += "Tatendrang: 25 %% schneller, noch %s.\n" % _real_time(village.mini_boost[b.type])
				text += {"paused":"Pausiert.","no_worker":"Kein Waldling frei – baue ein weiteres Haus.","blocked":"Kein Weg zum Arbeitsort!","waiting":"Wartet auf Rohstoffe.","working":"Arbeitet.","":"Bereit."}.get(state,"")
			else:
				text += "Ein schöner Ort für deine Waldlinge."
	if b.tier < Model.MAX_TIER and not b.type in Model.DECORATIONS and not d.has("special"): text += "\n\nNächster Ausbau: %s" % _cost(village.upgrade_cost(inspected))
	if state == "full": text += "\nLager voll: Baue oder erweitere eine Vorratsscheune oder verkaufe Waren."
	if state == "full" and d.has("harvest"): text += " Rechtsklick erntet trotzdem, der Überschuss geht verloren."
	detail.text = text

## Minutes and seconds, e.g. 0:24.
func _clock(seconds: float) -> String:
	var s := ceili(maxf(0.0, seconds - 0.05))
	if s >= 3600: return "%d:%02d Std." % [s / 3600, s % 3600 / 60]
	return "%d:%02d" % [s / 60, s % 60]

## Village seconds as the player's clock counts them at the chosen speed.
func _real_time(seconds: float) -> String:
	if village.speed == 0: return _clock(seconds) + " (Pause)"
	return _clock(seconds / village.speed)

## Short state of a bed, berry garden or fruit tree for the sign at the mouse; empty for anything else.
func harvest_text(b: Dictionary) -> String:
	if village.wild_apples(village.anchor_of(b.id)): return "Wilde Äpfel: reif!"
	if not Model.DEFS[b.type].has("harvest"): return ""
	var label: String = village.crop_of(b).label if b.type == "Feld" else Model.NAMES[Model.DEFS[b.type].harvest.keys()[0]]
	if village.withered(b): return "%s: verwelkt. %s" % [label, sowing_text(b)]
	if not b.get("sown", true): return sowing_text(b)
	if village.resting(b): return "Winterruhe bis zum Frühling"
	if b.progress < 1.0: return "%s: reif in %s" % [label, _real_time(village.time_left(b))]
	if building_state(b) == "full": return "%s: reif, aber Lager voll" % label
	if village.overripe(b): return "%s: überreif, noch %s" % [label, _clock(village.fresh_left(b))]
	return "%s: reif, noch %s frisch" % [label, _clock(village.fresh_left(b))]

## What ripe beds, berries and fruit trees want from the player, and until when.
func _ripe_hint(b: Dictionary) -> String:
	var end := "verwelkt es" if b.type == "Feld" else "fällt alles ab"
	if village.overripe(b): return "Überreif! Nur noch halber Ertrag. In %s %s." % [_clock(village.fresh_left(b)), end]
	return "Reif! Anklicken oder mit gedrückter Maus darüberziehen erntet.\nNoch %s frisch, danach halber Ertrag." % _clock(village.fresh_left(b))

## State of an empty bed, looked up at most four times a second.
func sowing_state(b: Dictionary) -> Dictionary:
	var now := Time.get_ticks_msec()
	var note: Array = sow_notes.get(b.id, [])
	if note.is_empty() or now - int(note[0]) > 250 or note[2] != village:
		note = [now, Residents.sowing(village, b), village]
		sow_notes[b.id] = note
	return note[1]

## Who comes to sow and when, or why nobody does.
func sowing_text(b: Dictionary) -> String:
	var s := sowing_state(b)
	if s.kind in ["", "coins"]: return "Es fehlen %d Münzen Saatgut" % s.missing if s.kind == "coins" else ""
	if s.kind == "no_way": return "Kein Weg zum Beet"
	if s.kind == "nobody": return "Noch keine Waldlinge: Baue ein Haus"
	if village.speed == 0: return "Pausiert: Danach wird gesät"
	match s.kind:
		"coming": return "%s ist unterwegs, da in %s" % [resident_name(s.who), _real_time(s.time)]
		"sowing": return "%s sät gerade" % resident_name(s.who)
	return "Kein Waldling frei: alle %d haben zu tun%s" % [Residents.hands(village), "" if s.time == INF else ", voraussichtlich da in etwa %s" % _real_time(s.time)]

## The same for the little sign above every empty bed.
func sowing_short(b: Dictionary) -> String:
	var s := sowing_state(b)
	if village.speed == 0 and s.kind in ["coming", "sowing", "busy"]: return "II"
	match s.kind:
		"coming": return _real_time(s.time)
		"sowing": return "sät"
		"busy": return "…" if s.time == INF else "~" + _real_time(s.time)
		"coins": return "Münzen!"
		"no_way": return "kein Weg!"
		"nobody": return "?"
	return ""

## One tile per crop: picture, name, growing time, yield, price, shelf life.
func _fill_crop_tiles(bed: Dictionary) -> void:
	var state := "%d %s %d %s" % [bed.id, bed.next_crop, village.level(), village.research.has("haltbarkeit")]
	if state == crop_shown: return
	crop_shown = state
	for child in crop_tiles.get_children():
		crop_tiles.remove_child(child)
		child.queue_free()
	for key in Model.CROPS:
		var crop: Dictionary = Model.CROPS[key]
		var open: bool = village.level() >= int(crop.level)
		var tile := Button.new()
		tile.custom_minimum_size = Vector2(128, 78)
		tile.disabled = not open
		tile.set_meta("crop", key)
		for look_state in ["normal", "hover", "pressed", "disabled"]: tile.add_theme_stylebox_override(look_state, Look.tile(look_state, key == bed.next_crop))
		tile.pressed.connect(func(): _choose_crop(key))
		crop_tiles.add_child(tile)
		var keep: float = village.ripe_window({"type": "Feld", "crop": key})
		tile.tooltip_text = "%s\nWächst %s\nErtrag: %s\nSaatgut: %d Münzen\nBleibt %s frisch, danach genauso lange halber Ertrag" % [crop.label, _clock(crop.duration), _cost(crop.harvest), crop.seed, _clock(keep)] if open else "%s: ab Dorfstufe %d" % [crop.label, crop.level]
		var icon := Icons.make(key, 30)
		icon.position = Vector2(8, 7)
		tile.add_child(icon)
		var good: String = crop.harvest.keys()[0]
		for line in [[crop.label, 12 if crop.label.length() < 11 else 10, Vector2(42, 12)], ["%s · %d Stück" % [_clock(crop.duration), crop.harvest[good]] if open else "", 11, Vector2(9, 38)], ["hält %s" % _short_time(keep) if open else "ab Stufe %d" % crop.level, 11, Vector2(9, 54)]]:
			var text_label := _label(line[0], tile, line[1])
			text_label.position = line[2]
			text_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not open:
			tile.modulate = Color(0.72, 0.72, 0.7)
			continue
		var coin := Icons.make("muenzen", 15)
		coin.position = Vector2(94, 54)
		tile.add_child(coin)
		var price := _label(str(crop.seed), tile, 11)
		price.position = Vector2(112, 54)

func _choose_crop(key: String) -> void:
	if not village.buildings.has(inspected) or village.buildings[inspected].type != "Feld": return
	village.buildings[inspected].next_crop = key
	village.notice = "Nächste Aussaat: %s." % Model.CROPS[key].label
	_update_ui()

func _short_time(seconds: float) -> String:
	return "%d Min." % roundi(seconds / 60.0) if seconds < 5400.0 else "%s Std." % str(snappedf(seconds / 3600.0, 0.5)).trim_suffix(".0").replace(".", ",")

func _update_people_panel() -> void:
	var r: Dictionary = {}
	for res in village.residents:
		if res.id == inspected_resident: r = res
	for list in people_lists:
		if list.is_visible_in_tree(): list.fill(village.residents)
	people_tools.visible = not r.is_empty()
	if r.is_empty():
		following = false
		var working := 0
		for res in village.residents:
			if not res.task.is_empty() and res.task.type in ["wood","stone","fish","sow","tend","fetch","haul","work","plant"]: working += 1
		people_label.text = "%d Waldlinge, %d gerade bei der Arbeit.\n\nKlicke im Info-Modus auf einen Waldling, um zu sehen, was er gerade tut." % [village.residents.size(),working]
		return
	follow_button.set_pressed_no_signal(following)
	_fill_hearts(friend_row, r.id)
	_fill_family(r)
	talk_button.visible = not Favors.of(village, r.id).is_empty()
	_fill_job_choice(r)
	var job := workplace_name(r) + (" (von dir gewählt)" if r.get("pin", -1) >= 0 and r.pin == r.job else "")
	var doing := doing_text(r)
	var carry := ""
	for k in r.carry: carry += "%d %s " % [r.carry[k],Model.NAMES.get(k,k)]
	var years := roundi(1.0 + (village.elapsed - float(r.get("since", village.elapsed))) / 2880.0)
	people_label.text = "%s\n%d Dorfjahre%s\n\nArbeit: %s\nTut gerade: %s\nTrägt: %s\nKraft: %d%%%s%s" % [resident_name(r),years,", im hohen Alter: langsamer und nur vormittags bei der Arbeit" if Residents.old(village, r) else "",job,doing,carry if carry != "" else "nichts",int(r.energy*100),"\nHungrig" if village.hungry else "",("\n" + str(r.status)) if r.get("status","") != "" and r.task.is_empty() else ""]

## Buttons to the family; rebuilt only when it has changed.
func _fill_family(r: Dictionary) -> void:
	var kin: Array = []
	var mate: Dictionary = Families.person(village, int(r.get("mate", -1)))
	if not mate.is_empty(): kin.append(["Paar mit", mate])
	for role in [["pupil", "Lehrling:"], ["learns", "Lernt bei"]]:
		var other: Dictionary = Families.person(village, int(r.get(role[0], -1)))
		if not other.is_empty(): kin.append([role[1], other])
	for p in r.get("parents", []):
		var parent: Dictionary = Families.person(village, p)
		if not parent.is_empty(): kin.append(["Kind von", parent])
	for k in Families.kids_of(village, r.id): kin.append(["Kind:", k])
	var now := str(kin.map(func(k): return [k[0], k[1].id, resident_name(k[1])]))
	if family_row.get_meta("kin", "") == now: return
	family_row.set_meta("kin", now)
	for b in family_row.get_children(): b.queue_free()
	for k in kin:
		var id: int = k[1].id
		_button("%s %s" % [k[0], resident_name(k[1])], family_row, func(): _show_person(id)).add_theme_font_size_override("font_size", 11)

func _show_person(id: int) -> void:
	var p: Dictionary = Families.person(village, id)
	if p.is_empty(): return
	if not p.has("walker"):
		_select_resident(id, true)
		return
	camera.position = cell_pos(Vector2i(roundi(p.x), roundi(p.y)))
	_open_child(p)

## A child talks; its name can be changed here.
func _open_child(w: Dictionary) -> void:
	var years: float = Families.age(village, w)
	var lines: Array = StoryData.KIDS[0 if years < Families.SMALL else 1 if years < Families.CHILDHOOD else 2]
	var words: String = "Pst! Gerade wird es spannend!" if w.status == "Hört eine Geschichte" else lines[randi() % lines.size()]
	talk_window.talk(func() -> Dictionary:
		if not village.walkers.any(func(o): return o.id == w.id): return {}
		var parents: Array = w.parents.map(func(p): return Families.person(village, p)).filter(func(p): return not p.is_empty()).map(func(p): return resident_name(p))
		return {"title": w.call, "variant": int(w.variant), "small": true, "words": words,
			"task": "%s.\nEltern: %s\n%s%s" % [w.status, " und ".join(parents), "Wird groß in %d Dorftagen." % ceili(Families.CHILDHOOD - Families.age(village, w)) if not Families.grown(village, w) else "Groß genug zum Arbeiten, sobald ein Bett frei ist.", " War an %d Tagen in der Schule." % w.lessons if int(w.lessons) > 0 else ""],
			"rename": func(text: String): if Families.clean_name(text) != "": w.call = Families.clean_name(text),
			"buttons": [["Bis bald", func(): talk_window.hide(), ""]]})

## Every workplace with its places; not rebuilt while the list is open.
func _fill_job_choice(r: Dictionary) -> void:
	if job_choice.get_popup().visible: return
	job_choice.clear()
	job_choice.add_item("Automatisch")
	job_choice.set_item_metadata(0, -1)
	var ids: Array = []
	for b in village.buildings.values():
		if village.is_workplace(b.type): ids.append(b.id)
	var crowd := {}
	for res in village.residents: crowd[res.job] = crowd.get(res.job, 0) + 1
	var names := {}
	for id in ids: names[id] = _place_name(id)
	ids.sort_custom(func(a, b): return names[a].naturalnocasecmp_to(names[b]) < 0)
	for id in ids:
		job_choice.add_item("%s (%d/%d besetzt)" % [names[id], crowd.get(id, 0), village.building_by_id(id).tier])
		job_choice.set_item_metadata(-1, id)
		if id == r.get("pin", -1): job_choice.select(job_choice.item_count - 1)

# ------------------------------------------------------------------ guidance

## "Show me how": picks the right tool for the current quest or wish and
## says in one sentence what to do next.
func _guide() -> void:
	var kind := ""
	var q: Dictionary = Guide.goal(village)
	if not q.is_empty():
		if q.has("expansion"):
			village.notice = "Neues Land: Knopf „Neues Land erschließen“ hier im Reiter Aufträge. Nötig: Dorfstufe %d und %s." % [Model.AREAS[village.expansion].level, _cost(village.expansion_cost())]
			return
		if q.has("product"):
			kind = _maker_of(q.product)
			if village.count(kind) > 0:
				var d: Dictionary = Model.DEFS[kind]
				village.notice = "%s stellt %s her und braucht dafür %s und einen freien Waldling. Fehlt etwas, zeigt das Gebäude ein Symbol; klicke es im Info-Modus an." % [d.label, Model.NAMES[q.product], _input_text(d, "nichts")]
				return
		else:
			kind = q.kind
			if q.has("extra") and village.count(q.extra) == 0 and village.count(q.kind) >= int(q.goal): kind = q.extra
	elif not village.wish.is_empty():
		if village.wish.type == "build": kind = village.wish.key
		else:
			kind = _maker_of(village.wish.key)
			if kind == "" or village.count(kind) > 0:
				village.notice = "Dieser Wunsch erfüllt sich von selbst, sobald %d %s im Lager liegen. Nicht vorher verkaufen!" % [village.wish.goal, Model.NAMES[village.wish.key]]
				return
	if kind == "": return
	var d: Dictionary = Model.DEFS[kind]
	selected = kind
	category = d.category
	mode = "Bauen"
	moving = Vector2i(-1,-1)
	_catalog()
	if village.level() < int(d.level): village.notice = "„%s“ gibt es ab Dorfstufe %d. Erfahrung bringen Bauen, Ernten und erfüllte Aufträge." % [d.label, d.level]
	elif not village.afford(d.cost): village.notice = "Links ist „%s“ ausgewählt. %s Der Waldspaziergang und der Verkauf im Reiter Lager helfen." % [d.label, village.missing_text(d.cost)]
	else: village.notice = "Links ist jetzt „%s“ ausgewählt. Klicke in der Welt auf einen freien Platz – die Vorschau wird grün, wenn es passt." % d.label

## Story, first steps, and a tip whenever nothing has moved for a while.
func _guide_tick(delta: float) -> void:
	if village.guest != "" or minigame != null: return
	if village.tutorial < 3:
		if guide_view.is_empty(): guide_view = [camera.position, camera.zoom.x]
		if [camera.position.distance_to(guide_view[0]) > 80.0 or not is_equal_approx(camera.zoom.x, guide_view[1]), inspected.x >= 0 or inspected_resident >= 0, drawer_open][village.tutorial]: village.tutorial += 1
	var state: Array = [village.tutorial] + Guide.progress(village)
	if state != guide_state:
		guide_state = state
		stuck = 0.0
		tip_wait = TIP_AFTER
		tip_level = 0
		guide_body = ""
		if village.tutorial >= 3 and village.story_seen < Guide.index(village):
			village.story_seen = Guide.index(village)
			guide_body = "Uhla erzählt: " + Guide.story(village)
			folded.erase("leitfaden")
	stuck += delta
	if stuck >= tip_wait:
		tip_wait = minf(tip_wait * 2.0, TIP_SLOWEST)
		_show_tip()

## The next tip (or the one with this number) goes into the box.
func _show_tip(level := -1) -> void:
	stuck = 0.0
	if level >= 0: tip_level = level
	var tips: Array = [Storyline.TUTORIAL[village.tutorial].tip] if village.tutorial < 3 else Guide.tips(village)
	guide_body = "Uhlas Tipp: " + tips[tip_level % tips.size()]
	tip_level += 1
	folded.erase("leitfaden")
	_update_guide()

func _update_guide() -> void:
	layout_panels.guide.visible = village.guest == "" and panels_visible and photo == null
	var open := not folded.has("leitfaden")
	if village.tutorial < 3:
		var step: Dictionary = Storyline.TUTORIAL[village.tutorial]
		guide_chapter.text = "Einführung · Schritt %d von 3" % (village.tutorial + 1)
		guide_task.text = step.task
		guide_text.text = guide_body if guide_body != "" else step.text
	else:
		guide_chapter.text = "Kapitel %d · %s" % Guide.chapter(village) if Guide.index(village) < Guide.total(village) else "Die Geschichte ist erzählt"
		guide_task.text = Guide.task(village)
		guide_text.text = guide_body
	guide_text.visible = open and guide_text.text != ""
	guide_row.visible = open
	guide_fold.text = "–" if open else "+"
	layout_panels.guide.size = Vector2.ZERO  # shrinks again after a long text

func _maker_of(good: String) -> String:
	for kind in Model.DEFS:
		var d: Dictionary = Model.DEFS[kind]
		if d.get("output", {}).has(good) or d.get("harvest", {}).has(good) or d.get("gather", "") == good: return kind
	return ""

## The most useful piece of advice for the village right now ("" = all well).
func advice() -> String:
	var v = village
	if v.speed == 0: return "Das Spiel ist pausiert – niemand arbeitet. Die Leertaste oder die Tempo-Knöpfe oben setzen es fort."
	for r in v.residents:
		if r.trapped: return "Ein Haus hat keinen Ausgang (Symbol !). Lege einen Weg an die Tür."
	if v.arrears: return "Zahlungsverzug bei der Waldsparkasse: Verkaufe Waren, damit die nächste Rate gezahlt wird (Dorfbuch, Gemeindekasse)."
	if v.hungry: return "Die Nahrung reicht nicht – alle arbeiten langsamer. Lege Beete und Beerengärten an oder baue eine Ofenstube."
	var idea := spending_idea()
	if idea != "" and int(v.resources.muenzen) >= 1500: return idea
	var vacant := ""
	for b in v.buildings.values():
		if vacant == "" and v.is_workplace(b.type) and not b.paused and _workers_of(b.id).is_empty(): vacant = Model.DEFS[b.type].label
	if vacant != "": return "%s hat keinen Waldling (Symbol ?). Baue oder erweitere ein Wurzelhäuschen." % vacant
	var full: Array[String] = []
	for k in v.resources:
		if k != "muenzen" and k != "wissen" and int(v.resources[k]) >= v.capacity(k): full.append(Model.NAMES[k])
	if not full.is_empty(): return "Lager voll: %s. Verkaufe im Reiter Lager oder baue eine Vorratsscheune." % ", ".join(full.slice(0, 3))
	if v.level() >= 6 and v.count("Koehlerei") + v.count("Lehmgrube") == 0: return "Neu ab Stufe 6: Bergbau – Köhlerei, Lehmgrube und Töpferei (Kategorie Bergbau)."
	if v.level() >= 8 and v.count("Schule") == 0: return "Neu ab Stufe 8: Waldschule und Rathaus (Kategorie Gemeinde). Das Dorfbuch (B) zeigt Forschung und Kasse."
	if v.level() >= 9 and v.count("Kontor") == 0: return "Neu ab Stufe 9: Das Handelskontor schickt Karawanen zu den Nachbardörfern."
	for o in v.orders:
		if int(v.resources[o.good]) >= 10: return "%s wartet auf %s: Waldkarte (K) öffnen und abgeben." % [Neighbors.data(o.to).name, Model.NAMES[o.good]]
	if int(v.resources.wissen) >= 20 and v.research.is_empty() and v.count("Schule") > 0: return "Es ist genug Wissen für die erste Forschung da: Dorfbuch (B), Reiter Forschung."
	return ""

## What a well-filled purse could buy next ("" = nothing in reach).
func spending_idea() -> String:
	var v = village
	for step in [["Rathaus", "Abgaben, Feste und Großprojekte"], ["Schule", "die Forschung"], ["Kontor", "Karawanen zu den Nachbardörfern"], ["Bibliothek", "die zweite Stufe der Forschung"], ["Universitaet", "die dritte Stufe der Forschung"], ["Akademie", "endlose Meisterforschung"]]:
		if v.count(step[0]) == 0 and v.level() >= int(Model.DEFS[step[0]].level): return "Du hast %d Münzen gespart. Baue: %s (Kategorie %s) für %s." % [v.resources.muenzen, Model.DEFS[step[0]].label, Model.DEFS[step[0]].category, step[1]]
	for key in Content.RESEARCH:
		if Society.research_issue(v, key) == "": return "Du kannst dir leisten: %s (%d Münzen). Dorfbuch (B), Reiter %s." % [Content.RESEARCH[key].label, Society.research_coins(v, key), "Großprojekte" if Content.RESEARCH[key].has("goods") else "Forschung"]
	for c in v.buildings:
		var b: Dictionary = v.buildings[c]
		if b.tier < 3 or b.tier >= Model.MAX_TIER or b.type in Model.DECORATIONS or v.level() < Model.UPGRADE_LEVEL[int(b.tier)]: continue
		if v.afford(v.upgrade_cost(c)): return "Meisterausbau möglich: %s auf Stufe %d, mit Ziegeln, Glas und Münzen. Gebäude anklicken und ausbauen." % [Model.DEFS[b.type].label, b.tier + 1]
	return ""

# ------------------------------------------------------------------ Dorfbuch

## Village book: research, treasury, neighbour trade and chronicle. The
## controls are built once; _update_book() only changes texts and states.
func _setup_book(layer: CanvasLayer) -> void:
	book = AcceptDialog.new()
	Look.dress(book, ui_theme)
	book.title = "Dorfbuch von Mooswinkel"
	book.ok_button_text = "Schließen"
	var tabs := TabContainer.new()
	tabs.custom_minimum_size = Vector2(720, 360)
	book.add_child(tabs)
	book_tabs = tabs
	# Research
	var page := _book_page(tabs, "Forschung")
	book_labels.research = _label("", page, 14)
	var projects := _book_page(tabs, "Großprojekte")
	book_labels.projects = _label("", projects, 14)
	for key in Content.RESEARCH:
		var b := _button("", projects if Content.RESEARCH[key].has("goods") else page, func(): _choose_project(key) if Content.RESEARCH[key].has("goods") else Society.do_research(village, key); _update_ui())
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 13)
		research_buttons[key] = b
	# Treasury
	page = _book_page(tabs, "Gemeindekasse")
	book_labels.treasury = _label("", page, 14)
	book_labels.treasury.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	book_labels.treasury.custom_minimum_size.x = 660
	for i in range(Content.LOANS.size()):
		loan_buttons.append(_button("", page, func(): Society.take_loan(village, i); _update_ui()))
	festival_button = _button("", page, func(): Society.hold_festival(village); _update_ui())
	for i in range(3):
		repay_buttons.append(_button("", page, func(): Society.repay(village, i); _update_ui()))
	# Trade
	page = _book_page(tabs, "Nachbardörfer")
	book_labels.trade = _label("", page, 13)
	book_labels.trade.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	book_labels.trade.custom_minimum_size.x = 660
	var row := HBoxContainer.new()
	page.add_child(row)
	trade_to = OptionButton.new()
	for n in Content.NEIGHBORS: trade_to.add_item(n.name)
	row.add_child(trade_to)
	trade_good = OptionButton.new()
	for k in Model.PRICES: trade_good.add_item(Model.NAMES[k])
	row.add_child(trade_good)
	trade_amount = SpinBox.new()
	trade_amount.min_value = 1
	trade_amount.max_value = Society.CARAVAN_LOAD
	trade_amount.value = 10
	row.add_child(trade_amount)
	trade_bring = CheckBox.new()
	trade_bring.text = "Tauschware mitbringen"
	row.add_child(trade_bring)
	for control in [trade_to, trade_good]: control.item_selected.connect(func(_i): _update_ui())
	trade_amount.value_changed.connect(func(_v): _update_ui())
	trade_bring.toggled.connect(func(_on): _update_ui())
	book_labels.quote = _label("", page, 14)
	book_labels.quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	book_labels.quote.custom_minimum_size.x = 660
	var actions := HBoxContainer.new()
	page.add_child(actions)
	trade_send = _button("Karawane losschicken", actions, func(): Society.send_caravan(village, _trade_key(), _trade_good_key(), int(trade_amount.value), trade_bring.button_pressed); _update_ui())
	trade_route = _button("Als Handelsroute einrichten", actions, func(): Society.add_route(village, _trade_key(), _trade_good_key(), int(trade_amount.value), trade_bring.button_pressed); _update_ui())
	_button("Alle Routen auflösen", actions, func(): village.routes.clear(); village.notice = "Alle Handelsrouten aufgelöst."; _update_ui())
	offer_button = _button("", page, func(): Society.buy_offer(village); _update_ui())
	# Collection book and daily task
	page = _book_page(tabs, "Sammelbuch")
	book_labels.collection = _label("", page, 14)
	book_labels.collection.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	book_labels.collection.custom_minimum_size.x = 660
	# Chronicle
	page = _book_page(tabs, "Waren")
	var balance_head := _label("Was gestern und heute ins Lager kam (+) und was es verließ (−): Ernte, Herstellung, Verbrauch, Bau, Verkauf und Handel. Ein Dorftag dauert vier Minuten. Rot: Davon ging mehr weg, als kam, und der Vorrat reicht so keinen Tag mehr.", page, 13)
	balance_head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	balance_head.custom_minimum_size.x = 660
	balance_table = RichTextLabel.new()
	balance_table.bbcode_enabled = true
	balance_table.fit_content = true
	balance_table.scroll_active = false
	balance_table.custom_minimum_size.x = 660
	balance_table.add_theme_font_size_override("normal_font_size", 14)
	balance_table.add_theme_font_size_override("bold_font_size", 14)
	balance_table.add_theme_color_override("default_color", Color("3a2a1a"))
	balance_table.add_theme_constant_override("outline_size", 0)
	page.add_child(balance_table)
	page = _book_page(tabs, "Chronik")
	book_labels.chronicle = _label("", page, 13)
	# Help per system
	page = _book_page(tabs, "Hilfe")
	var help := _label(HELP_TEXT, page, 13)
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.custom_minimum_size.x = 660
	layer.add_child(book)

## A landmark needs a place first: the book closes and the mouse carries it.
func _choose_project(key: String) -> void:
	if not Projects.building(village, key).is_empty():
		Projects.extend(village, key)
		return
	book.hide()
	selected = Projects.kind_of(key)
	mode = "Bauen"
	moving = Vector2i(-1, -1)
	open_drawer(Model.DEFS[selected].category)
	_catalog()
	village.notice = "Wähle einen Bauplatz für: %s." % Model.DEFS[selected].label

func _setup_map(layer: CanvasLayer) -> void:
	map_window = AcceptDialog.new()
	Look.dress(map_window, ui_theme)
	map_window.title = "Waldkarte"
	map_window.ok_button_text = "Schließen"
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	map_window.add_child(scroll)
	forest_map = ForestMap.new()
	forest_map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(forest_map)
	forest_map.setup(self, true)
	layer.add_child(map_window)
	visit_bar = ForestMap.new()
	var bar := _panel(Vector2(10, 84), Vector2(660, 0), layer, "visit")
	bar.add_child(visit_bar)
	visit_bar.setup(self, false)
	layout_panels.visit.visible = false

## The balance of goods as a table; what runs short is red and comes first.
func balance_text() -> String:
	var rows: Array = village.balance()
	if rows.is_empty(): return "Noch ist nichts ins Lager gekommen."
	var cells: Array = ["[b]Ware[/b]", "[b]Lager[/b]", "[b]Gestern +[/b]", "[b]Gestern −[/b]", "[b]Heute +[/b]", "[b]Heute −[/b]", "[b]Hinweis[/b]"]
	for row in rows:
		var note: String = "wird knapp" if row.short else "Lager voll" if row.full else ""
		var line: Array = [Model.NAMES[row.good], str(row.stock) if row.room < 0 else "%d / %d" % [row.stock, row.room], str(row.last[0]), str(row.last[1]), str(row.today[0]), str(row.today[1]), note]
		for cell in line: cells.append("[color=#b3261e]%s[/color]" % cell if row.short else cell)
	return "[table=7]%s[/table]" % "".join(cells.map(func(c): return "[cell padding=0,0,18,3]%s[/cell]" % c))

func _book_page(tabs: TabContainer, title: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = title
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 6)
	scroll.add_child(box)
	return box

func _trade_key() -> String:
	return Content.NEIGHBORS[maxi(0, trade_to.selected)].key

func _trade_good_key() -> String:
	return Model.PRICES.keys()[maxi(0, trade_good.selected)]

func _update_book() -> void:
	if book == null or not book.visible: return
	var v = village
	# Research
	book_labels.research.text = "Wissen: %d   ·   Schulen, Bibliothek, Universität und Akademie schaffen Wissen.   ·   Münzen: %d" % [v.resources.wissen, v.resources.muenzen]
	book_labels.projects.text = "Große Vorhaben des Rathauses: Du bezahlst die Münzen und suchst den Bauplatz aus, die Waldlinge tragen die Waren hin.\nDie Wirkung beginnt, wenn das Bauwerk steht.   ·   Münzen: %d" % v.resources.muenzen
	for key in research_buttons:
		var d: Dictionary = Content.RESEARCH[key]
		var issue: String = Society.research_issue(v, key)
		var done: bool = Society.researched(v, key) and not d.get("repeat", false)
		var head := "%s · %s" % [d.branch, d.label]
		if d.get("repeat", false): head += " (Stufe %d)" % int(v.research.get(key, 0))
		var price := {"wissen": Society.research_cost(v, key), "muenzen": Society.research_coins(v, key)}
		price.merge(d.get("goods", {}))
		for k in price.keys(): if int(price[k]) == 0: price.erase(k)
		research_buttons[key].text = "%s%s\n%s%s" % ["✓ " if done else "", head, d.text, "" if done and issue != "" else "\n%s%s" % [_cost(price), "" if issue == "" else " – " + issue]]
		research_buttons[key].disabled = issue != ""
	# Treasury
	var lines: Array[String] = []
	if v.count("Rathaus") == 0:
		lines.append("Noch kein Rathaus. Mit dem Rathaus (Kategorie Gemeinde, ab Dorfstufe 8) zahlen die Waldlinge Abgaben, Betriebe kosten etwas Unterhalt, und die Waldsparkasse vergibt Kredite.")
	else:
		lines.append("Abgaben je Dorftag: +%d Münzen   ·   Unterhalt der Betriebe: −%d Münzen" % [Society.tax_income(v), Society.upkeep(v)])
	if not v.ledger.is_empty():
		lines.append("Letzter Abschluss (Tag %d): Abgaben +%d, Unterhalt −%d, Zinsen −%d, Tilgung −%d%s" % [v.ledger.get("tag", 0), v.ledger.get("steuern", 0), v.ledger.get("unterhalt", 0), v.ledger.get("zinsen", 0), v.ledger.get("tilgung", 0), ", gepfändete Waren %d" % v.ledger.pfand if int(v.ledger.get("pfand", 0)) > 0 else ""])
	lines.append("Schulden: %d von %d Münzen Kreditrahmen   ·   Bonität: %d / 100" % [Society.debt(v), Society.credit_limit(v), v.bonitaet])
	if v.arrears: lines.append("ZAHLUNGSVERZUG: keine neuen Kredite, Werkstätten 10 % langsamer. Zahle die nächste Rate pünktlich – das Dorf geht nie unter.")
	for n in Society.needs(v):
		lines.append("Wunsch der Waldlinge – %s: %d %s je Dorftag (%s)" % [n.label, n.amount, Model.NAMES[n.good], "erfüllt: Abgaben +25 %, Erfahrung" if n.met else "fehlt im Lager"])
	book_labels.treasury.text = "\n".join(lines)
	festival_button.text = "Dorffest ausrichten: %d Münzen (+%d Erfahrung, ein Tag schnelleres Wachsen und Werkeln)" % [Society.festival_cost(v), Society.festival_cost(v) / 3]
	festival_button.disabled = v.count("Rathaus") == 0 or int(v.resources.muenzen) < Society.festival_cost(v)
	for i in range(loan_buttons.size()):
		var l: Dictionary = Content.LOANS[i]
		var issue: String = Society.loan_issue(v, i)
		loan_buttons[i].text = "%s aufnehmen: +%d Münzen, %d Tage, %.1f %% Zins je Tag%s" % [l.label, l.amount, l.days, Society.loan_rate(v, i) * 100.0, "" if issue == "" else "\n" + issue]
		loan_buttons[i].disabled = issue != ""
	for i in range(repay_buttons.size()):
		repay_buttons[i].visible = i < v.loans.size()
		if i < v.loans.size():
			repay_buttons[i].text = "%s ablösen: Rest %d Münzen (Rate %d je Tag)" % [v.loans[i].label, v.loans[i].rest, v.loans[i].installment]
			repay_buttons[i].disabled = int(v.resources.muenzen) < int(v.loans[i].rest)
	# Trade
	lines = []
	for n in Content.NEIGHBORS:
		var wants: Array[String] = []
		for k in n.wants: wants.append(Model.NAMES[k])
		lines.append("%s, %s · Freundschaft %d/5 · sucht %s · bietet %s · %d s" % [n.name, n.kind, Society.relation_level(v, n.key), ", ".join(wants), Model.NAMES[n.offers], int(n.time)])
	lines.append("")
	lines.append("Karawanen: %d von %d unterwegs%s" % [v.caravans.size(), Society.caravan_slots(v), "" if Society.caravan_slots(v) > 0 else " (baue ein Handelskontor, Kategorie Gemeinde)"])
	for c in v.caravans:
		lines.append("  → %s: %d %s, zurück in %d s mit %d Münzen" % [Society.neighbor(c.to).name, c.amount, Model.NAMES[c.good], ceili(c.t), c.coins])
	for r in v.routes:
		lines.append("  Route: %d %s nach %s%s" % [r.amount, Model.NAMES[r.good], Society.neighbor(r.to).name, " (mit Tauschware)" if r.bring else ""])
	book_labels.trade.text = "\n".join(lines)
	var amount := int(trade_amount.value)
	var good := _trade_good_key()
	var coins: int = Society.quote(v, _trade_key(), good, amount)
	var issue: String = Society.caravan_issue(v, _trade_key(), good, amount)
	book_labels.quote.text = "%d %s (im Lager: %d) bringen in %s %d Münzen – beim Händler %d.%s" % [amount, Model.NAMES[good], v.resources.get(good, 0), Society.neighbor(_trade_key()).name, coins, amount * int(Model.PRICES[good]), "" if issue == "" else "\n" + issue]
	trade_send.disabled = issue != ""
	trade_route.disabled = Society.route_issue(v, _trade_key()) != ""
	trade_route.tooltip_text = Society.route_issue(v, _trade_key())
	offer_button.visible = Society.event_active(v, "wanderhaendler") and v.event.has("good")
	if offer_button.visible:
		offer_button.text = "Wanderhändler: %d %s für %d Münzen kaufen" % [v.event.amount, Model.NAMES[v.event.good], v.event.price]
	# Collection book
	lines = [Progress.daily_text(v), ""]
	for key in Content.BOOK_PAGES:
		var p: Dictionary = Content.BOOK_PAGES[key]
		var rows: Array = Progress.page(v, key)
		var found := rows.filter(func(r): return r[1]).size()
		var gift: String = Model.DEFS[p.gift].label
		lines.append("%s %s: %d von %d – %s. Geschenk: %s%s" % ["✓" if found == rows.size() else "○", p.label, found, rows.size(), p.text, gift, " (im Baumenü unter Natur)" if found == rows.size() else ""])
		lines.append("    " + "  ·  ".join(rows.map(func(r): return ("✓ " if r[1] else "○ ") + str(r[0]))))
	book_labels.collection.text = "\n".join(lines)
	# Chronicle
	lines = ["Dorfruf: %s   (%d von %d Einträgen)" % ["★".repeat(Society.stars(v)) + "☆".repeat(5 - Society.stars(v)), v.achievements.size(), Content.ACHIEVEMENTS.size()], _rank_text(v), ""]
	for a in Content.ACHIEVEMENTS:
		var p: Array = Society.achievement_progress(v, a)
		if v.achievements.has(a.key): lines.append("✓ %s – %s (Tag %d)" % [a.label, a.text, v.achievements[a.key]])
		else: lines.append("○ %s – %s: %d / %d   (+%d Münzen)" % [a.label, a.text, p[0], p[1], a.coins])
	book_labels.chronicle.text = "\n".join(lines)
	balance_table.text = balance_text()

func _rank_text(v) -> String:
	var text := "Rang: %s" % Content.RANKS[v.rank].name
	var rows: Array = Society.rank_progress(v)
	if rows.is_empty(): return text + " – mehr geht nicht!"
	return text + "   ·   Nächster Rang %s: %s" % [Content.RANKS[v.rank + 1].name, ", ".join(rows.map(func(r): return "%s %s %d/%d" % ["✓" if r[1] >= r[2] else "○", Content.RANK_NEEDS[r[0]], r[1], r[2]]))]

# ------------------------------------------------------------------ input

func _unhandled_input(event: InputEvent) -> void:
	if minigame != null:
		# The village keys rest while a mini-game is open; Esc leaves it.
		if event.is_action_pressed("ui_cancel"):
			minigame.close()
		return
	if photo != null:
		if photo.handle(event): return
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F12:
		_open_photo()
		return
	elif home != null and _visit_input(event): return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE and not drawer_open and moving.x < 0 and mode == "Info": _open_menu()
		elif event.keycode == KEY_ESCAPE:
			drawer_open = false
			drawer.visible = false
			moving = Vector2i(-1,-1)
			mode = "Info"
			inspected_resident = -1
			world.selected_resident = -1
		if event.keycode == KEY_F5: _save()
		if event.keycode == KEY_K: _open_map()
		if event.keycode == KEY_B: _open_book()
		if event.keycode == KEY_Q and event.ctrl_pressed: _open_menu()
		if event.keycode == KEY_F11: _set_fullscreen(not _is_fullscreen())
		if event.keycode == KEY_SPACE: village.speed = 1 if village.speed == 0 else 0
		if event.keycode == KEY_G: grid = not grid; world.ground_revision = -1
		if event.keycode == KEY_HOME: camera.position = cell_pos(Vector2i(14,11)); following = false
		if event.keycode == KEY_TAB:
			panels_visible = not panels_visible
			for panel in main_panels: panel.visible = panels_visible
			drawer.visible = panels_visible and drawer_open
		_update_ui()
	# Touch screens: one finger drags the camera (except while drawing
	# roads), two fingers zoom. Taps arrive as emulated mouse clicks.
	if event is InputEventScreenTouch:
		if event.pressed: touches[event.index] = event.position
		else: touches.erase(event.index)
	if event is InputEventScreenDrag:
		if touches.size() >= 2 and touches.has(event.index):
			var other := Vector2.ZERO
			for index in touches:
				if index != event.index: other = touches[index]
			var before: float = maxf(1.0, other.distance_to(touches[event.index]))
			var after: float = maxf(1.0, other.distance_to(event.position))
			camera.zoom = Vector2.ONE * clampf(camera.zoom.x * after / before, 0.45, 2.2)
		elif not sweeping and not (mode == "Bauen" and selected == "Weg"):
			camera.position -= event.relative / camera.zoom
			following = false
		touches[event.index] = event.position
	if event is InputEventMouseMotion:
		if dragging:
			camera.position -= event.relative / camera.zoom
			following = false
		elif sweeping and event.button_mask & MOUSE_BUTTON_MASK_LEFT: _sweep(get_canvas_transform().affine_inverse() * event.position)
		elif mode == "Bauen" and selected == "Weg" and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_paint_roads(last_road,world_cell(get_global_mouse_position()))
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_MIDDLE: dragging = event.pressed
		if not event.pressed:
			last_road = Vector2i(-1,-1)
			if event.button_index == MOUSE_BUTTON_LEFT: sweeping = false
			return
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			var before := get_global_mouse_position()
			camera.zoom = Vector2.ONE * clampf(camera.zoom.x * (1.12 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1/1.12),0.45,2.2)
			camera.position += before-get_global_mouse_position()
			return
		var world_pos: Vector2 = get_canvas_transform().affine_inverse()*event.position
		var c := world_cell(world_pos)
		# Selecting, moving, demolishing and harvesting hit the picture of a
		# building (roof, walls, crown), not just its ground cell.
		if event.button_index == MOUSE_BUTTON_RIGHT or (event.button_index == MOUSE_BUTTON_LEFT and mode in ["Info","Abriss"]) or (mode == "Bewegen" and moving.x < 0):
			var picked := target_at(world_pos)
			if picked.x >= 0: c = picked
			last_pick = world_pos
		if event.button_index == MOUSE_BUTTON_LEFT and mode == "Info":
			var thing: Dictionary = world.lost_at(world_pos)
			if not thing.is_empty():
				Favors.found(village, thing)
				_update_ui()
				return
			var fungus: Vector2i = world.mushroom_at(world_pos)
			if fungus.x >= 0:
				Weather.pick(village, fungus)
				sweeping = true
				last_sweep = get_global_mouse_position()
				_update_ui()
				return
			var rid: int = world.resident_at(world_pos)
			if rid >= 0:
				for w in village.walkers: if w.id == rid:
					_open_walker(w)
					return
				_select_resident(rid)
				_open_favor(rid)
				return
			var animal: Dictionary = world.animals_view.animal_at(world_pos)
			if not animal.is_empty():
				var label: String = world.animals_view.LABELS.get(animal.species, "Ein Tier")
				if not village.animal_bonus(label): village.notice = "%s schaut dich an." % label
				world.hearts(world.grid_to_screen(Vector2(animal.x, animal.y)))
				_update_ui()
				return
		if not village.inside(c): return
		if event.button_index == MOUSE_BUTTON_RIGHT:
			_inspect(c)
			village.harvest(c)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			match mode:
				"Bauen":
					if village.place(c,selected):
						if selected == "Weg": last_road = c
						_catalog()
				"Info": _click_info(c)
				"Abriss":
					var target: int = village.buildings.get(village.anchor(c), {}).get("id", -1)
					if target >= 0 and doomed != target and Families.lives_in(village, target):
						doomed = target
						village.notice = "Hier wohnt eine Familie mit Kind, sie müsste fortziehen. Zum Abreißen noch einmal klicken."
					else:
						doomed = -1
						village.remove(c)
				"Bewegen":
					if moving.x < 0:
						moving = village.anchor(c)
						if moving.x >= 0: village.notice = "Neuen Bauplatz für %s wählen. Esc bricht ab." % Model.DEFS[village.buildings[moving].type].label
					elif village.move_building(moving,c): moving = Vector2i(-1,-1)
		_update_ui()

## Building a click at this place hits. What the player sees in front wins; a
## further click on the same spot goes on to the next one hidden behind it.
## Demolishing and moving take the selected building if it lies under the mouse.
func target_at(world_pos: Vector2) -> Vector2i:
	var all: Array = world.buildings_at(world_pos)
	if all.is_empty():
		var c := village.anchor(world_cell(world_pos))
		return c if village.buildings.has(c) else Vector2i(-1, -1)
	var at := all.find(inspected)
	if at < 0: return all[0]
	if mode != "Info": return inspected
	var b: Dictionary = village.buildings[inspected]
	# A bed that waits for its second click to be sown keeps it.
	if Model.DEFS[b.type].has("harvest") and (not b.get("sown", true) or b.progress >= 1.0): return inspected
	return all[(at + 1) % all.size()] if world_pos.distance_to(last_pick) < 12.0 / camera.zoom.x else all[0]

func mark_color() -> Color:
	return {"Abriss": Color("ff6a55"), "Bewegen": Color("6fc3ff")}.get(mode, Color("fffbe0"))

## Sign at a building: what is ripe when, under the mouse also the name.
func sign_text(c: Vector2i, named: bool) -> String:
	var b: Dictionary = village.buildings[c]
	var text := harvest_text(b)
	if not named or b.type == "Weg": return text
	var label: String = Model.DEFS[b.type].label if b.type != "Wildbaum" or b.stock <= 0 else "Waldbaum"
	return label if text == "" else (text if b.type == "Feld" else "%s · %s" % [label, text])

## What the mouse points at; nothing while it is over a panel or a game.
func _update_hover() -> void:
	hover_cell = Vector2i(-1, -1)
	hover_resident = -1
	if minigame != null or photo != null or get_viewport().gui_get_hovered_control() != null: return
	var at := get_global_mouse_position()
	if mode == "Info":
		hover_resident = world.resident_at(at)
		if hover_resident >= 0: return
	if mode in ["Info", "Abriss"] or mode == "Bewegen" and moving.x < 0:
		hover_cell = target_at(at)
		if mode == "Info" and hover_cell.x >= 0 and village.buildings[hover_cell].type == "Weg": hover_cell = Vector2i(-1, -1)

## Left click: a ripe bed, berry garden or fruit tree is harvested by hand, everything
## else shows its information. An empty bed is sown by the second click, so
## the crop can be chosen first.
func _click_info(c: Vector2i) -> void:
	var before := inspected
	_inspect(c)
	var b: Dictionary = village.buildings.get(inspected, {})
	if village.wild_apples(inspected):
		village.harvest(inspected)
		return
	if b.is_empty() or not Model.DEFS[b.type].has("harvest"): return
	if village.resting(b): village.harvest(inspected)  # says why there is nothing to pick
	elif b.get("sown", true) and b.progress >= 1.0:
		sweeping = true
		last_sweep = get_global_mouse_position()
		if building_state(b) == "full": village.notice = "Kein Platz im Lager für die ganze Ernte. Verkaufe Waren oder baue eine Vorratsscheune (Rechtsklick erntet trotzdem)."
		else: village.harvest(inspected)
	elif not b.get("sown", true) and before == inspected: village.harvest(inspected)

## Everything ripe under the drawn line is harvested; withered beds are cleared.
func _sweep(to: Vector2) -> void:
	var from := last_sweep
	last_sweep = to
	var steps := maxi(1, ceili(from.distance_to(to) / 14.0))
	for i in range(1, steps + 1):
		var fungus: Vector2i = world.mushroom_at(from.lerp(to, float(i) / steps))
		if fungus.x >= 0: Weather.pick(village, fungus)
		var c: Vector2i = world.building_at(from.lerp(to, float(i) / steps))
		var b: Dictionary = village.buildings.get(c, {})
		if b.is_empty() or not Model.DEFS[b.type].has("harvest") or not b.get("sown", true) or b.progress < 1.0 or village.resting(b): continue
		if building_state(b) == "full": village.notice = "Kein Platz im Lager für die ganze Ernte."
		elif village.harvest(c): _inspect(c)
	_update_ui()

## Picture of one building: its id picks the version, so it stays the same
## after moving, saving and loading.
func look(kind: String, id: int) -> String:
	if kind == "Dorflinde":
		var leaves: String = "Dorflinde_" + Content.TREE_SEASONS[village.season()]
		return leaves if art.has(leaves) else kind
	var keys: Array = looks.get(kind, [kind])
	return keys[posmod(id, keys.size())]

func _inspect(c: Vector2i) -> void:
	inspected = village.anchor(c)
	inspected_resident = -1
	world.selected_resident = -1
	right_tabs.current_tab = 1

func _process(delta: float) -> void:
	hover = world_cell(get_global_mouse_position())
	_update_hover()
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE) and (photo == null or not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)): dragging = false
	var direction := Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
	if direction != Vector2.ZERO: following = false
	if following and world.resident_nodes.has(inspected_resident): camera.position = camera.position.lerp(world.resident_nodes[inspected_resident].position, 1.0 - exp(-delta * 6.0))
	camera.position += direction * delta*650 / camera.zoom.x
	camera.position.x = clampf(camera.position.x,-1550,1950)
	camera.position.y = clampf(camera.position.y,100,1800)
	var dt: float = minf(delta, 0.25)*village.speed
	village.tick(dt)
	if home != null:
		# Life at home goes on, its news are shown here too.
		var news: String = home.notice
		home.speed = village.speed
		home.tick(dt)
		home.events.clear()
		if home.notice != news: village.notice = home.notice
	world.update(delta, dt)
	_weather_sound()
	ui_timer += delta
	save_timer += delta
	_guide_tick(delta)
	toast_time -= delta
	toast.visible = toast_time > 0.0 and status.text != ""
	toast.modulate.a = clampf(toast_time / 0.6, 0.0, 1.0)
	if ui_timer >= 0.3:
		ui_timer = 0
		_update_ui()
	if save_timer >= 60:
		save_timer = 0
		_save()

func _paint_roads(from: Vector2i, to: Vector2i) -> void:
	if not village.unlocked(to): return
	var cursor := from if village.inside(from) else to
	while true:
		if not village.has_road(cursor):
			if not village.can_place(cursor,"Weg") or not village.afford(Model.DEFS.Weg.cost): break
			village.place(cursor,"Weg")
		if cursor == to: break
		if cursor.x != to.x: cursor.x += 1 if cursor.x < to.x else -1
		else: cursor.y += 1 if cursor.y < to.y else -1
	last_road = cursor
	_update_ui()

# ------------------------------------------------------------------ save/load

func _save() -> void:
	var file := FileAccess.open(SAVE+".tmp",FileAccess.WRITE)
	if file == null: village.notice = "Speichern fehlgeschlagen: Datei nicht beschreibbar."; return
	var saved_data: Dictionary = own_village().serialize()
	saved_data.settings = {"nightlight":dark,"grid":grid,"sound":sound_on,"zoom":camera.zoom.x,"camera_x":camera.position.x,"camera_y":camera.position.y}
	if home != null: saved_data.settings.merge({"zoom":home_view[1].x,"camera_x":home_view[0].x,"camera_y":home_view[0].y}, true)
	saved_data.saved_at = Time.get_unix_time_from_system()
	file.store_string(JSON.stringify(saved_data,"  "))
	file.close()
	var temp := FileAccess.open(SAVE+".tmp",FileAccess.READ)
	var check: Variant = JSON.parse_string(temp.get_as_text())
	temp.close()
	var verification = Model.new()
	if not verification.restore(check): village.notice = "Spielstandprüfung fehlgeschlagen. Der bisherige Stand bleibt erhalten."; return
	if FileAccess.file_exists(SAVE):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(SAVE),ProjectSettings.globalize_path(SAVE+".bak"))
	var result := DirAccess.rename_absolute(ProjectSettings.globalize_path(SAVE+".tmp"),ProjectSettings.globalize_path(SAVE))
	village.notice = "Dorf gespeichert. Eine Sicherung des vorherigen Standes bleibt erhalten." if result == OK else "Speichern fehlgeschlagen. Bisheriger Stand bleibt erhalten."
	_update_ui()

func _load(manual: bool) -> bool:
	go_home()
	for path in [SAVE,SAVE+".bak"]:
		if not FileAccess.file_exists(path): continue
		var file := FileAccess.open(path,FileAccess.READ)
		if file == null: continue
		var parser := JSON.new()
		var error := parser.parse(file.get_as_text())
		file.close()
		if error != OK: continue
		var data: Variant = parser.data
		var old_version: int = int(data.get("version",0)) if data is Dictionary and (data.get("version") is int or data.get("version") is float) else 0
		if village.restore(data):
			var settings: Variant = data.get("settings",{})
			if settings is Dictionary:
				dark = settings.get("nightlight",false) == true
				grid = settings.get("grid",false) == true
				if settings.has("sound"): sound_on = settings.get("sound",false) == true
				_apply_audio()
				if settings.get("zoom") is float or settings.get("zoom") is int:
					camera.zoom = Vector2.ONE*clampf(float(settings.zoom),0.45,2.2)
				if (settings.get("camera_x") is float or settings.get("camera_x") is int) and (settings.get("camera_y") is float or settings.get("camera_y") is int):
					camera.position = Vector2(clampf(float(settings.camera_x),-1550,1950),clampf(float(settings.camera_y),100,1800))
			village.notice = "Gespeichertes Dorf geladen." if path == SAVE else "Sicherung geladen: Der Hauptspielstand war beschädigt."
			if old_version < Model.SCHEMA:
				village.notice = "Dorf aus einer früheren Fassung übernommen. Neu: Waldlinge fällen Bäume, sammeln Stein und arbeiten in den Werkstätten."
			if village.centre().x < 0: village.notice = "Neu: Die Dorflinde wird die Mitte deines Dorfes. Sie kostet nichts und steht im Baumenü unter Gemeinde."
			_welcome_back(data.get("saved_at"))
			inspected = Vector2i(-1,-1)
			inspected_resident = -1
			moving = inspected
			_catalog()
			return true
	if manual: village.notice = "Kein gültiger Spielstand gefunden. Das aktuelle Dorf bleibt erhalten."
	return false

## Lets the beds catch up on the real time since the last save (older saves
## have no time stamp; a clock set back counts as no time).
func _welcome_back(saved_at: Variant) -> void:
	if not (saved_at is float or saved_at is int): return
	var away := clampf(Time.get_unix_time_from_system() - float(saved_at), 0.0, 30.0 * 86400.0)
	# Loading right after saving gives back exactly the saved village.
	if away < 5.0: return
	var found: Dictionary = village.grow_offline(away)
	if away < 60.0: return
	var news: Array[String] = []
	if found.ripe > 0: news.append("%d reif" % found.ripe)
	if found.old > 0: news.append("%d überreif (halber Ertrag)" % found.old)
	if found.gone > 0: news.append("%d verwelkt" % found.gone)
	if found.fallen > 0: news.append("%d mal sind Beeren oder Obst abgefallen" % found.fallen)
	village.notice = "Willkommen zurück! Du warst %s weg. %s" % [_span(away), "Beete, Beeren und Obst: %s." % ", ".join(news) if not news.is_empty() else "Alles ist weitergewachsen."]

func _span(seconds: float) -> String:
	var minutes := int(seconds / 60.0)
	if minutes >= 2880: return "%d Tage" % (minutes / 1440)
	if minutes >= 60: return "%d Std. %d Min." % [minutes / 60, minutes % 60]
	return "%d Min." % minutes

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_game()

func quit_game() -> void:
	_save()
	_save_settings()
	get_tree().quit()

func _save_settings() -> void:
	var cfg := ConfigFile.new()
	for k in volumes: cfg.set_value("audio",k,volumes[k])
	cfg.set_value("audio","on",sound_on)
	cfg.set_value("display","status",show_status)
	cfg.set_value("display","doing",show_doing)
	cfg.set_value("display","flashes",flashes)
	cfg.set_value("display","nightlight",dark)
	cfg.set_value("display","scale",ui_scale)
	cfg.set_value("display","folded",folded.keys())
	cfg.save(SETTINGS)

func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS) != OK:
		_apply_audio()
		return
	for k in volumes: volumes[k] = clampf(float(cfg.get_value("audio",k,volumes[k])),0.0,1.0)
	sound_on = cfg.get_value("audio","on",false) == true
	show_status = cfg.get_value("display","status",true) == true
	flashes = cfg.get_value("display","flashes",true) == true
	show_doing = cfg.get_value("display","doing",true) == true
	dark = cfg.get_value("display","nightlight",false) == true
	ui_scale = clampf(float(cfg.get_value("display","scale",1.0)),0.8,1.5)
	folded = {}
	var closed: Variant = cfg.get_value("display","folded",[])
	if closed is Array: for key in closed: folded[str(key)] = true
	_apply_scale()
	_apply_audio()

# ------------------------------------------------------------------ audio

func _setup_audio() -> void:
	for bus in ["Music","Ambience","SFX"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count-1,bus)
			AudioServer.set_bus_send(AudioServer.bus_count-1,"Master")
	ambient = AudioStreamPlayer.new()
	ambient.bus = "Ambience"
	add_child(ambient)
	ambient.stream = Sfx.ambience()
	rain = AudioStreamPlayer.new()
	rain.bus = "Ambience"
	add_child(rain)
	rain.stream = Sfx.rainfall()
	music = AudioStreamPlayer.new()
	music.bus = "Music"
	add_child(music)
	sfx = Sfx.new()
	add_child(sfx)

func _apply_audio() -> void:
	for bus in volumes:
		var index := AudioServer.get_bus_index(bus)
		if index >= 0:
			AudioServer.set_bus_volume_db(index,linear_to_db(maxf(volumes[bus],0.0001)))
			AudioServer.set_bus_mute(index,volumes[bus] <= 0.001)
	if ambient == null: return
	# The music takes a moment to generate: in the background, once sound is on.
	if sound_on and music.stream == null and music_task < 0:
		music_task = WorkerThreadPool.add_task(func(): _music_ready.call_deferred(Sfx.music()))
	for player in [ambient, music]:
		if sound_on and player.stream != null and not player.playing: player.play()
		elif not sound_on and player.playing: player.stop()

func _music_ready(stream: AudioStreamWAV) -> void:
	_finish_music_task()
	music.stream = stream
	_apply_audio()

## Every worker task has to be waited for, also when the game closes early.
func _finish_music_task() -> void:
	if music_task >= 0: WorkerThreadPool.wait_for_task_completion(music_task)
	music_task = -1

func _exit_tree() -> void:
	_finish_music_task()

## Rain in the background; thunder follows a moment after the lightning.
func _weather_sound() -> void:
	var wet: float = Weather.strength(village) if sound_on and Weather.now(village) in ["regen", "gewitter"] else 0.0
	if wet > 0.01:
		rain.volume_db = linear_to_db(wet)
		if not rain.playing: rain.play()
	elif rain.playing: rain.stop()
	var rumble := wet > 0.5 and Weather.storm(village) and fmod(world.visual_time, 7.0) > 1.2
	if rumble and not thundered: play_sfx("thunder", camera.position)
	thundered = rumble

func play_sfx(kind: String, at: Vector2) -> void:
	if not sound_on or sfx == null: return
	# Only audible near the camera; quieter further away.
	var distance := at.distance_to(camera.position) * camera.zoom.x
	if distance > 900: return
	sfx.play(kind, at, village.speed)

func _show_right(on: bool) -> void:
	layout_panels.right.visible = on
func _apply_scale() -> void:
	get_window().content_scale_factor = ui_scale
	_layout_ui()

## Dialogs never grow beyond the screen.
func _popup(dialog: Window, wanted: Vector2i) -> void:
	Look.open(dialog, wanted, get_viewport_rect().size)

func _open_menu() -> void:
	_popup(quit_dialog, Vector2i(400, 0))

func _open_photo() -> void:
	if minigame != null or photo != null: return
	photo = PhotoMode.new()
	add_child(photo)
	photo.setup(self)

func _is_fullscreen() -> bool:
	return get_window().mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]

## The window goes back to a size that fits the screen it is on (small
## laptops, Windows scaling, taskbar), centred there.
func _set_fullscreen(on: bool) -> void:
	var window := get_window()
	if on:
		window.mode = Window.MODE_EXCLUSIVE_FULLSCREEN  # borderless fullscreen leaves an undrawn, flickering edge on Windows
		return
	var usable := DisplayServer.screen_get_usable_rect(window.current_screen)
	window.mode = Window.MODE_WINDOWED
	window.size = Vector2i(1366, 824).min(Vector2i(Vector2(usable.size) * 0.92))
	window.position = usable.position + (usable.size - window.size) / 2

func _layout_ui() -> void:
	if layout_panels.size() < 5: return
	var extent := get_viewport_rect().size
	var top: Control = layout_panels.top
	top.custom_minimum_size.x = extent.x-20
	# The logo gives way before the bar needs a second row.
	var one_row := top_goods.get_combined_minimum_size().x + top_controls.get_combined_minimum_size().x + 8 + 26
	if not logo.visible: one_row += logo.custom_minimum_size.x + 8
	logo.visible = one_row <= extent.x - 20
	top.size = Vector2(extent.x-20, 0)
	var y := top.position.y + top.size.y + 10
	var room := extent.y - y - 10
	var right: Control = layout_panels.right
	var page: ScrollContainer = right_tabs.get_current_tab_control()
	var page_min: Vector2 = page.get_child(0).get_combined_minimum_size()
	var page_room := room - right.get_theme_stylebox("panel").get_minimum_size().y - right_tabs.get_tab_bar().size.y - 12
	page.custom_minimum_size = Vector2(page_min.x + (10 if page_min.y > page_room else 0), minf(page_min.y, page_room))
	right.size = Vector2.ZERO
	right.position = Vector2(extent.x-right.size.x-10, y)
	var left: Control = layout_panels.left
	left.position = Vector2(10, y)
	var wanted := -3.0
	for child in left_flow.get_children(): wanted += child.get_combined_minimum_size().y + 3
	left_flow.custom_minimum_size.y = minf(wanted, room - left.get_theme_stylebox("panel").get_minimum_size().y)
	left.size = Vector2.ZERO
	var drawer_panel: Control = layout_panels.drawer
	drawer_panel.position = Vector2(left.position.x + left.size.x + 8, y)
	drawer_panel.custom_minimum_size.y = room
	drawer_panel.size.y = room
	var bottom: Control = layout_panels.bottom
	bottom.position = Vector2((extent.x-bottom.size.x)*0.5, extent.y-bottom.size.y-14)
	layout_panels.visit.position = Vector2(10, y)
	var guide: Control = layout_panels.guide
	guide.size = Vector2.ZERO
	guide.position = Vector2((extent.x - guide.size.x) * 0.5, y)
	pause_sign.size = Vector2.ZERO
	pause_sign.position = Vector2((extent.x-pause_sign.size.x)*0.5, y + 6 + (guide.size.y + 6 if guide.visible else 0.0))

# ------------------------------------------------------------------ neighbours

func own_village():
	return village if home == null else home

func _open_book() -> void:
	if home != null: village.notice = "Das Dorfbuch liegt zu Hause in Mooswinkel."
	else: _popup(book, Vector2i(760,620))
	_update_ui()

func _open_map() -> void:
	if home != null or minigame != null: return
	for o in village.orders: forest_map.chosen = o.to
	forest_map.update()
	_popup(map_window, Vector2i(760, 620))

## Shows a neighbour village. Nothing can be built there; the own village goes
## on meanwhile.
func visit(key: String) -> void:
	if home != null: return
	map_window.hide()
	home = village
	home_view = [camera.position, camera.zoom]
	village = Model.new()
	Neighbors.build(village, key, home)
	Stories.arrive(home, key, village)
	village.speed = home.speed
	village.notice = "Willkommen in %s! Klicke die Waldlinge an, sie erzählen gern." % Neighbors.data(key).name
	_show_village(false)
	camera.position = cell_pos(Content.NEIGHBOR_VILLAGES[key].at)
	camera.zoom = Vector2.ONE
	visit_bar.chosen = key
	_update_ui()

func go_home() -> void:
	if home == null: return
	home.speed = village.speed
	village = home
	home = null
	_show_village(true)
	camera.position = home_view[0]
	camera.zoom = home_view[1]
	_update_ui()

func _show_village(own: bool) -> void:
	mode = "Info"
	moving = Vector2i(-1, -1)
	inspected = moving
	inspected_resident = -1
	following = false
	drawer_open = false
	drawer.visible = false
	world.selected_resident = -1
	for panel in main_panels: panel.visible = own and panels_visible
	drawer.visible = own and panels_visible and drawer_open
	layout_panels.visit.visible = not own
	world.rebuild()

## Looking around in a neighbour village: moving the view and talking.
## Returns true for what would change something there.
func _visit_input(event: InputEvent) -> bool:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			go_home()
			return true
		return event.keycode in [KEY_B, KEY_K, KEY_G, KEY_HOME, KEY_TAB]
	if not event is InputEventMouseButton or not event.pressed or not event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]: return false
	var at: Vector2 = get_canvas_transform().affine_inverse() * event.position
	if not world.lost_at(at).is_empty():
		Stories.found(home, village.guest)
		Stories.mark(home, village.guest, village)
		village.notice = home.notice
		_update_ui()
		return true
	var rid: int = world.resident_at(at)
	for r in village.residents:
		if r.id != rid: continue
		var post: bool = r.has("special") and Stories.letter(home, village.guest)
		if r.has("special") and Stories.waiting(home, village.guest):
			_open_story(village.guest)
			if post: village.notice = home.notice
			return true
		village.notice = "%s: „%s“" % [visitor_name(r), "Ein Brief für mich? Oh. Oh! Sag, dass die Antwort unterwegs ist." if post else Stories.chat(home, village.guest, r.face)]
		world.hearts(world.resident_nodes[rid].position)
		_update_ui()
		return true
	var animal: Dictionary = world.animals_view.animal_at(at)
	if not animal.is_empty():
		village.notice = "%s schaut dich an." % world.animals_view.LABELS.get(animal.species, "Ein Tier")
		world.hearts(world.grid_to_screen(Vector2(animal.x, animal.y)))
	_update_ui()
	return true

## The elder has a name of their own, the others are named like everybody.
func visitor_name(r: Dictionary) -> String:
	if r.has("special"): return Content.NEIGHBOR_VILLAGES[village.guest].elder_name
	return NAMES[_face_name(r.face, village.guest)]

func _face_name(face: int, from: String) -> int:
	return (face * 7 + from.length()) % NAMES.size()

## The elder tells the story of the village; the window follows the task.
func _open_story(key: String) -> void:
	var elder := {}
	for r in village.residents: if r.has("special"): elder = r
	# After the last word the window keeps the thanks.
	var ended := {"thanks": ""}
	talk_window.talk(func() -> Dictionary:
		var v = own_village()
		var close := func(): talk_window.hide()
		var made := {"title": "%s, %s" % [Content.NEIGHBOR_VILLAGES[key].elder_name, Neighbors.data(key).name], "variant": int(elder.variant), "words": ended.thanks, "buttons": [["Bis bald", close, ""]],
			"hearts": "Geschichte: %d von %d Kapiteln · Freundschaft %d von 5" % [Stories.row(v, key).done, Stories.CHAPTERS, Neighbors.friendship(v, key)]}
		if ended.thanks != "": return made
		if not Stories.waiting(v, key): return {}
		made.words = Stories.say(v, key)
		var pay: Array = Stories.reward(v, key)
		var t: Dictionary = Stories.open(v, key)
		if t.is_empty():
			made.task = "Belohnung: %d Münzen · %d Erfahrung. Es eilt nicht." % pay
			made.buttons = [["Mach ich", func(): Stories.begin(v, key); _story_changed(key), ""], ["Ein andermal", close, ""]]
			return made
		var p: Array = Stories.progress(v, key)
		made.task = "%s (%d von %d)\nBelohnung: %d Münzen · %d Erfahrung. Es eilt nicht." % ([Stories.task_text(v, key)] + p + pay)
		made.buttons = [["Geben" if t.kind == "bringen" else "Erledigt!", func(): ended.thanks = Stories.finish(v, key); _story_changed(key), "" if Stories.ready(v, key) else "Es fehlen noch %d." % (p[1] - p[0])]]
		if Stories.choices(v, key).size() > 1 and not Stories.ready(v, key): made.buttons.append(["Lieber etwas anderes", func(): Stories.swap(v, key); _story_changed(key), ""])
		made.buttons.append(["Bis bald", close, ""])
		return made)

func _story_changed(key: String) -> void:
	if home != null:
		Stories.mark(home, key, village)
		village.notice = home.notice
	talk_window.refresh()

## Conversation with a visitor in the own village.
func _open_walker(w: Dictionary) -> void:
	if w.has("born"):
		_open_child(w)
		return
	var words := {"text": Visits.talk(village, w)}
	talk_window.talk(func() -> Dictionary:
		if not village.walkers.any(func(o): return o.id == w.id): return {}
		var made := {"title": resident_name(w), "variant": int(w.variant), "words": words.text, "task": w.status + ".", "buttons": []}
		if w.want == "kauf" and not w.done:
			var there: bool = int(village.resources[w.good]) >= int(w.amount)
			made.buttons.append(["%d %s verkaufen (+%d Münzen)" % [w.amount, Model.NAMES[w.good], Visits.price(village, w)], func():
				if Visits.sell(village, w): words.text = "Herrlich, vielen Dank! Das trage ich ganz vorsichtig nach Hause."
				talk_window.refresh(), "" if there else "Im Lager ist nicht mehr genug %s." % Model.NAMES[w.good]])
		made.buttons.append(["Bis bald", func(): talk_window.hide(), ""])
		return made)
	_update_ui()

## Open tasks of the elders, one short line each.
func _update_story_box() -> void:
	var v = own_village()
	var lines: Array = []
	for key in v.stories:
		if Stories.open(v, key).is_empty(): continue
		lines.append(["%s: %s (%d von %d)" % ([Content.NEIGHBOR_VILLAGES[key].elder_name, Stories.task_text(v, key)] + Stories.progress(v, key)), key])
	while story_box.get_child_count() < lines.size():
		var b := _button("", story_box, func(): pass)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size.x = 250
		b.add_theme_font_size_override("font_size", 12)
		b.pressed.connect(func():
			_open_map()
			forest_map.chosen = b.get_meta("key")
			forest_map.update())
	for i in range(story_box.get_child_count()):
		var b: Button = story_box.get_child(i)
		b.visible = i < lines.size()
		if not b.visible: continue
		b.text = lines[i][0]
		b.set_meta("key", lines[i][1])

# ------------------------------------------------------------------ mini-games

## Mini-game that belongs to the inspected building ("" = none).
func _minigame_kind() -> String:
	return Progress.game_of(village.buildings[inspected].type) if village.buildings.has(inspected) else ""

func _close_minigame() -> void:
	if minigame != null: minigame.queue_free()
	minigame = null
	_update_ui()

func _start_minigame() -> void:
	var kind := _minigame_kind()
	if kind == "" or minigame != null: return
	var issue: String = Progress.minigame_issue(village, kind)
	if issue != "":
		village.notice = issue
		return
	var hut: Dictionary = village.buildings[inspected]
	var crew := _workers_of(hut.id)
	minigame = STAGES[kind].new()
	minigame.theme = ui_theme
	minigame.setup(village, kind, hut, crew[0] if not crew.is_empty() else {})
	minigame.sound.connect(func(sound_kind: String): play_sfx(sound_kind, camera.position))
	minigame.closed.connect(_close_minigame)
	ui_layer.add_child(minigame)
