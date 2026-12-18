class_name TerrainRenderer
extends Node2D
## Phase 1 static isometric terrain prototype renderer.
##
## Draws a diamond-shaped isometric grid of pre-generated pixel-art tiles and
## deterministic ground-detail decals in a single cached CanvasItem pass.
## Kept intentionally independent from future TileMapLayer production systems.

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

const MAIN_PATH_POINTS: Array[Vector2] = [
	Vector2(-7.2, -3.6),
	Vector2(-5.2, -2.4),
	Vector2(-3.1, -1.2),
	Vector2(-1.2, -0.3),
	Vector2(0.5, 0.5),
	Vector2(1.5, 2.2),
	Vector2(2.8, 4.3),
	Vector2(4.5, 6.2),
	Vector2(6.3, 7.1),
]

const SPUR_PATH_POINTS: Array[Vector2] = [
	Vector2(-6.6, 4.4),
	Vector2(-4.7, 3.2),
	Vector2(-2.7, 1.8),
	Vector2(-1.0, 1.0),
	Vector2(0.5, 0.5),
]

var _tile_textures: Dictionary = {}
var _decal_textures: Dictionary = {}
var _rim_texture: Texture2D
var _grid_min: Vector2i = Vector2i(-10, -10)
var _grid_max: Vector2i = Vector2i(9, 9)
var _tile_size: Vector2 = IsoCoordinates.DEFAULT_TILE_SIZE
var _tiles: Array[Dictionary] = []
var _decals: Array[Dictionary] = []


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
	_decal_textures = {
		"tuft_0": load("res://assets/terrain/decal_grass_tuft_0.png") as Texture2D,
		"tuft_1": load("res://assets/terrain/decal_grass_tuft_1.png") as Texture2D,
		"clover": load("res://assets/terrain/decal_clover.png") as Texture2D,
		"fern": load("res://assets/terrain/decal_fern.png") as Texture2D,
		"flower_cream": load("res://assets/terrain/decal_flower_cream.png") as Texture2D,
		"flower_gold": load("res://assets/terrain/decal_flower_gold.png") as Texture2D,
		"leaves": load("res://assets/terrain/decal_leaves.png") as Texture2D,
		"pebbles": load("res://assets/terrain/decal_pebbles.png") as Texture2D,
		"patch_grass_light": load("res://assets/terrain/decal_patch_grass_light.png") as Texture2D,
		"patch_grass_dark": load("res://assets/terrain/decal_patch_grass_dark.png") as Texture2D,
		"patch_dirt_light": load("res://assets/terrain/decal_patch_dirt_light.png") as Texture2D,
		"patch_dirt_dark": load("res://assets/terrain/decal_patch_dirt_dark.png") as Texture2D,
	}
	_rim_texture = load("res://assets/terrain/island_rim.png") as Texture2D


## Generates deterministic terrain and ground decoration data once, then caches a redraw.
func generate_terrain(
	grid_min: Vector2i,
	grid_max: Vector2i,
	tile_size: Vector2,
	avoid_grid_positions: Array[Vector2] = []
) -> void:
	_load_textures()
	_grid_min = grid_min
	_grid_max = grid_max
	_tile_size = tile_size
	_tiles.clear()
	_decals.clear()

	var kind_map: Dictionary = {}

	# Generate tiles in back-to-front isometric order so outer cliff rims layer cleanly.
	for y in range(_grid_min.y, _grid_max.y + 1):
		for x in range(_grid_min.x, _grid_max.x + 1):
			var coords := Vector2i(x, y)
			var kind: int = _pick_tile_kind(coords)
			kind_map[coords] = kind
			var tint: Color = _pick_tile_tint(coords)
			var draw_origin: Vector2 = IsoCoordinates.grid_to_screen(Vector2(coords), _tile_size)
			draw_origin.x -= _tile_size.x * 0.5
			_tiles.append({
				"coords": coords,
				"kind": kind,
				"tint": tint,
				"pos": draw_origin,
			})

	_populate_ground_decals(kind_map, avoid_grid_positions)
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

	for decal in _decals:
		var decal_tex: Texture2D = decal["tex"]
		if decal_tex != null:
			draw_texture(decal_tex, decal["pos"], decal["tint"])


func _populate_ground_decals(kind_map: Dictionary, avoid_grid_positions: Array[Vector2]) -> void:
	# First pass: sparse irregular color patches across interior tiles (breaks tile uniformity)
	for tile in _tiles:
		var coords: Vector2i = tile["coords"]
		if coords.x <= _grid_min.x or coords.x >= _grid_max.x or coords.y <= _grid_min.y or coords.y >= _grid_max.y:
			continue
		var kind: int = tile["kind"]
		var patch_roll: float = _hash2(coords.x, coords.y, 401)
		var px_off: float = lerpf(0.15, 0.85, _hash2(coords.x, coords.y, 419))
		var py_off: float = lerpf(0.15, 0.85, _hash2(coords.x, coords.y, 433))
		var patch_key: String = ""

		if kind == TileKind.DIRT_0 or kind == TileKind.DIRT_1:
			if patch_roll < 0.22:
				patch_key = "patch_dirt_light" if patch_roll < 0.11 else "patch_dirt_dark"
		elif kind != TileKind.STONE_0 and kind != TileKind.STONE_1:
			# Only place grass patches away from dirt/stone borders so patches don't spill onto paths
			var near_other: bool = (
				_has_neighbor_kind(kind_map, coords, TileKind.DIRT_0)
				or _has_neighbor_kind(kind_map, coords, TileKind.DIRT_1)
				or _has_neighbor_kind(kind_map, coords, TileKind.STONE_0)
				or _has_neighbor_kind(kind_map, coords, TileKind.STONE_1)
			)
			if not near_other and patch_roll < 0.26:
				patch_key = "patch_grass_light" if patch_roll < 0.13 else "patch_grass_dark"

		if not patch_key.is_empty():
			var ptex: Texture2D = _decal_textures.get(patch_key)
			if ptex != null:
				var pworld: Vector2 = IsoCoordinates.grid_to_screen(Vector2(coords) + Vector2(px_off, py_off), _tile_size)
				_decals.append({
					"tex": ptex,
					"pos": (pworld - Vector2(ptex.get_width() * 0.5, ptex.get_height() * 0.5)).round(),
					"tint": Color(1.0, 1.0, 1.0, 0.72),
				})

	# Second pass: crisp foreground ground details (tufts, flowers, ferns, leaves, pebbles)
	for tile in _tiles:
		var coords: Vector2i = tile["coords"]
		var kind: int = tile["kind"]
		var roll: float = _hash2(coords.x, coords.y, 509)
		var rx: float = lerpf(0.24, 0.76, _hash2(coords.x, coords.y, 613))
		var ry: float = lerpf(0.24, 0.76, _hash2(coords.x, coords.y, 719))
		var grid_pt := Vector2(float(coords.x) + rx, float(coords.y) + ry)

		# Keep decorations clear of tree trunks and boulder bases
		var blocked := false
		for occupied in avoid_grid_positions:
			if grid_pt.distance_to(occupied) < 0.72:
				blocked = true
				break
		if blocked:
			continue

		var decal_key: String = ""
		var decal_tint := Color.WHITE

		if kind == TileKind.DIRT_0 or kind == TileKind.DIRT_1:
			if roll < 0.16:
				decal_key = "pebbles"
			elif roll < 0.24:
				decal_key = "leaves"
		elif kind == TileKind.STONE_0 or kind == TileKind.STONE_1:
			if roll < 0.14:
				decal_key = "pebbles"
			elif kind == TileKind.STONE_1 and roll < 0.24:
				decal_key = "clover"
		else:
			# Grass tiles: varied deterministic ground vegetation without overcrowding
			var borders_dirt: bool = _has_neighbor_kind(kind_map, coords, TileKind.DIRT_0) or _has_neighbor_kind(kind_map, coords, TileKind.DIRT_1)
			if borders_dirt and roll < 0.28:
				decal_key = "tuft_0" if roll < 0.16 else "tuft_1"
			elif roll < 0.16:
				decal_key = "tuft_0" if roll < 0.09 else "tuft_1"
			elif roll < 0.23:
				decal_key = "clover"
			elif roll < 0.29:
				decal_key = "fern"
			elif roll < 0.35:
				decal_key = "flower_cream" if roll < 0.32 else "flower_gold"
			elif kind == TileKind.GRASS_1 and roll < 0.42:
				decal_key = "leaves"
			elif roll < 0.40:
				decal_key = "leaves"

		if decal_key.is_empty():
			continue

		var tex: Texture2D = _decal_textures.get(decal_key)
		if tex == null:
			continue

		var world_pt: Vector2 = IsoCoordinates.grid_to_screen(grid_pt, _tile_size)
		var draw_pos := world_pt - Vector2(tex.get_width() * 0.5, tex.get_height() * 0.78)
		_decals.append({
			"tex": tex,
			"pos": draw_pos.round(),
			"tint": decal_tint,
		})


func _has_neighbor_kind(kind_map: Dictionary, coords: Vector2i, target_kind: int) -> bool:
	for offset in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if kind_map.get(coords + offset, -1) == target_kind:
			return true
	return false


func _pick_tile_kind(coords: Vector2i) -> int:
	var h: float = _hash2(coords.x, coords.y, 73)
	var fx: float = float(coords.x)
	var fy: float = float(coords.y)
	var p := Vector2(fx, fy)

	# Central organic campsite clearing around (0.5, 0.5)
	var angle_center: float = atan2(fy - 0.5, fx - 0.5)
	var clearing_rad: float = 1.75 + 0.30 * sin(angle_center * 3.0 + 0.4)
	if p.distance_to(Vector2(0.5, 0.5)) < clearing_rad:
		return TileKind.DIRT_0 if h < 0.6 else TileKind.DIRT_1

	# Organic, connected winding dirt paths across the island
	var main_d: float = _distance_to_polyline(p, MAIN_PATH_POINTS)
	var spur_d: float = _distance_to_polyline(p, SPUR_PATH_POINTS)
	var path_wobble: float = 0.14 * sin(fx * 0.9 - fy * 0.7)
	if minf(main_d, spur_d) < (0.86 + path_wobble):
		return TileKind.DIRT_0 if h < 0.58 else TileKind.DIRT_1

	# Organic stone outcrops in north-west and east
	var nw_angle: float = atan2(fy + 5.0, fx + 5.5)
	if p.distance_to(Vector2(-5.5, -5.0)) < (2.15 + 0.35 * sin(nw_angle * 3.0)):
		return TileKind.STONE_1 if h < 0.48 else TileKind.STONE_0

	var e_angle: float = atan2(fy + 3.5, fx - 5.2)
	if p.distance_to(Vector2(5.2, -3.5)) < (1.85 + 0.30 * cos(e_angle * 3.0)):
		return TileKind.STONE_0 if h < 0.55 else TileKind.STONE_1

	# Irregular natural meadow grass patches (no checkerboard)
	var macro: float = sin(fx * 0.38 + cos(fy * 0.32)) * 0.65 + cos(fy * 0.42 - fx * 0.25) * 0.35
	var patch_val: float = macro + (h - 0.5) * 0.55
	if patch_val < -0.32:
		return TileKind.GRASS_1
	if patch_val > 0.34:
		return TileKind.GRASS_2
	if h > 0.76:
		return TileKind.GRASS_3
	return TileKind.GRASS_0


func _distance_to_polyline(point: Vector2, polyline: Array[Vector2]) -> float:
	var best: float = 9999.0
	for i in range(polyline.size() - 1):
		var seg_a: Vector2 = polyline[i]
		var seg_b: Vector2 = polyline[i + 1]
		var closest: Vector2 = Geometry2D.get_closest_point_to_segment(point, seg_a, seg_b)
		best = minf(best, point.distance_to(closest))
	return best


func _pick_tile_tint(coords: Vector2i) -> Color:
	var n: float = _hash2(coords.x, coords.y, 197)
	var v: float = lerpf(0.985, 1.015, n)
	var warm: float = lerpf(-0.006, 0.006, _hash2(coords.x, coords.y, 311))
	return Color(v + warm, v, v - warm, 1.0)


func _hash2(x: int, y: int, seed_offset: int) -> float:
	var n: int = x * 374761393 + y * 668265263 + seed_offset * 1442695041
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return float(n & 0x7fffffff) / 2147483647.0
