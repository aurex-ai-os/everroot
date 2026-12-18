# Credits & Third-Party Attributions

## Everroot Original Assets & Architecture
- Core Godot 4 isometric architecture, coordinate engine, depth sorting, procedural ground shadows, painted foliage integration, crystal shrine, lantern posts, and player sprite: Original work for **Everroot**.

## tommyettinger/isonomicon (Apache License 2.0)
Everroot incorporates and adapts selected assets, color palettes, voxel renders, and Oklab palette-shader techniques from **[isonomicon](https://github.com/tommyettinger/isonomicon)** by Tommy Ettinger, licensed under the **Apache License, Version 2.0**:

- **Palettes (`assets/palettes/`)**:
  - `ColorGuardMasterPalette.png`
  - `ColorGuardTerrainRiver.png`, `ColorGuardTerrainCoast.png`, `ColorGuardTerrainRocky.png`, `ColorGuardTerrainForest.png`
- **Oklab Shader Techniques (`shaders/`)**:
  - `isonomicon_oklab.gdshader`: Godot 4 port of `ShaderUtils.stuffSelectFragment` Oklab palette-index + lightness/chroma decoding shader.
  - `terrain_cube_oklab.gdshader`: Perceptual Oklab cube-face lighting and warm/cool shading inspired by `isonomicon`'s Oklab color math.
- **Adapted Isometric Voxel & Lab Sprites**:
  - `assets/isonomicon/fire_lab_sheet.png`: Raw palette-indexed campfire flame frames (`Fire_angle0`, `cg_lab`) decoded live in-engine via `isonomicon_oklab.gdshader`.
  - `assets/environment/bare_bear.png`: Adapted isometric render from `vox/BareBear.vox`.
  - `assets/environment/ancient_ruin.png`: Adapted mossy weathered stone outpost rendered from `vox/Castle.vox`.
  - `assets/terrain/water_river.png`, `assets/terrain/sand_shore.png`, `assets/terrain/stone_rocky.png`: Adapted `River`, `Coast`, and `Rocky` terrain surfaces from `cg_lab_large` harmonized onto Everroot's `64x64` (`64x32` isometric diamond + layered earth cliff) cube geometry.
