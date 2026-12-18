# Everroot

> **A 2.5D isometric pixel-art survival sandbox RPG built in Godot 4 (`GDScript`).**

Everroot combines a pastel hand-painted pixel-art diorama aesthetic with crisp `Nearest`-filtered 2.5D rendering, mathematically reversible isometric spatial math, deterministic ground-anchor depth sorting, and a modular, test-verified architecture.

---

## Preview

| 1.00x Gameplay View (Pastel Terrain & Shader Pass) | 0.50x Isometric Island Overview (Grid & Rim) |
| :---: | :---: |
| ![Gameplay Preview](documentation/screenshots/preview_1x.png) | ![Island Overview](documentation/screenshots/preview_overview.png) |

---

## Phase 1 Features

- **Shared Isometric Coordinate Engine (`IsoCoordinates`)**
  - Clean `64x32` 2:1 isometric projection (`grid_to_screen`, `screen_to_grid`, `grid_to_world`, `world_to_grid`, `get_tile_center`, `world_to_tile`, `get_tile_diamond`, `screen_input_to_grid_direction`).
  - Full support for positive, negative, zero, and fractional coordinates with floating-point round-trip accuracy.
- **Cohesive Hand-Painted 2.5D Terrain & Organic Island (`IslandLayout`, `TerrainRenderer`)**
  - Organic carved floating island silhouette with stepped coves and headlands (replacing a plain square grid).
  - Beveled `64x64` isometric cube/slab tiles harmonized with the painted trees: 7 grass variants (light, medium, dark, white wildflowers, dandelions, clover, mossy), 6 dirt/path variants (packed, dusty light, damp dark, pebbles, and grass transitions), 4 stone variants (worn cobble, mossy cobble, cracked flagstone, stone-to-grass edge), and rich micro-detail decals (tufts, pebbles, clovers, mushrooms, ferns, leaves).
- **Normal-Mapped 3D Lighting & Cool Ground Shadows (`GroundShadows`, `LandmarkLight`)**
  - `CanvasTexture` diffuse + `*_n.png` normal maps across terrain cubes, all 15 trees/bushes, rocks, landmarks, and the player illuminated by top-left `DirectionalLight2D`, cool `CanvasModulate` ambient, a central glowing **Cyan Crystal Shrine**, and warm **Amber Lantern Posts**.
  - Dedicated `GroundShadows` ground-plane pass casting cool blue-teal diagonal shadows down-right beneath every prop and character cleanly onto neighboring ground tiles.
- **Ground-Anchor Depth Sorting (`DepthSorter`)**
  - Deterministic child-order sorting (`move_child()`) based on each entity's ground-contact `GroundAnchor` (`global_position.y` with `x` and instance ID tie-breakers)—no arbitrary `z_index` hacks.
  - Separated rendering layers: `BackgroundLayer`, `GroundLayer`, `SortableEntities`, `ForegroundLayer`, `AtmosphereLayer`, and `DebugOverlay`.
- **8-Direction Player & Independent Camera**
  - Screen-space 8-directional traversal (`WASD` / Arrow keys + `Shift` run) mapped cleanly into uniform isometric grid velocity with an 8-direction pixel-art explorer spritesheet.
  - Independent `Camera2D` (`CameraController`) with frame-rate-independent exponential smoothing and clamped wheel zoom (`0.50x`–`3.00x`).
- **Unified Warm Sunlit Shader Pipeline**
  - `warm_atmosphere.gdshader` (`hint_screen_texture`, `filter_nearest`): luminance split-toning, soft top-left sunlight wash, and subtle vignette while keeping UI sharp.
  - `entity_lit.gdshader` & `foliage_sway.gdshader`: softened umber ink outlines, directional top-left sunlight highlights, and pixel-snapped canopy wind sway.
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

---

## Technical Specs

- **Engine**: Godot 4 (`4.7.x` / verified on `4.8.stable`, `GL Compatibility`)
- **Language**: Typed GDScript
- **Base Viewport**: `640 x 360` (`viewport` stretch mode, `1280 x 720` default window override)
- **Tile Dimensions**: `64 x 32` pixels
- **Texture Filtering**: `Nearest` + 2D pixel transform/vertex snapping

---

## Project Structure

```text
everroot/
├── assets/
│   ├── characters/        # 8-direction player spritesheet
│   ├── environment/       # Small/large rocks & ground shadow
│   ├── terrain/           # 64x32 pastel isometric tiles & 2.5D cliff rim
│   └── vegetation/        # Small/medium/large tree sprites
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
