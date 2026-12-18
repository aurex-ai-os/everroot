# Everroot — Development Roadmap

## Phase 1: Foundation & Isometric Rendering (Completed)
- Core isometric coordinate utility (`IsoCoordinates`) with full automated test coverage.
- Pixel-art visual pipeline (`640x360` viewport, Nearest filtering, pixel snapping, cohesive forest palette).
- Static diamond terrain prototype (`TerrainRenderer`) independent of future chunked `TileMapLayer` systems.
- Ground-anchor depth sorting (`DepthSorter`) and toggleable diagnostics (`F3`).
- 8-directional screen-space player prototype (`PrototypePlayer`), independent smooth/zoom `CameraController`, and fixed `CanvasLayer` debug overlay (`F1`/`F2`/`F3`).

## Phase 2: World Terrain, Chunking & Collision Foundations
- Replace debug terrain renderer with chunked `TileMapLayer` / tile-data streaming architecture (preserving `IsoCoordinates` as the single source of truth).
- Introduce deterministic procedural biome/noise generation (grasslands, forest clearings, rocky outcrops, shorelines).
- Add lightweight ground collision shapes for tree trunks, boulders, and terrain boundaries.
- Add animated walk/idle sprites and canopy occlusion reveal (pixel dither / fade when player walks behind tall trees).

## Phase 3: Interaction, Gathering & World State
- Tile/object hover & proximity targeting in isometric space (`world_to_tile` + entity picking).
- Resource nodes (chop trees, mine rocks, forage) with item drops and harvest feedback.
- Basic inventory data model and hotbar UI.
- Persistent chunk/object state serialization.

## Phase 4: Crafting, Building & Multi-Tile Depth Sorting
- Grid-aligned placement preview and snap-to-tile building prototype (campfires, workbenches, fences, shelters).
- Extent-aware / segmented isometric depth sorting for wide walls and multi-tile structures.
- Basic crafting recipes and survival vitals (stamina, hunger, warmth).

## Phase 5: Day/Night Cycle, Lighting & Audio
- Dynamic time-of-day palette grading, campfire point lights, and ambient shadow shifts.
- Spatialized SFX (footsteps by surface tile type, chopping, ambient wind/forest audio).

## Phase 6: Wildlife, Encounters & Polish
- Simple creature AI with isometric navigation/steering.
- Combat/tool durability tuning, HUD polish, and packaged Linux release builds.
