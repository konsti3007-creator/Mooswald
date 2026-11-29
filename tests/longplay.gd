extends "res://tests/campaign.gd"
## Long playthrough: the campaign bot keeps playing for ten game hours and
## must reach the late game by its own work - mining chain, tools, glass,
## school and research, town hall, trade office and caravans, the new
## areas - without a dead end. Prints timings for the test report.
const Society = preload("res://scripts/sim/society.gd")
const Content = preload("res://scripts/data/content.gd")

var firsts := {}
var festivals := 0

func _initialize() -> void:
	v = Model.new()
	v.seed()
	var limit := 10.0 * 3600.0
	var last_level := 1
	var idle_checks := 0
	var idle_hits := 0
	var last_xp := 0
	var turn := 0
	while v.elapsed < limit:
		bot_turn()
		turn += 1
		if turn % 5 == 0: late_turn()
		for i in range(20): v.tick(0.1)
		v.events.clear()
		if v.level() != last_level:
			last_level = v.level()
			print("  Stufe %d nach %d min (%d Waldlinge, %d Münzen)" % [last_level, int(v.elapsed / 60), v.population(), v.resources.muenzen])
		for k in ["kohle", "ziegel", "erz", "barren", "werkzeug", "stoff", "glas", "wissen", "schmuck"]:
			if int(v.produced.get(k, 0)) > 0 and not firsts.has(k):
				firsts[k] = v.elapsed
				print("  Erstes %s nach %d min" % [Model.NAMES[k], int(v.elapsed / 60)])
		# "Without idling": experience must keep growing in every ten minutes.
		if int(v.elapsed) % 600 < 2:
			idle_checks += 1
			if v.xp == last_xp: idle_hits += 1
			last_xp = v.xp
	verify(v.quest == Model.QUESTS.size(), "Introduction finished (%d)" % v.quest)
	verify(idle_hits == 0, "The village never stands still for ten minutes (%d of %d)" % [idle_hits, idle_checks])
	verify(v.level() >= 12, "Level 12 within ten hours (reached %d)" % v.level())
	for k in ["kohle", "ziegel", "erz", "barren", "werkzeug", "glas", "wissen"]:
		verify(firsts.has(k), "Long play produced %s" % k)
	verify(v.research.size() >= 4, "Research done (%d)" % v.research.size())
	verify(v.trade_runs >= 5, "Caravans came home (%d)" % v.trade_runs)
	verify(v.expansion >= 3, "Hill country bought (area %d)" % v.expansion)
	verify(v.achievements.size() >= 5, "Chronicle fills (%d)" % v.achievements.size())
	verify(not v.arrears, "Bot is not in arrears at the end")
	var trapped := 0
	for r in v.residents:
		if r.trapped: trapped += 1
	verify(trapped == 0, "No trapped residents")
	for k in v.resources: verify(int(v.resources[k]) >= 0, "No negative stock of %s" % k)
	print("Bestand am Ende: ", v.resources)
	print("Dorffeste: ", festivals, ", Münzen am Ende: ", v.resources.muenzen)
	print("Forschung: ", v.research.keys(), " Freundschaften: ", v.relations, " Chronik: ", v.achievements.size(), "/", Content.ACHIEVEMENTS.size())
	print("MOOSWINKEL LONGPLAY: Stufe %d, %d Waldlinge, %d Gebäude, %d Karawanen, %d Forschungen, %d failures" % [v.level(), v.population(), v.buildings.size(), v.trade_runs, v.research.size(), failures])
	quit(0 if failures == 0 else 1)

func once(kind: String, center: Vector2i) -> void:
	if v.count(kind) == 0: build(kind, center)

func late_turn() -> void:
	if v.quest < Model.QUESTS.size(): return
	# Homes for the new trades.
	var jobs := 0
	for b in v.buildings.values():
		if v.is_workplace(b.type): jobs += int(b.tier)
	if v.population() < jobs + 4 and v.count("Haus") < 26: build("Haus", Vector2i(30, 16))
	# Mining and craft chain in the order the levels allow.
	once("Koehlerei", Vector2i(32, 14))
	if v.count("Lehmgrube") == 0 and v.level() >= 6 and v.afford(Model.DEFS.Lehmgrube.cost):
		for c in [Vector2i(22, 9), Vector2i(21, 12), Vector2i(26, 12), Vector2i(28, 12)]:
			if v.count("Lehmgrube") == 0 and v.can_place(c, "Lehmgrube"): v.place(c, "Lehmgrube")
	once("Toepferei", Vector2i(32, 17))
	once("Schafweide", Vector2i(6, 20))
	once("Bergwerk", Vector2i(34, 20))
	once("Schmelze", Vector2i(32, 20))
	once("Weberei", Vector2i(28, 20))
	once("Schule", Vector2i(26, 16))
	once("Rathaus", Vector2i(24, 18))
	once("Kontor", Vector2i(22, 20))
	once("Schmiede", Vector2i(30, 22))
	if v.count("Sandgrube") == 0 and v.level() >= 9 and v.afford(Model.DEFS.Sandgrube.cost):
		for c in [Vector2i(28, 12), Vector2i(30, 12), Vector2i(26, 13), Vector2i(31, 11)]:
			if v.count("Sandgrube") == 0 and v.can_place(c, "Sandgrube"): v.place(c, "Sandgrube")
	once("Glashuette", Vector2i(34, 16))
	once("Bibliothek", Vector2i(26, 20))
	if v.expansion >= 2 and v.expansion < Model.AREAS.size(): v.expand()
	# Research whatever is affordable, cheapest first.
	var best := ""
	for key in Content.RESEARCH:
		if Society.research_issue(v, key) == "" and (best == "" or Society.research_cost(v, key) < Society.research_cost(v, best)): best = key
	if best != "": Society.do_research(v, best)
	# Trade: send the fullest tradable good to the neighbour paying best.
	if Society.caravan_slots(v) > v.caravans.size():
		var good := ""
		for k in Model.PRICES:
			if k in ["holz", "stein", "bretter", "ziegel", "getreide"]: continue
			if int(v.resources[k]) >= 30 and (good == "" or int(v.resources[k]) * int(Model.PRICES[k]) > int(v.resources[good]) * int(Model.PRICES[good])): good = k
		if good != "":
			var to := ""
			for n in Content.NEIGHBORS:
				if to == "" or Society.quote(v, n.key, good, 20) > Society.quote(v, to, good, 20): to = n.key
			Society.send_caravan(v, to, good, 20)
	# Spend like a player: festivals whenever the treasury is full.
	if int(v.resources.muenzen) > 3000 and Society.hold_festival(v): festivals += 1
	# A loan once, to see the treasury working in a real game.
	if v.count("Rathaus") > 0 and not firsts.has("loan") and Society.take_loan(v, 0): firsts.loan = v.elapsed
