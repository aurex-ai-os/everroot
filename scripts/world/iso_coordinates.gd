class_name IsoCoordinates
extends RefCounted
## Shared 2.5D isometric coordinate conversion utility.
##
## Logical grid space uses continuous (x, y) coordinates where tile (ix, iy)
## spans [ix, ix + 1) x [iy, iy + 1) and its center lies at (ix + 0.5, iy + 0.5).
## All world, terrain, player, and debug systems must route conversions here.

const DEFAULT_TILE_WIDTH: float = 64.0
const DEFAULT_TILE_HEIGHT: float = 32.0
const DEFAULT_TILE_SIZE: Vector2 = Vector2(DEFAULT_TILE_WIDTH, DEFAULT_TILE_HEIGHT)


## Converts logical grid coordinates (x, y) to 2D isometric screen/world space.
static func grid_to_screen(grid_pos: Vector2, tile_size: Vector2 = DEFAULT_TILE_SIZE) -> Vector2:
	var half_w: float = tile_size.x * 0.5
	var half_h: float = tile_size.y * 0.5
	var screen_x: float = (grid_pos.x - grid_pos.y) * half_w
	var screen_y: float = (grid_pos.x + grid_pos.y) * half_h
	return Vector2(screen_x, screen_y)


## Converts 2D isometric screen space back to continuous logical grid coordinates.
static func screen_to_grid(screen_pos: Vector2, tile_size: Vector2 = DEFAULT_TILE_SIZE) -> Vector2:
	var half_w: float = tile_size.x * 0.5
	var half_h: float = tile_size.y * 0.5
	var norm_x: float = screen_pos.x / half_w
	var norm_y: float = screen_pos.y / half_h
	var grid_x: float = (norm_x + norm_y) * 0.5
	var grid_y: float = (norm_y - norm_x) * 0.5
	return Vector2(grid_x, grid_y)


## Converts logical grid coordinates plus vertical pixel elevation to 2D world space.
static func grid_to_world(
	grid_pos: Vector2,
	elevation: float = 0.0,
	tile_size: Vector2 = DEFAULT_TILE_SIZE
) -> Vector2:
	var world_pos: Vector2 = grid_to_screen(grid_pos, tile_size)
	world_pos.y -= elevation
	return world_pos


## Converts 2D world space (at a given pixel elevation) back to logical grid coordinates.
static func world_to_grid(
	world_pos: Vector2,
	elevation: float = 0.0,
	tile_size: Vector2 = DEFAULT_TILE_SIZE
) -> Vector2:
	return screen_to_grid(Vector2(world_pos.x, world_pos.y + elevation), tile_size)


## Returns the world/screen position of the center of integer tile (tx, ty).
static func get_tile_center(tile_coords: Vector2i, tile_size: Vector2 = DEFAULT_TILE_SIZE) -> Vector2:
	return grid_to_screen(Vector2(tile_coords) + Vector2(0.5, 0.5), tile_size)


## Returns the integer tile coordinates containing the given 2D world position.
static func world_to_tile(world_pos: Vector2, tile_size: Vector2 = DEFAULT_TILE_SIZE) -> Vector2i:
	var grid_pos: Vector2 = world_to_grid(world_pos, 0.0, tile_size)
	return Vector2i(floori(grid_pos.x), floori(grid_pos.y))


## Returns the four diamond corners [top, right, bottom, left] of integer tile (tx, ty).
static func get_tile_diamond(
	tile_coords: Vector2i,
	tile_size: Vector2 = DEFAULT_TILE_SIZE
) -> PackedVector2Array:
	var base := Vector2(tile_coords)
	return PackedVector2Array([
		grid_to_screen(base, tile_size),
		grid_to_screen(base + Vector2(1.0, 0.0), tile_size),
		grid_to_screen(base + Vector2(1.0, 1.0), tile_size),
		grid_to_screen(base + Vector2(0.0, 1.0), tile_size),
	])


## Converts a screen-space input vector (e.g., WASD) into a normalized logical grid direction
## so cardinal screen keys move cleanly N/S/E/W and diagonals follow isometric grid axes.
static func screen_input_to_grid_direction(
	screen_input: Vector2,
	tile_size: Vector2 = DEFAULT_TILE_SIZE
) -> Vector2:
	if screen_input.is_zero_approx():
		return Vector2.ZERO
	var aspect: float = tile_size.x / tile_size.y
	var compensated := Vector2(screen_input.x * aspect, screen_input.y)
	return screen_to_grid(compensated, tile_size).normalized()
