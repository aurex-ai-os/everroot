class_name ShadowCaster
extends Node
## Reusable dynamic sprite-copy shadow component.
##
## Clones its parent's current Sprite2D texture, region, flip_h, and animation frame into a
## solid cool blue-teal silhouette sprite inside GroundLayer/DynamicShadows (strictly above
## terrain tiles & planks and below all Y-sorted entities), skewed & flattened dynamically
## from WorldLighting's global sun direction vector with ground-contact foot pivot pinning.

const SHADOW_SILHOUETTE_SHADER: Shader = preload("res://shaders/shadow_silhouette.gdshader")
const TREE_WIND_SHADER: Shader = preload("res://shaders/tree_wind.gdshader")

@export var source_sprite_path: NodePath = NodePath("../VisualSprite")
@export var anchor_path: NodePath = NodePath("../GroundAnchor")
@export var shadow_opacity_scale: float = 1.0
@export var enabled: bool = true

var _source_sprite: Sprite2D
var _anchor: Marker2D
var _shadow_sprite: Sprite2D
var _shadow_material: ShaderMaterial
var _shadow_layer: Node2D
var _lighting: WorldLighting
var _uses_wind_shader: bool = false


func _ready() -> void:
	process_priority = 10
	call_deferred("_initialize_shadow")


func _exit_tree() -> void:
	if _shadow_sprite != null and is_instance_valid(_shadow_sprite):
		_shadow_sprite.queue_free()
		_shadow_sprite = null


func _initialize_shadow() -> void:
	if not enabled or not is_inside_tree():
		return
	if _shadow_sprite != null and is_instance_valid(_shadow_sprite):
		return
	var parent := get_parent()
	if parent == null:
		return

	_source_sprite = get_node_or_null(source_sprite_path) as Sprite2D
	_anchor = get_node_or_null(anchor_path) as Marker2D
	if _source_sprite == null:
		return

	var tree := get_tree()
	if tree == null:
		return
	var layers := tree.get_nodes_in_group("dynamic_shadow_layer")
	if not layers.is_empty() and layers[0] is Node2D:
		_shadow_layer = layers[0] as Node2D
	var lights := tree.get_nodes_in_group("world_lighting")
	if not lights.is_empty() and lights[0] is WorldLighting:
		_lighting = lights[0] as WorldLighting
	if _shadow_layer == null:
		return

	_shadow_sprite = Sprite2D.new()
	_shadow_sprite.name = "%s_Shadow" % parent.name
	_shadow_sprite.light_mask = 2
	_shadow_sprite.centered = false
	_ensure_shadow_shader_matched()
	_shadow_layer.add_child(_shadow_sprite)

	_sync_sprite_copy()
	_update_shadow_transform()


func _process(_delta: float) -> void:
	if not enabled:
		if _shadow_sprite != null:
			_shadow_sprite.visible = false
		return
	if _shadow_sprite == null:
		_initialize_shadow()
		return
	_sync_sprite_copy()
	_update_shadow_transform()


## Forces immediate sync (useful after configuring sprite variants or teleporting in tests).
func sync_now() -> void:
	if _shadow_sprite == null:
		_initialize_shadow()
	if _shadow_sprite != null:
		_sync_sprite_copy()
		_update_shadow_transform()


func _sync_sprite_copy() -> void:
	if _source_sprite == null or _shadow_sprite == null:
		return
	var src_tex: Texture2D = _source_sprite.texture
	if src_tex == null:
		_shadow_sprite.visible = false
		return

	_shadow_sprite.visible = get_parent() is CanvasItem and (get_parent() as CanvasItem).visible and _source_sprite.visible
	var resolved_tex: Texture2D = (src_tex as CanvasTexture).diffuse_texture if src_tex is CanvasTexture else src_tex
	if _shadow_sprite.texture != resolved_tex:
		_shadow_sprite.texture = resolved_tex

	_shadow_sprite.centered = _source_sprite.centered
	_shadow_sprite.offset = _source_sprite.offset
	_shadow_sprite.hframes = _source_sprite.hframes
	_shadow_sprite.vframes = _source_sprite.vframes
	_shadow_sprite.region_enabled = _source_sprite.region_enabled
	_shadow_sprite.region_rect = _source_sprite.region_rect
	_shadow_sprite.frame = _source_sprite.frame
	_shadow_sprite.flip_h = _source_sprite.flip_h
	_ensure_shadow_shader_matched()
	_sync_wind_uniforms()


func _update_shadow_transform() -> void:
	if _shadow_sprite == null or _source_sprite == null or _shadow_layer == null:
		return

	var parent_node := get_parent() as Node2D
	var anchor_world: Vector2 = _anchor.global_position if _anchor != null else parent_node.global_position

	var cast_vec := Vector2(0.55, 0.36)
	var tint := Color(0.05, 0.08, 0.14, 0.38)
	if _lighting != null:
		cast_vec = _lighting.get_shadow_projection_vector()
		tint = _lighting.get_shadow_tint()

	# Fade shadow gently when sitting next to a bright PointLight2D campfire/lantern/shrine
	var light_fade: float = _compute_local_point_light_fade(anchor_world)
	tint.a = clampf(tint.a * shadow_opacity_scale * light_fade, 0.05, 0.50)
	if _shadow_material != null:
		_shadow_material.set_shader_parameter("shadow_color", tint)

	# 2D affine skew + vertical squash transform pinned strictly to the ground-contact foot anchor
	var s: Vector2 = _source_sprite.scale
	var x_axis := Vector2(s.x, 0.0)
	var y_axis := Vector2(-cast_vec.x * s.y, -cast_vec.y * s.y)
	_shadow_sprite.transform = Transform2D(x_axis, y_axis, Vector2.ZERO)
	_shadow_sprite.global_position = anchor_world


func _ensure_shadow_shader_matched() -> void:
	if _source_sprite == null or _shadow_sprite == null:
		return
	var src_mat := _source_sprite.material as ShaderMaterial
	var wants_wind: bool = src_mat != null and src_mat.shader == TREE_WIND_SHADER
	if _shadow_material == null or wants_wind != _uses_wind_shader:
		_uses_wind_shader = wants_wind
		_shadow_material = ShaderMaterial.new()
		_shadow_material.shader = TREE_WIND_SHADER if _uses_wind_shader else SHADOW_SILHOUETTE_SHADER
		if _uses_wind_shader:
			_shadow_material.set_shader_parameter("is_shadow", true)
	if _shadow_sprite.material != _shadow_material:
		_shadow_sprite.material = _shadow_material


func _sync_wind_uniforms() -> void:
	if not _uses_wind_shader or _shadow_material == null or _source_sprite == null:
		return
	var src_mat := _source_sprite.material as ShaderMaterial
	if src_mat == null:
		return
	_shadow_material.set_shader_parameter("is_shadow", true)
	_shadow_material.set_shader_parameter("sway_speed", src_mat.get_shader_parameter("sway_speed"))
	_shadow_material.set_shader_parameter("sway_strength", src_mat.get_shader_parameter("sway_strength"))
	_shadow_material.set_shader_parameter("phase_offset", src_mat.get_shader_parameter("phase_offset"))


func _compute_local_point_light_fade(world_pt: Vector2) -> float:
	var tree := get_tree()
	if tree == null:
		return 1.0
	var fade: float = 1.0
	for lm in tree.get_nodes_in_group("point_light_sources"):
		if lm is Node2D and lm != get_parent():
			var d: float = world_pt.distance_to((lm as Node2D).global_position)
			if d < 96.0:
				fade = minf(fade, lerpf(0.62, 1.0, d / 96.0))
	return fade


func get_shadow_sprite() -> Sprite2D:
	return _shadow_sprite
