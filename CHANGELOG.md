# Changelog

All notable changes to **Everroot** are documented in this file.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), updated after each development prompt and milestone.

---

## [0.8.0] - 2026-12-18

### Added
- **Rain Mode (`scripts/environment/weather.gd`, Hotkey `F5`)**:
  - Added `WeatherController` managing viewport-tracking diagonal `GPUParticles2D` rain streaks, pooled isometric splash ripple rings across pond water and dirt/stone tiles (`WaterSurface.set_rain_intensity()`), cool overcast ambient & atmospheric grading (`WorldLighting.set_weather_overcast()`, `shaders/warm_atmosphere.gdshader`), softened sun shadows, and rain-dimmed flickering campfires with subtle steam particles.
- **Night Mode & Multi-Light Shadow Blending (`scripts/environment/lighting.gd`, `scripts/environment/shadow_caster.gd`)**:
  - Extended `F4` sun cycle to `Morning -> Noon -> Evening -> Night -> Orbiting`, introducing a readable deep indigo/midnight blue ambient & silver moonlight pass with boosted warm `PointLight2D` beacon/campfire halos.
  - Added proximity attenuation of directional sun shadows inside local `PointLight2D` radii plus a faint secondary shadow cast away from the nearest bright campfire/lantern/shrine at Night and Evening.
- **Deep Pond Swimming & Floating Mechanics (`scripts/player/prototype_player.gd`, `shaders/entity_lit.gdshader`)**:
  - Expanded SW pond basin (`>= 16` seamless water tiles with deep ocean-teal core to shallow cyan bank gradient) and removed hard shoreline walls so players wade off shore or off the end of the dock into deep water, transitioning smoothly into **`Swimming`** (lower legs submerged/clipped cleanly beneath animated concentric ripple collars, buoyant vertical sine bobbing, reduced swim speed, and smooth dry recovery onto shore or `BridgeDeck`).

### Fixed
- **Grounded Base-Locked Shadows & Ambient Occlusion Contact Ovals**: Added ground-hugging soft cool AO ovals beneath every `ShadowCaster`, calibrated exact ground-contact offsets across `hollow_stump`, `campfire_cauldron`, `campfire_stonepit`, `wooden_crate`, `stone_shrine`, and `wooden_fence`, and added diagonal ground-slope shear (`get_shadow_ground_slope() = -0.5`) so all 4 fence posts lock cleanly onto their shadow bases.
- **Base-Accurate Collision Footprints**: Upgraded `FootprintBody` colliders (`CollisionPolygon2D`) and `PrototypePlayer._resolve_object_collisions()` to resolve isometric ellipse/diamond footprints (`hollow_stump` roots, campfire rings, crate, shrine pedestal) and diagonal capsule segments (`wooden_fence` full 2-tile span) cleanly against the player's foot collider (**161 / 161** tests passing, `60.0` avg FPS).

## [0.7.1] - 2026-12-18

### Added
- **Ground-Locked Tree Wind Sway Shader (`shaders/tree_wind.gdshader`)**:
  - Replaced legacy UV-clipped foliage shader with `shaders/tree_wind.gdshader` featuring `@export` & uniform `sway_speed`, `sway_strength`, and per-tree world-position-derived `phase_offset` (`scripts/objects/prototype_object.gd`, `scenes/objects/tree.tscn`).
  - Anchors `UV.y` near `1.0` strictly at the ground (`0.0` movement at trunk bases) while bending upper canopies smoothly in natural staggered timings, and automatically drives matching `is_shadow = true` wind sway on each tree's `ShadowCaster` silhouette (`scripts/environment/shadow_caster.gd`).

### Fixed
- **Wooden Dock Shoreline Placement & Walkability**: Repositioned `BridgeDeck` & `IslandLayout.BRIDGE_CENTER` to `(-2.5, 4.0)` (spanning `y in [2.85, 5.15]` across pond water tiles `(-3, 3)` and `(-3, 4)` directly from the `(-2.5, 2.5)` dirt shoreline bank), disabled water collision across plank deck coverage while keeping rail containment & corner-post colliders outside the walkway, and shifted nearby small pine entrance trees (`(-1.5, 6.5)`) clear of the dock planks (`scripts/world/island_layout.gd`, `scripts/world/bridge_deck.gd`, `scripts/world/prototype_world.gd`).
- **Base-Locked Shadow Anchors & Eliminated Orphaned/Desynced Player Shadow**:
  - Prevented duplicate `_shadow_sprite` creation when `sync_now()` ran ahead of deferred `_initialize_shadow()` in `ShadowCaster`, eliminated stale spawn shadow clones, set `process_priority = 10` on `ShadowCaster`, and updated `_shadow_sprite.global_position` + `texture`, `frame`, `flip_h`, `hframes`, `vframes` every frame in `_process()`.
  - Calibrated base-center contact offsets (`player_sheet`, `stone_shrine`, `lantern_post`, `lantern_branch`, `campfire_cauldron`, `wooden_sign`, `wooden_crate`, `bare_bear`, `pine_*`, `hollow_stump`) flush against `GroundAnchor` (**149 / 149** tests passing, `60.1` avg FPS).

## [0.7.0] - 2026-12-18

### Added
- **2.5D Directional Sun & Dynamic Sprite-Copy Shadows**:
  - Added `scripts/environment/lighting.gd` (`WorldLighting`) and `scripts/environment/day_night.gd` (`DayNightController`) with `@export` sun azimuth & elevation angles, preset modes (`Morning`, `Noon`, `Sunset`, `Auto-Orbit`), light-culling masks (`Layer 1` world lit, `Layer 2` ground shadows, `Layer 4` unshaded emissives), cool blue-teal `WorldAmbientModulate`, and **`F4`** debug hotkey + readout in `DebugOverlay`.
  - Added reusable `ShadowCaster` component (`scripts/environment/shadow_caster.gd`, `scenes/environment/shadow_caster.tscn`, `shaders/shadow_silhouette.gdshader`) attached to the explorer, every pine/stump, rock, signpost, fence, crate, bear, ruin, campfire, lantern, and central shrine—cloning active `Sprite2D` frames into cool silhouette shadows pivoted at `GroundAnchor`, skewed/flattened dynamically by global sun direction $\vec{L}$ onto `GroundLayer/DynamicShadows` (below `SortableEntities`), and attenuated near local `PointLight2D` sources.
  - Replaced the neon blue crystal shrine with the warm-outlined illustrated **Stone & Amber Lantern Shrine** (`assets/environment/stone_shrine.png` + `*_n.png`, `scenes/objects/shrine.tscn`).
  - Added full 4-bit auto-tiled `dirt_mask_00..15` and seamless `water_mask_00..15` tile sets with `*_n.png` normal maps (`scripts/world/terrain_renderer.gd`).

### Fixed
- **Dirt Path Auto-Tiling**: Replaced scattered single-tile dirt transitions with neighbor-aware 4-bit bitmasking over one continuous connected path—pure flat orange-tan `dirt_mask_00` inside, exact grass borders ONLY where touching grass, and flush dirt-to-cobblestone plaza joints.
- **Seamless Water & Dock Walkability**: Removed interior pond shoreline/seam borders (`water_mask_00` pure seamless teal interior, foam strictly on dry-land edges), enforced water collision outside the wooden dock while overriding water blocking across `BridgeDeck` floor planks, added tiny 4 corner-post colliders on the bridge, and audited physics layers so zero stray invisible barriers exist on grass/dirt/paths.
- **Grass-Only Vegetation Rule**: Enforced `TerrainRenderer.is_grass_tile_at()` on all tree and stump placements in `PrototypeWorld` (**142 / 142** tests passing, `61.1` avg FPS).

---

## [0.6.0] - 2026-12-18

### Added
- **Illustrated Campfires, Lanterns & Walkable Plank Bridge Deck**:
  - Extracted 6 new warm illustrated lights from the user's campfire/lantern sheet (`campfire_classic.png`, `campfire_cauldron.png` tripod pot, `campfire_stonepit.png` masonry pit, `lantern_post.png`, `lantern_stone.png`, `lantern_branch.png`) with `*_n.png` normal maps and `shaders/fire_flicker.gdshader` warm animated flame shimmer.
  - Added `scripts/world/bridge_deck.gd` (`BridgeDeck`) layered cleanly in `GroundLayer` above `WaterSurface` and below `GroundShadows` / `SortableEntities` spanning bank-to-bank (`IslandLayout.BRIDGE_CENTER = (-1.5, 5.0)`) so the player walks physically ON TOP of the wooden planks with dry feet and solid side-rail containment (`resolve_bridge_rails()`), rather than passing underneath or through the bridge.
  - Added matching `pine_sapling.png` so all three pine scale tiers (`pine_autumn`, `pine_olive`, `pine_sapling`) share one cohesive art style.

### Changed
- **Removed Old Mismatched Trees & Re-Aligned Placements**: Replaced all legacy painterly oak/birch/blossom/bush placements in `scripts/world/prototype_world.gd` and `scripts/objects/prototype_object.gd` with tile-centered (`x.5, y.5`) `pine_autumn`, `pine_olive`, `pine_sapling`, and `hollow_stump` placements verified inside `IslandLayout.is_island_tile()`.
- Updated `tests/test_phase1_systems.gd` (**123 / 123** passing assertions including `BridgeDeck` walkability and rail physics, `60.6` avg FPS), `README.md`, `documentation/ARCHITECTURE.md`, and `documentation/PHASE_1_REPORT.md`.

---

## [0.5.0] - 2026-12-18

### Added
- **Curated Tile & Prop Sprite-Sheet Integration**:
  - Extracted all 21 components cleanly by pixel-exact connected components from the user-supplied high-res isometric sprite sheet (`1344x756` RGBA).
  - Perspective-warped all isometric terrain blocks cleanly onto Everroot's canonical `192x136` (`64x32` diamond top ratio + slab cliff) geometry with `*_n.png` normal maps so grass (plain, tufts, flowers, mushrooms), dirt/trail edge corners, warm cobblestones, and seafoam water/shore (`water_shore.png`) tile seamlessly edge-to-edge in `scripts/world/terrain_renderer.gd`.
  - Integrated matching illustrated props (`pine_autumn`, `pine_olive`, updated `hollow_stump`, `rock_small`, `rock_large`, `wooden_sign`, `wooden_fence`, and walkable `wooden_bridge`) with physical `StaticBody2D` colliders (except the walkable footbridge).

### Changed
- Retuned `shaders/water_animated.gdshader` to translucent seafoam-jade wave swells and splash wake rings over the illustrated pond and shoreline rim, and warmed `SunLight` / `WorldAmbientModulate` + `shaders/terrain_cube_oklab.gdshader` so illustrated ink lines and warm tones remain faithful (**126 / 126** tests passing, `60.7` avg FPS).

---

## [0.4.1] - 2026-12-18

### Changed
- **Native Supersampled HD Textures Across All Blocks, Decals, Props & Player**:
  - Repainted all 20 isometric terrain cube tiles (`grass_*`, `dirt_*`, `stone_*`, `sand_shore`, `water_river` + `*_n.png`) at `384x384` supersampled (`2x` SSAA -> `192x192`) resolution featuring smooth scalloped grass overhang lips, layered painterly clay-loam cliffs, rounded flagstones/cobblestones, and smooth dirt-to-grass curves with zero pixel-block stair-steps.
  - Repainted all 10 ground micro-detail decals (`decal_*`), rocks (`rock_small`, `rock_large`), landmarks (`crystal_shrine`, `lantern_post`, `campfire_hearth`), `wooden_crate`, smooth-contoured `bare_bear` / `ancient_ruin`, and all 8 frames of `player_sheet.png` natively in smooth HD (`768x132` spritesheet) with matching `*_n.png` normal maps.

---

## [0.4.0] - 2026-12-18

### Added
- **Animated Water Surface, Shimmer & Wading Physics (`shaders/water_animated.gdshader`, `scripts/world/water_surface.gd`)**:
  - Dedicated `WaterSurface` layer over SW cove `WATER_RIVER` tiles rendering continuous world-space caustic ripples, sine swells, dynamic normal waves lit by `DirectionalLight2D`, and animated shoreline lapping foam.
  - Hydrodynamic water physics in `scripts/player/prototype_player.gd` + `scripts/world/terrain_renderer.gd`: depth query (`get_water_depth_at_grid()`), speed viscosity drag (`0.48x` at full depth), buoyant momentum damping, submerged boot bobbing/offset, and live concentric elliptical splash ripple wakes around the player's feet.
- **Solid Ground-Footprint Collision for Trees & All World Objects**:
  - Added physical `StaticBody2D` + `CollisionShape2D` ground colliders (`world_colliders` group) and tight isometric trunk/base collision radii across every `PrototypeObject` (all trees, saplings, bushes, stumps, logs, rocks, bear, ruin, crate) and every `LandmarkLight` (Crystal Shrine, Campfire, Lantern Posts).
  - Multi-iteration circle-slide collision solver in `PrototypePlayer` preventing pass-through on trunks and bases while keeping behind-canopy depth sorting smooth and natural.
- **Automated Collision & Water Physics Tests (`tests/test_phase1_systems.gd`)**:
  - Added verification for trunk/rock/shrine/prop obstacle blocking and pond wading drag + active `WaterSurface` shader (**123 / 123** passing assertions).

### Changed
- **Smooth HD Non-Pixelated Rendering Pipeline**:
  - Switched `project.godot` display stretch mode to `canvas_items`, set `default_texture_filter=1` (`Linear`), and disabled `snap_2d_transforms_to_pixel` / `snap_2d_vertices_to_pixel` so the game renders natively at crisp HD window resolution (`1280x720`+).
  - Re-extracted all 15 hand-painted vegetation sprites from high-res source art at `3x` resolution with smooth anti-aliased Lanczos edges and regenerated `*_n.png` normal maps, alongside `3x` (`192x192`) smooth-edged terrain cubes, props, and player sprites scaled cleanly back into exact `64x32` world geometry.
  - Updated `terrain_cube_oklab.gdshader`, `entity_lit.gdshader`, `foliage_sway.gdshader`, `isonomicon_oklab.gdshader` (4-tap bilinear Oklab blend), and `warm_atmosphere.gdshader` to remove quantized pixel snapping.

---

## [0.3.0] - 2026-12-18

### Added
- **Isonomicon Asset, Palette & Oklab Shader Integration (`CREDITS.md`, Apache-2.0 attribution)**:
  - Imported official Oklab lookup palettes (`ColorGuardMasterPalette.png`, `ColorGuardTerrainRiver.png`, `ColorGuardTerrainCoast.png`, `ColorGuardTerrainRocky.png`, `ColorGuardTerrainForest.png`) into `assets/palettes/`.
  - Implemented `shaders/isonomicon_oklab.gdshader`, a Godot 4 port of `tommyettinger/isonomicon`'s `ShaderUtils.stuffSelectFragment` Oklab perceptual palette-index + lightness/chroma decoder with `NORMAL_MAP` pass-through.
  - Implemented `shaders/terrain_cube_oklab.gdshader` on `TerrainRenderer`, applying perceptual Oklab tonal richness, warm sunlit bevel highlights, cool crevice shadows, and crisp `Nearest` texel snapping while preserving normal-mapped `DirectionalLight2D` lighting.
  - Added survival-appropriate terrain cubes (`water_river.png`, `sand_shore.png`, `stone_rocky.png` + `*_n.png`) adapted from `cg_lab_large` (`River`, `Coast`, `Rocky`) onto Everroot's `64x64` (`64x32` diamond + layered earth/stone cliff) cube format, forming a serene SW spring cove pond and eastern mineral outcrop.
  - Added `scenes/objects/campfire.tscn` featuring `campfire_hearth.png` and `assets/isonomicon/fire_lab_sheet.png` (4 raw palette-indexed `Fire_angle0` frames decoded live via `isonomicon_oklab.gdshader`) plus a flickering warm amber `PointLight2D`.
  - Added `Category.PROP` support in `scripts/objects/prototype_object.gd` with normal-mapped environment props adapted from `isonomicon` `.vox` models: woodland bear (`bare_bear.png` from `BareBear.vox`), weathered mossy stone bastion ruin (`ancient_ruin.png` from `Castle.vox`), and timber camp crate (`wooden_crate.png`).

### Changed
- Calibrated `WorldAmbientModulate` and `SunLight` in `scenes/world/prototype_world.tscn` for rich olive-moss greens and high-contrast layered clay-loam cliffs without highlight wash.
- Updated `tests/test_phase1_systems.gd` (**114 / 114** total passing assertions), `CREDITS.md`, `README.md`, `documentation/ARCHITECTURE.md`, `documentation/PHASE_1_REPORT.md`, and preview screenshots.

---

## [0.2.0] - 2026-12-18

### Added
- **Cohesive Hand-Painted Tile & Normal-Map Set (`assets/terrain/`, `assets/environment/`, `assets/vegetation/`, `assets/characters/`)**:
  - Generated 17 beveled `64x64` isometric cube tiles + `*_n.png` normal maps harmonized with the painted tree palette: 7 grass variants (`grass_light`, `grass_medium`, `grass_dark`, `grass_wildflower_white`, `grass_dandelion`, `grass_clover`, `grass_mossy`), 6 dirt variants (`dirt_packed`, `dirt_light`, `dirt_dark`, `dirt_pebbles`, `dirt_edge_grass_a`, `dirt_edge_grass_b`), and 4 stone variants (`stone_cobble`, `stone_mossy`, `stone_flagstone`, `stone_edge_grass`).
  - Generated micro-detail decals including `decal_mushrooms.png`, `decal_pebbles_0/1.png`, `decal_clover.png`, `decal_fern.png`, `decal_leaves.png`, and flower/tuft overlays.
  - Generated `*_n.png` 2D normal maps for all 15 painted trees/bushes, rocks, and `player_sheet.png`.
- **Organic Floating Island & Central Focal Point**:
  - `scripts/world/island_layout.gd` (`IslandLayout`) carving an irregular stepped island with coves, headlands, winding trails, and coastline collision sliding.
  - Central glowing **Cyan Crystal Shrine** (`scenes/objects/shrine.tscn`, `crystal_shrine.png`) and two warm **Amber Lantern Posts** (`scenes/objects/lantern.tscn`, `lantern_post.png`) driven by `scripts/objects/landmark_light.gd` (`LandmarkLight`) with pulsing `PointLight2D` falloff and `GroundAnchor` sorting.
- **Ground-Plane Directional Shadows (`scripts/world/ground_shadows.gd`)**:
  - Dedicated `GroundShadows` pass rendering cool blue-teal diagonal shadows down-right beneath every tree, boulder, landmark, and player cleanly onto terrain tiles and below all sorted objects.
- **Normal-Mapped 3D Lighting**:
  - Wired `CanvasModulate` (`WorldAmbientModulate`) and `DirectionalLight2D` (`SunLight`) in `scenes/world/prototype_world.tscn`, `CanvasTexture` normal maps across `TerrainRenderer`, `PrototypeObject`, `PrototypePlayer`, and `LandmarkLight`, and `NORMAL_MAP` sampling in `shaders/entity_lit.gdshader` and `shaders/foliage_sway.gdshader`.

### Changed
- Updated `tests/test_phase1_systems.gd` (**107 / 107** total passing assertions), `documentation/ARCHITECTURE.md`, `documentation/PHASE_1_REPORT.md`, `README.md`, and preview screenshots.

---

## [0.1.5] - 2026-12-18

### Added
- **15 Extracted Vegetation Assets** in `assets/vegetation/` (`pine_tall`, `oak_medium`, `sapling`, `oak_wide`, `ancient_moss_tree`, `birch_tree`, `spruce_dark`, `autumn_oak`, `gnarled_mushroom_tree`, `hollow_stump`, `blossom_tree`, `berry_bush`, `fern_clump`, `mossy_log`, `leaf_bush`), cleanly extracted, premultiplied-alpha downscaled, and anchored to exact trunk/base contact points in `scripts/objects/prototype_object.gd` (`VEGETATION_SPECS`).
- Curated placement of all 15 vegetation varieties across `scripts/world/prototype_world.gd` with horizontal-flip anchor compensation and per-object sway weights (`sway = 0.0` on solid wood logs/stumps).

### Changed
- **True `64x64` Isometric Cube Blocks**: Upgraded all grass, dirt, and stone tiles (`grass_0..3.png`, `dirt_0..1.png`, `stone_0..1.png`) into full `64x64` 3D isometric cubes (`64x32` top diamond + `32px` material-matched vertical side faces) while keeping the exact seamless top-face ground textures and removing the separate `island_rim.png` overlay pass from `scripts/world/terrain_renderer.gd`.
- Updated preview screenshots (`documentation/screenshots/preview_1x.png`, `preview_overview.png`), `README.md`, and `documentation/PHASE_1_REPORT.md` (**97 / 97** tests passing).

---

## [0.1.4] - 2026-12-18

### Changed
- **Phase 1.1 — Visual Refinement & Environment Polish**:
  - Eliminated checkerboard and repeating spot artifacts on grass (`grass_0.png`–`grass_3.png`) and dirt (`dirt_0.png`, `dirt_1.png`), adding sparse irregular multi-tile patch decals (`decal_patch_*.png`) for organic tonal variation.
  - Replaced disconnected dirt patches in `scripts/world/terrain_renderer.gd` with continuous, winding footpaths (`MAIN_PATH_POINTS`, `SPUR_PATH_POINTS`) and irregular stone outcrop boundaries.
  - Offset tree and rock `GroundShadow` positions toward bottom-right in `scripts/objects/prototype_object.gd` for consistent top-left sunlight, and tightened `AtmosphereLayer` wash/shadow lift in `scenes/main/main.tscn` to preserve contrast without washing out colors.
  - Set `DebugGrid` (`F2`) to **OFF** by default on startup in `scripts/world/prototype_world.gd`.
  - Removed vertical seam ticks on `island_rim.png` and added `documentation/.gdignore` so doc screenshots are not imported as game assets.
  - Updated `documentation/PHASE_1_REPORT.md` and preview screenshots in `documentation/screenshots/`.

### Added
- 8 deterministic pixel-art environmental detail sprites in `assets/terrain/` (`decal_grass_tuft_0/1`, `decal_clover`, `decal_fern`, `decal_flower_cream/gold`, `decal_leaves`, `decal_pebbles`) plus 4 irregular patch decals (`decal_patch_*`).
- Automated test coverage in `tests/test_phase1_systems.gd` verifying default grid visibility (`OFF`) and `F2` toggling (**93 / 93** total tests passing).

---

## [0.1.3] - 2026-12-18

### Added
- Initialized Git repository (`main` branch) and Godot `.gitignore`.
- Added [README.md](README.md) with project overview, visual previews, controls, architecture summary, and local test/run instructions.
- Added [CHANGELOG.md](CHANGELOG.md) and verified gameplay preview screenshots in `documentation/screenshots/`.

---

## [0.1.2] - 2026-12-18

### Changed
- **Pastel Painted Terrain Style**: Rebuilt grass (`grass_0.png`–`grass_3.png`), dirt (`dirt_0.png`, `dirt_1.png`), and stone (`stone_0.png`, `stone_1.png`) textures with cohesive pastel colors, soft painted bevel edges, 3-leaf clovers, delicate wildflowers, and rounded river cobblestones.
- **2.5D Sculpted Diorama Rim**: Upgraded `island_rim.png` (`64x52`) with a scalloped overhanging grass lip and sculpted terracotta cliff faces, clipped cleanly to exposed southern outer edges in `scripts/world/terrain_renderer.gd`.
- **Atmosphere Tuning**: Softened `AtmosphereLayer` parameters in `scenes/main/main.tscn` (`contrast = 1.00`, `saturation = 1.06`, `shadow_lift = 0.045`) to complement the pastel palette.

---

## [0.1.1] - 2026-12-18

### Added
- **Unified Shader Pipeline**:
  - `shaders/warm_atmosphere.gdshader` on `AtmosphereLayer` (`CanvasLayer` layer `5`) providing `filter_nearest` luminance split-toning, top-left warm sunlight wash, and soft corner vignette without blurring pixels or tinting `DebugOverlay`.
  - `shaders/entity_lit.gdshader` on `PrototypePlayer` and `Rock` objects for softened warm-umber outlines and top-left directional highlight.
- **Cluster-Based Terrain & Rock Cleanup**: Replaced per-pixel random grain on terrain tiles and rocks with smooth cluster shading and layered soil strata.

### Changed
- Updated `shaders/foliage_sway.gdshader` to share softened umber outlines and directional sunlight lift alongside pixel-snapped wind sway.

---

## [0.1.0] - 2026-12-18

### Added
- **Phase 1: Foundation and Isometric Rendering**:
  - Godot project configuration (`project.godot`, `640x360` viewport, `1280x720` window override, `Nearest` filtering, 2D pixel snapping, `GL Compatibility`).
  - Reusable isometric coordinate utility (`scripts/world/iso_coordinates.gd`) supporting `64x32` tiles, negative coordinates, elevation, tile centers, and screen-space 8-way input mapping.
  - Static diamond terrain prototype (`scripts/world/terrain_renderer.gd`) and toggleable isometric grid (`scripts/world/debug_grid.gd`).
  - Ground-contact `DepthSorter` (`scripts/world/depth_sorter.gd`) and sorting diagnostics (`scripts/world/sort_diagnostics.gd`).
  - 8-direction `PrototypePlayer` (`scripts/player/prototype_player.gd`) with original `player_sheet.png` spritesheet.
  - Independent smooth-follow & wheel-zoom `CameraController` (`scripts/camera/camera_controller.gd`).
  - Small/Medium/Large trees and Small/Large rocks (`scripts/objects/prototype_object.gd`).
  - Fixed screen-space `DebugOverlay` (`scripts/ui/debug_overlay.gd`).
  - Automated headless test suite (`tests/run_tests.gd`, `tests/test_iso_coordinates.gd`, `tests/test_phase1_systems.gd`) with 90/90 passing assertions.
  - Architecture, roadmap, and Phase 1 completion documentation in `documentation/`.
