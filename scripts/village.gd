extends RefCounted
## Pure simulation. Coordinates and save data never depend on the renderer.
## Resident behaviour lives in sim/residents.gd, path finding in
## sim/navigation.gd; both keep their state inside this model.
const Residents = preload("res://scripts/sim/residents.gd")
const Nav = preload("res://scripts/sim/navigation.gd")
const Content = preload("res://scripts/data/content.gd")
const Society = preload("res://scripts/sim/society.gd")
const Projects = preload("res://scripts/sim/projects.gd")
const Neighbors = preload("res://scripts/sim/neighbors.gd")
const Progress = preload("res://scripts/sim/progress.gd")
const Feasts = preload("res://scripts/sim/feasts.gd")
const Weather = preload("res://scripts/sim/weather.gd")
const Stories = preload("res://scripts/sim/stories.gd")
const Walkers = preload("res://scripts/sim/walkers.gd")
const Visits = preload("res://scripts/sim/visits.gd")
const Families = preload("res://scripts/sim/families.gd")
const Favors = preload("res://scripts/sim/favors.gd")

const NAMES := Content.NAMES
const Storyline = preload("res://scripts/data/storyline.gd")
const SIZE := Vector2i(52, 40)
## Land areas bought one after another: first clearing, east, south, hills, moor.
const AREAS := Content.AREAS
const CENTRE_RADIUS := 7.0
const DIRS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const INITIAL := Content.INITIAL
const SCHEMA := 11
const KEEP_TIME := 600.0  # shortest time something ripe keeps its full harvest
const CROPS := Content.CROPS
const FIELD_TYPES := ["Feld", "Beeren"]
const PRICES := Content.PRICES
const BASE_STORAGE := 120
const TOOL_BONUS := 1.2
## Goods without a storage limit.
const UNCAPPED := ["muenzen", "wissen"]
const SEASONS := Content.SEASONS
const SEASON_LENGTH := 720.0
const RESOURCE_GROUPS := Content.RESOURCE_GROUPS
const WINDOW_LIGHTS := Content.WINDOW_LIGHTS
const SPECIAL_HOUSES := Content.SPECIAL_HOUSES
const DECORATIONS := Content.DECORATIONS
const DEFS := Content.DEFS
const SPECIALISTS := Content.SPECIALISTS
const TREE_REGROW := 110.0
const ROCK_REGEN := 50.0
const CONTRACTS := Content.CONTRACTS
const QUESTS := Content.QUESTS
const WILD_TREES := Content.WILD_TREES
const WILD_ROCKS := Content.WILD_ROCKS

var guest := ""  # key of the neighbour village this model shows; "" = the own village
var lake := 0    # 0 the lake in the north, -1 no water
var orders: Array = []           # big orders of the neighbours, sim/neighbors.gd
var mushrooms: Array = []        # [x, y, until], sim/weather.gd
var mushroom_day := 0
var feast: Dictionary = {}        # feast of this season, sim/feasts.gd
var feast_count: Dictionary = {}
var feast_gifts: Dictionary = {}
var feast_cells: Dictionary = {}
var stories: Dictionary = {}      # chapters of the elders, sim/stories.gd
var met: Dictionary = {}          # what the neighbours remember
var walkers: Array = []           # visitors and children, sim/walkers.gd
var visit_day := 0
var family: Dictionary = Families.fresh()  # sim/families.gd
var games: Array = []             # children playing tag or ball, not saved
var passed: Array = []            # who is remembered in the grove
var bought: Dictionary = {}      # neighbour -> [day, pieces bought there]
var rank := 0                    # Content.RANKS
var resources: Dictionary = INITIAL.duplicate(true)
var buildings: Dictionary = {}
var occupied: Dictionary = {}
var road_masks: Dictionary = {}
var produced: Dictionary = {}
var id_index: Dictionary = {}
var next_id := 1
var revision := 0
var residents: Array = []
var next_rid := 1
var residents_rev := -1
var reserved: Dictionary = {}
var events: Array = []
var hungry := false
var nav_revision := -1
var nav_regions: Dictionary = {}
var nav_cache: Dictionary = {}
var nav_searches := 0
var expansion := 0
var contract_index := 0
var contract_time := 0.0
var workers: Dictionary = {}
var meals := 0
var xp := 0
var quest := 0
var story := 0        # steps of the storyline after the introduction, see sim/guide.gd
var story_seen := -1  # last part of the story the player was told
var tutorial := 0     # first steps shown; 3 = done
var late: Array = []  # quests put off; they still pay as soon as they are fulfilled
var wish: Dictionary = {}
var wishes_done := 0
var wish_skip_time := 0.0
var spoil_later := false  # loaded from a version without spoiling: the time limit starts now
var elapsed := 0.0
var gather_time := 0.0
var market_time := 0.0
var autosave_time := 0.0
var speed := 1.0
var moving := Vector2i(-1,-1)
# Society state (research, treasury, trade, events, chronicle): sim/society.gd.
var research: Dictionary = {}
var loans: Array = []
var bonitaet := 60
var arrears := false
var ledger: Dictionary = {}
var last_day := 0
var caravans: Array = []
var relations: Dictionary = {}
var saturation: Dictionary = {}
var routes: Array = []
var route_next := 0
var trade_runs := 0
var event: Dictionary = {}
var achievements: Dictionary = {}
var society_time := 0.0
# Mini-games and the trip counter for rare finds: sim/progress.gd.
var minigames := 0
var fish_book: Dictionary = {}  # species -> [caught, longest in cm]
var mini_best: Dictionary = {}  # game -> best score, "rezepte" -> recipes learned
var mini_boost: Dictionary = {}  # building -> seconds of faster work left
var mini_stars: Dictionary = {}  # game -> most stars of a round (collection book)
var treasures: Array = []        # kinds of treasure ever found in the mine
var daily_done := ""             # date of the last daily task fulfilled
var round_pay: Dictionary = {}   # goods of the running mini-game round (not saved)
var mini_time: Dictionary = {}
var trips: Dictionary = {}
# Requests and friendship, see sim/favors.gd
var favors: Array = []
var hearts: Dictionary = {}    # woodling -> 1..5
var gifts := 0                 # presents not yet placed
var favor_count := 0
var favor_wait := Favors.PAUSE
var favor_last := -1
var notice := "Willkommen in Mooswinkel. Dein Dorf beginnt mit einem kleinen Weg."

## Endless levels: total experience needed to reach `l`. Fast at first,
## steadily slower later, never ending.
static func xp_for_level(l: int) -> int:
	var total := 0.0
	for k in range(1, l): total += 100.0 * pow(k, 1.45)
	return int(total)

func level() -> int:
	var l := 1
	while xp >= xp_for_level(l + 1): l += 1
	return l

func level_progress() -> float:
	var l := level()
	var a := xp_for_level(l)
	return float(xp - a) / maxf(1.0, float(xp_for_level(l + 1) - a))

## Season index 0..3 and how far the switch to the next season has gone
## (last tenth of a season blends smoothly).
func season() -> int:
	return int(elapsed / SEASON_LENGTH) % 4

func season_day() -> int:
	return int(fmod(elapsed, SEASON_LENGTH) / 240.0) + 1

func season_weights() -> Array:
	var w := [0.0, 0.0, 0.0, 0.0]
	var t := fmod(elapsed, SEASON_LENGTH) / SEASON_LENGTH
	var now := season()
	var blend := clampf((t - 0.9) / 0.1, 0.0, 1.0)
	w[now] = 1.0 - blend
	w[(now + 1) % 4] += blend
	return w

func season_factor(key: String) -> float:
	var w := season_weights()
	var f := 0.0
	for i in range(4): f += w[i] * float(SEASONS[i][key])
	return f

func inside(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < SIZE.x and c.y < SIZE.y

func unlocked(c: Vector2i) -> bool:
	return inside(c) and (c.x < 30 or expansion >= 1) and (c.y < 24 or expansion >= 2) and (c.x < 40 or expansion >= 3) and (c.y < 30 or expansion >= 4)

func expansion_cost() -> Dictionary:
	return AREAS[mini(expansion, AREAS.size() - 1)].cost

func expand() -> bool:
	if expansion >= AREAS.size(): notice = "Alle Gebiete sind erschlossen."; return false
	var required: int = AREAS[expansion].level
	if level() < required: notice = "Neue Lichtung ab Stufe %d." % required; return false
	if not afford(expansion_cost()): notice = "Für die Lichtung fehlen Vorräte."; return false
	exchange(expansion_cost(),-1)
	expansion += 1
	xp += 50
	revision += 1
	notice = "%s gehört jetzt zu Mooswinkel!" % AREAS[expansion - 1].name
	if expansion >= 3: add_area_nature(expansion)
	check_quests()
	return true

## Storage: every good except coins has a capacity. Vorratsscheunen add
## room per upgrade level. Stock above the limit (old saves) is kept, it
## just cannot grow further.
func capacity(k: String) -> int:
	if k in UNCAPPED: return 1 << 30
	_refresh_cache()
	return _cache_storage + (60 if Society.researched(self, "regale") else 0) + (80 if Society.researched(self, "markthalle") else 0) + 20 * int(research.get("meister_lager", 0)) + 20 * rank

## Storage room and specialists are asked many times per simulation step;
## they only change when the world changes (revision).
var _cache_rev := -1
var _cache_storage := BASE_STORAGE
var _cache_special: Dictionary = {}
var shelters: Array = []         # anchors of houses and workshops, for a thunderstorm
var _cache_centre := Vector2i(-1, -1)
func _refresh_cache() -> void:
	if _cache_rev == revision: return
	_cache_rev = revision
	_cache_storage = BASE_STORAGE
	_cache_special = {}
	_cache_centre = Vector2i(-1, -1)
	shelters = []
	for c in buildings:
		var b: Dictionary = buildings[c]
		var d: Dictionary = DEFS[b.type]
		if d.size == Vector2i(2, 2) and not b.has("site"): shelters.append(c)
		if d.has("centre"): _cache_centre = c
		if d.has("storage"): _cache_storage += int(d.storage) * int(b.tier)
		if d.has("special"): _cache_special[d.special] = true

## Where the village meets (the linden, or the landmark of a neighbour); (-1,-1) without one.
func centre() -> Vector2i:
	_refresh_cache()
	return _cache_centre

func near_centre(c: Vector2i) -> bool:
	return centre().x >= 0 and Vector2(c).distance_to(Vector2(centre())) <= CENTRE_RADIUS

func has_space(k: String, amount := 1) -> bool:
	return int(resources.get(k, 0)) + amount <= capacity(k) or k in UNCAPPED

func _add(k: String, amount: int) -> int:
	var before: int = resources.get(k, 0)
	var after := before + amount
	if not k in UNCAPPED: after = mini(after, maxi(before, capacity(k)))
	resources[k] = after
	return after - before

## What is missing for a cost, e.g. {"muenzen": 18}.
func missing(cost: Dictionary) -> Dictionary:
	var m := {}
	for k in cost:
		var gap: int = int(cost[k]) - int(resources.get(k, 0))
		if gap > 0: m[k] = gap
	return m

func missing_text(cost: Dictionary) -> String:
	var parts: Array[String] = []
	var m := missing(cost)
	for k in m: parts.append("%d %s" % [m[k], NAMES.get(k, k)])
	return "Es fehlen " + ", ".join(parts) + "." if not parts.is_empty() else ""

## Why a building cannot go on this cell ("" = possible). Same checks as
## place(), used for the live hint at the mouse cursor.
func placement_issue(c: Vector2i, kind: String) -> String:
	if not DEFS.has(kind): return "Unbekannt."
	if level() < DEFS[kind].level: return "Ab Dorfstufe %d." % DEFS[kind].level
	if (DEFS[kind].has("special") or DEFS[kind].get("unique", false)) and count(kind) > 0: return "Gibt es nur einmal im Dorf."
	if DEFS[kind].category == "Nachbarn": return "Steht nur bei den Nachbarn."
	if DEFS[kind].has("feast") and int(feast_gifts.get(kind, 0)) <= 0: return "Geschenk eines großen Festes: %s." % Content.FEASTS[DEFS[kind].feast].short
	if DEFS[kind].has("story") and not Stories.over(self, DEFS[kind].story): return "Andenken an die Geschichte von %s in %s." % [Content.NEIGHBOR_VILLAGES[DEFS[kind].story].elder_name, Neighbors.data(DEFS[kind].story).name]
	if DEFS[kind].has("gift") and gifts <= 0: return "Ein Geschenk von Waldlingen mit fünf Herzen."
	if DEFS[kind].has("book") and not Progress.page_done(self, DEFS[kind].book): return "Geschenk des Sammelbuchs: Seite „%s“ vollständig machen." % Content.BOOK_PAGES[DEFS[kind].book].label
	if DEFS[kind].has("project") and Projects.issue(self, DEFS[kind].project) != "": return Projects.issue(self, DEFS[kind].project)
	if not can_place(c, kind): return "Kein freier Bauplatz."
	if DEFS[kind].get("near_water", false) and not near_water(c, DEFS[kind].size): return "Braucht Wasser in der Nähe."
	if not afford(DEFS[kind].cost): return missing_text(DEFS[kind].cost)
	return ""

## Petting or watching an animal: a small, rate limited bonus.
var animal_time := 0.0
func animal_bonus(label: String) -> bool:
	if animal_time > 0.001: return false
	xp += 3
	resources.muenzen += 1
	animal_time = 8.0
	notice = "%s freut sich über deinen Besuch. +3 Erfahrung, +1 Münze." % label
	return true

## Selling a chosen good directly from the store (no waiting time).
func sell_good(k: String, amount: int) -> int:
	if not PRICES.has(k): return 0
	amount = mini(amount, int(resources.get(k, 0)))
	if amount <= 0:
		notice = "Kein %s im Lager." % NAMES[k]
		return 0
	var price: int = amount * int(PRICES[k])
	if has_special("handel"): price = int(price * 1.3)
	price = int(price * sale_factor())
	resources[k] -= amount
	resources.muenzen += price
	notice = "%d %s für %d Münzen verkauft." % [amount, NAMES[k], price]
	return price

## The market day raises every sale.
func sale_factor() -> float:
	return 1.2 if Society.event_active(self, "markttag") else 1.0

func near_water(c: Vector2i, size: Vector2i, radius := 4) -> bool:
	for y in range(c.y - radius, c.y + size.y + radius):
		for x in range(c.x - radius, c.x + size.x + radius):
			if water(Vector2i(x, y)): return true
	return false

## What lies around a building, so the view can dress it up: reeds and a
## jetty at the water, ferns at the forest, stepping stones to a road,
## flower tubs between neighbours, boulders in rocky land.
func surroundings(a: Vector2i) -> Dictionary:
	var s := {"water": false, "forest": false, "road": false, "neighbour": false, "rock": false}
	if not buildings.has(a): return s
	var size: Vector2i = DEFS[buildings[a].type].size
	var trees := 0
	for y in range(a.y - 2, a.y + size.y + 2):
		for x in range(a.x - 2, a.x + size.x + 2):
			var c := Vector2i(x, y)
			if x >= a.x and x < a.x + size.x and y >= a.y and y < a.y + size.y: continue
			if inside(c) and water(c): s.water = true
			if not occupied.has(c): continue
			var other: Vector2i = occupied[c]
			var kind: String = buildings[other].type
			var touching: bool = x >= a.x - 1 and x <= a.x + size.x and y >= a.y - 1 and y <= a.y + size.y
			if kind in ["Wildbaum", "Baum"] or DEFS[kind].has("tree"): trees += 1
			elif kind == "Felsen": s.rock = true
			elif kind == "Weg": s.road = s.road or touching
			elif touching and DEFS[kind].size.x > 1: s.neighbour = true
	s.forest = trees >= 2
	return s

## What one cycle of a workshop needs. Some take any of several goods: then
## the one the village has most of.
func input_of(kind: String) -> Dictionary:
	var d: Dictionary = DEFS[kind]
	if not d.has("any"): return d.get("input", {})
	var best: String = d.any[0]
	for k in d.any:
		if resources[k] > resources[best]: best = k
	return {best: d.input.values()[0]}

func crop_of(b: Dictionary) -> Dictionary:
	return CROPS.get(b.get("crop", "korn"), CROPS.korn)

func grow_time(b: Dictionary) -> float:
	return float(crop_of(b).duration) if b.type == "Feld" else float(DEFS[b.type].duration)

## Which sort of tree grows wild on a cell: mostly the old oaks, in small groups others.
static func tree_sort(c: Vector2i) -> int:
	if posmod(c.x * 5 + c.y * 3, 7) < 2: return 0
	return posmod(floori(c.x / 3.0) * 7 + floori(c.y / 3.0) * 11 + posmod(c.x * 3 + c.y, 5) / 3, Content.TREE_SORTS.size())

func year() -> int:
	return int(elapsed / (SEASON_LENGTH * 4)) + 1

## A grown wild apple tree that still carries this year's apples.
func wild_apples(c: Vector2i) -> bool:
	var b: Dictionary = buildings.get(c, {})
	if not b.get("type", "") in ["Wildbaum", "Baum"] or not season() in [1, 2]: return false
	return Content.TREE_SORTS[tree_sort(c)] == "apfel" and int(b.get("stock", 1)) > 0 and int(b.get("picked", 0)) != year()

## Seconds something ripe keeps its full harvest: its own growing time, at
## least ten minutes. As long again it gives half, then it is lost.
func ripe_window(b: Dictionary) -> float:
	return maxf(KEEP_TIME, grow_time(b)) * (3.0 if Society.researched(self, "haltbarkeit") else 1.0)

func overripe(b: Dictionary) -> bool:
	return b.progress >= 1.0 and float(b.get("ripe_time", 0.0)) > ripe_window(b) and not withered(b)

## A bed nobody harvested in time: it gives nothing and wants to be sown anew.
func withered(b: Dictionary) -> bool:
	return b.type == "Feld" and b.progress >= 1.0 and float(b.get("ripe_time", 0.0)) >= ripe_window(b) * 2.0

## Seconds until something ripe becomes overripe, then until it is lost.
func fresh_left(b: Dictionary) -> float:
	var w := ripe_window(b)
	var t := float(b.get("ripe_time", 0.0))
	return w - t if t <= w else maxf(0.0, w * 2.0 - t)

## Nobody picked the berries or fruit: they fall and the plant starts again.
func _drop_fruit(b: Dictionary) -> void:
	b.progress = 0.0
	b.ripe_time = 0.0

## Fruit trees rest in winter: nothing grows, hangs or can be picked. What
## was growing in autumn goes on in spring, so no harvest is lost.
func resting(b: Dictionary) -> bool:
	return season() == 3 and DEFS[b.type].has("tree")

func is_ripe(b: Dictionary) -> bool:
	return b.progress >= 1.0 and not resting(b) and not withered(b)

func time_to_spring() -> float:
	return SEASON_LENGTH * 4 - fmod(elapsed, SEASON_LENGTH * 4)

func growth_rate(b: Dictionary) -> float:
	if resting(b): return 0.0
	var rate: float = (1 + 0.15*(b.tier-1)) * (1.2 if has_special("garten") else 1.0) * season_factor("growth") * Society.growth(self)
	return rate * 1.35 if b.get("tended", false) else rate

## Seconds at normal speed until a bed, berry garden or fruit tree is ripe.
func time_left(b: Dictionary) -> float:
	if resting(b): return INF
	var left := (1.0 - float(b.progress)) * grow_time(b) / growth_rate(b)
	# The winter in between does not count for trees.
	return left + SEASON_LENGTH if DEFS[b.type].has("tree") and left > time_to_spring() - SEASON_LENGTH else left

func has_special(key: String) -> bool:
	_refresh_cache()
	return _cache_special.has(key)

func is_house(kind: String) -> bool:
	return kind == "Haus" or DEFS[kind].has("special")

func is_workplace(kind: String) -> bool:
	return DEFS[kind].has("output") or DEFS[kind].has("gather")

func anchor_of(id: int) -> Vector2i:
	return id_index.get(id, Vector2i(-1,-1))

func building_by_id(id: int) -> Dictionary:
	var a: Vector2i = id_index.get(id, Vector2i(-1,-1))
	return buildings.get(a, {})

## Village level each upgrade needs, by the current level of the building.
## The last two are master upgrades: they cost coins and processed goods per
## cell, so that the wealth of a large village has a use.
const UPGRADE_LEVEL := {1: 3, 2: 4, 3: 14, 4: 20}
const MASTER_COST := {3: {"muenzen": 150, "ziegel": 3, "glas": 1}, 4: {"muenzen": 450, "ziegel": 6, "glas": 2, "werkzeug": 1}}
const MAX_TIER := 5

func upgrade_cost(c: Vector2i) -> Dictionary:
	var a := anchor(c)
	if not buildings.has(a): return {}
	var b: Dictionary = buildings[a]
	var cost := {}
	for k in DEFS[b.type].cost: cost[k] = maxi(1,int(DEFS[b.type].cost[k]*(b.tier+1)*0.6))
	cost.bretter = cost.get("bretter",0)+b.tier*4
	var master: Dictionary = MASTER_COST.get(int(b.tier), {})
	for k in master: cost[k] = cost.get(k,0)+int(master[k])*DEFS[b.type].size.x*DEFS[b.type].size.y
	if has_special("bau"):
		for k in cost: cost[k] = maxi(1,int(cost[k]*0.8))
	return cost

func upgrade(c: Vector2i) -> bool:
	var a := anchor(c)
	if not buildings.has(a): return false
	var b: Dictionary = buildings[a]
	if b.type in DECORATIONS: notice = "Diese Dekoration braucht keinen Ausbau."; return false
	if DEFS[b.type].has("special"): notice = "Besondere Häuser haben genau einen Bewohner und keinen Ausbau."; return false
	if b.tier >= MAX_TIER: notice = "Die höchste Ausbaustufe ist erreicht."; return false
	if level() < UPGRADE_LEVEL[int(b.tier)]: notice = "Nächster Ausbau ab Dorfstufe %d." % UPGRADE_LEVEL[int(b.tier)]; return false
	var cost := upgrade_cost(a)
	if not afford(cost): notice = "Ausbau nicht möglich: %s Tipp: Im Reiter Lager Waren verkaufen." % missing_text(cost); return false
	exchange(cost,-1)
	b.tier += 1
	xp += 25
	revision += 1
	if b.type == "Haus": notice = "%s ist jetzt auf Ausbaustufe %d: Platz für %d Waldlinge." % [DEFS[b.type].label,b.tier,b.tier*2]
	elif is_workplace(b.type): notice = "%s ist jetzt auf Ausbaustufe %d: %d Arbeitsplätze." % [DEFS[b.type].label,b.tier,b.tier]
	else: notice = "%s ist jetzt auf Ausbaustufe %d." % [DEFS[b.type].label,b.tier]
	return true

func toggle_production(c: Vector2i) -> void:
	var a := anchor(c)
	if buildings.has(a) and is_workplace(buildings[a].type):
		buildings[a].paused = not buildings[a].paused
		revision += 1
		notice = "Betrieb pausiert. Die Arbeitsplätze sind frei." if buildings[a].paused else "Betrieb fortgesetzt."

func contract() -> Dictionary:
	return CONTRACTS[contract_index % CONTRACTS.size()]

func deliver() -> bool:
	if contract_time > 0.001: notice = "Nächster Handelsauftrag in %d Sekunden." % ceili(contract_time); return false
	var q := contract()
	if not afford({q.kind:q.amount}): notice = "Für die Lieferung fehlen %d %s." % [q.amount,NAMES[q.kind]]; return false
	resources[q.kind] -= q.amount
	var coins: int = int(q.coins * (1.2 if has_special("handel") else 1.0))
	resources.muenzen += coins
	xp += q.xp
	_next_contract()
	# Later contracts take longer to come back: no endless coin tap in a big village.
	contract_time = 30.0 + 6.0 * maxi(0, level() - 8)
	notice = "Lieferung abgeschlossen: +%d Münzen, +%d Erfahrung." % [coins,q.xp]
	return true

func _next_contract() -> void:
	contract_index += 1
	if CONTRACTS[contract_index % CONTRACTS.size()].level > level(): contract_index = 0

## Another delivery instead of this one. The wait is the same as after a
## delivery in a small village, so nobody leafs through to the best one.
func skip_contract() -> bool:
	if contract_time > 0.001: notice = "Nächster Handelsauftrag in %d Sekunden." % ceili(contract_time); return false
	var before := contract()
	_next_contract()
	if contract() == before: notice = "Weitere Lieferungen kommen mit einer höheren Dorfstufe."; return false
	contract_time = 30.0
	notice = "Andere Lieferung: %d %s." % [contract().amount, NAMES[contract().kind]]
	return true

func entrances(c: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if not buildings.has(c): return result
	for tile in footprint(c,buildings[c].type):
		for direction in DIRS:
			var next: Vector2i = tile+direction
			if walkable(next) and not result.has(next): result.append(next)
	return result

## Beds, berry gardens and fruit trees keep growing while the game is closed
## and spoil in real time. Returns what stands there now: ripe, overripe
## ("old"), withered beds ("gone") and plants that dropped their fruit ("fallen").
func grow_offline(seconds: float) -> Dictionary:
	var found := {"ripe": 0, "old": 0, "gone": 0, "fallen": 0}
	for b in buildings.values():
		if not DEFS[b.type].has("harvest") or b.paused or not b.get("sown", true) or resting(b): continue
		var left := maxf(0.0, seconds)
		var keep := ripe_window(b) * 2.0
		var growing := grow_time(b) / growth_rate(b)
		var fell := false
		while left > 0.0:
			if b.progress < 1.0:
				var need := (1.0 - float(b.progress)) * growing
				if need > left + 0.000001:
					b.progress += left / growing
					break
				b.progress = 1.0
				b.ripe_time = 0.0
				left -= need
			# The first time a village of an older version is opened nothing spoils.
			if spoil_later: break
			var rest := maxf(0.0, keep - float(b.get("ripe_time", 0.0)))
			if left < rest or b.type == "Feld":
				b.ripe_time = float(b.get("ripe_time", 0.0)) + minf(left, rest)
				break
			_drop_fruit(b)
			fell = true
			left = fmod(left - rest, growing + keep)
		if withered(b): found.gone += 1
		elif overripe(b): found.old += 1
		elif b.progress >= 1.0: found.ripe += 1
		elif fell: found.fallen += 1
	spoil_later = false
	return found

## Cells from which a building is worked on. Beds and berry gardens inside a
## larger field have no free neighbour: they are reached from the field's edge.
func work_cells(c: Vector2i) -> Array[Vector2i]:
	var result := entrances(c)
	if not result.is_empty() or not buildings.has(c) or not DEFS[buildings[c].type].has("harvest"): return result
	var field: Array[Vector2i] = [c]
	var head := 0
	while head < field.size():
		for direction in DIRS:
			var next: Vector2i = field[head] + direction
			if buildings.has(next) and buildings[next].type in FIELD_TYPES and not field.has(next):
				field.append(next)
				for cell in entrances(next):
					if not result.has(cell): result.append(cell)
		head += 1
	return result

func water(c: Vector2i) -> bool:
	return lake == 0 and c.x >= 24 and c.y < 11 and c.x + c.y > 28

func anchor(c: Vector2i) -> Vector2i:
	return occupied.get(c, Vector2i(-1,-1))

func footprint(c: Vector2i, kind: String) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in range(DEFS[kind].size.y):
		for x in range(DEFS[kind].size.x):
			cells.append(c + Vector2i(x,y))
	return cells

func can_place(c: Vector2i, kind: String, ignore := Vector2i(-1,-1)) -> bool:
	if not DEFS.has(kind): return false
	for p in footprint(c,kind):
		if not unlocked(p) or water(p): return false
		if occupied.has(p) and occupied[p] != ignore: return false
	return true

func afford(cost: Dictionary) -> bool:
	for k in cost:
		if resources.get(k,0) < cost[k]: return false
	return true

func exchange(items: Dictionary, sign_value: int) -> void:
	for k in items: resources[k] += items[k] * sign_value

func insert(c: Vector2i, kind: String, progress := 0.0, working := false, id := -1) -> void:
	if id < 0:
		id = next_id
	next_id = maxi(next_id, id + 1)
	var b := {"type":kind,"progress":progress,"working":working,"tier":1,"paused":false,"id":id,"supply":0,"crew":0}
	if kind == "Feld": b.sown = true; b.tended = false; b.crop = "korn"; b.next_crop = "korn"; b.ripe_time = 0.0
	if kind == "Wildbaum": b.stock = Residents.TREE_LOADS
	if kind == "Felsen": b.stock = Residents.ROCK_LOADS
	buildings[c] = b
	id_index[id] = c
	for p in footprint(c,kind): occupied[p] = c
	refresh_roads(c)
	revision += 1

func place(c: Vector2i, kind: String) -> bool:
	if not DEFS.has(kind): return false
	if level() < DEFS[kind].level:
		notice = "Dieses Gebäude wird auf Stufe %d frei." % DEFS[kind].level
		return false
	if DEFS[kind].get("near_water", false) and not near_water(c, DEFS[kind].size):
		notice = "%s braucht Wasser in der Nähe (höchstens 4 Felder entfernt)." % DEFS[kind].label
		return false
	if (DEFS[kind].has("special") or DEFS[kind].get("unique", false)) and count(kind) > 0:
		notice = "%s gibt es nur einmal im Dorf." % DEFS[kind].label
		return false
	if DEFS[kind].has("book") and not Progress.page_done(self, DEFS[kind].book):
		notice = "%s gibt es nicht zu kaufen: Mache im Sammelbuch die Seite „%s“ vollständig." % [DEFS[kind].label, Content.BOOK_PAGES[DEFS[kind].book].label]
		return false
	if DEFS[kind].category == "Nachbarn" or DEFS[kind].has("story") and not Stories.over(self, DEFS[kind].story) or DEFS[kind].has("feast") and int(feast_gifts.get(kind, 0)) <= 0:
		notice = "%s: %s" % [DEFS[kind].label, placement_issue(c, kind)]
		return false
	if DEFS[kind].has("gift") and gifts <= 0:
		notice = "%s gibt es nicht zu kaufen: Waldlinge mit fünf Herzen verschenken ihn." % DEFS[kind].label
		return false
	if DEFS[kind].has("project") and Projects.issue(self, DEFS[kind].project) != "":
		notice = "%s: %s" % [DEFS[kind].label, Projects.issue(self, DEFS[kind].project)]
		return false
	if not can_place(c,kind):
		notice = "Hier ist kein freier Bauplatz: Ufer, Gebäude und Kartengrenze beachten."
		return false
	if not afford(DEFS[kind].cost):
		notice = "%s: %s Tipp: Im Reiter Lager Waren verkaufen." % [DEFS[kind].label, missing_text(DEFS[kind].cost)]
		return false
	exchange(DEFS[kind].cost,-1)
	if DEFS[kind].has("gift"): gifts -= 1
	if DEFS[kind].has("feast"): feast_gifts[kind] -= 1
	insert(c,kind)
	var b: Dictionary = buildings[c]
	if kind == "Feld": b.sown = false
	if kind == "Wildbaum": b.stock = 0; b.progress = 0.1
	xp += 3 if kind == "Weg" else 12
	if DEFS[kind].has("special"):
		var sp: Dictionary = SPECIALISTS[DEFS[kind].special]
		notice = "%s, %s, zieht nach Mooswinkel! %s" % [sp.name,sp.role,sp.effect]
	elif DEFS[kind].has("project"): Projects.begin(self, b)
	elif kind == "Feld": notice = "Kornbeet angelegt. Ein freier Waldling sät es ein."
	elif kind == "Wildbaum": notice = "Jungbaum gepflanzt. In der Nähe einer Forsthütte wird er später geerntet."
	elif DEFS[kind].has("book"): notice = "%s aufgestellt. Ein Lohn für ein volles Sammelbuch." % DEFS[kind].label
	elif DEFS[kind].has("gift"): notice = "%s gepflanzt. Ein Zeichen echter Freundschaft." % DEFS[kind].label
	elif DEFS[kind].has("tree"): notice = "%s gepflanzt. Trägt immer wieder, ganz ohne Aussaat." % DEFS[kind].label
	elif is_workplace(kind): notice = "%s gebaut. Ein freier Waldling übernimmt die Arbeit." % DEFS[kind].label
	else: notice = "%s gebaut." % DEFS[kind].label
	check_quests()
	return true

func remove(c: Vector2i, refund := true) -> bool:
	var a := anchor(c)
	if not buildings.has(a): return false
	var kind: String = buildings[a].type
	var id: int = buildings[a].id
	var gone: Dictionary = buildings[a]
	for p in footprint(a,kind): occupied.erase(p)
	buildings.erase(a)
	id_index.erase(id)
	road_masks.erase(a)
	refresh_roads(a)
	revision += 1
	if refund:
		for k in DEFS[kind].cost: resources[k] += int(DEFS[kind].cost[k] / 2)
		if DEFS[kind].has("gift"): gifts += 1
		if DEFS[kind].has("feast"): feast_gifts[kind] = int(feast_gifts.get(kind, 0)) + 1
		Projects.refund(self, gone)
	if kind == "Wildbaum" and refund:
		resources.holz += 2
		notice = "Baum entfernt: +2 Holz."
	elif kind == "Felsen":
		notice = "Findling beiseitegeräumt."
	elif gone.has("site"):
		notice = "Baustelle aufgegeben. Münzen und Waren sind zurück."
	elif DEFS[kind].has("project"):
		notice = "%s abgebaut. Die Wirkung bleibt, und du kannst ihn kostenlos woanders aufstellen." % DEFS[kind].label
	elif DEFS[kind].has("gift"):
		notice = "%s ausgegraben. Du kannst ihn woanders pflanzen." % DEFS[kind].label
	else:
		notice = "Abgerissen. Die Hälfte der Baukosten wurde erstattet."
	return true

func move_building(from: Vector2i, to: Vector2i) -> bool:
	if not buildings.has(from): return false
	var b: Dictionary = buildings[from].duplicate(true)
	if not can_place(to,b.type,from):
		notice = "Hier ist zu wenig Platz zum Verschieben."
		return false
	remove(from,false)
	insert(to,b.type,b.progress,b.working,b.id)
	for k in b:
		if not k in ["crew"]: buildings[to][k] = b[k]
	notice = "Gebäude kostenlos versetzt."
	return true

func has_road(c: Vector2i) -> bool:
	return buildings.has(c) and buildings[c].type == "Weg"

func mask(c: Vector2i) -> int:
	var bits := 0
	for i in range(4):
		if has_road(c + DIRS[i]): bits |= 1 << i
	return bits

func refresh_roads(c: Vector2i) -> void:
	for p in [c,c+DIRS[0],c+DIRS[1],c+DIRS[2],c+DIRS[3]]:
		if has_road(p): road_masks[p] = mask(p)

func count(kind: String) -> int:
	var n := 0
	for b in buildings.values():
		if b.type == kind: n += 1
	return n

func population() -> int:
	var total := 0
	for b in buildings.values():
		if b.type == "Haus": total += 2*b.tier
		elif DEFS[b.type].has("special"): total += 1
	return total

func check_quests() -> void:
	if guest != "": return
	_check_wish()
	for i in late.duplicate():
		if _pay_quest(QUESTS[i]): late.erase(i)
	while quest < QUESTS.size() and _pay_quest(QUESTS[quest]): quest += 1
	while quest >= QUESTS.size() and story < Storyline.STEPS.size() and _pay_quest(Storyline.STEPS[story]): story += 1

func _pay_quest(q: Dictionary) -> bool:
	if quest_progress(q) < q.goal or (q.has("extra") and count(q.extra) == 0): return false
	resources.muenzen += q.coins
	xp += q.xp
	notice = "Auftrag erfüllt: %s! +%d Münzen, +%d XP" % [q.title,q.coins,q.xp]
	return true

## Puts the current quest off: the next one starts, this one stays open.
func postpone_quest() -> bool:
	if quest >= QUESTS.size(): return false
	late.append(quest)
	quest += 1
	notice = "„%s“ ist zurückgestellt. Der Lohn kommt trotzdem, sobald es geschafft ist." % QUESTS[late[-1]].title
	check_quests()
	return true

## After the introduction there is always one village wish. It is made
## from goods the village has already produced and buildings it can build,
## and grows with the village level. Endless by design.
func make_wish() -> void:
	var l := level()
	var options: Array = []
	for k in Content.WISH_TEXTS:
		if int(produced.get(k, 0)) > 0: options.append(k)
	var seed_value := wishes_done * 7919 + l * 104729
	if wishes_done % 3 == 2:
		var kinds: Array = []
		for k in Content.WISH_BUILD:
			if l >= DEFS[k].level: kinds.append(k)
		var kind: String = kinds[seed_value % kinds.size()]
		var amount := 1 + mini(6, l / 4)
		if kind in ["Haus"]: amount = 1
		wish = {"type": "build", "key": kind, "goal": count(kind) + amount, "title": "Neues für das Dorf: %d × %s" % [amount, DEFS[kind].label], "coins": 25 + l * 8, "xp": 40 + l * 12}
	else:
		if options.is_empty(): options = ["holz"]
		var key: String = options[seed_value % options.size()]
		var amount := int(ceil((10 + l * 3.5) / 5.0)) * 5
		if key in ["holz", "stein"]: amount *= 2
		# Never more than the store can hold: a full store must never block.
		amount = clampi(amount, 5, int(capacity(key) * 0.75) / 5 * 5)
		wish = {"type": "deliver", "key": key, "goal": amount, "title": "%s: %d %s liefern" % [Content.WISH_TEXTS[key], amount, NAMES[key]], "coins": 30 + l * 10, "xp": 50 + l * 15}

func wish_progress() -> Array:
	if wish.is_empty(): return [0, 0]
	if wish.type == "deliver": return [mini(int(resources.get(wish.key, 0)), int(wish.goal)), int(wish.goal)]
	var have := count(wish.key) if wish.type == "build" else int(produced.get(wish.key, 0))
	var need: int = wish.goal
	var start: int = int(wish.get("start", 0))
	return [mini(have, need) - start, need - start]

func skip_wish() -> bool:
	if wish_skip_time > 0.001: notice = "Ein neuer Wunsch ist in %d Sekunden möglich." % ceili(wish_skip_time); return false
	wishes_done += 1
	make_wish()
	_start_wish()
	wishes_done -= 1
	wish_skip_time = 120.0
	notice = "Neuer Dorfwunsch: %s" % wish.title
	return true

func _start_wish() -> void:
	if wish.type == "deliver":
		wish.start = 0
		return
	wish.start = count(wish.key) if wish.type == "build" else int(produced.get(wish.key, 0))

func _check_wish() -> void:
	if quest < QUESTS.size(): return
	if wish.is_empty():
		make_wish()
		_start_wish()
		return
	var p := wish_progress()
	if p[0] >= p[1]:
		# Delivery wishes take the goods from the store (frees room).
		if wish.type == "deliver": resources[wish.key] -= int(wish.goal)
		resources.muenzen += int(wish.coins)
		xp += int(wish.xp)
		notice = "Dorfwunsch erfüllt: %s! +%d Münzen, +%d Erfahrung" % [wish.title, wish.coins, wish.xp]
		wishes_done += 1
		make_wish()
		_start_wish()

func quest_progress(q: Dictionary) -> int:
	if q.has("expansion"): return expansion
	if q.has("product"): return int(produced.get(q.product,0))
	return count(q.kind)

## Harvest of a bed: crop table times upgrade level; overripe ones give
## half (rounded up).
func harvest_yield(b: Dictionary) -> Dictionary:
	var goods := {}
	var table: Dictionary = crop_of(b).harvest if b.type == "Feld" else DEFS[b.type].harvest
	for k in table:
		var amount: int = table[k] * b.tier
		if goods.is_empty() and b.type == "Feld" and Society.researched(self, "fruchtwechsel"): amount += int(b.tier)
		if overripe(b): amount = int(ceil(amount / 2.0))
		if Feasts.on(self, 2): amount = ceili(amount * 1.25)
		goods[k] = amount
	return goods

## Goods arriving in the village stock. `returning` marks goods that are
## only put back (cancelled transport): they do not count as production.
func receive(goods: Dictionary, returning := false) -> void:
	for k in goods:
		var added := _add(k, int(goods[k]))
		if not returning: produced[k] = produced.get(k,0) + added
	if not returning and not goods.is_empty():
		xp += 2
		check_quests()

## Pays the seed of the chosen crop and sows it; false without the coins.
func sow(b: Dictionary) -> bool:
	var crop: String = b.get("next_crop", "korn")
	var cost := {"muenzen": CROPS[crop].seed}
	if not afford(cost): return false
	exchange(cost, -1)
	b.crop = crop
	b.sown = true
	b.tended = false
	b.progress = 0.0
	b.ripe_time = 0.0
	return true

## Every ripe bed and berry garden at once. Those whose harvest does not fit
## into the store stay as they are, so nothing is lost.
func harvest_all() -> bool:
	var before := produced.duplicate()
	var done := 0
	var full: Array[String] = []
	for c in buildings.keys():
		var b: Dictionary = buildings[c]
		var wild := wild_apples(c)
		if not wild and (not DEFS[b.type].has("harvest") or not is_ripe(b) or not b.get("sown", true)): continue
		var goods: Dictionary = Content.WILD_APPLES if wild else harvest_yield(b)
		var main_good: String = goods.keys()[0]
		if not has_space(main_good, int(goods[main_good])):
			if not full.has(NAMES[main_good]): full.append(NAMES[main_good])
			continue
		if harvest(c): done += 1
	if done == 0 and full.is_empty():
		notice = "Gerade ist nichts reif: kein Beet, kein Beerengarten und kein Obstbaum."
		return false
	var summary: Array[String] = []
	for k in produced:
		var got: int = int(produced[k]) - int(before.get(k, 0))
		if got > 0: summary.append("%d %s" % [got, NAMES[k]])
	notice = "%d geerntet: %s." % [done, ", ".join(summary)] if done > 0 else "Nichts geerntet."
	if not full.is_empty(): notice += " Kein Platz im Lager für %s: Verkaufe Waren oder baue eine Vorratsscheune." % ", ".join(full)
	return done > 0

## Harvest by the player: woodlings sow and water, the harvest itself is
## done by hand. An unsown bed is sown by hand, a withered one cleared. A
## resident who had reserved the field gives the job up.
func harvest(c: Vector2i) -> bool:
	var a := anchor(c)
	if not buildings.has(a): return false
	var b: Dictionary = buildings[a]
	if wild_apples(a):
		b.picked = year()
		var before: int = resources.aepfel
		receive(Content.WILD_APPLES)
		notice = "Wilde Äpfel gepflückt: %d Äpfel. Nächstes Jahr trägt der Baum wieder." % (int(resources.aepfel) - before)
		Residents.send_picker(self, b)
		return true
	if not DEFS[b.type].has("harvest"): return false
	if b.type == "Feld" and not b.sown:
		if not sow(b):
			notice = "Für das Saatgut fehlen Münzen."
			return false
		_release_field(b.id)
		notice = "%s von Hand gesät." % crop_of(b).label
		return true
	if withered(b):
		_release_field(b.id)
		b.sown = false
		_drop_fruit(b)
		notice = "%s war verwelkt, das Beet ist abgeräumt. Ein Waldling sät neu, ein weiterer Klick sät sofort." % crop_of(b).label
		return true
	if resting(b):
		notice = "%s ruht im Winter und trägt erst im Frühling wieder." % DEFS[b.type].label
		return false
	if b.progress < 1.0:
		notice = "%s ist noch nicht reif (%d %%)." % [crop_of(b).label if b.type == "Feld" else DEFS[b.type].label, int(b.progress * 100)]
		return false
	_release_field(b.id)
	var label: String = crop_of(b).label if b.type == "Feld" else DEFS[b.type].label
	var yield_items := harvest_yield(b)
	b.progress = 0.0
	b.ripe_time = 0.0
	var lost: Array[String] = []
	for k in yield_items:
		var wanted: int = yield_items[k]
		yield_items[k] = _add(k, wanted)
		produced[k] = produced.get(k,0)+yield_items[k]
		if yield_items[k] < wanted: lost.append("%d %s" % [wanted - yield_items[k], NAMES[k]])
	xp += 3*b.tier
	var summary: Array[String] = []
	for k in yield_items: summary.append("%d %s" % [yield_items[k],NAMES[k]])
	notice = "%s geerntet: %s." % [label,", ".join(summary)]
	if b.type == "Feld":
		b.sown = false
		b.tended = false
	events.append({"type": "harvested", "bid": b.id, "goods": yield_items, "x": float(a.x), "y": float(a.y)})
	if events.size() > Residents.MAX_EVENTS: events.pop_front()
	if b.type == "Feld": Favors.note(self, "ernten", b.crop)
	Residents.send_picker(self, b)
	if not lost.is_empty(): notice += " Lager voll: %s gingen verloren. Baue eine Vorratsscheune oder verkaufe Waren." % ", ".join(lost)
	check_quests()
	return true

func _release_field(id: int) -> void:
	var key := "b%d" % id
	if not reserved.has(key): return
	var rid: int = reserved[key]
	for r in residents:
		if r.id == rid and r.carry.is_empty():
			Residents.abort_task(self, r, "")
	reserved.erase(key)

func gather() -> void:
	if gather_time > 0.001:
		notice = "Der Wald erholt sich noch: %d Sekunden." % ceili(gather_time)
		return
	var got := [_add("holz", 8), _add("stein", 3), _add("nahrung", 2), _add("muenzen", 4)]
	gather_time = 12.0
	notice = "Waldspaziergang: +%d Holz, +%d Stein, +%d Nahrung, +%d Münzen." % got
	if got != [8, 3, 2, 4]: notice += " Das Lager ist voll, der Rest blieb im Wald."

func sell() -> void:
	if market_time > 0.001:
		notice = "Der Händler kehrt in %d Sekunden zurück." % ceili(market_time)
		return
	# The merchant takes the good the stores are fullest of (up to 10).
	var best := ""
	var best_fill := -1.0
	for k in PRICES:
		if int(resources.get(k, 0)) < 3: continue
		var fill := float(resources[k]) / float(capacity(k)) + float(PRICES[k]) * 0.001
		if fill > best_fill:
			best_fill = fill
			best = k
	if best == "":
		notice = "Der Händler kauft Erzeugnisse, sobald mindestens 3 Stück im Lager sind."
		return
	var amount := mini(10, int(resources[best]))
	var price: int = amount * int(PRICES[best])
	if has_special("handel"): price = int(price * 1.3)
	price = int(price * sale_factor())
	resources[best] -= amount
	resources.muenzen += price
	market_time = 5.0
	notice = "%d %s für %d Münzen verkauft." % [amount, NAMES[best], price]

## Goods coming in and going out, per village day: good -> [in, out]. Read
## off the store before every step, so every source and use counts, also
## what the player sells or builds.
var flow := {}       # today so far
var flow_last := {}  # the whole day before
var flow_day := -1
var _flow_seen := {}

func _note_flow() -> void:
	var today := Society.day(self)
	if today != flow_day:
		flow_last = flow if today == flow_day + 1 else {}
		flow = {}
		flow_day = today
	for k in resources:
		var change: int = int(resources[k]) - int(_flow_seen.get(k, resources[k]))
		_flow_seen[k] = int(resources[k])
		if change == 0: continue
		if not flow.has(k): flow[k] = [0, 0]
		flow[k][0 if change > 0 else 1] += absi(change)

## Balance of goods for the village book: one row per good that moved or is
## in store; what runs short comes first. "short": more went out than came in
## and the store does not last another day like that.
func balance() -> Array:
	var rows: Array = []
	for group in Content.RESOURCE_GROUPS:
		for k in group[1]:
			var last: Array = flow_last.get(k, [0, 0])
			var now: Array = flow.get(k, [0, 0])
			var stock: int = int(resources.get(k, 0))
			if stock == 0 and last == [0, 0] and now == [0, 0]: continue
			var basis: Array = last if not flow_last.is_empty() else now
			var loss: int = int(basis[1]) - int(basis[0])
			rows.append({"good": k, "stock": stock, "room": -1 if k in UNCAPPED else capacity(k), "last": last, "today": now,
				"short": loss > 0 and stock < loss, "full": not k in UNCAPPED and stock >= capacity(k)})
	return rows.filter(func(r): return r.short) + rows.filter(func(r): return not r.short)

func tick(delta: float) -> void:
	_note_flow()
	if delta <= 0: return
	# Bounded simulation steps keep production and action events identical
	# for long and short frames (and therefore for 1x, 2x and 4x speed).
	var remaining := delta
	while remaining > 0.000001:
		var step := minf(0.1,remaining)
		_step(step)
		remaining -= step
	check_quests()

func _step(delta: float) -> void:
	var previous_minute := int(elapsed/60)
	elapsed += delta
	if guest != "":
		if int(elapsed / 10) > int((elapsed - delta) / 10): Neighbors.tend(self)
	elif int(elapsed/60) > previous_minute:
		var needed := ceili((population()/2.0 + walkers.size()/4.0) * (0.75 if has_special("kraeuter") else 1.0) * (0.9 if Society.researched(self, "feste") else 1.0) * (0.5 if Feasts.on(self, 3) else 1.0))
		hungry = resources.nahrung < needed and needed > 0
		resources.nahrung = maxi(0,resources.nahrung-needed)
		meals += needed
		# Tools wear out: one per twenty woodlings and minute, while there are any.
		resources.werkzeug = maxi(0, int(resources.werkzeug) - ceili(population() / 20.0))
	gather_time = maxf(0,gather_time-delta)
	market_time = maxf(0,market_time-delta)
	contract_time = maxf(0,contract_time-delta)
	wish_skip_time = maxf(0,wish_skip_time-delta)
	animal_time = maxf(0,animal_time-delta)
	for c in buildings:
		buildings[c].crew = 0
		buildings[c].friends = 0
	Weather.step(self, delta)
	Residents.step(self, delta)
	if guest == "":
		Society.step(self, delta)
		Progress.step(self, delta)
		Favors.step(self, delta)
		Visits.step(self, delta)
		Families.step(self, delta)
		Walkers.step(self, delta)
	for c in buildings:
		var b: Dictionary = buildings[c]
		var d: Dictionary = DEFS[b.type]
		if b.type == "Wildbaum":
			if b.stock <= 0:
				b.progress = minf(1.0, b.progress + delta / TREE_REGROW * season_factor("trees"))
				if b.progress >= 1.0: b.stock = Residents.TREE_LOADS
			continue
		if b.type == "Felsen":
			if b.stock < Residents.ROCK_LOADS:
				b.progress += delta / ROCK_REGEN * (1.6 if has_special("stein") else 1.0)
				if b.progress >= 1.0: b.progress = 0.0; b.stock += 1
			continue
		if b.paused: continue
		if d.has("harvest"):
			# Ripe or empty: ripe_time counts how long it has been waiting.
			if resting(b): continue
			if not b.get("sown", true):
				b.ripe_time = float(b.get("ripe_time", 0.0)) + delta
				continue
			if b.progress >= 1.0:
				# Spoiling runs in real time: the fast speeds do not shorten it.
				b.ripe_time = float(b.get("ripe_time", 0.0)) + delta / maxf(1.0, speed)
				if b.type != "Feld" and b.ripe_time >= ripe_window(b) * 2.0: _drop_fruit(b)
				continue
			b.progress = minf(1,b.progress + delta*growth_rate(b)/grow_time(b))
			if b.progress > 0.999999: b.progress = 1.0
		elif d.has("output"):
			# Production needs a woodling at the workplace. Inputs were
			# brought in as `supply` and are consumed once per cycle.
			if b.crew <= 0: continue
			if not b.working:
				var room := true
				for k in d.output:
					if not has_space(k, int(d.output[k])): room = false
				if not room:
					b.status = "full"
					continue
				if d.input.is_empty():
					b.working = true
				elif b.supply > 0:
					b.supply -= 1
					b.working = true
			if b.working:
				var pace: float = (1+0.2*(b.tier-1)) * (0.75 if hungry else 1.0) * (1.0 + 0.25 * (mini(b.crew, b.tier) - 1)) * (TOOL_BONUS if int(resources.werkzeug) > 0 else 1.0) * (1.0 + 0.1 * int(b.get("friends", 0)) / b.crew) * Society.pace(self) * Progress.boost(self, b.type)
				b.progress += delta*pace/d.duration
				if b.progress >= 0.999999:
					for k in d.output:
						var amount: int = d.output[k]
						if k == "brot" and has_special("brot"): amount += 1
						if k == "honig" and has_special("honig"): amount += 1
						if k == "werkzeug" and has_special("schmied"): amount += 1
						if k == "wissen" and has_special("wissen"): amount += 1
						if d.get("pen", false) and has_special("hirte"): amount += 1
						if d.get("pen", false) and Society.researched(self, "zucht"): amount += 2 if Society.researched(self, "edelzucht") else 1
						amount = _add(k, amount)
						produced[k] = produced.get(k,0) + amount
					b.progress = maxf(0,b.progress-1)
					b.working = false
					xp += 2
					events.append({"type":"produced","bid":b.id,"x":float(c.x)+0.5,"y":float(c.y)+0.5})
					if events.size() > Residents.MAX_EVENTS: events.pop_front()

func walkable(c: Vector2i) -> bool:
	return unlocked(c) and not water(c) and (not occupied.has(c) or has_road(c))

func route(start: Vector2i, goal: Vector2i) -> Array[Vector2i]:
	# Weighted 4-connected A*: roads cost 1, meadow costs 3. Buildings and
	# water block. (Residents use the 8-connected sim/navigation.gd.)
	var result: Array[Vector2i] = []
	if not walkable(start) or not walkable(goal): return result
	var open: Array[Vector2i] = [start]
	var costs := {start:0.0}
	var previous := {}
	var scores := {start:float(absi(goal.x-start.x)+absi(goal.y-start.y))}
	while not open.is_empty():
		var current := open[0]
		for p in open:
			if scores[p] < scores[current]: current = p
		open.erase(current)
		if current == goal:
			while current != start:
				result.push_front(current)
				current = previous[current]
			return result
		for direction in DIRS:
			var next: Vector2i = current + direction
			if not walkable(next): continue
			var cost: float = costs[current] + (1.0 if has_road(next) else 3.0)
			if cost < costs.get(next,INF):
				previous[next] = current
				costs[next] = cost
				scores[next] = cost + absi(goal.x-next.x)+absi(goal.y-next.y)
				if not open.has(next): open.append(next)
	return result

func seed() -> void:
	insert(Vector2i(10,9),"Haus")
	insert(Vector2i(15,8),"Forsthaus")
	for x in range(7,19): insert(Vector2i(x,12),"Weg")
	for y in range(9,12): insert(Vector2i(12,y),"Weg")
	insert(Vector2i(14,10),"Feld", 0.55)
	insert(Vector2i(15,10),"Feld", 0.3)
	insert(Vector2i(14,11),"Feld", 0.0)
	buildings[Vector2i(14,11)].sown = false
	insert(Vector2i(9,10),"Blumenbeet")
	insert(Vector2i(12,13),"Dorflinde")
	add_wilderness(true)

## Natural trees and boulders. `everywhere` places all fixed positions (new
## village); otherwise only positions with free surroundings are used so a
## migrated village never gets an entrance or road blocked.
func add_wilderness(everywhere := false) -> void:
	for list in [WILD_TREES, WILD_ROCKS]:
		for c in list:
			var kind := "Wildbaum" if list == WILD_TREES else "Felsen"
			if not inside(c) or water(c) or occupied.has(c): continue
			if not everywhere:
				var crowded := false
				for oy in range(-1,2):
					for ox in range(-1,2):
						var n: Vector2i = c + Vector2i(ox,oy)
						if occupied.has(n) and not buildings[occupied[n]].type in ["Wildbaum","Felsen","Baum","Strauch","Blumenbeet"]: crowded = true
				if crowded: continue
			# Insert ignoring the unlocked area: wilderness also grows behind
			# the borders and becomes usable once the land is bought.
			var id := next_id
			next_id += 1
			var b := {"type":kind,"progress":0.0,"working":false,"tier":1,"paused":false,"id":id,"supply":0,"crew":0}
			b.stock = Residents.TREE_LOADS if kind == "Wildbaum" else Residents.ROCK_LOADS
			buildings[c] = b
			id_index[id] = c
			occupied[c] = c
	revision += 1

## Nature of the late areas, generated from fixed building blocks: the
## hills are rocky, the moor meadows wooded. Only free cells are used, so
## it is safe for villages of any age.
func add_area_nature(area: int) -> void:
	var from := Vector2i(40, 11) if area == 3 else Vector2i(0, 30)
	var to := Vector2i(SIZE.x, 30) if area == 3 else SIZE
	for y in range(from.y, to.y):
		for x in range(from.x, to.x):
			var c := Vector2i(x, y)
			var roll := (x * 73 + y * 151 + x * y * 7) % 23
			var kind := ""
			if area == 3: kind = "Felsen" if roll < 3 else ("Wildbaum" if roll == 5 else "")
			else: kind = "Wildbaum" if roll < 3 else ("Felsen" if roll == 5 else "")
			if kind == "" or water(c) or occupied.has(c): continue
			insert(c, kind)

func serialize() -> Dictionary:
	var rows := []
	for c in buildings:
		var b: Dictionary = buildings[c]
		var row := {"x":c.x,"y":c.y,"type":b.type,"progress":b.progress,"working":b.working,"tier":b.tier,"paused":b.paused,"id":b.id,"supply":b.supply}
		if b.has("sown"): row.sown = b.sown; row.tended = b.get("tended", false); row.crop = b.get("crop", "korn"); row.next_crop = b.get("next_crop", "korn")
		if DEFS[b.type].has("harvest"): row.ripe_time = b.get("ripe_time", 0.0)
		if b.has("stock"): row.stock = b.stock
		if b.has("picked"): row.picked = b.picked
		if b.has("site"): row.site = b.site.duplicate(true)
		rows.append(row)
	return {"version":SCHEMA,"expansion":expansion,"contract_index":contract_index,"contract_time":contract_time,"meals":meals,"resources":resources.duplicate(),"buildings":rows,"xp":xp,"quest":quest,"story":story,"story_seen":story_seen,"tutorial":tutorial,"late":late.duplicate(),"elapsed":elapsed,"produced":produced.duplicate(),"gather_time":gather_time,"market_time":market_time,"speed":speed,"next_id":next_id,"next_rid":next_rid,"wish":wish.duplicate(),"wishes_done":wishes_done,"wish_skip_time":wish_skip_time,"hungry":hungry,"residents":Residents.serialize(self),"society":Society.serialize(self),"progress":Progress.serialize(self),"favors":Favors.serialize(self),"rank":rank,"neighbors":Neighbors.serialize(self),"weather":Weather.serialize(self),"feasts":Feasts.serialize(self),"stories":Stories.serialize(self),"walkers":Walkers.serialize(self),"visit_day":visit_day,"families":Families.serialize(self),"flow":[flow_day, flow, flow_last]}

static func _number(value: Variant, low: float, high: float) -> bool:
	return (value is float or value is int) and is_finite(float(value)) and value >= low and value <= high

func restore(data: Variant) -> bool:
	# Validate into a temporary model. A bad file must not partially destroy a village.
	if not data is Dictionary or not data.get("version") in [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0, 11.0]: return false
	if not data.get("resources") is Dictionary or not data.get("buildings") is Array: return false
	var version := int(data.version)
	var candidate = get_script().new()
	var area: Variant = data.get("expansion",0)
	if not _number(area, 0, AREAS.size()) or float(area) != floorf(float(area)): return false
	candidate.expansion = int(area)
	for extra in ["contract_index","contract_time","meals"]:
		if not _number(data.get(extra,0), 0, 100000000): return false
	for k in INITIAL:
		# Goods introduced in later versions start at zero in older saves.
		var value: Variant = data.resources.get(k, 0) if (version < SCHEMA or k in ["honig","beeren","marmelade","aepfel","kirschen","pflaumen","saft","pilze"]) else data.resources.get(k)
		if not _number(value, 0, 100000000): return false
		candidate.resources[k] = int(value)
	var ids := {}
	for row in data.buildings:
		if not row is Dictionary or not DEFS.has(row.get("type","")): return false
		if not row.get("x") is float and not row.get("x") is int: return false
		if not row.get("y") is float and not row.get("y") is int: return false
		if float(row.x) != floorf(float(row.x)) or float(row.y) != floorf(float(row.y)): return false
		if not row.get("working",false) is bool: return false
		var c := Vector2i(int(row.x),int(row.y))
		var wild: bool = DEFS[row.type].get("wild", false)
		# Wilderness may also stand on still locked land.
		if wild:
			if not candidate.inside(c) or candidate.water(c) or candidate.occupied.has(c): return false
		elif not candidate.can_place(c,row.type): return false
		var progress: Variant = row.get("progress",0.0)
		if not _number(progress, 0, 1): return false
		var tier: Variant = row.get("tier",1)
		if not _number(tier, 1, MAX_TIER) or float(tier) != floorf(float(tier)): return false
		if not row.get("paused",false) is bool: return false
		var id := -1
		if version >= 3:
			if not _number(row.get("id"), 1, 100000000) or ids.has(int(row.id)): return false
			id = int(row.id)
			ids[id] = true
			if not _number(row.get("supply", 0), 0, 1000): return false
			for flag in ["sown", "tended"]:
				if row.has(flag) and not row[flag] is bool: return false
			if row.has("stock") and not _number(row.stock, 0, 100): return false
		var working: bool = row.get("working",false) == true
		# 0.3 gatherers produced by themselves; their progress is replaced by
		# woodcutter and stone collector trips (nothing was reserved).
		var legacy_gatherer: bool = version < 3 and DEFS[row.type].has("gather")
		candidate.insert(c,row.type,0.0 if legacy_gatherer else float(progress),false if legacy_gatherer else working,id)
		var b: Dictionary = candidate.buildings[c]
		b.tier = int(tier)
		b.paused = row.get("paused",false)
		if DEFS[b.type].has("project"): Projects.restore_site(b, row.get("site"))
		if version >= 3:
			b.supply = int(row.get("supply", 0))
			if b.has("sown"):
				b.sown = row.get("sown", true)
				b.tended = row.get("tended", false)
				var crop: String = str(row.get("crop", "korn"))
				var next_crop: String = str(row.get("next_crop", crop))
				if not CROPS.has(crop) or not CROPS.has(next_crop): return false
				b.crop = crop
				b.next_crop = next_crop
			if not _number(row.get("ripe_time", 0.0), 0, 100000000): return false
			# Before version 11 ripe things kept: their time starts now.
			if DEFS[b.type].has("harvest"): b.ripe_time = float(row.get("ripe_time", 0.0)) if version >= 11 else 0.0
			if b.has("stock"): b.stock = int(row.get("stock", b.stock))
			if row.has("picked"):
				if not _number(row.picked, 0, 100000000): return false
				b.picked = int(row.picked)
	for k in ["xp","quest","elapsed","gather_time","market_time","speed"]:
		if not _number(data.get(k), 0, 100000000): return false
	if data.quest > QUESTS.size() or float(data.speed) not in [0.0,1.0,2.0,4.0]: return false
	var products: Variant = data.get("produced",{})
	if not products is Dictionary: return false
	for k in products:
		if not INITIAL.has(k) or not _number(products[k], 0, 1000000000): return false
	if version >= 3:
		if not _number(data.get("next_id", 1), 1, 100000000) or not _number(data.get("next_rid", 1), 1, 100000000): return false
		candidate.next_id = maxi(candidate.next_id, int(data.get("next_id", 1)))
		candidate.next_rid = int(data.get("next_rid", 1))
		candidate.elapsed = float(data.elapsed)
		Residents.restore(candidate, data.get("residents", []))
	else:
		# Migration from 0.2/0.3: add the forests and boulders the new
		# woodcutters and stone collectors need, without blocking anything.
		candidate.add_wilderness(false)
	spoil_later = version < 11
	expansion = candidate.expansion
	contract_index = int(data.get("contract_index",0))
	contract_time = float(data.get("contract_time",0))
	meals = int(data.get("meals",0))
	workers.clear()
	resources = candidate.resources
	buildings = candidate.buildings
	occupied = candidate.occupied
	road_masks = candidate.road_masks
	id_index = candidate.id_index
	next_id = candidate.next_id
	next_rid = candidate.next_rid
	residents = candidate.residents
	reserved = candidate.reserved
	hungry = data.get("hungry", false) == true
	events.clear()
	revision += 1
	residents_rev = -1
	nav_revision = -1
	xp = int(data.xp)
	if version < 4:
		# 0.2-0.4 used 100 experience per level: keep the player's level and
		# progress inside it on the new endless curve.
		var old_level := 1 + xp / 100
		var frac := float(xp % 100) / 100.0
		xp = xp_for_level(old_level) + int(frac * (xp_for_level(old_level + 1) - xp_for_level(old_level)))
	quest = int(data.quest)
	story = int(data.get("story", 0)) if _number(data.get("story", 0), 0, Storyline.STEPS.size()) else 0
	story_seen = int(data.get("story_seen", -1)) if _number(data.get("story_seen", -1), -1, 1000) else -1
	tutorial = int(data.get("tutorial", 3)) if _number(data.get("tutorial", 3), 0, 3) else 3  # older saves know the game
	late = []
	if data.get("late") is Array:
		for i in data.late:
			if _number(i, 0, quest - 1) and not late.has(int(i)): late.append(int(i))
	wish = {}
	var saved_wish: Variant = data.get("wish", {})
	if saved_wish is Dictionary and saved_wish.get("type", "") in ["build", "product", "deliver"] and _number(saved_wish.get("goal"), 0, 1000000000) and _number(saved_wish.get("coins"), 0, 1000000) and _number(saved_wish.get("xp"), 0, 1000000) and _number(saved_wish.get("start", 0), 0, 1000000000):
		var key: String = str(saved_wish.get("key", ""))
		if (saved_wish.type == "build" and DEFS.has(key)) or (saved_wish.type in ["product", "deliver"] and NAMES.has(key)):
			wish = {"type": saved_wish.type, "key": key, "goal": int(saved_wish.goal), "start": int(saved_wish.get("start", 0)), "coins": int(saved_wish.coins), "xp": int(saved_wish.xp), "title": str(saved_wish.get("title", ""))}
	wishes_done = int(data.get("wishes_done", 0)) if _number(data.get("wishes_done", 0), 0, 100000000) else 0
	wish_skip_time = float(data.get("wish_skip_time", 0.0)) if _number(data.get("wish_skip_time", 0.0), 0, 1000) else 0.0
	elapsed = float(data.elapsed)
	gather_time = float(data.gather_time)
	market_time = float(data.market_time)
	speed = float(data.speed)
	produced = products.duplicate()
	Society.restore(self, data.get("society", {}))
	Projects.repair(self)
	rank = int(data.rank) if _number(data.get("rank"), 0, Content.RANKS.size() - 1) else 0
	Neighbors.restore(self, data.get("neighbors"))
	Progress.restore(self, data.get("progress"))
	Favors.restore(self, data.get("favors"))
	Weather.restore(self, data.get("weather"))
	Feasts.restore(self, data.get("feasts"))
	Stories.restore(self, data.get("stories"))
	Walkers.restore(self, data.get("walkers"))
	Visits.check(self)
	Families.restore(self, data.get("families"))
	flow = {}
	flow_last = {}
	flow_day = -1
	_flow_seen = {}
	var saved_flow: Variant = data.get("flow")
	if saved_flow is Array and saved_flow.size() == 3 and _number(saved_flow[0], -1, 1000000000):
		flow_day = int(saved_flow[0])
		for pair in [[saved_flow[1], flow], [saved_flow[2], flow_last]]:
			if not pair[0] is Dictionary: continue
			for k in pair[0]:
				var row: Variant = pair[0][k]
				if NAMES.has(k) and row is Array and row.size() == 2 and _number(row[0], 0, 1000000000) and _number(row[1], 0, 1000000000): pair[1][k] = [int(row[0]), int(row[1])]
	visit_day = clampi(int(data.visit_day), 0, int(elapsed / 240.0)) if _number(data.get("visit_day"), 0, 1000000000) else int(elapsed / 240.0)
	return true
