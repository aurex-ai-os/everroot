class_name PrototypePlayer
extends Node2D
## Phase 1 player controller with 8-direction screen-space isometric movement,
## dock-overridden water collision, solid trunk/base collision, and synced sprite pose.
##
## Logical position is stored in continuous isometric grid coordinates and projected
## to world coordinates via IsoCoordinates so ground contact remains exact.

const DIRECTION_NAMES: PackedStringArray = ["S", "SW", "W", "NW", "N", "NE", "E", "SE"]
const HD_ASSET_SCALE: float = 3.0
const BASE_SPRITE_OFFSET_Y: float = -123.0

@export var walk_speed: float = 3.2
@export var run_speed: float = 5.6
@export var tile_size: Vector2 = IsoCoordinates.DEFAULT_TILE_SIZE
@export var bounds_min: Vector2 = Vector2(-11.0, -11.0)
@export var bounds_max: Vector2 = Vector2(11.0, 11.0)
@export var initial_grid_position: Vector2 = Vector2(0.5, 1.4)
@export var restrict_to_island: bool = false
@export var collide_with_objects: bool = true
@export var collide_with_water: bool = true
@export var collision_radius_grid: float = 0.16

var grid_position: Vector2 = Vector2(0.5, 1.4)
var facing_index: int = 0
var is_moving: bool = false
var is_running: bool = false
var water_depth: float = 0.0
var is_in_water: bool = false

var _walk_phase: float = 0.0
var _current_speed: float = 0.0
var _terrain_ref: TerrainRenderer

@onready var _sprite: Sprite2D = $VisualSprite
@onready var _shadow: Sprite2D = $GroundShadow
@onready var _ground_anchor: Marker2D = $GroundAnchor
@onready var _shadow_caster: ShadowCaster = get_node_or_null("ShadowCaster")


func _ready() -> void:
	add_to_group("player")
	if _shadow != null:
		_shadow.visible = false
	if _sprite != null:
		_sprite.scale = Vector2(1.0 / HD_ASSET_SCALE, 1.0 / HD_ASSET_SCALE)
	set_grid_position(initial_grid_position)


func _process(delta: float) -> void:
	var screen_input: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var running: bool = Input.is_action_pressed("run")
	apply_movement(screen_input, running, delta)


## Applies screen-space directional input in logical isometric coordinates
## with wooden-dock override over solid pond water and trunk/base sliding collision.
func apply_movement(screen_input: Vector2, running: bool, delta: float) -> void:
	if screen_input.length_squared() < 0.0001:
		is_moving = false
		is_running = false
		_walk_phase = 0.0
		_current_speed = 0.0
		_update_sprite_pose()
		return

	is_moving = true
	is_running = running

	var grid_dir: Vector2 = IsoCoordinates.screen_input_to_grid_direction(screen_input, tile_size)
	var base_speed: float = run_speed if running else walk_speed
	_current_speed = base_speed

	var next_grid: Vector2 = grid_position + grid_dir * base_speed * delta
	_advance_position(next_grid)

	# Map screen input vector to one of 8 sprite frames: S, SW, W, NW, N, NE, E, SE
	var angle: float = atan2(-screen_input.x, screen_input.y)
	facing_index = posmod(roundi(angle / (TAU / 8.0)), 8)

	var stride_rate: float = 15.0 if running else 10.0
	_walk_phase += delta * stride_rate
	if _sprite != null:
		_sprite.frame = facing_index
	_update_sprite_pose()


func _advance_position(target_grid: Vector2) -> void:
	var resolved: Vector2 = target_grid
	if restrict_to_island:
		resolved = IslandLayout.resolve_walkable_position(resolved, grid_position)
		resolved = IslandLayout.resolve_bridge_rails(resolved, grid_position)
	if collide_with_water:
		resolved = _resolve_water_blocking(resolved, grid_position)
	if collide_with_objects:
		resolved = _resolve_object_collisions(resolved)
		if restrict_to_island:
			resolved = IslandLayout.resolve_walkable_position(resolved, grid_position)
			resolved = IslandLayout.resolve_bridge_rails(resolved, grid_position)
		if collide_with_water:
			resolved = _resolve_water_blocking(resolved, grid_position)
	set_grid_position(resolved)


func _resolve_water_blocking(target: Vector2, previous: Vector2) -> Vector2:
	var terrain := _get_terrain()
	if terrain == null:
		return target
	if not terrain.is_water_blocked_at_grid(target):
		return target
	# Smooth axis sliding along shoreline/dock threshold
	var slide_x := Vector2(target.x, previous.y)
	if not terrain.is_water_blocked_at_grid(slide_x):
		return slide_x
	var slide_y := Vector2(previous.x, target.y)
	if not terrain.is_water_blocked_at_grid(slide_y):
		return slide_y
	if not terrain.is_water_blocked_at_grid(previous):
		return previous
	return target


func _resolve_object_collisions(candidate: Vector2) -> Vector2:
	var tree := get_tree()
	if tree == null:
		return candidate

	var circles: Array[Dictionary] = []
	for node in tree.get_nodes_in_group("world_colliders"):
		if is_instance_valid(node) and node.has_method("get_collision_circle"):
			circles.append(node.call("get_collision_circle") as Dictionary)
	for bridge in tree.get_nodes_in_group("bridge_post_colliders"):
		if is_instance_valid(bridge) and bridge.has_method("get_post_colliders"):
			for post_circle in bridge.call("get_post_colliders"):
				circles.append(post_circle as Dictionary)

	if circles.is_empty():
		return candidate

	var pos := candidate
	for _iter in range(3):
		for circle in circles:
			var center: Vector2 = circle.get("pos", Vector2.ZERO)
			var obj_r: float = float(circle.get("radius", 0.0))
			if obj_r <= 0.001:
				continue
			var min_dist: float = collision_radius_grid + obj_r
			var diff: Vector2 = pos - center
			var dist_sq: float = diff.length_squared()
			if dist_sq < min_dist * min_dist:
				var push_dir: Vector2
				if dist_sq > 0.000001:
					push_dir = diff / sqrt(dist_sq)
				else:
					var fallback: Vector2 = grid_position - center
					push_dir = fallback.normalized() if fallback.length_squared() > 0.000001 else Vector2(0.0, 1.0)
				pos = center + push_dir * min_dist
	return pos


func _update_sprite_pose() -> void:
	if _sprite == null:
		return
	var deck_lift: float = -5.0 if IslandLayout.is_on_bridge(grid_position) else 0.0
	var bounce: float = (-3.0 if (is_moving and sin(_walk_phase) > 0.25) else 0.0)
	_sprite.offset.y = BASE_SPRITE_OFFSET_Y + bounce + deck_lift
	_sprite.modulate = Color.WHITE
	if _shadow_caster != null:
		_shadow_caster.sync_now()


func _get_terrain() -> TerrainRenderer:
	if _terrain_ref != null and is_instance_valid(_terrain_ref):
		return _terrain_ref
	var parent_world := get_parent()
	if parent_world != null and parent_world.get_parent() != null:
		_terrain_ref = parent_world.get_parent().get_node_or_null("GroundLayer/TerrainRenderer") as TerrainRenderer
	return _terrain_ref


## Sets the player's logical grid position (clamped to playable bounds) and syncs world position.
func set_grid_position(new_grid_pos: Vector2) -> void:
	grid_position = Vector2(
		clampf(new_grid_pos.x, bounds_min.x, bounds_max.x),
		clampf(new_grid_pos.y, bounds_min.y, bounds_max.y)
	)
	position = IsoCoordinates.grid_to_world(grid_position, 0.0, tile_size)
	var terrain := _get_terrain()
	if terrain != null:
		water_depth = terrain.get_water_depth_at_grid(grid_position)
		is_in_water = water_depth > 0.0
	if _shadow_caster != null:
		_shadow_caster.sync_now()


## Returns normalized speed [0..1].
func get_speed_normalized() -> float:
	return clampf(_current_speed / maxf(run_speed, 0.01), 0.0, 1.0)


## Returns the current integer tile coordinates beneath the player's feet.
func get_current_tile() -> Vector2i:
	return IsoCoordinates.world_to_tile(global_position, tile_size)


## Returns the human-readable 8-way facing compass code.
func get_facing_name() -> String:
	return DIRECTION_NAMES[facing_index]


## Returns the ground-contact anchor used by DepthSorter and ShadowCaster.
func get_sort_anchor() -> Vector2:
	if _ground_anchor != null:
		return _ground_anchor.global_position
	return global_position
