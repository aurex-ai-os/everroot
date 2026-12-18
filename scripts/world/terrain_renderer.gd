class_name TerrainRenderer
extends Node2D
## Phase 1 isometric cube terrain & neighbor-bitmask autotile renderer.
##
## Uses clean 4-bit neighbor bitmasking for continuous dirt-to-grass paths and
## zero-seam smooth water pond + shoreline borders, paired with CanvasTexture normal maps
## and uniform Oklab cube shading at 60 FPS.

enum MaterialGroup {
	GRASS,
	DIRT,
	STONE,
	WATER,
}

const CUBE_OKLAB_SHADER: Shader = preload("res://shaders/terrain_cube_oklab.gdshader")
const HD_ASSET_SCALE: float = 3.0

var _grass_textures: Array[CanvasTexture] = []
var _stone_textures: Dictionary = {}
var _dirt_mask_textures: Array[CanvasTexture] = []
var _water_mask_textures: Array[CanvasTexture] = []
var _decal_textures: Dictionary = {}

var _tile_size: Vector2 = IsoCoordinates.DEFAULT_TILE_SIZE
var _tiles: Array[Dictionary] = []
var _decals: Array[Dictionary] = []
var _base_group_map: Dictionary = {}
var _water_tiles: Array[Vector2i] = []
var _water_tile_set: Dictionary = {}


func _ready() -> void:
	_load_textures()
	if material == null:
		var mat := ShaderMaterial.new()
		mat.shader = CUBE_OKLAB_SHADER
		material = mat


func _make_canvas_tex(base_path: String) -> CanvasTexture:
	var ctex := CanvasTexture.new()
	ctex.diffuse_texture = load(base_path + ".png") as Texture2D
	if ResourceLoader.exists(base_path + "_n.png"):
		ctex.normal_texture = load(base_path + "_n.png") as Texture2D
	ctex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	return ctex


func _load_textures() -> void:
	if not _dirt_mask_textures.is_empty():
		return

	_grass_textures = [
		_make_canvas_tex("res://assets/terrain/grass_medium"),
		_make_canvas_tex("res://assets/terrain/grass_light"),
		_make_canvas_tex("res://assets/terrain/grass_dark"),
		_make_canvas_tex("res://assets/terrain/grass_clover"),
		_make_canvas_tex("res://assets/terrain/grass_wildflower_white"),
		_make_canvas_tex("res://assets/terrain/grass_dandelion"),
		_make_canvas_tex("res://assets/terrain/grass_mossy"),
	]
	_stone_textures = {
		"cobble": _make_canvas_tex("res://assets/terrain/stone_cobble"),
		"flagstone": _make_canvas_tex("res://assets/terrain/stone_flagstone"),
		"mossy": _make_canvas_tex("res://assets/terrain/stone_mossy"),
	}
	for mask in range(16):
		_dirt_mask_textures.append(_make_canvas_tex("res://assets/terrain/dirt_mask_%02d" % mask))
		_water_mask_textures.append(_make_canvas_tex("res://assets/terrain/water_mask_%02d" % mask))

	_decal_textures = {
		"tuft_0": load("res://assets/terrain/decal_grass_tuft_0.png") as Texture2D,
		"tuft_1": load("res://assets/terrain/decal_grass_tuft_1.png") as Texture2D,
		"clover": load("res://assets/terrain/decal_clover.png") as Texture2D,
		"leaves": load("res://assets/terrain/decal_leaves.png") as Texture2D,
	}


## Generates deterministic organic island tiles using clean 4-bit autotile masks.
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
	_base_group_map.clear()
	_water_tiles.clear()
	_water_tile_set.clear()

	# Pass 1: Assign base material groups across every solid tile of the organic island
	for y in range(IslandLayout.SCAN_MIN.y, IslandLayout.SCAN_MAX.y + 1):
		for x in range(IslandLayout.SCAN_MIN.x, IslandLayout.SCAN_MAX.x + 1):
			var coords := Vector2i(x, y)
			if not IslandLayout.is_island_tile(coords):
				continue
			_base_group_map[coords] = _pick_base_group(coords)

	# Smooth pass: remove any accidental 1-tile isolated dirt speck inside grass
	var to_clean: Array[Vector2i] = []
	for coords_key in _base_group_map.keys():
		var coords: Vector2i = coords_key
		if int(_base_group_map[coords]) != MaterialGroup.DIRT:
			continue
		var dirts_adj: int = 0
		for off in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
			var ng: int = int(_base_group_map.get(coords + off, -1))
			if ng == MaterialGroup.DIRT or ng == MaterialGroup.STONE:
				dirts_adj += 1
		if dirts_adj == 0:
			to_clean.append(coords)
	for c in to_clean:
		_base_group_map[c] = MaterialGroup.GRASS

	# Pass 2: Resolve exact 4-bit autotile masks back-to-front (strictly zero interior seams)
	for y in range(IslandLayout.SCAN_MIN.y, IslandLayout.SCAN_MAX.y + 1):
		for x in range(IslandLayout.SCAN_MIN.x, IslandLayout.SCAN_MAX.x + 1):
			var coords := Vector2i(x, y)
			if not _base_group_map.has(coords):
				continue
			var grp: int = int(_base_group_map[coords])
			var tex: CanvasTexture = _resolve_tile_texture(coords, grp)
			var tint: Color = Color.WHITE if grp == MaterialGroup.WATER else _pick_tile_tint(coords)

			var draw_origin: Vector2 = IsoCoordinates.grid_to_screen(Vector2(coords), _tile_size)
			draw_origin.x -= _tile_size.x * 0.5
			_tiles.append({
				"coords": coords,
				"group": grp,
				"tex": tex,
				"tint": tint,
				"pos": draw_origin,
			})
			if grp == MaterialGroup.WATER:
				_water_tiles.append(coords)
				_water_tile_set[coords] = true

	_populate_micro_decals(avoid_grid_positions)
	queue_redraw()


func _pick_base_group(coords: Vector2i) -> int:
	var p := Vector2(float(coords.x) + 0.5, float(coords.y) + 0.5)

	# Expanded SW Spring Pond Basin: cohesive body of water tiles enclosed by shoreline banks
	if IslandLayout.is_pond_point(p):
		return MaterialGroup.WATER

	# Central Cobblestone Plaza (around warm stone shrine) + NE/SE cobblestone terraces
	if p.distance_to(Vector2(0.5, -0.5)) < 1.85:
		return MaterialGroup.STONE
	if p.distance_to(Vector2(-4.5, -4.5)) < 1.75:
		return MaterialGroup.STONE
	if p.distance_to(Vector2(7.5, 0.5)) < 1.85:
		return MaterialGroup.STONE

	# Wide continuous connected dirt trail network (main path + eastern spur + pond dock approach)
	var main_d: float = _distance_to_polyline(p, IslandLayout.MAIN_PATH_POINTS)
	var spur_d: float = _distance_to_polyline(p, IslandLayout.SPUR_PATH_POINTS)
	var dock_d: float = _distance_to_polyline(p, IslandLayout.DOCK_PATH_POINTS)
	if minf(main_d, minf(spur_d, dock_d)) < 1.25:
		return MaterialGroup.DIRT

	return MaterialGroup.GRASS


func _resolve_tile_texture(coords: Vector2i, grp: int) -> CanvasTexture:
	var h: float = _hash2(coords.x, coords.y, 73)
	match grp:
		MaterialGroup.DIRT:
			# 4-bit autotile mask ONLY where dirt borders GRASS (cobble/water borders stay flush flat dirt!)
			var mask: int = 0
			if _neighbor_is(coords + Vector2i(-1, 0), MaterialGroup.GRASS):
				mask |= 1  # NW grass
			if _neighbor_is(coords + Vector2i(0, -1), MaterialGroup.GRASS):
				mask |= 2  # NE grass
			if _neighbor_is(coords + Vector2i(1, 0), MaterialGroup.GRASS):
				mask |= 4  # SE grass
			if _neighbor_is(coords + Vector2i(0, 1), MaterialGroup.GRASS):
				mask |= 8  # SW grass
			return _dirt_mask_textures[mask]

		MaterialGroup.WATER:
			# 4-bit shoreline mask ONLY where water borders DRY LAND (interior water is mask 00 = seamless flat teal)
			var w_mask: int = 0
			if _neighbor_is_land(coords + Vector2i(-1, 0)):
				w_mask |= 1  # NW shore
			if _neighbor_is_land(coords + Vector2i(0, -1)):
				w_mask |= 2  # NE shore
			if _neighbor_is_land(coords + Vector2i(1, 0)):
				w_mask |= 4  # SE shore
			if _neighbor_is_land(coords + Vector2i(0, 1)):
				w_mask |= 8  # SW shore
			return _water_mask_textures[w_mask]

		MaterialGroup.STONE:
			if h < 0.45:
				return _stone_textures["cobble"]
			if h < 0.78:
				return _stone_textures["flagstone"]
			return _stone_textures["mossy"]

		_:
			# Natural clustered grass variations
			var macro: float = sin(float(coords.x) * 0.38 + cos(float(coords.y) * 0.32)) * 0.65 + cos(float(coords.y) * 0.42 - float(coords.x) * 0.25) * 0.35
			var patch: float = macro + (h - 0.5) * 0.45
			if patch < -0.34:
				return _grass_textures[6] if h > 0.86 else (_grass_textures[2] if h < 0.50 else _grass_textures[3])
			if patch > 0.34:
				return _grass_textures[1]
			if h > 0.84:
				return _grass_textures[4]
			if h > 0.70:
				return _grass_textures[5]
			if h > 0.56:
				return _grass_textures[3]
			return _grass_textures[0]


func _neighbor_is(ncoords: Vector2i, target_group: int) -> bool:
	if not _base_group_map.has(ncoords):
		return false
	return int(_base_group_map[ncoords]) == target_group


func _neighbor_is_land(ncoords: Vector2i) -> bool:
	if not _base_group_map.has(ncoords):
		return false
	return int(_base_group_map[ncoords]) != MaterialGroup.WATER


func _draw() -> void:
	var tile_draw_size := Vector2(_tile_size.x, _tile_size.x * (136.0 / 192.0))
	for tile in _tiles:
		var tex: Texture2D = tile["tex"]
		if tex != null:
			draw_texture_rect(tex, Rect2(tile["pos"], tile_draw_size), false, tile["tint"])

	for decal in _decals:
		var decal_tex: Texture2D = decal["tex"]
		if decal_tex != null:
			draw_texture_rect(decal_tex, Rect2(decal["pos"], decal["size"]), false, decal["tint"])


func _populate_micro_decals(avoid_grid_positions: Array[Vector2]) -> void:
	for tile in _tiles:
		if int(tile["group"]) != MaterialGroup.GRASS:
			continue
		var coords: Vector2i = tile["coords"]
		var roll: float = _hash2(coords.x, coords.y, 509)
		if roll > 0.16:
			continue
		var rx: float = lerpf(0.28, 0.72, _hash2(coords.x, coords.y, 613))
		var ry: float = lerpf(0.28, 0.72, _hash2(coords.x, coords.y, 719))
		var grid_pt := Vector2(float(coords.x) + rx, float(coords.y) + ry)

		var blocked := false
		for occupied in avoid_grid_positions:
			if grid_pt.distance_to(occupied) < 0.75:
				blocked = true
				break
		if blocked:
			continue

		var decal_key := "tuft_0" if roll < 0.06 else ("tuft_1" if roll < 0.11 else "clover")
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


## Queries tile MaterialGroup at any continuous grid coordinate.
func get_material_group_at_grid(grid_pos: Vector2) -> int:
	var cell := Vector2i(floori(grid_pos.x), floori(grid_pos.y))
	return int(_base_group_map.get(cell, -1))


## Returns true strictly when tile at grid_pos is GRASS (used to prevent trees/stumps on stone/dirt/water).
func is_grass_tile_at(grid_pos: Vector2) -> bool:
	return get_material_group_at_grid(grid_pos) == MaterialGroup.GRASS and not IslandLayout.is_on_bridge(grid_pos)


## Returns true when tile at grid_pos is a water tile.
func is_water_at_grid(grid_pos: Vector2) -> bool:
	return get_material_group_at_grid(grid_pos) == MaterialGroup.WATER


## Returns true when grid_pos is blocked by deep water OUTSIDE the wooden bridge/dock.
func is_water_blocked_at_grid(grid_pos: Vector2) -> bool:
	if IslandLayout.is_on_bridge(grid_pos):
		return false
	return is_water_at_grid(grid_pos)


## Returns water depth [0.0..1.0] (always 0.0 when standing on dry land or wooden bridge).
func get_water_depth_at_grid(grid_pos: Vector2) -> float:
	if IslandLayout.is_on_bridge(grid_pos):
		return 0.0
	if not is_water_at_grid(grid_pos):
		return 0.0
	var dx: float = (grid_pos.x - IslandLayout.POND_CENTER.x) / IslandLayout.POND_RADII.x
	var dy: float = (grid_pos.y - IslandLayout.POND_CENTER.y) / IslandLayout.POND_RADII.y
	var d_norm: float = sqrt(dx * dx + dy * dy)
	return clampf(1.0 - d_norm * 0.78, 0.22, 1.0)


func get_water_tiles() -> Array[Vector2i]:
	return _water_tiles


func get_water_tile_set() -> Dictionary:
	return _water_tile_set


func _distance_to_polyline(point: Vector2, polyline: Array[Vector2]) -> float:
	var best: float = 9999.0
	for i in range(polyline.size() - 1):
		var closest: Vector2 = Geometry2D.get_closest_point_to_segment(point, polyline[i], polyline[i + 1])
		best = minf(best, point.distance_to(closest))
	return best


func _pick_tile_tint(coords: Vector2i) -> Color:
	var n: float = _hash2(coords.x, coords.y, 197)
	var v: float = lerpf(0.992, 1.008, n)
	return Color(v, v, v, 1.0)


func _hash2(x: int, y: int, seed_offset: int) -> float:
	var n: int = x * 374761393 + y * 668265263 + seed_offset * 1442695041
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return float(n & 0x7fffffff) / 2147483647.0
