class_name DebugGrid
extends Node2D
## Renders a toggleable (F2) isometric diamond grid overlay using IsoCoordinates.
## Drawn statically unless bounds, tile size, or highlighted tile changes.

@export var tile_size: Vector2 = IsoCoordinates.DEFAULT_TILE_SIZE
@export var grid_min: Vector2i = Vector2i(-10, -10)
@export var grid_max: Vector2i = Vector2i(9, 9)

var _highlighted_tile: Vector2i = Vector2i(99999, 99999)
var _has_highlight: bool = false

const GRID_LINE_COLOR := Color(0.88, 0.96, 0.85, 0.20)
const AXIS_LINE_COLOR := Color(0.95, 0.82, 0.40, 0.45)
const ORIGIN_FILL_COLOR := Color(0.95, 0.82, 0.40, 0.16)
const HIGHLIGHT_FILL_COLOR := Color(0.45, 0.90, 0.95, 0.18)
const HIGHLIGHT_LINE_COLOR := Color(0.45, 0.95, 1.0, 0.72)


func configure(p_grid_min: Vector2i, p_grid_max: Vector2i, p_tile_size: Vector2) -> void:
	grid_min = p_grid_min
	grid_max = p_grid_max
	tile_size = p_tile_size
	queue_redraw()


func set_highlighted_tile(tile_coords: Vector2i) -> void:
	if _has_highlight and _highlighted_tile == tile_coords:
		return
	_highlighted_tile = tile_coords
	_has_highlight = true
	if visible:
		queue_redraw()


func _draw() -> void:
	if not visible:
		return

	# Draw isometric grid lines (far fewer draw calls than 400 individual polygons)
	for x in range(grid_min.x, grid_max.x + 2):
		var start_p: Vector2 = IsoCoordinates.grid_to_screen(Vector2(x, grid_min.y), tile_size)
		var end_p: Vector2 = IsoCoordinates.grid_to_screen(Vector2(x, grid_max.y + 1), tile_size)
		var col: Color = AXIS_LINE_COLOR if x == 0 else GRID_LINE_COLOR
		draw_line(start_p, end_p, col, 1.0)

	for y in range(grid_min.y, grid_max.y + 2):
		var start_p: Vector2 = IsoCoordinates.grid_to_screen(Vector2(grid_min.x, y), tile_size)
		var end_p: Vector2 = IsoCoordinates.grid_to_screen(Vector2(grid_max.x + 1, y), tile_size)
		var col: Color = AXIS_LINE_COLOR if y == 0 else GRID_LINE_COLOR
		draw_line(start_p, end_p, col, 1.0)

	# Highlight tile (0, 0) as a clear logical origin reference
	if (
		grid_min.x <= 0 and 0 <= grid_max.x
		and grid_min.y <= 0 and 0 <= grid_max.y
	):
		var origin_diamond: PackedVector2Array = IsoCoordinates.get_tile_diamond(Vector2i.ZERO, tile_size)
		draw_colored_polygon(origin_diamond, ORIGIN_FILL_COLOR)

	# Highlight tile currently occupied by the player
	if (
		_has_highlight
		and _highlighted_tile.x >= grid_min.x and _highlighted_tile.x <= grid_max.x
		and _highlighted_tile.y >= grid_min.y and _highlighted_tile.y <= grid_max.y
	):
		var tile_diamond: PackedVector2Array = IsoCoordinates.get_tile_diamond(_highlighted_tile, tile_size)
		draw_colored_polygon(tile_diamond, HIGHLIGHT_FILL_COLOR)
		var closed := PackedVector2Array([
			tile_diamond[0], tile_diamond[1], tile_diamond[2], tile_diamond[3], tile_diamond[0]
		])
		draw_polyline(closed, HIGHLIGHT_LINE_COLOR, 1.0)
