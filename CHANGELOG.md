# Changelog

All notable changes to **Everroot** are documented in this file.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), updated after each development prompt and milestone.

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
