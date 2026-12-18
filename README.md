# Everroot

> **A 2.5D isometric survival sandbox RPG built in Godot 4 (`GDScript`) with smooth hand-painted HD rendering.**

Everroot combines smooth hand-painted `3x` HD diorama artwork with `canvas_items` native-resolution rendering, mathematically reversible `64x32` isometric spatial math, animated interactive water physics, physical trunk/object ground collision, deterministic ground-anchor depth sorting, and a modular test-verified architecture.

---

## Preview

| Morning Light (`-132°/48°`) & Grounded AO | Expanded Pond, Dock & Swimming | Night Mode (`Night`) & Rain Mode (`F5`) |
| :---: | :---: | :---: |
| ![Gameplay Preview](documentation/screenshots/preview_1x.png) | ![Expanded Pond & Swimming](documentation/screenshots/preview_bridge.png) | ![Night & Rain Multi-Light](documentation/screenshots/preview_rain_night.png) |

---

## Phase 1 Features

- **Shared Isometric Coordinate Engine (`IsoCoordinates`)**
  - Clean `64x32` 2:1 isometric projection (`grid_to_screen`, `screen_to_grid`, `grid_to_world`, `world_to_grid`, `get_tile_center`, `world_to_tile`, `get_tile_diamond`, `screen_input_to_grid_direction`).
  - Full support for positive, negative, zero, and fractional coordinates with floating-point round-trip accuracy.
- **Cohesive Hand-Painted 2.5D Terrain & Organic Island (`IslandLayout`, `TerrainRenderer`)**
  - Organic carved floating island silhouette with stepped coves, a serene SW spring cove pond (`water_river`, `sand_shore`), eastern mineral rocky crags (`stone_rocky`), headlands, winding trails, and central stone shrine plaza.
  - Neighbor-aware 4-bit auto-tiled `dirt_mask_00..15` continuous wide dirt paths (flush transitions at cobblestone plazas, grass-border rim only against grass), seamless `water_mask_00..15` pond surface & land shorelines, cobblestone plazas, and grass variations (`grass_medium`, `tufts`, `flowers`, `mushrooms`).
- **Illustrated Trees, Wildlife & Interactive Outpost Props**
  - Grass-only `pine_autumn`, `pine_olive`, `pine_sapling`, `hollow_stump`, `rock_small` / `rock_large`, `wooden_sign`, `wooden_fence`, tripod `campfire_cauldron`, `campfire_stonepit`, `lantern_stone`, `lantern_branch`, `lantern_post`, matching warm **Stone & Amber Lantern Shrine** (`stone_shrine.png`), woodland bear, mossy ruin, and walkable bank-to-bank `BridgeDeck` (`wooden_bridge.png`) overriding pond collision with corner-post collision only.
- **2.5D Lambertian Normal Lighting, Night Mode & Multi-Light `ShadowCaster`**
  - `WorldLighting` (`scripts/environment/lighting.gd`) + `DayNightController` (`scripts/environment/day_night.gd`) + `WeatherController` (`scripts/environment/weather.gd`) supporting **`F4`** `Morning -> Noon -> Evening -> Night -> Orbiting` and **`F5`** `Rain Mode` (diagonal rain streaks, pond/ground splash ripples, overcast shadow softening, campfire rain steam).
  - Reusable `ShadowCaster` (`scripts/environment/shadow_caster.gd`) rendering base-locked directional shadows, soft ground-contact AO ovals, diagonal post-slope shear on fences, proximity directional fade near `PointLight2D`s, and secondary local light-cast shadows at Night/Evening.
- **Expanded Pond, Flush Dock & Deep-Water Swimming Physics (`WaterSurface`, `water_animated.gdshader`, `PrototypePlayer`)**
  - Seamless 16-tile pond with deep ocean-teal core to shallow cyan bank gradient, flush shoreline `BridgeDeck` dock planks overriding water depth, shallow shoreline wading, and automatic deep-water `Swimming` state (submerged leg clip behind concentric ripple collars, gentle vertical bobbing, and swim speed scaling).
- **Isonomicon Oklab Shader Pipeline & Curated Assets ([tommyettinger/isonomicon](https://github.com/tommyettinger/isonomicon), Apache-2.0)**
  - `shaders/terrain_cube_oklab.gdshader`: Perceptual Oklab cube-face tonal shaping + cool crevice shading and crisp `Nearest` snapping for all `64x64` isometric blocks.
  - `shaders/isonomicon_oklab.gdshader`: Godot 4 port of `ShaderUtils.stuffSelectFragment` decoding palette-indexed LAB animation sheets (`fire_lab_sheet.png`) live against `ColorGuardMasterPalette.png` on the animated **Campfire** hearth (`scenes/objects/campfire.tscn`).
  - Survival-appropriate props adapted from `.vox` & `cg_lab_large` assets: **Woodland Bear** (`bare_bear.png`), **Ancient Mossy Bastion Ruin** (`ancient_ruin.png`), and **Wooden Crate** (`wooden_crate.png`) alongside the **Cyan Crystal Shrine** and **Amber Lantern Posts**.
- **Normal-Mapped 3D Lighting & Cool Ground Shadows (`GroundShadows`, `LandmarkLight`)**
  - `CanvasTexture` diffuse + `*_n.png` normal maps across terrain cubes, all 15 trees/bushes, rocks, landmarks, and the player illuminated by top-left `DirectionalLight2D`, cool `CanvasModulate` ambient, a central glowing **Cyan Crystal Shrine**, and warm **Amber Lantern Posts**.
  - Dedicated `GroundShadows` ground-plane pass casting cool blue-teal diagonal shadows down-right beneath every prop and character cleanly onto neighboring ground tiles.
- **Ground-Anchor Depth Sorting (`DepthSorter`)**
  - Deterministic child-order sorting (`move_child()`) based on each entity's ground-contact `GroundAnchor` (`global_position.y` with `x` and instance ID tie-breakers)—no arbitrary `z_index` hacks.
  - Separated rendering layers: `BackgroundLayer`, `GroundLayer`, `SortableEntities`, `ForegroundLayer`, `AtmosphereLayer`, and `DebugOverlay`.
- **8-Direction Player & Independent Camera**
  - Screen-space 8-directional traversal (`WASD` / Arrow keys + `Shift` run) mapped cleanly into uniform isometric grid velocity with an 8-direction pixel-art explorer spritesheet.
  - Independent `Camera2D` (`CameraController`) with frame-rate-independent exponential smoothing and clamped wheel zoom (`0.50x`–`3.00x`).
- **Animated Water Surface & Hydrodynamic Wading Physics (`WaterSurface`, `water_animated.gdshader`)**
  - Seamless world-space flowing caustic waves, sunlit normal reflections, shoreline foam, hydrodynamic speed drag, buoyant vertical bobbing, and expanding concentric player splash wakes.
- **Physical Solid World Collision (`PrototypeObject`, `LandmarkLight`, `PrototypePlayer`)**
  - Every tree trunk, bush, stump, log, rock, landmark, crate, wildlife bear, and ruin carries a physical `StaticBody2D` / `CollisionShape2D` ground collider (`world_colliders`) with multi-pass sliding collision at ground level while allowing natural behind-canopy sorting.
- **Smooth HD Non-Pixelated Rendering & Wind Sway Pipeline**
  - `canvas_items` native display rasterization with `Linear` texture filtering, `3x` smooth-edge painted vegetation, terrain cubes (`192x192`), props, and smooth bilinear shaders (`tree_wind.gdshader` synced across foliage & ground shadows, `entity_lit.gdshader`, `terrain_cube_oklab.gdshader`, `isonomicon_oklab.gdshader`, `warm_atmosphere.gdshader`).
- **Live Debug HUD & Visual Diagnostics**
  - Fixed-screen `CanvasLayer` telemetry panel (`FPS`, facing, world coordinates, grid coordinates, tile index, camera zoom, sort rank/Y, grid & sort diagnostic states).

---

## Controls

| Input | Action |
| :--- | :--- |
| `W A S D` / `Arrow Keys` | 8-direction movement |
| `Shift` | Hold to run |
| `Mouse Wheel` | Smooth zoom in / out (`0.50x` – `3.00x`) |
| `F1` | Toggle Debug Overlay |
| `F2` | Toggle Isometric Diamond Grid |
| `F3` | Toggle Ground-Anchor Sorting Diagnostics |
| `F4` | Cycle Sun Angle / Orbit (`Morning` / `Noon` / `Sunset` / `Auto-Orbit`) |

---

## Technical Specs

- **Engine**: Godot 4 (`4.7.x` / verified on `4.8.stable`, `GL Compatibility`)
- **Language**: Typed GDScript
- **Base Viewport**: `640 x 360` (`viewport` stretch mode, `1280 x 720` default window override)
- **Tile Dimensions**: `64 x 32` pixels
- **Texture Filtering**: `Linear` (`canvas_items` native-resolution HD stretch with `3x` anti-aliased painted sprites & cubes)

---

## Project Structure

```text
everroot/
├── assets/
│   ├── characters/        # 8-direction player spritesheet
│   ├── environment/       # Rocks, shrine, lanterns, campfire hearth, bear, ruin, crate, shadow
│   ├── isonomicon/        # Raw palette-indexed Oklab animation sprites (`fire_lab_sheet.png`)
│   ├── palettes/          # Apache-2.0 `isonomicon` Oklab master & terrain palettes
│   ├── terrain/           # 64x64 beveled isometric cube tiles, pond/sand/stone variants & decals
│   └── vegetation/        # 15 painted tree, stump, fern, log, and bush sprites + normal maps
├── documentation/
│   ├── ARCHITECTURE.md
│   ├── DEVELOPMENT_ROADMAP.md
│   ├── PHASE_1_REPORT.md
│   └── screenshots/
├── resources/             # WorldConfig tuning resource
├── scenes/
│   ├── main/              # main.tscn (GameManager + AtmosphereLayer)
│   ├── objects/           # tree.tscn, rock.tscn
│   ├── player/            # prototype_player.tscn
│   ├── ui/                # debug_overlay.tscn
│   └── world/             # prototype_world.tscn
├── scripts/
│   ├── camera/            # camera_controller.gd
│   ├── core/              # game_manager.gd, world_config.gd
│   ├── objects/           # prototype_object.gd
│   ├── player/            # prototype_player.gd
│   ├── ui/                # debug_overlay.gd
│   └── world/             # iso_coordinates.gd, terrain_renderer.gd, debug_grid.gd,
│                          # depth_sorter.gd, sort_diagnostics.gd, prototype_world.gd
├── shaders/               # warm_atmosphere.gdshader, entity_lit.gdshader, foliage_sway.gdshader
├── tests/                 # Automated headless coordinate & system tests
├── CHANGELOG.md
└── project.godot
```

---

## Running & Testing

### Launch the Prototype
```bash
godot --path /path/to/everroot
```

### Run Automated Tests (Headless)
```bash
godot --headless --path /path/to/everroot --import
godot --headless --path /path/to/everroot --script tests/run_tests.gd
```

Current suite coverage (**107 / 107 passing**):
- `TestIsoCoordinates` (**46 assertions**): origin, positive, negative, diagonal, round-trip, tile center, and 8-way screen-input projection tests.
- `TestPhase1Systems` (**61 assertions**): 8-direction movement, running speed, behind/in-front tree depth sorting, object height & ground-anchor validation, camera follow/zoom clamping, default grid `OFF` + `F2` toggle, organic island coastline, shrine/lantern `PointLight2D` landmarks, `GroundShadows`, and normal-mapped `CanvasTexture` wiring.

---

## Documentation

- [Architecture Guide](documentation/ARCHITECTURE.md)
- [Development Roadmap](documentation/DEVELOPMENT_ROADMAP.md)
- [Phase 1 Completion Report](documentation/PHASE_1_REPORT.md)
- [Changelog](CHANGELOG.md)
