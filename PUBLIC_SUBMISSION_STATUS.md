# PUBLIC_SUBMISSION_STATUS.md — Safe Public Release Report

- **Course:** Realistik vizual effektlar *(Deadline: December 14, 2026)*
- **Current Development Milestone:** **`HOUSE-3A` — Interactive House Doors (`DONE`)**
- **Public GitHub URL:** https://github.com/oripovabduqodir/the-last-night-visual-effects
- **Repository Visibility:** **PUBLIC** *(verified via unauthenticated `HTTP 200`, `private = False`)*
- **Branch & Snapshot Commit:** `main` · initial clean root commit `585b70f` (`Public safe course release - HOUSE-3A - 2026-12-13`, `237` files; followed by this status report commit)
- **Public Submission Copy Folder:** `D:\Tizim\THE_LAST_NIGHT_PUBLIC_SUBMISSION`

---

## 1. Existing Projects Preserved Untouched

Both existing directories were strictly read-only and never modified, cleaned, or merged:
- **Untouched Diploma Workspace:** `D:\Tizim\The Last Night` (`ORIG_HAS_GIT = False`)
- **Untouched Course Private Snapshot:** `D:\Tizim\THE_LAST_NIGHT_COURSE_SUBMISSION` (`581943f` / `3b5988b` local history was **never** pushed to the public repository)

The public Git repository (`D:\Tizim\THE_LAST_NIGHT_PUBLIC_SUBMISSION`) was initialized from scratch with an entirely new root history (`585b70f`), zero restricted past commits (`RESTRICTED_HITS = 0` across `git log --all --name-only`), and full TLS verification (`http.sslBackend = openssl`, `http.sslVerify = true`, no force-push).

---

## 2. Files Included & Excluded

- **Included (`237` files, `181.23 MiB` working tree; `55.34 MiB` Git objects + `3` Git LFS `.glb` assets):**
  - All `GDScript` gameplay code (`scripts/*.gd` + `.uid`), `scenes/*.tscn`, `assets/materials/*.tres`, `project.godot`, `icon.svg`, `.gitignore`, `.gitattributes`, `README.md`, `ATTRIBUTION.md`, `ARCHITECTURE.md`, `ROADMAP_V2.md`, `HOUSE_LAYOUT_V2.md`, and `docs/story/THE_LAST_NIGHT_SENARIY_V2_ANTIGRAVITY.md`.
  - **`8` genuine D3D12 Forward+ screenshots (`docs/screenshots/01..08.jpg`, `1.33 MiB`)** documenting visual effects from the full local `HOUSE-3A` build.
  - **Custom in-project asset:** `assets/characters/first_person_hands/fp_hands.glb` + textures (`45,928` bytes `.glb`, LFS).
  - **Verified `CC-BY-4.0` assets:**
    - `assets/models/uncanny_forest.glb` (`2,806,788` bytes, LFS) + `uncanny_forest_0.jpg` (*Paul*)
    - `assets/models/silhouette/void_walker_otherworldly_energy_wraith.glb` (`128,003,024` bytes / `122.07 MiB`, LFS) + `_0.jpg.._2.png` (*Pigcraft*)
    - `assets/trees/optimized/ps1_pine_1..3.res` + `pine_trees_pack__ps1_low_poly_0.png` (*Vova Truestory*)
    - `assets/trees/optimized/dead_pine_1.res` + `gravel_rally_tree_pack_27_trees_3_seasons_0..1.png` (*deni_spa*)
    - `assets/houses/extracted/` + `CC-BY-4.0` textures from 5 house/furniture kits (*Pieter Ferreira*, *Renee Beenen*, *NeoKG*, *turnip_liker*, *Helyeouka*; see `assets/houses/extracted/ATTRIBUTION.md`)

- **Excluded (`123` asset/import files intentionally omitted for legal/IP safety):**
  1. `assets/trees/optimized/lp_pine_1..3.res` + `low-_poly_pine_trees_0.jpg..5.png` (*Theocritus* — **`Sketchfab Standard`**, prohibits public redistribution)
  2. `assets/characters/gavin/gavin_reed.glb` + `gavin_reed_0..13.png` (*Detroit: Become Human* / Quantic Dream character IP)
  3. `assets/models/mclaren_mp4_rigged.glb` (*McLaren* automotive design/IP)
  4. `assets/models/nissan_skyline_gtr_r35.glb` + `nissan_skyline_gtr_r35_0..35.png` (*Nissan / GT-R / NISMO* trademarks & automotive IP)
  5. `assets/textures/forest/grass3.jpg` (unknown original author/license)
  - Also excluded: `.godot/`, `backups/`, `SUBMISSION_STATUS.md`, binary `.docx` archives, unused raw GLBs, secrets, and debug dumps.

---

## 3. Playability Status of Public Clone

- **Is the public GitHub clone directly playable out of the box?** **NO.**
- Because the 5 restricted asset groups (`gavin_reed.glb`, `mclaren_mp4_rigged.glb`, `nissan_skyline_gtr_r35.glb`, `lp_pine_1..3.res`, and `grass3.jpg`) were omitted without inventing/substituting gameplay assets, `res://scenes/forest_environment.tscn` reports missing-resource parse errors on a bare public clone until those local files are restored privately.
- **`scenes/abandoned_house_v2.tscn` (`CC-BY-4.0` house + `11` `HouseDoor` nodes) and all non-restricted `CC-BY-4.0` assets load cleanly (`HOUSE_V2_LOAD=true DOORS=11`, `0` missing asset errors).**
- No project-wide MIT license is applied to third-party `CC-BY-4.0` resources.

---

## 4. Verification Results

1. **Unauthenticated Public Checks (`https://github.com/oripovabduqodir/the-last-night-visual-effects`):**
   - Public GitHub page (`Invoke-WebRequest`): **`HTTP 200`**, `HAS_REPO=True`, `HAS_PUBLIC=True` (`private = False`).
   - Public raw `README.md`: **`HTTP 200`** (`9,257` bytes).
   - Public raw screenshot `docs/screenshots/01_prologue_cockpit_driving.jpg`: **`HTTP 200`** (`176,335` bytes).
   - *(Note: Automated `browser` subagent verification could not run due to `RESOURCE_EXHAUSTED` quota on the subagent model; unauthenticated HTTP checks verified public accessibility directly and the repository tab was opened directly by the user).*
2. **Fresh Public GitHub Clone (`public_github_clone_verify` from live `origin`):**
   - `SKIP_CLONE_EXIT=0` (`237` files), followed by sequential `git lfs pull` (`RESUME_LFS_EXIT=0`).
   - Verified all `3` Git LFS binaries materialized cleanly: `void_walker_otherworldly_energy_wraith.glb = 128,003,024` bytes, `uncanny_forest.glb = 2,806,788` bytes, `fp_hands.glb = 45,928` bytes.
   - `RESTRICTED_HITS=0` across `git log --all --name-only`.
3. **Godot 4.7.2 Clean-Cache Diagnostics on Public Clone:**
   - `--headless --import`: `PUB_IMPORT_EXIT=0`.
   - `test_public_clone_boot.gd`: `HOUSE_V2_LOAD=true DOORS=11`; `forest_environment.tscn` reported **only** the 5 intentionally omitted restricted assets (`gavin_reed.glb`, `mclaren_mp4_rigged.glb`, `grass3.jpg`, `lp_pine_1..3.res`, `nissan_skyline_gtr_r35.glb`), with zero unintended missing permitted files.

---

## 5. Continuing Diploma Development

Continue all upcoming diploma milestones (`HOUSE-3B`, `Stage 6`–`9`) **strictly in the untouched original workspace**:
- **`D:\Tizim\The Last Night`**
- Keep `D:\Tizim\THE_LAST_NIGHT_COURSE_SUBMISSION` (private local full archive) and `D:\Tizim\THE_LAST_NIGHT_PUBLIC_SUBMISSION` (clean public release) unchanged as frozen `HOUSE-3A` course deliverables.
