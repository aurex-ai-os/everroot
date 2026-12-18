# Phase 1 Completion Report — Everroot

## 1. Summary of What Was Implemented

Phase 1 delivers a runnable, modular Godot 4 prototype establishing the isometric rendering and spatial foundation for Everroot:

- **Isometric Coordinate System (`IsoCoordinates`)**: Implemented `grid_to_screen()`, `screen_to_grid()`, `grid_to_world()`, `world_to_grid()`, `get_tile_center()`, `world_to_tile()`, `get_tile_diamond()`, and `screen_input_to_grid_direction()` using `64x32` logical tile dimensions and supporting positive, negative, zero, and fractional coordinates.
- **Isometric Terrain Prototype (`TerrainRenderer`)**: Built a 20x20 (`[-10, 9] x [-10, 9]`) diamond-shaped terrain grid rendered in a single cached `CanvasItem` draw pass with 4 grass variants, 2 dirt variants, 2 stone variants, subtle per-tile tint modulation, and a south-facing 2.5D soil island rim.
- **Depth Sorting (`DepthSorter`)**: Implemented ground-contact anchor sorting via deterministic child ordering (`move_child()`), supporting custom `get_sort_anchor()` positions on the player's feet, tree trunk bases, and rock bases without fixed `z_index` hacks.
- **Player Prototype (`PrototypePlayer`)**: Created an original 8-direction pixel-art explorer spritesheet (`32x44` per frame, 8 directions) with visible head/hood, torso, belt, pack, and grounded boots; implemented 8-direction screen-space movement mapped cleanly into isometric grid space plus `Shift` running.
- **Camera System (`CameraController`)**: Implemented an independent `Camera2D` with frame-rate-independent follow smoothing and clamped mouse-wheel zoom (`0.5x` to `3.0x` in `0.25x` steps).
- **Environment Objects (`PrototypeObject`)**: Created Small/Medium/Large trees (`48x68`, `68x94`, `92x124`) with pixel-snapped wind sway and Small/Large mossy rocks (`34x28`, `56x46`), each with ground shadows, `GroundAnchor` markers, and controlled variation.
- **Debug & Diagnostic Systems**: Built `DebugOverlay` (`F1`), `DebugGrid` (`F2`), and `SortDiagnostics` (`F3`) on separated layers.

## 2. Files Created

- Configuration & Resources:
  - `project.godot`
  - `scripts/core/world_config.gd`
  - `resources/default_world_config.tres`
- Core, Camera, & UI:
  - `scripts/core/game_manager.gd`
  - `scripts/camera/camera_controller.gd`
  - `scripts/ui/debug_overlay.gd`
  - `scenes/main/main.tscn`
  - `scenes/ui/debug_overlay.tscn`
- World, Terrain, & Sorting:
  - `scripts/world/iso_coordinates.gd`
  - `scripts/world/terrain_renderer.gd`
  - `scripts/world/debug_grid.gd`
  - `scripts/world/depth_sorter.gd`
  - `scripts/world/sort_diagnostics.gd`
  - `scripts/world/prototype_world.gd`
  - `scenes/world/prototype_world.tscn`
- Player & Environment Objects:
  - `scripts/player/prototype_player.gd`
  - `scripts/objects/prototype_object.gd`
  - `scenes/player/prototype_player.tscn`
  - `scenes/objects/tree.tscn`
  - `scenes/objects/rock.tscn`
- Assets & Shaders:
  - `assets/terrain/grass_0.png` .. `grass_3.png`, `dirt_0.png`, `dirt_1.png`, `stone_0.png`, `stone_1.png`, `island_rim.png`
  - `assets/vegetation/tree_small.png`, `tree_medium.png`, `tree_large.png`
  - `assets/environment/rock_small.png`, `rock_large.png`, `shadow_ellipse.png`
  - `assets/characters/player_sheet.png`
  - `shaders/foliage_sway.gdshader`
- Tests & Documentation:
  - `tests/test_iso_coordinates.gd`
  - `tests/test_phase1_systems.gd`
  - `tests/run_tests.gd`
  - `documentation/ARCHITECTURE.md`
  - `documentation/DEVELOPMENT_ROADMAP.md`
  - `documentation/PHASE_1_REPORT.md`

## 3. Key Technical Decisions

1. **Top-Corner Origin Convention for Tiles**: Integer tile `(tx, ty)` spans `[tx, tx+1) x [ty, ty+1)`, placing its center at `(tx + 0.5, ty + 0.5)`. This makes `world_to_tile()` a clean `floor()` operation and keeps `grid_to_screen(0, 0) == (0, 0)`.
2. **Single-Pass Cached Terrain Draw**: Rather than spawning 400 individual `Sprite2D` nodes, `TerrainRenderer` computes layout once and caches draw commands in `_draw()`, keeping Phase 1 lightweight and cleanly decoupled from future chunked `TileMapLayer` terrain.
3. **Explicit `move_child()` Depth Sorter**: Instead of opaque engine `y_sort_enabled`, `DepthSorter` explicitly orders children with deterministic `(y, x, instance_id)` tie-breaking and exposes live rank/anchor data to `DebugOverlay` and `SortDiagnostics`.
4. **Screen-Input Foreshortening Compensation**: `IsoCoordinates.screen_input_to_grid_direction()` accounts for the 2:1 tile aspect ratio so `W/A/S/D` move cleanly along screen cardinals while `W+D`, `S+D`, `S+A`, `W+A` align with the isometric tile axes at uniform logical ground speed.
5. **Pixel-Snapped Foliage Sway**: `foliage_sway.gdshader` rounds displacement to integer texel centers so Nearest filtering never blurs sprite pixels.

## 4. Tests Performed & Results

| Verification | Method | Result |
|---|---|---|
| Headless asset import & startup check | `godot --headless --import` & `--quit-after 3` | Passed (0 errors) |
| Isometric coordinate unit tests (Test A, B) | `TestIsoCoordinates` (origin, positive, negative, diagonal, round-trip, tile center, screen input) | **46 / 46 Passed** |
| Phase 1 system integration tests (Test C–G) | `TestPhase1Systems` (8-dir movement, Shift run, behind/in-front sorting, height/anchor checks, camera follow & zoom) | **44 / 44 Passed** |
| Graphical playtest & visual inspection (Test H, I, J) | Live OpenGL window via `graphical_playtest.gd` capturing `640x360` screenshots at `0.5x`, `1.0x`, `2.0x` zoom, behind/front tree sorting, and `F3` diagnostics | Passed; verified crisp Nearest pixels, accurate sorting, and fixed HUD |

Note on test environment: The installed engine on this workstation is `Godot 4.8.stable.arch_linux`, and automated tests were executed using `godot --headless` and a live graphical SceneTree driver (`graphical_playtest.gd`). In the single-frame automated screenshot captures (`< 1s` runtime), Godot's 1-second rolling FPS counter reports `1–2` due to short capture window; interactive runtime maintains full frame rate.

## 5. Known Issues & Remaining Limitations

- **No Collision Blocking Yet**: By design (to keep Phase 1 free of premature physics and allow unhindered depth-sorting tests), the player can walk through tree trunks and rocks.
- **No Canopy Occlusion Reveal**: When standing directly behind a large tree canopy, the player is hidden behind the foliage rather than revealed with a dither/fade mask.
- **Flat Single-Elevation Ground**: All tiles currently reside at `elevation = 0.0`; multi-level cliffs/ramps are deferred to later phases.
- **Single-Point Sort Keys**: Suitable for trees, rocks, and characters; multi-tile wide structures (walls/buildings) will require segmented or extent-based sorting in Phase 4.

## 6. Recommended Phase 2 Tasks

1. Migrate static prototype terrain to a chunk-ready `TileMapLayer` / procedural chunk manager using `IsoCoordinates`.
2. Add lightweight trunk/rock ground footprint collision (sliding circle/capsule collision without heavy rigidbody overhead).
3. Add an occlusion reveal shader/dither when the player stands behind tall tree canopies.
4. Expand player placeholder animations (walk cycle frames per direction) and surface-aware footstep dust particles.

---

## 7. Phase 1.1 — Visual Refinement & Environment Polish

### What Was Improved
- **Non-Repetitive Grass & Dirt Surfaces**: Removed baked-in per-tile oval spots and grid border lines from `grass_0.png`–`grass_3.png` and `dirt_0.png`–`dirt_1.png`, replacing them with calm, seamless base tiles, macro meadow patch variation, and sparsely scattered irregular patch decals (`decal_patch_grass_light.png`, `decal_patch_grass_dark.png`, `decal_patch_dirt_light.png`, `decal_patch_dirt_dark.png`).
- **Organic Winding Dirt Paths (`TerrainRenderer`)**: Replaced disconnected rectangular dirt patches with continuous meandering trails (`MAIN_PATH_POINTS` and `SPUR_PATH_POINTS`) joined to an irregular central campsite clearing, plus soft border tufts along grass-to-dirt edges.
- **Deterministic Environmental Decorations**: Added 8 original ground-detail sprites (`decal_grass_tuft_0.png`, `decal_grass_tuft_1.png`, `decal_clover.png`, `decal_fern.png`, `decal_flower_cream.png`, `decal_flower_gold.png`, `decal_leaves.png`, `decal_pebbles.png`) placed deterministically at jittered sub-tile positions clear of tree trunks and boulder bases.
- **Consistent Directional Shadows & Unwashed Lighting**: Offset tree and rock ground shadows toward the bottom-right in `PrototypeObject` to match top-left sunlight, and dialed down `AtmosphereLayer` wash/lift (`sun_wash_strength = 0.04`, `shadow_lift = 0.012`) so highlights stay crisp without washing out the scene.
- **Default Grid Visibility (`PrototypeWorld`)**: Changed `DebugGrid` to start **OFF** (`visible = false`) during normal gameplay while remaining toggleable via `F2`.

### Phase 1.1 Verification Results
- **Before vs. After Visual Inspection**: Confirmed via live `640x360` OpenGL captures (`0.50x`, `1.00x`, `2.00x` zoom) that the island now features an organic carved coastline (`IslandLayout`), cohesive hand-painted beveled `64x64` cube tiles harmonized with the 15 painted trees, dirt/stone-to-grass border transitions, micro-detail decals (clovers, mushrooms, ferns, wildflowers, pebbles, fallen leaves), cool blue-teal directional ground shadows (`GroundShadows`), normal-mapped `DirectionalLight2D` + `PointLight2D` lighting on cubes, trees, rocks, landmarks, and player, and the glowing central Cyan Crystal Shrine plus warm trail Lantern Posts.
- **Performance**: Live 1.5-second OpenGL render test recorded `91` frames (`~60.6` FPS under VSync).
- **Automated Test Suite** (`godot --headless --path /home/hell/everroot --script tests/run_tests.gd`):
  - `TestIsoCoordinates`: **46 / 46 Passed**
  - `TestPhase1Systems`: **61 / 61 Passed**
  - Total: **107 / 107 Passed**, zero errors.
- **Preserved Systems**: `IsoCoordinates`, `PrototypePlayer` movement and scale, `CameraController`, `DepthSorter`, `GroundAnchor` positions, and `DebugOverlay` coordinate math remain unchanged.

---

## 8. Isonomicon Oklab Shader & Cohesive Cube Update (`v0.3.0`)

### Analysis & Selective Integration (`tommyettinger/isonomicon`)
- **Evaluated Repository Assets**: Inspected `cg_lab`, `cg_lab_large`, `cg_squashed`, `assets/palettes/b/`, `ShaderUtils.java`, `ColorGuardAssets.java`, `ColorGuardData.java`, and `.vox` models (`Tree.vox`, `Castle.vox`, `BareBear.vox`, `Box.vox`, `Floor.vox`, plus `specialized/b/vox/color_guard/`). Excluded out-of-theme modern/military entities (`Tanks`, `Airports`, `Road_Straight`, tractor `Farm`) and preserved Everroot's hand-painted trees and `64x64` beveled earth-cliff cube language.
- **Shaders (`shaders/`)**:
  - Added `shaders/terrain_cube_oklab.gdshader` to give every `64x64` cube block perceptual Oklab tonal compression (deepening mossy greens and soil cliffs without highlight wash) alongside `Nearest` pixel snapping and normal-map lighting.
  - Added `shaders/isonomicon_oklab.gdshader` porting `ShaderUtils.stuffSelectFragment` to Godot 4 so palette-indexed LAB sheets decode live against `assets/palettes/ColorGuardMasterPalette.png`.
- **Textures & World Landmarks**:
  - Harmonized `River`, `Coast`, and `Rocky` surfaces from `cg_lab_large` into seamless beveled `64x64` cubes (`water_river`, `sand_shore`, `stone_rocky` + normal maps) for the SW cove pond and NE mineral ridge.
  - Added `scenes/objects/campfire.tscn` using animated Oklab-decoded `fire_lab_sheet.png` + `campfire_hearth.png` + warm amber `PointLight2D`.
  - Added `bare_bear.png` (from `BareBear.vox`), `ancient_ruin.png` (from `Castle.vox`), and `wooden_crate.png` as normal-mapped, shadow-casting, depth-sorted props (`Category.PROP`), with full Apache-2.0 attribution in `CREDITS.md`.

### Latest Verification Results
- **Automated Test Suite** (`godot --headless --path /home/hell/everroot --script tests/run_tests.gd`):
  - `TestIsoCoordinates`: **46 / 46 Passed**
  - `TestPhase1Systems`: **68 / 68 Passed**
  - Total: **114 / 114 Passed**, 0 failures.
- **Live OpenGL Benchmark & Visual Inspection**: Verified zero shader errors, `90` rendered frames in `1.505s` (`59.8` FPS under VSync), crisp `Nearest` cube edges, accurate pond/path/entity sorting, and clean shadows across `0.50x`, `1.00x`, and `2.00x` captures.

---

## 9. Smooth HD Rendering, Interactive Water Physics & Solid Object Collision (`v0.4.0`)

### Changes Implemented
- **Smooth HD Non-Pixelated Rendering**: Switched `project.godot` to `window/stretch/mode="canvas_items"`, `default_texture_filter=1` (`Linear`), disabled 2D pixel snapping, re-extracted all 15 painted trees/foliage at `3x` smooth Lanczos resolution (`120px`–`366px`) with matching `*_n.png` normal maps, upgraded terrain cubes to smooth-edged `192x192` tiles drawn into exact `64x64` world rectangles, upgraded props/landmarks/player to `3x` smooth art, and updated all shaders (`terrain_cube_oklab`, `entity_lit`, `foliage_sway`, `isonomicon_oklab` 4-tap bilinear decode, `warm_atmosphere`) for smooth HD sampling.
- **Animated Water & Hydrodynamic Physics**: Added `shaders/water_animated.gdshader` and `scripts/world/water_surface.gd` (`WaterSurface`) for continuous world-space caustic ripples, sunlight normal reflections, shoreline foam, and live player foot wake rings; added water depth detection, viscosity drag (`0.48x` at pond core), wet inertia damping, and buoyant submerge bobbing in `PrototypePlayer`.
- **Physical Solid Collisions**: Added `StaticBody2D` / `CollisionShape2D` ground footprint colliders (`world_colliders`) and calibrated trunk/base radii across all `PrototypeObject` (trees, bushes, stumps, logs, rocks, props) and `LandmarkLight` entities, enforced via multi-pass circle-slide collision in `PrototypePlayer.apply_movement()`.

### Latest Verification Results (`v0.4.0`)
- **Automated Test Suite** (`godot --headless --path /home/hell/everroot --script tests/run_tests.gd`):
  - `TestIsoCoordinates`: **46 / 46 Passed**
  - `TestPhase1Systems`: **77 / 77 Passed** (including solid trunk/rock/shrine/prop collision & water wading drag tests)
  - Total: **123 / 123 Passed**, 0 failures.
- **Live OpenGL Verification (`DISPLAY=:1`, NVIDIA RTX 3050)**:
  - Zero shader compilation or runtime errors, `74` rendered frames in `1.21s` (`61.1` FPS under VSync). Verified 4-bit dirt path & seamless water autotiling, solid non-dock water blocking with unobstructed plank-floor walkability on `BridgeDeck`, grass-only tree/stump spawning, warm Stone & Amber Lantern Shrine (`stone_shrine.png`), `WorldLighting` + `DayNightController` (`F4` sun preset/orbit cycling), and sprite-copy `ShadowCaster` silhouettes across all entities (**142 / 142** tests passing).

---

## 10. Dock Reposition, Base-Locked Shadows, Player Sync & Tree Wind Sway (`v0.7.1`)

### Changes Implemented
- **Shoreline-to-Water Dock Placement**: Moved `BridgeDeck` / `IslandLayout.BRIDGE_CENTER` to `(-2.5, 4.0)` (`y in [2.85, 5.15]`), connecting dirt bank `(-3, 2)` flush across pond water tiles `(-3, 3)` and `(-3, 4)` with clear small pine entrance spacing (`scripts/world/island_layout.gd`, `scripts/world/bridge_deck.gd`, `scripts/world/prototype_world.gd`).
- **Base-Locked Shadow Anchors & Player Sync (`scripts/environment/shadow_caster.gd`)**: Guarded `_initialize_shadow()` against duplicate sprite spawning when `sync_now()` runs prior to deferred init, added `process_priority = 10`, synced `global_position`, `texture`, `frame`, `flip_h`, `hframes`, and `vframes` unconditionally every frame, and calibrated base contact pixel offsets on player boots, pine trunks, stumps, shrine, lanterns, campfires, crates, and signposts.
- **Synced Foliage & Shadow Wind Sway (`shaders/tree_wind.gdshader`)**: Created `shaders/tree_wind.gdshader` with ground-locked `UV.y` root pivot (`sway_speed`, `sway_strength`, world-position-derived `phase_offset`) applied cleanly to trees/foliage and mirrored onto their matching `ShadowCaster` silhouettes (`is_shadow = true`).

### Latest Verification Results (`v0.7.1`)
- **Automated Test Suite** (`godot --headless --path /home/hell/everroot --script tests/run_tests.gd`):
  - `TestIsoCoordinates`: **46 / 46 Passed**
  - `TestPhase1Systems`: **103 / 103 Passed**
  - Total: **149 / 149 Passed**, 0 failures.
- **Live OpenGL Verification (`DISPLAY=:1`, NVIDIA RTX 3050)**:
  - `90` rendered frames in `1.497s` (**60.1 avg FPS**), zero script/shader errors, `33/33` active `ShadowCaster` sprites (zero orphaned duplicates), `0.0 px` player shadow anchor drift, dock walkability verified at `(-2.5, 5.0)` above water with dry feet, and staggered per-tree wind + shadow sway verified live.

---

## 11. Grounded AO Shadows, Footprint Colliders, Pond Swimming, Rain & Night Mode (`v0.8.0`)

### Changes Implemented
- **Grounded Base-Locked Shadows & AO Contact Ovals (`scripts/environment/shadow_caster.gd`)**: Added ground-contact AO ovals directly beneath every `ShadowCaster`, locked base offsets on `hollow_stump`, `campfire_cauldron`, `campfire_stonepit`, `wooden_crate`, `stone_shrine`, and `wooden_fence`, and added `get_shadow_ground_slope()` (`-0.5`) so diagonal fence posts align flush to their shadows.
- **Isometric Footprint Collision (`scripts/objects/prototype_object.gd`, `scripts/objects/landmark_light.gd`, `scripts/player/prototype_player.gd`)**: Upgraded `FootprintBody` (`CollisionPolygon2D`) and sliding resolution for isometric ellipses (`stump`, `campfire`, `crate`, `shrine`) and capsule segments (`wooden_fence` full span).
- **Expanded Pond, Flush Dock & Deep-Water Swimming (`scripts/world/island_layout.gd`, `scripts/world/terrain_renderer.gd`, `shaders/water_animated.gdshader`, `shaders/entity_lit.gdshader`)**: Expanded pond to 16 cohesive water tiles with deep-to-shallow depth shading, seated `BridgeDeck` flush at dirt bank `(-2.5, 1.5)` across open water, and implemented `FLOATING / SWIMMING` state with submerged leg clip, gentle vertical bobbing, ripple rings, and speed scaling.
- **Rain Mode (`F5`) & Night Mode (`F4`) (`scripts/environment/weather.gd`, `scripts/environment/lighting.gd`)**: Added toggleable `WeatherController` (`GPUParticles2D` diagonal rain streaks, pond/land splash ripples, overcast dimming/desaturation, campfire steam) and readable deep indigo `Night` mode with multi-light shadow fading + secondary light-cast shadows.

### Latest Verification Results (`v0.8.0`)
- **Automated Test Suite** (`godot --headless --path /home/hell/everroot --script tests/run_tests.gd`):
  - `TestIsoCoordinates`: **46 / 46 Passed**
  - `TestPhase1Systems`: **115 / 115 Passed**
  - Total: **161 / 161 Passed**, 0 failures.
- **Live OpenGL Verification (`DISPLAY=:1`, NVIDIA RTX 3050)**:
  - **60.0 avg FPS** clear Morning (`90` frames) and **60.0 avg FPS** Night + Rain (`60` frames), zero script/shader errors, deep-pond `Swimming` verified at `(-3.80, 4.75)` (`depth=0.73`), and multi-light campfire shadows + splash ripples confirmed visually.
