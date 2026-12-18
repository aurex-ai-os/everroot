class_name PrototypeObject
extends Node2D
## Base script for static Phase 1 world objects (vegetation and rocks).
##
## Every object maintains its ground-contact point at local (0, 0) via GroundAnchor
## so DepthSorter orders tall, medium, and low objects strictly by ground base.

enum Category {
	TREE,
	ROCK,
	PROP,
}

enum SizeVariant {
	SMALL,
	MEDIUM,
	LARGE,
}

const VEGETATION_SPECS: Dictionary = {
	"pine_tall": {
		"path": "res://assets/vegetation/pine_tall.png",
		"offset": Vector2(-44.0, -114.0),
		"shadow_scale": Vector2(1.15, 1.00),
		"shadow_pos": Vector2(7.0, 4.0),
		"sway": 1.0,
	},
	"pine_autumn": {
		"path": "res://assets/vegetation/pine_autumn.png",
		"offset": Vector2(-29.33, -114.67),
		"shadow_scale": Vector2(1.12, 0.96),
		"shadow_pos": Vector2(6.5, 3.8),
		"sway": 1.0,
	},
	"pine_olive": {
		"path": "res://assets/vegetation/pine_olive.png",
		"offset": Vector2(-30.67, -97.0),
		"shadow_scale": Vector2(0.96, 0.84),
		"shadow_pos": Vector2(5.5, 3.2),
		"sway": 0.95,
	},
	"pine_sapling": {
		"path": "res://assets/vegetation/pine_sapling.png",
		"offset": Vector2(-20.5, -65.33),
		"shadow_scale": Vector2(0.68, 0.58),
		"shadow_pos": Vector2(4.0, 2.4),
		"sway": 0.85,
	},
	"oak_medium": {
		"path": "res://assets/vegetation/oak_medium.png",
		"offset": Vector2(-42.0, -91.0),
		"shadow_scale": Vector2(0.96, 0.88),
		"shadow_pos": Vector2(5.0, 3.0),
		"sway": 1.0,
	},
	"sapling": {
		"path": "res://assets/vegetation/sapling.png",
		"offset": Vector2(-20.0, -64.0),
		"shadow_scale": Vector2(0.56, 0.50),
		"shadow_pos": Vector2(3.0, 2.0),
		"sway": 1.0,
	},
	"oak_wide": {
		"path": "res://assets/vegetation/oak_wide.png",
		"offset": Vector2(-64.0, -107.0),
		"shadow_scale": Vector2(1.24, 1.06),
		"shadow_pos": Vector2(7.0, 4.0),
		"sway": 1.0,
	},
	"ancient_moss_tree": {
		"path": "res://assets/vegetation/ancient_moss_tree.png",
		"offset": Vector2(-55.0, -118.0),
		"shadow_scale": Vector2(1.38, 1.18),
		"shadow_pos": Vector2(8.0, 4.0),
		"sway": 1.0,
	},
	"birch_tree": {
		"path": "res://assets/vegetation/birch_tree.png",
		"offset": Vector2(-32.0, -93.0),
		"shadow_scale": Vector2(0.86, 0.78),
		"shadow_pos": Vector2(5.0, 3.0),
		"sway": 1.0,
	},
	"spruce_dark": {
		"path": "res://assets/vegetation/spruce_dark.png",
		"offset": Vector2(-31.0, -95.0),
		"shadow_scale": Vector2(0.92, 0.82),
		"shadow_pos": Vector2(5.0, 3.0),
		"sway": 1.0,
	},
	"autumn_oak": {
		"path": "res://assets/vegetation/autumn_oak.png",
		"offset": Vector2(-40.0, -89.0),
		"shadow_scale": Vector2(0.98, 0.88),
		"shadow_pos": Vector2(5.0, 3.0),
		"sway": 1.0,
	},
	"gnarled_mushroom_tree": {
		"path": "res://assets/vegetation/gnarled_mushroom_tree.png",
		"offset": Vector2(-54.0, -109.0),
		"shadow_scale": Vector2(1.22, 1.04),
		"shadow_pos": Vector2(7.0, 4.0),
		"sway": 1.0,
	},
	"hollow_stump": {
		"path": "res://assets/vegetation/hollow_stump.png",
		"offset": Vector2(-33.83, -51.5),
		"shadow_scale": Vector2(1.44, 0.96),
		"shadow_pos": Vector2(4.0, 2.5),
		"sway": 0.0,
	},
	"blossom_tree": {
		"path": "res://assets/vegetation/blossom_tree.png",
		"offset": Vector2(-43.0, -82.0),
		"shadow_scale": Vector2(0.90, 0.82),
		"shadow_pos": Vector2(5.0, 3.0),
		"sway": 1.0,
	},
	"berry_bush": {
		"path": "res://assets/vegetation/berry_bush.png",
		"offset": Vector2(-25.0, -44.0),
		"shadow_scale": Vector2(0.82, 0.72),
		"shadow_pos": Vector2(3.0, 2.0),
		"sway": 0.6,
	},
	"fern_clump": {
		"path": "res://assets/vegetation/fern_clump.png",
		"offset": Vector2(-22.0, -37.0),
		"shadow_scale": Vector2(0.76, 0.68),
		"shadow_pos": Vector2(2.5, 1.5),
		"sway": 0.6,
	},
	"mossy_log": {
		"path": "res://assets/vegetation/mossy_log.png",
		"offset": Vector2(-34.0, -34.0),
		"shadow_scale": Vector2(1.10, 0.82),
		"shadow_pos": Vector2(3.5, 2.0),
		"sway": 0.0,
	},
	"leaf_bush": {
		"path": "res://assets/vegetation/leaf_bush.png",
		"offset": Vector2(-22.0, -39.0),
		"shadow_scale": Vector2(0.78, 0.70),
		"shadow_pos": Vector2(3.0, 2.0),
		"sway": 0.6,
	},
}

const HD_ASSET_SCALE: float = 3.0

const TREE_COLLISION_RADII: Dictionary = {
	"pine_tall": 0.18,
	"pine_autumn": 0.19,
	"pine_olive": 0.17,
	"pine_sapling": 0.13,
	"oak_medium": 0.18,
	"sapling": 0.12,
	"oak_wide": 0.22,
	"ancient_moss_tree": 0.22,
	"birch_tree": 0.16,
	"spruce_dark": 0.18,
	"autumn_oak": 0.18,
	"gnarled_mushroom_tree": 0.20,
	"hollow_stump": 0.46,
	"blossom_tree": 0.18,
	"berry_bush": 0.18,
	"fern_clump": 0.12,
	"mossy_log": 0.22,
	"leaf_bush": 0.18,
}

const PROP_SPECS: Dictionary = {
	"bare_bear": {
		"path": "res://assets/environment/bare_bear.png",
		"offset": Vector2(-13.0, -27.5),
		"shadow_scale": Vector2(0.76, 0.56),
		"shadow_pos": Vector2(5.0, 2.5),
		"radius": 0.26,
	},
	"ancient_ruin": {
		"path": "res://assets/environment/ancient_ruin.png",
		"offset": Vector2(-26.0, -45.0),
		"shadow_scale": Vector2(1.38, 0.96),
		"shadow_pos": Vector2(8.0, 4.0),
		"radius": 0.44,
	},
	"wooden_crate": {
		"path": "res://assets/environment/wooden_crate.png",
		"offset": Vector2(-10.0, -15.0),
		"shadow_scale": Vector2(0.50, 0.36),
		"shadow_pos": Vector2(3.5, 2.0),
		"radius": 0.24,
	},
	"wooden_sign": {
		"path": "res://assets/environment/wooden_sign.png",
		"offset": Vector2(-13.33, -36.5),
		"shadow_scale": Vector2(0.42, 0.34),
		"shadow_pos": Vector2(3.5, 2.0),
		"radius": 0.16,
	},
	"wooden_fence": {
		"path": "res://assets/environment/wooden_fence.png",
		"offset": Vector2(-36.0, -39.33),
		"shadow_scale": Vector2(1.48, 0.38),
		"ao_rot": -26.57,
		"slope": -0.5,
		"shadow_pos": Vector2(4.0, 2.5),
		"radius": 0.28,
	},
	"wooden_bridge": {
		"path": "res://assets/environment/wooden_bridge.png",
		"offset": Vector2(-45.0, -32.0),
		"shadow_scale": Vector2(0.10, 0.10),
		"shadow_pos": Vector2(0.0, 0.0),
		"radius": 0.0,
	},
}

@export var category: Category = Category.TREE
@export var size_variant: SizeVariant = SizeVariant.MEDIUM
@export var vegetation_id: String = ""
@export var grid_position: Vector2 = Vector2.ZERO
@export var sync_to_grid_on_ready: bool = true
@export_range(0.9, 1.1, 0.01) var visual_scale: float = 1.0
@export var flip_horizontal: bool = false
@export var tint_variation: Color = Color.WHITE
@export var wind_phase: float = 0.0
@export var sway_speed: float = 1.65
@export var sway_strength: float = 6.0
@export var collision_radius_grid: float = 0.24

var _footprint_body: StaticBody2D
var _footprint_poly: CollisionPolygon2D

@onready var _shadow: Sprite2D = $GroundShadow
@onready var _sprite: Sprite2D = $VisualSprite
@onready var _ground_anchor: Marker2D = $GroundAnchor


func _ready() -> void:
	if sync_to_grid_on_ready:
		position = IsoCoordinates.grid_to_world(grid_position)
	_apply_visual_variant()


## Configures object placement and visual variation before or after entering the tree.
func configure(
	p_category: Category,
	p_variant: SizeVariant,
	p_grid_pos: Vector2,
	p_scale: float = 1.0,
	p_flip_h: bool = false,
	p_tint: Color = Color.WHITE,
	p_wind_phase: float = 0.0,
	p_vegetation_id: String = ""
) -> void:
	category = p_category
	size_variant = p_variant
	vegetation_id = p_vegetation_id
	grid_position = p_grid_pos
	visual_scale = clampf(p_scale, 0.90, 1.10)
	flip_horizontal = p_flip_h
	tint_variation = p_tint
	wind_phase = p_wind_phase
	position = IsoCoordinates.grid_to_world(grid_position)
	if is_node_ready():
		_apply_visual_variant()


## Returns the world-space ground-contact anchor used by DepthSorter.
func get_sort_anchor() -> Vector2:
	if _ground_anchor != null:
		return _ground_anchor.global_position
	return global_position


func _apply_visual_variant() -> void:
	if _sprite == null or _shadow == null:
		return

	_sprite.centered = false
	_sprite.flip_h = flip_horizontal
	var hd_scale: float = visual_scale / HD_ASSET_SCALE
	_sprite.scale = Vector2(hd_scale, hd_scale)
	_sprite.modulate = tint_variation

	if category == Category.TREE:
		var resolved_id: String = vegetation_id
		if resolved_id.is_empty() or not VEGETATION_SPECS.has(resolved_id):
			match size_variant:
				SizeVariant.SMALL:
					resolved_id = "pine_sapling"
				SizeVariant.MEDIUM:
					resolved_id = "pine_olive"
				SizeVariant.LARGE:
					resolved_id = "pine_autumn"

		var spec: Dictionary = VEGETATION_SPECS[resolved_id]
		collision_radius_grid = float(TREE_COLLISION_RADII.get(resolved_id, 0.24)) * visual_scale
		var diff_path: String = spec["path"] as String
		var norm_path: String = diff_path.trim_suffix(".png") + "_n.png"
		var ctex := _build_canvas_texture(diff_path, norm_path)
		_sprite.texture = ctex

		var base_offset: Vector2 = (spec["offset"] as Vector2) * HD_ASSET_SCALE
		if flip_horizontal and ctex != null:
			base_offset.x = -(float(ctex.get_width()) + base_offset.x)
		_sprite.offset = base_offset

		# Per-node GroundShadow hidden; GroundShadows pass renders all directional shadows on ground plane
		_shadow.visible = false

		if _sprite.material is ShaderMaterial:
			var mat := _sprite.material.duplicate() as ShaderMaterial
			var derived_phase: float = fmod(absf(position.x * 0.037 + position.y * 0.061) + wind_phase, TAU)
			mat.set_shader_parameter("phase_offset", derived_phase)
			mat.set_shader_parameter("sway_speed", sway_speed)
			mat.set_shader_parameter("sway_strength", sway_strength * float(spec["sway"]))
			mat.set_shader_parameter("is_shadow", false)
			_sprite.material = mat
	elif category == Category.PROP:
		var prop_id: String = vegetation_id if PROP_SPECS.has(vegetation_id) else "wooden_crate"
		var prop_spec: Dictionary = PROP_SPECS[prop_id]
		collision_radius_grid = float(prop_spec.get("radius", 0.24)) * visual_scale
		var prop_diff: String = prop_spec["path"] as String
		var prop_norm: String = prop_diff.trim_suffix(".png") + "_n.png"
		var prop_tex := _build_canvas_texture(prop_diff, prop_norm)
		_sprite.texture = prop_tex
		var p_offset: Vector2 = (prop_spec["offset"] as Vector2) * HD_ASSET_SCALE
		if flip_horizontal and prop_tex != null:
			p_offset.x = -(float(prop_tex.get_width()) + p_offset.x)
		_sprite.offset = p_offset
		_shadow.visible = false
	else:
		match size_variant:
			SizeVariant.SMALL, SizeVariant.MEDIUM:
				collision_radius_grid = 0.22 * visual_scale
				_sprite.texture = _build_canvas_texture(
					"res://assets/environment/rock_small.png",
					"res://assets/environment/rock_small_n.png"
				)
				_sprite.offset = Vector2(-14.5, -22.0) * HD_ASSET_SCALE
			SizeVariant.LARGE:
				collision_radius_grid = 0.32 * visual_scale
				_sprite.texture = _build_canvas_texture(
					"res://assets/environment/rock_large.png",
					"res://assets/environment/rock_large_n.png"
				)
				_sprite.offset = Vector2(-21.5, -33.0) * HD_ASSET_SCALE
		_shadow.visible = false

	_sync_physics_collider()
	var sc := get_node_or_null("ShadowCaster") as ShadowCaster
	if sc != null:
		sc.sync_now()


## Returns ground-plane directional shadow scale and down-right offset for GroundShadows.
func get_shadow_spec() -> Dictionary:
	if category == Category.TREE:
		var resolved_id: String = vegetation_id
		if resolved_id.is_empty() or not VEGETATION_SPECS.has(resolved_id):
			match size_variant:
				SizeVariant.SMALL:
					resolved_id = "pine_sapling"
				SizeVariant.MEDIUM:
					resolved_id = "pine_olive"
				SizeVariant.LARGE:
					resolved_id = "pine_autumn"
		var spec: Dictionary = VEGETATION_SPECS[resolved_id]
		return {
			"scale": (spec["shadow_scale"] as Vector2) * visual_scale,
			"offset": spec["shadow_pos"] as Vector2,
		}
	if category == Category.PROP:
		var prop_id: String = vegetation_id if PROP_SPECS.has(vegetation_id) else "wooden_crate"
		var prop_spec: Dictionary = PROP_SPECS[prop_id]
		return {
			"scale": (prop_spec["shadow_scale"] as Vector2) * visual_scale,
			"offset": prop_spec["shadow_pos"] as Vector2,
		}
	if size_variant == SizeVariant.LARGE:
		return {"scale": Vector2(1.12, 0.88) * visual_scale, "offset": Vector2(5.0, 3.0)}
	return {"scale": Vector2(0.64, 0.52) * visual_scale, "offset": Vector2(3.0, 2.0)}


func get_collision_circle() -> Dictionary:
	return {
		"pos": grid_position,
		"radius": collision_radius_grid,
	}


## Returns base-accurate ground-contact footprint in logical grid space for sliding collision.
func get_collision_footprint() -> Dictionary:
	if category == Category.PROP and vegetation_id == "wooden_fence":
		var span: float = 0.92 * visual_scale
		return {
			"shape": "segment",
			"a": grid_position + Vector2(0.0, -span),
			"b": grid_position + Vector2(0.0, span),
			"radius": 0.16 * visual_scale,
		}
	if category == Category.TREE and vegetation_id == "hollow_stump":
		return {
			"shape": "ellipse",
			"pos": grid_position,
			"rx": 0.48 * visual_scale,
			"ry": 0.44 * visual_scale,
		}
	return {
		"shape": "ellipse",
		"pos": grid_position,
		"rx": collision_radius_grid,
		"ry": collision_radius_grid,
	}


## Returns ground-contact ambient occlusion oval spec for ShadowCaster.
func get_ao_spec() -> Dictionary:
	if category == Category.TREE:
		var resolved_id: String = vegetation_id if VEGETATION_SPECS.has(vegetation_id) else "pine_olive"
		match resolved_id:
			"hollow_stump":
				return {"scale": Vector2(1.44, 0.96) * visual_scale, "rot_deg": 0.0, "alpha": 0.38}
			"pine_autumn":
				return {"scale": Vector2(0.92, 0.62) * visual_scale, "rot_deg": 0.0, "alpha": 0.34}
			"pine_sapling":
				return {"scale": Vector2(0.56, 0.38) * visual_scale, "rot_deg": 0.0, "alpha": 0.32}
			_:
				return {"scale": Vector2(0.78, 0.54) * visual_scale, "rot_deg": 0.0, "alpha": 0.34}
	if category == Category.PROP:
		var pid: String = vegetation_id if PROP_SPECS.has(vegetation_id) else "wooden_crate"
		var pspec: Dictionary = PROP_SPECS[pid]
		return {
			"scale": (pspec["shadow_scale"] as Vector2) * visual_scale,
			"rot_deg": float(pspec.get("ao_rot", 0.0)),
			"alpha": 0.38,
		}
	if size_variant == SizeVariant.LARGE:
		return {"scale": Vector2(1.00, 0.72) * visual_scale, "rot_deg": 0.0, "alpha": 0.36}
	return {"scale": Vector2(0.58, 0.42) * visual_scale, "rot_deg": 0.0, "alpha": 0.34}


## Returns base line screen slope (dy/dx) for angled isometric props so shadows lock to all posts.
func get_shadow_ground_slope() -> float:
	if category == Category.PROP and vegetation_id == "wooden_fence":
		var slope: float = float(PROP_SPECS["wooden_fence"].get("slope", -0.5))
		return -slope if flip_horizontal else slope
	return 0.0


func _sync_physics_collider() -> void:
	if not is_in_group("world_colliders"):
		add_to_group("world_colliders")
	if _footprint_body == null:
		_footprint_body = get_node_or_null("FootprintBody") as StaticBody2D
		if _footprint_body == null:
			_footprint_body = StaticBody2D.new()
			_footprint_body.name = "FootprintBody"
			add_child(_footprint_body)
	if _footprint_poly == null:
		_footprint_poly = _footprint_body.get_node_or_null("FootprintPoly") as CollisionPolygon2D
		if _footprint_poly == null:
			_footprint_poly = CollisionPolygon2D.new()
			_footprint_poly.name = "FootprintPoly"
			_footprint_body.add_child(_footprint_poly)

	var fp: Dictionary = get_collision_footprint()
	var pts := PackedVector2Array()
	if str(fp.get("shape", "ellipse")) == "segment":
		var a_local: Vector2 = (fp["a"] as Vector2) - grid_position
		var b_local: Vector2 = (fp["b"] as Vector2) - grid_position
		var r: float = float(fp.get("radius", 0.16))
		for grid_pt in [
			a_local + Vector2(-r, -r),
			a_local + Vector2(r, -r),
			b_local + Vector2(r, r),
			b_local + Vector2(-r, r),
		]:
			pts.append(IsoCoordinates.grid_to_screen(grid_pt))
		_footprint_poly.disabled = false
	else:
		var rx: float = float(fp.get("rx", collision_radius_grid))
		var ry: float = float(fp.get("ry", collision_radius_grid))
		_footprint_poly.disabled = rx <= 0.001 or ry <= 0.001
		if not _footprint_poly.disabled:
			for i in range(10):
				var ang: float = TAU * float(i) / 10.0
				pts.append(IsoCoordinates.grid_to_screen(Vector2(cos(ang) * rx, sin(ang) * ry)))
	_footprint_poly.polygon = pts
	_footprint_body.collision_layer = 0
	_footprint_body.collision_mask = 0


func _build_canvas_texture(diff_path: String, norm_path: String) -> CanvasTexture:
	var ctex := CanvasTexture.new()
	ctex.diffuse_texture = load(diff_path) as Texture2D
	if ResourceLoader.exists(norm_path):
		ctex.normal_texture = load(norm_path) as Texture2D
	ctex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	return ctex
