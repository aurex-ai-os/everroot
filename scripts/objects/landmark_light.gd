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

@onready var _sprite: Sprite2D = $VisualSprite
@onready var _ground_anchor: Marker2D = $GroundAnchor
@onready var _light: PointLight2D = $GlowLight


func _ready() -> void:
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


func _apply_visual() -> void:
	if _sprite == null:
		return
	var ctex := CanvasTexture.new()
	ctex.diffuse_texture = load(diffuse_path) as Texture2D
	ctex.normal_texture = load(normal_path) as Texture2D
	ctex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.texture = ctex
	_sprite.centered = false
	_sprite.offset = sprite_offset
	if _light != null:
		_light.energy = base_light_energy
