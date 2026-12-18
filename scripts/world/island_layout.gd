class_name IslandLayout
extends RefCounted
## Shared organic floating island layout definition.
##
## Replaces a plain square grid with an irregular carved island featuring stepped coves,
## headlands, winding dirt trails, and a central stone plaza for the Crystal Shrine.

const SCAN_MIN: Vector2i = Vector2i(-11, -11)
const SCAN_MAX: Vector2i = Vector2i(11, 11)

const MAIN_PATH_POINTS: Array[Vector2] = [
	Vector2(-5.4, -2.5),
	Vector2(-3.4, -1.4),
	Vector2(-1.4, -0.4),
	Vector2(0.4, 0.4),
	Vector2(1.4, 2.2),
	Vector2(2.6, 4.4),
	Vector2(3.2, 6.8),
]

const SPUR_PATH_POINTS: Array[Vector2] = [
	Vector2(0.4, 0.4),
	Vector2(3.2, 0.2),
	Vector2(5.8, 0.5),
	Vector2(8.0, 0.8),
]


## Returns true when tile (x, y) belongs to the organic carved island silhouette.
static func is_island_tile(coords: Vector2i) -> bool:
	var fx: float = float(coords.x)
	var fy: float = float(coords.y)
	var ang: float = atan2(fy, fx)
	var r: float = Vector2(fx, fy).length()
	var coast: float = 8.3 + 1.7 * cos(ang * 3.0 - 0.6) + 1.2 * sin(ang * 4.0 + 1.1)
	if r >= coast:
		return false
	# Carved south-west cove notch
	if coords.x < -4 and coords.y > 4:
		return false
	return true


## Returns true when continuous logical grid_pos lies safely inside playable island terrain.
static func is_walkable_point(grid_pos: Vector2) -> bool:
	var tx: int = floori(grid_pos.x)
	var ty: int = floori(grid_pos.y)
	if not is_island_tile(Vector2i(tx, ty)):
		return false
	# Keep a small 0.25-tile inset margin away from open cliff edges
	var frac_x: float = grid_pos.x - float(tx)
	var frac_y: float = grid_pos.y - float(ty)
	if frac_x < 0.25 and not is_island_tile(Vector2i(tx - 1, ty)):
		return false
	if frac_x > 0.75 and not is_island_tile(Vector2i(tx + 1, ty)):
		return false
	if frac_y < 0.25 and not is_island_tile(Vector2i(tx, ty - 1)):
		return false
	if frac_y > 0.75 and not is_island_tile(Vector2i(tx, ty + 1)):
		return false
	return true


## Clamps movement cleanly along the organic island coastline (with axis sliding).
static func resolve_walkable_position(target: Vector2, previous: Vector2) -> Vector2:
	if is_walkable_point(target):
		return target
	var slide_x := Vector2(target.x, previous.y)
	if is_walkable_point(slide_x):
		return slide_x
	var slide_y := Vector2(previous.x, target.y)
	if is_walkable_point(slide_y):
		return slide_y
	if is_walkable_point(previous):
		return previous
	return target
