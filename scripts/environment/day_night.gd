class_name DayNightController
extends Node
## Optional time-of-day and orbital sun controller paired with WorldLighting.
##
## Remains stationary by default so Phase 1 starts with crisp morning sunlight,
## and orbits smoothly when WorldLighting enters AUTO_ORBIT (via F4) or auto_advance=true.

@export var lighting_path: NodePath = NodePath("../WorldLighting")
@export var auto_advance: bool = false
@export var orbit_speed_deg: float = 34.0

var _lighting: WorldLighting


func _ready() -> void:
	_lighting = get_node_or_null(lighting_path) as WorldLighting


func _process(delta: float) -> void:
	if _lighting == null:
		_lighting = get_node_or_null(lighting_path) as WorldLighting
	if _lighting == null:
		return

	if auto_advance or _lighting.current_preset == WorldLighting.SunPreset.AUTO_ORBIT:
		var next_az: float = _lighting.sun_azimuth_deg + orbit_speed_deg * delta
		_lighting.sun_azimuth_deg = next_az
		# Subtle elevation arc around the horizon as the sun orbits
		var el: float = 42.0 + 18.0 * sin(deg_to_rad(next_az))
		_lighting.sun_elevation_deg = clampf(el, 22.0, 66.0)
