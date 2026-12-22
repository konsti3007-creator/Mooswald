extends "res://scripts/game.gd"
## Visual QA: the box with the first steps, the story and a tip; pictures in build/qa/.

func shot(label: String) -> void:
	_update_ui()
	for k in range(4): await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("res://build/qa/leitfaden_%s.png" % label)

func _ready() -> void:
	super._ready()
	for k in range(2): await get_tree().process_frame
	tips.hide()
	village = Model.new()
	village.seed()
	world.rebuild()
	guide_state = []
	await shot("einfuehrung")
	village.tutorial = 3
	_guide_tick(0.1)
	await shot("geschichte")
	_guide_tick(TIP_AFTER + 1.0)
	await shot("tipp")
	village.resources.holz = 0
	_show_tip(0)
	await shot("tipp_fehlt")
	village.quest = Model.QUESTS.size()
	village.story = 9
	village.xp = Model.xp_for_level(7)
	village.check_quests()
	_guide_tick(0.1)
	right_tabs.current_tab = 0
	await shot("spaeter")
	_show_tip(0)
	await shot("spaeter_tipp")
	folded["leitfaden"] = true
	await shot("zu")
	folded.erase("leitfaden")
	get_tree().quit()
