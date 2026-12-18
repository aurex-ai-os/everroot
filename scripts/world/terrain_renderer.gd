class_name TerrainRenderer
extends Node2D
## Phase 1 static isometric terrain prototype renderer.
##
## Draws a diamond-shaped isometric grid of pre-generated pixel-art tiles in a single
## cached CanvasItem pass (avoiding hundreds of individual Sprite2D nodes or per-frame
## recalculations). Kept intentionally independent from future TileMapLayer systems.

enum TileKind {
	GRASS_0,
	GRASS_1,
	GRASS_2,
	GRASS_3,
	DIRT_0,
	DIRT_1,
	STONE_0,
	STONE_1,
}

var _tile_textures: Dictionary = {}
var _rim_texture: Texture2D
var _grid_min: Vector2i = Vector2i(-10, -10)
var _grid_max: Vector2i = Vector2i(9, 9)
var _tile_size: Vector2 = IsoCoordinates.DEFAULT_TILE_SIZE
var _tiles: Array[Dictionary] = []


func _ready() -> void:
	_load_textures()


func _load_textures() -> void:
	if not _tile_textures.is_empty():
		return
	_tile_textures = {
		TileKind.GRASS_0: load("res://assets/terrain/grass_0.png") as Texture2D,
		TileKind.GRASS_1: load("res://assets/terrain/grass_1.png") as Texture2D,
		TileKind.GRASS_2: load("res://assets/terrain/grass_2.png") as Texture2D,
		TileKind.GRASS_3: load("res://assets/terrain/grass_3.png") as Texture2D,
		TileKind.DIRT_0: load("res://assets/terrain/dirt_0.png") as Texture2D,
		TileKind.DIRT_1: load("res://assets/terrain/dirt_1.png") as Texture2D,
		TileKind.STONE_0: load("res://assets/terrain/stone_0.png") as Texture2D,
		TileKind.STONE_1: load("res://assets/terrain/stone_1.png") as Texture2D,
	}
	_rim_texture = load("res://assets/terrain/island_rim.png") as Texture2D


## Generates deterministic terrain layout data once and triggers a cached redraw.
func generate_terrain(grid_min: Vector2i, grid_max: Vector2i, tile_size: Vector2) -> void:
	_load_textures()
	_grid_min = grid_min
	_grid_max = grid_max
	_tile_size = tile_size
	_tiles.clear()

	# Generate in back-to-front isometric order so any outer rim edges layer cleanly.
	for y in range(_grid_min.y, _grid_max.y + 1):
		for x in range(_grid_min.x, _grid_max.x + 1):
			var coords := Vector2i(x, y)
			var kind: int = _pick_tile_kind(coords)
			var tint: Color = _pick_tile_tint(coords)
			var draw_origin: Vector2 = IsoCoordinates.grid_to_screen(Vector2(coords), _tile_size)
			draw_origin.x -= _tile_size.x * 0.5
			_tiles.append({
				"coords": coords,
				"kind": kind,
				"tint": tint,
				"pos": draw_origin,
			})

	queue_redraw()


func _draw() -> void:
	for tile in _tiles:
		var coords: Vector2i = tile["coords"]
		var tex: Texture2D = _tile_textures.get(tile["kind"])
		var pos: Vector2 = tile["pos"]
		var tint: Color = tile["tint"]

		if tex != null:
			draw_texture(tex, pos, tint)

		# Draw sculpted 2.5D soil cliff face & grass lip only on exposed southern outer edges.
		if _rim_texture != null:
			var on_sw_edge: bool = coords.y == _grid_max.y
			var on_se_edge: bool = coords.x == _grid_max.x
			if on_sw_edge and on_se_edge:
				draw_texture(_rim_texture, pos)
			elif on_sw_edge:
				draw_texture_rect_region(
					_rim_texture,
					Rect2(pos, Vector2(32.0, 52.0)),
					Rect2(0.0, 0.0, 32.0, 52.0)
				)
			elif on_se_edge:
				draw_texture_rect_region(
					_rim_texture,
					Rect2(pos + Vector2(32.0, 0.0), Vector2(32.0, 52.0)),
					Rect2(32.0, 0.0, 32.0, 52.0)
				)


func _pick_tile_kind(coords: Vector2i) -> int:
	var h: float = _hash2(coords.x, coords.y, 73)
	var fx: float = float(coords.x)
	var fy: float = float(coords.y)

	# Winding dirt clearing & footpath across center-south and north-east
	var path_dist: float = absf(fy - 0.55 * fx - 1.2)
	var clearing_dist: float = Vector2(fx - 0.5, fy - 0.5).length()
	if clearing_dist < 1.9 or (path_dist < 0.85 and clearing_dist < 7.8):
		return TileKind.DIRT_0 if h < 0.6 else TileKind.DIRT_1

	# Small dirt patch in (-5, 3) area
	if Vector2(fx + 5.0, fy - 3.0).length() < 1.85:
		return TileKind.DIRT_1 if h < 0.55 else TileKind.DIRT_0

	# Stone patches in north-west (-6, -5) and east (5, -4)
	if Vector2(fx + 5.5, fy + 5.0).length() < 2.2:
		return TileKind.STONE_1 if h < 0.45 else TileKind.STONE_0
	if Vector2(fx - 5.2, fy + 3.5).length() < 1.8:
		return TileKind.STONE_0 if h < 0.6 else TileKind.STONE_1

	# Natural grass variations
	var clump: float = sin(fx * 0.55) * cos(fy * 0.55) + (h - 0.5) * 0.55
	if clump < -0.35:
		return TileKind.GRASS_1
	if clump > 0.42:
		return TileKind.GRASS_2
	if h > 0.82:
		return TileKind.GRASS_3
	return TileKind.GRASS_0


func _pick_tile_tint(coords: Vector2i) -> Color:
	var n: float = _hash2(coords.x, coords.y, 197)
	var v: float = lerpf(0.98, 1.02, n)
	var warm: float = lerpf(-0.008, 0.008, _hash2(coords.x, coords.y, 311))
	return Color(v + warm, v, v - warm, 1.0)


func _hash2(x: int, y: int, seed_offset: int) -> float:
	var n: int = x * 374761393 + y * 668265263 + seed_offset * 1442695041
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return float(n & 0x7fffffff) / 2147483647.0
