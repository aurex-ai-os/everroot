class_name DepthSorter
extends Node2D
## Deterministic ground-contact depth sorter for 2.5D isometric entities.
##
## All direct Node2D children are sorted by their ground-contact anchor's
## global Y coordinate (with global X and instance ID as deterministic tie-breakers).
## Tree draw order is updated via move_child() without relying on arbitrary z_index values.

var _sortable_cache: Array[Node2D] = []
var _rank_lookup: Dictionary = {}


func _ready() -> void:
	# Explicit child-order sorting replaces Godot's built-in y_sort_enabled
	# so custom ground-contact anchors and deterministic tie-breaking are preserved.
	y_sort_enabled = false
	sort_now()


func _process(_delta: float) -> void:
	sort_now()


## Recomputes draw order of all direct Node2D children based on ground-contact anchors.
func sort_now() -> void:
	_sortable_cache.clear()
	for child in get_children():
		if child is Node2D and child.visible:
			_sortable_cache.append(child as Node2D)

	if _sortable_cache.size() <= 1:
		_rebuild_rank_lookup()
		return

	_sortable_cache.sort_custom(_compare_entities)
	_rebuild_rank_lookup()

	# Move only nodes whose tree order changed to minimize scene-tree churn.
	var target_idx: int = 0
	for entity in _sortable_cache:
		if entity.get_index() != target_idx:
			move_child(entity, target_idx)
		target_idx += 1


## Returns the ground-contact world position used as the depth-sorting key for an entity.
static func get_sort_anchor_for(entity: Node2D) -> Vector2:
	if entity.has_method("get_sort_anchor"):
		var anchor_val: Variant = entity.call("get_sort_anchor")
		if anchor_val is Vector2:
			return anchor_val as Vector2
	return entity.global_position


## Returns the latest sorted entity list (back-to-front).
func get_sorted_entries() -> Array[Node2D]:
	return _sortable_cache


## Returns sorting diagnostics {rank, total, anchor} for a given entity.
func get_sort_info(entity: Node2D) -> Dictionary:
	var anchor: Vector2 = get_sort_anchor_for(entity)
	var rank: int = _rank_lookup.get(entity.get_instance_id(), -1)
	return {
		"rank": rank,
		"total": _sortable_cache.size(),
		"anchor": anchor,
	}


func _rebuild_rank_lookup() -> void:
	_rank_lookup.clear()
	for i in range(_sortable_cache.size()):
		_rank_lookup[_sortable_cache[i].get_instance_id()] = i


func _compare_entities(a: Node2D, b: Node2D) -> bool:
	var anchor_a: Vector2 = get_sort_anchor_for(a)
	var anchor_b: Vector2 = get_sort_anchor_for(b)

	if not is_equal_approx(anchor_a.y, anchor_b.y):
		return anchor_a.y < anchor_b.y
	if not is_equal_approx(anchor_a.x, anchor_b.x):
		return anchor_a.x < anchor_b.x
	return a.get_instance_id() < b.get_instance_id()
