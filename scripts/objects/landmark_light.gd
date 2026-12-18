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
@export var base_light_energy: float = 1.15
@export var pulse_amplitude: float = 0.09
@export var pulse_speed: float = 2.1
@export var light_phase: float = 0.0
@export var collision_radius_grid: float = 0.34
@export var light_local_pos: Vector2 = Vector2(0.0, -24.0)

var _footprint_body: StaticBody2D
var _footprint_shape: CollisionShape2D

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
	if _light != null and pulse_amplitude > 0.0:
		var t: float = Time.get_ticks_msec() * 0.001
		_light.energy = base_light_energy + sin(t * pulse_speed + light_phase) * pulse_amplitude


func get_sort_anchor() -> Vector2:
	if _ground_anchor != null:
		return _ground_anchor.global_position
	return global_position


func get_shadow_spec() -> Dictionary:
	return {
		"scale": shadow_scale,
		"offset": shadow_offset,
	}


func get_collision_circle() -> Dictionary:
	return {
		"pos": grid_position,
		"radius": collision_radius_grid,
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
	if _footprint_shape == null:
		_footprint_shape = _footprint_body.get_node_or_null("FootprintShape") as CollisionShape2D
		if _footprint_shape == null:
			_footprint_shape = CollisionShape2D.new()
			_footprint_shape.name = "FootprintShape"
			_footprint_shape.shape = CircleShape2D.new()
			_footprint_body.add_child(_footprint_shape)
	var circle := _footprint_shape.shape as CircleShape2D
	if circle != null:
		circle.radius = maxf(2.0, collision_radius_grid * 32.0)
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
