class_name PrototypePlayer
extends Node2D
## Temporary Phase 1 player prototype with 8-direction screen-space isometric movement.
##
## Logical position is stored in continuous isometric grid coordinates and projected
## to world coordinates via IsoCoordinates so ground contact remains exact.

const DIRECTION_NAMES: PackedStringArray = ["S", "SW", "W", "NW", "N", "NE", "E", "SE"]

@export var walk_speed: float = 3.2
@export var run_speed: float = 5.6
@export var tile_size: Vector2 = IsoCoordinates.DEFAULT_TILE_SIZE
@export var bounds_min: Vector2 = Vector2(-11.0, -11.0)
@export var bounds_max: Vector2 = Vector2(11.0, 11.0)
@export var initial_grid_position: Vector2 = Vector2(0.5, 1.4)
@export var restrict_to_island: bool = false

var grid_position: Vector2 = Vector2(0.5, 1.4)
var facing_index: int = 0
var is_moving: bool = false
var is_running: bool = false

var _walk_phase: float = 0.0

@onready var _sprite: Sprite2D = $VisualSprite
@onready var _shadow: Sprite2D = $GroundShadow
@onready var _ground_anchor: Marker2D = $GroundAnchor


func _ready() -> void:
	add_to_group("player")
	if _shadow != null:
		_shadow.visible = false
	set_grid_position(initial_grid_position)


func _process(delta: float) -> void:
	var screen_input: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var running: bool = Input.is_action_pressed("run")
	apply_movement(screen_input, running, delta)


## Applies screen-space directional input in logical isometric coordinates.
func apply_movement(screen_input: Vector2, running: bool, delta: float) -> void:
	if screen_input.length_squared() < 0.0001:
		is_moving = false
		is_running = false
		_walk_phase = 0.0
		if _sprite != null:
			_sprite.offset.y = -40.0
		return

	is_moving = true
	is_running = running

	var grid_dir: Vector2 = IsoCoordinates.screen_input_to_grid_direction(screen_input, tile_size)
	var speed: float = run_speed if running else walk_speed
	var next_grid: Vector2 = grid_position + grid_dir * speed * delta
	if restrict_to_island:
		next_grid = IslandLayout.resolve_walkable_position(next_grid, grid_position)
	set_grid_position(next_grid)

	# Map screen input vector to one of 8 sprite frames: S, SW, W, NW, N, NE, E, SE
	var angle: float = atan2(-screen_input.x, screen_input.y)
	facing_index = posmod(roundi(angle / (TAU / 8.0)), 8)

	var stride_rate: float = 15.0 if running else 10.0
	_walk_phase += delta * stride_rate
	if _sprite != null:
		_sprite.frame = facing_index
		# Crisp 1-pixel stride bounce on sprite only; GroundAnchor stays grounded.
		_sprite.offset.y = -40.0 - (1.0 if sin(_walk_phase) > 0.25 else 0.0)


## Sets the player's logical grid position (clamped to playable bounds) and syncs world position.
func set_grid_position(new_grid_pos: Vector2) -> void:
	grid_position = Vector2(
		clampf(new_grid_pos.x, bounds_min.x, bounds_max.x),
		clampf(new_grid_pos.y, bounds_min.y, bounds_max.y)
	)
	position = IsoCoordinates.grid_to_world(grid_position, 0.0, tile_size)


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
