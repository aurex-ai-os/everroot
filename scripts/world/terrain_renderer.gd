class_name TerrainRenderer
extends Node2D
## Phase 1 hand-painted isometric cube terrain & micro-detail decal renderer.
##
## Uses CanvasTexture (diffuse + normal_texture with Nearest filtering) so Godot
## DirectionalLight2D and PointLight2D illuminate cube faces and stones at 60 FPS in
## a single cached draw pass, independent of future TileMapLayer streaming.

enum TileKind {
	GRASS_LIGHT,
	GRASS_MEDIUM,
	GRASS_DARK,
	GRASS_WILDFLOWER_WHITE,
	GRASS_DANDELION,
	GRASS_CLOVER,
	GRASS_MOSSY,
	DIRT_PACKED,
	DIRT_LIGHT,
	DIRT_DARK,
	DIRT_PEBBLES,
	DIRT_EDGE_A,
	DIRT_EDGE_B,
	STONE_COBBLE,
	STONE_MOSSY,
	STONE_FLAGSTONE,
	STONE_EDGE_GRASS,
	STONE_ROCKY,
	SAND_SHORE,
	WATER_RIVER,
	WATER_SHORE,
}

const CUBE_OKLAB_SHADER := preload("res://shaders/terrain_cube_oklab.gdshader")

var _tile_textures: Dictionary = {}
var _decal_textures: Dictionary = {}
var _tile_size: Vector2 = IsoCoordinates.DEFAULT_TILE_SIZE
var _tiles: Array[Dictionary] = []
var _decals: Array[Dictionary] = []
var _water_tiles: Array[Vector2i] = []
var _water_tile_set: Dictionary = {}

const HD_ASSET_SCALE: float = 3.0


func _ready() -> void:
	_load_textures()
	if material == null:
		var mat := ShaderMaterial.new()
		mat.shader = CUBE_OKLAB_SHADER
		material = mat


func _make_canvas_tex(base_path: String) -> CanvasTexture:
	var ctex := CanvasTexture.new()
	ctex.diffuse_texture = load(base_path + ".png") as Texture2D
	ctex.normal_texture = load(base_path + "_n.png") as Texture2D
	ctex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	return ctex


func _load_textures() -> void:
	if not _tile_textures.is_empty():
		return
	_tile_textures = {
		TileKind.GRASS_LIGHT: _make_canvas_tex("res://assets/terrain/grass_light"),
		TileKind.GRASS_MEDIUM: _make_canvas_tex("res://assets/terrain/grass_medium"),
		TileKind.GRASS_DARK: _make_canvas_tex("res://assets/terrain/grass_dark"),
		TileKind.GRASS_WILDFLOWER_WHITE: _make_canvas_tex("res://assets/terrain/grass_wildflower_white"),
		TileKind.GRASS_DANDELION: _make_canvas_tex("res://assets/terrain/grass_dandelion"),
		TileKind.GRASS_CLOVER: _make_canvas_tex("res://assets/terrain/grass_clover"),
		TileKind.GRASS_MOSSY: _make_canvas_tex("res://assets/terrain/grass_mossy"),
		TileKind.DIRT_PACKED: _make_canvas_tex("res://assets/terrain/dirt_packed"),
		TileKind.DIRT_LIGHT: _make_canvas_tex("res://assets/terrain/dirt_light"),
		TileKind.DIRT_DARK: _make_canvas_tex("res://assets/terrain/dirt_dark"),
		TileKind.DIRT_PEBBLES: _make_canvas_tex("res://assets/terrain/dirt_pebbles"),
		TileKind.DIRT_EDGE_A: _make_canvas_tex("res://assets/terrain/dirt_edge_grass_a"),
		TileKind.DIRT_EDGE_B: _make_canvas_tex("res://assets/terrain/dirt_edge_grass_b"),
		TileKind.STONE_COBBLE: _make_canvas_tex("res://assets/terrain/stone_cobble"),
		TileKind.STONE_MOSSY: _make_canvas_tex("res://assets/terrain/stone_mossy"),
		TileKind.STONE_FLAGSTONE: _make_canvas_tex("res://assets/terrain/stone_flagstone"),
		TileKind.STONE_EDGE_GRASS: _make_canvas_tex("res://assets/terrain/stone_edge_grass"),
		TileKind.STONE_ROCKY: _make_canvas_tex("res://assets/terrain/stone_rocky"),
		TileKind.SAND_SHORE: _make_canvas_tex("res://assets/terrain/sand_shore"),
		TileKind.WATER_RIVER: _make_canvas_tex("res://assets/terrain/water_river"),
		TileKind.WATER_SHORE: _make_canvas_tex("res://assets/terrain/water_shore"),
	}
	_decal_textures = {
		"tuft_0": load("res://assets/terrain/decal_grass_tuft_0.png") as Texture2D,
		"tuft_1": load("res://assets/terrain/decal_grass_tuft_1.png") as Texture2D,
		"pebbles_0": load("res://assets/terrain/decal_pebbles_0.png") as Texture2D,
		"pebbles_1": load("res://assets/terrain/decal_pebbles_1.png") as Texture2D,
		"clover": load("res://assets/terrain/decal_clover.png") as Texture2D,
		"mushrooms": load("res://assets/terrain/decal_mushrooms.png") as Texture2D,
		"fern": load("res://assets/terrain/decal_fern.png") as Texture2D,
		"leaves": load("res://assets/terrain/decal_leaves.png") as Texture2D,
		"flower_cream": load("res://assets/terrain/decal_flower_cream.png") as Texture2D,
		"flower_gold": load("res://assets/terrain/decal_flower_gold.png") as Texture2D,
	}


## Generates deterministic organic island tiles and micro-detail decals, then caches draw commands.
func generate_terrain(
	_grid_min: Vector2i,
	_grid_max: Vector2i,
	tile_size: Vector2,
	avoid_grid_positions: Array[Vector2] = []
) -> void:
	_load_textures()
	_tile_size = tile_size
	_tiles.clear()
	_decals.clear()
	_water_tiles.clear()
	_water_tile_set.clear()

	var base_kind_map: Dictionary = {}

	# First pass: classify core material per organic island tile
	for y in range(IslandLayout.SCAN_MIN.y, IslandLayout.SCAN_MAX.y + 1):
		for x in range(IslandLayout.SCAN_MIN.x, IslandLayout.SCAN_MAX.x + 1):
			var coords := Vector2i(x, y)
			if not IslandLayout.is_island_tile(coords):
				continue
			base_kind_map[coords] = _pick_base_tile_kind(coords)

	# Second pass: apply directional dirt/stone-to-grass border transitions and sort back-to-front
	for y in range(IslandLayout.SCAN_MIN.y, IslandLayout.SCAN_MAX.y + 1):
		for x in range(IslandLayout.SCAN_MIN.x, IslandLayout.SCAN_MAX.x + 1):
			var coords := Vector2i(x, y)
			if not base_kind_map.has(coords):
				continue
			var kind: int = _apply_transition_variant(coords, int(base_kind_map[coords]), base_kind_map)
			var tint: Color = _pick_tile_tint(coords)
			var draw_origin: Vector2 = IsoCoordinates.grid_to_screen(Vector2(coords), _tile_size)
			draw_origin.x -= _tile_size.x * 0.5
			_tiles.append({
				"coords": coords,
				"kind": kind,
				"tint": tint,
				"pos": draw_origin,
			})
			if kind == TileKind.WATER_RIVER or kind == TileKind.WATER_SHORE:
				_water_tiles.append(coords)
				_water_tile_set[coords] = true

	_populate_micro_decals(base_kind_map, avoid_grid_positions)
	queue_redraw()


func _draw() -> void:
	var tile_draw_size := Vector2(_tile_size.x, _tile_size.x * (136.0 / 192.0))
	for tile in _tiles:
		var tex: Texture2D = _tile_textures.get(tile["kind"])
		if tex != null:
			draw_texture_rect(tex, Rect2(tile["pos"], tile_draw_size), false, tile["tint"])

	for decal in _decals:
		var decal_tex: Texture2D = decal["tex"]
		if decal_tex != null:
			draw_texture_rect(decal_tex, Rect2(decal["pos"], decal["size"]), false, decal["tint"])


func _populate_micro_decals(kind_map: Dictionary, avoid_grid_positions: Array[Vector2]) -> void:
	for tile in _tiles:
		var coords: Vector2i = tile["coords"]
		var kind: int = tile["kind"]
		if kind == TileKind.WATER_RIVER or kind == TileKind.WATER_SHORE:
			continue
		var roll: float = _hash2(coords.x, coords.y, 509)
		var rx: float = lerpf(0.22, 0.78, _hash2(coords.x, coords.y, 613))
		var ry: float = lerpf(0.22, 0.78, _hash2(coords.x, coords.y, 719))
		var grid_pt := Vector2(float(coords.x) + rx, float(coords.y) + ry)

		var blocked := false
		for occupied in avoid_grid_positions:
			if grid_pt.distance_to(occupied) < 0.70:
				blocked = true
				break
		if blocked:
			continue

		var decal_key: String = ""
		if kind == TileKind.SAND_SHORE:
			if roll < 0.36:
				decal_key = "pebbles_0" if roll < 0.18 else "pebbles_1"
		elif _is_dirt(kind):
			if roll < 0.18:
				decal_key = "pebbles_0" if roll < 0.09 else "pebbles_1"
			elif roll < 0.28:
				decal_key = "leaves"
		elif _is_stone(kind):
			if roll < 0.08:
				decal_key = "pebbles_1"
			elif roll < 0.14:
				decal_key = "clover"
		elif kind == TileKind.GRASS_LIGHT or kind == TileKind.GRASS_MEDIUM or kind == TileKind.GRASS_DARK:
			if roll < 0.08:
				decal_key = "tuft_0" if roll < 0.04 else "tuft_1"
			elif roll < 0.14:
				decal_key = "clover"
			elif roll < 0.18:
				decal_key = "leaves"

		if decal_key.is_empty():
			continue

		var tex: Texture2D = _decal_textures.get(decal_key)
		if tex == null:
			continue

		var world_pt: Vector2 = IsoCoordinates.grid_to_screen(grid_pt, _tile_size)
		var decal_size := Vector2(tex.get_width(), tex.get_height()) / HD_ASSET_SCALE
		var draw_pos := world_pt - Vector2(decal_size.x * 0.5, decal_size.y * 0.78)
		_decals.append({
			"tex": tex,
			"pos": draw_pos,
			"size": decal_size,
			"tint": Color.WHITE,
		})


func _apply_transition_variant(coords: Vector2i, kind: int, kind_map: Dictionary) -> int:
	if _is_dirt(kind):
		var grass_nw: bool = _is_grass(int(kind_map.get(coords + Vector2i(-1, 0), -1)))
		var grass_ne: bool = _is_grass(int(kind_map.get(coords + Vector2i(0, -1), -1)))
		if grass_nw and not grass_ne and _hash2(coords.x, coords.y, 811) < 0.65:
			return TileKind.DIRT_EDGE_A
		if grass_ne and not grass_nw and _hash2(coords.x, coords.y, 821) < 0.65:
			return TileKind.DIRT_EDGE_B
	elif _is_stone(kind):
		var grass_nw_s: bool = _is_grass(int(kind_map.get(coords + Vector2i(-1, 0), -1)))
		if grass_nw_s and _hash2(coords.x, coords.y, 839) < 0.55:
			return TileKind.STONE_EDGE_GRASS
	elif kind == TileKind.WATER_RIVER:
		var land_nw: bool = int(kind_map.get(coords + Vector2i(-1, 0), TileKind.WATER_RIVER)) != TileKind.WATER_RIVER
		var land_ne: bool = int(kind_map.get(coords + Vector2i(0, -1), TileKind.WATER_RIVER)) != TileKind.WATER_RIVER
		if land_nw or land_ne:
			return TileKind.WATER_SHORE
	return kind


func _pick_base_tile_kind(coords: Vector2i) -> int:
	var h: float = _hash2(coords.x, coords.y, 73)
	var fx: float = float(coords.x)
	var fy: float = float(coords.y)
	var p := Vector2(fx, fy)

	# Central stone plaza around the Crystal Shrine at (0.0, -0.5)
	if p.distance_to(Vector2(0.0, -0.3)) < 1.95:
		if h < 0.35:
			return TileKind.STONE_FLAGSTONE
		if h < 0.65:
			return TileKind.STONE_MOSSY
		return TileKind.STONE_COBBLE

	# Organic winding dirt trails leading from the central plaza
	var main_d: float = _distance_to_polyline(p, IslandLayout.MAIN_PATH_POINTS)
	var spur_d: float = _distance_to_polyline(p, IslandLayout.SPUR_PATH_POINTS)
	var wobble: float = 0.14 * sin(fx * 0.9 - fy * 0.7)
	if minf(main_d, spur_d) < (0.88 + wobble):
		if h < 0.55:
			return TileKind.DIRT_PACKED
		if h < 0.82:
			return TileKind.DIRT_LIGHT
		return TileKind.DIRT_DARK

	# Serene shallow spring pond & sandy shore nested at the SW carved bay
	var pond_d: float = p.distance_to(Vector2(-3.2, 4.4))
	if pond_d < 1.48:
		return TileKind.WATER_RIVER
	if pond_d < 2.25:
		return TileKind.SAND_SHORE

	# Stone outcrops in north-west cove and eastern promontory
	if p.distance_to(Vector2(-4.8, -4.5)) < 1.85:
		return TileKind.STONE_MOSSY if h < 0.52 else TileKind.STONE_FLAGSTONE
	if p.distance_to(Vector2(7.6, 0.8)) < 1.95:
		if h < 0.34:
			return TileKind.STONE_ROCKY
		return TileKind.STONE_COBBLE if h < 0.68 else TileKind.STONE_MOSSY

	# Rich natural grass variations in organic clusters
	var macro: float = sin(fx * 0.38 + cos(fy * 0.32)) * 0.65 + cos(fy * 0.42 - fx * 0.25) * 0.35
	var patch: float = macro + (h - 0.5) * 0.55
	if patch < -0.34:
		if h > 0.86:
			return TileKind.GRASS_MOSSY
		return TileKind.GRASS_DARK if h < 0.52 else TileKind.GRASS_CLOVER
	if patch > 0.34:
		return TileKind.GRASS_LIGHT
	if h > 0.86:
		return TileKind.GRASS_WILDFLOWER_WHITE
	if h > 0.74:
		return TileKind.GRASS_DANDELION
	if h > 0.60:
		return TileKind.GRASS_CLOVER
	return TileKind.GRASS_MEDIUM


func is_water_at_grid(grid_pos: Vector2) -> bool:
	var cell := Vector2i(floori(grid_pos.x), floori(grid_pos.y))
	return _water_tile_set.has(cell)


## Returns normalized water depth [0.0..1.0] at grid_pos (0.0 on dry land or wooden bridge).
func get_water_depth_at_grid(grid_pos: Vector2) -> float:
	if IslandLayout.is_on_bridge(grid_pos):
		return 0.0
	if not is_water_at_grid(grid_pos):
		return 0.0
	var d: float = grid_pos.distance_to(Vector2(-3.2, 4.4))
	return clampf(1.0 - (d / 1.55) * 0.65, 0.35, 1.0)


func get_water_tiles() -> Array[Vector2i]:
	return _water_tiles


func get_water_tile_set() -> Dictionary:
	return _water_tile_set


func _is_grass(kind: int) -> bool:
	return kind >= TileKind.GRASS_LIGHT and kind <= TileKind.GRASS_MOSSY


func _is_dirt(kind: int) -> bool:
	return kind >= TileKind.DIRT_PACKED and kind <= TileKind.DIRT_EDGE_B


func _is_stone(kind: int) -> bool:
	return kind >= TileKind.STONE_COBBLE and kind <= TileKind.STONE_ROCKY


func _distance_to_polyline(point: Vector2, polyline: Array[Vector2]) -> float:
	var best: float = 9999.0
	for i in range(polyline.size() - 1):
		var closest: Vector2 = Geometry2D.get_closest_point_to_segment(point, polyline[i], polyline[i + 1])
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
