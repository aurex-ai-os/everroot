class_name GameManager
extends Node
## Top-level coordinator for Phase 1 runtime wiring, debug keybindings, and telemetry updates.

@export var config: WorldConfig

@onready var _world: PrototypeWorld = $PrototypeWorld
@onready var _camera: CameraController = $CameraController
@onready var _debug_overlay: DebugOverlay = $DebugOverlay


func _ready() -> void:
	if config == null:
		config = load("res://resources/default_world_config.tres") as WorldConfig
	if config == null:
		config = WorldConfig.new()

	if _camera != null and _world != null:
		_camera.follow_smoothing = config.camera_follow_smoothing
		_camera.min_zoom = config.camera_min_zoom
		_camera.max_zoom = config.camera_max_zoom
		_camera.zoom_step = config.camera_zoom_step
		_camera.zoom_smoothing = config.camera_zoom_smoothing
		var player: PrototypePlayer = _world.get_player()
		if player != null:
			_camera.set_target(player, true)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_debug") and _debug_overlay != null:
		_debug_overlay.set_overlay_visible(not _debug_overlay.visible)
	elif event.is_action_pressed("toggle_grid") and _world != null:
		_world.toggle_grid()
	elif event.is_action_pressed("toggle_sort_debug") and _world != null:
		_world.toggle_sort_diagnostics()
	elif event.is_action_pressed("toggle_sun_debug") and _world != null:
		_world.cycle_sun_preset()
	elif event.is_action_pressed("toggle_rain") and _world != null:
		_world.toggle_rain()


func _process(_delta: float) -> void:
	if _debug_overlay == null or not _debug_overlay.visible or _world == null:
		return

	var player: PrototypePlayer = _world.get_player()
	var sorter: DepthSorter = _world.get_depth_sorter()
	if player == null or sorter == null:
		return

	var sort_info: Dictionary = sorter.get_sort_info(player)
	var sort_anchor: Vector2 = sort_info.get("anchor", player.global_position)
	var lighting: WorldLighting = _world.get_lighting()

	_debug_overlay.update_telemetry({
		"world_pos": player.global_position,
		"grid_pos": player.grid_position,
		"tile_pos": player.get_current_tile(),
		"camera_zoom": _camera.zoom.x if _camera != null else 1.0,
		"fps": Engine.get_frames_per_second(),
		"sort_y": sort_anchor.y,
		"sort_rank": sort_info.get("rank", 0),
		"sort_total": sort_info.get("total", 0),
		"grid_visible": _world.is_grid_visible(),
		"sort_debug_visible": _world.is_sort_diagnostics_visible(),
		"facing": player.get_facing_name(),
		"sun_mode": lighting.get_preset_label() if lighting != null else "Static",
		"sun_az": lighting.sun_azimuth_deg if lighting != null else -132.0,
		"sun_el": lighting.sun_elevation_deg if lighting != null else 48.0,
		"rain_enabled": _world.is_rain_enabled(),
		"is_swimming": player.is_swimming,
		"is_in_water": player.is_in_water,
	})
