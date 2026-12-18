class_name PrototypeWorld
extends Node2D
## Coordinates the Phase 1 organic isometric island, terrain, directional lighting,
## ground-plane shadows, depth-sorted player, landmarks, and vegetation/rock placements.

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

var _last_player_tile: Vector2i = Vector2i(99999, 99999)


func _ready() -> void:
	if config == null:
		config = load("res://resources/default_world_config.tres") as WorldConfig
	if config == null:
		config = WorldConfig.new()

	_populate_environment_objects()
	_setup_terrain_and_grid()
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
	var occupied: Array[Vector2] = []
	for child in _depth_sorter.get_children():
		if child is PrototypeObject:
			occupied.append((child as PrototypeObject).grid_position)
		elif child is LandmarkLight:
			occupied.append((child as LandmarkLight).grid_position)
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
	_player.set_grid_position(Vector2(0.5, 1.4))
	_last_player_tile = _player.get_current_tile()
	_debug_grid.set_highlighted_tile(_last_player_tile)


func _populate_environment_objects() -> void:
	# Central focal landmark: glowing Cyan Crystal Shrine on the central stone plaza
	var shrine := SHRINE_SCENE.instantiate() as LandmarkLight
	shrine.collision_radius_grid = 0.40
	_depth_sorter.add_child(shrine)
	shrine.configure(Vector2(0.2, -0.3))

	# Animated Oklab-decoded campfire hearth (isonomicon Fire) along south meadow trail
	var campfire := CAMPFIRE_SCENE.instantiate() as LandmarkLight
	campfire.light_phase = 0.6
	campfire.collision_radius_grid = 0.30
	_depth_sorter.add_child(campfire)
	campfire.configure(Vector2(2.3, 3.1))

	# Warm amber path lanterns guiding movement along winding dirt trails
	var lantern_positions: Array[Vector2] = [
		Vector2(-2.3, -1.2),
		Vector2(4.2, 0.2),
	]
	for idx in range(lantern_positions.size()):
		var lantern := LANTERN_SCENE.instantiate() as LandmarkLight
		lantern.light_phase = float(idx) * 1.7
		lantern.collision_radius_grid = 0.18
		_depth_sorter.add_child(lantern)
		lantern.configure(lantern_positions[idx])

	# Curated placements across the organic carved island silhouette
	var tree_specs: Array[Dictionary] = [
		{"pos": Vector2(-1.6, -1.7), "size": PrototypeObject.SizeVariant.LARGE, "veg": "ancient_moss_tree", "scale": 1.00, "flip": false, "tint": Color(1.0, 1.0, 1.0)},
		{"pos": Vector2(2.6, -0.8), "size": PrototypeObject.SizeVariant.MEDIUM, "veg": "birch_tree", "scale": 0.98, "flip": true, "tint": Color(0.99, 1.01, 0.98)},
		{"pos": Vector2(-0.6, 2.7), "size": PrototypeObject.SizeVariant.SMALL, "veg": "sapling", "scale": 1.02, "flip": false, "tint": Color(1.01, 1.0, 0.97)},
		{"pos": Vector2(3.6, 2.4), "size": PrototypeObject.SizeVariant.LARGE, "veg": "oak_wide", "scale": 0.97, "flip": true, "tint": Color(0.98, 1.0, 0.97)},
		{"pos": Vector2(-2.9, 1.2), "size": PrototypeObject.SizeVariant.MEDIUM, "veg": "blossom_tree", "scale": 1.00, "flip": false, "tint": Color(1.0, 0.99, 0.98)},
		{"pos": Vector2(0.4, -3.4), "size": PrototypeObject.SizeVariant.MEDIUM, "veg": "spruce_dark", "scale": 0.96, "flip": true, "tint": Color(1.0, 1.01, 0.99)},
		{"pos": Vector2(-4.4, -3.2), "size": PrototypeObject.SizeVariant.MEDIUM, "veg": "autumn_oak", "scale": 1.02, "flip": false, "tint": Color(1.0, 0.99, 0.96)},
		{"pos": Vector2(1.5, -7.8), "size": PrototypeObject.SizeVariant.LARGE, "veg": "pine_tall", "scale": 1.04, "flip": false, "tint": Color(0.98, 1.0, 0.97)},
		{"pos": Vector2(-6.2, -1.4), "size": PrototypeObject.SizeVariant.SMALL, "veg": "berry_bush", "scale": 0.98, "flip": false, "tint": Color(1.01, 1.0, 0.98)},
		{"pos": Vector2(6.4, -1.8), "size": PrototypeObject.SizeVariant.LARGE, "veg": "gnarled_mushroom_tree", "scale": 1.00, "flip": false, "tint": Color(1.0, 1.0, 0.98)},
		{"pos": Vector2(-5.6, 2.8), "size": PrototypeObject.SizeVariant.MEDIUM, "veg": "oak_medium", "scale": 0.96, "flip": false, "tint": Color(1.0, 0.99, 0.96)},
		{"pos": Vector2(8.6, 1.8), "size": PrototypeObject.SizeVariant.LARGE, "veg": "pine_tall", "scale": 1.02, "flip": true, "tint": Color(0.98, 1.0, 0.97)},
		{"pos": Vector2(7.1, 1.5), "size": PrototypeObject.SizeVariant.SMALL, "veg": "fern_clump", "scale": 1.00, "flip": true, "tint": Color(1.0, 1.01, 0.98)},
		{"pos": Vector2(5.2, 3.8), "size": PrototypeObject.SizeVariant.MEDIUM, "veg": "autumn_oak", "scale": 1.00, "flip": true, "tint": Color(0.99, 1.0, 0.97)},
		{"pos": Vector2(1.6, 6.2), "size": PrototypeObject.SizeVariant.SMALL, "veg": "leaf_bush", "scale": 0.96, "flip": false, "tint": Color(1.01, 1.0, 0.98)},
		{"pos": Vector2(-2.4, -7.4), "size": PrototypeObject.SizeVariant.MEDIUM, "veg": "oak_medium", "scale": 1.00, "flip": true, "tint": Color(0.99, 1.01, 0.98)},
		{"pos": Vector2(2.3, 4.9), "size": PrototypeObject.SizeVariant.SMALL, "veg": "hollow_stump", "scale": 1.00, "flip": false, "tint": Color(1.0, 1.0, 1.0)},
		{"pos": Vector2(-4.8, 0.8), "size": PrototypeObject.SizeVariant.SMALL, "veg": "mossy_log", "scale": 1.00, "flip": false, "tint": Color(1.0, 1.0, 1.0)},
		{"pos": Vector2(5.5, 1.6), "size": PrototypeObject.SizeVariant.SMALL, "veg": "berry_bush", "scale": 0.96, "flip": true, "tint": Color(1.0, 1.0, 0.98)},
		{"pos": Vector2(-1.1, 4.7), "size": PrototypeObject.SizeVariant.SMALL, "veg": "fern_clump", "scale": 0.95, "flip": false, "tint": Color(1.0, 1.01, 0.98)},
	]

	for i in range(tree_specs.size()):
		var spec: Dictionary = tree_specs[i]
		var tree := TREE_SCENE.instantiate() as PrototypeObject
		_depth_sorter.add_child(tree)
		tree.configure(
			PrototypeObject.Category.TREE,
			spec["size"] as PrototypeObject.SizeVariant,
			spec["pos"] as Vector2,
			float(spec["scale"]),
			bool(spec["flip"]),
			spec["tint"] as Color,
			float(i) * 0.9,
			str(spec.get("veg", ""))
		)

	var rock_specs: Array[Dictionary] = [
		{"pos": Vector2(-1.4, 0.9), "size": PrototypeObject.SizeVariant.SMALL, "scale": 1.00, "flip": false, "tint": Color(1.0, 1.0, 1.0)},
		{"pos": Vector2(1.8, -2.1), "size": PrototypeObject.SizeVariant.LARGE, "scale": 0.96, "flip": false, "tint": Color(0.98, 0.99, 1.0)},
		{"pos": Vector2(-5.5, -4.6), "size": PrototypeObject.SizeVariant.LARGE, "scale": 1.04, "flip": true, "tint": Color(0.97, 0.98, 1.0)},
		{"pos": Vector2(-3.5, -4.5), "size": PrototypeObject.SizeVariant.SMALL, "scale": 0.95, "flip": false, "tint": Color(1.02, 1.01, 1.0)},
		{"pos": Vector2(7.9, 0.6), "size": PrototypeObject.SizeVariant.LARGE, "scale": 0.98, "flip": false, "tint": Color(0.98, 0.98, 0.99)},
		{"pos": Vector2(7.0, 1.4), "size": PrototypeObject.SizeVariant.SMALL, "scale": 1.05, "flip": true, "tint": Color(1.0, 1.01, 1.0)},
		{"pos": Vector2(-3.6, 3.2), "size": PrototypeObject.SizeVariant.SMALL, "scale": 0.96, "flip": true, "tint": Color(0.99, 0.98, 0.97)},
		{"pos": Vector2(3.8, 4.2), "size": PrototypeObject.SizeVariant.SMALL, "scale": 1.02, "flip": false, "tint": Color(1.01, 1.0, 0.99)},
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

	# Isonomicon-adapted woodland wildlife, mossy stone outpost ruin, and camp supply crate
	var prop_specs: Array[Dictionary] = [
		{"pos": Vector2(3.8, -2.0), "size": PrototypeObject.SizeVariant.MEDIUM, "prop": "bare_bear", "scale": 1.00, "flip": true, "tint": Color(1.0, 0.99, 0.97)},
		{"pos": Vector2(7.7, -0.2), "size": PrototypeObject.SizeVariant.LARGE, "prop": "ancient_ruin", "scale": 1.00, "flip": false, "tint": Color(0.96, 0.95, 0.92)},
		{"pos": Vector2(3.0, 2.9), "size": PrototypeObject.SizeVariant.SMALL, "prop": "wooden_crate", "scale": 1.00, "flip": false, "tint": Color(1.0, 0.99, 0.97)},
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
