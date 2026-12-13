# ROADMAP_V2.md — THE LAST NIGHT

**Official V2 Development Plan**  
**Created:** 2026-12-08 (Stage 0)  
**Engine / Target:** Godot 4.7.2 (GDScript, Forward+, Jolt Physics, D3D12) · Windows 11  
**Official Story Reference:** [THE_LAST_NIGHT_SENARIY_V2_ANTIGRAVITY.md](docs/story/THE_LAST_NIGHT_SENARIY_V2_ANTIGRAVITY.md)  
**Archived V1 Reference:** [THE_LAST_NIGHT_TOLIQ_SSENARIY.docx](docs/story/archive/THE_LAST_NIGHT_TOLIQ_SSENARIY.docx) *(archived proposal; superseded by V2)*  
**Technical Baselines:** [PROJECT_AUDIT.md](PROJECT_AUDIT.md), [ARCHITECTURE.md](ARCHITECTURE.md), [HANDOFF.md](HANDOFF.md)

---

## 1. Official V2 Narrative & Design Rules

1. The protagonist drives through a forest at night (**Car A**).
2. A frightening silhouette/incident causes a car accident.
3. The protagonist survives, exits, and **Car A** remains permanently unusable.
4. They discover an abandoned house and a second vehicle (**Car B**) nearby.
5. **Car B** is usable for escape, but requires a key.
6. The player enters the abandoned house.
7. The player searches for clues, solves puzzles (electrical fuse + `274` symbol/number box), and avoids a monster (**Soya**).
8. The player finds **Car B**'s key inside the locked metal box.
9. **Soya** pursues the player during the final escape back to the yard.
10. The protagonist starts **Car B** and escapes through the forest to dawn/credits.

### Key Architectural Separations
- **Car A vs. Car B:** **Car A** is the protagonist's prologue/crash vehicle (broken permanently after the crash). **Car B** is the older working vehicle near the abandoned house, locked behind the key puzzle and used for the final escape. Their roles must remain cleanly separated.
- **Cinematic Automatic Driving Decision (2026-12-09):** Players do **NOT** manually drive either **Car A** or **Car B** in the final game. Both vehicles drive automatically along predefined safe road routes via the shared `DriveableVehicle.set_scripted_control()` architecture while preserving free seated mouse look (`±90°` yaw + pitch), visible body (`B-12`), `H-2` hands, and steering-wheel IK, and disabling premature `E` exit while moving. Manual driving (`DRV-1`) is preserved strictly as reusable technical infrastructure for tests, debugging, and `automatic_prologue_driving = false`. *(Do not invent Car B's yard layout or final escape route before the replacement 3D house and final Car B model are integrated.)*
- **Abandoned House Scope Override (2026-12-08):**
  - The current procedural house (`scenes/abandoned_house.tscn` + `scripts/abandoned_house.gd`) is **`LEGACY — PENDING REPLACEMENT`**. It will be replaced by an imported 3D house model in Stage 4.
  - **Do NOT repair** `B-2` (front doorway), `B-3` (interior room doorways), windows, room layout, or roof culling on the legacy procedural house.
  - The new imported 3D house is **`PLANNED — ASSET NOT YET PROVIDED`**. Do **NOT** invent its room count, dimensions, or interior layout before the model is provided, imported, and inspected.
  - Do **NOT** delete or modify the legacy house until the replacement stage is explicitly approved.
  - House-specific navigation, interior door placement, interior puzzle anchors, hiding spots, and monster pathfinding are deferred until Stage 4 inspection completes.

---

## 2. Preserved Systems & Reuse Strategy

The roadmap reuses all verified working systems from [PROJECT_AUDIT.md](PROJECT_AUDIT.md) without rebuilding them unless a documented technical limitation requires an extension:
- **Player Controller & Physics (`scripts/player.gd`, `scenes/player.tscn`):** `CharacterBody3D` walking, sprinting, jumping, capsule collider, Jolt grounding (only tuning walk/run pacing and adding car-follow transform tracking for driving).
- **First-Person Camera (`Camera3D`):** `fov = 80`, `near = 0.07`, pitch clamp (`-60°..+55°`), neck-pivot offset, and seated yaw `±90°` clamp (`SEATED_YAW_LIMIT`).
- **Layered Character Body (`GavinModel`):** On-foot Layer 1/Layer 2 split (`Object_22` jeans, `Object_24` boots) and **`B-12` seated body fix** (`SEATED_GAVIN_Y = -0.4947`, `SEATED_VISIBLE_MESHES` 4 meshes visible, head/3P hands hidden).
- **`B-1` Seated Camera Positioning:** `driver_seat_eye_height = 0.98`, `driver_seat_eye_forward = 0.22` cockpit clearance.
- **First-Person Hand Rig & Animations (`fp_hands.glb`):** Material overrides (`_fix_fp_hands_materials()`), **`H-2` visibility state controller** (`_update_fp_rig_visibility()`), `reach`/`grab`/`door`/`idle` clips, and two-bone steering wheel IK (`0.0000 m` finger target error).
- **Vehicle Interaction & Door Hinge (`scripts/vehicle_interaction.gd`, `scripts/broken_car.gd`):** `"vehicles"` group discovery, contextual `E` prompt UI, handle-reach -> grip -> `Body_001_9` outward door rotation -> seat transition -> wheel IK -> door close sequence.
- **Environment Assets:** `forest_environment.tscn` lighting, `PhysicsFloor`, `Ground` (`mat_forest_floor.tres`), `Road` (`mat_forest_road.tres`), `InvisibleWalls`, and background `uncanny_forest.glb` skybox (augmented later with real 3D roadside trees/obstacles).

---

## 3. Stage Overview & Dependencies

```text
STAGE 0 (Docs & Alignment) ──► STAGE 1 (Basic Driving: DRV-1..2)
                                      │
                                      ▼
STAGE 2 (Car A & Car B Roles) ──► STAGE 3 (Forest, Prologue & Crash)
                                      │
          ┌───────────────────────────┴───────────────────────────┐
          ▼                                                       ▼
STAGE 5 (Interaction, HUD, Inventory, Notes)        STAGE 4 (Import Replacement House)
          │                                               [BLOCKED until asset provided]
          └───────────────────────────┬───────────────────────────┘
                                      ▼
                     STAGE 6 (House Puzzles & Clues)
                                      │
                                      ▼
                     STAGE 7 (Soya AI, Hiding, Checkpoints)
                                      │
                                      ▼
                     STAGE 8 (Final Escape & Ending)
                                      │
                                      ▼
                     STAGE 9 (Audio, Polish, QA, Windows Export)
```

*Note:* Stage 5 core interaction/inventory/HUD framework can be built before or alongside Stage 4 while waiting for the replacement 3D house asset, whereas house-anchored puzzles (Stage 6) and monster navigation (Stage 7) depend on Stage 4's inspected house geometry.

---

## 4. Detailed Stage & Task Breakdown

Status legend: `DONE` · `PARTIAL` · `TODO` · `BLOCKED`

---

### STAGE 0 — Documentation and Architecture Alignment

#### `DOC-1` — Complete Read-Only Project Audit
- **Status:** `DONE`
- **Purpose:** Establish a verified technical baseline after Kilo Code handoff before making any gameplay changes.
- **Dependencies:** None.
- **Files / Systems Affected:** [PROJECT_AUDIT.md](PROJECT_AUDIT.md), [HANDOFF.md](HANDOFF.md).
- **Implementation Scope:** Inspect all scenes, scripts, assets, Kilo fixes (`B-1`, `B-12`, `H-1`, `H-2`, `DRV-1`), and house status; run headless + D3D12 visual checks.
- **Explicit Exclusions:** Zero modifications to `.gd`, `.tscn`, `.tres`, `.godot`, or assets.
- **Acceptance Criteria:** Audit document accurately classifies every feature against V1/V2 with empirical test results.
- **Required Tests:** Headless boot, scene/script load probe, `VehicleInteraction` enter/exit probe, doorway raycast, D3D12 render inspection. *(Passed 2026-12-08.)*
- **Expected Deliverables:** `PROJECT_AUDIT.md`, updated `HANDOFF.md`.

#### `DOC-2` — Official V2 Roadmap & Documentation Alignment
- **Status:** `DONE` *(upon completion of this Stage 0 task)*
- **Purpose:** Adopt the V2 scenario, document the legacy house freeze, align `AGENTS.md`/`ARCHITECTURE.md`/`HANDOFF.md`, and establish small incremental tasks.
- **Dependencies:** `DOC-1`.
- **Files / Systems Affected:** `ROADMAP_V2.md`, `AGENTS.md`, `ARCHITECTURE.md`, `HANDOFF.md`.
- **Implementation Scope:** Create `ROADMAP_V2.md`; update agent rules, factual architecture discrepancies, and handoff next step.
- **Explicit Exclusions:** No gameplay scripts, scenes, driving code, crash events, second car, house edits, or monster AI.
- **Acceptance Criteria:** All docs agree on V2 story, `LEGACY — PENDING REPLACEMENT` house rule, and Stage 1 (`DRV-1`) as the first coding task.
- **Required Tests:** Documentation cross-check confirming zero unverified implementation claims and untouched gameplay files.
- **Expected Deliverables:** `ROADMAP_V2.md`, updated `AGENTS.md`, `ARCHITECTURE.md`, `HANDOFF.md`.

#### `DOC-3` — Workspace Root & Asset Hygiene Cleanup *(Optional Pre-Release / Non-Blocking)*
- **Status:** `TODO`
- **Purpose:** Safely clean or archive the 42 stray root debug `.gd` scripts, 95 root `.png` renders, dead `game.tscn`/`game_world.gd`, and unused ~61 MB models after explicit developer approval.
- **Dependencies:** Explicit developer approval per `AGENTS.md` Rule 6 (no deletions without approval).
- **Files / Systems Affected:** Project root `*.gd`/`*.png`/`*.import`, `node_3d.tscn`, `scenes/game.tscn`, `scripts/game_world.gd`, unused files in `assets/` (verify first if `nissan_skyline.glb` is needed for Stage 2 before touching it).
- **Implementation Scope:** Inventory and remove/archive confirmed junk files only after verifying zero references in `project.godot` or active `.tscn` files.
- **Explicit Exclusions:** Do not delete `nissan_skyline.glb` before `CAR-1`/`CAR-2` asset decision; do not delete any used asset or documentation.
- **Acceptance Criteria:** Clean root directory; `forest_environment.tscn` boots with zero missing resource errors.
- **Required Tests:** Godot `--headless --quit-after 120` boot + resource dependency check.
- **Expected Deliverables:** Cleaned workspace and updated `HANDOFF.md` inventory.

---

### STAGE 1 — Complete Basic Vehicle Driving

#### `DRV-1` — Complete `CharacterBody3D` Driving Core & Player/IK Follow
- **Status:** `DONE` *(Completed & verified 2026-12-08: `broken_car.gd` `extends CharacterBody3D`, `_physics_process()` arcade driving, 4 `DEF-Wheel_*` wheel spin/steer, live `_sync_seated_to_vehicle()` + `_drive_xform` tracking with `0.0 m` IK drift, and `can_exit()` stationary exit gate passed 3 full cycles + D3D12 visual checks)*
- **Purpose:** Make the existing car (`BrokenCar`) actually drivable along the road with W/S/A/D/Space while keeping the seated camera, visible body, and steering-wheel hands locked accurately to the moving car.
- **Dependencies:** `DOC-2`.
- **Files / Systems Affected:** `scripts/broken_car.gd`, `scripts/player.gd`, `scripts/vehicle_interaction.gd`, `scenes/broken_car.tscn` (verify collision).
- **Implementation Scope:**
  - Change `broken_car.gd` to `extends CharacterBody3D`.
  - Implement `_physics_process(delta)` arcade driving when `_occupied` (and drivable): W accelerate, S brake/reverse, A/D steer heading, Space handbrake, gravity + `move_and_slide()`.
  - Fix `get_speed()` stub and detect driving eligibility cleanly.
  - Sync seated `Player` global position/yaw with `BrokenCar` while driving (without breaking `±90°` local `Camera3D.rotation.y` look or `exit_vehicle()`), and update `_drive_xform` dynamically in `player.gd` so wheel-grip IK tracks the moving car every frame.
  - Ensure `E` exit is only permitted when car speed is near zero (or stops safely first).
- **Explicit Exclusions:** No second vehicle (`Car B`), no crash sequence, no engine/radio audio, no car headlights/breakdown rewrite, no house changes, no steering-wheel mesh rotation (proven non-separable in `Object_23` unless asset changes).
- **Acceptance Criteria:**
  - Car accelerates, brakes, reverses, steers smoothly, and collides with `PhysicsFloor`/`InvisibleWalls`.
  - Seated player, camera, `B-12` legs, and `WHEEL_GRIP_L/R` hands move seamlessly with the car with `0.000 m` IK drift and working `±90°` seated look.
  - Exiting when stopped places player safely outside the car and restores normal walking/360° look.
- **Required Tests:** Headless physics drive + turn + stop + `VehicleInteraction` enter/exit cycle + wheel IK drift check; live/GPU visual render during movement and after exit.
- **Expected Deliverables:** Working single-vehicle driving in `broken_car.gd` & `player.gd`, updated `ARCHITECTURE.md` & `HANDOFF.md`.

#### `DRV-2` — Driving Feel Polish & Steering Tilt Feedback *(Optional / Non-Blocking)*
- **Status:** `TODO`
- **Purpose:** Add optional subtle camera/hand steering tilt feedback while turning (`WHEEL_GRIP_L/R` subtle arc offset, since `Object_23` steering wheel mesh is non-separable) and fine-tune acceleration/turn curves for forest road feel. *(Note: 4 `DEF-Wheel_*` wheel spin/steer and seated mouse-wheel guard were completed in `DRV-1`.)*
- **Dependencies:** `DRV-1`.
- **Files / Systems Affected:** `scripts/broken_car.gd`, `scripts/player.gd`.
- **Implementation Scope:**
  - Tune driving `@export` defaults after interactive playtest if needed.
  - Optional subtle hand-IK steering tilt synced to `_steer_angle` without clipping dash/wheel.
- **Explicit Exclusions:** Do not rotate `Object_23` (merged steering wheel mesh); no audio; no damage/crash logic.
- **Acceptance Criteria:** All 4 wheels roll forward/backward and front wheels visually steer left/right in sync with car motion; zero regressions in enter/exit/IK.
- **Required Tests:** Headless wheel rotation angle assertion + GPU visual inspection while turning and reversing.
- **Expected Deliverables:** Visual wheel articulation and clean seated driving feel.

---

### STAGE 2 — Implement Car A and Car B Roles

#### `CAR-1` — Generalize Vehicle Contract & Split Car A / Car B Role Flags
- **Status:** `DONE` *(Completed & verified 2026-12-08: extracted `DriveableVehicle` in `scripts/vehicle_base.gd` with `VehicleRole { CAR_A, CAR_B }`, `vehicle_id`, `is_drivable`, `requires_key`/`is_unlocked`, `can_drive()`, `is_locked()`, `try_unlock()`, optional FX/audio lookups, and per-vehicle `wheel_grip_*`/model replacement exports; `broken_car.gd` extends `DriveableVehicle`; `player.gd` reads per-vehicle wheel IK targets; `vehicle_interaction.gd` handles locked prompts & `can_drive()`; verified with 2 independent simultaneous vehicles across alternating cycles + D3D12 visual check)*
- **Purpose:** Refactor the vehicle API cleanly so `VehicleInteraction` supports multiple cars in the scene with distinct narrative/gameplay roles (**Car A** = prologue/wrecked car; **Car B** = yard escape car).
- **Dependencies:** `DRV-1`.
- **Files / Systems Affected:** `scripts/vehicle_interaction.gd`, `scripts/broken_car.gd` (or a shared base `vehicle_base.gd`).
- **Implementation Scope:**
  - Add clean capability/state methods to the vehicle duck-typed contract: `can_drive() -> bool`, `is_locked() -> bool`, `get_lock_reason() -> String`, `try_unlock(inventory) -> bool`, `get_vehicle_id() -> String`.
  - Update `VehicleInteraction` prompts (`"E - Enter Vehicle"`, `"E - Locked (Key Required)"` / custom prompt when needed) while keeping existing `BrokenCar` behavior 100% compatible.
- **Explicit Exclusions:** Do not place Car B in the yard yet or implement the full inventory UI; do not build the crash event yet.
- **Acceptance Criteria:** Multiple vehicles in group `"vehicles"` are discovered by proximity; non-drivable or locked cars report clear state without crashing `VehicleInteraction`.
- **Required Tests:** Headless mock/unit check of `VehicleInteraction` with drivable, disabled, and key-locked vehicle states.
- **Expected Deliverables:** Clean multi-vehicle interaction contract.

#### `CAR-2` — Car A Wrecked / Disabled State Support
- **Status:** `DONE` *(Completed & verified 2026-12-08: added `is_wrecked`, idempotent `set_wrecked()`, `set_drivable()` permanent-disable guard, rear smoke activation, broken/dim flickering headlights in `scripts/broken_car.gd` + `"Engine won't start"` HUD notice on `W` in `scripts/vehicle_interaction.gd`; 16 headless checks & 4 D3D12 renders passed, Car B unaffected)*
- **Purpose:** Give **Car A** (`BrokenCar`) a toggleable `is_wrecked` / `drivable` state so it drives normally during the prologue and becomes permanently non-drivable (smoke, flickering/dead lights, cracked-windshield overlay or disabled ignition) after the crash.
- **Dependencies:** `CAR-1`.
- **Files / Systems Affected:** `scripts/broken_car.gd`, `scenes/broken_car.tscn`.
- **Implementation Scope:**
  - Support switching Car A from active prologue state (clean drive, headlights on, no smoke) to post-crash disabled state (`can_drive() == false`, engine smoke on, weak/flickering headlight, ignition-fail feedback on `W` or prompt).
  - Preserve `E` enter/exit capability after the crash if the player chooses to inspect or re-enter the wrecked car, or clean exit after waking up.
- **Explicit Exclusions:** No scripted crash cutscene yet (`CRASH-1`); no audio streams yet (`AUD-1`).
- **Acceptance Criteria:** Calling `set_wrecked(true)` switches Car A visuals/FX and blocks driving physics cleanly while keeping door/exit interactions intact.
- **Required Tests:** Headless state transition test (`drivable -> wrecked`), verifying `can_drive()` and enter/exit safety.
- **Expected Deliverables:** Dual-state Car A ready for Prologue and Post-Crash stages.

#### `CAR-2A` — Visual Vehicle Crash Damage (Car A Exterior & Windshield)
- **Status:** `DONE` *(Completed & verified 2026-12-09: `scripts/broken_car.gd` (`599` lines) adds non-destructive Car A damage toggled idempotently by `set_wrecked()`: front/right vertex-crumpled `ArrayMesh` swaps for `Object_22`/`Object_14`/`Object_13`/`Object_61`, sprung crooked `Body_006_13` hood, non-emissive bark/soot scrape decal overlays on front/right impact zone, curved `CrackedWindshieldOverlay` sampled from `Object_31` visible inside/outside without blocking sightline, hidden `Body_004_11` right lens + recessed `BrokenRightHeadlightSocket` & glass shards, and subtle bent `Wheel_Ft_R`; 11-point headless suite `TEST_EXIT=0` & 5 D3D12 comparison screenshots `VIS_EXIT=0` passed)*
- **Purpose:** Visually differentiate wrecked Car A from healthy Car A after `CRASH-1A` while preserving `mclaren_mp4_rigged.glb`, `Body_001_9` driver door animations, cockpit camera/IK, and Car B compatibility.
- **Dependencies:** `CAR-2`, `CRASH-1A`.
- **Files / Systems Affected:** `scripts/broken_car.gd`.

#### `CAR-3A` — Car B Candidate Asset Inspection (`nissan_skyline_gtr_r35.glb`)
- **Status:** `DONE` *(Completed & verified 2026-12-12: full headless geometry/material/GLTF probe + 12 D3D12 visual previews `1920×1055` documented in `CAR_B_ASSET_AUDIT.md`; verified `rotation.y = PI` aligns `-Z` forward and Left-Hand Drive `-X` at real `1:1` scale [`2.263 × 1.350 × 4.833 m`], driver door [`r35_door_R_001` + `r35_doorpanel_L_be` + `r35_doorglass_L` + `r35_mirror_L_cf`] and all 4 wheels separate cleanly via runtime pivot reparenting [`DoorPivot` + `~-31°` front wheel yaw trim], `B-1`/`B-12`/`H-2`/`fp_hands` steering wheel IK verified inside cockpit, `~54.4k` unseen under-hood tris removable, reversible dark slate weathering verified on `6.6 × 7.2 m` `HouseYardCarBPad`; `CC-BY-4.0` Black Snow attribution + Nissan trademark & supercar-tone caveats recorded)*
- **Purpose:** Inspect `res://assets/models/nissan_skyline_gtr_r35.glb` in Godot `4.7.2` to verify dimensions, LHD orientation, door/wheel independence, interior/IK clearance, yard pad fit, licensing, and weathering feasibility before implementing `CAR-3`.
- **Dependencies:** `CAR-1`, `HOUSE-2`.
- **Expected Deliverables:** `CAR_B_ASSET_AUDIT.md`.

#### `CAR-3` — Introduce Car B Asset & Temporary Key-Lock Setup
- **Status:** `DONE` *(Completed & verified 2026-12-12: created `scenes/car_b.tscn` + `scripts/car_b.gd` over `nissan_skyline_gtr_r35.glb` (`1.0x`, `rot_y = 180°`, `y = -0.0275 m`) extending `DriveableVehicle` (`vehicle_base.gd` updated with `manual_driving_enabled` gate); placed permanently on `HouseYardCarBPad` (`(11.8, 0.0, -19.8)`, `-15°`) in `forest_environment.tscn` locked (`requires_key = true`, `"car_b_key"`, `headlights_on = false`, `manual_driving_enabled = false`) with runtime `DoorPivot`, separated `WheelSteer_*` / `WheelRoll_*` / `WheelCaliper_*` pivots (`+30°` baked front steer trim), weathered dark slate material overrides, and `54,431` unseen under-hood triangles culled; `76/76` headless checks + `13` D3D12 Forward+ captures + `144 FPS` perf benchmark + `Car A`/`HOUSE-2`/`INT-1`/`INV-1` regressions passed; pre-edit backup at `backups/pre_car_3_2026-12-12/` and credits in `ATTRIBUTION.md`)*
- **Purpose:** Implement **Car B** (`scenes/car_b.tscn` + `scripts/car_b.gd` using inspected `nissan_skyline_gtr_r35.glb` with runtime `DoorPivot` / `WheelPivot_*` reparenting, `-31°` front steer trim, dark weathered `material_override`s, sealed engine-bay culling, and `"car_b_key"` lock gate via `DriveableVehicle.set_scripted_control()` readiness for future `ESC-1`/`ESC-2`).
- **Dependencies:** `CAR-1`.
- **Files / Systems Affected:** `scenes/forest_environment.tscn`, new `scenes/escape_car.tscn` + `scripts/escape_car.gd` (or parameterized vehicle scene), `assets/models/` (inspect `nissan_skyline.glb` vs sourcing a low-poly car with openable door if needed).
- **Implementation Scope:**
  - Verify whether `assets/models/nissan_skyline.glb` (36 meshes, `0` separated door nodes per `PROJECT_AUDIT.md`) is acceptable as Car B (e.g., openable door if separated/rigged, or documented static-door fallback / alternative asset) before locking the Car B scene.
  - Configure `DriverDoor`, `DriverSeat`, `DriverExit`, `WHEEL_GRIP_L/R`, and `driver_seat_eye_height/forward` calibrated for Car B so `B-1`/`B-12`/Wheel IK work cleanly without clipping.
  - Gate Car B ignition/entry with `"car_b_key"` requirement (initially locked in Stage 2).
- **Explicit Exclusions:** Do not connect the house puzzle key pickup yet (Stage 5/6) and do not build the final chase/escape sequence yet (Stage 8).
- **Acceptance Criteria:** Car B sits cleanly near the yard area on `PhysicsFloor`, shows locked/key-needed status when tested without key, and passes seated camera clearance + wheel IK checks when unlocked in debug test.
- **Required Tests:** Headless clearance raycasts, wheel IK distance check, enter/exit cycle on Car B, and D3D12 visual render of Car B cockpit.
- **Expected Deliverables:** Functional `Car B` scene placed in the world and verified independently of `Car A`.

---

### STAGE 3 — Forest Prologue and Car Crash

#### `ENV-1` — Forest Road Corridor, Roadside 3D Obstacles & Horror Pacing (`B-4`)
- **Status:** `DONE` *(Completed & verified 2026-12-08)*

#### `ENV-1A` — Forest Tree Asset Selection and Visual Style Matching
- **Status:** `DONE` *(Completed & verified 2026-12-08: inspected all 6 GLBs in `res://assets/trees/`, extracted & trunk-centered 7 lightweight normalized `ArrayMesh`es in `assets/trees/optimized/` — 3 hero spruce/pines from `low-_poly_pine_trees.glb` [2 160–3 440 tris], 3 understory pines from `pine_trees_pack__ps1_low_poly.glb` [99–154 tris], 1 `Dead pine` from `gravel_rally...glb` [1 872 tris] — tuned nighttime `ALPHA_SCISSOR`/matte bark materials to match `UncannyForest`; `scripts/forest_corridor.gd` batches 320 pines + 42 dead pines across 7 `MultiMeshInstance3D`s with 408 Jolt-compliant colliders; D3D12 ~60.4 FPS + BEFORE/AFTER visual comparison + headless suite passed with 0 errors)*
- **Purpose:** Make the night forest drive and walk feel like survival horror: add real 3D roadside trees/barriers/crash-target obstacle along the road (without breaking `uncanny_forest.glb` skybox backdrop), improve `Road` look, and fix `B-4` player debug walk/run speed (`12 / 28 m/s`) + mouse-wheel speed cheat.
- **Dependencies:** `DRV-1`.
- **Files / Systems Affected:** `scenes/forest_environment.tscn`, `scripts/player.gd` (speed constants + disabling debug mouse-wheel mutation), `assets/materials/mat_forest_road.tres`, optional reuse of `scripts/forest_generator.gd` logic or dedicated road-corridor trees.
- **Implementation Scope:**
  - Adjust `walk_speed` (~`3.2 m/s`) and `run_speed` (~`5.8 m/s`) in `player.gd` and remove/gate the mouse-wheel speed modifier.
  - Place real low-poly 3D trees/props with colliders flanking the road corridor and a crash-site roadside tree/obstacle zone aligned cleanly with the abandoned house access path.
  - Keep `AbandonedHouse` (`LEGACY`) untouched in position/geometry unless road-side alignment only adjusts path terrain/markers outside the house.
- **Explicit Exclusions:** Do not alter the legacy procedural house (`B-2`/`B-3`); no monster AI; no flashlight yet (`POL-1` or Stage 5).
- **Acceptance Criteria:** Player walks/runs at believable horror speed; trees line the road with proper collision (neither car nor player passes through trunks); road surface visually integrates with night lighting.
- **Required Tests:** Physics collision probe against roadside trees + walk/run speed verification + D3D12 visual check along road.
- **Expected Deliverables:** Playable atmospheric forest road corridor and horror movement pacing.

#### `PROLOGUE-1` — Prologue Start State & Forest Drive Beat
- **Status:** `DONE` *(Completed & verified 2026-12-09: `scripts/prologue_controller.gd` starts F5 inside healthy Car A at `PrologueCarSpawn` `(-1.0, 0.0, 48.0)` via `Player.enter_vehicle_immediate()` & `VehicleInteraction.set_initial_seated_vehicle()` with `B-1`, `B-12`, `H-2`, and `0.000 m` wheel IK active; `BlackFadeRect` fades `1.0 -> 0.0` smoothly, subtitle shows cleanly, driving unlocks reliably at `0.9 s`, and `PrologueIncidentTrigger` `(-1.0, 1.0, -24.0)` fires `incident_trigger_reached(vehicle)` strictly once for Car A without wrecking/stopping; headless suite + D3D12 visual inspection + reload/exit/re-entry tests passed with 0 errors)*
- **Purpose:** Start the game seated inside **Car A** driving down the dark forest road (`Prologue` of V2), with fade-in from black, minimal subtitle/monologue text (`"Kamol"` / driver internal thought), and a trigger zone ahead for the roadside silhouette incident.
- **Dependencies:** `CAR-2`, `ENV-1`.
- **Files / Systems Affected:** `scenes/forest_environment.tscn`, `scripts/player.gd` (optional start-in-vehicle helper), `scripts/broken_car.gd`, new `scripts/prologue_controller.gd` (or scene script) + lightweight subtitle/fade `CanvasLayer`.
- **Implementation Scope:**
  - Spawn player seated in Car A at the start of the road (preserving `VehicleInteraction` state consistency so `E` exit works normally once crashed).
  - Add brief radio/subtitle UI prompt and road progress trigger (`Area3D`) before the crash zone (blocking premature exit during the brief intro drive or guiding player down the road).
- **Explicit Exclusions:** Do not execute the crash physics/cutscene yet (`CRASH-1`); no audio files yet (`AUD-1`).
- **Acceptance Criteria:** Game launches cleanly in Car A driver seat with hands on wheel (`B-1`/`B-12`/IK verified), player drives forward along the lit road, and reaches the silhouette trigger cleanly.
- **Required Tests:** Headless startup -> seated state verification -> drive forward to `Area3D` trigger -> D3D12 screenshot of prologue start.
- **Expected Deliverables:** Playable Prologue driving opening.

#### `PROLOGUE-AUTO-1` — Automatic Cinematic Forest Driving (Car A Prologue)
- **Status:** `DONE` *(Completed & verified 2026-12-09: `scripts/prologue_controller.gd` enables `automatic_prologue_driving = true` by default; Car A follows `auto_road_waypoints` along `x = -1.0` at `8.2 m/s` via `DriveableVehicle.set_scripted_control()` while ignoring `W`/`S`/`A`/`D`/`Space`/`E`, preserving D3D12 seated mouse look `[-90°..+90°]` + pitch `-30.5°`, `B-1`/`B-12`/`H-2`/`0.000 m` wheel IK, cleanly handing exclusive control to `CRASH-1` on trigger, staying off permanently in `POST_CRASH`, and keeping manual driving fallback when `automatic_prologue_driving = false`; 17-point headless suite `TEST_EXIT=0`, dev toggle `DEV_EXIT=0`, and D3D12 visual suite `VIS_EXIT=0` passed)*
- **Purpose:** Drive **Car A** automatically along the dark forest road during the opening prologue while letting the player freely look around the cockpit (`±90°`) until `PrologueIncidentTrigger` hands control to `CRASH-1`.
- **Dependencies:** `PROLOGUE-1`, `CRASH-1`.
- **Files / Systems Affected:** `scripts/prologue_controller.gd`, `scripts/player.gd` (YXZ seated pitch fix).
- **Acceptance Criteria:** Car A drives automatically with zero player input, ignores `W`/`S`/`A`/`D`/`Space`/`E`, keeps mouse look + hands IK + body visibility intact, hands exclusive control to `CRASH-1` without collision/teleport bugs, and leaves auto-driving off permanently after `POST_CRASH`.

#### `CRASH-1` — Silhouette Incident & Scripted Car Crash Sequence
- **Status:** `DONE` *(Completed & verified 2026-12-09)*

#### `CRASH-1A` — Cinematic Silhouette and Crash Polish
- **Status:** `DONE` *(Completed & verified 2026-12-09: `scripts/prologue_controller.gd` (`805` lines) stages `void_walker_otherworldly_energy_wraith.glb` at `(-1.15, 0.0, -23.5)`, preserves texture detail via `silhouette_tint = Color(0.72, 0.75, 0.84)` + cold moonlight rim (`rim_enabled = true`, `SilhouetteRimLight`), attaches dynamic non-shadow `PrologueBeamL/R` `SpotLight3D` high-beams synced with `CAR-2` wreck state, refines `INCIDENT` (`1.15 s` close braking) -> visible figure pass during rightward `LOSS_OF_CONTROL` swerve (`(1.55, 0.0, -27.2)` + lateral roll) -> exponential `IMPACT` jolt (`0.50 s`, `obs_dist = 2.99 m`) -> `BLACKOUT` (`0.22 s`) -> groggy `AWAKENING` (`1.80 s`) -> `POST_CRASH`; 17-point headless suite `TEST_EXIT=0` & 5 D3D12 visual captures `VIS_EXIT=0` passed)*
- **Purpose:** Improve Void Walker visibility in headlights, full-body silhouette readability, swerve framing, impact feedback, and awakening pacing without rebuilding `CRASH-1` or `PROLOGUE-AUTO-1`.
- **Dependencies:** `CRASH-1`, `PROLOGUE-AUTO-1`.
- **Files / Systems Affected:** `scripts/prologue_controller.gd`.
- **Purpose:** Trigger the V2 Prologue climax: a brief human-like silhouette appears in Car A's headlights, steering swerves/brakes into a roadside tree/ditch, screen shakes & fades to black, and the player wakes up inside wrecked/disabled Car A (`Scene 1: Halokatdan keyin`).
- **Dependencies:** `PROLOGUE-1`, `CAR-2`.
- **Files / Systems Affected:** `scripts/broken_car.gd`, `scripts/player.gd` (camera shake/fade hook), `scripts/prologue_controller.gd`, `scenes/forest_environment.tscn`.
- **Implementation Scope:**
  - Spawn/animate temporary silhouette prop in headlight cone -> lock driving input briefly -> scripted swerve & impact -> camera shake + screen fade-to-black -> place Car A at wrecked crash pose with `set_wrecked(true)` -> fade back in with player slumped/waking in driver seat, able to press `E` to exit Car A and see the distant lit abandoned house porch.
- **Explicit Exclusions:** No ragdoll/soft-body car deformation; no audio streams yet; no house entry (`Stage 4`).
- **Acceptance Criteria:** Triggering the incident completes the crash smoothly without physics tunneling or broken `VehicleInteraction` state; player exits wrecked Car A normally, Car A can no longer be driven, and the distant house light is visible across the trees.
- **Required Tests:** End-to-end automated trigger test -> wake up -> `E` exit Car A -> confirm `can_drive() == false` -> confirm on-foot controls restored; D3D12 visual verification of crash/wake-up framing.
- **Expected Deliverables:** Complete playable Prologue -> Scene 1 crash transition.

---

### STAGE 4 — Import and Integrate Replacement 3D Abandoned House

> **HOUSE FREEZE NOTICE:** Existing `scenes/abandoned_house.tscn` + `scripts/abandoned_house.gd` remains **`LEGACY — PENDING REPLACEMENT`** until `HOUSE-2` swaps it upon explicit approval. `HOUSE-1` (`2026-12-11`, `HOUSE_ASSET_AUDIT.md`) inspected all 22 downloaded `.glb` files in `assets/houses/` and established the verified hybrid asset selection + 9-area single-storey blueprint.

#### `HOUSE-1` — Import & Inspect Replacement 3D House Model
- **Status:** `DONE` *(Verified 2026-12-11 — all 22 `.glb` files in `res://assets/houses/` audited; see `HOUSE_ASSET_AUDIT.md`)*
- **Purpose:** Inspect all downloaded house/interior GLB models for mesh hierarchy, polygon budget, scale, materials, licensing, doorway clearances vs. player capsule (`radius 0.35 m`, `height 1.8 m`), door separability, and modular compatibility.
- **Dependencies:** Replacement 3D house assets provided by developer.
- **Files / Systems Affected:** `res://assets/houses/*.glb` (read-only), `HOUSE_ASSET_AUDIT.md`, `ARCHITECTURE.md`, `HANDOFF.md`, `ROADMAP_V2.md`.
- **Implementation Scope:**
  - Verified **Primary Recommendation (100% CC-BY-4.0 Hybrid):** `modular_kit_horror_house_104_pieces.glb` (`15.0x` scale -> `2.54 m` square grid, `22,464` tris, `1` shared material, `1.03–1.22 × 2.28–2.37 m` separate door leaves) + `closet_dusty_for_a_horror_game.glb` (`0.85x`, stealth closets) + curated props from `low-poly_furnished_abandoned_house.glb` (`1.0x`) & `retro__psx-like_spooky_house_pieces.glb` (`0.55x`) & `damaged_old_stylized_chair.glb` (`1.0x`).
  - Documented 9-area single-storey loopable blueprint (`Front Porch -> Foyer -> Living Room -> Main Hallway -> Kitchen -> Pantry -> West Corridor -> Study -> Rear Mudroom & Back Porch`) and rejected unsuitable/NC/IP/high-poly candidates (`cursed_porcelain_doll` `1.96M` tris, `american_vintage_house` `CC-BY-NC-4.0`, DVloper Granny models, `cannibals_kitchen`, `waiting_room`, etc.).
- **Explicit Exclusions:** Legacy house not deleted; `forest_environment.tscn` and gameplay scripts unmodified.
- **Acceptance Criteria:** Met — GLTF metadata, Godot headless geometry/pivot probes, and 26 D3D12 preview renders completed with zero import errors.
- **Required Tests:** GLTF JSON inspection + headless probes + D3D12 visual inspection (all passed).
- **Expected Deliverables:** `HOUSE_ASSET_AUDIT.md` + updated `ARCHITECTURE.md`, `HANDOFF.md`, `ROADMAP_V2.md`.

#### `HOUSE-2` — Replace Legacy House Scene, Collision, Yard & Lighting
- **Status:** `DONE` *(Built & integrated 2026-12-11; re-evaluated & marked `DONE` 2026-12-12 after `CAR-3` resolved physical `Car B` yard placement onto `HouseYardCarBPad` with verified `4.05 m` tree clearance, crash->CarB->porch walking route, and all 9 interior room connectivity checks passing cleanly alongside `D3D12` exterior/porch visibility renders)*
- **Purpose:** Extract clean `.res` kit pieces & curated props from the selected `HOUSE-1` GLBs (preserving source GLBs, fixing `metallic = 0.0` on wood atlas), assemble the 9-area replacement house scene with accurate static collisions, swap `AbandonedHouse` in `forest_environment.tscn` after approval, connect the yard/porch path to **Car B**, and set up interior/porch lighting.
- **Dependencies:** `HOUSE-1`, `CAR-3`.
- **Files / Systems Affected:** New `scenes/<new_house>.tscn` (or replacing `scenes/abandoned_house.tscn` after approval), `scenes/forest_environment.tscn`, legacy `scripts/abandoned_house.gd` retired/removed only on explicit approval.
- **Implementation Scope:**
  - Align house floor elevation cleanly with `PhysicsFloor` (`y = 0.0`), verify doorway walkability with player capsule (`0.70 m` width), add yard porch light (visible from Scene 1 crash site) and moody interior lights.
  - Ensure `Car B` sits naturally in the house yard without overlapping porch/fence colliders.
- **Explicit Exclusions:** Do not add puzzle logic or Soya AI yet (`Stage 6`/`7`).
- **Acceptance Criteria:** Player walks smoothly from road/Car B onto the porch, through the front door, and through every intended interior room with zero invisible blockers or floor fall-throughs.
- **Required Tests:** Capsule walk-through / raycast connectivity verification across all house doorways + D3D12 exterior and interior renders.
- **Expected Deliverables:** Walkable replacement house integrated into `forest_environment.tscn`.

#### `HOUSE-3` — Interactive House Doors & Hiding Spots Setup
- **Status:** `PARTIAL` *(Split into **`HOUSE-3A` (`DONE`)** interactive doors + **`HOUSE-3B` (`TODO`)** hiding spots)*
- **Sub-task `HOUSE-3A` — Interactive House Doors:** `DONE` *(Completed & verified 2026-12-12: created reusable `scripts/house_door.gd` (`268` lines, `class_name HouseDoor`) wired onto all **`11`** hinged `Door_*` nodes in `scenes/abandoned_house_v2.tscn` (`Door_Front`, `Door_BackExit`, `Door_Study_Mudroom`, `Door_Hall_Pantry`, `Door_Living_WestCorr`, `Door_WestCorr_Study`, `Door_Kitchen_Pantry` closed at start; `Door_Foyer_Living`, `Door_Hall_WestCorr`, `Door_Hall_Kitchen`, `Door_Pantry_Mudroom` open at start; `Arch_Foyer_Hall` and `Arch_Hall_Mudroom` remain open wall arches; corrected prior `HOUSE_LAYOUT_V2.md` "9 hinged" prose discrepancy). Builds idempotent runtime `DoorLeafBody` (`StaticBody3D`) + child `DoorInteractable` (`Interactable` / `"door"` hand animation / `contact_delay = 0.28 s`), Uzbek prompts `"E - Eshikni ochish"` / `"E - Eshikni yopish"`, two-sided `E` operation via `INT-1` without Car A/Car B conflicts, H-2 restore, sweep obstruction refusal, and live closing anti-crush reversal. Verified in headless suite `test_house_3a_headless.gd` (`PASSED=97 FAILED=0`) and D3D12 visual captures `house3a_01`..`06` (`HOUSE3A_VIS_EXIT=0`))*
- **Sub-task `HOUSE-3B` — Hiding Spots Setup:** `TODO` *(`Closet_Living`, `Closet_Pantry`, `Closet_Study` with separate `DoorHingeL/R` & anchors preserved in `abandoned_house_v2.tscn`)*
- **Purpose:** Wire physical open/close interaction on house doors (front door / interior doors discovered in `HOUSE-1` -> **`HOUSE-3A DONE`**) and designate valid hiding spot anchors (closets/cupboards) based on actual house geometry (**`HOUSE-3B TODO`**).
- **Dependencies:** `HOUSE-2`, `INT-1`.
- **Files / Systems Affected:** `scripts/house_door.gd` (**done**), `scenes/abandoned_house_v2.tscn` (`Doors/` **done**, `HidingClosets/` **preserved for `HOUSE-3B`**), future `scripts/hiding_spot.gd` (`HOUSE-3B`).
- **Implementation Scope:**
  - Implement hinged door open/close using `E` + `InteractionManager` `"door"` hand animation (**`HOUSE-3A DONE`**).
  - Add hiding zone triggers/camera-or-crouch anchors suited to the 3 inspected closets (**`HOUSE-3B TODO`**).
- **Explicit Exclusions:** Monster line-of-sight/stealth evaluation is added in `AI-2`; no puzzles yet.
- **Acceptance Criteria:** Doors open/close cleanly without trapping the player capsule (**verified `HOUSE-3A`**); hiding spots allow entering/exiting concealment smoothly (`HOUSE-3B`).
- **Required Tests:** Door collision toggle + obstruction/anti-crush + two-sided `E` (**verified `HOUSE-3A`**); enter/exit hiding spot test (`HOUSE-3B`).
- **Expected Deliverables:** Functional interactive house doors (**`HOUSE-3A`**) and hiding spot anchors (**`HOUSE-3B`**).

---

### STAGE 5 — Interaction, Inventory, and Key Systems

#### `INT-1` — Generic Contextual `E` Interaction & Minimal HUD Prompts
- **Status:** `DONE` *(Completed & verified 2026-12-09: created `scripts/interactable.gd` (`91` lines) and `scripts/interaction_manager.gd` (`315` lines) wired into `scenes/player.tscn` with camera-forward `2.5 m` `RayCast3D`, solid-wall blocking, `InteractionHudLayer` (`layer = 12`) center crosshair & `+24 px` center-below prompt pill, `Player` animation integration (`play_interaction_animation()` / `H-2` restore), and strict `VehicleInteraction.has_interaction_priority()` yielding when seated/near car/in prologue; verified with isolated `scenes/test_interaction.tscn` across 17 headless checks `TEST_EXIT=0` + 4 D3D12 multi-res `1920×1080` & `1280×720` visual captures `VIS_EXIT=0`)*
- **Purpose:** Build a lightweight raycast/proximity interaction manager so `E` works cleanly across notes, doors, switches, fuse, box, and vehicles without conflicting with `VehicleInteraction`.
- **Dependencies:** `DOC-2` *(can be built independently of Stage 4 and tested on simple markers/Car B).*
- **Files / Systems Affected:** New `scripts/interaction_manager.gd` + `scripts/interactable.gd` (or signal interface), `scripts/player.gd` (disable standalone demo `E`/`F`/`R` triggers or route cleanly through `external_interaction_locked`), `scenes/player.tscn`, minimal HUD `CanvasLayer`.
- **Implementation Scope:**
  - Add camera-forward `RayCast3D` (e.g. `2.2–2.5 m`) checking `"interactables"` while `not player.is_in_vehicle()` and `VehicleInteraction` is not busy/in-range.
  - Display subtle center crosshair dot + contextual hint (`"E — Tekshirish"`, `"E — Olish"`, etc.) and trigger `player.play_grab_animation()` / `play_reach_animation()` / `play_door_animation()` synchronized with `H-2` visibility.
- **Explicit Exclusions:** Do not break `VehicleInteraction`'s priority when near Car A/Car B; no full inventory UI grid.
- **Acceptance Criteria:** Looking at an interactable displays its prompt and triggers the callback + hand animation once per press; looking away hides prompt; Car A/Car B `E` enter/exit continues working with zero double-triggers.
- **Required Tests:** Headless raycast prompt test + car vs. object interaction priority test + `H-2` visibility check after interaction.
- **Expected Deliverables:** Reusable `E` interaction system and minimal crosshair/prompt HUD.

#### `INV-1` — Minimal V2 Key-Item Inventory & Task Notifications
- **Status:** `DONE` *(Completed & verified 2026-12-11: created `scripts/player_inventory.gd` (`235` lines) & `scripts/pickup_item.gd` (`69` lines) wired into `scenes/player.tscn` with unique `"fuse"`/`"car_b_key"` API, `has_read_letter` progression flag, top-center `NotificationHudLayer` (`layer = 14`, suppressed during auto-prologue/crash, readable at `1920×1080` & `1280×720`), `DriveableVehicle.try_unlock_with_inventory()` (`scripts/vehicle_base.gd`, `596` lines), and `VehicleInteraction` `"Kalit kerak"` unlock contract (`scripts/vehicle_interaction.gd`, `403` lines); verified in isolated `scenes/test_inventory.tscn` + `scenes/forest_environment.tscn` across 21 headless checks `TEST_EXIT=0` + 5 D3D12 visual screenshots `VIS_EXIT=0`)*
- **Purpose:** Track essential V2 quest items (**fuse**, **Car B key**) and simple progression flags, showing short non-intrusive pickup/status notices (`"Sug'urta olindi"`, `"Mashina kaliti topildi"`, `"Kalit kerak"`).
- **Dependencies:** `INT-1`.
- **Files / Systems Affected:** New `scripts/player_inventory.gd` (on `Player` or lightweight state node), HUD notification label, `scripts/vehicle_interaction.gd` / `Car B` unlock check (`CAR-1`/`CAR-3`).
- **Implementation Scope:**
  - Simple dictionary/set state (`has_item("fuse")`, `add_item(...)`, `consume_item(...)`, `has_read_letter`, etc.).
  - Wire Car B's `try_unlock()` to check `has_item("car_b_key")` cleanly.
- **Explicit Exclusions:** No drag-and-drop grid inventory, weapon slots, or crafting; no checkpoint disk serialization yet (`SAVE-1`).
- **Acceptance Criteria:** Picking up an item adds it once (cannot duplicate), displays toast text, and unlocks gated interactions (electrical panel / Car B).
- **Required Tests:** Headless item add/consume/duplicate-prevention check + Car B locked vs. unlocked with key test.
- **Expected Deliverables:** Minimal inventory and item-notification HUD.

#### `LORE-1` — Readable Notes, Yard Letter & Objective Hints
- **Status:** `TODO`
- **Purpose:** Implement readable paper notes (starting with Rahim's yard/porch letter explaining the locked metal box in the study, plus V2 notebook/clue notes) and a brief current-objective reminder UI.
- **Dependencies:** `INT-1`.
- **Files / Systems Affected:** New `scripts/note_reader_ui.gd` (modal text overlay pausing movement/look while reading, closed with `E`/`Esc`), `scripts/player.gd` (controls lock during reading), `scenes/` / interactable note nodes.
- **Implementation Scope:**
  - Clean readable parchment/text overlay for Uzbek V2 narrative texts + short objective tracker line (e.g., *"Uy ichidan mashina kalitini toping"*).
  - Yard letter & Car B check can be placed near porch/yard once `HOUSE-2` is ready (or tested standalone earlier).
- **Explicit Exclusions:** No voice acting (`AUD-1`); no complex multi-tab diary UI.
- **Acceptance Criteria:** Pressing `E` on a note locks player look/walk, displays text cleanly, and restores control on close without breaking `H-2` hands or mouse capture.
- **Required Tests:** Open/close note state machine test confirming mouse capture & movement restoration.
- **Expected Deliverables:** Reusable note reader UI and objective line HUD.

---

### STAGE 6 — House Puzzles and Exploration

> **Dependency Gate:** Placement and room anchors depend on `HOUSE-2`/`HOUSE-3` (new imported 3D house).

#### `PUZ-1` — Kitchen Fuse Pickup & Corridor Electrical Panel Puzzle
- **Status:** `BLOCKED` *(Depends on `HOUSE-2`/`HOUSE-3`, `INV-1`)*
- **Purpose:** Implement V2 Puzzle 1: find the spare fuse (`sug'urta`) in the kitchen area, place it into the corridor electrical panel (`taqsimlagich qutisi`), restore power to study access/lights, and trigger the Scene 3–4 story progression beat.
- **Dependencies:** `HOUSE-3`, `INV-1`, `LORE-1`.
- **Files / Systems Affected:** New `scripts/electrical_panel.gd`, `scripts/pickup_item.gd`, new house scene lights/study door lock.
- **Implementation Scope:**
  - Fuse pickup item with note (`"Tokni ehtiyotkorlik bilan yoq"`).
  - Panel interaction: without fuse -> `"Sug'urta yetishmayapti"`; with fuse -> consumes fuse, switches corridor/study lights on, unlocks study path, and emits signal for `AI-1` first Soya encounter.
- **Explicit Exclusions:** Only 1 fuse per V2 scenario (not V1's 3-fuse system).
- **Acceptance Criteria:** Puzzle solves cleanly in sequence with clear HUD/lighting feedback and zero softlock.
- **Required Tests:** Headless state test (panel before fuse -> pickup fuse -> install fuse -> study unlocked + lights active).
- **Expected Deliverables:** Working Puzzle 1 gameplay loop.

#### `PUZ-2` — Three-Clue Discovery & `274` Metal Box Puzzle (Car B Key)
- **Status:** `BLOCKED` *(Depends on `HOUSE-2`, `PUZ-1`, `LORE-1`)*
- **Purpose:** Implement V2 Puzzle 2: place 3 readable visual/note clues in explored rooms (`Daraxt = 2`, `Oy = 7`, `Ko'z = 4`), Rahim's notebook hint (`"Daraxt, oy va ko'z"`), and an interactive 3-digit lock UI (`274`) on the study's metal box holding **Car B's key**.
- **Dependencies:** `HOUSE-2`, `PUZ-1`, `INV-1`, `LORE-1`.
- **Files / Systems Affected:** New `scripts/metal_box_puzzle.gd` + compact 3-digit code UI `CanvasLayer`, clue props/decals, `car_b_key` item + final note.
- **Implementation Scope:**
  - Interactive 3-dial/button code UI (`0–9` per slot), locking player controls while open, checking `2-7-4`.
  - On unlock: animate lid opening, grant `car_b_key` (`INV-1`), and emit key-acquired signal to trigger Stage 7/8 final chase escalation.
- **Explicit Exclusions:** No arbitrary unhinted guessing; no V1 basement/Moon-Tree-Eye stone altar.
- **Acceptance Criteria:** Clues are readable in house rooms; entering wrong code gives clear feedback; entering `274` opens box, grants Car B key, and never softlocks.
- **Required Tests:** Wrong-code rejection + `274` acceptance + key acquisition + Car B unlock chain test.
- **Expected Deliverables:** Complete Puzzle 2 + Car B key acquisition.

---

### STAGE 7 — Monster AI, Hiding, and Chase

> **Dependency Gate:** Navigation mesh, sightlines, and hiding spots depend on `HOUSE-2`/`HOUSE-3`.

#### `NAV-1` — House & Yard NavigationMesh Setup
- **Status:** `BLOCKED` *(Depends on `HOUSE-2`/`HOUSE-3`)*
- **Purpose:** Add `NavigationRegion3D` covering the new house interior rooms, porch, and yard chase corridor so **Soya** navigates cleanly through doorways without getting stuck on furniture/walls.
- **Dependencies:** `HOUSE-2`, `HOUSE-3`.
- **Files / Systems Affected:** New house `.tscn`, `scenes/forest_environment.tscn`.
- **Implementation Scope:** Configure agent radius/height matching Soya proportions, bake/verify walkable regions, and exclude solid furniture colliders while supporting openable doorways (`NavigationLink3D` or dynamic obstacle/door handling).
- **Explicit Exclusions:** No enemy AI logic yet (`AI-1`).
- **Acceptance Criteria:** Test `NavigationAgent3D` computes valid paths between corridor, study, kitchen, porch, and Car B yard.
- **Required Tests:** Headless path query test across all key room pairs -> yard.
- **Expected Deliverables:** Verified navigation mesh for house and yard.

#### `AI-1` — Soya Monster Asset & 5-State Behavior (`Patrol -> Investigate -> Chase -> Search -> Return`)
- **Status:** `BLOCKED` *(Depends on `NAV-1`)*
- **Purpose:** Integrate the **Soya** creature 3D model/animations and implement its fair, non-combat survival horror AI state machine (`PATROL`, `INVESTIGATE`, `CHASE`, `SEARCH`, `RETURN`), plus scripted Scene 4 awakening and Scene 6–7 chase escalation.
- **Dependencies:** `NAV-1`, `PUZ-1`, `PUZ-2`.
- **Files / Systems Affected:** New `scenes/soya_monster.tscn`, `scripts/soya_ai.gd`, `scripts/game_director.gd`.
- **Implementation Scope:**
  - Implement `NavigationAgent3D` steering, line-of-sight `RayCast3D` vision cone, patrol waypoints, investigation timer, chase speed (tunable so player can escape with sprinting/hiding), search timeout, and return to patrol.
  - Ensure Soya never permanently camps or blocks the only exit (`THE_LAST_NIGHT_SENARIY_V2_ANTIGRAVITY.md` §4 Scene 6 rule).
- **Explicit Exclusions:** No player weapons/combat; no unfair instant teleport kills.
- **Acceptance Criteria:** Soya transitions predictably across all 5 states, pauses/searches when losing sight, and keeps escape exits navigable.
- **Required Tests:** Headless AI state transition test (`PATROL -> CHASE -> SEARCH -> RETURN`) + catch-range check.
- **Expected Deliverables:** Working Soya enemy entity and director hooks.

#### `AI-2` — Stealth Detection, Noise & Hiding Spot Integration
- **Status:** `BLOCKED` *(Depends on `HOUSE-3`, `AI-1`)*
- **Purpose:** Connect player sprinting/door noise and `HOUSE-3` hiding spots to Soya's hearing/sight checks, including Scene 4 first-hide tutorial prompt (`"Ko'rinmaydigan joyga yashirin. Shovqin qilma"`).
- **Dependencies:** `HOUSE-3`, `AI-1`.
- **Files / Systems Affected:** `scripts/player.gd` (read-only noise emission/stealth state), `scripts/hiding_spot.gd`, `scripts/soya_ai.gd`.
- **Implementation Scope:**
  - Normal walking produces low noise; running/slamming doors alerts nearby Soya (`INVESTIGATE`).
  - When hidden out of Soya's direct sight, Soya searches briefly and leaves instead of auto-detecting through walls.
- **Explicit Exclusions:** No crouch-vent crawling unless new house geometry requires it.
- **Acceptance Criteria:** Hiding before Soya sees entry saves the player reliably; running near Soya triggers investigation/chase.
- **Required Tests:** Stealth detection matrix (hidden unseen vs. spotted while hiding vs. sprint noise radius).
- **Expected Deliverables:** Fair stealth & hiding gameplay.

#### `SAVE-1` — Three-Checkpoint System & Catch / Game-Over Loop
- **Status:** `BLOCKED` *(Depends on `AI-1`, `CRASH-1`, `PUZ-1`, `PUZ-2`)*
- **Purpose:** Implement V2's 3 minimal checkpoints — (1) after car crash, (2) after fuse installed, (3) after metal box unlocked — and catch/fade-to-black retry screen when Soya catches the player.
- **Dependencies:** `CRASH-1`, `PUZ-1`, `PUZ-2`, `AI-1`.
- **Files / Systems Affected:** New `scripts/checkpoint_manager.gd`, game-over overlay `CanvasLayer`.
- **Implementation Scope:** Store state snapshot (player transform, inventory items, puzzle states, Soya patrol reset) in memory (and optional lightweight JSON save if needed) and restore cleanly on retry without stale `_controls_locked` or `_in_vehicle` bugs.
- **Explicit Exclusions:** No manual save-anywhere slots.
- **Acceptance Criteria:** Being caught shows game-over prompt and reloads the latest checkpoint cleanly with accurate puzzle/inventory state.
- **Required Tests:** Automated catch -> restore test at all 3 checkpoints.
- **Expected Deliverables:** Complete checkpoint & retry loop.

---

### STAGE 8 — Final Escape and Ending

#### `ESC-1` — Yard Pursuit & Automatic Car B Key Ignition Start
- **Status:** `BLOCKED` *(Depends on `CAR-3`, `PUZ-2`, `AI-1`)*
- **Purpose:** Connect **Car B** in the yard to `"car_b_key"`: player sprints out of the house while Soya pursues, presses `E` to enter Car B with existing door/handle/body animations, closes the door, grips the steering wheel, and starts Car B's automatic cinematic departure (no manual driving input or premature exit; mouse look `±90°` remains active; yard route determined only after `HOUSE-1`/`HOUSE-2` geometry is inspected).
- **Dependencies:** `CAR-3`, `PUZ-2`, `AI-1`.
- **Files / Systems Affected:** `scripts/escape_car.gd`, `scripts/vehicle_interaction.gd`, `scripts/soya_ai.gd`, `scripts/game_director.gd`.
- **Implementation Scope:** Unlock Car B entry/ignition using `"car_b_key"`, play brief ignition sputter -> engine active state, hand vehicle control to `DriveableVehicle.set_scripted_control()` automatic yard-to-road escape path, and disable Soya catch once departure starts.
- **Explicit Exclusions:** No manual steering/acceleration/braking by player; no multi-ending branch; do not invent yard geometry before `HOUSE-1`/`HOUSE-2`.
- **Acceptance Criteria:** Entering Car B with key closes door, places hands on wheel, blocks manual drive/premature exit while preserving `±90°` look, and safely starts automatic departure.
- **Required Tests:** End-to-end key -> Car B enter -> ignition -> automatic escape departure probe.
- **Expected Deliverables:** Climactic automatic Car B escape start.

#### `ESC-2` — Automatic Forest Escape Drive, Epilogue & Credits
- **Status:** `BLOCKED` *(Depends on `ESC-1`, `HOUSE-2`)*
- **Purpose:** Drive **Car B** automatically along the safe main forest road route away from the crash location using `DriveableVehicle.set_scripted_control()` (preserving seated body, wheel IK, and `±90°` mouse look while blocking manual driving/exit), then after ~2–3 seconds of forest-road driving fade smoothly to black, display **`"THE LAST NIGHT — THE END"`**, and transition to credits.
- **Dependencies:** `ESC-1`, `HOUSE-2`.
- **Files / Systems Affected:** `scripts/escape_car.gd`, `scenes/forest_environment.tscn`, new `scripts/epilogue_ui.gd`.
- **Implementation Scope:** Safe yard-to-main-road waypoint transition (no visible teleportation), ~2–3 s forest-road automatic drive away from crash site, smooth fade-to-black, `"THE LAST NIGHT — THE END"` title card, and credits overlay with Restart/Quit.
- **Explicit Exclusions:** No manual driving or open-world post-credits free roam; do not invent route waypoints until `HOUSE-2` places the replacement house & yard.
- **Acceptance Criteria:** Full escape drives smoothly on road ~2–3 s, fades cleanly to black, shows `"THE LAST NIGHT — THE END"`, and opens credits with working Restart/Exit buttons.
- **Required Tests:** Full escape automatic route -> 2–3 s forest drive -> fade -> title/credits probe + GPU visual inspection.
- **Expected Deliverables:** Playable beginning-to-end automatic Car B ending & credits.

---

### STAGE 9 — Audio, Visual Polish, QA, and Diploma Deliverables

#### `AUD-1` — Audio Assets & 3D Spatial Soundscape
- **Status:** `TODO` *(Currently `0` audio files exist in project)*
- **Purpose:** Source/import `.ogg`/`.wav` sound effects and wire `EngineAudio`, `RadioAudio`, night forest wind, crash impact, footsteps, doors, electrical buzz, puzzle box clicks, Soya breathing/footsteps, and escape ambience.
- **Dependencies:** `PROLOGUE-1`, `HOUSE-2`, `AI-1` (can integrate per-system as assets arrive).
- **Files / Systems Affected:** `assets/audio/*` (new), `scripts/broken_car.gd`, `scripts/escape_car.gd`, `scripts/player.gd`, `scripts/soya_ai.gd`, new house/UI audio players.
- **Implementation Scope:** Populate `AudioStreamPlayer3D` / `AudioStreamPlayer` buses with spatial attenuation (`B-5` resolution) and subtle audio cues instead of cheap loud jumpscares.
- **Explicit Exclusions:** No copyrighted unattributed audio.
- **Acceptance Criteria:** Zero `null` active audio streams on shipped triggers; balanced master/SFX/ambience mix.
- **Required Tests:** Audio resource load check + playback trigger verification during playtest.
- **Expected Deliverables:** Complete spatial horror soundscape (`B-5` resolved).

#### `POL-1` — Flashlight, Crouch, Pause Menu & Visual Consistency Pass
- **Status:** `TODO`
- **Purpose:** Wire the unused `InputMap` actions (`flashlight` `F`, `crouch` `Ctrl`, `pause` `Esc`), refine material consistency (`B-7`, emissive McLaren materials, optional `fp_hands` wrist cuff polish / seated leg placement), and perform `DOC-3` hygiene cleanup.
- **Dependencies:** `DRV-1`, `INT-1` *(final pass after Stage 8)*.
- **Files / Systems Affected:** `scripts/player.gd`, `scenes/player.tscn`, new pause menu UI, `assets/models/mclaren_mp4_rigged.glb` material overrides (runtime or scene), `DOC-3` cleanup targets.
- **Implementation Scope:**
  - Add handheld/body `SpotLight3D` toggled by `flashlight` (`F`) (removing conflict with demo door animation key).
  - Add optional `crouch` (`Ctrl`) capsule/camera lowering for stealth feel.
  - Add `pause` (`Esc`) menu (Resume / Restart Checkpoint / Sensitivity / Quit).
  - Tone down emissive glow on McLaren materials (`B-7`) to match dark night lighting.
- **Explicit Exclusions:** No gameplay mechanic rewrites.
- **Acceptance Criteria:** All `project.godot` input actions are actively handled; pause menu restores mouse capture cleanly; night lighting looks cohesive.
- **Required Tests:** Input action coverage check + pause/resume mouse mode test + D3D12 visual comparison.
- **Expected Deliverables:** Polished controls, UI, and cohesive visuals.

#### `QA-1` — End-to-End Playthrough, Windows 11 Export & Diploma Defense Package
- **Status:** `TODO`
- **Purpose:** Execute a full start-to-credits playthrough, verify zero softlocks or critical Godot errors, configure `export_presets.cfg`, build a working Windows 11 `.exe`, and finalize diploma verification docs.
- **Dependencies:** All Stages 1–9 (`POL-1`, `AUD-1`, `ESC-2`).
- **Files / Systems Affected:** `export_presets.cfg` (new), `export/` build output, `HANDOFF.md`, `ARCHITECTURE.md`.
- **Implementation Scope:** Full playthrough QA checklist against V2 §10 acceptance criteria; Windows Desktop export template verification; standalone `.exe` smoke launch test.
- **Explicit Exclusions:** No new features during freeze.
- **Acceptance Criteria:** Game plays cleanly from Prologue start through Credits on standalone Windows build with zero critical errors or softlocks.
- **Required Tests:** Full manual playthrough log + headless validation + standalone Windows `.exe` launch test.
- **Expected Deliverables:** Shippable Windows build + final verified `HANDOFF.md` & `ARCHITECTURE.md` for diploma defense.
