# Everroot — Phase 1 Architecture

## 1. Overview

Everroot is a 2.5D isometric pixel-art survival RPG prototype built on Godot 4 (`GL Compatibility`, `640x360` base viewport scaled via `viewport` stretch mode with `Nearest` texture filtering and 2D pixel snapping).

Phase 1 establishes the core spatial math, rendering layer separation, ground-anchor depth sorting, player traversal, independent camera control, and diagnostic tooling without prematurely coupling gameplay systems.

## 2. Scene Hierarchy

```text
Main (Node, GameManager)                       [scenes/main/main.tscn]
├── PrototypeWorld (Node2D, PrototypeWorld)    [scenes/world/prototype_world.tscn]
│   ├── WorldAmbientModulate (CanvasModulate)
│   ├── SunLight (DirectionalLight2D)
│   ├── WorldLighting (Node2D, WorldLighting)
│   ├── DayNightController (Node, DayNightController)
│   ├── BackgroundLayer (Node2D)
│   ├── GroundLayer (Node2D)
│   │   ├── TerrainRenderer (Node2D, TerrainRenderer)
│   │   ├── WaterSurface (Node2D, WaterSurface)
│   │   ├── BridgeDeck (Node2D, BridgeDeck)
│   │   ├── DynamicShadows (Node2D, dynamic_shadow_layer)
│   │   └── DebugGrid (Node2D, DebugGrid)
│   ├── SortableEntities (Node2D, DepthSorter)
│   │   ├── PrototypePlayer (Node2D + ShadowCaster)  [scenes/player/prototype_player.tscn]
│   │   ├── StoneShrine (Node2D, LandmarkLight + ShadowCaster) [scenes/objects/shrine.tscn]
│   │   ├── Campfire instances (LandmarkLight + ShadowCaster)  [scenes/objects/campfire.tscn]
│   │   ├── LanternPost instances (LandmarkLight + ShadowCaster) [scenes/objects/lantern.tscn]
│   │   ├── Tree instances (PrototypeObject + ShadowCaster) [scenes/objects/tree.tscn]
│   │   └── Rock & Prop instances (PrototypeObject + ShadowCaster) [scenes/objects/rock.tscn]
│   └── ForegroundLayer (Node2D)
│       └── SortDiagnostics (Node2D, SortDiagnostics)
├── CameraController (Camera2D, CameraController)
├── AtmosphereLayer (CanvasLayer, layer 5)
└── DebugOverlay (CanvasLayer, DebugOverlay)   [scenes/ui/debug_overlay.tscn]
```

## 3. Layer Responsibilities

- **BackgroundLayer**: Reserved for ambient backdrop/horizon elements beneath terrain.
- **GroundLayer**: Static isometric diamond terrain (`TerrainRenderer`) and toggleable diagnostic grid (`DebugGrid`). Never participates in entity depth sorting.
- **SortableEntities (`DepthSorter`)**: Houses all ground-contacted actors and environment props (`PrototypePlayer`, `Tree`, `Rock`). All children remain at `z_index = 0` and are ordered solely by their ground-contact anchor's global Y coordinate.
- **ForegroundLayer**: Overlay elements above sorted entities—currently `SortDiagnostics` (`F3`) so anchor crosshairs and rank labels remain readable without perturbing `SortableEntities` tree order.
- **DebugOverlay (`CanvasLayer`, layer 10)**: Screen-fixed telemetry panel and control legend (`F1`).

## 4. Script Dependency Graph

- `scripts/world/iso_coordinates.gd` (`IsoCoordinates`): Leaf math utility with zero scene dependencies. Used by `TerrainRenderer`, `DebugGrid`, `PrototypePlayer`, `PrototypeObject`, and `TestIsoCoordinates`.
- `scripts/core/world_config.gd` (`WorldConfig`): `Resource` loaded by `GameManager` and `PrototypeWorld` from `resources/default_world_config.tres`.
- `scripts/world/terrain_renderer.gd` (`TerrainRenderer`): Depends only on `IsoCoordinates` and `assets/terrain/*.png`. Independent of future `TileMapLayer` production terrain.
- `scripts/world/debug_grid.gd` (`DebugGrid`): Depends only on `IsoCoordinates`.
- `scripts/world/depth_sorter.gd` (`DepthSorter`): Sorts direct `Node2D` children using `get_sort_anchor()` (falling back to `global_position`). Reuses an internal array cache to avoid per-frame allocations and only invokes `move_child()` when draw order changes.
- `scripts/world/sort_diagnostics.gd` (`SortDiagnostics`): Reads `DepthSorter.get_sorted_entries()` when `F3` is active.
- `scripts/objects/prototype_object.gd` (`PrototypeObject`): Configures variant sprites, ground shadows, controlled scale variation (`0.90..1.10`), and ground-anchor `Marker2D` placement via `IsoCoordinates`.
- `scripts/player/prototype_player.gd` (`PrototypePlayer`): Converts screen-space 8-directional input via `IsoCoordinates.screen_input_to_grid_direction()`, updates logical `grid_position`, projects world coordinates via `IsoCoordinates.grid_to_world()`, and selects the matching 8-way sprite frame.
- `scripts/camera/camera_controller.gd` (`CameraController`): Independent `Camera2D` tracking a `Node2D` target with frame-rate-independent exponential damping and clamped wheel zoom (`0.5x`–`3.0x`).
- `scripts/core/game_manager.gd` (`GameManager`): Wires `PrototypeWorld`, `CameraController`, and `DebugOverlay`; routes `F1`, `F2`, `F3` toggles.

## 5. Isometric Coordinate Convention

Logical grid coordinates `(x, y)` map to 2D isometric space with `tile_size = (64, 32)`:

- `screen_x = (x - y) * tile_width / 2`
- `screen_y = (x + y) * tile_height / 2`

Tile `(tx, ty)` spans `[tx, tx + 1) x [ty, ty + 1)` in logical grid space:
- Top diamond vertex: `(tx, ty)`
- Tile center: `(tx + 0.5, ty + 0.5)`
- Containing tile from world coordinates: `floor(world_to_grid(world_pos))`

## 6. Known Depth-Sorting Architectural Limitations

1. **Large Multi-Tile Footprints**: Single-point Y sorting assumes objects have compact ground footprints (trees, boulders, characters). Wide walls, diagonal buildings, or L-shaped structures spanning multiple tiles can exhibit sorting pops when an actor walks near their long edges; future phases should split wide structures into per-tile segments or implement topological/extent-aware isometric sorting.
2. **Multi-Level Elevation**: Currently all ground objects share elevation `0.0`. Elevated terrain cliffs, bridges, and upper floors will require elevation-aware sort keys (e.g., tile-layer/elevation band + projected base Y) and occlusion handling.
3. **Opaque Canopy Occlusion**: Walking behind a large tree correctly renders the player behind the canopy, which can partially hide the player. Future phases may add a subtle canopy fade/dither reveal shader when the player is occluded behind tall foliage.
