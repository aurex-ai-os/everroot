class_name WorldLighting
extends Node2D
## Global 2.5D directional sun controller and light-layer manager.
##
## Exposes tunable sun azimuth & elevation angles driving Godot's DirectionalLight2D,
## cool deep blue-teal CanvasModulate ambient shadow tint, and global shadow projection
## vectors for every ShadowCaster across the island.

enum SunPreset {
	MORNING,
	NOON,
	SUNSET,
	NIGHT,
	AUTO_ORBIT,
}

## Azimuth in degrees (-180..180). -132° places sun in upper-left, casting shadows down-right.
@export_range(-180.0, 180.0, 1.0) var sun_azimuth_deg: float = -132.0:
	set(v):
		sun_azimuth_deg = wrapf(v, -180.0, 180.0)
		_apply_lighting()

## Sun elevation angle in degrees (14° = long low shadows, 78° = crisp high noon).
@export_range(14.0, 78.0, 1.0) var sun_elevation_deg: float = 48.0:
	set(v):
		sun_elevation_deg = clampf(v, 14.0, 78.0)
		_apply_lighting()

@export var sun_color: Color = Color(1.0, 0.94, 0.82, 1.0):
	set(v):
		sun_color = v
		_apply_lighting()

@export var ambient_color: Color = Color(0.68, 0.74, 0.84, 1.0):
	set(v):
		ambient_color = v
		_apply_lighting()

@export_range(0.0, 1.5, 0.02) var sun_energy: float = 0.42:
	set(v):
		sun_energy = v
		_apply_lighting()

@export var base_shadow_tint: Color = Color(0.05, 0.08, 0.14, 0.38)
@export var sun_light_path: NodePath = NodePath("../SunLight")
@export var ambient_modulate_path: NodePath = NodePath("../WorldAmbientModulate")

var current_preset: SunPreset = SunPreset.MORNING

var _rain_factor: float = 0.0
var _sun_light: DirectionalLight2D
var _ambient_modulate: CanvasModulate


func _ready() -> void:
	add_to_group("world_lighting")
	_resolve_nodes()
	_apply_lighting()


func _resolve_nodes() -> void:
	if _sun_light == null and not sun_light_path.is_empty():
		_sun_light = get_node_or_null(sun_light_path) as DirectionalLight2D
	if _ambient_modulate == null and not ambient_modulate_path.is_empty():
		_ambient_modulate = get_node_or_null(ambient_modulate_path) as CanvasModulate


## Applies a curated sun angle & palette preset or enables orbital verification mode.
func apply_preset(preset: SunPreset) -> void:
	current_preset = preset
	match preset:
		SunPreset.MORNING:
			sun_azimuth_deg = -132.0
			sun_elevation_deg = 48.0
			sun_color = Color(1.0, 0.94, 0.82, 1.0)
			ambient_color = Color(0.68, 0.74, 0.84, 1.0)
			sun_energy = 0.42
		SunPreset.NOON:
			sun_azimuth_deg = -95.0
			sun_elevation_deg = 70.0
			sun_color = Color(1.0, 0.98, 0.92, 1.0)
			ambient_color = Color(0.74, 0.79, 0.86, 1.0)
			sun_energy = 0.36
		SunPreset.SUNSET:
			sun_azimuth_deg = -28.0
			sun_elevation_deg = 22.0
			sun_color = Color(1.0, 0.74, 0.46, 1.0)
			ambient_color = Color(0.50, 0.56, 0.74, 1.0)
			sun_energy = 0.52
		SunPreset.NIGHT:
			sun_azimuth_deg = 128.0
			sun_elevation_deg = 52.0
			sun_color = Color(0.68, 0.78, 1.0, 1.0)
			ambient_color = Color(0.20, 0.26, 0.46, 1.0)
			sun_energy = 0.16
		SunPreset.AUTO_ORBIT:
			sun_elevation_deg = 36.0
			sun_color = Color(1.0, 0.90, 0.74, 1.0)
			ambient_color = Color(0.62, 0.69, 0.82, 1.0)
			sun_energy = 0.46
	_apply_lighting()


## Cycles MORNING -> NOON -> SUNSET -> NIGHT -> AUTO_ORBIT -> MORNING for lighting verification.
func cycle_sun_preset() -> SunPreset:
	var next_idx: int = (int(current_preset) + 1) % 5
	apply_preset(next_idx as SunPreset)
	return current_preset


func get_preset_label() -> String:
	match current_preset:
		SunPreset.MORNING:
			return "Morning"
		SunPreset.NOON:
			return "Noon"
		SunPreset.SUNSET:
			return "Evening"
		SunPreset.NIGHT:
			return "Night"
		SunPreset.AUTO_ORBIT:
			return "Orbiting"
	return "Custom"


## Applies overcast rain cooling and sun softening without mutating preset base values.
func set_weather_overcast(rain_factor: float) -> void:
	_rain_factor = clampf(rain_factor, 0.0, 1.0)
	_apply_lighting()


func get_weather_overcast() -> float:
	return _rain_factor


## Strength multiplier [0..1] for secondary point-light-cast shadows (strongest at Night/Evening).
func get_local_shadow_strength() -> float:
	if current_preset == SunPreset.NIGHT:
		return 0.78
	if current_preset == SunPreset.SUNSET:
		return 0.36
	return lerpf(0.10, 0.28, _rain_factor)


## Normalized 3D vector pointing toward the sun (for Lambertian calculations / diagnostics).
func get_sun_direction_3d() -> Vector3:
	var az: float = deg_to_rad(sun_azimuth_deg)
	var el: float = deg_to_rad(sun_elevation_deg)
	var cos_el: float = cos(el)
	return Vector3(cos(az) * cos_el, sin(az) * cos_el, sin(el)).normalized()


## Ground-plane 2D shadow cast vector (pointing away from the sun with elevation squash/stretch).
func get_shadow_projection_vector() -> Vector2:
	var az: float = deg_to_rad(sun_azimuth_deg)
	var away_dir := Vector2(-cos(az), -sin(az))
	var el_rad: float = deg_to_rad(sun_elevation_deg)
	# Isometric ground stretch scales inversely with tan(elevation), softly bounded for readability
	var length_factor: float = clampf(0.82 / maxf(tan(el_rad), 0.25), 0.28, 1.15)
	# Preserve clean ground depth read even when sun shines due E/W
	if absf(away_dir.y) < 0.28:
		away_dir.y = 0.28 * (1.0 if away_dir.y >= 0.0 else -1.0)
	return away_dir.normalized() * length_factor


## Cool blue-teal shadow color subtly modulated by sun energy, nightfall, and rain overcast.
func get_shadow_tint() -> Color:
	var vis: float = clampf(0.55 + sun_energy * 0.75, 0.22, 1.0)
	if current_preset == SunPreset.NIGHT:
		vis *= 0.65
	vis *= lerpf(1.0, 0.42, _rain_factor)
	return Color(base_shadow_tint.r, base_shadow_tint.g, base_shadow_tint.b, base_shadow_tint.a * vis)


func _apply_lighting() -> void:
	if not is_inside_tree():
		return
	_resolve_nodes()
	var effective_sun_col: Color = sun_color.lerp(Color(0.72, 0.80, 0.92, 1.0), _rain_factor * 0.60)
	var effective_sun_energy: float = sun_energy * lerpf(1.0, 0.34, _rain_factor)
	var effective_ambient: Color = ambient_color.lerp(ambient_color * Color(0.76, 0.84, 0.96, 1.0), _rain_factor * 0.65)
	if _sun_light != null:
		# Godot DirectionalLight2D illuminates from the top (-Y) rotated by rotation
		_sun_light.rotation = deg_to_rad(sun_azimuth_deg) + PI * 0.5
		_sun_light.height = clampf(sin(deg_to_rad(sun_elevation_deg)), 0.18, 0.96)
		_sun_light.color = effective_sun_col
		_sun_light.energy = effective_sun_energy
		_sun_light.range_item_cull_mask = 1
	if _ambient_modulate != null:
		_ambient_modulate.color = effective_ambient
