extends RefCounted
## Rules of the baking game, without drawing: customers order, the dough gets
## its ingredients in the right order, is kneaded and goes into one of three
## ovens; golden bread is taken out and served.

signal event(kind: String)  # order, add, wrong, knead, oven, golden, burnt, served, raw, left

const INGREDIENTS := ["mehl", "milch", "eier", "honig", "beeren", "aepfel", "pflaumen", "kaese", "kraeuter", "kuerbis"]
## Recipes in the order they are learned; price: coins at village level 1.
const RECIPES := {
	"roggenbrot": {"label": "Roggenbrot", "steps": ["mehl", "milch", "kraeuter"], "price": 4},
	"honigbrot": {"label": "Honigbrot", "steps": ["mehl", "milch", "honig"], "price": 5},
	"beerentoertchen": {"label": "Beerentörtchen", "steps": ["mehl", "eier", "beeren"], "price": 5},
	"apfelkuchen": {"label": "Apfelkuchen", "steps": ["mehl", "eier", "milch", "aepfel"], "price": 7},
	"kaesestange": {"label": "Käsestange", "steps": ["mehl", "kaese", "milch"], "price": 6},
	"hefezopf": {"label": "Hefezopf", "steps": ["mehl", "milch", "eier", "honig"], "price": 7},
	"kraeuterfladen": {"label": "Kräuterfladen", "steps": ["mehl", "kraeuter", "kaese", "eier"], "price": 8},
	"kuerbisbrot": {"label": "Kürbisbrot", "steps": ["mehl", "kuerbis", "eier", "honig"], "price": 9},
	"pflaumenkuchen": {"label": "Pflaumenkuchen", "steps": ["mehl", "eier", "honig", "milch", "pflaumen"], "price": 11},
}
const START_RECIPES := 4
const ORDERS := 6
const OVENS := 3
const KNEADS := 4
const PALE := 6.0    # edible from here on
const GOLDEN := 9.0  # and golden from here on
## patience of a customer, seconds the bread stays golden, how many
## customers wait at once, and whether the recipe is covered after a look.
const LEVELS := {
	"leicht": {"patience": INF, "golden": INF, "waiting": 2, "covered": false},
	"normal": {"patience": 60.0, "golden": 6.0, "waiting": 3, "covered": false},
	"schwer": {"patience": 46.0, "golden": 4.0, "waiting": 3, "covered": true},
}

var rng := RandomNumberGenerator.new()
var level := "normal"
var known: Array = []
var to_come := ORDERS
var orders: Array = []  # {id, recipe, waited, guest, flawed}
var next_id := 1
var active := 0         # id of the order being mixed
var bowl: Array = []
var kneaded := 0
var ovens: Array = [{}, {}, {}]  # {} or {recipe, t, flawed}
var arrive := 0.0
var points := 0
var served: Array = []  # [recipe, points]
var missed := 0
var looked := 0.0       # seconds since the active order was chosen

func setup(level_key: String, recipes: int, seed_value := -1) -> void:
	level = level_key
	if seed_value >= 0: rng.seed = seed_value
	else: rng.randomize()
	known = RECIPES.keys().slice(0, clampi(recipes, START_RECIPES, RECIPES.size()))
	_arrive()

func done() -> bool:
	return to_come == 0 and orders.is_empty()

func order(id: int) -> Dictionary:
	for o in orders: if o.id == id: return o
	return {}

func _arrive() -> void:
	if to_come <= 0: return
	to_come -= 1
	orders.append({"id": next_id, "recipe": known[rng.randi_range(0, known.size() - 1)], "waited": 0.0, "guest": rng.randi_range(0, 8), "flawed": false})
	next_id += 1
	arrive = rng.randf_range(5.0, 9.0)
	event.emit("order")
	if active == 0: _pick()

## Is something for this order already in an oven?
func _baking(o: Dictionary) -> bool:
	var same := orders.filter(func(p): return p.recipe == o.recipe)
	return ovens.filter(func(b): return b.get("recipe", "") == o.recipe).size() > same.find(o)

## The next order that nobody works on yet.
func _pick() -> void:
	active = 0
	bowl = []
	kneaded = 0
	looked = 0.0
	for o in orders:
		if not _baking(o):
			active = o.id
			return

func choose(id: int) -> void:
	if id == active or order(id).is_empty() or _baking(order(id)): return
	active = id
	bowl = []
	kneaded = 0
	looked = 0.0

func steps() -> Array:
	return RECIPES[order(active).recipe].steps if active > 0 else []

func mixed() -> bool:
	return active > 0 and bowl.size() == steps().size()

func covered() -> bool:
	return bool(LEVELS[level].covered) and looked > 4.0

func add(ingredient: String) -> void:
	if active == 0 or mixed(): return
	if steps()[bowl.size()] == ingredient:
		bowl.append(ingredient)
		event.emit("add")
	else:
		# The dough is spoilt: start again, with a look at the recipe.
		order(active).flawed = true
		bowl = []
		looked = 0.0
		event.emit("wrong")

## Kneads the dough; when it is ready it goes into a free oven.
func knead() -> void:
	if not mixed(): return
	if kneaded < KNEADS:
		kneaded += 1
		event.emit("knead")
	if kneaded >= KNEADS: _to_oven()

func _to_oven() -> void:
	for i in range(OVENS):
		if ovens[i].is_empty():
			var o := order(active)
			ovens[i] = {"recipe": o.recipe, "t": 0.0, "flawed": o.flawed}
			event.emit("oven")
			_pick()
			return

## pale, golden or burnt; raw before that.
func state(i: int) -> String:
	if ovens[i].is_empty(): return ""
	var t: float = ovens[i].t
	if t < PALE: return "raw"
	if t < GOLDEN: return "pale"
	return "golden" if t < GOLDEN + float(LEVELS[level].golden) else "burnt"

func take(i: int) -> void:
	var s := state(i)
	if s == "": return
	if s == "raw":
		event.emit("raw")
		return
	var bread: Dictionary = ovens[i]
	ovens[i] = {}
	if s == "burnt":
		event.emit("burnt")
		for o in orders: if o.recipe == bread.recipe: o.flawed = true
	else:
		for o in orders:
			if o.recipe != bread.recipe: continue
			var p := 2 if s == "golden" and not bread.flawed else 1
			points += p
			served.append([o.recipe, p])
			orders.erase(o)
			event.emit("served")
			break
	if active == 0 or order(active).is_empty(): _pick()
	elif mixed() and kneaded >= KNEADS: _to_oven()

func advance(dt: float) -> void:
	looked += dt
	for i in range(OVENS):
		if ovens[i].is_empty(): continue
		var before := state(i)
		ovens[i].t += dt
		if state(i) != before and state(i) in ["golden", "burnt"]: event.emit("golden" if state(i) == "golden" else "burnt")
	for o in orders.duplicate():
		o.waited += dt
		if o.waited > float(LEVELS[level].patience):
			orders.erase(o)
			missed += 1
			event.emit("left")
			if o.id == active: _pick()
	if to_come > 0 and orders.size() < int(LEVELS[level].waiting):
		arrive -= dt
		if arrive <= 0.0 or orders.is_empty(): _arrive()

func stars() -> int:
	return int(points >= 5) + int(points >= 8) + int(points >= 11)

func goods(growth: float) -> Dictionary:
	var coins := 0.0
	var bread := 0.0
	for s in served:
		coins += float(RECIPES[s[0]].price) * s[1] * 0.5
		bread += s[1] * 0.5
	if served.is_empty(): return {}
	return {"brot": maxi(1, roundi(bread * growth)), "muenzen": maxi(1, roundi(coins * growth))}
