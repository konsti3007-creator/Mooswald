extends SceneTree
## Quests put off, landmarks built by the woodlings, large orders, the rank
## of the village and the visit to a neighbour village.
const Model = preload("res://scripts/village.gd")
const Content = preload("res://scripts/data/content.gd")
const Projects = preload("res://scripts/sim/projects.gd")
const Neighbors = preload("res://scripts/sim/neighbors.gd")
const Society = preload("res://scripts/sim/society.gd")
var checks := 0
var failures := 0

func verify(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func _initialize() -> void:
	later()
	landmarks()
	big_orders()
	shop()
	ranks()
	visits()
	print("MOOSWINKEL PROJEKTE: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

## Saves and loads through JSON, like the game does.
func copy_of(v):
	var copy = Model.new()
	verify(copy.restore(JSON.parse_string(JSON.stringify(v.serialize()))), "Village loads again")
	return copy

func later() -> void:
	var v = Model.new()
	v.seed()
	verify(v.postpone_quest() and v.quest == 1 and v.late == [0], "First quest put off, second one starts")
	verify(copy_of(v).late == [0], "Put off quests are saved")
	var coins: int = v.resources.muenzen
	v.insert(Vector2i(20, 14), "Haus")
	v.check_quests()
	verify(v.late.is_empty() and v.resources.muenzen == coins + Model.QUESTS[0].coins, "A quest put off pays once it is done")
	v.check_quests()
	verify(v.resources.muenzen == coins + Model.QUESTS[0].coins, "It pays only once")
	while v.quest < Model.QUESTS.size(): v.postpone_quest()
	verify(not v.postpone_quest() and not v.wish.is_empty(), "With every quest put off the wishes begin")
	var old: Dictionary = JSON.parse_string(JSON.stringify(v.serialize()))
	old.erase("late")
	verify(Model.new().restore(old), "Older saves without the list load")
	old.late = [99, "x", -1]
	var odd = Model.new()
	verify(odd.restore(old) and odd.late.is_empty(), "Nonsense in the list is dropped")
	# Deliveries.
	verify(not v.skip_contract() and v.contract_time == 0.0, "A small village has only one delivery")
	v.xp = Model.xp_for_level(8)
	var first: Dictionary = v.contract()
	verify(v.skip_contract() and v.contract() != first, "Another delivery")
	verify(not v.skip_contract(), "Not twice in a row")

func town():
	var v = Model.new()
	v.seed()
	v.xp = Model.xp_for_level(20)
	v.quest = Model.QUESTS.size()
	v.story = 99  # no step of the storyline pays in between
	for a in Content.ACHIEVEMENTS: v.achievements[a.key] = 0
	v.remove(v.centre(), false)
	v.insert(Vector2i(5, 13), "Lager")
	v.insert(Vector2i(8, 13), "Rathaus")
	v.insert(Vector2i(12, 14), "Haus")
	v.insert(Vector2i(15, 14), "Haus")
	for k in Model.INITIAL: v.resources[k] = 260
	v.resources.muenzen = 60000
	return v

func run(v, seconds: float, until := Callable()) -> float:
	var t := 0.0
	while t < seconds and not (until.is_valid() and until.call()):
		v.tick(0.1)
		v.events.clear()
		t += 0.1
	return t

func landmarks() -> void:
	for kind in Model.DEFS:
		if not Model.DEFS[kind].has("project"): continue
		verify(Projects.kind_of(Model.DEFS[kind].project) == kind and kind in Model.DECORATIONS, "%s has its project" % kind)
		verify(Content.RESEARCH[Model.DEFS[kind].project].has("goods"), "%s needs goods" % kind)
	var v = town()
	var at := Vector2i(18, 14)
	var coins: int = v.resources.muenzen
	verify(v.placement_issue(at, "Dorfbrunnen") == "" and v.place(at, "Dorfbrunnen"), "Site placed")
	var b: Dictionary = v.buildings[at]
	verify(b.has("site") and v.resources.muenzen == coins - 2500, "Coins paid, goods still missing")
	verify(not v.place(Vector2i(9, 17), "Dorfbrunnen") and not v.place(Vector2i(9, 17), "Markthalle"), "One site at a time")
	var growth: float = Society.growth(v)
	# The woodlings do the rest. Nothing may be lost on the way.
	run(v, 60.0)
	var copy = copy_of(v)
	verify(copy.buildings[at].site == b.site and not b.site.got.is_empty(), "A site under construction is saved")
	var seconds := run(v, 1500.0, func(): return not b.has("site"))
	print("Brunnen fertig nach %d s" % (60 + seconds))
	verify(not b.has("site") and int(v.research.get("grosser_brunnen", 0)) == 1, "Woodlings finish the landmark")
	verify(is_equal_approx(Society.growth(v), growth * 1.1), "It works once it stands")
	run(copy, 1500.0, func(): return not copy.buildings[at].has("site"))
	verify(not copy.buildings[at].has("site"), "The loaded site is finished as well")
	# Taking it down and putting it up again is free and worth nothing.
	coins = v.resources.muenzen
	v.remove(at)
	verify(v.resources.muenzen == coins and Society.researched(v, "grosser_brunnen"), "The effect stays, no refund")
	verify(v.place(Vector2i(15, 17), "Dorfbrunnen") and not v.buildings[Vector2i(15, 17)].has("site") and v.resources.muenzen == coins, "Put up again for nothing")
	# Giving a site up returns everything, also what is on its way.
	var tiles: int = v.resources.ziegel
	coins = v.resources.muenzen
	v.place(at, "Markthalle")
	for k in v.resources.keys(): if Model.PRICES.has(k) and k != "ziegel": v.resources[k] = 0
	run(v, 60.0)  # the carriers may just have got out of bed
	verify(not v.buildings[at].site.got.is_empty(), "Bricks were brought")
	verify(v.move_building(at, Vector2i(9, 17)) and v.buildings[Vector2i(9, 17)].has("site"), "A site can be moved")
	v.remove(Vector2i(9, 17))
	run(v, 0.2)
	verify(v.resources.ziegel == tiles and v.resources.muenzen >= coins, "Bricks and coins are back (%d, %d)" % [v.resources.ziegel - tiles, v.resources.muenzen - coins])
	# Damaged save: a landmark out of nothing becomes an empty site.
	var data: Dictionary = JSON.parse_string(JSON.stringify(town().serialize()))
	data.buildings.append({"x": 18, "y": 14, "type": "Uhrturm", "id": 9000, "supply": 0, "site": {"paid": "x", "got": {"glas": 1e9, "gold": 5}}})
	var odd = Model.new()
	verify(odd.restore(data) and odd.buildings[at].site == {"paid": 0, "got": {"glas": 60}}, "Nonsense at a site is cut back")
	data.buildings[-1].erase("site")
	verify(odd.restore(data) and odd.buildings[at].has("site"), "No free landmark from a damaged save")

func big_orders() -> void:
	var v = town()
	verify(not Neighbors.new_order(v, 1), "Nobody orders what the village never made")
	for k in Model.PRICES: v.produced[k] = 10
	run(v, 240.0 * 3.0 + 1.0)
	verify(v.orders.size() >= 1 and v.orders.size() <= Neighbors.MAX_ORDERS, "Orders come with the days")
	var o: Dictionary = v.orders[0]
	verify(Neighbors.data(o.to).wants.has(o.good) and o.amount >= 10, "Ordered is what the neighbour likes")
	verify(copy_of(v).orders == v.orders, "Orders are saved")
	v.resources[o.good] = 5
	var coins: int = v.resources.muenzen
	verify(Neighbors.deliver(v, o) and o.given == 5 and v.resources[o.good] == 0 and v.resources.muenzen == coins + Neighbors.order_coins(v, o, 5), "A part is paid at once")
	verify(not Neighbors.deliver(v, o), "Nothing in store, nothing to give")
	v.resources[o.good] = 1000
	var bond: int = v.relations.get(o.to, 0)
	verify(Neighbors.deliver(v, o) and not o in v.orders and v.resources[o.good] == 1000 - int(o.amount) + 5, "The rest, not one piece more")
	verify(int(v.relations[o.to]) > bond, "Friendship grows")
	verify(not Neighbors.deliver(v, o), "A finished order cannot be paid twice")
	# An order nobody fills runs out without a penalty.
	v.orders = [{"to": "rebenau", "good": "glas", "amount": 50, "given": 3, "until": int(v.elapsed / 240.0) + 1, "why": 0}]
	coins = v.resources.muenzen
	run(v, 241.0)
	verify(v.orders.filter(func(p): return p.to == "rebenau" and p.given == 3).is_empty(), "Old orders go")
	var data: Dictionary = JSON.parse_string(JSON.stringify(v.serialize()))
	data.neighbors = {"orders": [5, {"to": "x"}, {"to": "rebenau", "good": "glas", "amount": -4, "given": 900, "until": "nie"}], "bought": {"rebenau": [1], "y": [1, 1]}}
	var odd = Model.new()
	verify(odd.restore(data) and odd.orders.size() == 1 and odd.orders[0].amount == 1 and odd.orders[0].given == 0 and odd.bought.is_empty(), "Nonsense in the orders is cut back")

func shop() -> void:
	var v = town()
	v.resources.fisch = 0
	verify(Neighbors.buy(v, "schilfhafen", 10) and v.resources.fisch == 10, "Fish bought in the fishing village")
	# Nobody earns by buying and selling again, whatever helps the sale.
	v.insert(Vector2i(9, 17), "HausHandel")
	v.event = {"key": "markttag", "until": v.elapsed + 99.0}
	for n in Content.NEIGHBORS:
		v.resources[n.offers] = 10
		verify(v.sell_good(n.offers, 10) < Neighbors.shop_price(v, n.key, 10), "No profit from %s" % n.offers)
	v.resources.fisch = 0
	Neighbors.buy(v, "schilfhafen", 20)
	verify(not Neighbors.buy(v, "schilfhafen", 10) and copy_of(v).bought.schilfhafen[1] == 30, "Sold out for today, also after loading")
	run(v, 240.0)
	verify(Neighbors.shop_issue(v, "schilfhafen", 10) == "", "Tomorrow there is more")

func ranks() -> void:
	var v = Model.new()
	v.seed()
	run(v, 6.0)
	verify(v.rank == 0 and Society.rank_progress(v).size() == 2, "Begins as a hamlet")
	v.xp = Model.xp_for_level(6)
	for i in range(6): v.insert(Vector2i(3 + i * 3, 20), "Haus")
	var room: int = v.capacity("holz")
	run(v, 6.0)
	verify(v.rank == 1 and v.capacity("holz") == room + 20, "Woodlings and level make it a village")
	for i in range(6): v.remove(Vector2i(3 + i * 3, 20))
	run(v, 6.0)
	verify(v.rank == 1 and copy_of(v).rank == 1, "A rank stays and is saved")
	v.rank = Content.RANKS.size() - 1
	verify(Society.rank_progress(v).is_empty(), "Nothing above the forest town")

func visits() -> void:
	for n in Content.NEIGHBORS:
		var plan: Dictionary = Content.NEIGHBOR_VILLAGES[n.key]
		verify(plan.houses.size() == Neighbors.BASE + 10 and plan.houses[0] == plan.elder, "%s: enough houses for every friendship" % n.name)
		var sizes: Array = []
		for bond in [0, 1000]:
			var home = town()
			home.relations[n.key] = bond
			var m = Model.new()
			var before := Time.get_ticks_msec()
			Neighbors.build(m, n.key, home)
			print("%s: %d Gebäude, %d Waldlinge, %d ms" % [n.name, m.buildings.size(), m.residents.size(), Time.get_ticks_msec() - before])
			var built := 0
			for b in m.buildings.values():
				if b.type in plan.houses: built += 1
			verify(built >= Neighbors.BASE + (10 if bond > 0 else 0), "%s: everything found its place (%d)" % [n.name, built])
			verify(m.residents.all(func(r): return not r.trapped), "%s: every house has a way out" % n.name)
			sizes.append(m.residents.size())
			# Life goes on there without troubles and without a treasury.
			run(m, 130.0)
			verify(not m.hungry and m.orders.is_empty() and m.favors.is_empty() and m.resources.muenzen > 900, "%s: no quests, no hunger" % n.name)
			verify(m.residents.any(func(r): return not r.task.is_empty() and r.task.type in ["work", "fetch", "wood", "stone", "fish", "sow", "tend"]), "%s: they work" % n.name)
		verify(sizes[1] > sizes[0], "%s grows with the friendship" % n.name)
