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
@export var collide_with_water: bool = false
@export var collision_radius_grid: float = 0.15

var grid_position: Vector2 = Vector2(0.5, 1.4)
var facing_index: int = 0
var is_moving: bool = false
var is_running: bool = false
var water_depth: float = 0.0
var is_in_water: bool = false
var is_swimming: bool = false

var _walk_phase: float = 0.0
var _swim_phase: float = 0.0
var _submerge_blend: float = 0.0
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
## with wooden-dock override, deep-water floating/swimming drag, and footprint sliding collision.
func apply_movement(screen_input: Vector2, running: bool, delta: float) -> void:
	_swim_phase += delta * 3.1
	var target_submerge: float = 1.0 if is_swimming else (water_depth * 0.45 if is_in_water else 0.0)
	_submerge_blend = move_toward(_submerge_blend, target_submerge, delta * 6.5)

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
	if is_swimming:
		base_speed *= 0.62
	elif is_in_water:
		base_speed *= 0.78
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

	var footprints: Array[Dictionary] = []
	for node in tree.get_nodes_in_group("world_colliders"):
		if is_instance_valid(node):
			if node.has_method("get_collision_footprint"):
				footprints.append(node.call("get_collision_footprint") as Dictionary)
			elif node.has_method("get_collision_circle"):
				var c := node.call("get_collision_circle") as Dictionary
				footprints.append({
					"shape": "ellipse",
					"pos": c.get("pos", Vector2.ZERO),
					"rx": float(c.get("radius", 0.0)),
					"ry": float(c.get("radius", 0.0)),
				})
	for bridge in tree.get_nodes_in_group("bridge_post_colliders"):
		if is_instance_valid(bridge) and bridge.has_method("get_post_colliders"):
			for post_circle in bridge.call("get_post_colliders"):
				var pc := post_circle as Dictionary
				footprints.append({
					"shape": "ellipse",
					"pos": pc.get("pos", Vector2.ZERO),
					"rx": float(pc.get("radius", 0.0)),
					"ry": float(pc.get("radius", 0.0)),
				})

	if footprints.is_empty():
		return candidate

	var pos := candidate
	for _iter in range(4):
		for fp in footprints:
			if str(fp.get("shape", "ellipse")) == "segment":
				var seg_a: Vector2 = fp.get("a", Vector2.ZERO)
				var seg_b: Vector2 = fp.get("b", Vector2.ZERO)
				var seg_r: float = float(fp.get("radius", 0.0))
				if seg_r <= 0.001:
					continue
				var closest: Vector2 = Geometry2D.get_closest_point_to_segment(pos, seg_a, seg_b)
				var min_d: float = collision_radius_grid + seg_r
				var diff_s: Vector2 = pos - closest
				var d2: float = diff_s.length_squared()
				if d2 < min_d * min_d:
					var push: Vector2 = (diff_s / sqrt(d2)) if d2 > 0.000001 else Vector2(1.0, 0.0)
					pos = closest + push * min_d
			else:
				var center: Vector2 = fp.get("pos", Vector2.ZERO)
				var rx: float = float(fp.get("rx", 0.0))
				var ry: float = float(fp.get("ry", 0.0))
				if rx <= 0.001 or ry <= 0.001:
					continue
				var ext_rx: float = rx + collision_radius_grid
				var ext_ry: float = ry + collision_radius_grid
				var diff: Vector2 = pos - center
				var norm_vec := Vector2(diff.x / ext_rx, diff.y / ext_ry)
				var norm_len_sq: float = norm_vec.length_squared()
				if norm_len_sq < 1.0:
					if norm_len_sq > 0.000001:
						var inv_len: float = 1.0 / sqrt(norm_len_sq)
						pos = center + Vector2(norm_vec.x * inv_len * ext_rx, norm_vec.y * inv_len * ext_ry)
					else:
						pos = center + Vector2(0.0, ext_ry)
	return pos


func _update_sprite_pose() -> void:
	if _sprite == null:
		return
	var deck_lift: float = -5.0 if IslandLayout.is_on_bridge(grid_position) else 0.0
	var bounce: float = 0.0
	var submerge_sink: float = 0.0
	if is_swimming or _submerge_blend > 0.02:
		var bob: float = sin(_swim_phase) * 2.2
		submerge_sink = lerpf(0.0, 15.0 + bob, _submerge_blend)
	elif is_moving and sin(_walk_phase) > 0.25:
		bounce = -3.0
	_sprite.offset.y = BASE_SPRITE_OFFSET_Y + bounce + deck_lift + submerge_sink
	_sprite.modulate = Color.WHITE
	if _sprite.material is ShaderMaterial:
		var sm := _sprite.material as ShaderMaterial
		sm.set_shader_parameter("water_submerge", _submerge_blend)
		sm.set_shader_parameter("water_clip_uv_y", 0.77)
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
		is_swimming = is_in_water and water_depth >= 0.45
		_submerge_blend = 1.0 if is_swimming else (water_depth * 0.45 if is_in_water else 0.0)
	_update_sprite_pose()


## Returns ground-contact ambient occlusion oval spec for ShadowCaster.
func get_ao_spec() -> Dictionary:
	return {
		"scale": Vector2(0.36, 0.28),
		"rot_deg": 0.0,
		"alpha": 0.36,
	}


## Fades ground shadow & AO cleanly when floating/submerged in deep water.
func get_shadow_visibility_multiplier() -> float:
	return lerpf(1.0, 0.16, _submerge_blend)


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
