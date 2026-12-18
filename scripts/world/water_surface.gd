class_name WaterSurface
extends Node2D
## Dynamic animated water surface overlay rendered over WATER_RIVER pond diamonds.
##
## Works together with TerrainRenderer water basin cubes and PrototypePlayer wading
## physics to display continuous flowing ripples, sun glints, and player foot wakes.

const WATER_SHADER: Shader = preload("res://shaders/water_animated.gdshader")

var _water_polys: Array[Dictionary] = []
var _shader_mat: ShaderMaterial


func _ready() -> void:
	_shader_mat = ShaderMaterial.new()
	_shader_mat.shader = WATER_SHADER
	material = _shader_mat


## Configures isometric water diamond polygons from TerrainRenderer's WATER_RIVER tiles.
func configure_water_tiles(water_tiles: Array[Vector2i], water_set: Dictionary, tile_size: Vector2) -> void:
	_water_polys.clear()
	for coords in water_tiles:
		var pts := IsoCoordinates.get_tile_diamond(coords, tile_size)
		# Per-vertex shore proximity factor in Color.r (0.0 on land boundary vertices, 1.0 interior)
		var v_offsets: Array[Vector2i] = [
			Vector2i(0, 0),
			Vector2i(1, 0),
			Vector2i(1, 1),
			Vector2i(0, 1),
		]
		var cols := PackedColorArray()
		for off in v_offsets:
			var corner_grid := coords + off
			var interior := true
			for check_dx in [-1, 0]:
				for check_dy in [-1, 0]:
					var adj := corner_grid + Vector2i(check_dx, check_dy)
					if not water_set.has(adj):
						interior = false
						break
				if not interior:
					break
			var corner_depth: float = clampf(1.0 - sqrt(
				pow((float(corner_grid.x) - IslandLayout.POND_CENTER.x) / IslandLayout.POND_RADII.x, 2.0)
				+ pow((float(corner_grid.y) - IslandLayout.POND_CENTER.y) / IslandLayout.POND_RADII.y, 2.0)
			) * 0.85, 0.05, 1.0)
			cols.append(Color(1.0 if interior else 0.0, corner_depth, 1.0, 1.0))

		_water_polys.append({
			"pts": pts,
			"cols": cols,
		})
	queue_redraw()


## Updates animated wake uniforms cleanly when the player wades or swims in water.
func set_player_wake(world_pos: Vector2, wading_strength: float, speed_norm: float) -> void:
	if _shader_mat == null:
		return
	_shader_mat.set_shader_parameter("player_world_pos", world_pos)
	_shader_mat.set_shader_parameter("player_in_water", clampf(wading_strength, 0.0, 1.0))
	_shader_mat.set_shader_parameter("player_speed_norm", clampf(speed_norm, 0.0, 1.0))


## Drives continuous falling rain splash ripples directly across the pond water surface.
func set_rain_intensity(rain_val: float) -> void:
	if _shader_mat != null:
		_shader_mat.set_shader_parameter("rain_strength", clampf(rain_val, 0.0, 1.0))


func _draw() -> void:
	for poly in _water_polys:
		draw_polygon(poly["pts"], poly["cols"])
