class_name LandmarkLight
extends Node2D
## Depth-sorted illuminated landmark (e.g., Cyan Crystal Shrine or warm Lantern Post).
##
## Combines a normal-mapped CanvasTexture visual sprite, ground-contact anchor,
## directional shadow footprint, and a gently pulsing PointLight2D.

@export var grid_position: Vector2 = Vector2.ZERO
@export var sync_to_grid_on_ready: bool = true
@export var diffuse_path: String = "res://assets/environment/crystal_shrine.png"
@export var normal_path: String = "res://assets/environment/crystal_shrine_n.png"
@export var sprite_offset: Vector2 = Vector2(-28.0, -70.0)
@export var shadow_scale: Vector2 = Vector2(1.05, 0.85)
@export var shadow_offset: Vector2 = Vector2(6.0, 3.5)
@export var ao_scale: Vector2 = Vector2(0.75, 0.54)
@export var ao_alpha: float = 0.36
@export var base_light_energy: float = 1.15
@export var pulse_amplitude: float = 0.09
@export var pulse_speed: float = 2.1
@export var light_phase: float = 0.0
@export var collision_radius_grid: float = 0.34
@export var light_local_pos: Vector2 = Vector2(0.0, -24.0)
@export var is_campfire: bool = false

var _rain_intensity: float = 0.0
var _steam_particles: GPUParticles2D
var _lighting: WorldLighting
var _base_halo_alpha: float = 0.24
var _footprint_body: StaticBody2D
var _footprint_poly: CollisionPolygon2D

const HD_ASSET_SCALE: float = 3.0

@onready var _sprite: Sprite2D = $VisualSprite
@onready var _ground_anchor: Marker2D = $GroundAnchor
@onready var _halo: Sprite2D = get_node_or_null("EmissiveHalo")
@onready var _light: PointLight2D = $GlowLight


func _ready() -> void:
	add_to_group("point_light_sources")
	if sync_to_grid_on_ready:
		position = IsoCoordinates.grid_to_world(grid_position)
	_apply_visual()


func configure(p_grid_pos: Vector2) -> void:
	grid_position = p_grid_pos
	position = IsoCoordinates.grid_to_world(grid_position)
	if is_node_ready():
		_apply_visual()


func _process(_delta: float) -> void:
	if _lighting == null:
		var tree := get_tree()
		if tree != null:
			var lights := tree.get_nodes_in_group("world_lighting")
			if not lights.is_empty() and lights[0] is WorldLighting:
				_lighting = lights[0] as WorldLighting

	var night_boost: float = 1.0
	if _lighting != null:
		if _lighting.current_preset == WorldLighting.SunPreset.NIGHT:
			night_boost = 1.65
		elif _lighting.current_preset == WorldLighting.SunPreset.SUNSET:
			night_boost = 1.25

	if _light != null and pulse_amplitude > 0.0:
		var t: float = Time.get_ticks_msec() * 0.001
		var wave: float = sin(t * pulse_speed + light_phase)
		if is_campfire:
			# Layered organic hearth flame flicker + rain mist dim
			wave = wave * 0.60 + sin(t * (pulse_speed * 2.37) + light_phase * 1.4) * 0.30 + cos(t * 11.3 + light_phase) * 0.18
			var rain_dim: float = lerpf(1.0, 0.78, _rain_intensity)
			_light.energy = maxf(0.35, (base_light_energy + wave * pulse_amplitude) * rain_dim * night_boost)
		else:
			_light.energy = (base_light_energy + wave * pulse_amplitude) * night_boost

	if _halo != null:
		_halo.modulate.a = clampf(_base_halo_alpha * lerpf(1.0, 1.55, (night_boost - 1.0) / 0.65), 0.15, 0.45)


func set_rain_intensity(rain_val: float) -> void:
	_rain_intensity = clampf(rain_val, 0.0, 1.0)
	if not is_campfire:
		return
	if _steam_particles == null and _rain_intensity > 0.05:
		_create_steam_particles()
	if _steam_particles != null:
		_steam_particles.emitting = _rain_intensity > 0.05


func _create_steam_particles() -> void:
	var p := GPUParticles2D.new()
	p.name = "RainSteam"
	p.position = light_local_pos + Vector2(0.0, -4.0)
	p.amount = 10
	p.lifetime = 0.85
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(6.0, 2.0, 0.0)
	mat.direction = Vector3(0.08, -1.0, 0.0)
	mat.spread = 18.0
	mat.initial_velocity_min = 10.0
	mat.initial_velocity_max = 18.0
	mat.gravity = Vector3(4.0, -8.0, 0.0)
	mat.scale_min = 1.6
	mat.scale_max = 3.2
	mat.color = Color(0.78, 0.84, 0.90, 0.24)
	p.process_material = mat
	p.emitting = _rain_intensity > 0.05
	add_child(p)
	_steam_particles = p


func get_sort_anchor() -> Vector2:
	if _ground_anchor != null:
		return _ground_anchor.global_position
	return global_position


func get_shadow_spec() -> Dictionary:
	return {
		"scale": shadow_scale,
		"offset": shadow_offset,
	}


func get_ao_spec() -> Dictionary:
	return {
		"scale": ao_scale,
		"rot_deg": 0.0,
		"alpha": ao_alpha,
	}


func get_collision_circle() -> Dictionary:
	return {
		"pos": grid_position,
		"radius": collision_radius_grid,
	}


func get_collision_footprint() -> Dictionary:
	return {
		"shape": "ellipse",
		"pos": grid_position,
		"rx": collision_radius_grid,
		"ry": collision_radius_grid,
	}


func _sync_physics_collider() -> void:
	if not is_in_group("world_colliders"):
		add_to_group("world_colliders")
	if _footprint_body == null:
		_footprint_body = get_node_or_null("FootprintBody") as StaticBody2D
		if _footprint_body == null:
			_footprint_body = StaticBody2D.new()
			_footprint_body.name = "FootprintBody"
			add_child(_footprint_body)
	if _footprint_poly == null:
		_footprint_poly = _footprint_body.get_node_or_null("FootprintPoly") as CollisionPolygon2D
		if _footprint_poly == null:
			_footprint_poly = CollisionPolygon2D.new()
			_footprint_poly.name = "FootprintPoly"
			_footprint_body.add_child(_footprint_poly)
	var pts := PackedVector2Array()
	_footprint_poly.disabled = collision_radius_grid <= 0.001
	if not _footprint_poly.disabled:
		for i in range(10):
			var ang: float = TAU * float(i) / 10.0
			pts.append(IsoCoordinates.grid_to_screen(Vector2(cos(ang) * collision_radius_grid, sin(ang) * collision_radius_grid)))
	_footprint_poly.polygon = pts
	_footprint_body.collision_layer = 0
	_footprint_body.collision_mask = 0


func _apply_visual() -> void:
	if _sprite == null:
		return
	var ctex := CanvasTexture.new()
	ctex.diffuse_texture = load(diffuse_path) as Texture2D
	ctex.normal_texture = load(normal_path) as Texture2D
	ctex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_sprite.texture = ctex
	_sprite.centered = false
	_sprite.scale = Vector2(1.0 / HD_ASSET_SCALE, 1.0 / HD_ASSET_SCALE)
	_sprite.offset = sprite_offset * HD_ASSET_SCALE
	if _light != null:
		_light.energy = base_light_energy
		if light_local_pos != Vector2.ZERO:
			_light.position = light_local_pos
	if _halo != null and light_local_pos != Vector2.ZERO:
		_halo.position = light_local_pos
	_sync_physics_collider()
	var sc := get_node_or_null("ShadowCaster") as ShadowCaster
	if sc != null:
		sc.sync_now()
