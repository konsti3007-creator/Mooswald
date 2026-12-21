extends Node2D
## Visual representation of one resident. Reads the resident's simulation
## state (animation name, animation clock, walked distance, facing) and
## shows the matching frame of the rig. Contains no game logic.
##
## The node only re-records its drawing when the visible frame changes
## (animation, frame index, quantised direction, carried item or tool),
## so large villages stay cheap.

const Rig = preload("res://scripts/anim/woodling_rig.gd")
const AnimDefs = preload("res://scripts/anim/anim_defs.gd")

const Residents = preload("res://scripts/sim/residents.gd")
const Favors = preload("res://scripts/sim/favors.gd")
const Icons = preload("res://scripts/ui/icons.gd")

const NO_PLACE := Vector3i(-1, -1, -1)

static var rig = Rig.new()

var resident: Dictionary = {}
var world  # world_view.gd
var key := ""
var selected := false
var bubble := ""
var display_dir := 0.0
var place := NO_PLACE  # standing place at a shared spot (world_view._spread)
var old := false     # grey hair and a stick
var size := 1.0      # children are smaller
var offset := Vector2.ZERO  # drawn this far from the model position, in cells

func setup(r: Dictionary, w) -> void:
	resident = r
	world = w
	display_dir = _quantise(r.facing)

static func _quantise(angle: float) -> float:
	var step := TAU / AnimDefs.DIRECTIONS
	return roundf(angle / step) * step

func frame_info() -> Array:
	var r := resident
	var anim: String = r.anim
	if not AnimDefs.ANIMS.has(anim): anim = "idle"
	var frame := 0
	if AnimDefs.ANIMS[anim].has("cycle"):
		frame = AnimDefs.frame_at_distance(anim, r.walk)
	else:
		frame = AnimDefs.frame_at(anim, r.at)
	return [anim, frame]

func refresh(time: float) -> void:
	var r := resident
	position = world.grid_to_screen(Vector2(r.x, r.y) + offset)
	display_dir = _quantise(r.facing)
	var info := frame_info()
	# What it is doing; too small to see from far away.
	var b: String = Residents.doing(world.village(), r)[0] if world.game.camera.zoom.x >= 0.8 and not r.task.get("type", "") in ["feast", "parade"] else ""
	if not world.game.show_doing and not b in ["schlaf", "frage"]: b = ""
	var f: Dictionary = Favors.of(world.village(), r.id)
	if not f.is_empty(): b = "anliegen_an" if f.taken else "anliegen"
	if world.game.photo != null: b = ""
	var item: String = r.get("item", "")
	var tool: String = r.task.get("tool", "") if not r.task.is_empty() else ""
	var winter: bool = world.season_w[3] > 0.5
	old = not r.has("walker") and Residents.old(world.village(), r)
	size = child_size(world.village(), r) if r.has("born") else 1.0
	var k := "%s|%d|%.2f|%s|%s|%s|%s|%s|%s|%.2f" % [info[0], info[1], display_dir, item, tool, b, selected, winter, old, size]
	visible = not r.get("trapped", false) and not r.get("hidden", false) and not (r.task.get("type", "") == "shelter" and int(r.task.step) == 1)
	if k != key:
		key = k
		bubble = b
		queue_redraw()

## Children grow a little every day.
static func child_size(v, r: Dictionary) -> float:
	return lerpf(0.56, 0.84, clampf((v.elapsed - float(r.born)) / 2880.0, 0.0, 1.0))

func _draw() -> void:
	var r := resident
	var info := frame_info()
	var anim: String = info[0]
	var extra := {}
	var item: String = r.get("item", "")
	if anim in ["cast", "fish_wait", "reel"]: item = ""
	if item != "": extra.item = item
	var t: Dictionary = r.task
	var tool: String = t.get("tool", "") if not t.is_empty() else ""
	if anim in ["walk", "carry_walk", "idle", "look"] and tool in ["axe", "pick", "shovel", "rod"] and item == "":
		extra.back_tool = tool
	if anim in ["draw_tool", "stow_tool"]: extra.tool = tool if tool != "" else "axe"
	if anim in ["pick", "pluck"]: extra.fill = float(t.get("passes", 0)) / 3.0
	if anim == "knead" and t.has("target"): extra.merge({"item": AnimDefs.WORK_ITEM.get(world.village().building_by_id(t.target).get("type", ""), "dough")})
	var pose := Rig.pose(anim, info[1], extra)
	if anim in ["saw", "knead", "stir", "pour", "bees", "serve"]: pose.prop = anim
	if world.season_w[3] > 0.5: pose.scarf = true
	if item == "lantern": Rig.lantern(pose)
	if old: Rig.age(pose, anim)
	if size < 1.0: pose.kid = true
	if selected:
		draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.5))
		draw_arc(Vector2.ZERO, 15.0, 0, TAU, 28, Color(1, 0.95, 0.6, 0.9), 2.0, true)
		draw_set_transform(Vector2.ZERO)
	rig.draw(self, pose, display_dir, AnimDefs.WORLD_SCALE * size, int(r.variant))
	if bubble == "anliegen": Icons.draw_icon(self, bubble, Rect2(-15, -104, 30, 30))
	elif bubble != "":
		var at := Vector2(0, -80)
		draw_circle(at, 10.5, Color("fff4d9"))
		draw_arc(at, 10.5, 0, TAU, 20, Color("4b2f1e"), 1.2, true)
		Icons.draw_icon(self, bubble, Rect2(at - Vector2(7.5, 7.5), Vector2(15, 15)))
