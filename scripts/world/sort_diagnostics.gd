class_name SortDiagnostics
extends Node2D
## Renders ground-contact anchors and draw-order ranks when sorting diagnostics (F3) are enabled.

@export var depth_sorter: DepthSorter

const ANCHOR_COLOR := Color(1.0, 0.78, 0.25, 0.92)
const PLAYER_ANCHOR_COLOR := Color(0.35, 0.95, 1.0, 0.96)
const LABEL_BG := Color(0.06, 0.08, 0.07, 0.75)


func _ready() -> void:
	visible = false


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	if not visible or depth_sorter == null:
		return

	var font: Font = ThemeDB.fallback_font
	var font_size: int = 8
	var entries: Array[Node2D] = depth_sorter.get_sorted_entries()

	for rank in range(entries.size()):
		var entity: Node2D = entries[rank]
		if not is_instance_valid(entity):
			continue
		var world_anchor: Vector2 = DepthSorter.get_sort_anchor_for(entity)
		var local_anchor: Vector2 = to_local(world_anchor)
		var is_player: bool = entity.is_in_group("player")
		var col: Color = PLAYER_ANCHOR_COLOR if is_player else ANCHOR_COLOR

		# Horizontal sort-Y baseline and ground-anchor crosshair
		draw_line(local_anchor + Vector2(-10.0, 0.0), local_anchor + Vector2(10.0, 0.0), col, 1.0)
		draw_line(local_anchor + Vector2(0.0, -4.0), local_anchor + Vector2(0.0, 4.0), col, 1.0)
		draw_circle(local_anchor, 2.0, col)

		if font != null:
			var label: String = "#%d y=%.1f" % [rank, world_anchor.y]
			var text_pos: Vector2 = local_anchor + Vector2(6.0, 4.0)
			var text_size: Vector2 = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
			draw_rect(
				Rect2(text_pos + Vector2(-2.0, -text_size.y + 1.0), text_size + Vector2(4.0, 3.0)),
				LABEL_BG
			)
			draw_string(font, text_pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, col)
