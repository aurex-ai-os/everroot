class_name CameraController
extends Camera2D
## Independent 2D camera controller providing smooth target following and mouse-wheel zoom.
##
## Kept decoupled from player movement logic; preserves pixel-art sharpness via
## clean zoom clamping, stable float tracking, and zero artificial camera shake.

@export var target_path: NodePath
@export var follow_smoothing: float = 8.0
@export var min_zoom: float = 0.5
@export var max_zoom: float = 3.0
@export var zoom_step: float = 0.25
@export var zoom_smoothing: float = 12.0

var _target: Node2D
var _smooth_position: Vector2 = Vector2.ZERO
var _target_zoom: float = 1.0


func _ready() -> void:
	if not target_path.is_empty():
		var resolved := get_node_or_null(target_path)
		if resolved is Node2D:
			set_target(resolved as Node2D, true)
	_target_zoom = clampf(zoom.x, min_zoom, max_zoom)
	zoom = Vector2(_target_zoom, _target_zoom)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("zoom_in"):
		adjust_zoom(zoom_step)
	elif event.is_action_pressed("zoom_out"):
		adjust_zoom(-zoom_step)


func _process(delta: float) -> void:
	if _target != null and is_instance_valid(_target):
		var follow_alpha: float = 1.0 - exp(-follow_smoothing * delta)
		_smooth_position = _smooth_position.lerp(_target.global_position, follow_alpha)
		if _smooth_position.distance_squared_to(_target.global_position) < 0.04:
			_smooth_position = _target.global_position
		global_position = _smooth_position

	var current_zoom: float = zoom.x
	if not is_equal_approx(current_zoom, _target_zoom):
		var zoom_alpha: float = 1.0 - exp(-zoom_smoothing * delta)
		var next_zoom: float = lerpf(current_zoom, _target_zoom, zoom_alpha)
		if absf(next_zoom - _target_zoom) < 0.002:
			next_zoom = _target_zoom
		zoom = Vector2(next_zoom, next_zoom)


## Assigns a new follow target and optionally snaps the camera immediately to it.
func set_target(node: Node2D, snap_immediately: bool = false) -> void:
	_target = node
	if _target != null and snap_immediately:
		_smooth_position = _target.global_position
		global_position = _smooth_position


## Adjusts target camera zoom by delta_zoom within [min_zoom, max_zoom].
func adjust_zoom(delta_zoom: float) -> void:
	_target_zoom = clampf(_target_zoom + delta_zoom, min_zoom, max_zoom)


## Sets target camera zoom directly (with optional immediate snap).
func set_target_zoom(new_zoom: float, immediate: bool = false) -> void:
	_target_zoom = clampf(new_zoom, min_zoom, max_zoom)
	if immediate:
		zoom = Vector2(_target_zoom, _target_zoom)


## Returns the configured target zoom scalar.
func get_target_zoom() -> float:
	return _target_zoom
