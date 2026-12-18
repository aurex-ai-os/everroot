class_name TestPhase1Systems
extends RefCounted
## Automated scene & system integration tests for Phase 1.
## Verifies depth sorting, 8-direction player movement, object anchors, and camera follow/zoom.

var passed: int = 0
var failed: int = 0


func run_all(tree: SceneTree) -> bool:
	passed = 0
	failed = 0

	var main_scene := load("res://scenes/main/main.tscn") as PackedScene
	var main := main_scene.instantiate() as GameManager
	tree.root.add_child(main)
	await tree.process_frame
	await tree.process_frame

	var world := main.get_node("PrototypeWorld") as PrototypeWorld
	var player := world.get_player()
	var sorter := world.get_depth_sorter()
	var camera := main.get_node("CameraController") as CameraController

	_assert_true(world != null and player != null and sorter != null and camera != null, "scene nodes resolved")

	_test_eight_direction_movement(player)
	_test_depth_sorting_behind_and_in_front(player, sorter)
	_test_object_heights_and_anchors(sorter)
	_test_camera_follow_and_zoom(player, camera)
	_test_debug_grid_default_off_and_toggle(world)
	_test_organic_island_landmarks_and_lighting(world, player, sorter)

	main.queue_free()
	print("[TestPhase1Systems] Passed: %d | Failed: %d" % [passed, failed])
	return failed == 0


func _assert_true(cond: bool, label: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		push_error("FAIL [%s]" % label)


func _test_eight_direction_movement(player: PrototypePlayer) -> void:
	var dirs: Array[Vector2] = [
		Vector2(0, -1),   # N
		Vector2(1, -1),   # NE
		Vector2(1, 0),    # E
		Vector2(1, 1),    # SE
		Vector2(0, 1),    # S
		Vector2(-1, 1),   # SW
		Vector2(-1, 0),   # W
		Vector2(-1, -1),  # NW
	]
	for d in dirs:
		player.set_grid_position(Vector2(0.5, 0.5))
		var start_world: Vector2 = player.global_position
		player.apply_movement(d.normalized(), false, 0.25)
		var delta_world: Vector2 = player.global_position - start_world
		var dot: float = delta_world.normalized().dot(d.normalized())
		_assert_true(delta_world.length() > 1.0 and dot > 0.90, "8-dir movement %s" % d)

	# Verify Shift running moves faster than walking
	player.set_grid_position(Vector2(0.5, 0.5))
	var walk_start: Vector2 = player.grid_position
	player.apply_movement(Vector2(1, 0), false, 0.2)
	var walk_dist: float = (player.grid_position - walk_start).length()

	player.set_grid_position(Vector2(0.5, 0.5))
	var run_start: Vector2 = player.grid_position
	player.apply_movement(Vector2(1, 0), true, 0.2)
	var run_dist: float = (player.grid_position - run_start).length()
	_assert_true(run_dist > walk_dist * 1.4, "running faster than walking")


func _test_depth_sorting_behind_and_in_front(player: PrototypePlayer, sorter: DepthSorter) -> void:
	# Find the large tree placed at (-1.6, -1.7)
	var target_tree: PrototypeObject = null
	for child in sorter.get_children():
		if child is PrototypeObject and (child as PrototypeObject).category == PrototypeObject.Category.TREE:
			target_tree = child as PrototypeObject
			break

	_assert_true(target_tree != null, "found tree in SortableEntities")
	if target_tree == null:
		return

	# Place player behind tree (smaller grid sum -> smaller world Y)
	player.set_grid_position(target_tree.grid_position + Vector2(-0.6, -0.6))
	sorter.sort_now()
	_assert_true(player.get_index() < target_tree.get_index(), "player renders behind tree")

	# Place player in front of tree (larger grid sum -> larger world Y)
	player.set_grid_position(target_tree.grid_position + Vector2(0.6, 0.6))
	sorter.sort_now()
	_assert_true(player.get_index() > target_tree.get_index(), "player renders in front of tree")


func _test_object_heights_and_anchors(sorter: DepthSorter) -> void:
	var saw_small_tree := false
	var saw_medium_tree := false
	var saw_large_tree := false
	var saw_small_rock := false
	var saw_large_rock := false
	var heights: Array[int] = []

	for child in sorter.get_children():
		if child is PrototypeObject:
			var obj := child as PrototypeObject
			var anchor: Vector2 = obj.get_sort_anchor()
			_assert_true(anchor.distance_to(obj.global_position) < 0.01, "object ground anchor matches base")
			var sprite := obj.get_node("VisualSprite") as Sprite2D
			if obj.category == PrototypeObject.Category.TREE:
				heights.append(sprite.texture.get_height())
				match obj.size_variant:
					PrototypeObject.SizeVariant.SMALL:
						saw_small_tree = true
					PrototypeObject.SizeVariant.MEDIUM:
						saw_medium_tree = true
					PrototypeObject.SizeVariant.LARGE:
						saw_large_tree = true
			else:
				match obj.size_variant:
					PrototypeObject.SizeVariant.SMALL:
						saw_small_rock = true
					PrototypeObject.SizeVariant.LARGE:
						saw_large_rock = true

	_assert_true(saw_small_tree and saw_medium_tree and saw_large_tree, "all 3 tree variants present")
	_assert_true(saw_small_rock and saw_large_rock, "both rock variants present")
	_assert_true(heights.min() < heights.max(), "trees have distinct visual heights")


func _test_camera_follow_and_zoom(player: PrototypePlayer, camera: CameraController) -> void:
	player.set_grid_position(Vector2(4.0, 4.0))
	for _i in range(25):
		camera._process(1.0 / 60.0)
	_assert_true(camera.global_position.distance_to(player.global_position) < 5.0, "camera smoothly follows player")

	camera.set_target_zoom(1.0, true)
	camera.adjust_zoom(0.5)
	for _i in range(30):
		camera._process(1.0 / 60.0)
	_assert_true(absf(camera.zoom.x - 1.5) < 0.05, "camera zoom in interpolates")

	camera.adjust_zoom(-2.0)
	_assert_true(is_equal_approx(camera.get_target_zoom(), camera.min_zoom), "camera zoom clamps to min_zoom")
	camera.adjust_zoom(10.0)
	_assert_true(is_equal_approx(camera.get_target_zoom(), camera.max_zoom), "camera zoom clamps to max_zoom")


func _test_debug_grid_default_off_and_toggle(world: PrototypeWorld) -> void:
	_assert_true(not world.is_grid_visible(), "debug grid is OFF by default")
	var turned_on: bool = world.toggle_grid()
	_assert_true(turned_on and world.is_grid_visible(), "F2 toggle turns debug grid ON")
	var turned_off: bool = world.toggle_grid()
	_assert_true((not turned_off) and (not world.is_grid_visible()), "F2 toggle turns debug grid OFF")


func _test_organic_island_landmarks_and_lighting(
	world: PrototypeWorld,
	player: PrototypePlayer,
	sorter: DepthSorter
) -> void:
	_assert_true(IslandLayout.is_island_tile(Vector2i(0, 0)), "island center is solid")
	_assert_true(not IslandLayout.is_island_tile(Vector2i(-7, 7)), "carved SW cove is outside island")
	_assert_true(not IslandLayout.is_island_tile(Vector2i(10, 10)), "outer corner is outside island")

	var landmarks: int = 0
	var saw_oklab_flame := false
	for child in sorter.get_children():
		if child is LandmarkLight:
			landmarks += 1
			var lm := child as LandmarkLight
			_assert_true(lm.get_node_or_null("GlowLight") is PointLight2D, "landmark has PointLight2D")
			var flame := lm.get_node_or_null("FlameSprite") as Sprite2D
			if flame != null and flame.material is ShaderMaterial:
				saw_oklab_flame = true
	_assert_true(landmarks >= 4, "shrine, campfire, and path lanterns present")
	_assert_true(saw_oklab_flame, "isonomicon Oklab flame shader active on campfire")

	var props_count: int = 0
	for child in sorter.get_children():
		if child is PrototypeObject and (child as PrototypeObject).category == PrototypeObject.Category.PROP:
			props_count += 1
	_assert_true(props_count >= 3, "isonomicon wildlife and outpost props present")

	var terrain := world.get_node_or_null("GroundLayer/TerrainRenderer") as TerrainRenderer
	_assert_true(terrain != null and terrain.material is ShaderMaterial, "TerrainRenderer uses Oklab cube shader")

	var player_sprite := player.get_node("VisualSprite") as Sprite2D
	_assert_true(player_sprite.texture is CanvasTexture and (player_sprite.texture as CanvasTexture).normal_texture != null, "player has normal-mapped CanvasTexture")
	_assert_true(world.get_node_or_null("GroundLayer/GroundShadows") is GroundShadows, "GroundShadows pass present")
	_assert_true(world.get_node_or_null("SunLight") is DirectionalLight2D, "DirectionalLight2D present")
