extends RefCounted
## Procedural 2D skeleton for the Mooswinkel woodlings.
##
## A small joint hierarchy (feet, hips, pelvis, torso, shoulders, elbows,
## hands, neck, head) lives in a local 3D frame: x = the character's right,
## y = forward, z = up. Each frame is projected into the isometric view
## (ground plane squashed 2:1, like the buildings) for the current facing
## angle, and body parts are drawn back-to-front by depth.
##
## The body parts are painted pictures (assets/painted/waldling, one sheet per
## outfit, tools/waldling_teile.py) laid along the bones. Head, body and boots
## exist in five views facing left and are mirrored for the right; the skeleton
## itself is never mirrored, so the axe stays in the right hand.
##
## Poses are authored as discrete frames (see pose()); the timing of these
## frames is defined in anim_defs.gd.

const AnimDefs = preload("res://scripts/anim/anim_defs.gd")

const ISO := 0.5
const OUTLINE := Color("4b2f1e")
const PIV_Z := 10.0
const HIP_W := 2.5
const THIGH := 4.4
const SHIN := 4.2
const ANKLE_Z := 1.5
const UPPER_ARM := 3.8
const FOREARM := 4.0
const SHOULDER := Vector3(5.2, 0.0, 10.0)
const TOOLS: Texture2D = preload("res://assets/painted/waldling/werkzeug.png")
# Column in the sheet of tools and length from the end of the grip to the top;
# the tools after the trowel lie on their side, their size is the width.
const TOOL_ART := {"axe": [0, 16.0], "pick": [1, 16.0], "hammer": [2, 9.0], "sickle": [3, 10.0], "ladle": [4, 11.5], "trowel": [5, 8.0],
	"can": [6, 9.5], "smoker": [7, 7.0], "saw": [8, 13.0], "shovel": [9, 17.0], "rod": [10, 20.6], "pointer": [11, 12.0]}
const TOOL_LEN := {"shovel": 13.0, "pointer": 10.0, "rod": 19.0, "axe": 12.5, "pick": 12.5, "sickle": 6.0, "can": 4.0, "saw": 11.0, "ladle": 10.0, "smoker": 4.0, "hammer": 8.0, "trowel": 6.0}

## Clothes of the ordinary woodlings (sheets 0 to 4); the specialists have
## painted costumes of their own (sheets from 5, "palette" in SPECIALISTS).
const OUTFITS := 19
const PALETTES := [
	{"cloak": Color("7f9c3d"), "cap": Color("8b5a2e"), "hair": Color("b4652d"), "tunic": Color("cfae66")},
	{"cloak": Color("4f8f85"), "cap": Color("7b4c29"), "hair": Color("8d4c27"), "tunic": Color("d8bd7d")},
	{"cloak": Color("c47b33"), "cap": Color("704427"), "hair": Color("cf913d"), "tunic": Color("d6b878")},
	{"cloak": Color("9c5560"), "cap": Color("8a5934"), "hair": Color("6c3e22"), "tunic": Color("cdb07a")},
	{"cloak": Color("6c8f3a"), "cap": Color("94603a"), "hair": Color("a05a2c"), "tunic": Color("c9a35d")},
]

# Sheet of painted parts: 8 picture pixels per rig unit, a part stands 8 pixels
# above the lower edge of its cell.
const SHEET_SCALE := 8.0
const BODY_HEIGHT := 14.6  # rig units from the hem to the collar
enum {FOREARM_PART = 5, SLEEVE_PART, LEG_PART}
static var sheets := {}
static var grey_heads := {}
static var lantern_art: Texture2D

# Per-draw state.
var sheet: Texture2D
var base := Transform2D.IDENTITY  # transform of the canvas when draw() is called
var f := Vector2(0, 1)
var r := Vector2(-1, 0)
var s := 1.0
var outfit := 0
var pd: Dictionary = {}
var ci: CanvasItem

# ---------------------------------------------------------------- pose data

static func base_pose() -> Dictionary:
	return {
		"bz": 0.0, "sway": 0.0, "lean": 0.0, "twist": 0.0, "hy": 0.0, "hp": 0.0,
		"fl": Vector3(-HIP_W, 0.4, 0.0), "fr": Vector3(HIP_W, -0.2, 0.0),
		"hl": Vector3(-5.9, 0.9, 3.2), "hr": Vector3(5.9, 0.9, 3.2),
		"tool": "", "td": Vector3(0, 0, -1), "item": "", "ia": Vector3(0, 5.5, 5.0),
		"blink": false, "mouth": 0, "sit": false, "back_tool": "", "fill": 0.0,
	}

## Pose for animation `anim` at frame `k`. `u` is the fractional cycle used
## by distance-driven animations (k / frames when quantised).
static func pose(anim: String, k: int, extra := {}) -> Dictionary:
	var p := base_pose()
	match anim:
		"walk", "carry_walk":
			var frames := AnimDefs.frame_count(anim)
			_walk(p, float(k) / frames, anim == "carry_walk")
		"idle":
			var breath := sin(float(k) / 8.0 * TAU)
			p.bz = 0.22 * breath
			p.hl = Vector3(-5.9, 0.9 + 0.2 * breath, 3.2 + 0.15 * breath)
			p.hr = Vector3(5.9, 0.9 - 0.2 * breath, 3.2 + 0.15 * breath)
			p.blink = k == 6
			p.hp = 0.04 * breath
		"look":
			var yaw: float = [0.0, 0.35, 0.65, 0.35, 0.0, -0.35, -0.65, -0.35][k]
			p.hy = yaw
			p.twist = yaw * 0.18
			p.hp = -0.06
			p.hl = Vector3(-5.6, 1.6, 4.0)
			p.hr = Vector3(5.6, 1.6, 4.0)
		"dance":
			_dance(p, k)
		"clap":
			var apart := 6.0 if k % 2 == 0 else 0.7
			p.hl = Vector3(-apart, 6.4, 8.6)
			p.hr = Vector3(apart, 6.4, 8.6)
			p.bz = 0.8 if k % 4 < 2 else -0.3
			p.sway = 0.5 * sin(k / 8.0 * TAU)
			p.mouth = 1
		"rest":
			_sit(p, k)
		"sit":  # awake: at the table, listening
			_sit(p, k)
			p.blink = k == 6
			p.hp = 0.0
			p.hy = [0.0, 0.2, 0.35, 0.2, 0.0, -0.2, -0.3, -0.15][k]
		"carry_idle":
			_carry_arms(p, sin(float(k) / 4.0 * TAU) * 0.2)
		"draw_tool", "stow_tool":
			_draw_tool(p, k if anim == "draw_tool" else 3 - k, extra.get("tool", "axe"))
		"chop":
			_swing(p, k, "axe", 13.5)
		"mine":
			_swing(p, k, "pick", 7.5)
		"sow":
			_sow(p, k)
		"water":
			_water(p, k)
		"hew":
			_hew(p, k)
		"dig":
			_dig(p, k)
		"forge":
			_forge(p, k)
		"teach":
			_teach(p, k)
		"reap":
			_reap(p, k)
		"pick":
			_pick(p, k)
		"pluck":
			_pluck(p, k)
		"pickup":
			_lift(p, k, false)
		"putdown":
			_lift(p, 5 - k, true)
		"saw":
			_saw(p, k)
		"pour":
			_pour(p, k)
		"knead":
			_knead(p, k)
		"shear":
			_shear(p, k)
		"milk":
			_milk(p, k)
		"weave":
			_weave(p, k)
		"throw":
			_throw(p, k)
		"press":
			_press(p, k)
		"stoke":
			_dig(p, k)
		"hang":
			_hang(p, k)
		"stir":
			_stir(p, k)
		"bees":
			_bees(p, k)
		"serve":
			_serve(p, k)
		"plant":
			_plant(p, k)
		"cast":
			_cast(p, k)
		"fish_wait":
			_fish_wait(p, k)
		"reel":
			_reel(p, k)
	for key in extra:
		if key in ["item", "back_tool", "fill"]: p[key] = extra[key]
	if anim in ["carry_walk", "carry_idle"] and p.item == "": p.item = "logs"
	if anim in ["pickup", "putdown"]:
		# The carried load exists only on the carried side of the event frame.
		var has_item: bool = (k >= 3) if anim == "pickup" else (k < 3)
		if not has_item: p.item = ""
	return p

## Grey hair, a slight stoop and, with a free hand, a stick to lean on.
static func age(p: Dictionary, anim: String) -> void:
	p.grey = true
	if not anim in ["walk", "idle", "look"] or p.item != "" or p.tool != "": return
	p.lean = float(p.lean) + 0.1
	p.back_tool = ""
	p.tool = "cane"
	p.hr = Vector3(8.2, 3.6 + float(p.hr.y) * 0.3, 3.4)

## A paper lantern on a stick, held up in front.
static func lantern(p: Dictionary) -> void:
	p.back_tool = ""
	p.tool = "lantern"
	p.hr = Vector3(8.6, 5.6, 9.4)

## Hopping from one foot to the other, the arms swing up in turn.
static func _dance(p: Dictionary, k: int) -> void:
	var u := k / 8.0 * TAU
	var side := sin(u)
	p.sway = 2.4 * side
	p.twist = 0.45 * side
	p.bz = 2.4 * absf(side) - 0.6
	p.fl = Vector3(-HIP_W - 0.8 + 1.6 * minf(0.0, side), 0.8 + 2.0 * maxf(0.0, side), 4.4 * maxf(0.0, side) + maxf(0.0, p.bz) * 0.4)
	p.fr = Vector3(HIP_W + 0.8 + 1.6 * maxf(0.0, side), 0.8 + 2.0 * maxf(0.0, -side), 4.4 * maxf(0.0, -side) + maxf(0.0, p.bz) * 0.4)
	p.hl = Vector3(-10.5, 2.4, 9.5 + 6.0 * side)
	p.hr = Vector3(10.5, 2.4, 9.5 - 6.0 * side)
	p.hp = 0.12 * side
	p.mouth = 1

static func _walk(p: Dictionary, u: float, carry: bool) -> void:
	var cycle: float = AnimDefs.ANIMS["carry_walk" if carry else "walk"].cycle
	var stride := cycle * 0.5
	var lift := 2.6 if not carry else 2.0
	p.fl = _foot(u, stride, lift, -HIP_W)
	p.fr = _foot(fmod(u + 0.5, 1.0), stride, lift, HIP_W)
	# Lowest at double support (feet apart), highest when legs pass.
	p.bz = 0.55 * (0.5 - 0.5 * cos(u * TAU * 2.0)) - 0.35
	p.sway = -0.45 * sin(u * TAU)
	p.lean = 0.07 if not carry else 0.02
	p.twist = 0.10 * cos(u * TAU)
	p.hp = 0.03 * cos(u * TAU * 2.0)
	if carry:
		_carry_arms(p, 0.25 * sin(u * TAU * 2.0))
	else:
		var swing := cos(u * TAU)
		# Right arm swings forward with the left foot.
		p.hr = Vector3(5.6, 3.4 * swing, 3.6 + 0.9 * maxf(swing, 0.0))
		p.hl = Vector3(-5.6, -3.4 * swing, 3.6 + 0.9 * maxf(-swing, 0.0))

## Stance: the foot moves back linearly at exactly body speed (planted on the
## ground). Swing: eased forward arc with lift.
static func _foot(q: float, stride: float, lift: float, side: float) -> Vector3:
	if q < 0.5:
		return Vector3(side, stride * 0.5 - (q / 0.5) * stride, 0.0)
	var w := (q - 0.5) / 0.5
	var e := w * w * (3.0 - 2.0 * w)
	return Vector3(side, -stride * 0.5 + stride * e, lift * sin(PI * w))

static func _carry_arms(p: Dictionary, bob: float) -> void:
	p.hl = Vector3(-3.4, 5.4, 6.6 + bob)
	p.hr = Vector3(3.4, 5.4, 6.6 + bob)
	p.ia = Vector3(0, 6.6, 7.4 + bob)

static func _sit(p: Dictionary, k: int) -> void:
	var breath := sin(float(k) / 8.0 * TAU)
	p.sit = true
	p.bz = -6.2
	p.fl = Vector3(-3.0, 6.2, 0.0)
	p.fr = Vector3(3.0, 6.6, 0.0)
	p.lean = -0.12 + 0.02 * breath
	p.hl = Vector3(-3.4, 6.0, 1.6)
	p.hr = Vector3(3.4, 6.2, 1.6)
	p.hp = 0.12 + 0.03 * breath
	p.blink = k >= 4

static func _draw_tool(p: Dictionary, k: int, tool: String) -> void:
	# 0 hand reaches over the shoulder, 1 grips, 2 tool comes forward, 3 ready.
	var keys := [
		[Vector3(4.2, -2.5, 12.0), Vector3(0, -0.3, 1), ""],
		[Vector3(3.0, -3.0, 13.5), Vector3(0.2, -0.6, 0.8), tool],
		[Vector3(4.8, 2.0, 9.0), Vector3(0.1, 0.7, 0.7), tool],
		[Vector3(3.2, 5.0, 4.5), Vector3(0, 0.95, -0.25), tool],
	]
	var key: Array = keys[clampi(k, 0, 3)]
	p.hr = key[0]
	p.td = key[1].normalized()
	p.tool = key[2]
	if p.tool == "": p.back_tool = tool
	if k >= 3 and tool in ["axe", "pick", "shovel"]: p.hl = key[0] - p.td * 3.4
	p.lean = 0.05

## Overhead two-handed swing (axe on a trunk, pick on a rock). Grip in torso
## frame, handle angle theta measured from straight up towards forward.
static func _swing(p: Dictionary, k: int, tool: String, strike_z: float) -> void:
	var low := strike_z - 13.5
	var keys := [
		# grip, theta (deg), lean, twist, bz
		[Vector3(1.0, 5.2, 3.0 + low * 0.5), 100.0, 0.06, 0.0, 0.0],
		[Vector3(1.6, 3.0, 7.5), 35.0, -0.04, 0.10, 0.1],
		[Vector3(1.9, 0.8, 12.6), -30.0, -0.14, 0.18, 0.25],
		[Vector3(1.9, -0.6, 13.8), -62.0, -0.20, 0.22, 0.35],
		[Vector3(1.3, 4.2, 10.0), 40.0, 0.10, 0.08, 0.0],
		[Vector3(0.9, 7.0, 3.8 + low * 0.55), 96.0 + absf(low) * 2.0, 0.26 + absf(low) * 0.02, 0.0, -0.7],
		[Vector3(0.9, 6.3, 4.4 + low * 0.5), 88.0 + absf(low) * 2.0, 0.20, 0.0, -0.4],
		[Vector3(1.0, 5.6, 3.4 + low * 0.5), 98.0, 0.10, 0.0, -0.1],
	]
	var key: Array = keys[k]
	var th := deg_to_rad(key[1])
	p.hr = key[0]
	p.td = Vector3(0, sin(th), cos(th))
	p.hl = key[0] - p.td * 3.4
	p.tool = tool
	p.lean = key[2]
	p.twist = key[3]
	p.bz = key[4]
	p.fl = Vector3(-HIP_W - 0.6, 2.2, 0)
	p.fr = Vector3(HIP_W + 0.6, -1.6, 0)
	p.hp = 0.10 if k >= 4 else -0.08
	p.blink = k == 5

## Miner: the pick comes round from the right at chest height, as in a low
## gallery, instead of over the head.
static func _hew(p: Dictionary, k: int) -> void:
	var keys := [
		# grip, handle, lean, twist
		[Vector3(1.0, 5.2, 5.5), Vector3(0, 0.95, 0.3), 0.06, 0.0],
		[Vector3(3.4, 3.6, 7.0), Vector3(0.6, 0.4, 0.7), -0.02, -0.2],
		[Vector3(4.8, 1.4, 8.6), Vector3(0.85, -0.3, 0.45), -0.08, -0.35],
		[Vector3(5.0, 0.6, 9.0), Vector3(0.8, -0.5, 0.35), -0.10, -0.4],
		[Vector3(3.2, 5.0, 7.6), Vector3(0.5, 0.85, 0.1), 0.08, -0.05],
		[Vector3(1.2, 6.6, 6.0), Vector3(-0.1, 1.0, -0.05), 0.22, 0.2],
		[Vector3(1.4, 6.0, 6.0), Vector3(0, 1, 0), 0.16, 0.15],
		[Vector3(1.0, 5.4, 5.6), Vector3(0, 0.97, 0.2), 0.10, 0.05],
	]
	var key: Array = keys[k]
	p.tool = "pick"
	p.hr = key[0]
	p.td = key[1].normalized()
	p.hl = p.hr - p.td * 3.2
	p.lean = key[2]
	p.twist = key[3]
	p.bz = -0.9
	p.fl = Vector3(-HIP_W - 0.9, 2.6, 0)
	p.fr = Vector3(HIP_W + 0.9, -1.8, 0)
	p.hp = 0.06
	p.blink = k == 5

## Clay and sand: push the shovel in, lever, lift and throw to the side.
static func _dig(p: Dictionary, k: int) -> void:
	var keys := [
		[Vector3(2.2, 4.0, 6.4), Vector3(-0.05, 0.50, -0.86), 0.12, 0.0, 0.0],
		[Vector3(2.0, 4.6, 5.4), Vector3(-0.05, 0.50, -0.86), 0.24, 0.0, -0.4],
		[Vector3(2.0, 5.0, 4.2), Vector3(-0.05, 0.50, -0.86), 0.32, 0.0, -0.9],
		[Vector3(1.8, 3.0, 4.0), Vector3(0, 0.82, -0.57), 0.28, 0.0, -0.8],
		[Vector3(2.0, 2.8, 5.0), Vector3(-0.1, 0.97, -0.1), 0.10, 0.05, 0.0],
		[Vector3(3.0, 2.6, 7.0), Vector3(-0.65, 0.70, 0.30), -0.02, 0.35, 0.2],
		[Vector3(2.6, 3.2, 6.8), Vector3(-0.25, 0.90, -0.30), 0.04, 0.12, 0.0],
		[Vector3(2.3, 3.8, 6.6), Vector3(-0.1, 0.65, -0.75), 0.08, 0.0, 0.0],
	]
	var key: Array = keys[k]
	p.tool = "shovel"
	p.hr = key[0]
	p.td = key[1].normalized()
	p.hl = p.hr + p.td * 4.6 + Vector3(-0.6, 0, 0)
	p.lean = key[2]
	p.twist = key[3]
	p.bz = key[4]
	p.fl = Vector3(-HIP_W - 0.4, 2.4, 0)
	p.fr = Vector3(HIP_W + 0.4, -1.4, 0)
	p.hp = 0.15

## Smith: the left hand holds the glowing iron on the anvil, the hammer falls
## and bounces once.
static func _forge(p: Dictionary, k: int) -> void:
	var keys := [
		# hand, handle direction, lean
		[Vector3(2.8, 3.2, 9.6), Vector3(-0.1, 0.9, -0.3), 0.10],
		[Vector3(3.6, 2.0, 11.5), Vector3(0, 0.5, 0.85), 0.04],
		[Vector3(4.0, 0.8, 13.0), Vector3(0, -0.2, 0.98), -0.04],
		[Vector3(4.0, 0.2, 13.4), Vector3(0, -0.45, 0.89), -0.06],
		[Vector3(3.4, 2.6, 11.8), Vector3(-0.1, 0.9, 0.4), 0.10],
		[Vector3(2.8, 3.0, 10.0), Vector3(-0.16, 0.85, -0.49), 0.18],
		[Vector3(2.9, 3.0, 10.6), Vector3(-0.14, 0.9, -0.25), 0.14],
		[Vector3(2.8, 3.1, 10.2), Vector3(-0.15, 0.88, -0.42), 0.16],
	]
	var key: Array = keys[k]
	p.tool = "hammer"
	p.hr = key[0]
	p.td = key[1].normalized()
	# The left hand holds the iron on the anvil with tongs.
	p.hl = Vector3(-2.4, 6.4, 7.4)
	p.lean = key[2]
	p.twist = -0.08 if k in [2, 3] else 0.04
	p.fl = Vector3(-HIP_W - 0.5, 1.6, 0)
	p.fr = Vector3(HIP_W + 0.5, -1.6, 0)
	p.hp = 0.2
	p.blink = k == 5
	p.stand = ["amboss", Vector3(0.6, 9.6, 0), 10.5]

## Teacher and scholar: read in the open book, look up and point.
static func _teach(p: Dictionary, k: int) -> void:
	var keys := [
		# pointing hand, pointer, head turn, nod
		[Vector3(3.8, 3.6, 5.0), Vector3(0.15, 0.35, 0.93), 0.0, 0.22],
		[Vector3(3.8, 3.6, 5.2), Vector3(0.15, 0.35, 0.93), -0.08, 0.24],
		[Vector3(4.0, 4.0, 6.0), Vector3(0.2, 0.45, 0.87), 0.1, 0.1],
		[Vector3(4.6, 4.6, 8.0), Vector3(0.4, 0.75, 0.5), 0.3, -0.06],
		[Vector3(5.0, 5.0, 9.0), Vector3(0.5, 0.85, 0.2), 0.45, -0.1],
		[Vector3(5.0, 5.0, 9.5), Vector3(0.35, 0.9, 0.3), 0.45, -0.08],
		[Vector3(4.6, 4.6, 7.6), Vector3(0.3, 0.6, 0.7), 0.2, 0.05],
		[Vector3(4.0, 4.0, 5.6), Vector3(0.2, 0.4, 0.9), 0.0, 0.18],
	]
	var key: Array = keys[k]
	p.tool = "pointer"
	p.hr = key[0]
	p.td = key[1].normalized()
	p.hy = key[2]
	p.hp = key[3]
	p.hl = Vector3(-2.6, 5.2, 4.6)
	p.item = "book"
	p.ia = Vector3(-1.6, 6.4, 6.0)
	p.lean = 0.04

static func _sow(p: Dictionary, k: int) -> void:
	p.item = "seedbag"
	p.hl = Vector3(-3.8, 3.6, 4.6)
	p.ia = Vector3(-3.0, 4.6, 4.6)
	var keys := [
		Vector3(-1.6, 4.4, 5.6), Vector3(-2.2, 4.4, 5.2), Vector3(-1.6, 4.6, 5.8),
		Vector3(2.6, 6.0, 7.0), Vector3(6.0, 7.2, 6.4), Vector3(8.0, 5.8, 5.2),
		Vector3(6.6, 3.0, 4.2), Vector3(3.2, 2.0, 4.0),
	]
	p.hr = keys[k]
	p.twist = [0.10, 0.12, 0.10, -0.05, -0.18, -0.24, -0.12, 0.02][k]
	p.lean = 0.10
	p.fl = Vector3(-HIP_W, 1.6, 0)
	p.fr = Vector3(HIP_W, -1.0, 0)
	p.hp = 0.12

static func _water(p: Dictionary, k: int) -> void:
	var tilt: float = [0.0, 0.25, 0.7, 0.95, 0.95, 0.9, 0.5, 0.15][k]
	p.tool = "can"
	p.hr = Vector3(3.2, 5.8 + tilt, 6.0 - tilt * 0.6)
	p.td = Vector3(0, cos(1.2 - tilt), -sin(1.2 - tilt) * 0.2).normalized()
	p.td = Vector3(0.0, 1.0, -tilt * 0.9).normalized()
	p.hl = Vector3(-2.0, 5.4, 7.0)
	p.lean = 0.10 + tilt * 0.10
	p.hp = 0.15

static func _reap(p: Dictionary, k: int) -> void:
	# Bend down; the left hand gathers stalks, the sickle sweeps right->left.
	var keys := [
		[Vector3(-2.0, 7.0, 1.0), Vector3(6.5, 4.5, 1.0), Vector3(1, 0.6, 0)],
		[Vector3(-1.0, 7.6, 0.4), Vector3(7.2, 5.5, 0.8), Vector3(0.8, 0.8, 0)],
		[Vector3(-0.4, 8.0, 0.0), Vector3(7.8, 6.0, 1.2), Vector3(0.6, 1.0, 0.2)],
		[Vector3(-0.4, 8.0, 0.0), Vector3(8.2, 4.8, 2.0), Vector3(0.9, 0.5, 0.3)],
		[Vector3(-0.4, 8.0, 0.0), Vector3(3.5, 8.2, 0.4), Vector3(-0.3, 1.0, 0)],
		[Vector3(-0.8, 7.8, 0.2), Vector3(-1.6, 8.0, 0.2), Vector3(-1.0, 0.4, 0)],
		[Vector3(-2.8, 6.0, 2.4), Vector3(1.0, 6.6, 1.4), Vector3(-0.4, 0.9, 0)],
		[Vector3(-3.6, 4.6, 3.4), Vector3(4.8, 5.0, 1.6), Vector3(0.7, 0.7, 0)],
	]
	var key: Array = keys[k]
	p.hl = key[0]
	p.hr = key[1]
	p.td = key[2].normalized()
	p.tool = "sickle"
	p.lean = 0.62
	p.bz = -2.6
	p.twist = [0.20, 0.24, 0.28, 0.30, 0.05, -0.18, -0.08, 0.10][k]
	p.fl = Vector3(-HIP_W - 1.0, 2.6, 0)
	p.fr = Vector3(HIP_W + 1.0, -1.4, 0)
	p.hp = -0.25

static func _pick(p: Dictionary, k: int) -> void:
	# Basket on the left arm; right hand plucks from the bush and drops in.
	p.item = "basket"
	p.hl = Vector3(-4.6, 3.4, 5.4)
	p.ia = Vector3(-4.8, 4.6, 4.2)
	var keys := [
		Vector3(4.0, 5.0, 5.0), Vector3(4.6, 8.0, 6.2), Vector3(4.2, 10.0, 6.6),
		Vector3(4.0, 10.4, 6.0), Vector3(3.6, 8.6, 6.6), Vector3(0.0, 6.4, 6.8),
		Vector3(-2.6, 5.0, 5.8), Vector3(1.0, 4.6, 5.0),
	]
	p.hr = keys[k]
	p.lean = [0.08, 0.16, 0.24, 0.26, 0.20, 0.10, 0.06, 0.06][k]
	p.twist = [0.0, 0.05, 0.10, 0.10, 0.05, -0.08, -0.16, -0.05][k]
	p.hp = 0.15
	p.fl = Vector3(-HIP_W, 1.6, 0)
	p.fr = Vector3(HIP_W, -0.6, 0)

## Fruit tree: a long picking pole with a little basket on top is pushed up
## into the crown, jiggled until the fruit drops in, and lowered again.
static func _pluck(p: Dictionary, k: int) -> void:
	var up: float = [0.0, 0.45, 0.85, 1.0, 1.0, 0.7, 0.3, 0.0][k]
	var jiggle: float = [0.0, 0.0, 0.0, 0.6, -0.6, 0.0, 0.0, 0.0][k]
	p.tool = "picker"
	p.td = Vector3(0.06 + 0.05 * jiggle, 0.30, 1.0).normalized()
	p.hr = Vector3(2.4, 3.4, 8.2 + 4.6 * up)
	p.hl = p.hr - p.td * 4.4 + Vector3(-1.6, 0.4, 0)
	p.bz = 0.6 * up             # on tiptoe at the top
	p.hp = -0.34 * up
	p.lean = -0.08 * up
	p.twist = 0.12 + 0.05 * jiggle
	p.fl = Vector3(-HIP_W, 1.4, 0.3 * up)
	p.fr = Vector3(HIP_W, -0.6, 0.3 * up)

static func _lift(p: Dictionary, k: int, placing: bool) -> void:
	# 0 stand, 1-2 bend down, 3 grip/release on the ground, 4-5 rise.
	var bend: float = [0.0, 0.35, 0.62, 0.70, 0.40, 0.08][k]
	p.lean = bend * 0.95
	p.bz = -bend * 3.6
	p.fl = Vector3(-HIP_W - 0.4, 1.8, 0)
	p.fr = Vector3(HIP_W + 0.4, -0.6, 0)
	if k <= 3:
		var down: float = bend / 0.70
		p.hl = Vector3(-3.4, lerpf(1.0, 6.6, down), lerpf(3.2, -1.6, down))
		p.hr = Vector3(3.4, lerpf(1.0, 6.6, down), lerpf(3.2, -1.6, down))
		p.ia = Vector3(0, lerpf(6.6, 7.6, down), lerpf(7.4, -1.0, down))
	else:
		var up := (k - 3) / 2.0
		p.hl = Vector3(-3.4, lerpf(6.6, 5.4, up), lerpf(-1.6, 6.6, up))
		p.hr = Vector3(3.4, lerpf(6.6, 5.4, up), lerpf(-1.6, 6.6, up))
		p.ia = Vector3(0, lerpf(7.6, 6.6, up), lerpf(-1.0, 7.4, up))
	p.hp = -0.2 * bend
	if placing: p.blink = false

static func _saw(p: Dictionary, k: int) -> void:
	# Two-handed bow saw pushed and pulled across a log in front.
	var push := sin(float(k) / 8.0 * TAU)
	p.tool = "saw"
	p.hr = Vector3(1.6, 5.0 + push * 2.6, 3.2)
	p.hl = Vector3(-1.2, 4.4 + push * 2.6, 3.6)
	p.td = Vector3(0, 1, -0.12).normalized()
	p.lean = 0.24 + push * 0.06
	p.twist = push * 0.05
	p.fl = Vector3(-HIP_W - 0.5, 2.2, 0)
	p.fr = Vector3(HIP_W + 0.5, -1.4, 0)
	p.hp = 0.2

static func _pour(p: Dictionary, k: int) -> void:
	# Lift a grain sack to the hopper and pour it.
	var keys := [
		[Vector3(-3.2, 5.6, 0.6), Vector3(3.2, 5.6, 0.6), Vector3(0, 6.6, 0.4), 0.50, -2.4],
		[Vector3(-3.4, 5.4, 3.4), Vector3(3.4, 5.4, 3.4), Vector3(0, 6.4, 3.6), 0.30, -1.2],
		[Vector3(-3.4, 5.0, 7.0), Vector3(3.4, 5.0, 7.0), Vector3(0, 6.2, 7.6), 0.06, 0.0],
		[Vector3(-3.2, 5.6, 11.0), Vector3(3.2, 5.6, 11.0), Vector3(0, 6.6, 12.0), -0.06, 0.3],
		[Vector3(-3.0, 7.0, 12.0), Vector3(3.0, 7.0, 12.0), Vector3(0, 8.2, 12.6), 0.02, 0.3],
		[Vector3(-3.0, 7.2, 11.4), Vector3(3.0, 7.2, 11.4), Vector3(0, 8.4, 11.8), 0.04, 0.2],
		[Vector3(-3.4, 5.6, 7.0), Vector3(3.4, 5.6, 7.0), Vector3(0, 6.4, 7.4), 0.10, 0.0],
		[Vector3(-3.4, 5.4, 3.0), Vector3(3.4, 5.4, 3.0), Vector3(0, 6.4, 3.2), 0.30, -1.2],
	]
	var key: Array = keys[k]
	p.hl = key[0]
	p.hr = key[1]
	p.ia = key[2]
	p.lean = key[3]
	p.bz = key[4]
	p.item = "sack_empty" if k == 5 else "sack"
	p.hp = -0.15 if k in [3, 4, 5] else 0.1

static func _knead(p: Dictionary, k: int) -> void:
	var press := 0.5 - 0.5 * cos(float(k) / 8.0 * TAU * 2.0)
	p.hl = Vector3(-2.0, 6.0 + press * 1.4, 4.0 - press * 1.6)
	p.hr = Vector3(2.0, 6.0 + press * 1.4, 4.0 - press * 1.6)
	p.lean = 0.18 + press * 0.12
	p.bz = -press * 0.5
	p.item = "dough"
	p.ia = Vector3(0, 7.4, 1.6)
	p.hp = 0.25

## Bent over the sheep: the left hand holds the fleece, the shears snip along.
static func _shear(p: Dictionary, k: int) -> void:
	var along := float(k) / 8.0
	p.tool = "shears"
	p.fill = [1.0, 0.6, 0.0, 0.5, 1.0, 0.6, 0.0, 0.5][k]
	p.hr = Vector3(4.0 - along * 5.0, 7.4, 3.2)
	p.td = Vector3(-0.8, 0.5, -0.2).normalized()
	p.hl = Vector3(-3.2, 7.6, 3.4)
	p.lean = 0.30
	p.bz = -0.8
	p.hp = 0.3

## Crouching at the pail, the hands pull in turn.
static func _milk(p: Dictionary, k: int) -> void:
	var pull := 0.5 + 0.5 * sin(float(k) / 8.0 * TAU * 2.0)
	p.tool = "pail"
	p.hl = Vector3(-1.5, 7.0, 4.4 - pull * 1.6)
	p.hr = Vector3(1.5, 7.0, 2.8 + pull * 1.6)
	p.td = Vector3(0, 1, 0)
	p.lean = 0.26
	p.bz = -2.6
	p.hp = 0.3

## At the loom: the shuttle flies from hand to hand through the threads.
static func _weave(p: Dictionary, k: int) -> void:
	var a := float(k) / 8.0 * TAU
	p.tool = "loom"
	p.td = Vector3(0, 1, 0)
	p.hl = Vector3(-3.4 + cos(a) * 1.6, 7.0, 5.4 + absf(sin(a)) * 0.8)
	p.hr = Vector3(3.4 + cos(a) * 1.6, 7.0, 5.4 + absf(sin(a)) * 0.8)
	p.fill = 0.5 + 0.5 * cos(a)
	p.twist = cos(a) * 0.08
	p.lean = 0.10
	p.hp = 0.2

## At the wheel: both hands draw the clay upwards.
static func _throw(p: Dictionary, k: int) -> void:
	var up := 0.5 - 0.5 * cos(float(k) / 8.0 * TAU)
	p.tool = "wheel"
	p.td = Vector3(0, 1, 0)
	p.fill = float(k) / 8.0
	p.hl = Vector3(-2.2 + up * 0.5, 7.4, 3.6 + up * 1.8)
	p.hr = Vector3(2.2 - up * 0.5, 7.4, 3.6 + up * 1.8)
	p.item = "clay"
	p.ia = Vector3(0, 7.4, 4.2)
	p.lean = 0.24
	p.bz = -0.6
	p.hp = 0.3

## Fruit press: the whole weight goes onto the lever.
static func _press(p: Dictionary, k: int) -> void:
	var down: float = [0.0, 0.15, 0.45, 0.8, 1.0, 0.9, 0.5, 0.15][k]
	p.tool = "lever"
	p.td = Vector3(0, 1, 0)
	p.hl = Vector3(-1.3, 5.6, 9.0 - down * 5.0)
	p.hr = Vector3(1.3, 5.6, 9.0 - down * 5.0)
	p.lean = 0.04 + down * 0.26
	p.bz = -down * 1.6
	p.hp = 0.1 + down * 0.2

## Smokehouse: fish go up onto the rod, the empty hands come down again.
static func _hang(p: Dictionary, k: int) -> void:
	var lift: float = [0.0, 0.3, 0.65, 0.95, 1.0, 0.7, 0.35, 0.1][k]
	p.hl = Vector3(-2.0, 6.0, 4.0 + lift * 7.0)
	p.hr = Vector3(2.0, 6.0, 4.0 + lift * 7.0)
	if k < 5:
		p.item = "fish"
		p.ia = Vector3(0, 6.4, 4.6 + lift * 7.0)
	p.lean = 0.12 - lift * 0.2
	p.hp = 0.1 - lift * 0.4

static func _stir(p: Dictionary, k: int) -> void:
	var a := float(k) / 8.0 * TAU
	p.tool = "ladle"
	p.hr = Vector3(1.4 + cos(a) * 1.8, 6.0 + sin(a) * 1.4, 5.8)
	p.td = Vector3(cos(a) * 0.15, 0.35, -1.0).normalized()
	p.hl = Vector3(-4.6, 2.6, 4.4)
	p.lean = 0.14
	p.twist = cos(a) * 0.06
	p.hp = 0.25

static func _bees(p: Dictionary, k: int) -> void:
	# Smoker in the left hand, lifting a honeycomb frame with the right.
	var lift: float = [0.0, 0.25, 0.6, 0.95, 1.0, 0.8, 0.4, 0.1][k]
	p.tool = "smoker"
	p.hl = Vector3(-4.4, 4.0, 5.0 + lift * 1.0)
	p.td = Vector3(0, 0.4, 1).normalized()
	p.hr = Vector3(2.6, 6.0, 3.6 + lift * 7.0)
	p.item = "comb"
	p.ia = p.hr + Vector3(-0.6, 0.6, 1.6)
	p.lean = 0.18 - lift * 0.22
	p.hp = 0.1 - lift * 0.35

static func _serve(p: Dictionary, k: int) -> void:
	var a := float(k) / 8.0 * TAU
	p.hr = Vector3(2.4 + cos(a) * 2.0, 6.2 + sin(a) * 1.2, 3.4)
	p.hl = Vector3(-4.2, 4.6, 3.6)
	p.item = "cloth"
	p.ia = p.hr + Vector3(0, 0.4, -0.6)
	p.lean = 0.22
	p.hp = 0.2

## Fishing. The rod is held in the right hand; the line ends in a float on
## the water about half a cell ahead (local y ~ 24).
const BOBBER := Vector3(0.8, 25.0, 0.0)

static func _rod(p: Dictionary, grip: Vector3, angle_deg: float, line: bool) -> void:
	var th := deg_to_rad(angle_deg)
	p.tool = "rod"
	p.hr = grip
	p.td = Vector3(0.12, sin(th), cos(th)).normalized()
	p.hl = grip - p.td * 3.0 + Vector3(-0.6, 0, 0)
	p.line = line
	p.bobber = BOBBER
	p.fl = Vector3(-HIP_W, 1.4, 0)
	p.fr = Vector3(HIP_W, -1.0, 0)

static func _cast(p: Dictionary, k: int) -> void:
	# grip, rod angle from vertical (deg, + = forward), lean, twist
	var keys := [
		[Vector3(2.4, 5.0, 6.0), 55.0, 0.04, 0.0],
		[Vector3(2.8, 2.6, 9.0), 10.0, -0.04, 0.10],
		[Vector3(3.0, 0.4, 12.0), -35.0, -0.12, 0.18],
		[Vector3(3.0, -0.6, 12.6), -60.0, -0.16, 0.22],
		[Vector3(2.6, 3.6, 11.0), 20.0, 0.06, 0.06],
		[Vector3(2.4, 6.0, 8.2), 62.0, 0.16, 0.0],
		[Vector3(2.4, 5.6, 7.0), 58.0, 0.10, 0.0],
		[Vector3(2.4, 5.2, 6.4), 56.0, 0.06, 0.0],
	]
	var key: Array = keys[k]
	_rod(p, key[0], key[1], k >= 5)
	p.lean = key[2]
	p.twist = key[3]
	p.hp = 0.12 if k >= 4 else -0.05

static func _fish_wait(p: Dictionary, k: int) -> void:
	var bob := sin(float(k) / 8.0 * TAU)
	var twitch := 4.0 if k == 3 else 0.0
	_rod(p, Vector3(2.2, 4.6, 5.4 + bob * 0.2), 58.0 + twitch, true)
	p.bz = 0.15 * bob
	p.hp = 0.18
	p.blink = k == 6
	p.bob_dip = 0.8 if k == 3 else 0.0

static func _reel(p: Dictionary, k: int) -> void:
	# Rod rises, the left hand winds the reel, the fish comes out at frame 6.
	var angles := [55.0, 45.0, 38.0, 32.0, 26.0, 20.0, 12.0, 18.0]
	_rod(p, Vector3(2.2, 4.2 - k * 0.15, 6.0 + k * 0.5), angles[k], k < 6)
	var a := float(k) / 8.0 * TAU * 2.0
	p.hl = p.hr - p.td * 2.6 + Vector3(-1.2 + cos(a) * 0.9, 0, sin(a) * 0.9)
	p.lean = -0.04 * k
	p.hp = 0.1 - 0.04 * k
	p.hooked = k >= 6
	if k >= 4: p.bobber = BOBBER * (1.0 - (k - 3) * 0.18)

static func _plant(p: Dictionary, k: int) -> void:
	# Kneel-bend with a trowel, set the sapling.
	var bend: float = [0.2, 0.45, 0.62, 0.68, 0.68, 0.62, 0.45, 0.25][k]
	p.lean = bend
	p.bz = -bend * 3.8
	p.tool = "trowel"
	p.hr = Vector3(2.0, 6.0 + bend * 2.0, lerpf(3.0, -1.4, bend / 0.68) + (0.8 if k == 4 else 0.0))
	p.td = Vector3(0, 0.5, -1).normalized()
	p.hl = Vector3(-2.2, 6.2 + bend * 1.6, lerpf(3.2, -1.0, bend / 0.68))
	p.fl = Vector3(-HIP_W - 0.6, 2.4, 0)
	p.fr = Vector3(HIP_W + 0.6, -1.4, 0)
	p.hp = -0.2

# ------------------------------------------------------------- projection

func _setup(canvas: CanvasItem, facing: float, scale_value: float, palette: int, pose_data: Dictionary) -> void:
	ci = canvas
	f = Vector2(sin(facing), cos(facing))
	r = Vector2(-cos(facing), sin(facing))
	s = scale_value
	pd = pose_data
	outfit = posmod(palette, OUTFITS)
	if not sheets.has(outfit): sheets[outfit] = load("res://assets/painted/waldling/%d.png" % outfit)
	sheet = sheets[outfit]

func P(v: Vector3) -> Vector2:
	var g := r * v.x + f * v.y
	return Vector2(g.x, g.y * ISO - v.z) * s

func depth(v: Vector3) -> float:
	return (r * v.x + f * v.y).y

## Torso frame -> local frame (lean about x, twist about z, then pelvis).
func T(v: Vector3) -> Vector3:
	var l: float = pd.lean
	var y1 := v.y * cos(l) + v.z * sin(l)
	var z1 := -v.y * sin(l) + v.z * cos(l)
	var t: float = pd.twist
	var x2 := v.x * cos(t) - y1 * sin(t)
	var y2 := v.x * sin(t) + y1 * cos(t)
	return Vector3(x2 + pd.sway, y2, z1 + PIV_Z + pd.bz)

## Direction in torso frame -> local frame (no translation).
func TD(v: Vector3) -> Vector3:
	return T(v) - T(Vector3.ZERO)

static func ik(a: Vector3, target: Vector3, l1: float, l2: float, hint: Vector3) -> Vector3:
	var to := target - a
	var d := clampf(to.length(), 0.01, l1 + l2 - 0.02)
	var dir := to.normalized() if to.length() > 0.001 else Vector3(0, 0, -1)
	var along := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var h := sqrt(maxf(l1 * l1 - along * along, 0.0))
	var bend := hint - dir * hint.dot(dir)
	if bend.length() < 0.001: bend = Vector3(0, 1, 0)
	return a + dir * along + bend.normalized() * h

# ------------------------------------------------------------------ drawing

## Draws one woodling with its feet at `at`. Leaves the drawing transform there.
func draw(canvas: CanvasItem, pose_data: Dictionary, facing: float, scale_value := 1.0, palette := 0, at := Vector2.ZERO) -> void:
	_setup(canvas, facing, scale_value, palette, pose_data)
	base = Transform2D(0.0, at)
	ci.draw_set_transform_matrix(base)
	var parts: Array = []
	# Shadow first, always.
	_shadow()
	var pelvis := Vector3(pd.sway, 0, PIV_Z + pd.bz)
	# Legs: drawn before the tunic, far leg first.
	var legs: Array = []
	for side in [-1, 1]:
		var hip := pelvis + Vector3(side * HIP_W, 0, -1.0)
		var foot: Vector3 = pd.fl if side < 0 else pd.fr
		var ankle := foot + Vector3(0, 0, ANKLE_Z)
		var knee_hint := Vector3(side * 0.15, 1, 0.0) if not pd.sit else Vector3(side * 0.1, 0.2, 1)
		var knee := ik(hip, ankle, THIGH, SHIN, knee_hint)
		legs.append([depth(ankle), hip, knee, ankle, foot])
	legs.sort_custom(func(a, b): return a[0] < b[0])
	for leg in legs: _leg(leg[1], leg[2], leg[3], leg[4])
	# Upper arms come out from under the cloak, so they lie behind the body
	# unless the elbow is raised or held towards the viewer.
	for side in [-1, 1]:
		var sh := T(Vector3(side * 4.4, SHOULDER.y, SHOULDER.z - 0.6))
		var hand: Vector3 = T(pd.hl if side < 0 else pd.hr)
		var elbow := ik(sh, hand, UPPER_ARM, FOREARM, TD(Vector3(side * 0.9, -0.5, -0.4)))
		var dep := (depth(hand) + depth(elbow)) * 0.5
		parts.append([-0.1 if elbow.z < sh.z else dep, "sleeve", sh, elbow])
		parts.append([dep * 1.4 + (0.05 if side > 0 else 0.0), "arm", sh, elbow, hand, side])
	parts.append([0.0, "torso"])
	parts.append([6.0, "head"])
	if pd.get("scarf", false): parts.append([5.95, "scarf"])
	if pd.item != "":
		var ia := T(pd.ia)
		parts.append([depth(ia) * 1.3 + 0.3, "item", ia])
	if pd.has("stand"):
		parts.append([depth(pd.stand[1]) * 1.3 + 0.3, "stand"])
	if pd.back_tool != "":
		parts.append([depth(T(Vector3(0, -5, 6))) * 1.1, "back_tool"])
	parts.sort_custom(func(a, b): return a[0] < b[0])
	for part in parts:
		match part[1]:
			"torso": _torso()
			"head": _head()
			"sleeve": _bone(SLEEVE_PART, part[2], part[3], 8.0)
			"arm": _arm(part[3], part[4], part[5])
			"scarf": _scarf()
			"item": _item(part[2])
			"back_tool": _back_tool()
			"stand": _part(pd.stand[0], P(pd.stand[1]), pd.stand[2], 0.9)

## Column of the five views for a ground direction, and -1 if mirrored.
func _view(dir: Vector2) -> Vector2i:
	var angle := atan2(dir.x, dir.y)  # 0 towards the viewer, positive to the right
	return Vector2i(roundi(absf(angle) / PI * 4.0), -1 if angle > 0.01 else 1)

## Draws a cell of the sheet standing at `foot`, turned and stretched so that
## its upper end, `height` rig units above, points along `up`. `wide` mirrors
## the picture (negative) or narrows it when its plane is seen from the edge.
func _stand(cell: Rect2, foot: Vector2, up: Vector2, height: float, wide := 1.0, tex: Texture2D = null) -> void:
	var k := s / SHEET_SCALE
	ci.draw_set_transform_matrix(base * Transform2D(Vector2(-up.y, up.x).normalized() * k * wide, -up / height * k / s, foot))
	ci.draw_texture_rect_region(tex if tex else sheet, Rect2(-cell.size.x * 0.5, 8.0 - cell.size.y, cell.size.x, cell.size.y), cell)
	ci.draw_set_transform_matrix(base)

## Fan-triangulated fill: robust for thin or self-overlapping projections
## (an edge-on cape segment must never make the renderer reject a polygon).
func _fan(points: PackedVector2Array, color: Color) -> void:
	var cols := PackedColorArray([color, color, color])
	for i in range(1, points.size() - 1):
		ci.draw_primitive(PackedVector2Array([points[0], points[i], points[i + 1]]), cols, PackedVector2Array())

func _poly(points: PackedVector2Array, color: Color, outline := true, width := 0.9) -> void:
	_fan(points, color)
	if outline:
		var closed := points.duplicate()
		closed.append(points[0])
		ci.draw_polyline(closed, OUTLINE, width * s * 0.7, true)

func _ellipse(c: Vector2, rx: float, ry: float, n := 14) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(n):
		var a := float(i) / n * TAU
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts

func _shadow() -> void:
	var c := P(Vector3(pd.sway * 0.5, 0.5, 0))
	var size := 1.0 if not pd.sit else 1.15
	_fan(_ellipse(c, 7.4 * s * size, 3.5 * s * size, 20), Color(0.10, 0.16, 0.06, 0.30))

## Limb picture along a bone; its round ends reach `over` beyond both joints.
func _bone(column: int, from: Vector3, to: Vector3, length: float, over := 1.6) -> void:
	var a := P(to)
	var up := P(from) - a
	var more := up.normalized() * over * s
	_stand(Rect2(column * 96, 384, 96, 96), a - more, up + more * 2.0, length)

func _leg(hip: Vector3, knee: Vector3, ankle: Vector3, foot: Vector3) -> void:
	_bone(LEG_PART, hip, knee, 8.0)
	_bone(LEG_PART, knee, ankle + Vector3(0, 0, 1.5), 8.0)
	var view := _view(f)
	# The shaft follows the shin, half as much as it leans.
	var at := P(foot)
	_stand(Rect2(view.x * 96, 384, 96, 96), at, Vector2((P(knee) - P(ankle)).x * 0.25, -5.0 * s), 5.0, view.y)

func _torso() -> void:
	var view := _view(f)
	var bottom := P(T(Vector3(0, 0.3, -1.2)))
	var top := P(T(Vector3(0, 0.0, 12.4)))
	var up := top - bottom
	up = up.normalized() * maxf(up.length(), 10.0 * s)
	_stand(Rect2(view.x * 192, 192, 192, 192), bottom, up, BODY_HEIGHT, view.y)

## Knitted winter scarf around the neck with a hanging end.
func _scarf() -> void:
	var colors := [Color("b8473a"), Color("3f6f8f"), Color("d0a03a"), Color("6f8a3a"), Color("8f4a7a")]
	var c: Color = colors[outfit % colors.size()]
	var pts := PackedVector2Array()
	for i in range(12):
		var a := float(i) / 12.0 * TAU
		pts.append(P(T(Vector3(sin(a) * 4.6, cos(a) * 4.0, 11.8))))
	var center := P(T(Vector3(0, 0, 11.8)))
	for i in range(12):
		ci.draw_line(pts[i], pts[(i + 1) % 12], OUTLINE, 3.6 * s, true)
	for i in range(12):
		ci.draw_line(pts[i], pts[(i + 1) % 12], c, 2.6 * s, true)
	var end_a := T(Vector3(2.4, 3.8, 11.0))
	var end_b := T(Vector3(3.0, 4.6, 6.4))
	if depth(end_a) > depth(T(Vector3(0, 0, 11.8))) - 0.5:
		ci.draw_line(P(end_a), P(end_b), OUTLINE, 3.4 * s, true)
		ci.draw_line(P(end_a), P(end_b), c, 2.4 * s, true)
		ci.draw_line(P(end_b) + Vector2(-1.2, 0) * s, P(end_b) + Vector2(1.2, 0.6) * s, c.lightened(0.3), 0.8 * s, true)
	var _unused := center

func _arm(elbow: Vector3, hand: Vector3, side: int) -> void:
	var tool: String = pd.tool
	var mine: bool = tool != "" and (side < 0) == (tool == "smoker")
	var behind := mine and depth(hand + TD(pd.td) * 4.0) < depth(hand) - 0.5
	if behind: _tool(hand)
	# The elbow stays hidden in the sleeve, the fist closes around the hand.
	var dir := (hand - elbow).normalized()
	_bone(FOREARM_PART, elbow - dir * 0.8, hand + dir * 1.2, 6.6, 0.0)
	if mine and not behind: _tool(hand)

## Tools and workplaces drawn here instead of painted.
const DRAWN := ["cane", "picker", "lantern", "shears", "pail", "loom", "wheel", "lever"]
const WOOD := Color("9a6a3a")

func _stick(a: Vector3, b: Vector3, col: Color, width: float) -> void:
	ci.draw_line(P(a), P(b), OUTLINE, (width + 0.7) * s, true)
	ci.draw_line(P(a), P(b), col, width * s, true)

## Tub seen from the side, standing on the ground at `at`.
func _tub(at: Vector3, wide: float, high: float, inside: Color) -> void:
	var c := P(at)
	var shape := PackedVector2Array([c + Vector2(-wide * 0.8, 0) * s, c + Vector2(wide * 0.8, 0) * s, c + Vector2(wide, -high) * s, c + Vector2(-wide, -high) * s])
	_poly(shape, Color("b5824a"))
	ci.draw_polyline(PackedVector2Array([shape[3], shape[0], shape[1], shape[2]]), OUTLINE, 0.6 * s, true)
	ci.draw_line(shape[3], shape[2], inside, 1.2 * s, true)

func _tool(hand: Vector3) -> void:
	var tool: String = pd.tool
	if tool == "shears":
		var a := P(hand)
		var b := P(hand + TD(pd.td).normalized() * 5.0)
		var open := (b - a).orthogonal().normalized() * float(pd.fill) * 1.5 * s
		for tip in [b + open, b - open]:
			ci.draw_line(a, tip, OUTLINE, 1.5 * s, true)
			ci.draw_line(a, tip, Color("c9d0d6"), 0.9 * s, true)
		return
	if tool == "pail":
		_tub(Vector3(0, 7.0, 0), 2.2, 3.2, Color("f6f3ea"))
		return
	if tool == "loom":  # low beam in front, high beam behind, the threads slant between them
		var low := Vector3(0, 8.6, 4.6)
		var high := Vector3(0, 12.5, 10.5)
		var side := Vector3(5.0, 0, 0)
		for x in [-5.0, 5.0]:
			_stick(Vector3(x, high.y, 0), Vector3(x, high.y, high.z), WOOD, 1.2)
			_stick(Vector3(x, low.y, 0), Vector3(x, low.y, low.z), WOOD, 1.2)
		var half := low.lerp(high, 0.4)
		_poly(PackedVector2Array([P(low - side), P(low + side), P(half + side), P(half - side)]), Color("c8794a"))
		for i in range(6):
			var x := -4.5 + i * 1.8
			ci.draw_line(P(half + Vector3(x, 0, 0)), P(high + Vector3(x, 0, 0)), Color(0.96, 0.93, 0.85, 0.9), 0.4 * s, true)
		_stick(low - side, low + side, WOOD, 1.0)
		_stick(high - side, high + side, WOOD, 1.0)
		var shuttle := half + Vector3(-3.0 + 6.0 * float(pd.fill), 0, 0.3)
		_stick(shuttle - Vector3(1, 0, 0), shuttle + Vector3(1, 0, 0), Color("e8cf9c"), 0.8)
		return
	if tool == "wheel":  # a turning disc on a short post
		_stick(Vector3(0, 7.4, 0), Vector3(0, 7.4, 2.6), WOOD, 1.4)
		var c := P(Vector3(0, 7.4, 2.8))
		var ring := PackedVector2Array()
		for i in range(14): ring.append(c + Vector2(cos(i / 14.0 * TAU) * 3.6, sin(i / 14.0 * TAU) * 1.2) * s)
		_poly(ring, Color("8d8478"))
		ring.append(ring[0])
		ci.draw_polyline(ring, OUTLINE, 0.6 * s, true)
		var turn := float(pd.fill) * TAU
		ci.draw_line(c, c + Vector2(cos(turn) * 3.2, sin(turn) * 1.0) * s, Color("6f675c"), 0.5 * s, true)
		return
	if tool == "lever":  # post behind the tub, the lever pushes the lid down
		var top := Vector3(0, 13.0, 8.0)
		var mid := hand.lerp(top, 0.55)
		_stick(Vector3(0, 13.0, 0), top, WOOD, 1.4)
		_stick(mid, Vector3(mid.x, mid.y, 3.0), WOOD, 1.0)
		_tub(Vector3(0, mid.y, 0), 3.0, 3.6, Color("d9a441"))
		_stick(hand - (top - hand).normalized() * 1.5, top, WOOD, 1.2)
		return
	if tool == "cane":  # from the ground to a crook above the hand
		var foot := P(Vector3(hand.x, hand.y, 0.0))
		var top := P(hand) + Vector2(0, -1.6) * s
		for pen in [[OUTLINE, 1.9], [Color("9a6a3a"), 1.2]]:
			ci.draw_line(foot, top, pen[0], pen[1] * s, true)
			ci.draw_arc(top + Vector2(-1.3, 0) * s, 1.3 * s, -PI, 0.0, 8, pen[0], pen[1] * s, true)
		return
	if tool == "picker":  # pole with a wire basket that fills with what it caught
		var along := TD(pd.td).normalized()
		var tip := hand + along * 30.0
		for pen in [[OUTLINE, 1.8], [Color("a8784a"), 1.1]]: ci.draw_line(P(hand - along * 6.0), P(tip), pen[0], pen[1] * s, true)
		var c := P(tip)
		ci.draw_circle(c, 2.5 * s, OUTLINE)
		ci.draw_circle(c, 2.0 * s, Color("c99a5a"))
		for i in range(mini(3, int(pd.fill * 3.0 + 0.5))): ci.draw_circle(c + Vector2(-1.0 + i * 1.0, -0.7 - (i % 2) * 0.6) * s, 1.0 * s, Color("c8342c"))
		return
	if tool == "lantern":  # hangs from the end of a short stick
		if lantern_art == null: lantern_art = load("res://assets/painted/teile/handlaterne.png")
		var tip := P(hand + TD(Vector3(2.4, 2.8, 0.0))) + Vector2(0, -4.8) * s
		ci.draw_line(P(hand), tip, OUTLINE, 1.5 * s, true)
		ci.draw_line(P(hand), tip, Color("9a6a3a"), 0.9 * s, true)
		var tall := 11.5 * s
		var wide := tall * lantern_art.get_width() / lantern_art.get_height()
		ci.draw_texture_rect(lantern_art, Rect2(tip + Vector2(-wide / 2, -0.6 * s), Vector2(wide, tall)), false)
		return
	var d := TD(pd.td).normalized()
	var length: float = TOOL_LEN.get(tool, 8.0)
	var art: Array = TOOL_ART[tool]
	if tool != "rod":
		if not tool in ["can", "smoker", "saw"]:
			# Blade and points lie in the swing plane, beside the handle.
			var plane := TD(Vector3(1, 0, 0)).normalized().cross(d).normalized()
			if tool == "sickle": plane = Vector3(0, 0, 1).cross(d).normalized()
			_held(art[0], P(hand - d * 1.6), P(hand + d * (art[1] - 1.6)), plane, art[1])
		else:
			_lying(art[0], hand + d * (art[1] * 0.35 if tool != "smoker" else 1.0), d, art[1])
		return
	match tool:
		"rod":
			var tip := hand + d * length
			_held(art[0], P(hand - d * 1.6), P(tip), TD(Vector3(1, 0, 0)).normalized().cross(d).normalized(), art[1])
			if pd.get("line", false):
				var bob: Vector3 = pd.get("bobber", BOBBER)
				var dip: float = pd.get("bob_dip", 0.0)
				var mid := tip.lerp(bob, 0.55) + Vector3(0, 0, -2.5)
				ci.draw_polyline(PackedVector2Array([P(tip), P(mid), P(bob)]), Color(0.95, 0.95, 0.9, 0.8), 0.5 * s, true)
				var fb := P(bob) + Vector2(0, dip) * s
				ci.draw_circle(fb, 1.3 * s, Color("c8402f"))
				ci.draw_circle(fb + Vector2(0, -0.7) * s, 0.8 * s, Color("f4efe6"))
			if pd.get("hooked", false):
				var f := P(tip) + Vector2(0, 5.5) * s
				var body := PackedVector2Array([f + Vector2(0, -2.6) * s, f + Vector2(1.4, 0) * s, f + Vector2(0, 2.8) * s, f + Vector2(-1.4, 0) * s])
				_poly(body, Color("8fa8b8"))
				_fan(PackedVector2Array([f + Vector2(0, 2.4) * s, f + Vector2(1.6, 4.4) * s, f + Vector2(-1.6, 4.4) * s]), Color("6f8a9c"))
				ci.draw_line(P(tip), f + Vector2(0, -2.6) * s, Color(0.95, 0.95, 0.9, 0.8), 0.5 * s, true)

## Tool picture from the end of its grip to its top; `plane` is the direction
## its right side shows to. All tools are 22 units (176 pixels) high in the sheet.
func _held(column: int, grip: Vector2, top: Vector2, plane: Vector3, length: float) -> void:
	var up := top - grip
	var side := P(plane).dot(Vector2(-up.y, up.x).normalized()) / s
	var wide := (1.0 if side >= 0.0 else -1.0) * maxf(absf(side), 0.45)
	_stand(Rect2(column * 128, 0, 128, 192), grip, up, 22.0, wide * length / 22.0, TOOLS)

## Can, smoker and saw: upright, the right end turned towards `d`.
func _lying(column: int, centre: Vector3, d: Vector3, width: float) -> void:
	var along := P(d) / s
	var wide := (1.0 if along.x >= 0.0 else -1.0) * maxf(absf(along.x), 0.5)
	var k := width * SHEET_SCALE / 124.0
	_stand(Rect2(column * 128, 0, 128, 192), P(centre) + Vector2(0, width * 0.35) * s, Vector2(0, -s), 1.0 / k, wide * k, TOOLS)

func _back_tool() -> void:
	var a := T(Vector3(-3.6, -4.8, 1.0))
	var b := T(Vector3(4.4, -4.8, 14.0))
	if TOOL_ART.has(pd.back_tool): _held(TOOL_ART[pd.back_tool][0], P(a), P(b), TD(Vector3(1, 0, -0.6)).normalized(), 15.3)
	else:
		ci.draw_line(P(a), P(b), OUTLINE, 1.8 * s, true)
		ci.draw_line(P(a), P(b), Color("8a5a32"), 1.1 * s, true)

## Painted carried load (assets/painted/teile), `width` in rig units, centred on c.
static var part_art := {}
func _part(file: String, c: Vector2, width: float, over := 0.6) -> void:
	if not part_art.has(file): part_art[file] = load("res://assets/painted/teile/%s.png" % file)
	var tex: Texture2D = part_art[file]
	var dims := Vector2(width, width * tex.get_height() / tex.get_width()) * s
	ci.draw_texture_rect(tex, Rect2(c - dims * Vector2(0.5, over), dims), false)

## Carried things: picture, width in rig units and how far below the hands.
const ITEMS := {
	"logs": ["baumstamm", 11.0, 0.0], "basket_veg": ["erntekorb", 9.0, 0.0], "basket_grain": ["garbe", 6.0, 0.0], "stone": ["../mini/stein", 7.0, 0.0],
	"sack": ["sack", 8.0, 1.5], "sack_empty": ["sack_leer", 7.0, 0.5], "flour": ["mehlsack", 7.0, 1.0], "seedbag": ["saatbeutel", 5.5, 0.5],
	"basket": ["korb", 7.5, 0.5], "basket_berries": ["korb_beeren", 7.5, 0.5], "fish": ["fische", 6.5, 1.5], "bread": ["brot", 7.0, 0.0], "dough": ["teig", 6.5, 0.0],
	"comb": ["wabe", 6.0, 0.0], "cloth": ["tuch", 5.5, 0.0], "jar": ["marmelade", 5.0, 0.0], "honey": ["honig", 5.0, 0.0], "planks": ["bretter", 10.0, 0.0],
	"coins": ["muenzbeutel", 5.5, 0.0], "ore": ["erz", 7.5, 0.0], "clay": ["lehm", 6.0, 0.0], "book": ["buch", 7.0, 0.0],
}
func _item(at: Vector3) -> void:
	var name: String = pd.item
	if name == "basket" and pd.fill > 0.0 and pd.get("crop", "") != "grain": name = "basket_berries"
	if ITEMS.has(name): _part(ITEMS[name][0], P(at) + Vector2(0, ITEMS[name][2]) * s, ITEMS[name][1])

func _head() -> void:
	var yaw: float = pd.hy
	var view := _view(f * cos(yaw) + r * sin(yaw))
	var neck := P(T(Vector3(0, 0.0, 11.6)))
	var crown := P(T(Vector3(0, 0.0, 27.0)))
	# Nodding sinks the head a little towards the side it looks to.
	var pitch: float = pd.hp + pd.lean * 0.4
	var up := crown - neck + Vector2(-view.y * absf(f.x) * pitch * -6.0, -pitch * 4.0 * f.y) * s
	# Seen from above a bowed head keeps its size.
	up = up.normalized() * clampf(up.length(), 14.0 * s, 15.4 * s)
	var big := 1.2 if pd.get("kid", false) else 1.0  # children: head large for the body
	up *= big
	var hair: Texture2D = null
	if pd.get("grey", false) and outfit < 5:
		if not grey_heads.has(outfit): grey_heads[outfit] = load("res://assets/painted/waldling/%d_alt.png" % outfit)
		hair = grey_heads[outfit]
	_stand(Rect2(view.x * 192, 0, 192, 192), neck, up, 15.4, view.y * big, hair)
	if pd.blink and view.x < 3: _blink(view, neck, up)

## Closed eyelids over the painted eyes; positions in sheet pixels.
const EYES := [[Vector2(-25, -45), Vector2(17.5, -45)], [Vector2(-38, -46), Vector2(2, -46)], [Vector2(-34, -46)]]
## Costumes whose eyes sit elsewhere, by outfit and view.
const EYES_AT := {
	Vector2i(5, 1): [Vector2(-19, -46)],
	Vector2i(6, 0): [Vector2(-25, -49), Vector2(17.5, -49)],
	Vector2i(6, 1): [Vector2(-11, -48), Vector2(-36, -48)],
	Vector2i(6, 2): [Vector2(-35, -50)],
	Vector2i(7, 0): [Vector2(-24, -73), Vector2(24, -73)],
	Vector2i(7, 1): [Vector2(-24, -68), Vector2(-47, -70)],
	Vector2i(7, 2): [Vector2(-36, -67)],
	Vector2i(8, 0): [Vector2(-25, -55), Vector2(17.5, -55)],
	Vector2i(8, 1): [Vector2(-11, -51), Vector2(-41, -51)],
	Vector2i(8, 2): [Vector2(-35, -50)],
	Vector2i(9, 0): [Vector2(-25, -48), Vector2(17.5, -48)],
	Vector2i(9, 1): [Vector2(-16, -41), Vector2(-40, -41)],
	Vector2i(9, 2): [Vector2(-35, -46)],
	Vector2i(10, 0): [Vector2(-25, -50), Vector2(17.5, -50)],
	Vector2i(10, 1): [Vector2(-9, -47), Vector2(-41, -47)],
	Vector2i(10, 2): [Vector2(-35, -47)],
	Vector2i(11, 0): [Vector2(-25, -44), Vector2(17.5, -44)],
	Vector2i(11, 1): [Vector2(-21, -51)],
	Vector2i(11, 2): [Vector2(-35, -55)],
	Vector2i(12, 1): [Vector2(-3, -46), Vector2(-39, -46)],
	Vector2i(13, 0): [Vector2(-25, -46), Vector2(17.5, -46)],
	Vector2i(13, 1): [Vector2(-17, -50), Vector2(-42, -50)],
	Vector2i(13, 2): [Vector2(-35, -52)],
	Vector2i(14, 0): [Vector2(-25, -49), Vector2(17.5, -49)],
	Vector2i(14, 1): [Vector2(-6, -46), Vector2(-40, -46)],
	Vector2i(14, 2): [Vector2(-35, -46)],
	Vector2i(15, 0): [Vector2(-25, -52), Vector2(17.5, -52)],
	Vector2i(15, 1): [Vector2(-9, -48), Vector2(-40, -48)],
	Vector2i(15, 2): [Vector2(-35, -49)],
	Vector2i(16, 1): [Vector2(-27, -46)],
	Vector2i(17, 1): [Vector2(-6, -46), Vector2(-39, -46)],
	Vector2i(18, 0): [Vector2(-25, -48), Vector2(17.5, -48)],
	Vector2i(18, 1): [Vector2(-18, -53)],
	Vector2i(18, 2): [Vector2(-35, -55)],
}
func _blink(view: Vector2i, neck: Vector2, up: Vector2) -> void:
	var k := s / SHEET_SCALE
	ci.draw_set_transform_matrix(base * Transform2D(Vector2(-up.y, up.x).normalized() * k * view.y, -up / 15.4 * k / s, neck))
	for eye in EYES_AT.get(Vector2i(outfit, view.x), EYES[view.x]):
		ci.draw_circle(eye, 11.5 if view.x < 2 else 9.0, Color("f7b48a"))
		ci.draw_arc(eye, 8.0 if view.x < 2 else 6.0, 0.3, PI - 0.3, 6, Color("5a2f1c"), 2.2, true)
	ci.draw_set_transform_matrix(base)
