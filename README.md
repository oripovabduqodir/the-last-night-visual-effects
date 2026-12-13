# THE LAST NIGHT — 3D Horror Game *(Ommaviy Kurs Topshiruv Versiyasi / Public Course Snapshot)*

> **Kurs:** Realistik vizual effektlar *(Topshirish muddati: 2026-yil 14-dekabr)*  
> **Joriy bosqich:** **`HOUSE-3A` yakunlangan** (`HOUSE-3` qisman: `HOUSE-3B` shkaflarda yashirinish, jumboqlar, Soya AI va yakuniy qochish hali amalga oshirilmagan)

> [!IMPORTANT]
> **Ommaviy repozitoriy cheklovi (Playability Notice):**  
> Ushbu **Public** repozitoriy barcha asl **GDScript kodlari, sahna arxitekturasi, hujjatlar, ruxsat etilgan `CC-BY-4.0` modulli uy/o'rmon/siluet aktivlari va haqiqiy D3D12 skrinshotlarini** o'z ichiga oladi. Uchinchi tomon litsenziya va mualliflik huquqi cheklovlari (`Sketchfab Standard` qarag'ay daraxtlari, *Detroit: Become Human* qahramon modeli, McLaren / Nissan GT-R avtomobil brendlari va manbasi noma'lum `grass3.jpg`) sababli ushbu 5 guruh aktivlar **ommaviy Git tarixidan butunlay chiqarib tashlangan**. Shu sababli, ommaviy klonlangan nusxa ushbu cheklangan lokal fayllarni qayta joylashtirmasdan **to'liq o'ynaladigan holatda ochilmaydi**.

---

## English Summary

**THE LAST NIGHT** is a first-person low-poly 3D survival horror project built in **Godot 4.7.2.stable.mono** (**GDScript**, **Forward+ / D3D12**, **Jolt Physics**, **Windows**). This is the **safe public release** up to milestone **`HOUSE-3A`** *(interactive hinged house doors)*.

- **Included publicly:** All GDScript gameplay systems (`scripts/*.gd`), `.tscn` scene architectures (`scenes/*.tscn`), procedural/material `.tres` configs, project docs (`ARCHITECTURE.md`, `ROADMAP_V2.md`, `HOUSE_LAYOUT_V2.md`), original first-person hands (`fp_hands.glb`), `CC-BY-4.0` assets (`uncanny_forest.glb`, `ps1_pine` / `dead_pine`, `void_walker_otherworldly_energy_wraith.glb`, and all 5 modular house/furniture kits under `assets/houses/`), plus `8` genuine **D3D12 Forward+** gameplay screenshots from the full local build.
- **Excluded for public legal safety (`123` files):** `mclaren_mp4_rigged.glb` (Car A brand/design IP), `nissan_skyline_gtr_r35.glb` + 36 textures (Car B Nissan/GT-R/NISMO trademarks), `gavin_reed.glb` + 14 textures (*Detroit: Become Human* IP), `lp_pine_1..3.res` + `low-_poly_pine_trees_*` (`Sketchfab Standard`), and `grass3.jpg` (unknown license). **Because required scene assets are omitted, a fresh public clone is NOT directly playable without restoring those excluded assets locally.**
- **Licensing boundary:** Original code and documentation belong to the project author; third-party assets retain their respective **`CC-BY-4.0`** licenses (no project-wide MIT license is applied to third-party resources).

---

## Texnik ma'lumotlar (Technical Specifications)

| Parametr | Qiymat |
|---|---|
| **Loyiha nomi** | THE LAST NIGHT (*Oxirgi Tun*) |
| **Fan / Kurs** | Realistik vizual effektlar |
| **O'yin dvigateli** | Godot 4.7.2.stable.mono (`GDScript`) |
| **Renderer** | Forward+ (`D3D12`) |
| **Fizika dvigateli** | Jolt Physics |
| **Maqsadli platforma** | Windows 11 |
| **Asosiy sahna** | `res://scenes/forest_environment.tscn` |
| **Joriy holat** | **`HOUSE-3A` yakunlangan** |

---

## Amalga oshirilgan vizual effektlar va tizimlar (`HOUSE-3A`)

1. **Tungi o'rmon atmosferasi (`ENV-1` / `ENV-1A`):** `WorldEnvironment` tumani va rang balanslashuvi, `MoonLight` (`DirectionalLight3D`, soyalar), `SkyFill`, `UncannyForest` 360° panorama foni va `MultiMeshInstance3D` asosidagi `ForestCorridor` (`410` kollider).
2. **Prolog va siluet halokati (`PROLOGUE-AUTO-1`, `CRASH-1`, `CRASH-1A`):** `F5` da avtomatik haydash, `±90°` o'tirgan kamera nazorati, `Void Walker` silueti (`SilhouetteRimLight` sovuq oy konturi + `SpotLight3D` faralar), to'qnashuv, kamera silkinishi, `BLACKOUT` va `AWAKENING`.
3. **Avtomobil shikastlanishi va eskirish (`CAR-2A`, `CAR-3`):** `Car A` uchun old oyna yoriqlari, ezilgan kapot/bamper qoplamalari, fara miltillashi va dvigatel tutuni; `Car B` uchun qaytariladigan `material_override` xira bo'yoq va changli oyna PBR effektlari, eshik/g'ildirak/tormoz supporti ajratilgan pivotlari.
4. **Birinchi shaxs tanasi va IK (`B-1`, `B-12`, `H-2`):** Bosh/yuz meshlarini *Layer 2 (`Shadows Only`)* ga o'tkazish orqali kameraning kesishishini oldini olib soya tashlash, `fp_hands.glb` animatsiyalari (`door`, `grab`, `idle`, `reach`) va 2-bone rul IK.
5. **Modulli tashlandiq uy va 11 ta interaktiv eshik (`HOUSE-2`, `HOUSE-3A`):** `9` ta bog'langan xona zonasi (`17.8 × 15.2 m`), `2` ta ochiq arka (`Arch_Foyer_Hall`, `Arch_Hall_Mudroom`) va `scripts/house_door.gd` asosidagi `11` ta ikki tomonlama ochilib-yopiladigan eshik (`"E - Eshikni ochish"` / `"E - Eshikni yopish"`, to'siq va o'yinchini siqib qo'yishga qarshi himoya).
6. **Kontekstli ta'sir va inventar poydevori (`INT-1`, `INV-1`):** `2.5 m` raycast `InteractionManager`, `VehicleInteraction` ustuvorligi, `PlayerInventory` (`"fuse"`, `"car_b_key"`).

---

## Haqiqiy rivojlantirish skrinshotlari (To'liq lokal `HOUSE-3A` versiyasidan, D3D12 Forward+)

> Quyidagi skrinshotlar cheklangan 3D modellar chiqarib tashlanishidan oldin to'liq lokal o'yin versiyasidan real vaqtda D3D12 Forward+ orqali olingan.

| Prolog haydash va rul IK (`PROLOGUE-AUTO-1`) | Yo'ldagi siluet (`CRASH-1A`) |
|---|---|
| ![Prologue Cockpit](docs/screenshots/01_prologue_cockpit_driving.jpg) | ![Crash Silhouette](docs/screenshots/02_crash_silhouette_incident.jpg) |

| Halokatdan keyingi `Car A` (`CAR-2A`) | Tashlandiq uy va hovli (`HOUSE-2`) |
|---|---|
| ![Wrecked Car A](docs/screenshots/03_car_a_wrecked_damage.jpg) | ![Abandoned House Porch](docs/screenshots/04_house_exterior_porch_night.jpg) |

| Eskirtirilgan `Car B` (`CAR-3`) | Kalit talabi HUD (`INV-1` / `CAR-3`) |
|---|---|
| ![Weathered Car B](docs/screenshots/05_car_b_weathered_yard.jpg) | ![Car B Locked Prompt](docs/screenshots/08_car_b_locked_prompt.jpg) |

| Uy eshigini qo'l bilan ochish (`HOUSE-3A`) | Ish xonasi (*Study*) interyeri (`HOUSE-3A`) |
|---|---|
| ![House Door Hand Reach](docs/screenshots/06_house_door_hand_interaction.jpg) | ![Study Interior](docs/screenshots/07_house_interior_study.jpg) |

---

## Olib tashlangan (cheklangan) bog'liqliklar (Missing / Restricted Assets)

Ushbu ommaviy nusxada quyidagi `123` ta fayl litsenziya yoki savdo belgisi sababli ataylab olib tashlangan:

| Olib tashlangan aktiv | Sababi (Litsenziya / IP) | O'yinga ta'siri |
|---|---|---|
| `assets/models/mclaren_mp4_rigged.glb` (+ `.import`) | McLaren avtomobil dizayni/brendi IP | `scenes/broken_car.tscn` yuklanishda manba GLB yetishmaydi |
| `assets/models/nissan_skyline_gtr_r35.glb` + 36 PNG (+ `.import`) | NISSAN / GT-R / NISMO savdo belgilari va avtomobil IP | `scenes/car_b.tscn` yuklanishda manba GLB yetishmaydi |
| `assets/characters/gavin/gavin_reed.glb` + 14 PNG (+ `.import`) | *Detroit: Become Human* (Quantic Dream) qahramon IP | `scenes/player.tscn` yuklanishda qahramon modeli yetishmaydi |
| `assets/trees/optimized/lp_pine_1..3.res` + `low-_poly_pine_trees_*` | `Sketchfab Standard` — ommaviy aktiv sifatida qayta tarqatib bo'lmaydi | `scripts/forest_corridor.gd` hero qarag'ay `preload()` lari yetishmaydi |
| `assets/textures/forest/grass3.jpg` (+ `.import`) | Asl muallif va litsenziya ma'lumoti noma'lum | `assets/materials/mat_forest_floor.tres` teksturasi yetishmaydi |

**Lokal muhitda ishga tushirish / ko'rish tartibi (Setup Instructions):**
1. Ushbu ommaviy repozitoriyada **barcha GDScript kodlari (`scripts/*.gd`), sahnalar (`scenes/*.tscn`), arxitektura va ruxsat etilgan `CC-BY-4.0` aktivlari** Git + Git LFS (`void_walker_otherworldly_energy_wraith.glb`, `122.07 MiB`) bilan mavjud:
   ```bash
   git lfs install
   git clone https://github.com/oripovabduqodir/the-last-night-visual-effects.git
   cd the-last-night-visual-effects
   git lfs pull
   ```
2. Repozitoriyadagi kodlar va `CC-BY-4.0` uy (`scenes/abandoned_house_v2.tscn`, barcha `HouseDoor` skriptlari va 9 xona) bilan bevosita tanishish mumkin.
3. To'liq **`forest_environment.tscn` sahnasini Godot 4.7.2 da xatosiz ishga tushirish** uchun baholovchi/dasturchi yuqoridagi 5 ta cheklangan aktivni lokal diplom loyihasidan qayta joylashtirishi (yoki o'z ruxsat etilgan aktivlari bilan almashtirishi) kerak bo'ladi; to'liq ishchi nusxa kurs baholashi uchun alohida taqdim etiladi.

---

## Hali amalga oshirilmagan tizimlar (Outstanding Features)

- `HOUSE-3B`: Shkaflarda yashirinish (`Closet_Living`, `Closet_Pantry`, `Closet_Study`)
- `Stage 6`: Hujjatlarni o'qish UI, sug'urta (`fuse`), elektr shchiti, `274` kodli qulf va `car_b_key`
- `Stage 7`: **Soya** maxluqi AI, patrul va quvish
- `Stage 8`: `Car B` da yakuniy avtomatik qochish
- `Stage 9`: Ovoz effektlari va yakuniy eksport

---

## Aktivlar muallifligi va litsenziyalar (Credits & Licensing)

- Loyihadagi **GDScript kodlari va hujjatlar** loyiha muallifiga tegishli.
- Ommaviy nusxaga kiritilgan uchinchi tomon aktivlari (masalan, `uncanny_forest.glb`, `void_walker_otherworldly_energy_wraith.glb`, `ps1_pine`, `dead_pine` va 5 ta modulli uy/mebel to'plami) o'zlarining asl **`CC-BY-4.0`** litsenziyalari ostida qoladi va umumiy MIT litsenziyasi bilan qamrab olinmaydi. To'liq kreditlar jadvali [ATTRIBUTION.md](ATTRIBUTION.md) va [assets/houses/extracted/ATTRIBUTION.md](assets/houses/extracted/ATTRIBUTION.md) da keltirilgan.
