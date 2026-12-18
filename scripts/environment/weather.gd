class_name WeatherController
extends Node2D
## Toggleable atmospheric Rain Mode weather system (F5).
##
## Manages angled viewport-tracking GPUParticles2D rain streaks, pooled isometric ground/dirt/stone
## splash rings, pond water rain ripples, overcast ambient cooling & shadow softening via
## WorldLighting, atmospheric desaturation, and campfire rain-dim + steam interactions.

signal rain_toggled(enabled: bool)

@export var rain_enabled: bool = false
@export var transition_speed: float = 2.4

var _rain_blend: float = 0.0
var _rain_particles: GPUParticles2D
var _splash_node: Node2D
var _splash_pool: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()

var _lighting: WorldLighting
var _water_surface: WaterSurface
var _terrain: TerrainRenderer
var _atmosphere_rect: ColorRect


func _ready() -> void:
	add_to_group("weather_controller")
	_rng.seed = 42071
	_setup_rain_particles()
	_setup_ground_splashes()
	call_deferred("_resolve_world_refs")


func _resolve_world_refs() -> void:
	var tree := get_tree()
	if tree == null:
		return
	var lights := tree.get_nodes_in_group("world_lighting")
	if not lights.is_empty() and lights[0] is WorldLighting:
		_lighting = lights[0] as WorldLighting
	var parent_world := get_parent()
	if parent_world != null and parent_world.get_parent() != null:
		var world_root := parent_world.get_parent()
		_water_surface = world_root.get_node_or_null("GroundLayer/WaterSurface") as WaterSurface
		_terrain = world_root.get_node_or_null("GroundLayer/TerrainRenderer") as TerrainRenderer
		var main_node := world_root.get_parent()
		if main_node != null:
			_atmosphere_rect = main_node.get_node_or_null("AtmosphereLayer/ColorGradeRect") as ColorRect
	_apply_weather_state()


func _setup_rain_particles() -> void:
	var img := Image.create(3, 18, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	for y in range(18):
		var t: float = float(y) / 17.0
		var a: float = sin(t * PI) * 0.65
		var col := Color(0.76, 0.88, 0.98, a)
		img.set_pixel(1, y, col)
		if y > 2 and y < 15:
			img.set_pixel(2, y, Color(0.76, 0.88, 0.98, a * 0.45))
	var streak_tex := ImageTexture.create_from_image(img)

	_rain_particles = GPUParticles2D.new()
	_rain_particles.name = "RainStreaks"
	_rain_particles.texture = streak_tex
	_rain_particles.amount = 160
	_rain_particles.lifetime = 1.45
	_rain_particles.preprocess = 0.5
	_rain_particles.emitting = rain_enabled
	_rain_particles.visibility_rect = Rect2(-640, -400, 1280, 800)

	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(480.0, 20.0, 0.0)
	mat.direction = Vector3(-0.24, 1.0, 0.0)
	mat.spread = 4.0
	mat.initial_velocity_min = 340.0
	mat.initial_velocity_max = 430.0
	mat.gravity = Vector3.ZERO
	mat.scale_min = 0.85
	mat.scale_max = 1.15
	mat.angle_min = 13.0
	mat.angle_max = 14.0
	mat.color = Color(0.84, 0.92, 1.0, 0.56)
	_rain_particles.process_material = mat
	add_child(_rain_particles)


func _setup_ground_splashes() -> void:
	for i in range(20):
		_splash_pool.append({
			"world_pos": Vector2.ZERO,
			"life": _rng.randf(),
			"speed": _rng.randf_range(1.8, 2.8),
			"is_water": false,
		})
	_splash_node = _RainSplashDrawer.new()
	_splash_node.name = "RainSplashes"
	_splash_node.setup(_splash_pool)
	# Attach splashes softly on GroundLayer when available, else on self
	var tree := get_tree()
	if tree != null:
		var world := get_parent().get_parent() if get_parent() != null else null
		var ground := world.get_node_or_null("GroundLayer") if world != null else null
		if ground != null:
			ground.add_child(_splash_node)
			_splash_node.z_index = 2
			return
	add_child(_splash_node)


func toggle_rain() -> bool:
	set_rain_enabled(not rain_enabled, false)
	return rain_enabled


## Enables or disables Rain Mode; instant=true snaps blend immediately (used in tests).
func set_rain_enabled(enabled: bool, instant: bool = false) -> void:
	rain_enabled = enabled
	if _rain_particles != null:
		_rain_particles.emitting = rain_enabled
	if instant:
		_rain_blend = 1.0 if rain_enabled else 0.0
		_apply_weather_state()
	rain_toggled.emit(rain_enabled)


func is_rain_enabled() -> bool:
	return rain_enabled


func get_rain_blend() -> float:
	return _rain_blend


func _process(delta: float) -> void:
	var target: float = 1.0 if rain_enabled else 0.0
	if not is_equal_approx(_rain_blend, target):
		_rain_blend = move_toward(_rain_blend, target, transition_speed * delta)
		_apply_weather_state()

	if _rain_particles != null:
		var cam := get_viewport().get_camera_2d() if get_viewport() != null else null
		var center: Vector2 = cam.global_position if cam != null else Vector2.ZERO
		_rain_particles.global_position = center - Vector2(-35.0, 220.0)

	_update_ground_splashes(delta)


func _update_ground_splashes(delta: float) -> void:
	if _splash_node == null:
		return
	var drawer := _splash_node as _RainSplashDrawer
	if _rain_blend <= 0.02:
		if drawer.visible:
			drawer.visible = false
		return
	drawer.visible = true
	drawer.rain_alpha = _rain_blend
	for s in _splash_pool:
		var next_life: float = float(s["life"]) + delta * float(s["speed"])
		if next_life >= 1.0:
			next_life -= 1.0
			var pt := Vector2(_rng.randf_range(-6.5, 7.5), _rng.randf_range(-6.5, 7.5))
			if IslandLayout.is_island_tile(Vector2i(floori(pt.x), floori(pt.y))):
				s["world_pos"] = IsoCoordinates.grid_to_screen(pt)
				s["is_water"] = _terrain != null and _terrain.is_water_at_grid(pt)
			else:
				s["world_pos"] = IsoCoordinates.grid_to_screen(Vector2(_rng.randf_range(-2.0, 3.0), _rng.randf_range(-2.0, 3.0)))
				s["is_water"] = false
		s["life"] = next_life
	drawer.queue_redraw()


func _apply_weather_state() -> void:
	if _lighting == null:
		var tree := get_tree()
		if tree != null:
			var lights := tree.get_nodes_in_group("world_lighting")
			if not lights.is_empty() and lights[0] is WorldLighting:
				_lighting = lights[0] as WorldLighting
	if _lighting != null:
		_lighting.set_weather_overcast(_rain_blend)
	if _water_surface != null:
		_water_surface.set_rain_intensity(_rain_blend)
	if _atmosphere_rect != null and _atmosphere_rect.material is ShaderMaterial:
		(_atmosphere_rect.material as ShaderMaterial).set_shader_parameter("rain_overcast", _rain_blend)

	var tree := get_tree()
	if tree != null:
		for lm in tree.get_nodes_in_group("point_light_sources"):
			if lm is LandmarkLight:
				(lm as LandmarkLight).set_rain_intensity(_rain_blend)


class _RainSplashDrawer extends Node2D:
	var pool: Array[Dictionary] = []
	var rain_alpha: float = 0.0

	func setup(p_pool: Array[Dictionary]) -> void:
		pool = p_pool
		visible = false

	func _draw() -> void:
		if rain_alpha <= 0.02:
			return
		for s in pool:
			var pos: Vector2 = s["world_pos"] as Vector2
			if pos == Vector2.ZERO:
				continue
			var t: float = float(s["life"])
			var rx: float = lerpf(1.2, 6.2 if bool(s["is_water"]) else 4.2, t)
			var ry: float = rx * 0.5
			var a: float = (1.0 - t) * rain_alpha * (0.45 if bool(s["is_water"]) else 0.28)
			var col := Color(0.84, 0.94, 1.0, a) if bool(s["is_water"]) else Color(0.76, 0.84, 0.90, a)
			var pts := PackedVector2Array()
			for i in range(9):
				var ang: float = TAU * float(i) / 8.0
				pts.append(pos + Vector2(cos(ang) * rx, sin(ang) * ry))
			draw_polyline(pts, col, 1.0, true)
