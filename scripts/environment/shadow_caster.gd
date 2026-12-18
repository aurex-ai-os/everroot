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
const AO_ELLIPSE_TEX: Texture2D = preload("res://assets/environment/shadow_ellipse.png")

@export var source_sprite_path: NodePath = NodePath("../VisualSprite")
@export var anchor_path: NodePath = NodePath("../GroundAnchor")
@export var shadow_opacity_scale: float = 1.0
@export var enabled: bool = true

var _source_sprite: Sprite2D
var _anchor: Marker2D
var _shadow_sprite: Sprite2D
var _local_shadow_sprite: Sprite2D
var _ao_sprite: Sprite2D
var _shadow_material: ShaderMaterial
var _local_shadow_material: ShaderMaterial
var _shadow_layer: Node2D
var _lighting: WorldLighting
var _uses_wind_shader: bool = false


func _ready() -> void:
	process_priority = 10
	call_deferred("_initialize_shadow")


func _exit_tree() -> void:
	for sp in [_shadow_sprite, _local_shadow_sprite, _ao_sprite]:
		if sp != null and is_instance_valid(sp):
			sp.queue_free()
	_shadow_sprite = null
	_local_shadow_sprite = null
	_ao_sprite = null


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

	_ao_sprite = Sprite2D.new()
	_ao_sprite.name = "%s_AO" % parent.name
	_ao_sprite.texture = AO_ELLIPSE_TEX
	_ao_sprite.light_mask = 2
	_ao_sprite.z_index = -1
	_ao_sprite.centered = true
	_shadow_layer.add_child(_ao_sprite)

	_local_shadow_sprite = Sprite2D.new()
	_local_shadow_sprite.name = "%s_LocalShadow" % parent.name
	_local_shadow_sprite.light_mask = 2
	_local_shadow_sprite.centered = false
	_local_shadow_sprite.visible = false
	_shadow_layer.add_child(_local_shadow_sprite)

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
		if _local_shadow_sprite != null:
			_local_shadow_sprite.visible = false
		if _ao_sprite != null:
			_ao_sprite.visible = false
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

	var vis_on: bool = get_parent() is CanvasItem and (get_parent() as CanvasItem).visible and _source_sprite.visible
	_shadow_sprite.visible = vis_on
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

	if _local_shadow_sprite != null:
		if _local_shadow_sprite.texture != resolved_tex:
			_local_shadow_sprite.texture = resolved_tex
		_local_shadow_sprite.centered = _source_sprite.centered
		_local_shadow_sprite.offset = _source_sprite.offset
		_local_shadow_sprite.hframes = _source_sprite.hframes
		_local_shadow_sprite.vframes = _source_sprite.vframes
		_local_shadow_sprite.region_enabled = _source_sprite.region_enabled
		_local_shadow_sprite.region_rect = _source_sprite.region_rect
		_local_shadow_sprite.frame = _source_sprite.frame
		_local_shadow_sprite.flip_h = _source_sprite.flip_h


func _update_shadow_transform() -> void:
	if _shadow_sprite == null or _source_sprite == null or _shadow_layer == null:
		return

	var parent_node := get_parent() as Node2D
	var anchor_world: Vector2 = _anchor.global_position if _anchor != null else parent_node.global_position

	var cast_vec := Vector2(0.55, 0.36)
	var tint := Color(0.05, 0.08, 0.14, 0.38)
	var local_strength: float = 0.10
	if _lighting != null:
		cast_vec = _lighting.get_shadow_projection_vector()
		tint = _lighting.get_shadow_tint()
		local_strength = _lighting.get_local_shadow_strength()

	# Fade directional shadow smoothly near bright local PointLight2D campfires/lanterns/shrine
	var light_info: Dictionary = _sample_local_point_lights(anchor_world)
	var sun_fade: float = float(light_info["sun_fade"])
	var parent_vis: bool = get_parent() is CanvasItem and (get_parent() as CanvasItem).visible and _source_sprite.visible
	var extra_fade: float = 1.0
	if parent_node.has_method("get_shadow_visibility_multiplier"):
		extra_fade = clampf(float(parent_node.call("get_shadow_visibility_multiplier")), 0.0, 1.0)

	tint.a = clampf(tint.a * shadow_opacity_scale * sun_fade * extra_fade, 0.02, 0.50)
	if _shadow_material != null:
		_shadow_material.set_shader_parameter("shadow_color", tint)
	_shadow_sprite.visible = parent_vis and extra_fade > 0.03

	# Ground-contact ambient occlusion oval planted directly under base anchor
	if _ao_sprite != null:
		var ao_scale := Vector2(0.45, 0.36)
		var ao_rot: float = 0.0
		var ao_alpha: float = 0.34
		if parent_node.has_method("get_ao_spec"):
			var ao_spec: Dictionary = parent_node.call("get_ao_spec") as Dictionary
			ao_scale = ao_spec.get("scale", ao_scale) as Vector2
			ao_rot = float(ao_spec.get("rot_deg", 0.0))
			ao_alpha = float(ao_spec.get("alpha", 0.34))
		var effective_ao: float = clampf(ao_alpha * shadow_opacity_scale * lerpf(0.65, 1.0, sun_fade) * extra_fade, 0.0, 0.48)
		_ao_sprite.visible = parent_vis and effective_ao > 0.02
		_ao_sprite.global_position = anchor_world
		_ao_sprite.scale = ao_scale
		_ao_sprite.rotation_degrees = ao_rot
		_ao_sprite.modulate = Color(0.18, 0.24, 0.34, effective_ao)

	# 2D affine skew + vertical squash transform pinned strictly to the ground-contact foot/base pixel
	var s: Vector2 = _source_sprite.scale
	var slope: float = 0.0
	if parent_node.has_method("get_shadow_ground_slope"):
		slope = float(parent_node.call("get_shadow_ground_slope"))
	var x_axis := Vector2(s.x + slope * cast_vec.x * s.x, slope * (1.0 + cast_vec.y) * s.x)
	var y_axis := Vector2(-cast_vec.x * s.y, -cast_vec.y * s.y)
	_shadow_sprite.transform = Transform2D(x_axis, y_axis, Vector2.ZERO)
	_shadow_sprite.global_position = anchor_world

	# Optional faint secondary shadow projected away from nearest bright PointLight2D (Night/Evening)
	if _local_shadow_sprite != null:
		var has_local: bool = bool(light_info["has_local"]) and local_strength > 0.05 and parent_vis and extra_fade > 0.05
		if has_local:
			var l_vec: Vector2 = light_info["cast_vec"] as Vector2
			var l_alpha: float = clampf(float(light_info["local_alpha"]) * local_strength * shadow_opacity_scale * extra_fade, 0.0, 0.34)
			if l_alpha > 0.02:
				_local_shadow_sprite.visible = true
				if _local_shadow_material != null:
					_local_shadow_material.set_shader_parameter("shadow_color", Color(0.03, 0.05, 0.11, l_alpha))
				var lx_axis := Vector2(s.x + slope * l_vec.x * s.x, slope * (1.0 + l_vec.y) * s.x)
				var ly_axis := Vector2(-l_vec.x * s.y, -l_vec.y * s.y)
				_local_shadow_sprite.transform = Transform2D(lx_axis, ly_axis, Vector2.ZERO)
				_local_shadow_sprite.global_position = anchor_world
			else:
				_local_shadow_sprite.visible = false
		else:
			_local_shadow_sprite.visible = false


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

	if _local_shadow_sprite != null:
		var l_shader: Shader = TREE_WIND_SHADER if _uses_wind_shader else SHADOW_SILHOUETTE_SHADER
		if _local_shadow_material == null or _local_shadow_material.shader != l_shader:
			_local_shadow_material = ShaderMaterial.new()
			_local_shadow_material.shader = l_shader
			if _uses_wind_shader:
				_local_shadow_material.set_shader_parameter("is_shadow", true)
		if _local_shadow_sprite.material != _local_shadow_material:
			_local_shadow_sprite.material = _local_shadow_material


func _sync_wind_uniforms() -> void:
	if not _uses_wind_shader or _shadow_material == null or _source_sprite == null:
		return
	var src_mat := _source_sprite.material as ShaderMaterial
	if src_mat == null:
		return
	var sp: Variant = src_mat.get_shader_parameter("sway_speed")
	var st: Variant = src_mat.get_shader_parameter("sway_strength")
	var ph: Variant = src_mat.get_shader_parameter("phase_offset")
	for mat in [_shadow_material, _local_shadow_material]:
		if mat != null:
			mat.set_shader_parameter("is_shadow", true)
			mat.set_shader_parameter("sway_speed", sp)
			mat.set_shader_parameter("sway_strength", st)
			mat.set_shader_parameter("phase_offset", ph)


func _sample_local_point_lights(world_pt: Vector2) -> Dictionary:
	var tree := get_tree()
	if tree == null:
		return {"sun_fade": 1.0, "has_local": false, "cast_vec": Vector2.ZERO, "local_alpha": 0.0}
	var fade: float = 1.0
	var best_weight: float = 0.0
	var best_cast := Vector2.ZERO
	var parent_node := get_parent()
	for lm in tree.get_nodes_in_group("point_light_sources"):
		if lm is Node2D and lm != parent_node:
			var light_pt: Vector2 = (lm as Node2D).global_position
			var diff: Vector2 = world_pt - light_pt
			var d: float = diff.length()
			if d < 118.0:
				var falloff: float = clampf(1.0 - d / 118.0, 0.0, 1.0)
				fade = minf(fade, lerpf(1.0, 0.24, falloff))
				if d > 8.0 and not (parent_node is LandmarkLight):
					var glow: PointLight2D = lm.get_node_or_null("GlowLight") as PointLight2D
					var energy: float = glow.energy if glow != null else 1.0
					var w: float = falloff * energy
					if w > best_weight:
						best_weight = w
						var dir: Vector2 = diff / d
						if absf(dir.y) < 0.22:
							dir.y = 0.22 if dir.y >= 0.0 else -0.22
							dir = dir.normalized()
						best_cast = dir * lerpf(0.32, 0.68, falloff)
	return {
		"sun_fade": fade,
		"has_local": best_weight > 0.05,
		"cast_vec": best_cast,
		"local_alpha": clampf(best_weight * 0.32, 0.0, 0.34),
	}


func get_shadow_sprite() -> Sprite2D:
	return _shadow_sprite


func get_ao_sprite() -> Sprite2D:
	return _ao_sprite


func get_local_shadow_sprite() -> Sprite2D:
	return _local_shadow_sprite
