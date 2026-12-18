class_name GroundShadows
extends Node2D
## Dedicated ground-plane directional drop-shadow pass.
##
## Draws cool blue-teal diagonal shadows down-right beneath every tree, boulder,
## landmark, and player inside SortableEntities so shadows rest cleanly on top of
## terrain tiles (and neighbor tiles) while remaining strictly behind all props/actors.

@export var depth_sorter: DepthSorter

const SHADOW_TEXTURE: Texture2D = preload("res://assets/environment/shadow_ellipse.png")
## Deep cool blue-teal ambient shadow tint (~38% opacity) so warm highlights pop.
const COOL_SHADOW_TINT := Color(0.06, 0.14, 0.24, 0.38)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if depth_sorter == null or SHADOW_TEXTURE == null:
		return

	var tex_size := Vector2(SHADOW_TEXTURE.get_width(), SHADOW_TEXTURE.get_height())
	for entity in depth_sorter.get_children():
		if not (entity is Node2D) or not (entity as Node2D).visible:
			continue
		var node := entity as Node2D
		var anchor_world: Vector2 = DepthSorter.get_sort_anchor_for(node)
		var local_pos: Vector2 = to_local(anchor_world)

		var shadow_spec: Dictionary = _get_shadow_spec(node)
		var s_scale: Vector2 = shadow_spec["scale"]
		var s_offset: Vector2 = shadow_spec["offset"]

		var draw_size: Vector2 = tex_size * s_scale
		var rect_pos: Vector2 = local_pos + s_offset - draw_size * 0.5
		draw_texture_rect(SHADOW_TEXTURE, Rect2(rect_pos, draw_size), false, COOL_SHADOW_TINT)


func _get_shadow_spec(node: Node2D) -> Dictionary:
	if node.has_method("get_shadow_spec"):
		var spec_val: Variant = node.call("get_shadow_spec")
		if spec_val is Dictionary:
			return spec_val as Dictionary
	if node.is_in_group("player"):
		return {"scale": Vector2(0.56, 0.44), "offset": Vector2(4.0, 2.0)}
	return {"scale": Vector2(0.75, 0.55), "offset": Vector2(5.0, 3.0)}
