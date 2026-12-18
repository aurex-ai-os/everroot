class_name TestIsoCoordinates
extends RefCounted
## Automated unit tests for IsoCoordinates.

const EPSILON: float = 0.0001

var passed: int = 0
var failed: int = 0


func run_all() -> bool:
	passed = 0
	failed = 0

	_test_origin_conversion()
	_test_positive_coordinates()
	_test_negative_coordinates()
	_test_diagonal_coordinates()
	_test_round_trip_conversion()
	_test_tile_center_calculation()
	_test_screen_input_to_grid_direction()

	print("[TestIsoCoordinates] Passed: %d | Failed: %d" % [passed, failed])
	return failed == 0


func _assert_vec2_near(actual: Vector2, expected: Vector2, label: String) -> void:
	if actual.distance_to(expected) <= EPSILON:
		passed += 1
	else:
		failed += 1
		push_error("FAIL [%s]: expected %s, got %s" % [label, expected, actual])


func _assert_vec2i_eq(actual: Vector2i, expected: Vector2i, label: String) -> void:
	if actual == expected:
		passed += 1
	else:
		failed += 1
		push_error("FAIL [%s]: expected %s, got %s" % [label, expected, actual])


func _test_origin_conversion() -> void:
	_assert_vec2_near(IsoCoordinates.grid_to_screen(Vector2.ZERO), Vector2.ZERO, "origin grid_to_screen")
	_assert_vec2_near(IsoCoordinates.screen_to_grid(Vector2.ZERO), Vector2.ZERO, "origin screen_to_grid")
	_assert_vec2_near(IsoCoordinates.grid_to_world(Vector2.ZERO, 0.0), Vector2.ZERO, "origin grid_to_world")
	_assert_vec2_near(IsoCoordinates.world_to_grid(Vector2.ZERO, 0.0), Vector2.ZERO, "origin world_to_grid")


func _test_positive_coordinates() -> void:
	_assert_vec2_near(IsoCoordinates.grid_to_screen(Vector2(1.0, 0.0)), Vector2(32.0, 16.0), "pos (1,0)")
	_assert_vec2_near(IsoCoordinates.grid_to_screen(Vector2(0.0, 1.0)), Vector2(-32.0, 16.0), "pos (0,1)")
	_assert_vec2_near(IsoCoordinates.grid_to_screen(Vector2(3.0, 1.0)), Vector2(64.0, 64.0), "pos (3,1)")
	_assert_vec2_near(IsoCoordinates.screen_to_grid(Vector2(64.0, 64.0)), Vector2(3.0, 1.0), "pos inverse (64,64)")
	_assert_vec2_near(IsoCoordinates.grid_to_world(Vector2(2.0, 1.0), 12.0), Vector2(32.0, 36.0), "pos elevation")


func _test_negative_coordinates() -> void:
	_assert_vec2_near(IsoCoordinates.grid_to_screen(Vector2(-1.0, 0.0)), Vector2(-32.0, -16.0), "neg (-1,0)")
	_assert_vec2_near(IsoCoordinates.grid_to_screen(Vector2(0.0, -1.0)), Vector2(32.0, -16.0), "neg (0,-1)")
	_assert_vec2_near(IsoCoordinates.grid_to_screen(Vector2(-4.0, -2.0)), Vector2(-64.0, -96.0), "neg (-4,-2)")
	_assert_vec2_near(IsoCoordinates.grid_to_screen(Vector2(-2.5, 1.5)), Vector2(-128.0, -16.0), "mixed (-2.5,1.5)")
	_assert_vec2_near(IsoCoordinates.screen_to_grid(Vector2(-64.0, -96.0)), Vector2(-4.0, -2.0), "neg inverse")


func _test_diagonal_coordinates() -> void:
	# Along main vertical screen axis (x == y)
	_assert_vec2_near(IsoCoordinates.grid_to_screen(Vector2(4.0, 4.0)), Vector2(0.0, 128.0), "diag (4,4)")
	_assert_vec2_near(IsoCoordinates.grid_to_screen(Vector2(-3.0, -3.0)), Vector2(0.0, -96.0), "diag (-3,-3)")
	# Along main horizontal screen axis (x == -y)
	_assert_vec2_near(IsoCoordinates.grid_to_screen(Vector2(3.0, -3.0)), Vector2(192.0, 0.0), "diag (3,-3)")
	_assert_vec2_near(IsoCoordinates.grid_to_screen(Vector2(-2.0, 2.0)), Vector2(-128.0, 0.0), "diag (-2,2)")


func _test_round_trip_conversion() -> void:
	var samples: Array[Vector2] = [
		Vector2(0.0, 0.0),
		Vector2(1.0, 0.0),
		Vector2(0.0, 1.0),
		Vector2(5.25, 8.75),
		Vector2(-7.5, -3.125),
		Vector2(-12.34, 9.87),
		Vector2(42.0, -19.5),
		Vector2(-100.25, -100.75),
	]
	for p in samples:
		var scr: Vector2 = IsoCoordinates.grid_to_screen(p)
		var back: Vector2 = IsoCoordinates.screen_to_grid(scr)
		_assert_vec2_near(back, p, "round-trip screen %s" % p)

		var elev: float = 24.5
		var wld: Vector2 = IsoCoordinates.grid_to_world(p, elev)
		var back_wld: Vector2 = IsoCoordinates.world_to_grid(wld, elev)
		_assert_vec2_near(back_wld, p, "round-trip world %s" % p)


func _test_tile_center_calculation() -> void:
	_assert_vec2_near(IsoCoordinates.get_tile_center(Vector2i(0, 0)), Vector2(0.0, 16.0), "center (0,0)")
	_assert_vec2_near(IsoCoordinates.get_tile_center(Vector2i(-1, -1)), Vector2(0.0, -16.0), "center (-1,-1)")
	_assert_vec2_near(IsoCoordinates.get_tile_center(Vector2i(2, 0)), Vector2(64.0, 48.0), "center (2,0)")
	_assert_vec2_near(IsoCoordinates.get_tile_center(Vector2i(-3, 1)), Vector2(-128.0, -16.0), "center (-3,1)")

	var tiles: Array[Vector2i] = [
		Vector2i(0, 0),
		Vector2i(5, 3),
		Vector2i(-1, -1),
		Vector2i(-8, 4),
		Vector2i(7, -6),
	]
	for t in tiles:
		var center: Vector2 = IsoCoordinates.get_tile_center(t)
		_assert_vec2i_eq(IsoCoordinates.world_to_tile(center), t, "world_to_tile center %s" % t)


func _test_screen_input_to_grid_direction() -> void:
	# Pure screen right (D) -> grid (+x, -y) -> screen vector has y == 0 and x > 0
	var dir_e: Vector2 = IsoCoordinates.screen_input_to_grid_direction(Vector2(1.0, 0.0))
	var scr_e: Vector2 = IsoCoordinates.grid_to_screen(dir_e)
	if scr_e.x > 0.0 and absf(scr_e.y) <= EPSILON:
		passed += 1
	else:
		failed += 1
		push_error("FAIL [screen E]: got %s" % scr_e)

	# Pure screen up (W) -> grid (-x, -y) -> screen vector has x == 0 and y < 0
	var dir_n: Vector2 = IsoCoordinates.screen_input_to_grid_direction(Vector2(0.0, -1.0))
	var scr_n: Vector2 = IsoCoordinates.grid_to_screen(dir_n)
	if scr_n.y < 0.0 and absf(scr_n.x) <= EPSILON:
		passed += 1
	else:
		failed += 1
		push_error("FAIL [screen N]: got %s" % scr_n)

	# Diagonal NE (W+D) -> aligns with -Y grid axis (0, -1)
	var dir_ne: Vector2 = IsoCoordinates.screen_input_to_grid_direction(Vector2(1.0, -1.0).normalized())
	_assert_vec2_near(dir_ne, Vector2(0.0, -1.0), "screen NE aligns to -Y grid")
