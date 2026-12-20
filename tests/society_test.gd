extends SceneTree
## Phases 5-8: research, treasury and loans, neighbour trade, events,
## chronicle, new specialists, save/load of all of it.
const Model = preload("res://scripts/village.gd")
const Society = preload("res://scripts/sim/society.gd")
const Content = preload("res://scripts/data/content.gd")
const Projects = preload("res://scripts/sim/projects.gd")
var checks := 0
var failures := 0

func verify(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func _initialize() -> void:
	tables()
	research()
	projects()
	treasury()
	debt_never_ends_the_game()
	trade()
	routes()
	events()
	chronicle()
	specialists()
	needs_and_festival()
	saves()
	print("MOOSWINKEL SOCIETY: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

func run(v, seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		v.tick(0.1)
		t += 0.1
		v.events.clear()

func rich(level := 25):
	var m = Model.new()
	m.xp = Model.xp_for_level(level)
	for k in Model.INITIAL: m.resources[k] = 400
	m.resources.muenzen = 20000
	m.resources.wissen = 0
	# Chronicle rewards would disturb the coin sums of the other tests.
	for a in Content.ACHIEVEMENTS: m.achievements[a.key] = 0
	return m

func tables() -> void:
	for key in Content.RESEARCH:
		var d: Dictionary = Content.RESEARCH[key]
		verify(Model.DEFS.has(d.needs), "Research %s needs a real building" % key)
		verify(d.get("after", "") == "" or Content.RESEARCH.has(d.after), "Research %s follows a real research" % key)
	for n in Content.NEIGHBORS:
		verify(Model.PRICES.has(n.offers), "%s offers a tradable good" % n.name)
		for k in n.wants: verify(Model.PRICES.has(k), "%s wants a tradable good %s" % [n.name, k])
	for a in Content.ACHIEVEMENTS:
		if a.type == "produced": verify(Model.INITIAL.has(a.key_of), "Achievement %s counts a real good" % a.key)
		if a.type == "count": verify(Model.DEFS.has(a.key_of), "Achievement %s counts a real building" % a.key)
	var basics := 0
	for key in Content.RESEARCH:
		if not Content.RESEARCH[key].get("repeat", false): basics += 1
	verify(basics >= 13, "Enough researches for the chronicle")
	for key in Content.RESEARCH:
		for k in Content.RESEARCH[key].get("goods", {}): verify(Model.INITIAL.has(k) and int(Content.RESEARCH[key].goods[k]) <= Model.BASE_STORAGE + 150, "Project %s: %s fits into a village with one barn" % [key, k])

## Places a landmark (or begins its next level) and brings everything there.
func build(m, kind: String) -> bool:
	var key: String = Model.DEFS[kind].project
	if not (m.place(Vector2i(16, 4) + Vector2i(3 * Model.DECORATIONS.find(kind) - 3 * Model.DECORATIONS.find("Dorfbrunnen"), 14), kind) if m.count(kind) == 0 else Society.do_research(m, key)): return false
	var b: Dictionary = Projects.building(m, key)
	return Projects.deliver(m, b, Content.RESEARCH[key].goods).is_empty() and not b.has("site")

func projects() -> void:
	var m = rich()
	m.expansion = 2
	m.resources.muenzen = 100000
	verify(not build(m, "Dorfbrunnen"), "Projects need the town hall")
	m.insert(Vector2i(4, 4), "Rathaus")
	m.insert(Vector2i(8, 4), "Lager")
	var growth: float = Society.growth(m)
	verify(not build(m, "Markthalle") and m.resources.muenzen == 100000, "One project after the other")
	verify(not Society.do_research(m, "grosser_brunnen") and m.resources.muenzen == 100000, "Without a place nothing is paid")
	verify(build(m, "Dorfbrunnen") and m.resources.muenzen == 97500, "A project is paid with coins and goods")
	verify(is_equal_approx(Society.growth(m), growth * 1.1), "The fountain helps the beds")
	var room: int = m.capacity("holz")
	verify(build(m, "Markthalle") and m.capacity("holz") == room + 80, "The market hall adds storage")
	var price: int = Society.quote(m, "hochalm", "mehl", 10)
	verify(build(m, "Handelstor") and Society.quote(m, "hochalm", "mehl", 10) > price, "The trade road raises the prices")
	verify(build(m, "Uhrturm") and is_equal_approx(Society.pace(m), 1.1), "The clock tower speeds up the workshops")
	verify(not build(m, "Uhrturm"), "Only the monument grows")
	for i in range(2): verify(build(m, "Denkmal"), "The monument can be extended again and again")
	verify(m.resources.muenzen == 66500 - 30000 and int(m.research.denkmal) == 2, "Every level costs more")
	var copy = Model.new()
	verify(copy.restore(JSON.parse_string(JSON.stringify(m.serialize()))) and int(copy.research.denkmal) == 2 and copy.capacity("holz") == m.capacity("holz"), "Projects are saved")

func research() -> void:
	var m = rich()
	verify(not Society.do_research(m, "saegen"), "No research without a school")
	m.place(Vector2i(4, 4), "Haus")
	verify(m.place(Vector2i(4, 7), "Schule"), "School built")
	verify(not Society.do_research(m, "saegen"), "No research without knowledge")
	run(m, 120.0)
	verify(int(m.resources.wissen) > 0, "Teacher creates knowledge from berries and wood")
	m.resources.wissen = 500
	verify(Society.do_research(m, "saegen") and m.resources.wissen == 480, "Research costs knowledge")
	verify(not Society.do_research(m, "saegen"), "Basic research only once")
	verify(not Society.do_research(m, "stollen"), "Library research needs the library")
	verify(m.place(Vector2i(8, 7), "Bibliothek") and not m.place(Vector2i(12, 7), "Bibliothek"), "Library is unique")
	verify(Society.do_research(m, "stollen"), "Follow-up research after its base")
	verify(not Society.do_research(m, "fruchtwechsel"), "Follow-up needs the earlier research")
	var before: int = m.capacity("holz")
	Society.do_research(m, "karren")
	verify(Society.do_research(m, "regale") and m.capacity("holz") == before + 60, "Shelves add storage")
	verify(is_equal_approx(Society.pace(m), 1.0), "No workshop bonus yet")
	Society.do_research(m, "werkbank")
	verify(is_equal_approx(Society.pace(m), 1.1), "Workbenches speed up workshops")
	# Master research repeats with rising cost.
	m.place(Vector2i(12, 7), "Akademie")
	m.resources.wissen = 300
	verify(Society.do_research(m, "meister_handwerk") and m.resources.wissen == 200, "Master level 1 costs 100")
	verify(Society.do_research(m, "meister_handwerk") and m.resources.wissen == 0, "Master level 2 costs 200")
	verify(int(m.research.meister_handwerk) == 2 and Society.pace(m) > 1.14, "Master levels add up")
	var spent := 0
	for key in ["saegen", "stollen", "karren", "regale", "werkbank"]: spent += Society.research_coins(m, key)
	verify(spent == 2500, "Research costs coins as well, the same before and after")
	verify(m.resources.muenzen == 20000 - 1000 - 2000 - spent - Model.DEFS.Schule.cost.muenzen - Model.DEFS.Bibliothek.cost.muenzen - Model.DEFS.Akademie.cost.muenzen - Model.DEFS.Haus.cost.muenzen, "Master research also costs coins")
	m.resources.wissen = 1000
	m.resources.muenzen = 100
	verify(not Society.do_research(m, "meister_handwerk") and m.resources.wissen == 1000, "No master research without coins")
	# Crop rotation: one more piece per bed.
	var f = rich()
	f.insert(Vector2i(5, 5), "Feld", 1.0)
	var plain: int = f.harvest_yield(f.buildings[Vector2i(5, 5)]).getreide
	f.research.fruchtwechsel = 1
	verify(f.harvest_yield(f.buildings[Vector2i(5, 5)]).getreide == plain + 1, "Crop rotation adds to the harvest")

func treasury() -> void:
	var m = rich()
	m.resources.muenzen = 100
	verify(not Society.take_loan(m, 0), "No loan without a town hall")
	m.resources.muenzen = 1000
	m.place(Vector2i(4, 4), "Haus")
	m.place(Vector2i(8, 4), "Rathaus")
	m.resources.muenzen = 100
	verify(Society.take_loan(m, 0) and m.resources.muenzen == 300 and Society.debt(m) == 200, "Small loan pays out")
	run(m, Society.DAY + 1.0)
	# Day 1: taxes 2 x 2, no workplaces; instalment 25 + interest 6.
	verify(m.ledger.steuern == 4 and m.ledger.tilgung == 25 and m.ledger.zinsen == 6, "Taxes, repayment and interest are booked (%s)" % str(m.ledger))
	verify(Society.debt(m) == 175 and m.resources.muenzen == 300 + 4 - 31, "Debt shrinks by the instalment")
	verify(m.bonitaet == 62 and not m.arrears, "Paying on time raises the rating")
	var coins: int = m.resources.muenzen
	verify(Society.repay(m, 0) and m.resources.muenzen == coins - 175 and m.loans.is_empty(), "Early repayment")
	# Credit limit.
	var poor = rich(1)
	poor.insert(Vector2i(8, 4), "Rathaus")
	verify(Society.credit_limit(poor) == 384, "Limit follows level and rating")
	verify(Society.take_loan(poor, 0) and not Society.take_loan(poor, 0), "Second loan would exceed the limit")
	# Upkeep only for running workplaces, and never into the red.
	var u = rich()
	u.insert(Vector2i(8, 4), "Rathaus")
	u.insert(Vector2i(12, 4), "Saegewerk")
	u.insert(Vector2i(16, 4), "Muehle")
	u.buildings[Vector2i(16, 4)].paused = true
	verify(Society.upkeep(u) == 1, "Upkeep counts running workplaces")
	u.resources.muenzen = 0
	run(u, Society.DAY + 1.0)
	verify(u.resources.muenzen == 0, "Upkeep takes only what is there")

func debt_never_ends_the_game() -> void:
	var m = rich()
	m.insert(Vector2i(8, 4), "Rathaus")
	for k in Model.INITIAL: m.resources[k] = 0
	m.resources.bretter = 10
	verify(Society.take_loan(m, 1), "Medium loan")
	m.resources.muenzen = 0
	run(m, Society.DAY + 1.0)
	verify(m.ledger.pfand == 20 and m.resources.bretter == 0, "Spare goods are seized at half price")
	verify(m.arrears and m.bonitaet == 50, "Missed payment lowers the rating")
	verify(Society.overindebted(m) and Society.pace(m) < 1.0, "Arrears slow the workshops")
	verify(not Society.take_loan(m, 0), "No new loan in arrears")
	verify(Society.debt(m) >= 500, "Debt does not shrink without repayment")
	for k in m.resources: verify(int(m.resources[k]) >= 0, "Nothing negative: %s" % k)
	# Recovery: with income the debt is paid and the rating climbs again.
	m.resources.muenzen = 5000
	run(m, Society.DAY * 14)
	verify(m.loans.is_empty() and not m.arrears, "Debt is paid off with money")
	verify(not Society.overindebted(m) and m.bonitaet > 50, "Rating recovers")
	m.insert(Vector2i(4, 4), "Haus")
	run(m, 30.0)
	verify(m.residents.size() == 2, "Village lives on after debt")

func trade() -> void:
	var m = rich()
	verify(not Society.send_caravan(m, "schilfhafen", "brot", 10), "No caravan without a trade office")
	m.insert(Vector2i(8, 4), "Kontor")
	var q10 := Society.quote(m, "schilfhafen", "brot", 10)
	var q20 := Society.quote(m, "schilfhafen", "brot", 20)
	verify(q10 > 10 * int(Model.PRICES.brot), "A neighbour who wants bread pays more than the merchant")
	verify(q20 < 2 * q10, "Every further piece is worth less")
	verify(Society.quote(m, "hochalm", "brot", 10) < 10 * int(Model.PRICES.brot), "Unwanted goods sell below price")
	var coins: int = m.resources.muenzen
	verify(Society.send_caravan(m, "schilfhafen", "brot", 10) and m.resources.brot == 390, "Caravan takes the goods")
	verify(not Society.send_caravan(m, "schilfhafen", "brot", 10), "One caravan per office level")
	verify(m.resources.muenzen == coins, "Coins only when the caravan is back")
	verify(Society.quote(m, "schilfhafen", "brot", 10) < q10, "The market is fuller after a delivery")
	run(m, 121.0)
	verify(m.caravans.is_empty() and m.resources.muenzen == coins + q10 and m.trade_runs == 1, "Caravan returns with the coins")
	verify(int(m.relations.schilfhafen) > 0, "Deliveries build friendship")
	# Barter: half the proceeds come back as the neighbour's speciality.
	m.resources.fisch = 0
	var fish: int = m.resources.fisch
	coins = m.resources.muenzen
	verify(Society.send_caravan(m, "schilfhafen", "bretter", 30, true), "Caravan with return goods")
	run(m, 121.0)
	verify(m.resources.fisch > fish and m.resources.muenzen > coins, "Fish and coins come back")
	verify(not Society.send_caravan(m, "schilfhafen", "bretter", 31), "A caravan carries at most 30")
	# Return goods that do not fit are sold, never lost.
	m.resources.fisch = m.capacity("fisch")
	coins = m.resources.muenzen
	Society.send_caravan(m, "schilfhafen", "bretter", 30, true)
	var due: int = int(m.caravans[0].coins) + int(m.caravans[0].back.fisch) * int(Model.PRICES.fisch)
	run(m, 121.0)
	verify(m.resources.fisch == m.capacity("fisch") and m.resources.muenzen == coins + due, "Return goods for a full store are sold")
	m.resources.glas = 3
	verify(not Society.send_caravan(m, "rebenau", "glas", 10), "Cannot send more than in store")
	# No money machine: flooding one neighbour pays far less than the list price.
	var flood = rich()
	flood.insert(Vector2i(8, 4), "Kontor")
	flood.resources.brot = 100000
	var start: int = flood.resources.muenzen
	var first := Society.quote(flood, "schilfhafen", "brot", 30)
	for i in range(8):
		Society.send_caravan(flood, "schilfhafen", "brot", 30)
		run(flood, 121.0)
	var earned: int = flood.resources.muenzen - start
	verify(earned < first * 8 * 0.8 and earned <= 8 * 30 * int(Model.PRICES.brot), "Flooding a market earns clearly less (%d < %d)" % [earned, first * 8])
	run(flood, Society.DAY * 6)
	verify(Society.quote(flood, "schilfhafen", "brot", 30) > first * 0.9, "Demand recovers after some days")

func routes() -> void:
	var m = rich()
	m.insert(Vector2i(8, 4), "Kontor")
	verify(not Society.add_route(m, "nebelmoor", "holz", 20), "Routes need friendship")
	m.relations.nebelmoor = 200
	verify(Society.relation_level(m, "nebelmoor") == 2 and Society.add_route(m, "nebelmoor", "holz", 20), "Route with friendship 2")
	run(m, 6.0)
	verify(m.caravans.size() == 1 and m.resources.holz == 380, "Route dispatches by itself")
	m.resources.holz = 30
	run(m, 300.0)
	verify(m.resources.holz == 30 and m.caravans.is_empty(), "Route keeps a reserve of 20")
	verify(m.trade_runs == 1, "Route caravan came home")

func events() -> void:
	var m = rich()
	m.add_wilderness(true)
	var seen := {}
	var xp: int = m.xp
	for i in range(40):
		run(m, Society.DAY)
		if not m.event.is_empty(): seen[m.event.key] = true
	verify(seen.size() >= 4, "Different events happen over the seasons (%s)" % str(seen.keys()))
	verify(m.xp >= xp, "Events never take experience")
	var e = rich()
	e.event = {"key": "markttag", "until": e.elapsed + 100.0}
	var plain: int = 10 * int(Model.PRICES.brot)
	verify(e.sell_good("brot", 10) == int(plain * 1.2), "Market day pays more")
	e.event = {"key": "erntefest", "until": e.elapsed + 100.0}
	verify(is_equal_approx(Society.growth(e), 1.25), "Harvest festival speeds growth")
	run(e, 101.0)
	verify(is_equal_approx(Society.growth(e), 1.0), "Events end")
	e.event = {"key": "wanderhaendler", "until": e.elapsed + 100.0, "good": "glas", "amount": 8, "price": 100}
	e.resources.glas = 0
	var glass: int = e.resources.glas
	verify(Society.buy_offer(e) and e.resources.glas == glass + 8, "Travelling merchant sells his offer")
	verify(not Society.buy_offer(e), "The offer is there once")

func chronicle() -> void:
	var m = rich(1)
	m.achievements.clear()
	verify(Society.stars(m) == 0, "A new village has no stars")
	m.produced.brot = 50
	var coins: int = m.resources.muenzen
	run(m, 6.0)
	verify(m.achievements.has("brot50") and m.resources.muenzen == coins + 60, "Achievement is rewarded once")
	run(m, 12.0)
	verify(m.resources.muenzen == coins + 60, "No second reward")
	for a in Content.ACHIEVEMENTS: m.achievements[a.key] = 1
	verify(Society.stars(m) == 5, "A full chronicle gives five stars")

func specialists() -> void:
	var m = rich()
	verify(m.place(Vector2i(4, 4), "HausKasse"), "Treasurer moves in")
	m.insert(Vector2i(8, 4), "Rathaus")
	m.insert(Vector2i(12, 4), "Haus")
	verify(Society.tax_income(m) == int(3 * 2 * 1.5), "Treasurer raises the taxes")
	for kind in Model.SPECIAL_HOUSES:
		verify(Model.DEFS.has(kind) and Model.SPECIALISTS.has(Model.DEFS[kind].special), "Special house %s has a specialist" % kind)

func saves() -> void:
	var m = rich()
	m.insert(Vector2i(8, 4), "Rathaus")
	m.insert(Vector2i(12, 4), "Kontor")
	m.insert(Vector2i(16, 4), "Schule")
	m.resources.wissen = 100
	Society.do_research(m, "saegen")
	Society.take_loan(m, 1)
	Society.send_caravan(m, "steinklamm", "kaese", 12, true)
	m.relations.nebelmoor = 300
	Society.add_route(m, "nebelmoor", "holz", 10)
	m.achievements.brot50 = 3
	m.event = {"key": "markttag", "until": m.elapsed + 50.0}
	run(m, 20.0)
	var data: Variant = JSON.parse_string(JSON.stringify(m.serialize()))
	var n = Model.new()
	verify(n.restore(data), "Village with society state loads")
	verify(Society.researched(n, "saegen") and n.resources.wissen == m.resources.wissen, "Research restored")
	verify(Society.debt(n) == Society.debt(m) and n.bonitaet == m.bonitaet, "Loans restored")
	verify(n.caravans.size() == m.caravans.size() and n.routes.size() == m.routes.size(), "Caravans and routes restored")
	verify(n.caravans.size() > 0 and is_equal_approx(float(n.caravans[0].t), float(m.caravans[0].t)), "Caravan travel time restored")
	verify(n.achievements.has("brot50") and Society.event_active(n, "markttag"), "Chronicle and event restored")
	verify(Society.relation_level(n, "nebelmoor") == Society.relation_level(m, "nebelmoor"), "Friendship restored")
	run(n, 400.0)
	verify(n.trade_runs >= 1, "Caravans arrive after loading")
	# Broken society data never rejects the village.
	var bad: Dictionary = JSON.parse_string(JSON.stringify(m.serialize()))
	bad.society = {"research": {"gibtsnicht": 5, "saegen": "x"}, "loans": [{"rest": -5}, "x", {"rest": 100, "rate": "hoch"}], "bonitaet": 9999, "caravans": [{"to": "nirgendwo", "good": "brot"}, 7], "relations": {"nirgendwo": 5}, "routes": "kaputt", "event": {"key": "markttag"}, "achievements": [1, 2]}
	var safe = Model.new()
	verify(safe.restore(bad), "Broken society data does not reject the village")
	verify(safe.research.is_empty() and safe.loans.is_empty() and safe.caravans.is_empty() and safe.routes.is_empty(), "Broken parts fall back to defaults")
	verify(safe.bonitaet == 100, "Rating is clamped")
	# A save from before the society systems loads with defaults.
	var old: Dictionary = JSON.parse_string(JSON.stringify(m.serialize()))
	old.erase("society")
	var plain = Model.new()
	verify(plain.restore(old) and plain.loans.is_empty() and plain.bonitaet == 60, "Old save gets default society state")
	verify(plain.last_day == Society.day(plain), "No backlog of village days after loading")

func needs_and_festival() -> void:
	var m = rich()
	m.insert(Vector2i(8, 4), "Rathaus")
	for i in range(8): m.insert(Vector2i(4 + i * 3, 10), "Haus")
	verify(m.population() == 16 and Society.needs(m).size() == 1, "A village of 16 wishes for clothing")
	m.resources.stoff = 0
	var plain := Society.tax_income(m)
	verify(not Society.needs(m)[0].met and plain == 32, "Unmet wish: plain taxes")
	m.resources.stoff = 10
	verify(Society.needs(m)[0].met and Society.tax_income(m) == 40, "Met wish raises taxes")
	var xp: int = m.xp
	run(m, Society.DAY + 1.0)
	verify(m.resources.stoff == 8 and m.xp >= xp + 16, "Clothing is used up and gives experience")
	# Festival: a coin sink with a real effect, one at a time.
	var f = rich()
	verify(not Society.hold_festival(f), "No festival without a town hall")
	f.insert(Vector2i(8, 4), "Rathaus")
	var coins: int = f.resources.muenzen
	verify(Society.hold_festival(f) and f.resources.muenzen == coins - Society.festival_cost(f), "Festival costs coins")
	verify(Society.growth(f) > 1.2 and Society.pace(f) > 1.05, "Festival speeds growth and work")
	verify(not Society.hold_festival(f), "Only one festival at a time")
	run(f, Society.DAY + 1.0)
	verify(not Society.event_active(f, "dorffest"), "Festival ends after a day")
