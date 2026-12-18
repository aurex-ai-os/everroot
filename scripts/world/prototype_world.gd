class_name PrototypeWorld
extends Node2D
## Coordinates the Phase 1 isometric test environment: terrain, debug grid,
## depth-sorted player, and varied tree/rock object placements.

const TREE_SCENE: PackedScene = preload("res://scenes/objects/tree.tscn")
const ROCK_SCENE: PackedScene = preload("res://scenes/objects/rock.tscn")

@export var config: WorldConfig

@onready var _terrain_renderer: TerrainRenderer = $GroundLayer/TerrainRenderer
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
	if _player != null and _debug_grid != null:
		var current_tile: Vector2i = _player.get_current_tile()
		if current_tile != _last_player_tile:
			_last_player_tile = current_tile
			_debug_grid.set_highlighted_tile(current_tile)


func _setup_terrain_and_grid() -> void:
	var occupied: Array[Vector2] = []
	for child in _depth_sorter.get_children():
		if child is PrototypeObject:
			occupied.append((child as PrototypeObject).grid_position)
	_terrain_renderer.generate_terrain(config.grid_min, config.grid_max, config.tile_size, occupied)
	_debug_grid.configure(config.grid_min, config.grid_max, config.tile_size)
	_debug_grid.visible = false


func _setup_player() -> void:
	if _player == null:
		return
	_player.tile_size = config.tile_size
	_player.walk_speed = config.player_walk_speed
	_player.run_speed = config.player_run_speed
	_player.bounds_min = Vector2(config.grid_min) + Vector2(0.35, 0.35)
	_player.bounds_max = Vector2(config.grid_max) + Vector2(0.65, 0.65)
	_player.set_grid_position(Vector2(0.5, 0.5))
	_last_player_tile = _player.get_current_tile()
	_debug_grid.set_highlighted_tile(_last_player_tile)


func _populate_environment_objects() -> void:
	# Curated placements spanning all 15 vegetation types across positive and negative
	# coordinates, with open corridors to test depth-sorting from every direction.
	var tree_specs: Array[Dictionary] = [
		{"pos": Vector2(-1.6, -1.7), "size": PrototypeObject.SizeVariant.LARGE, "veg": "ancient_moss_tree", "scale": 1.00, "flip": false, "tint": Color(1.0, 1.0, 1.0)},
		{"pos": Vector2(2.6, -0.8), "size": PrototypeObject.SizeVariant.MEDIUM, "veg": "birch_tree", "scale": 0.98, "flip": true, "tint": Color(0.99, 1.01, 0.98)},
		{"pos": Vector2(-0.6, 2.7), "size": PrototypeObject.SizeVariant.SMALL, "veg": "sapling", "scale": 1.02, "flip": false, "tint": Color(1.01, 1.0, 0.97)},
		{"pos": Vector2(3.6, 2.4), "size": PrototypeObject.SizeVariant.LARGE, "veg": "oak_wide", "scale": 0.97, "flip": true, "tint": Color(0.98, 1.0, 0.97)},
		{"pos": Vector2(-2.9, 1.2), "size": PrototypeObject.SizeVariant.MEDIUM, "veg": "blossom_tree", "scale": 1.00, "flip": false, "tint": Color(1.0, 0.99, 0.98)},
		{"pos": Vector2(0.4, -3.4), "size": PrototypeObject.SizeVariant.MEDIUM, "veg": "spruce_dark", "scale": 0.96, "flip": true, "tint": Color(1.0, 1.01, 0.99)},
		{"pos": Vector2(-4.4, -3.2), "size": PrototypeObject.SizeVariant.MEDIUM, "veg": "autumn_oak", "scale": 1.02, "flip": false, "tint": Color(1.0, 0.99, 0.96)},
		{"pos": Vector2(-7.2, -7.4), "size": PrototypeObject.SizeVariant.LARGE, "veg": "pine_tall", "scale": 1.04, "flip": false, "tint": Color(0.98, 1.0, 0.97)},
		{"pos": Vector2(-7.8, -1.8), "size": PrototypeObject.SizeVariant.SMALL, "veg": "berry_bush", "scale": 0.98, "flip": false, "tint": Color(1.01, 1.0, 0.98)},
		{"pos": Vector2(-6.5, 5.8), "size": PrototypeObject.SizeVariant.LARGE, "veg": "gnarled_mushroom_tree", "scale": 1.00, "flip": false, "tint": Color(1.0, 1.0, 0.98)},
		{"pos": Vector2(-3.2, 6.9), "size": PrototypeObject.SizeVariant.MEDIUM, "veg": "oak_medium", "scale": 0.96, "flip": false, "tint": Color(1.0, 0.99, 0.96)},
		{"pos": Vector2(5.4, -6.5), "size": PrototypeObject.SizeVariant.LARGE, "veg": "pine_tall", "scale": 1.02, "flip": true, "tint": Color(0.98, 1.0, 0.97)},
		{"pos": Vector2(7.3, -2.5), "size": PrototypeObject.SizeVariant.SMALL, "veg": "fern_clump", "scale": 1.00, "flip": true, "tint": Color(1.0, 1.01, 0.98)},
		{"pos": Vector2(6.6, 5.4), "size": PrototypeObject.SizeVariant.MEDIUM, "veg": "autumn_oak", "scale": 1.00, "flip": true, "tint": Color(0.99, 1.0, 0.97)},
		{"pos": Vector2(1.4, 6.8), "size": PrototypeObject.SizeVariant.SMALL, "veg": "leaf_bush", "scale": 0.96, "flip": false, "tint": Color(1.01, 1.0, 0.98)},
		{"pos": Vector2(-2.2, -7.2), "size": PrototypeObject.SizeVariant.MEDIUM, "veg": "oak_medium", "scale": 1.00, "flip": true, "tint": Color(0.99, 1.01, 0.98)},
		{"pos": Vector2(2.3, 4.9), "size": PrototypeObject.SizeVariant.SMALL, "veg": "hollow_stump", "scale": 1.00, "flip": false, "tint": Color(1.0, 1.0, 1.0)},
		{"pos": Vector2(-4.8, 0.8), "size": PrototypeObject.SizeVariant.SMALL, "veg": "mossy_log", "scale": 1.00, "flip": false, "tint": Color(1.0, 1.0, 1.0)},
		{"pos": Vector2(5.5, 1.2), "size": PrototypeObject.SizeVariant.SMALL, "veg": "berry_bush", "scale": 0.96, "flip": true, "tint": Color(1.0, 1.0, 0.98)},
		{"pos": Vector2(-1.8, 4.6), "size": PrototypeObject.SizeVariant.SMALL, "veg": "fern_clump", "scale": 0.95, "flip": false, "tint": Color(1.0, 1.01, 0.98)},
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
		{"pos": Vector2(-5.5, -5.2), "size": PrototypeObject.SizeVariant.LARGE, "scale": 1.04, "flip": true, "tint": Color(0.97, 0.98, 1.0)},
		{"pos": Vector2(-4.7, -4.3), "size": PrototypeObject.SizeVariant.SMALL, "scale": 0.95, "flip": false, "tint": Color(1.02, 1.01, 1.0)},
		{"pos": Vector2(5.1, -3.4), "size": PrototypeObject.SizeVariant.LARGE, "scale": 0.98, "flip": false, "tint": Color(0.98, 0.98, 0.99)},
		{"pos": Vector2(4.2, -4.2), "size": PrototypeObject.SizeVariant.SMALL, "scale": 1.05, "flip": true, "tint": Color(1.0, 1.01, 1.0)},
		{"pos": Vector2(-4.6, 3.4), "size": PrototypeObject.SizeVariant.SMALL, "scale": 0.96, "flip": true, "tint": Color(0.99, 0.98, 0.97)},
		{"pos": Vector2(4.2, 4.4), "size": PrototypeObject.SizeVariant.SMALL, "scale": 1.02, "flip": false, "tint": Color(1.01, 1.0, 0.99)},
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
