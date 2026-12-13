# HOUSE_LAYOUT_V2.md — Stage 4 (`HOUSE-2`) Modular House Specification

- **Scene:** `res://scenes/abandoned_house_v2.tscn`
- **Legacy House Status:** `scenes/abandoned_house.tscn` + `scripts/abandoned_house.gd` **preserved on disk** (not deleted); pre-integration backups stored in `backups/pre_house_2_2026-12-11/` (with `.gdignore`).
- **Grid Scale & Dimensions:**
  - Modular grid pitch (`CELL`): **`2.542 m`** (`15.0x` normalized bake from `modular_kit_horror_house_104_pieces.glb`)
  - Enclosed footprint (`ix = 0..5, iz = 0..5`): **`15.252 m × 15.252 m`** (`6 × 6` grid cells, including inset Back Porch `ix = 4..5, iz = 0..1`)
  - Covered Front Porch (`ix = 1..3, iz = 6`): **`7.626 m × 2.542 m`** -> Overall building length **`17.794 m`** (`~17.8 m × 15.25 m`)
  - Interior Floor Elevation: **`y = 0.45 m`** (solid exterior foundation skirt spans `y = -0.60..+0.45 m` into `PhysicsFloor`)
  - Ceiling Height: **`2.542 m`** (`y = 0.45..2.992 m`); Symmetrical Gable Roof peak at **`y = 4.638 m`** (`3 × 0.5488 m` rise)

---

## 1. World Integration & Reserved `Car B` Yard (`scenes/forest_environment.tscn`)

- **World Transform of `AbandonedHouse` (`scenes/abandoned_house_v2.tscn`):**
  - **Origin:** **`(31.5, 0.0, -35.5)`**, **Rotation:** **`Y = -75°`** (`Transform3D(0.259, 0, -0.966, 0, 1, 0, 0.966, 0, 0.259, 31.5, 0, -35.5)`)
  - Local `+Z` (Covered Front Porch) faces **West-Southwest** toward the road and crash site (`(2.66, 0.0, -31.59)`).
  - **Front Porch Steps Bottom (World):** `~(14.6, 0.0, -24.4)` (`~13.9 m` sightline across open clearing from wrecked `Car A`).
  - **Rear Back Porch Steps Bottom (World):** `~(32.1, 0.0, -18.5)` (connected via `HousePerimeterPath` around the south exterior back to the front yard).
- **Yard Paths & `ForestCorridor` Clearance (`scripts/forest_corridor.gd`):**
  - Protected yard exclusion updated to **`x ∈ [8.5, 40.5]`, `z ∈ [-41.5, -12.5]`** (`min_dist_to_house = 4.63 m` `[probe]`, `0` tree/rock intersections).
  - Visual earth/gravel paths (`y = -0.002 m`, no conflicting colliders):
    - `HouseApproachPath`: Road shoulder `(2.2, -26.5)` -> Front Porch Steps `(14.6, -24.4)`
    - `HouseYardCarBPad`: **`6.6 × 7.2 m`** yard pad centered at **`(11.8, 0.0, -19.8)`** (`rot_y = -15°`) — now occupied by **`CarB` (`scenes/car_b.tscn`, `CAR-3`)**
    - `HousePerimeterPath`: South perimeter path linking Front Yard/Pad to Rear Exit Steps `(32.1, -18.5)`
- **`CAR-3` Integration Status:** **DONE (2026-12-12)** — `CarB` is permanently integrated on `HouseYardCarBPad` (`(11.8, 0.0, -19.8)`, `-15°`), locked on startup (`"car_b_key"` required, `headlights_on = false`, `manual_driving_enabled = false`), with verified ground contact (`-0.0047 m`), `4.05 m` nearest-tree clearance, unobstructed crash->CarB->house walking route, and verified 9-room `HOUSE-2` floor/doorway accessibility.

---

## 2. Nine Functional Areas & Room Dimensions

| Area # | Room Name | Local Grid (`ix, iz`) | Local Center (`x, z` m) | Dimensions (`m`) | Floor Texture | Furnishings & Features |
|---:|---|---|---|---|---|---|
| 1 | **Covered Front Porch & Steps (`Ayvon`)** | `ix=1..3, iz=6` | `(6.36, 16.52)` | `7.63 × 2.54` | `floor_plank_alt` | `porch_pillar` columns, horizontal balustrades, stepped Front Stairs (`z = 17.79..19.15`), `prop_sidetable`, `prop_oil_lamp`, `prop_damaged_chair`, warm `PorchLight` |
| 2 | **Entry Foyer (`Kirish dahlizi`)** | `ix=2, iz=5` | `(6.36, 13.98)` | `2.54 × 2.54` | `floor_plank_alt` | `rug_small_1`, `prop_clock` on East wall |
| 3 | **Living Room (`Mehmonxona`)** | `ix=0..1, iz=4..5` | `(2.54, 12.71)` | `5.08 × 5.08` | `floor_carpet_1` | `prop_rug_retro`, `prop_sofa`, `prop_coffee_table` (`0.78x`), `prop_tv`, `prop_lamp_tall`, `prop_living_cab` (North wall), **`Closet_Living`** |
| 4 | **Main Central Hallway (`Asosiy yo'lak`)** | `ix=2, iz=1..4` | `(6.36, 7.63)` | `2.54 × 10.17` | `floor_carpet_3` | Spine corridor, `rug_small_1/2`, `prop_portrait`, Fuse Box wall anchor (`Anchor_FuseBox`) |
| 5 | **Kitchen & Dining (`Oshxona`)** | `ix=3..5, iz=4..5` | `(11.44, 12.71)` | `7.63 × 5.08` | `floor_tile` | `prop_stove`, `prop_sink`, `prop_fridge`, `prop_kitchen_cab`, `prop_dining_table` (`0.78x`), `prop_dining_chair` ×2 |
| 6 | **Pantry & Utility Storage (`Omborxona`)** | `ix=3..5, iz=2..3` | `(11.44, 7.63)` | `7.63 × 5.08` | `floor_plank` | `prop_pantry_cab`, `prop_shelf`, `prop_crate*` (clear of East window), **`Closet_Pantry`** |
| 7 | **West Corridor (`G'arbiy yo'lak`)** | `ix=0..1, iz=2..3` | `(2.54, 7.63)` | `5.08 × 5.08` | `floor_carpet_4` | Two West moonlight windows looking into `ForestCorridor`, `prop_sidetable`, `prop_candle`, `prop_damaged_chair` |
| 8 | **Study (`Ish xonasi`)** | `ix=0..1, iz=0..1` | `(2.54, 2.54)` | `5.08 × 5.08` | `floor_carpet_2` | `prop_study_desk` (`LargeTable`), `prop_study_chair`, `prop_open_book` (Rahim notebook), `prop_book_red/blue`, `prop_oil_lamp`, `prop_study_cabinet`, **`Closet_Study`** |
| 9 | **Rear Escape Mudroom & Back Porch (`Orqa chiqish`)** | `ix=2..3, iz=0..1` + `ix=4..5, iz=0..1` | `(7.63, 2.54)` + `(12.71, 2.54)` | `5.08 × 5.08` + `5.08 × 5.08` | `floor_plank` / `floor_plank_alt` | Interior mudroom (`prop_small_cab`, `prop_crate_wide`) -> East `Door_BackExit` -> Covered Back Porch w/ pillars, railings, `BackPorchLight`, East Back Stairs |

---

## 3. Doors, Hinges, Escape Loops & Hiding Closets (`HOUSE-3A` Complete / `HOUSE-3B` Ready)

All `13` wall portals (`11` hinged doors + `2` open arches) provide **`1.06 m` wide × `2.26 m` tall** unobstructed clearance (`BoxShape3D` jambs + header). **`11` hinged `Door_*` nodes** (`scripts/house_door.gd` / `HouseDoor`, `door_leaf_wood.res` with edge hinge pivot at local `x = 0`) under `Doors/` are interactive in `HOUSE-3A`, while `Arch_Foyer_Hall` and `Arch_Hall_Mudroom` remain permanently open wall portals *(correcting an earlier `HOUSE-2` prose count that mistakenly stated "9" hinged leaves above this 13-row table)*:

| Node (`Doors/` or Arch) | Connects | Local Door Center (`x, z` m) | Initial State (`HOUSE-3A`) & Swing Angles |
|---|---|---|---:|
| `Door_Front` | Area 1 Front Porch <-> Area 2 Entry Foyer | `(6.36, 15.25)` | **Closed** (`0°` -> Open `-84°`, unlocked) |
| `Arch_Foyer_Hall` | Area 2 Entry Foyer <-> Area 4 Main Hallway | `(6.36, 12.71)` | Open frame (`arch`) |
| `Door_Foyer_Living` | Area 2 Entry Foyer <-> Area 3 Living Room | `(5.08, 13.98)` | **Open** (`+5°`, Closed `90°`) |
| `Door_Living_WestCorr` | Area 3 Living Room <-> Area 7 West Corridor | `(3.81, 10.17)` | **Closed** (`0°` -> Open `-85°`) |
| `Door_Hall_WestCorr` | Area 4 Main Hallway <-> Area 7 West Corridor | `(5.08, 6.36)` | **Open** (`+175°`, Closed `90°`) |
| `Door_WestCorr_Study` | Area 7 West Corridor <-> Area 8 Study | `(3.81, 5.08)` | **Closed** (`0°` -> Open `+85°`) |
| `Door_Study_Mudroom` | Area 8 Study <-> Area 9 Rear Mudroom | `(5.08, 3.81)` | **Closed** (`90°` -> Open `+5°`) |
| `Arch_Hall_Mudroom` | Area 4 Main Hallway <-> Area 9 Rear Mudroom | `(6.36, 2.54)` | Open frame (`arch`) |
| `Door_Hall_Kitchen` | Area 4 Main Hallway <-> Area 5 Kitchen | `(7.63, 11.44)` | **Open** (`+175°`, Closed `90°`) |
| `Door_Kitchen_Pantry` | Area 5 Kitchen <-> Area 6 Pantry | `(11.44, 10.17)` | **Closed** (`0°` -> Open `+85°`) |
| `Door_Hall_Pantry` | Area 4 Main Hallway <-> Area 6 Pantry | `(7.63, 6.36)` | **Closed** (`90°` -> Open `+5°`) |
| `Door_Pantry_Mudroom` | Area 6 Pantry <-> Area 9 Rear Mudroom | `(8.90, 5.08)` | **Open** (`-85°`, Closed `0°`) |
| `Door_BackExit` | Area 9 Rear Mudroom <-> Area 9 Back Porch | `(10.17, 3.81)` | **Closed** (`90°` -> Open `+6°`, unlocked) |

**Loop Coverage (Zero Dead Ends):**
Every interior room (`2..9`) has `>= 2` connections, forming three complete **Soya** stealth/evasion loops:
1. **West Loop:** `Foyer <-> Living Room <-> West Corridor <-> Main Hallway <-> Foyer`
2. **East Loop:** `Main Hallway <-> Kitchen <-> Pantry <-> Main Hallway`
3. **Rear / Study Escape Loop:** `West Corridor <-> Study <-> Rear Mudroom <-> Main Hallway / Pantry / Back Porch -> Exterior Yard`

**Three Hiding Closets (`HidingClosets/`, separate `DoorHingeL` & `DoorHingeR`):**
- `Closet_Living`: `(0.45, 0.45, 11.15)` `rot_y = 90°`
- `Closet_Pantry`: `(11.65, 0.45, 5.55)` `rot_y = 0°`
- `Closet_Study`: `(0.45, 0.45, 1.35)` `rot_y = 90°`

---

## 4. Future Gameplay `Marker3D` Anchors (`Anchors/`)

| Anchor Node | Room | Local Position (`x, y, z` m) | Future Stage Purpose |
|---|---|---|---|
| `Anchor_OpeningLetter` | Area 1 Front Porch | `(9.05, 1.23, 16.05)` | Opening letter (`STAGE 6 / LORE`) |
| `Anchor_FuseBox` | Area 4 Main Hallway | `(5.16, 1.90, 4.20)` | Electrical panel (`"fuse"`) |
| `Anchor_FusePickup` | Area 5 Kitchen | `(14.10, 1.42, 12.15)` | Spare `"fuse"` pickup |
| `Anchor_KitchenNote` | Area 5 Kitchen | `(14.10, 1.42, 12.60)` | `"Tokni ehtiyotkorlik bilan yoq"` note |
| `Anchor_Clue_Tree` | Area 3 Living Room | `(2.25, 0.95, 13.05)` | Symbol clue 1 (`Tree = 2`) |
| `Anchor_Clue_Moon` | Area 6 Pantry | `(13.80, 1.10, 9.55)` | Symbol clue 2 (`Moon = 7`) |
| `Anchor_Clue_Eye` | Area 7 West Corridor | `(0.65, 1.15, 7.60)` | Symbol clue 3 (`Eye = 4`) |
| `Anchor_RahimNotebook` | Area 8 Study | `(1.45, 1.15, 2.45)` | Rahim's notebook on desk (`prop_open_book`) |
| `Anchor_LockedBox274` | Area 8 Study | `(1.90, 1.13, 2.55)` | Locked metal box (`274` puzzle) |
| `Anchor_CarBKeySpawn` | Area 8 Study | `(1.90, 1.20, 2.55)` | `"car_b_key"` spawn inside `274` box |
| `Anchor_HidingSpot_1` | Area 3 Living Room | `(0.45, 0.50, 11.15)` | Closet #1 stealth anchor (`HIDE-1`) |
| `Anchor_HidingSpot_2` | Area 6 Pantry | `(11.65, 0.50, 5.55)` | Closet #2 stealth anchor (`HIDE-1`) |
| `Anchor_HidingSpot_3` | Area 8 Study | `(0.45, 0.50, 1.35)` | Closet #3 stealth anchor (`HIDE-1`) |
| `Anchor_FrontEntryYard` | Exterior Yard | `(6.36, 0.00, 20.84)` | Front stairs yard arrival reference |
| `Anchor_RearExitYard` | Exterior Yard | `(17.41, 0.00, 3.81)` | Rear stairs yard arrival reference |
| `Anchor_YardCarBReserved` | Exterior Yard | `(11.69, 0.00, 24.40)` | Reserved `Car B` parking cue (`CAR-3`) |
