# ATTRIBUTION.md — Public Distribution Asset Credits & Excluded Assets

This public submission retains **only** custom in-project assets and third-party assets verified under **`CC-BY-4.0`** terms that permit open sharing with attribution. No project-wide MIT or permissive license is applied to third-party assets; every `CC-BY-4.0` asset remains under `http://creativecommons.org/licenses/by/4.0/`.

---

## 1. Included In-Project & `CC-BY-4.0` Assets

### First-Person Hands (`scenes/player.tscn`)
- `assets/characters/first_person_hands/fp_hands.glb` + `fp_hands_Tex_Cloth.png`, `fp_hands_Tex_Skin.png`, `Tex_Cloth.png`, `Tex_Skin.png`
- **Source:** Custom project asset (`Antigravity FP Hands High-Quality v4`) created for THE LAST NIGHT.

### Forest Skybox (`scenes/forest_environment.tscn`)
- **Model Title:** FREE - SkyBox Uncanny Forest (`assets/models/uncanny_forest.glb` + `uncanny_forest_0.jpg`)
- **Author:** Paul (`https://sketchfab.com/paul_paul_paul`)
- **Source:** https://sketchfab.com/3d-models/free-skybox-uncanny-forest-6e964ecfaad342b584157fb0ae749819
- **License:** `CC-BY-4.0`
- **Modifications:** Scaled and oriented in `forest_environment.tscn` as distant nighttime forest dome.

### Crash Silhouette (`scripts/prologue_controller.gd`)
- **Model Title:** Void Walker, Otherworldly Energy Wraith (`assets/models/silhouette/void_walker_otherworldly_energy_wraith.glb` + `_0.jpg.._2.png`)
- **Author:** Pigcraft (`https://sketchfab.com/s8819296`)
- **Source:** https://sketchfab.com/3d-models/void-walker-otherworldly-energy-wraith-e2c4e6cb03fd492dbdbe563ea1f3d680
- **License:** `CC-BY-4.0`
- **Modifications:** Scaled `2.15x` at runtime, hidden until `INCIDENT`, brightened via `silhouette_tint = Color(0.72, 0.75, 0.84)` + rim light.

### Permitted Trees (`assets/trees/optimized/ps1_pine_*` & `dead_pine_1.res`)
- **PS1 Pines (`ps1_pine_1..3.res` + `pine_trees_pack__ps1_low_poly_0.png`):**
  - **Title:** Pine Trees Pack | PS1 Low Poly
  - **Author:** Vova Truestory (`https://sketchfab.com/FlowOff`)
  - **Source:** https://sketchfab.com/3d-models/pine-trees-pack-ps1-low-poly-347d7f6122af4bf684f752df2dd0eb5a
  - **License:** `CC-BY-4.0`
  - **Modifications:** Extracted individual `ArrayMesh` `.res` resources (`ENV-1A`) for `MultiMeshInstance3D` instancing.
- **Dead Pine (`dead_pine_1.res` + `gravel_rally_tree_pack_27_trees_3_seasons_0..1.png`):**
  - **Title:** Gravel Rally tree pack (27 trees, 3 seasons)
  - **Author:** deni_spa (`https://sketchfab.com/deni_spa`)
  - **Source:** https://sketchfab.com/3d-models/gravel-rally-tree-pack-27-trees-3-seasons-65da19fc1a4449a984f752df2513ae59
  - **License:** `CC-BY-4.0`
  - **Modifications:** Extracted dead pine mesh resource (`ENV-1A`).

### Modular Replacement House & Furniture (`assets/houses/extracted/`)
All five extracted modular house and furniture kits carry **`CC-BY-4.0`** licenses and full per-file modification logs in [assets/houses/extracted/ATTRIBUTION.md](assets/houses/extracted/ATTRIBUTION.md):
- `modular_kit_horror_house_104_pieces` — Pieter Ferreira (`CC-BY-4.0`)
- `closet_dusty_for_a_horror_game` — Renee Beenen (`CC-BY-4.0`)
- `low-poly_furnished_abandoned_house` — NeoKG (`CC-BY-4.0`)
- `retro__psx-like_spooky_house_pieces` — turnip_liker (`CC-BY-4.0`)
- `damaged_old_stylized_chair` — Helyeouka (`CC-BY-4.0`)

---

## 2. Excluded Assets (Omitted From Public Repository)

The following `123` asset and `.import` files are **intentionally omitted** from this public release because their redistribution rights for open/public hosting are prohibited, third-party trademarked, or unverified:

1. **`assets/trees/optimized/lp_pine_1..3.res` + `low-_poly_pine_trees_*`** (Theocritus): Licensed under **Sketchfab Standard**, which does not permit public redistribution as an open asset pack.
2. **`assets/characters/gavin/gavin_reed.glb` + `gavin_reed_0..13.png`**: Depicts *Gavin Reed* (*Detroit: Become Human* / Quantic Dream IP); third-party character likeness rights preclude public redistribution.
3. **`assets/models/mclaren_mp4_rigged.glb`** (Eyasu Biyaylgn): Real-world McLaren vehicle design; automotive manufacturer IP/trademark rights are unclear/unlicensed for public distribution.
4. **`assets/models/nissan_skyline_gtr_r35.glb` + `nissan_skyline_gtr_r35_0..35.png`** (Black Snow): Real-world Nissan GT-R R35 with `NISSAN`, `GT-R`, and `NISMO` trademarks/badging.
5. **`assets/textures/forest/grass3.jpg`**: Pre-existing ground texture with no verified author or license metadata.
