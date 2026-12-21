extends VBoxContainer
## The painted forest map: the six neighbour villages to click on, below it the
## chosen village with its friendship, shop and big order. The same box serves as
## the bar while the player visits a village (map hidden).

const Content = preload("res://scripts/data/content.gd")
const Neighbors = preload("res://scripts/sim/neighbors.gd")
const Stories = preload("res://scripts/sim/stories.gd")
const MAP: Texture2D = preload("res://assets/painted/karte/waldkarte.png")
const HOME_AT := Vector2(0.49, 0.50)
const BUY := 10

var game
var chosen := "schilfhafen"
var pins := {}
var about: Label
var order_label: Label
var visit_button: Button
var order_button: Button
var buy_button: Button

func setup(owner_game, with_map: bool) -> void:
	game = owner_game
	add_theme_constant_override("separation", 8)
	if with_map:
		var picture := TextureRect.new()
		picture.texture = MAP
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.custom_minimum_size = Vector2(700, 400)
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		add_child(picture)
		for n in Content.NEIGHBORS:
			var pin: Button = game._button("", picture, func(): chosen = n.key; update())
			pin.add_theme_font_size_override("font_size", 13)
			_pin(pin, Content.NEIGHBOR_VILLAGES[n.key].map)
			pins[n.key] = pin
		var home: Label = game._label("Mooswinkel", picture, 15)
		home.add_theme_color_override("font_color", Color("2b3a1c"))
		home.add_theme_color_override("font_outline_color", Color("fff4d9"))
		home.add_theme_constant_override("outline_size", 6)
		_pin(home, HOME_AT)
	about = game._label("", self, 14)
	order_label = game._label("", self, 14)
	for label in [about, order_label]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = 620
	var row := HFlowContainer.new()
	add_child(row)
	visit_button = game._button("", row, func(): game.visit(chosen) if with_map else game.go_home())
	order_button = game._button("", row, func(): _deliver())
	buy_button = game._button("", row, func(): Neighbors.buy(_home(), chosen, BUY); _done())

static func _pin(control: Control, at: Vector2) -> void:
	control.set_anchors_preset(Control.PRESET_TOP_LEFT)
	control.anchor_left = at.x
	control.anchor_right = at.x
	control.anchor_top = at.y
	control.anchor_bottom = at.y
	control.grow_horizontal = Control.GROW_DIRECTION_BOTH
	control.grow_vertical = Control.GROW_DIRECTION_BOTH

func _home(): return game.own_village()

func _order() -> Dictionary:
	for o in _home().orders:
		if o.to == chosen: return o
	return {}

func _deliver() -> void:
	if not _order().is_empty(): Neighbors.deliver(_home(), _order())
	_done()

func _done() -> void:
	# Away from home the message belongs to the own village.
	game.village.notice = _home().notice
	game._update_ui()

func update() -> void:
	var v = _home()
	var waiting: Array = v.orders.map(func(o): return o.to)
	for key in pins:
		pins[key].text = "%s%s" % [Neighbors.data(key).name, "  !" if key in waiting or Stories.waiting(v, key) else ""]
		pins[key].modulate = Color(0.78, 0.95, 0.7) if key == chosen else Color.WHITE
	var n: Dictionary = Neighbors.data(chosen)
	var plan: Dictionary = Content.NEIGHBOR_VILLAGES[chosen]
	var friends := Neighbors.friendship(v, chosen)
	about.text = "%s, %s · Dorfoberhaupt: %s · Freundschaft %s\nSucht %s. Das Dorf wächst mit eurer Freundschaft." % [n.name, n.kind, plan.elder_name, "♥".repeat(friends) + "♡".repeat(5 - friends), ", ".join(n.wants.keys().map(func(k): return v.NAMES[k]))]
	var told: int = Stories.row(v, chosen).done
	about.text += "\nGeschichte: %d von %d Kapiteln. " % [told, Stories.CHAPTERS]
	if not Stories.open(v, chosen).is_empty(): about.text += "Offen: %s (%d von %d)." % ([Stories.task_text(v, chosen)] + Stories.progress(v, chosen))
	elif Stories.waiting(v, chosen): about.text += "%s möchte dir etwas erzählen." % plan.elder_name
	elif not Stories.over(v, chosen): about.text += "Weiter geht es mit %s." % ("dem ersten Herz" if told == 0 else "%d Herzen" % (told + 1))
	var o := _order()
	if o.is_empty():
		order_label.text = "Gerade keine Großbestellung." if v.level() >= Neighbors.ORDER_LEVEL else "Großbestellungen kommen ab Dorfstufe %d." % Neighbors.ORDER_LEVEL
	else:
		order_label.text = "%s bittet um %d %s %s. Geliefert: %d. Noch %d Dorftage.\nJede Lieferung wird sofort bezahlt; ist alles da, gibt es %d Münzen dazu und viel Freundschaft." % [plan.elder_name, o.amount, v.NAMES[o.good], Content.ORDER_REASONS[o.why], o.given, Neighbors.days_left(v, o), Neighbors.order_bonus(v, o)]
	order_button.visible = not o.is_empty()
	if not o.is_empty():
		var amount := mini(int(v.resources.get(o.good, 0)), int(o.amount) - int(o.given))
		order_button.disabled = amount <= 0
		order_button.text = "%d %s abgeben (+%d Münzen)" % [amount, v.NAMES[o.good], Neighbors.order_coins(v, o, amount)] if amount > 0 else "Keine %s im Lager" % v.NAMES[o.good]
	var here: bool = game.village.guest == chosen
	visit_button.text = "Zurück nach Mooswinkel (Esc)" if here else "%s besuchen" % n.name
	buy_button.visible = here
	if here:
		var issue := Neighbors.shop_issue(v, chosen, BUY)
		buy_button.disabled = issue != ""
		buy_button.text = "%d %s kaufen: %d Münzen" % [BUY, v.NAMES[n.offers], Neighbors.shop_price(v, chosen, BUY)] if issue == "" else "%s kaufen: %s" % [v.NAMES[n.offers], issue]
