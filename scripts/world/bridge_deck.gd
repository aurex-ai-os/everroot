class_name BridgeDeck
extends Node2D
## Walkable wooden plank bridge layered on GroundLayer (above WaterSurface, below player).
##
## Ensures the player always renders on top of the bridge planks and casts a ground shadow
## onto the deck rather than depth-sorting underneath mid-bridge.

const HD_ASSET_SCALE: float = 3.0
const BRIDGE_DIFF_PATH: String = "res://assets/environment/wooden_bridge.png"
const BRIDGE_NORM_PATH: String = "res://assets/environment/wooden_bridge_n.png"

var _bridge_tex: CanvasTexture
var _draw_pos: Vector2 = Vector2.ZERO
var _draw_size: Vector2 = Vector2(90.0, 52.0)


func _ready() -> void:
	add_to_group("bridge_post_colliders")
	_load_bridge_texture()
	_recompute_layout()


func _load_bridge_texture() -> void:
	if _bridge_tex != null:
		return
	var ctex := CanvasTexture.new()
	ctex.diffuse_texture = load(BRIDGE_DIFF_PATH) as Texture2D
	if ResourceLoader.exists(BRIDGE_NORM_PATH):
		ctex.normal_texture = load(BRIDGE_NORM_PATH) as Texture2D
	ctex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_bridge_tex = ctex


func _recompute_layout() -> void:
	if _bridge_tex == null:
		return
	_draw_size = (_bridge_tex.get_size() / HD_ASSET_SCALE) * 1.15
	var world_center: Vector2 = IsoCoordinates.grid_to_screen(IslandLayout.BRIDGE_CENTER)
	_draw_pos = world_center - Vector2(_draw_size.x * 0.5, _draw_size.y * 0.56)
	queue_redraw()


func get_post_colliders() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for post_pos in IslandLayout.BRIDGE_POST_COLLIDERS:
		out.append({"pos": post_pos, "radius": IslandLayout.BRIDGE_POST_RADIUS})
	return out


func _draw() -> void:
	if _bridge_tex == null:
		return
	# Subtle cool shadows on water beneath the two-tile bridge deck
	draw_colored_polygon(
		IsoCoordinates.get_tile_diamond(Vector2i(-3, 3)),
		Color(0.05, 0.14, 0.16, 0.13)
	)
	draw_colored_polygon(
		IsoCoordinates.get_tile_diamond(Vector2i(-3, 4)),
		Color(0.05, 0.14, 0.16, 0.13)
	)
	draw_texture_rect(_bridge_tex, Rect2(_draw_pos, _draw_size), false, Color.WHITE)
