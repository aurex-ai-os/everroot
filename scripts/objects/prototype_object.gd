class_name PrototypeObject
extends Node2D
## Base script for static Phase 1 world objects (trees and rocks).
##
## Every object maintains its ground-contact point at local (0, 0) via GroundAnchor
## so DepthSorter orders tall and short objects strictly by ground base rather than top bounds.

enum Category {
	TREE,
	ROCK,
}

enum SizeVariant {
	SMALL,
	MEDIUM,
	LARGE,
}

@export var category: Category = Category.TREE
@export var size_variant: SizeVariant = SizeVariant.MEDIUM
@export var grid_position: Vector2 = Vector2.ZERO
@export var sync_to_grid_on_ready: bool = true
@export_range(0.9, 1.1, 0.01) var visual_scale: float = 1.0
@export var flip_horizontal: bool = false
@export var tint_variation: Color = Color.WHITE
@export var wind_phase: float = 0.0

@onready var _shadow: Sprite2D = $GroundShadow
@onready var _sprite: Sprite2D = $VisualSprite
@onready var _ground_anchor: Marker2D = $GroundAnchor


func _ready() -> void:
	if sync_to_grid_on_ready:
		position = IsoCoordinates.grid_to_world(grid_position)
	_apply_visual_variant()


## Configures object placement and visual variation before or after entering the tree.
func configure(
	p_category: Category,
	p_variant: SizeVariant,
	p_grid_pos: Vector2,
	p_scale: float = 1.0,
	p_flip_h: bool = false,
	p_tint: Color = Color.WHITE,
	p_wind_phase: float = 0.0
) -> void:
	category = p_category
	size_variant = p_variant
	grid_position = p_grid_pos
	visual_scale = clampf(p_scale, 0.90, 1.10)
	flip_horizontal = p_flip_h
	tint_variation = p_tint
	wind_phase = p_wind_phase
	position = IsoCoordinates.grid_to_world(grid_position)
	if is_node_ready():
		_apply_visual_variant()


## Returns the world-space ground-contact anchor used by DepthSorter.
func get_sort_anchor() -> Vector2:
	if _ground_anchor != null:
		return _ground_anchor.global_position
	return global_position


func _apply_visual_variant() -> void:
	if _sprite == null or _shadow == null:
		return

	_sprite.centered = false
	_sprite.flip_h = flip_horizontal
	_sprite.scale = Vector2(visual_scale, visual_scale)
	_sprite.modulate = tint_variation

	if category == Category.TREE:
		match size_variant:
			SizeVariant.SMALL:
				_sprite.texture = load("res://assets/vegetation/tree_small.png") as Texture2D
				_sprite.offset = Vector2(-24.0, -63.0)
				_shadow.scale = Vector2(0.62 * visual_scale, 0.56 * visual_scale)
				_shadow.position = Vector2(3.0, 2.0)
			SizeVariant.MEDIUM:
				_sprite.texture = load("res://assets/vegetation/tree_medium.png") as Texture2D
				_sprite.offset = Vector2(-34.0, -88.0)
				_shadow.scale = Vector2(0.95 * visual_scale, 0.86 * visual_scale)
				_shadow.position = Vector2(5.0, 3.0)
			SizeVariant.LARGE:
				_sprite.texture = load("res://assets/vegetation/tree_large.png") as Texture2D
				_sprite.offset = Vector2(-46.0, -117.0)
				_shadow.scale = Vector2(1.32 * visual_scale, 1.18 * visual_scale)
				_shadow.position = Vector2(7.0, 4.0)

		# Apply subtle pixel-snapped foliage sway if shader is present
		if _sprite.material is ShaderMaterial:
			var mat := _sprite.material.duplicate() as ShaderMaterial
			mat.set_shader_parameter("phase_offset", wind_phase)
			_sprite.material = mat
	else:
		match size_variant:
			SizeVariant.SMALL, SizeVariant.MEDIUM:
				_sprite.texture = load("res://assets/environment/rock_small.png") as Texture2D
				_sprite.offset = Vector2(-17.0, -23.0)
				_shadow.scale = Vector2(0.62 * visual_scale, 0.52 * visual_scale)
				_shadow.position = Vector2(2.0, 1.5)
			SizeVariant.LARGE:
				_sprite.texture = load("res://assets/environment/rock_large.png") as Texture2D
				_sprite.offset = Vector2(-28.0, -38.0)
				_shadow.scale = Vector2(1.08 * visual_scale, 0.88 * visual_scale)
				_shadow.position = Vector2(4.0, 2.5)
