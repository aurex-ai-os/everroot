extends SceneTree
## Headless automated test runner for Phase 1.
## Run via: godot --headless --path /home/hell/everroot --script tests/run_tests.gd


func _initialize() -> void:
	call_deferred("_run_async")


func _run_async() -> void:
	var all_ok: bool = true

	var iso_suite := TestIsoCoordinates.new()
	if not iso_suite.run_all():
		all_ok = false

	var sys_suite := TestPhase1Systems.new()
	if not await sys_suite.run_all(self):
		all_ok = false

	if all_ok:
		print("[TEST SUITE] ALL TESTS PASSED")
		quit(0)
	else:
		push_error("[TEST SUITE] SOME TESTS FAILED")
		quit(1)
