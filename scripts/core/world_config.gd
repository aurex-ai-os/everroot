class_name WorldConfig
extends Resource
## Central configuration resource for Phase 1 isometric world and tuning parameters.

@export var tile_size: Vector2 = IsoCoordinates.DEFAULT_TILE_SIZE
@export var grid_min: Vector2i = Vector2i(-10, -10)
@export var grid_max: Vector2i = Vector2i(9, 9)

@export_group("Player Movement")
@export var player_walk_speed: float = 3.2
@export var player_run_speed: float = 5.6

@export_group("Camera")
@export var camera_follow_smoothing: float = 8.0
@export var camera_min_zoom: float = 0.5
@export var camera_max_zoom: float = 3.0
@export var camera_zoom_step: float = 0.25
@export var camera_zoom_smoothing: float = 12.0
