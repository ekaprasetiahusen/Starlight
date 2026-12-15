# 05 — Phased AI Execution Roadmap (Phase 0 – Phase 10, SDD v3.0 Full-Scale Edition)

Dokumen ini adalah **playbook eksekusi bertahap** untuk AI. Setiap fase bersifat mandiri, memiliki syarat selesai (*Definition of Done*), perintah verifikasi CLI lokal, dan aturan commit ke GitHub (`https://github.com/ekaprasetiahusen/Starlight.git`). **Phase 0–3 sudah selesai**; **Phase 4–7** menyelesaikan *Core Playable RPG* (`v0.1.0-mvp`, sudah termasuk Hunting Loot 6 Rarity & Blacksmith Tempa `+1..+7` Menyala!); **Phase 8–10** menuntaskan ekspansi besar (*Multi-Race 8 Preset Karakter, 11-Slot Modular Costume, Crafting/Farming/Warehouse, 3 Bioma Baru, 3 Dungeon, World Boss, Monster Codex, & Starlight Tower 50 Lantai* → `v1.0.0-full`).

---

## Cara User Memanggil AI per Fase
Di sesi mana pun (termasuk sesi baru), user cukup mengetik:
> *"Baca `C:\Users\ADMIN\Documents\Create Game\Ide Game\sdd\PROGRESS.md` dan eksekusi fase berikutnya sesuai `05_PHASED_EXECUTION_ROADMAP.md`."*

---

## Phase 0 — Repository, Workspace & Godot 4.7.2 Bootstrap
- **Baca Sebelum Eksekusi:** `00_MASTER_INDEX.md`, `02_TECHNICAL_ARCHITECTURE.md` (Bagian 1–2 & 4).
- **Tujuan:** Menyiapkan repository Git `Starlight`, konfigurasi Godot 4.7.2, dan struktur folder kosong siap pakai.
- **Tugas:**
  1. Verifikasi executable lokal: `git`, Godot CLI (`C:\Users\ADMIN\Documents\Aplikasi\Godot_v4.7.2-stable_win64_console.exe` + `tools\godot_console.cmd`), Blender (`C:\Program Files\Blender Foundation\Blender 5.3\blender.exe`), Figma (+ MCP), Audacity.
  2. Clone / inisialisasi `https://github.com/ekaprasetiahusen/Starlight.git` di dalam folder **`C:\Users\ADMIN\Documents\Create Game\Ide Game\Starlight Tales`** (branch `main`, remote `origin`).
  3. Salin seluruh folder `sdd/` ke `Starlight Tales\docs\sdd\`.
  4. Buat `.gitignore` (abaikan `.godot/`, `export_presets.cfg` sensitif, `*.blend1`, `*.zip`, `builds/`).
  5. Buat `project.godot` untuk Godot 4.7.2:
     - Nama proyek **`Starlight Tales`**, mode **3D** (`forward_plus`), viewport `1280x720`, stretch `canvas_items`/`expand`.
     - Daftarkan 7 Collision Layer 3D (`World`, `Player`, `Monster`, `Pet`, `Interactable`, `PlayerHitbox`, `MonsterHitbox`).
     - Daftarkan seluruh `InputMap` dari `01_GAME_DESIGN_AND_SYSTEMS.md` Bagian 2 (termasuk `skill_5`, `skill_ult [R]`, dan `mount_toggle [M]`).
  6. Buat kerangka folder `assets/`, `data/` (termasuk `data/config/` & `data/overrides/`), `scenes/` (termasuk `scenes/menus/`), `scripts/` (termasuk `scripts/extensions/` untuk perubahan tengah jalan), `tools/` serta scene placeholder `res://scenes/menus/MainMenu.tscn` sebagai `run/main_scene` dan `res://scenes/main/Main.tscn`.
- **Verifikasi CLI:**
  ```powershell
  & "C:\Users\ADMIN\Documents\Aplikasi\Godot_v4.7.2-stable_win64_console.exe" --path "C:\Users\ADMIN\Documents\Create Game\Ide Game\Starlight Tales" --headless --import
  ```
- **Definition of Done:** Godot `--headless --import` exit code `0` tanpa error; seluruh folder & `project.godot` ter-commit (`phase-0: initialize Starlight Godot 4.7.2 project and SDD`); `PROGRESS.md` diperbarui.

---

## Phase 1 — Asset Pipeline (VRoid + Blender 5.3 → GLB) & 3D Asset Verification *(SELESAI)*
- **Baca Sebelum Eksekusi:** `03_ASSET_AND_TOOL_PIPELINE.md`, `02_TECHNICAL_ARCHITECTURE.md` (Bagian 7).
- **Tujuan:** Mengonversi seluruh aset 3D terpilih ke `.glb`/`.gltf` terverifikasi di `Starlight Tales/assets/models/`, membangun 6 karakter VRoid Chibi per-Job (Cowok/Cewek), NPC beranimasi KayKit, evolusi Pet Stage 1–3 + `MountSeatSocket`, item drop, serta shader cel-shading.
- **Tugas (Seluruhnya Terealisasi):**
  1. Jalankan `tools/batch_export_quaternius.py` untuk mengekspor monster beranimasi (10 mob + perbaikan material `Principled BSDF`), senjata Quaternius/staff, item potion/makanan, & 26 aset alam (`env_nature/`) ke `.glb`.
  2. Salin & kurasi aset PBR modern `KayKit_Adventurers_2.0_FREE` (6 NPC + 26 animasi), `KayKit_FantasyWeaponsBits_1.0_FREE` (53 senjata total), `KayKit_Dungeon_Pack_1.1_FREE` (30 `env_ruins/`), `Ultimate Fantasy RTS` (23 `env_town/`), `Fantasy Races` (4 `npcs/`), & `Bestiary` (`imp`, `puglin`).
  3. Jalankan `tools/build_kaykit_combat_anims.py` (`Rig_Medium_CombatMount.glb` + 4 `hair_*.glb` + 3 `accessories/*.glb`) dan `tools/build_pet_evolutions_and_items.py` (9 `pet_*_t1..t3.glb` + `MountSeatSocket` + `gold_coin`, `pet_egg`, `reset_scroll`, `starlight_gems`).
  4. Jalankan `tools/chibify_vroid_to_glb.py` untuk mengonversi `AvatarSample_A.vrm` (Cewek/Lyra) & `AvatarSample_C.vrm` (Cowok/Kael) menjadi 6 karakter Chibi 2.85 kepala per-Job (`player_fighter/rogue/mage_m/f.glb` — 91–135 bone, *continuous skinned mesh*, 58 Facial Shape Keys, 4 socket, & 7 animasi termasuk genggaman 5 jari & `Sit_Mount`), plus prototipe opsional `player_starlight_styled.glb` via `tools/style_vrm_anime_hero.py`.
  5. Buat `assets/materials/toon_base.gdshader` dan verifikasi otomatis lewat `tools/verify_all_assets.py` (21/21 PASS) serta Godot CLI `--headless --import` (`0 errors`).
- **Verifikasi CLI:**
  ```powershell
  & "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --python "C:\Users\ADMIN\Documents\Create Game\Ide Game\Starlight Tales\tools\verify_all_assets.py"
  & "C:\Users\ADMIN\Documents\Aplikasi\Godot_v4.7.2-stable_win64_console.exe" --path "C:\Users\ADMIN\Documents\Create Game\Ide Game\Starlight Tales" --headless --import
  ```
- **Definition of Done:** 191 model `.glb`/`.gltf` terimpor bersih oleh Godot 4.7.2 (`0 errors`); commit `faaa5a2`.

---

## Phase 2 — Core Architecture & Data Layer
- **Baca Sebelum Eksekusi:** `01_GAME_DESIGN_AND_SYSTEMS.md` (Bagian 3–7), `02_TECHNICAL_ARCHITECTURE.md` (Bagian 3, 5, 8).
- **Tujuan:** Membangun fondasi data-driven dan seluruh Autoload sebelum membangun gameplay visual.
- **Tugas:**
  1. Implementasikan 8 class `Resource` bertipe ketat di `scripts/resources/`: `JobData.gd`, `SkillData.gd`, `MonsterData.gd`, `PetData.gd` (universal semua Job + properti Mount Stage 2/3), `ItemData.gd`, `QuestData.gd`, `StoreItemData.gd`, `FeatureFlags.gd`.
  2. Bangun 5 Autoload dan daftarkan di `project.godot`: `EventBus.gd`, `DataRegistry.gd` (**auto-scan dinamis folder `res://data/` + support `overrides/`**), `GameState.gd`, `AudioManager.gd`, `SaveManager.gd` (**`merge_defaults()` + `migrate_save()`** agar aman terhadap perubahan tengah jalan, plus `starlight_settings.json`).
  3. Implementasikan `StatCalculator.gd` & `DamageSystem.gd` dengan formula persis dari `01_GAME_DESIGN_AND_SYSTEMS.md` Bagian 3.
  4. Generate seluruh file data `.tres` (**21 Job 4-Tier + Passive Trait**, **45 Skill**, **15 Monster/Boss Lv. 2–100**, 3 Pet, item Potion/Food/Egg/Reset Scroll, **8 Quest Utama + Quest Repeatable Guild/Pemerintah**, dan katalog Store kosmetik/bundle) di `res://data/`.
  5. Tulis script self-test headless (`tools/verify_data_layer.gd`) yang memeriksa semua ID referensi silang (misalnya semua `unlocked_skill_ids` pada Job benar-benar ada di `DataRegistry.skills`, formula EXP/Damage valid, dan Save/Load JSON round-trip sukses).
- **Verifikasi CLI:**
  ```powershell
  & "C:\Users\ADMIN\Documents\Aplikasi\Godot_v4.7.2-stable_win64_console.exe" --path "C:\Users\ADMIN\Documents\Create Game\Ide Game\Starlight Tales" --headless --script "res://tools/verify_data_layer.gd"
  ```
- **Definition of Done:** Self-test headless lulus 100% tanpa warning/error; commit `phase-2: implement autoloads, stat/damage formulas, and data resources`.

---

## Phase 3 — Main Menu, Character Creation, Player Movement & Real-Time Combat
- **Baca Sebelum Eksekusi:** `01_GAME_DESIGN_AND_SYSTEMS.md` (Bagian 1–2 & 4.2), `02_TECHNICAL_ARCHITECTURE.md` (Bagian 3 & 6.1), `04_UI_UX_AND_FIGMA_SPEC.md` (Bagian 3 & 4.3–4.5).
- **Tujuan:** Membangun alur masuk game lengkap (**Main Menu → Character Creation + Pilih Base Job → Masuk Gameplay**) serta prototipe *combat real-time* yang responsif.
- **Tugas:**
  1. Bangun **`MainMenu.tscn`** & `MainMenuController.gd` (latar diorama 3D, tombol **Lanjutkan/Load** dengan preview save otomatis jika ada, **Mulai Baru**, **Store**, **Pengaturan**, **Keluar**), plus **`SettingsModal.tscn`** (Audio/Display/Graphics/Controls → `starlight_settings.json`) dan **`StoreModal.tscn`** (beli & equip kosmetik/bundle dengan Gold/Starlight Coins).
  2. Bangun **`CharacterCreation.tscn`**, `CharacterCreationController.gd`, & `CharacterAppearanceApplier.gd`: input nama, pilihan **Gender (Cowok/Cewek → `player_*_m/f.glb`)**, aksesoris/rambut modular & tint warna dengan **preview 3D VRoid chibi yang bisa diputar**, dan pemilihan **Base Job Lv. 1 (Fighter / Rogue / Mage)** lengkap dengan preview senjata di `RightHandSocket` & **3 skill awal** → klik **Mulai Petualangan** masuk ke `Main.tscn`.
  3. Bangun `CameraRig.gd` (3rd-person orbit dengan RMB-drag, smooth follow, zoom scroll, SpringArm anti-tembus tembok) dan `Player.tscn` + `PlayerController.gd` (WASD, Dash `Shift`, soft auto-target + klik target + `Tab`, menerapkan `CharacterAppearanceApplier.gd`).
  4. Bangun `TargetRingDecal` merah, `FloatingDamage.tscn`, `SkillExecutor.gd` + VFX dasar (`SlashArc.tscn`, `Projectile.tscn`, `AoERing.tscn`), Basic Hit (`LMB`/`Space`), **6 slot skill (`1–5` + `[R]` Ultimate)**, Potion (`Q`), dan mode **AUTO (`T`)**.
  5. Bangun `Hud.tscn` (Player HP/MP/EXP + nama & job terpilih, Target HP Bar, Hotbar cooldown radial, tombol `AUTO`, Combat Log, dan `PauseModal.tscn` via `Esc`).
- **Verifikasi CLI & Manual:**
  - Godot `--headless --import` exit `0`.
  - Uji alur lengkap: Boot → `MainMenu` → buka `Settings` & `Store` → klik `Mulai Baru` → kustomisasi chibi & pilih Job → masuk world → serang real-time → kembali ke menu & cek tombol `Lanjutkan (Load)` muncul.
- **Definition of Done:** Alur Main Menu, Character Creation, Settings, Store, dan Real-Time Combat berjalan mulus tanpa error; commit `phase-3: implement main menu, character creation, settings/store, and real-time combat`.

---

## Phase 4 — World Zones (6 Maps), Hunting Loot (6 Rarity + Loot Beams), Quests & Training Ground
- **Baca Sebelum Eksekusi:** `01_GAME_DESIGN_AND_SYSTEMS.md` (Bagian 3, 6, 7, 8.1–8.2), `02_TECHNICAL_ARCHITECTURE.md` (Bagian 5–6).
- **Tujuan:** Menyusun 6 peta 3D lengkap, sistem *hunting* monster ber-drop item 6 Rarity + *Random Affixes* + pilar cahaya `LootBeam`, 11-Slot Equipment & 6-Slot Costume Paperdoll, Training Ground (`Dummy` DPS), peti harta karun, dan Quest Guild & Pemerintah.
- **Tugas:**
  1. Tambahkan `EquipmentData.gd`, `CostumeSetData.gd`, `LootGenerator.gd` (6 Rarity + Random Affixes), `LootDrop.tscn` + `LootBeam.tscn`, `TreasureChest.tscn` (`AnimatedChest` pasca-fix BSDF), & `TrainingDummy.tscn` (`Dummy` + `TargetWithArrows` pasca-fix BSDF).
  2. Bangun `MonsterBase.tscn` + `MonsterAI.gd` (Wander, Aggro, Chase, Attack, Leash, Death + drop loot 6 Rarity + overhead HP bar), `MobSpawner.gd`, `ZonePortal.gd`, & `NpcInteractable.gd`.
  3. Susun **6 scene dunia 3D** dengan pencahayaan cel-shaded cerah:
     - `StarlightForest.tscn` (**Zona Awal Prolog**, Lv. 1–10: NPC *Pemandu Hutan*, Blue Slime, Forest Frog, portal ke `SunnyHarbor`)
     - `SunnyHarbor.tscn` (Kota Utama: **Balai Guild** [*Guild Receptionist* + *Job Master* + **6 Mentor Job KayKit**], **Kantor Pemerintah** [*Governor*], **Blacksmith**, **Potion & Pet Shop**, **Training Ground `Dummy`**, dermaga & portal zona)
     - `SunnyMeadow.tscn` (Lv. 10–25: Meadow Frog, Field Rat, Mini-Boss King Slime)
     - `ShroomForest.tscn` (Lv. 25–55: Snake, Spider, Wasp, Mini-Boss Alpha Viper)
     - `StarlightRuins.tscn` (Lv. 55–82: Bat, Skeleton, Boss Starlight Drake T4)
     - `AstralSanctum.tscn` (Lv. 82–100: Astral Bat, Ancient Ruin Lord, Final Boss Celestial Starlight Dragon Lv. 100)
  4. Bangun `StatsEquipmentModal.tscn` (alokasi stat + **11-Slot Equipment & 6-Slot Fashion Costume Tab** + Set Bonus), `QuestBoardModal.tscn` (Guild & Pemerintah + Repeatable), `BagShopModal.tscn`, & `Minimap.tscn`.
- **Definition of Done:** Semua 6 zona terhubung, hunting monster menjatuhkan gear 6 Rarity + Loot Beam + Affixes yang bisa dipakai di 11 slot, Training Dummy & Quest Guild/Pemerintah aktif, lolos headless check `0 errors`; commit `phase-4: build 6 zones, 6-rarity hunting loot, 11-slot equipment/costume UI, and quest boards`.

---

## Phase 5 — 4-Tier Job Advancement (21 Jobs, 45 Skills) & Blacksmith Tempa (`+1..+7/+10` Menyala + Gem Socket)
- **Baca Sebelum Eksekusi:** `01_GAME_DESIGN_AND_SYSTEMS.md` (Bagian 4 & 8.3), `02_TECHNICAL_ARCHITECTURE.md` (Bagian 5.2), `04_UI_UX_AND_FIGMA_SPEC.md` (Bagian 2 & 4.1).
- **Tujuan:** Menghidupkan pohon Job **4-Tier (21 Job, 45 Skill)** sekaligus sistem **Tempa Senjata & Armor (`+1` s/d `+7` hingga `+10`) yang menyala sesuai level tempa**, Gem Socketing, Dismantle/Salvage, dan Transmog!
- **Tugas:**
  1. Bangun `JobTreeModal.tscn` & `JobTreeController.gd` (21 job dalam 4 baris, ujian Job Master Lv.20/50/80, Reset Cabang Scroll, Skill Loadout 6 slot dari 9 skill) + lengkapi VFX **45 skill aktif** termasuk 6 Ultimate `[R]`.
  2. Tambahkan `GemData.gd`, `UpgradeSystem.gd`, `weapon_enhance_aura.gdshader`, & `EnhanceAuraFx.tscn` (`+1..+3` putih-biru, `+4` Biru Kristal, `+5` Ungu Astral + partikel, `+6` Emas + trail emas, `+7` Merah-Emas Kosmik + cincin rune + burst trail!).
  3. Bangun `BlacksmithModal.tscn` & `BlacksmithController.gd` (NPC Blacksmith di `SunnyHarbor`): Tab **Tempa (`+1..+10` + `Starlight Stone` + `Blessed Protection Scroll`)**, Tab **Gem Socket (`1–3 slot`)**, Tab **Dismantle/Salvage**, & Tab **Weapon Transmog**.
  4. Hubungkan `CharacterAppearanceApplier.gd` agar otomatis menampilkan aura tempa senjata `+1..+10` dan menerapkan bonus stat tempa & gem di `StatCalculator.gd`.
- **Definition of Done:** Seluruh 6 jalur Job hingga Tier 4, 45 skill, tempa `+1..+7` dengan efek menyala visual nyata, Gem Socket, dan Salvage lulus uji headless & visual; commit `phase-5: implement 4-tier job tree (21 jobs, 45 skills) and glowing blacksmith upgrade (+1..+7) + gem socketing`.

---

## Phase 6 — Universal Pet System (Egg, Hatch, Auto-Loot, Evolution & Mount)
- **Baca Sebelum Eksekusi:** `01_GAME_DESIGN_AND_SYSTEMS.md` (Bagian 5), `02_TECHNICAL_ARCHITECTURE.md` (Bagian 6.3), `04_UI_UX_AND_FIGMA_SPEC.md` (Bagian 4.2).
- **Tujuan:** Mengimplementasikan sistem Pet **universal untuk seluruh 21 Job** lengkap dengan *Auto-Loot*, *Feeding*, *Evolution* (Lv. 1–100), dan **Tunggangan (*Mount*)** mulai Stage 2 (Lv. 25+).
- **Tugas:**
  1. Bangun `Pet.tscn` & `PetAI.gd` (Follow Player, `SEEK_LOOT` otomatis dalam radius 12m, `CAST_SKILL` otomatis tiap 10s saat combat, dan state `MOUNTED`). Pastikan tidak ada pembatasan Job.
  2. Implementasikan sistem **Pet Egg** (beli di *Pet Shop* atau drop monster) → menetaskan via tombol `HATCH EGG` menjadi salah satu dari 3 Pet (`Pudding Slime`, `Moon Wing`, `Luna Drake`).
  3. Implementasikan sistem **Hunger**, **Affinity**, **Feed** (memakai `Apple/Carrot/Berries/Pumpkin` dari tas), bonus passive `+20%` saat `Affinity >= 80%`, serta kalkulasi kontribusi Passive Buff ke `StatCalculator.gd`.
  4. Implementasikan **Pet Leveling** (`50%` EXP monster, max Lv. 100) dan **3-Stage Visual Evolution** (Lv. 1 → **Lv. 25** → **Lv. 60** + *Starlight Aura* Lv. 90) beserta efek partikel evolusi.
  5. Implementasikan **`MountController.gd`** (`M` / tombol HUD): naik/turun Pet untuk Stage 2 (`+45% Move Speed`) & Stage 3 (`+75% Move Speed` + efek hover/bounce), dudukkan `Player` di `MountSeatSocket` (`Sit_Mount`), jaga Auto-Loot & Passive Buff tetap aktif, serta **Quick Dismount** otomatis saat pemain menekan tombol serang/skill.
  6. Bangun `PetModal.tscn` lengkap dengan pedestal 3D preview (`SubViewport`), bar Affinity/Hunger, 3 kotak Evolution Path (`Lv.1 Companion → Lv.25 Mount → Lv.60 Awakened Mount`), badge `All Jobs`, toggle Auto-Loot, dan tombol Feed/Hatch/Evolve/Mount.
- **Definition of Done:** Semua Job bisa memakai semua Pet; Pet menetas, auto-loot, makan, berevolusi di Lv. 25 & Lv. 60, dan dapat ditunggangi (`M`) dengan bonus speed & Quick Dismount mulus; commit `phase-6: implement universal pet system, auto-loot, 3-stage evolution, and pet mount`.

---

## Phase 7 — Figma UI Polish, Audacity Audio, Boss Mechanics & Windows Export
- **Baca Sebelum Eksekusi:** `03_ASSET_AND_TOOL_PIPELINE.md` (Bagian 5–6), `04_UI_UX_AND_FIGMA_SPEC.md`, `01_GAME_DESIGN_AND_SYSTEMS.md` (Bagian 6.3).
- **Tujuan:** Poles visual UI dari Figma, pasang audio dari Audacity, sempurnakan pertarungan Boss `Starlight Dragon`, lakukan QA menyeluruh, dan ekspor build Windows `.exe`.
- **Tugas:**
  1. **Figma UI Polish:** Siapkan/ekspor aset PNG UI untuk seluruh 8 frame Figma (`MainMenu`, `CharacterCreation`, `HUD`, `JobTree`, `Pet`, `Settings`, `Store`, `Shop`) ke `res://assets/ui/` dan terapkan pada Godot `Theme` (`StarlightTheme.tres`).
  2. **Audacity Audio:** Siapkan 4 BGM `.ogg` (loop — termasuk musik ceria untuk Main Menu & `SunnyHarbor`) dan 8+ SFX `.wav` ter-normalize, lalu hubungkan ke `AudioManager.gd`.
  3. **Boss Polish (`BossAI.gd` + `AoETelegraph.tscn`):** Pastikan *King Slime*, *Alpha Viper*, *Starlight Drake (Lv.80)*, dan Final Boss *Celestial Starlight Dragon (Lv.100)* memunculkan Boss HP Bar atas-tengah, lingkaran AoE merah `1.8s` sebelum menghantam, dan drop `Luna Drake Egg` + bonus `Starlight Coins` untuk Store.
  4. **End-to-End Save/Load & Settings QA:** Uji alur penuh dari `MainMenu` (**Starlight Tales**) → `CharacterCreation` → prolog `StarlightForest` → pindah ke `SunnyHarbor` (ambil Guild & Government Quest) → grinding hingga Lv. 100 → naik Job hingga Tier 4 → evolusi pet → beli kosmetik di `Store` → ubah `Settings` → tutup game → buka ulang & klik `Lanjutkan (Load)`.
  5. **Release Export:** Ekspor build Windows 64-bit (`builds/StarlightTales.exe`) menggunakan Godot 4.7.2, pastikan berjalan stabil di luar editor, lalu commit & buat git tag `v0.1.0-mvp`.
- **Definition of Done:** Game **Starlight Tales** dapat dimainkan penuh dari pendatang baru di `StarlightForest` (Lv. 1) hingga Lv. 100 mengalahkan Boss `Celestial Starlight Dragon`, audio & UI rapi, Save/Load utuh, dan tag `v0.1.0-mvp` ter-push ke `https://github.com/ekaprasetiahusen/Starlight.git`.

---

## Phase 8 — Multi-Race (`Human / Elf / Orc`), 8 Preset Karakter Cowok/Cewek & Pet ke-4 (`Starlight Puglin`)
- **Baca Sebelum Eksekusi:** `01_GAME_DESIGN_AND_SYSTEMS.md` (Bagian 1.1 & 8.1), `03_ASSET_AND_TOOL_PIPELINE.md` (Bagian 3.2).
- **Tujuan:** Menghidupkan seluruh 15 karakter humanoid lokal menjadi sistem **Multi-Preset Karakter & 3 Ras** (4 Cowok + 4 Cewek) serta mengaktifkan monster `Imp`/`Puglin` dan **Pet Universal ke-4 (`Starlight Puglin`)**.
- **Tugas:**
  1. Jalankan script Blender CLI untuk menambah 7 animasi & 4 socket pada `Elf_Female/Male` & `Orc_Female/Male` (65 bone) serta *chibify* 2.85 kepala + **recolor palet orisinal** + 7 animasi & 4 socket untuk `stark.blend` (*Crimson Vanguard*) & `frieren model.blend` (*Silver Sage*) + polesan dagu/animasi opsional `player_starlight_styled.glb`.
  2. Tambah animasi 55-bone untuk `imp.glb` & `puglin.glb`, bangun `pet_puglin_t1..t3.glb` (+`MountSeatSocket`), lalu tambahkan `.tres` ke `res://data/pets/` & `res://data/monsters/`.
  3. Perbarui `CharacterCreation.tscn` & `CharacterAppearanceApplier.gd` mendukung alur lengkap **Gender → 4 Preset Cowok / 4 Preset Cewek + Bonus Ras → Edit Rambut/Wajah/Set Kostum → Pilih Base Job**.
- **Definition of Done:** 8 Preset Karakter (Cowok/Cewek), 3 Ras, 6-Slot Costume Set, & Pet ke-4 `Starlight Puglin` berfungsi penuh + save lama v1 bermigrasi mulus ke v2 (`0 errors`); commit `phase-8: add 3 races, 8 character presets, modular costume sets, and 4th pet Puglin`.

---

## Phase 9 — Crafting, Starlight Farm, Cooking, Warehouse Bank, Upgrade Kota & 3 Bioma Ekspansi
- **Baca Sebelum Eksekusi:** `01_GAME_DESIGN_AND_SYSTEMS.md` (Bagian 8.4–8.5), `02_TECHNICAL_ARCHITECTURE.md` (Bagian 5 & 8).
- **Tujuan:** Memanfaatkan 20 tanaman `Nature Crops`, bangunan `RTS Lv.1–3`, dan 3 bioma penuh `Ultimate Nature` menjadi sistem ekonomi & eksplorasi kelas MMORPG.
- **Tugas:**
  1. Tambahkan `RecipeData.gd`, `CraftingSystem.gd`, `CraftingFarmModal.tscn` (Blacksmith Craft Epic/Legendary, Cooking Buff Food 30m, Gourmet Pet Food 2x Affinity, Alchemy Elixir/Protection Scroll), & `WarehouseModal.tscn` (Bank 120 slot).
  2. Bangun modul `scripts/extensions/farming/` di pinggir `SunnyHarbor` menggunakan 16 tanaman tambahan `Nature Crops Pack` + `Farm`/`Mine`/`Storage` & hubungkan ke Misi Logistik Kantor Pemerintah.
  3. Aktifkan **Progresi Visual Kota `SunnyHarbor`** (Balai Guild & Balai Kota berevolusi `RTS Lv.1 → Lv.2 → Lv.3` sesuai Guild Rank & Reputasi) + bangun **3 Zona Bioma Baru**: `SuncoastOasis` (Lv.15–22), `AmberGrove` (Lv.35–48 + Fire Imp), & `FrostpeakPass` (Lv.68–80).
- **Definition of Done:** Crafting, Farming/Cooking, Warehouse 120 slot, Upgrade Kota visual, dan 9 Zona Open-Field berjalan mulus tanpa error; commit `phase-9: implement crafting, farming/cooking, 120-slot warehouse, town upgrades, and 3 expansion biomes`.

---

## Phase 10 — Instanced Dungeons (3), World Boss, Monster Codex, Titles & Endless Starlight Tower (`v1.0.0-full`)
- **Baca Sebelum Eksekusi:** `01_GAME_DESIGN_AND_SYSTEMS.md` (Bagian 8.5), `04_UI_UX_AND_FIGMA_SPEC.md` (Frame 12).
- **Tujuan:** Menghadirkan konten endgame jangka panjang sehingga pemain Lv. 25–100+ selalu punya target berburu baru.
- **Tugas:**
  1. Tambahkan `DungeonData.gd`, `TitleData.gd`, `DungeonInstanceController.gd`, & `WorldBossScheduler.gd`; bangun **3 Instanced Dungeon** (`Slime Cavern Lv.25`, `Viper Crypt Lv.55`, `Celestial Citadel Raid Lv.90`) menggunakan interior `KayKit Dungeon 1.1` + `Dungeon Key` + peti `Legendary`.
  2. Bangun **Endless Starlight Tower (Lantai 1–50)** (`StarlightTower.tscn` + `TowerController.gd`) dengan eskalasi gelombang & Boss tiap 5 lantai.
  3. Bangun `CodexTitleModal.tscn` (**Monster Codex** bonus stat permanen `10/50/200 kill` + **Title & Achievement System**) dan lakukan QA penuh hingga export build rilis **`v1.0.0-full`**.
- **Definition of Done:** 3 Instanced Dungeon, World Boss timer, Starlight Tower 50 Lantai, Monster Codex & Title System lulus uji headless & QA end-to-end; tag `v1.0.0-full`.
