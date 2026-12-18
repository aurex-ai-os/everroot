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
	_test_solid_object_collisions(player, sorter)
	_test_water_physics_and_animation(world, player)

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
		player.set_grid_position(Vector2(1.4, -5.0))
		var start_world: Vector2 = player.global_position
		player.apply_movement(d.normalized(), false, 0.25)
		var delta_world: Vector2 = player.global_position - start_world
		var dot: float = delta_world.normalized().dot(d.normalized())
		_assert_true(delta_world.length() > 1.0 and dot > 0.90, "8-dir movement %s" % d)

	# Verify Shift running moves faster than walking
	player.set_grid_position(Vector2(1.4, -5.0))
	var walk_start: Vector2 = player.grid_position
	player.apply_movement(Vector2(1, 0), false, 0.2)
	var walk_dist: float = (player.grid_position - walk_start).length()

	player.set_grid_position(Vector2(1.4, -5.0))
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
	var saw_fire_shader := false
	for child in sorter.get_children():
		if child is LandmarkLight:
			landmarks += 1
			var lm := child as LandmarkLight
			_assert_true(lm.get_node_or_null("GlowLight") is PointLight2D, "landmark has PointLight2D")
			var vis := lm.get_node_or_null("VisualSprite") as Sprite2D
			if vis != null and vis.material is ShaderMaterial:
				saw_fire_shader = true
	_assert_true(landmarks >= 5, "shrine, campfires, and lanterns present")
	_assert_true(saw_fire_shader, "flickering campfire flame shader active")

	var props_count: int = 0
	for child in sorter.get_children():
		if child is PrototypeObject and (child as PrototypeObject).category == PrototypeObject.Category.PROP:
			props_count += 1
	_assert_true(props_count >= 3, "isonomicon wildlife and outpost props present")

	var terrain := world.get_node_or_null("GroundLayer/TerrainRenderer") as TerrainRenderer
	_assert_true(terrain != null and terrain.material is ShaderMaterial, "TerrainRenderer uses Oklab cube shader")

	var player_sprite := player.get_node("VisualSprite") as Sprite2D
	_assert_true(player_sprite.texture is CanvasTexture and (player_sprite.texture as CanvasTexture).normal_texture != null, "player has normal-mapped CanvasTexture")

	var shadow_layer := world.get_node_or_null("GroundLayer/DynamicShadows") as Node2D
	_assert_true(shadow_layer != null and shadow_layer.is_in_group("dynamic_shadow_layer"), "DynamicShadows layer present below entities")
	_assert_true(world.get_node_or_null("SunLight") is DirectionalLight2D, "DirectionalLight2D present")

	# Verify ShadowCaster components & sun angle control (F4 preset cycling updates shadow skew)
	var player_caster := player.get_node_or_null("ShadowCaster") as ShadowCaster
	_assert_true(player_caster != null and player_caster.get_shadow_sprite() != null, "player has active sprite-copy ShadowCaster")
	var lighting := world.get_lighting()
	_assert_true(lighting != null, "WorldLighting controller present")
	if lighting != null and player_caster != null:
		player_caster.sync_now()
		var morning_y_axis: Vector2 = player_caster.get_shadow_sprite().transform.y
		world.cycle_sun_preset() # -> NOON
		world.cycle_sun_preset() # -> SUNSET
		player_caster.sync_now()
		var sunset_y_axis: Vector2 = player_caster.get_shadow_sprite().transform.y
		_assert_true(morning_y_axis.distance_to(sunset_y_axis) > 0.05, "sun angle change rotates/stretches ShadowCaster dynamically")
		lighting.apply_preset(WorldLighting.SunPreset.MORNING)

		# Verify player shadow & AO contact oval stay pinned to GroundAnchor and sync facing frames
		player.set_grid_position(Vector2(0.5, 1.5))
		player.apply_movement(Vector2(1.0, 0.0), false, 0.06)
		var player_anchor := player.get_node("GroundAnchor") as Marker2D
		var p_shadow := player_caster.get_shadow_sprite()
		var p_ao := player_caster.get_ao_sprite()
		_assert_true(p_ao != null and p_ao.global_position.distance_to(player_anchor.global_position) < 0.05, "AO contact oval stays planted directly under GroundAnchor")
		_assert_true(p_shadow.global_position.distance_to(player_anchor.global_position) < 0.05, "player shadow stays pinned to GroundAnchor on movement")
		_assert_true(p_shadow.frame == player_sprite.frame and p_shadow.hframes == player_sprite.hframes, "player shadow syncs directional animation frame and hframes")

		# Verify Night Mode (F4 cycle) + dynamic multi-light secondary campfire shadow
		world.cycle_sun_preset() # NOON
		world.cycle_sun_preset() # SUNSET
		world.cycle_sun_preset() # NIGHT
		_assert_true(lighting.current_preset == WorldLighting.SunPreset.NIGHT, "F4 cycle includes Night Mode")
		_assert_true(lighting.ambient_color.b > lighting.ambient_color.r and lighting.ambient_color.r < 0.30, "Night Mode uses readable deep indigo ambient")
		player.set_grid_position(Vector2(1.75, 3.5)) # Right beside campfire_cauldron at (2.5, 3.5)
		player_caster.sync_now()
		var local_sh := player_caster.get_local_shadow_sprite()
		_assert_true(local_sh != null and local_sh.visible, "secondary multi-light shadow casts away from nearby campfire at Night")
		lighting.apply_preset(WorldLighting.SunPreset.MORNING)

	# Verify Rain Mode (WeatherController F5 toggle)
	var weather := world.get_weather()
	_assert_true(weather != null, "WeatherController present in world")
	if weather != null and lighting != null:
		var clear_shadow_a: float = lighting.get_shadow_tint().a
		weather.set_rain_enabled(true, true)
		_assert_true(weather.is_rain_enabled(), "Rain Mode toggles ON cleanly")
		_assert_true(lighting.get_shadow_tint().a < clear_shadow_a, "Rain overcast softens directional shadows")
		weather.set_rain_enabled(false, true)
		_assert_true(not weather.is_rain_enabled(), "Rain Mode toggles OFF cleanly")

	# Verify every single tree & stump sits strictly on GRASS (never cobblestone, dirt, water, or dock)
	var tree_count: int = 0
	var wind_phases: Array[float] = []
	var saw_wind_shadow := false
	for child in sorter.get_children():
		if child is PrototypeObject and (child as PrototypeObject).category == PrototypeObject.Category.TREE:
			tree_count += 1
			var tree_obj := child as PrototypeObject
			_assert_true(terrain.is_grass_tile_at(tree_obj.grid_position), "tree/stump spawns strictly on grass")
			var t_vis := tree_obj.get_node_or_null("VisualSprite") as Sprite2D
			if t_vis != null and t_vis.material is ShaderMaterial:
				var t_mat := t_vis.material as ShaderMaterial
				if t_mat.shader != null and t_mat.shader.resource_path.ends_with("tree_wind.gdshader"):
					wind_phases.append(float(t_mat.get_shader_parameter("phase_offset")))
			var t_caster := tree_obj.get_node_or_null("ShadowCaster") as ShadowCaster
			if t_caster != null and t_caster.get_shadow_sprite() != null:
				var s_mat := t_caster.get_shadow_sprite().material as ShaderMaterial
				if s_mat != null and s_mat.shader != null and s_mat.shader.resource_path.ends_with("tree_wind.gdshader"):
					if bool(s_mat.get_shader_parameter("is_shadow")):
						saw_wind_shadow = true
	_assert_true(tree_count >= 12, "grass-only pine trees and stumps populated")
	_assert_true(wind_phases.size() >= 12, "trees use tree_wind.gdshader with phase_offset")
	_assert_true(saw_wind_shadow, "tree ShadowCasters sync matching tree_wind.gdshader shadow pass")


func _test_solid_object_collisions(player: PrototypePlayer, sorter: DepthSorter) -> void:
	var tested_tree := false
	var tested_stump := false
	var tested_landmark := false
	var tested_prop := false
	var tested_fence := false

	for child in sorter.get_children():
		if child is PrototypeObject:
			var obj := child as PrototypeObject
			if obj.category == PrototypeObject.Category.TREE:
				if obj.vegetation_id == "hollow_stump" and not tested_stump:
					tested_stump = _verify_collider_blocks_player(player, obj.grid_position, 0.44, "huge stump full root footprint blocks pass-through")
				elif not tested_tree:
					tested_tree = _verify_collider_blocks_player(player, obj.grid_position, obj.collision_radius_grid, "tree trunk blocks pass-through")
			elif obj.category == PrototypeObject.Category.PROP:
				if obj.vegetation_id == "wooden_fence" and not tested_fence:
					_assert_true(obj.get_shadow_ground_slope() < -0.1, "wooden_fence aligns diagonal shadow slope cleanly to posts")
					var end_pt: Vector2 = obj.grid_position + Vector2(0.0, 0.65)
					tested_fence = _verify_collider_blocks_player(player, end_pt, 0.14, "diagonal wooden_fence blocks pass-through along rail posts")
				elif not tested_prop:
					tested_prop = _verify_collider_blocks_player(player, obj.grid_position, obj.collision_radius_grid, "prop blocks pass-through")
		elif child is LandmarkLight and not tested_landmark:
			var lm := child as LandmarkLight
			tested_landmark = _verify_collider_blocks_player(player, lm.grid_position, lm.collision_radius_grid, "landmark blocks pass-through")

	_assert_true(tested_tree and tested_stump and tested_landmark and tested_prop and tested_fence, "footprint colliders verified for trees, stump, landmarks, crate/props, and fence")


func _verify_collider_blocks_player(player: PrototypePlayer, target_pos: Vector2, obj_r: float, label: String) -> bool:
	var is_fence_seg: bool = label.find("wooden_fence") >= 0
	var approach_offset: Vector2 = Vector2(obj_r + player.collision_radius_grid + 0.35, 0.0) if is_fence_seg else Vector2(0.0, obj_r + player.collision_radius_grid + 0.35)
	var approach_start: Vector2 = target_pos + approach_offset
	player.set_grid_position(approach_start)
	for _i in range(12):
		var delta_world: Vector2 = IsoCoordinates.grid_to_world(target_pos) - IsoCoordinates.grid_to_world(player.grid_position)
		if delta_world.length() < 0.01:
			break
		player.apply_movement(delta_world.normalized(), false, 0.08)
	var final_dist: float = absf(player.grid_position.x - target_pos.x) if is_fence_seg else player.grid_position.distance_to(target_pos)
	_assert_true(final_dist >= (player.collision_radius_grid + obj_r) - 0.04, label)
	return true


func _test_water_physics_and_animation(world: PrototypeWorld, player: PrototypePlayer) -> void:
	var terrain := world.get_node_or_null("GroundLayer/TerrainRenderer") as TerrainRenderer
	var water_surf := world.get_node_or_null("GroundLayer/WaterSurface") as WaterSurface
	_assert_true(water_surf != null and water_surf.material is ShaderMaterial, "animated WaterSurface shader active")
	_assert_true(terrain != null and terrain.get_water_tiles().size() >= 14, "expanded pond spans at least 14 cohesive water tiles")
	_assert_true(terrain.is_water_at_grid(IslandLayout.POND_CENTER), "expanded SW pond center tile is water")
	_assert_true(not terrain.is_water_at_grid(Vector2(0.5, 0.5)), "island plaza is dry land")

	# Verify entering deep water switches smoothly to FLOATING / SWIMMING state
	player.set_grid_position(Vector2(-4.0, 4.0))
	player.apply_movement(Vector2(0.0, 1.0), false, 0.25)
	_assert_true(player.is_in_water and player.is_swimming, "entering deep pond water activates swimming/floating state")
	var player_mat := (player.get_node("VisualSprite") as Sprite2D).material as ShaderMaterial
	_assert_true(player_mat != null and float(player_mat.get_shader_parameter("water_submerge")) > 0.5, "swimming clips/submerges lower legs beneath water ripple collar")

	# Verify walking straight ON TOP of the wooden bridge deck keeps player dry and fast
	var bridge_deck := world.get_node_or_null("GroundLayer/BridgeDeck") as BridgeDeck
	_assert_true(bridge_deck != null, "walkable BridgeDeck present on GroundLayer")
	_assert_true(terrain.is_water_at_grid(IslandLayout.BRIDGE_CENTER), "wooden dock bridges across pond water tiles (not dry grass)")
	player.set_grid_position(IslandLayout.BRIDGE_CENTER)
	_assert_true(IslandLayout.is_on_bridge(player.grid_position) and not player.is_in_water and not player.is_swimming, "standing on wooden bridge returns player to dry ground state")
	_assert_true(not terrain.is_water_blocked_at_grid(IslandLayout.BRIDGE_CENTER), "wooden bridge overrides underlying water blocking")

	# Walk cleanly from the dirt shoreline bank (-2.5, 1.5) out onto dock planks over water
	player.set_grid_position(Vector2(-2.5, 1.5))
	for _i in range(12):
		player.apply_movement(Vector2(-0.894, 0.447), false, 0.04)
	_assert_true(player.grid_position.y > 2.8 and IslandLayout.is_on_bridge(player.grid_position) and not player.is_in_water, "player walks cleanly from dirt shoreline out onto dock planks over water")

	# Attempt walking sideways off the bridge edge (+x/+y = screen SE down-right) -> blocked by side rail
	player.set_grid_position(IslandLayout.BRIDGE_CENTER)
	player.apply_movement(Vector2(0.7, 0.7), false, 0.4)
	_assert_true(player.grid_position.x <= IslandLayout.BRIDGE_WALK_X_MAX + 0.01, "bridge side railing prevents phasing off side of planks")
