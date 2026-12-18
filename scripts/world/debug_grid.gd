class_name DebugGrid
extends Node2D
## Renders a toggleable (F2) isometric diamond grid matching the organic island footprint.

@export var tile_size: Vector2 = IsoCoordinates.DEFAULT_TILE_SIZE
@export var grid_min: Vector2i = IslandLayout.SCAN_MIN
@export var grid_max: Vector2i = IslandLayout.SCAN_MAX

var _highlighted_tile: Vector2i = Vector2i(99999, 99999)
var _has_highlight: bool = false

const GRID_LINE_COLOR := Color(0.92, 0.98, 0.86, 0.22)
const AXIS_LINE_COLOR := Color(0.98, 0.84, 0.42, 0.48)
const ORIGIN_FILL_COLOR := Color(0.95, 0.82, 0.40, 0.16)
const HIGHLIGHT_FILL_COLOR := Color(0.45, 0.92, 1.0, 0.20)
const HIGHLIGHT_LINE_COLOR := Color(0.45, 0.95, 1.0, 0.78)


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

	# Draw diamond outlines only on valid organic island tiles
	for y in range(IslandLayout.SCAN_MIN.y, IslandLayout.SCAN_MAX.y + 1):
		for x in range(IslandLayout.SCAN_MIN.x, IslandLayout.SCAN_MAX.x + 1):
			var coords := Vector2i(x, y)
			if not IslandLayout.is_island_tile(coords):
				continue
			var diamond: PackedVector2Array = IsoCoordinates.get_tile_diamond(coords, tile_size)
			var col_nw: Color = AXIS_LINE_COLOR if x == 0 else GRID_LINE_COLOR
			var col_ne: Color = AXIS_LINE_COLOR if y == 0 else GRID_LINE_COLOR
			draw_line(diamond[0], diamond[3], col_nw, 1.0)
			draw_line(diamond[0], diamond[1], col_ne, 1.0)
			if not IslandLayout.is_island_tile(coords + Vector2i(1, 0)):
				draw_line(diamond[1], diamond[2], GRID_LINE_COLOR, 1.0)
			if not IslandLayout.is_island_tile(coords + Vector2i(0, 1)):
				draw_line(diamond[2], diamond[3], GRID_LINE_COLOR, 1.0)

	# Highlight tile (0, 0) logical origin
	if IslandLayout.is_island_tile(Vector2i.ZERO):
		draw_colored_polygon(IsoCoordinates.get_tile_diamond(Vector2i.ZERO, tile_size), ORIGIN_FILL_COLOR)

	# Highlight tile currently occupied by the player
	if _has_highlight and IslandLayout.is_island_tile(_highlighted_tile):
		var tile_diamond: PackedVector2Array = IsoCoordinates.get_tile_diamond(_highlighted_tile, tile_size)
		draw_colored_polygon(tile_diamond, HIGHLIGHT_FILL_COLOR)
		var closed := PackedVector2Array([
			tile_diamond[0], tile_diamond[1], tile_diamond[2], tile_diamond[3], tile_diamond[0]
		])
		draw_polyline(closed, HIGHLIGHT_LINE_COLOR, 1.0)
