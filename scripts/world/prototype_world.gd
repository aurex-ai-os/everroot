class_name PrototypeWorld
extends Node2D
## Coordinates the Phase 1 organic isometric island, terrain autotiles,
## 2.5D directional sun & point lighting, dynamic ShadowCasters, depth-sorted entities,
## walkable pond bridge, and grass-only vegetation placement.

const TREE_SCENE: PackedScene = preload("res://scenes/objects/tree.tscn")
const ROCK_SCENE: PackedScene = preload("res://scenes/objects/rock.tscn")
const SHRINE_SCENE: PackedScene = preload("res://scenes/objects/shrine.tscn")
const LANTERN_SCENE: PackedScene = preload("res://scenes/objects/lantern.tscn")
const CAMPFIRE_SCENE: PackedScene = preload("res://scenes/objects/campfire.tscn")

@export var config: WorldConfig

@onready var _terrain_renderer: TerrainRenderer = $GroundLayer/TerrainRenderer
@onready var _water_surface: WaterSurface = $GroundLayer/WaterSurface
@onready var _debug_grid: DebugGrid = $GroundLayer/DebugGrid
@onready var _depth_sorter: DepthSorter = $SortableEntities
@onready var _player: PrototypePlayer = $SortableEntities/PrototypePlayer
@onready var _sort_diagnostics: SortDiagnostics = $ForegroundLayer/SortDiagnostics
@onready var _lighting: WorldLighting = $WorldLighting
@onready var _weather: WeatherController = get_node_or_null("ForegroundLayer/WeatherController")

var _last_player_tile: Vector2i = Vector2i(99999, 99999)


func _ready() -> void:
	if config == null:
		config = load("res://resources/default_world_config.tres") as WorldConfig
	if config == null:
		config = WorldConfig.new()

	# Generate terrain first so grass-only tree placement queries are exact
	_setup_terrain_and_grid()
	_populate_environment_objects()
	_setup_player()
	_depth_sorter.sort_now()


func _process(_delta: float) -> void:
	if _player != null:
		if _debug_grid != null:
			var current_tile: Vector2i = _player.get_current_tile()
			if current_tile != _last_player_tile:
				_last_player_tile = current_tile
				_debug_grid.set_highlighted_tile(current_tile)
		if _water_surface != null:
			_water_surface.set_player_wake(_player.global_position, _player.water_depth, _player.get_speed_normalized())


func _setup_terrain_and_grid() -> void:
	var occupied: Array[Vector2] = [Vector2(0.5, -0.5), Vector2(2.5, 3.5), Vector2(5.5, 1.5)]
	_terrain_renderer.generate_terrain(IslandLayout.SCAN_MIN, IslandLayout.SCAN_MAX, config.tile_size, occupied)
	if _water_surface != null:
		_water_surface.configure_water_tiles(_terrain_renderer.get_water_tiles(), _terrain_renderer.get_water_tile_set(), config.tile_size)
	_debug_grid.configure(IslandLayout.SCAN_MIN, IslandLayout.SCAN_MAX, config.tile_size)
	_debug_grid.visible = false


func _setup_player() -> void:
	if _player == null:
		return
	_player.tile_size = config.tile_size
	_player.walk_speed = config.player_walk_speed
	_player.run_speed = config.player_run_speed
	_player.bounds_min = Vector2(IslandLayout.SCAN_MIN) + Vector2(0.35, 0.35)
	_player.bounds_max = Vector2(IslandLayout.SCAN_MAX) + Vector2(0.65, 0.65)
	_player.restrict_to_island = true
	_player.set_grid_position(Vector2(0.5, 1.5))
	_last_player_tile = _player.get_current_tile()
	_debug_grid.set_highlighted_tile(_last_player_tile)


func _populate_environment_objects() -> void:
	# Central focal landmark: warm illustrated Stone & Amber Lantern Shrine on the central stone plaza
	var shrine := SHRINE_SCENE.instantiate() as LandmarkLight
	shrine.collision_radius_grid = 0.28
	shrine.light_local_pos = Vector2(0.0, -34.0)
	_depth_sorter.add_child(shrine)
	shrine.configure(Vector2(0.5, -0.5))

	# Illustrated campfires along main trail & eastern stone terrace
	var campfire_cauldron := CAMPFIRE_SCENE.instantiate() as LandmarkLight
	campfire_cauldron.light_phase = 0.6
	campfire_cauldron.collision_radius_grid = 0.40
	campfire_cauldron.ao_scale = Vector2(1.06, 0.72)
	campfire_cauldron.is_campfire = true
	campfire_cauldron.light_local_pos = Vector2(0.0, -16.0)
	_depth_sorter.add_child(campfire_cauldron)
	campfire_cauldron.configure(Vector2(2.5, 3.5))

	var campfire_stone := CAMPFIRE_SCENE.instantiate() as LandmarkLight
	campfire_stone.diffuse_path = "res://assets/environment/campfire_stonepit.png"
	campfire_stone.normal_path = "res://assets/environment/campfire_stonepit_n.png"
	campfire_stone.sprite_offset = Vector2(-22.0, -39.0)
	campfire_stone.light_phase = 2.1
	campfire_stone.collision_radius_grid = 0.40
	campfire_stone.ao_scale = Vector2(1.06, 0.72)
	campfire_stone.is_campfire = true
	campfire_stone.light_local_pos = Vector2(-6.0, -16.0)
	_depth_sorter.add_child(campfire_stone)
	campfire_stone.configure(Vector2(6.5, 2.5))

	# Illustrated warm amber lanterns along trails and central plaza
	var lantern_configs: Array[Dictionary] = [
		{
			"pos": Vector2(-1.5, -2.5),
			"diff": "res://assets/environment/lantern_stone.png",
			"norm": "res://assets/environment/lantern_stone_n.png",
			"offset": Vector2(-11.83, -61.0),
			"ao_scale": Vector2(0.56, 0.40),
			"light_pos": Vector2(0.0, -40.0),
			"radius": 0.22,
		},
		{
			"pos": Vector2(4.5, -1.5),
			"diff": "res://assets/environment/lantern_branch.png",
			"norm": "res://assets/environment/lantern_branch_n.png",
			"offset": Vector2(-10.83, -57.33),
			"ao_scale": Vector2(0.46, 0.34),
			"light_pos": Vector2(18.0, -28.0),
			"radius": 0.18,
		},
		{
			"pos": Vector2(0.5, 2.5),
			"diff": "res://assets/environment/lantern_post.png",
			"norm": "res://assets/environment/lantern_post_n.png",
			"offset": Vector2(-5.33, -57.33),
			"ao_scale": Vector2(0.42, 0.32),
			"light_pos": Vector2(14.0, -29.0),
			"radius": 0.18,
		},
	]
	for idx in range(lantern_configs.size()):
		var lc: Dictionary = lantern_configs[idx]
		var lantern := LANTERN_SCENE.instantiate() as LandmarkLight
		lantern.diffuse_path = str(lc["diff"])
		lantern.normal_path = str(lc["norm"])
		lantern.sprite_offset = lc["offset"] as Vector2
		lantern.ao_scale = lc["ao_scale"] as Vector2
		lantern.light_local_pos = lc["light_pos"] as Vector2
		lantern.light_phase = float(idx) * 1.7
		lantern.collision_radius_grid = float(lc["radius"])
		_depth_sorter.add_child(lantern)
		lantern.configure(lc["pos"] as Vector2)

	# Tile-aligned cohesive pines and stumps strictly restricted to GRASS tiles
	var tree_specs: Array[Dictionary] = [
		{"pos": Vector2(-5.5, -0.5), "size": PrototypeObject.SizeVariant.LARGE, "veg": "pine_autumn", "scale": 1.00, "flip": false, "tint": Color(1.0, 1.0, 1.0)},
		{"pos": Vector2(2.5, -2.5), "size": PrototypeObject.SizeVariant.MEDIUM, "veg": "pine_olive", "scale": 1.00, "flip": false, "tint": Color(1.0, 1.0, 0.99)},
		{"pos": Vector2(-2.5, 7.5), "size": PrototypeObject.SizeVariant.SMALL, "veg": "pine_sapling", "scale": 1.00, "flip": false, "tint": Color(1.0, 1.0, 0.99)},
		{"pos": Vector2(4.5, 3.5), "size": PrototypeObject.SizeVariant.MEDIUM, "veg": "pine_olive", "scale": 1.02, "flip": true, "tint": Color(0.99, 1.0, 0.98)},
		{"pos": Vector2(-1.5, 6.5), "size": PrototypeObject.SizeVariant.SMALL, "veg": "pine_sapling", "scale": 0.96, "flip": true, "tint": Color(1.0, 1.0, 0.98)},
		{"pos": Vector2(-0.5, -4.5), "size": PrototypeObject.SizeVariant.MEDIUM, "veg": "pine_olive", "scale": 0.98, "flip": false, "tint": Color(1.0, 1.0, 0.99)},
		{"pos": Vector2(-2.5, -5.5), "size": PrototypeObject.SizeVariant.LARGE, "veg": "pine_autumn", "scale": 1.02, "flip": false, "tint": Color(1.0, 1.0, 0.98)},
		{"pos": Vector2(1.5, -6.5), "size": PrototypeObject.SizeVariant.LARGE, "veg": "pine_autumn", "scale": 1.04, "flip": true, "tint": Color(0.99, 1.0, 0.98)},
		{"pos": Vector2(3.5, -4.5), "size": PrototypeObject.SizeVariant.MEDIUM, "veg": "pine_olive", "scale": 1.00, "flip": false, "tint": Color(1.0, 1.0, 0.99)},
		{"pos": Vector2(5.5, -2.5), "size": PrototypeObject.SizeVariant.LARGE, "veg": "pine_autumn", "scale": 1.02, "flip": false, "tint": Color(1.0, 1.0, 0.98)},
		{"pos": Vector2(-5.5, 2.5), "size": PrototypeObject.SizeVariant.MEDIUM, "veg": "pine_olive", "scale": 0.98, "flip": false, "tint": Color(1.0, 1.0, 0.98)},
		{"pos": Vector2(6.5, 3.5), "size": PrototypeObject.SizeVariant.MEDIUM, "veg": "pine_olive", "scale": 1.04, "flip": true, "tint": Color(1.0, 1.0, 0.99)},
		{"pos": Vector2(0.5, 6.5), "size": PrototypeObject.SizeVariant.SMALL, "veg": "pine_sapling", "scale": 1.02, "flip": false, "tint": Color(1.0, 1.0, 0.99)},
		{"pos": Vector2(-0.5, 3.5), "size": PrototypeObject.SizeVariant.SMALL, "veg": "hollow_stump", "scale": 1.00, "flip": false, "tint": Color(1.0, 1.0, 1.0)},
		{"pos": Vector2(-4.5, 0.5), "size": PrototypeObject.SizeVariant.SMALL, "veg": "pine_sapling", "scale": 0.94, "flip": false, "tint": Color(1.0, 1.0, 0.99)},
	]

	for i in range(tree_specs.size()):
		var spec: Dictionary = tree_specs[i]
		var tree_pos: Vector2 = spec["pos"] as Vector2
		if not _terrain_renderer.is_grass_tile_at(tree_pos):
			continue
		var tree := TREE_SCENE.instantiate() as PrototypeObject
		_depth_sorter.add_child(tree)
		tree.configure(
			PrototypeObject.Category.TREE,
			spec["size"] as PrototypeObject.SizeVariant,
			tree_pos,
			float(spec["scale"]),
			bool(spec["flip"]),
			spec["tint"] as Color,
			float(i) * 0.9,
			str(spec.get("veg", ""))
		)

	var rock_specs: Array[Dictionary] = [
		{"pos": Vector2(-3.5, 0.5), "size": PrototypeObject.SizeVariant.SMALL, "scale": 1.00, "flip": false, "tint": Color(1.0, 1.0, 1.0)},
		{"pos": Vector2(1.5, -2.5), "size": PrototypeObject.SizeVariant.LARGE, "scale": 0.98, "flip": false, "tint": Color(0.99, 0.99, 1.0)},
		{"pos": Vector2(-4.5, -4.5), "size": PrototypeObject.SizeVariant.LARGE, "scale": 1.02, "flip": true, "tint": Color(0.98, 0.99, 1.0)},
		{"pos": Vector2(7.5, -0.5), "size": PrototypeObject.SizeVariant.LARGE, "scale": 0.98, "flip": false, "tint": Color(0.99, 0.99, 1.0)},
		{"pos": Vector2(-5.5, 1.5), "size": PrototypeObject.SizeVariant.SMALL, "scale": 0.96, "flip": true, "tint": Color(1.0, 0.99, 0.98)},
		{"pos": Vector2(4.5, 4.5), "size": PrototypeObject.SizeVariant.SMALL, "scale": 1.02, "flip": false, "tint": Color(1.0, 1.0, 0.99)},
	]

	for spec in rock_specs:
		var rock := ROCK_SCENE.instantiate() as PrototypeObject
		_depth_sorter.add_child(rock)
		rock.configure(
			PrototypeObject.Category.ROCK,
			spec["size"] as PrototypeObject.SizeVariant,
			spec["pos"] as Vector2,
			float(spec["scale"]),
			bool(spec["flip"]),
			spec["tint"] as Color,
			0.0
		)

	var prop_specs: Array[Dictionary] = [
		{"pos": Vector2(3.5, -2.5), "size": PrototypeObject.SizeVariant.MEDIUM, "prop": "bare_bear", "scale": 1.00, "flip": true, "tint": Color(1.0, 0.99, 0.97)},
		{"pos": Vector2(7.5, 1.5), "size": PrototypeObject.SizeVariant.LARGE, "prop": "ancient_ruin", "scale": 1.00, "flip": false, "tint": Color(0.96, 0.95, 0.92)},
		{"pos": Vector2(3.5, 3.5), "size": PrototypeObject.SizeVariant.SMALL, "prop": "wooden_crate", "scale": 1.00, "flip": false, "tint": Color(1.0, 0.99, 0.97)},
		{"pos": Vector2(-1.5, 0.5), "size": PrototypeObject.SizeVariant.SMALL, "prop": "wooden_sign", "scale": 1.00, "flip": false, "tint": Color(1.0, 1.0, 0.99)},
		{"pos": Vector2(-5.5, -2.5), "size": PrototypeObject.SizeVariant.MEDIUM, "prop": "wooden_fence", "scale": 1.00, "flip": false, "tint": Color(1.0, 1.0, 0.99)},
	]
	for pspec in prop_specs:
		var prop_obj := ROCK_SCENE.instantiate() as PrototypeObject
		_depth_sorter.add_child(prop_obj)
		prop_obj.configure(
			PrototypeObject.Category.PROP,
			pspec["size"] as PrototypeObject.SizeVariant,
			pspec["pos"] as Vector2,
			float(pspec["scale"]),
			bool(pspec["flip"]),
			pspec["tint"] as Color,
			0.0,
			str(pspec["prop"])
		)


func get_player() -> PrototypePlayer:
	return _player


func get_depth_sorter() -> DepthSorter:
	return _depth_sorter


func get_lighting() -> WorldLighting:
	return _lighting


func get_weather() -> WeatherController:
	return _weather


func cycle_sun_preset() -> WorldLighting.SunPreset:
	if _lighting != null:
		return _lighting.cycle_sun_preset()
	return WorldLighting.SunPreset.MORNING


func toggle_rain() -> bool:
	if _weather != null:
		return _weather.toggle_rain()
	return false


func is_rain_enabled() -> bool:
	return _weather != null and _weather.is_rain_enabled()


func toggle_grid() -> bool:
	_debug_grid.visible = not _debug_grid.visible
	if _debug_grid.visible:
		_debug_grid.queue_redraw()
	return _debug_grid.visible


func is_grid_visible() -> bool:
	return _debug_grid != null and _debug_grid.visible


func toggle_sort_diagnostics() -> bool:
	_sort_diagnostics.visible = not _sort_diagnostics.visible
	if _sort_diagnostics.visible:
		_sort_diagnostics.queue_redraw()
	return _sort_diagnostics.visible


func is_sort_diagnostics_visible() -> bool:
	return _sort_diagnostics != null and _sort_diagnostics.visible
