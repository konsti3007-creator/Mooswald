extends RefCounted
## Storyline and tips: what the player should do next and how to get there.
## Pure functions of the village; the box on the screen is in game.gd.

const Storyline = preload("res://scripts/data/storyline.gd")

## Position in the story: the quests of the introduction, then the steps.
static func index(v) -> int:
	return v.quest if v.quest < v.QUESTS.size() else v.QUESTS.size() + int(v.story)

static func total(v) -> int:
	return v.QUESTS.size() + Storyline.STEPS.size()

## The current goal in the form of a quest; {} once the story is told.
static func goal(v) -> Dictionary:
	if v.quest < v.QUESTS.size(): return v.QUESTS[v.quest]
	if v.story < Storyline.STEPS.size(): return Storyline.STEPS[v.story]
	return {}

## [number, title] of the chapter the story is in.
static func chapter(v) -> Array:
	var at := 0
	for i in range(Storyline.CHAPTERS.size()):
		if int(Storyline.CHAPTERS[i].from) <= index(v): at = i
	return [at + 1, Storyline.CHAPTERS[at].title]

static func story(v) -> String:
	return Storyline.TEXTS[index(v)] if index(v) < total(v) else Storyline.ENDING

## One line: what is to be done and how far it is.
static func task(v) -> String:
	var g := goal(v)
	if not g.is_empty(): return "%s: %s (%d/%d)" % [g.title, g.hint, mini(v.quest_progress(g), int(g.goal)), g.goal]
	if v.wish.is_empty(): return "Das Dorf hat gerade keinen Wunsch."
	var p: Array = v.wish_progress()
	return "Dorfwunsch: %s (%d/%d)" % [v.wish.title, p[0], p[1]]

## What changes when the player gets on; the tips start again then.
static func progress(v) -> Array:
	var g := goal(v)
	return [index(v), v.quest_progress(g) if not g.is_empty() else v.wish_progress()[0], v.wishes_done, v.count(g.extra) if g.has("extra") else 0]

## Tips for the current goal, the most pressing first. Never empty.
static func tips(v) -> Array:
	var out: Array = []
	if v.speed == 0: out.append("Das Spiel ist pausiert, niemand arbeitet. Die Leertaste oder die Tempo-Knöpfe oben setzen es fort.")
	if v.residents.any(func(r): return r.trapped): out.append("Ein Haus hat keinen Ausgang (Symbol !). Lege einen Waldweg an seine Tür, sonst kommt niemand zur Arbeit.")
	if v.hungry: out.append("Die Nahrung reicht nicht, alle arbeiten langsamer. Ernte reife Beete und lege weitere Ackerbeete an.")
	var g := goal(v)
	if g.has("expansion"):
		var area: Dictionary = v.AREAS[v.expansion]
		if v.level() < int(area.level): out.append("%s wird ab Dorfstufe %d frei, das Dorf hat Stufe %d. %s" % [area.name, area.level, v.level(), _xp_tip()])
		else:
			var short := _missing(v, v.expansion_cost())
			if short.is_empty(): out.append("Alles da für neues Land! Rechts im Reiter Aufträge steht der Knopf „Neues Land erschließen“.")
			else:
				out.append("Für das neue Land fehlen noch: %s." % _list(v, v.expansion_cost(), short))
				for k in short: out.append_array(_way_to_good(v, k, 1))
	elif g.has("product"): out.append_array(_way_to_good(v, g.product, 0))
	elif g.has("kind"): out.append_array(_way_to_build(v, g.extra if g.has("extra") and v.count(g.kind) >= int(g.goal) else g.kind, 0))
	elif not v.wish.is_empty():
		if v.wish.type == "build": out.append_array(_way_to_build(v, v.wish.key, 0))
		else:
			out.append_array(_way_to_good(v, v.wish.key, 0))
			if v.wish.type == "deliver": out.append("Der Wunsch erfüllt sich von selbst, sobald %d %s im Lager liegen. Verkaufe sie vorher nicht." % [v.wish.goal, v.NAMES[v.wish.key]])
	var ripe := 0
	for b in v.buildings.values(): if v.DEFS[b.type].has("harvest") and b.get("sown", true) and v.is_ripe(b): ripe += 1
	if ripe > 0: out.append("%d Beete oder Bäume sind reif. Klicke sie an oder ziehe mit gedrückter Maustaste darüber: Das bringt Waren, Nahrung und Erfahrung." % ripe)
	out.append("Der Knopf „Zeig mir, wie“ wählt das passende Gebäude für dich aus. Der Waldspaziergang links in der Leiste bringt sofort etwas Holz, Stein, Nahrung und Münzen.")
	out.append("Klicke ein Gebäude an: Rechts steht, was ihm fehlt. Symbole über Gebäuden: ? kein Waldling, … wartet auf Waren, ! kein Weg, II pausiert.")
	var seen := {}
	return out.filter(func(t):
		if seen.has(t): return false
		seen[t] = true
		return true)

static func _xp_tip() -> String:
	return "Erfahrung bringen Ernten, Bauen und erfüllte Aufträge. Am schnellsten geht es mit Korn: reife Beete anklicken, die Waldlinge säen neu."

static func _missing(v, cost: Dictionary) -> Array:
	return cost.keys().filter(func(k): return int(v.resources.get(k, 0)) < int(cost[k]))

static func _list(v, cost: Dictionary, keys: Array) -> String:
	return ", ".join(keys.map(func(k): return "%d %s" % [int(cost[k]) - int(v.resources.get(k, 0)), v.NAMES[k]]))

static func _way_to_build(v, kind: String, depth: int) -> Array:
	var d: Dictionary = v.DEFS[kind]
	if v.level() < int(d.level): return ["„%s“ gibt es ab Dorfstufe %d, das Dorf hat Stufe %d. %s" % [d.label, d.level, v.level(), _xp_tip()]]
	var short := _missing(v, d.cost)
	if short.is_empty():
		var how := "mit gedrückter Maustaste über freie Felder ziehen" if kind == "Weg" else "auf eine freie Stelle klicken. Grüne Vorschau heißt: Es passt"
		return ["Du kannst „%s“ jetzt bauen: links in der Leiste „%s“ öffnen, „%s“ wählen und %s.%s" % [d.label, d.category, d.label, how, " Der Platz muss am Wasser liegen." if d.get("near_water", false) else ""]]
	var out: Array = ["Für „%s“ fehlen noch: %s." % [d.label, _list(v, d.cost, short)]]
	if depth < 2: for k in short: out.append_array(_way_to_good(v, k, depth + 1))
	return out

static func _has_worker(v, kind: String) -> bool:
	return v.residents.any(func(r): return r.job >= 0 and v.building_by_id(r.job).get("type", "") == kind)

static func _way_to_good(v, k: String, depth: int) -> Array:
	var name: String = v.NAMES[k]
	if k == "muenzen": return ["Münzen bringen: Korn ernten, Waren im Reiter Lager verkaufen, erfüllte Aufträge und der Waldspaziergang."]
	if k != "nahrung" and int(v.resources.get(k, 0)) >= v.capacity(k): return ["Das Lager für %s ist voll, mehr wird nicht hergestellt. Verkaufe etwas im Reiter Lager oder baue eine Vorratsscheune." % name]
	for crop in v.CROPS:
		if not v.CROPS[crop].harvest.has(k) or k in ["nahrung", "muenzen"]: continue
		if v.count("Feld") == 0: return ["Auf dem Ackerbeet gibt es %s." % name] + _way_to_build(v, "Feld", depth)
		if v.level() < int(v.CROPS[crop].level): return ["%s lässt sich ab Dorfstufe %d säen. %s" % [v.CROPS[crop].label, v.CROPS[crop].level, _xp_tip()]]
		return ["Auf dem Ackerbeet gibt es %s: Beet anklicken und rechts „%s“ als Frucht wählen. Ist es reif, klickst du es zum Ernten an. Mehr Beete bringen mehr." % [name, v.CROPS[crop].label]]
	var maker := ""
	for kind in v.DEFS:
		var d: Dictionary = v.DEFS[kind]
		if maker == "" and kind != "Feld" and (d.get("output", {}).has(k) or d.get("harvest", {}).has(k) or d.get("gather", "") == k): maker = kind
	if maker == "": return ["%s gibt es nur im Handel mit den Nachbardörfern: Waldkarte (Taste K)." % name]
	var m: Dictionary = v.DEFS[maker]
	if v.count(maker) == 0: return ["%s bekommst du hier: %s. Das fehlt im Dorf noch." % [name, m.label]] + (_way_to_build(v, maker, depth) if depth < 3 else [])
	if m.has("harvest"): return ["%s erntest du selbst: %s anklicken, sobald es reif ist.%s Mehr davon pflanzen bringt mehr." % [name, m.label, " Im Winter ruht es." if v.season() == 3 else ""]]
	if not _has_worker(v, maker): return ["%s hat keinen Waldling (Symbol ?). Baue ein weiteres Wurzelhäuschen oder baue eines aus, dann zieht jemand ein." % m.label]
	var need: Dictionary = v.input_of(maker)
	var short := _missing(v, need)
	if not short.is_empty():
		var out: Array = ["%s wartet auf: %s." % [m.label, ", ".join(short.map(func(i): return v.NAMES[i]))]]
		if depth < 3: for i in short: out.append_array(_way_to_good(v, i, depth + 1))
		return out
	return ["%s arbeitet schon, Nachschub an %s kommt mit der Zeit. Schneller geht es mit einem Ausbau (Gebäude anklicken, „Ausbauen“) oder einem zweiten Gebäude." % [m.label, name]]
