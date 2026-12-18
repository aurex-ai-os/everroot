class_name DebugOverlay
extends CanvasLayer
## Fixed-screen CanvasLayer debug telemetry overlay (toggled with F1).

@onready var _panel: PanelContainer = $RootMargin/TelemetryPanel
@onready var _telemetry_label: Label = $RootMargin/TelemetryPanel/Padding/TelemetryLabel
@onready var _controls_label: Label = $ControlsMargin/ControlsLabel


func _ready() -> void:
	layer = 10
	visible = true


## Refreshes all telemetry readouts for the current frame.
func update_telemetry(data: Dictionary) -> void:
	if not visible or _telemetry_label == null:
		return

	var world_pos: Vector2 = data.get("world_pos", Vector2.ZERO)
	var grid_pos: Vector2 = data.get("grid_pos", Vector2.ZERO)
	var tile_pos: Vector2i = data.get("tile_pos", Vector2i.ZERO)
	var camera_zoom: float = data.get("camera_zoom", 1.0)
	var fps: int = data.get("fps", 0)
	var sort_y: float = data.get("sort_y", 0.0)
	var sort_rank: int = data.get("sort_rank", 0)
	var sort_total: int = data.get("sort_total", 0)
	var grid_visible: bool = data.get("grid_visible", false)
	var sort_debug_visible: bool = data.get("sort_debug_visible", false)
	var facing: String = data.get("facing", "S")
	var sun_mode: String = data.get("sun_mode", "Morning")
	var sun_az: float = data.get("sun_az", -132.0)
	var sun_el: float = data.get("sun_el", 48.0)
	var rain_enabled: bool = data.get("rain_enabled", false)
	var is_swimming: bool = data.get("is_swimming", false)
	var is_in_water: bool = data.get("is_in_water", false)
	var move_state: String = "Swimming" if is_swimming else ("Wading" if is_in_water else "Ground")

	_telemetry_label.text = (
		"EVERROOT | PHASE 1 DEBUG\n"
		+ "FPS: %d   Facing: %s   State: %s\n" % [fps, facing, move_state]
		+ "World Pos: (%.1f, %.1f)\n" % [world_pos.x, world_pos.y]
		+ "Grid Pos:  (%.2f, %.2f) [Tile %d, %d]\n" % [grid_pos.x, grid_pos.y, tile_pos.x, tile_pos.y]
		+ "Camera Zoom: %.2fx\n" % camera_zoom
		+ "Sort Pos: Y=%.1f (Rank %d/%d)\n" % [sort_y, sort_rank + 1, sort_total]
		+ "Grid [F2]: %s | Sort [F3]: %s | Sun [F4]: %s (%d°/%d°) | Rain [F5]: %s" % [
			"ON" if grid_visible else "OFF",
			"ON" if sort_debug_visible else "OFF",
			sun_mode,
			roundi(sun_az),
			roundi(sun_el),
			"ON" if rain_enabled else "OFF",
		]
	)


## Sets overlay visibility (F1 toggle).
func set_overlay_visible(is_visible: bool) -> void:
	visible = is_visible
	if _panel != null:
		_panel.visible = is_visible
	if _controls_label != null:
		_controls_label.visible = is_visible
