extends RefCounted
## Shape of the bought land: ponds of the moor meadows and the hill country.
## One source for the drawing (world_view.gd), the paths of the residents
## (navigation.gd) and the animals.
##
##   pond(v, c), ponds(v)   open water on free cells; gives way to anything built
##   hill_height(g)         height 0..1 of the hill country at a grid position
##   rough(v, c)            extra effort for walkers on this cell (0 = none)
##
## Ponds and slopes never block: old villages may have woodlings on an island.
## They only cost so much that everybody walks around them if there is a way.

const POND_ROUGH := 12.0
## Slopes up to this (height per cell) are no effort.
const GENTLE := 0.25

static var _slopes := {}

static func pond(v, c: Vector2i) -> bool:
	if v.expansion < 4 or c.y < 30 or c.y >= v.SIZE.y or c.x < 0 or c.x >= v.SIZE.x: return false
	return sin(c.x * 0.9 + sin(c.y * 1.7) * 1.3) * sin(c.y * 1.25 + sin(c.x * 0.55) * 1.6) > 0.4 and not v.occupied.has(c)

static func ponds(v) -> Dictionary:
	var cells := {}
	for y in range(30, v.SIZE.y):
		for x in range(v.SIZE.x):
			if pond(v, Vector2i(x, y)): cells[Vector2i(x, y)] = true
	return cells

## Pixels the ground rises on the map. Display only, the rules know no height.
## shortcut: above 40 the steepest slopes would fold over themselves.
const LIFT := 32.0
static var raised := false  # set by the world view: the shown village owns the hill country

static func lift(g: Vector2) -> float:
	if not raised or g.x < 39.5 or g.y < 10.5 or g.y > 29.5: return 0.0
	return hill_height(g) * LIFT

## The hills run out towards the borders of the hill country.
static func hill_height(g: Vector2) -> float:
	var h := 0.5 + 0.32 * sin(g.x * 0.78 + sin(g.y * 0.6) * 1.1) + 0.3 * sin(g.y * 0.85 + sin(g.x * 0.5) * 1.5) + 0.05 * sin(g.x * 2.3 + g.y * 1.9)
	return clampf(h, 0.0, 1.0) * smoothstep(39.5, 42.0, g.x) * (1.0 - smoothstep(49.5, 51.5, g.x)) * smoothstep(10.5, 13.5, g.y) * (1.0 - smoothstep(26.5, 29.5, g.y))

static func rough(v, c: Vector2i) -> float:
	if c.y >= 30: return POND_ROUGH if pond(v, c) else 0.0
	if c.x < 40 or c.y < 10 or v.expansion < 3 or v.has_road(c): return 0.0
	if not _slopes.has(c):
		var g := Vector2(c)
		var slope := Vector2(hill_height(g + Vector2(0.5, 0)) - hill_height(g - Vector2(0.5, 0)), hill_height(g + Vector2(0, 0.5)) - hill_height(g - Vector2(0, 0.5))).length()
		_slopes[c] = maxf(0.0, slope - GENTLE) * 6.0
	return _slopes[c]
