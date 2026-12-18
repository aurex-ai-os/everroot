class_name PrototypePlayer
extends Node2D
## Phase 1 player controller with 8-direction screen-space isometric movement,
## hydrodynamic water wading physics, and ground-footprint obstacle collision.
##
## Logical position is stored in continuous isometric grid coordinates and projected
## to world coordinates via IsoCoordinates so ground contact remains exact.

const DIRECTION_NAMES: PackedStringArray = ["S", "SW", "W", "NW", "N", "NE", "E", "SE"]
const HD_ASSET_SCALE: float = 3.0
const BASE_SPRITE_OFFSET_Y: float = -120.0

@export var walk_speed: float = 3.2
@export var run_speed: float = 5.6
@export var tile_size: Vector2 = IsoCoordinates.DEFAULT_TILE_SIZE
@export var bounds_min: Vector2 = Vector2(-11.0, -11.0)
@export var bounds_max: Vector2 = Vector2(11.0, 11.0)
@export var initial_grid_position: Vector2 = Vector2(0.5, 1.4)
@export var restrict_to_island: bool = false
@export var collide_with_objects: bool = true
@export var collision_radius_grid: float = 0.22

var grid_position: Vector2 = Vector2(0.5, 1.4)
var facing_index: int = 0
var is_moving: bool = false
var is_running: bool = false
var water_depth: float = 0.0
var is_in_water: bool = false

var _walk_phase: float = 0.0
var _water_velocity: Vector2 = Vector2.ZERO
var _current_speed: float = 0.0
var _terrain_ref: TerrainRenderer

@onready var _sprite: Sprite2D = $VisualSprite
@onready var _shadow: Sprite2D = $GroundShadow
@onready var _ground_anchor: Marker2D = $GroundAnchor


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
## with hydrodynamic water wading drag/buoyancy and solid ground-footprint collisions.
func apply_movement(screen_input: Vector2, running: bool, delta: float) -> void:
	var terrain := _get_terrain()
	water_depth = terrain.get_water_depth_at_grid(grid_position) if terrain != null else 0.0
	is_in_water = water_depth > 0.0

	if screen_input.length_squared() < 0.0001:
		is_moving = false
		is_running = false
		_walk_phase = 0.0
		# Damp out residual water momentum gently when stopping in water
		if is_in_water and _water_velocity.length_squared() > 0.0001:
			_water_velocity = _water_velocity.lerp(Vector2.ZERO, 1.0 - exp(-7.5 * delta))
			_current_speed = _water_velocity.length()
			_advance_position(grid_position + _water_velocity * delta)
		else:
			_water_velocity = Vector2.ZERO
			_current_speed = 0.0
		_update_sprite_water_pose()
		return

	is_moving = true
	is_running = running

	var grid_dir: Vector2 = IsoCoordinates.screen_input_to_grid_direction(screen_input, tile_size)
	var base_speed: float = run_speed if running else walk_speed
	var drag_factor: float = lerpf(1.0, 0.48, water_depth) if is_in_water else 1.0
	var target_vel: Vector2 = grid_dir * (base_speed * drag_factor)

	var applied_vel: Vector2 = target_vel
	if is_in_water:
		# Hydrodynamic inertia when wading through water
		_water_velocity = _water_velocity.lerp(target_vel, 1.0 - exp(-6.8 * delta))
		applied_vel = _water_velocity
	else:
		_water_velocity = target_vel

	_current_speed = applied_vel.length()
	var next_grid: Vector2 = grid_position + applied_vel * delta
	_advance_position(next_grid)

	# Refresh water depth at updated position
	water_depth = terrain.get_water_depth_at_grid(grid_position) if terrain != null else 0.0
	is_in_water = water_depth > 0.0

	# Map screen input vector to one of 8 sprite frames: S, SW, W, NW, N, NE, E, SE
	var angle: float = atan2(-screen_input.x, screen_input.y)
	facing_index = posmod(roundi(angle / (TAU / 8.0)), 8)

	var stride_rate: float = (15.0 if running else 10.0) * (0.72 if is_in_water else 1.0)
	_walk_phase += delta * stride_rate
	if _sprite != null:
		_sprite.frame = facing_index
	_update_sprite_water_pose()


func _advance_position(target_grid: Vector2) -> void:
	var resolved: Vector2 = target_grid
	if restrict_to_island:
		resolved = IslandLayout.resolve_walkable_position(resolved, grid_position)
		resolved = IslandLayout.resolve_bridge_rails(resolved, grid_position)
	if collide_with_objects:
		resolved = _resolve_object_collisions(resolved)
		if restrict_to_island:
			resolved = IslandLayout.resolve_walkable_position(resolved, grid_position)
			resolved = IslandLayout.resolve_bridge_rails(resolved, grid_position)
	set_grid_position(resolved)


func _resolve_object_collisions(candidate: Vector2) -> Vector2:
	var tree := get_tree()
	if tree == null:
		return candidate
	var colliders: Array[Node] = tree.get_nodes_in_group("world_colliders")
	if colliders.is_empty():
		return candidate

	var pos := candidate
	for _iter in range(3):
		for node in colliders:
			if not is_instance_valid(node) or not node.has_method("get_collision_circle"):
				continue
			var circle: Dictionary = node.call("get_collision_circle")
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


func _update_sprite_water_pose() -> void:
	if _sprite == null:
		return
	if is_in_water:
		var t: float = Time.get_ticks_msec() * 0.001
		var bob: float = sin(t * 4.5 + _walk_phase * 0.4) * 2.2 * water_depth
		var sink: float = 7.0 * water_depth
		_sprite.offset.y = BASE_SPRITE_OFFSET_Y + sink + bob
		_sprite.modulate = Color(0.86, 0.96, 1.04, 1.0)
	else:
		var deck_lift: float = -5.0 if IslandLayout.is_on_bridge(grid_position) else 0.0
		var bounce: float = (-3.0 if (is_moving and sin(_walk_phase) > 0.25) else 0.0)
		_sprite.offset.y = BASE_SPRITE_OFFSET_Y + bounce + deck_lift
		_sprite.modulate = Color.WHITE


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


## Returns normalized speed [0..1] for animated water wake strength.
func get_speed_normalized() -> float:
	return clampf(_current_speed / maxf(run_speed, 0.01), 0.0, 1.0)


## Returns the current integer tile coordinates beneath the player's feet.
func get_current_tile() -> Vector2i:
	return IsoCoordinates.world_to_tile(global_position, tile_size)


## Returns the human-readable 8-way facing compass code.
func get_facing_name() -> String:
	return DIRECTION_NAMES[facing_index]


## Returns the ground-contact anchor used by DepthSorter.
func get_sort_anchor() -> Vector2:
	if _ground_anchor != null:
		return _ground_anchor.global_position
	return global_position
