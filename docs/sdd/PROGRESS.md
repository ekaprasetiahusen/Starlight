# **Starlight Tales** — Execution Progress Tracker

> **Instruksi AI:** Selalu baca file ini di awal sesi dan perbarui setelah menyelesaikan setiap sub-tugas atau fase.

---

## Status Global
- **Terakhir Diperbarui:** `2026-12-15`
- **Fase Aktif:** `Phase 4 — World Zones (6 Maps Lv.1–100), Guild & Government Quests, Loot & Minimap`
- **Last Completed Phase:** `Phase 3 — Main Menu, 3D Character Creation, Settings/Store Modals, Player Movement, Real-Time Combat & HUD (Verified 0 Errors in Godot 4.7.2)`
- **Target Repo:** `https://github.com/ekaprasetiahusen/Starlight.git`
- **Godot Project Path:** `C:\Users\ADMIN\Documents\Create Game\Ide Game\Starlight Tales`
- **Godot Console CLI:** `C:\Users\ADMIN\Documents\Aplikasi\Godot_v4.7.2-stable_win64_console.exe` (`4.7.2.stable.official.ed1daf0bf`, wrapper `tools\godot_console.cmd`)
- **Figma MCP:** Aktif (`Devi Novita Sari`, Starter plan)
- **Last Verified Commit:** `phase-3 (local main)`

---

## Ringkasan Progres Fase

| Fase | Nama Fase | Status | Commit Hash | Catatan |
| :--- | :--- | :---: | :---: | :--- |
| **Phase 0** | Repo, Workspace & Godot 4.7.2 Bootstrap | `[x] Done` | `20f8a81` | Repo Git `Starlight` (`main`), `.gitignore`, `docs/sdd/`, `project.godot` (3D, 7 Collision Layer, full InputMap), `MainMenu.tscn`, `Main.tscn`, `toon_base.gdshader`, Godot import 0 error |
| **Phase 1** | Asset Pipeline (VRoid + Blender 5.3 → GLB) | `[x] Done` | `faaa5a2` | **191 model `.glb`/`.gltf` terverifikasi (`0 errors` di Godot 4.7.2):** 6 VRoid Chibi per-Job (`player_fighter/rogue/mage_m/f.glb`, 91–135 bone, 58 ShapeKeys, 4 socket, 7 anims) + prototipe `player_starlight_styled.glb` + 6 KayKit NPC (32 anims) + 12 monster + 9 evolusi Pet (+`MountSeatSocket`) + 53 senjata + 11 item + 79 aset dunia (`env_nature`, `env_town`, `env_ruins`) |
| **Phase 2** | Core Architecture & Data Layer (Change-Ready) | `[x] Done` | `e4e0df0` | 8 `Resource` schemas, 5 Autoloads (`EventBus`, `DataRegistry` auto-scan+overrides, `GameState`, `AudioManager`, `SaveManager` merge/migrate), `StatCalculator` & `DamageSystem`, **114 `.tres`** (21 Jobs, 45 Skills, 15 Monsters, 3 Universal Pets, 13 Items, 10 Quests, 6 Store, FeatureFlags) + `verify_data_layer.gd` **100% PASS** (`0 errors`) |
| **Phase 3** | Main Menu, Character Creation & Real-Time Combat | `[x] Done` | `phase-3` | `MainMenu` (diorama 3D + Continue/Load preview + New/Store/Settings/Exit), `CharacterCreation` (3 kolom + turntable 3D VRoid Chibi 360° + Gender & Base Job), `SettingsModal`, `StoreModal`, `Player` + `CameraRig` + `SkillExecutor` + 4 VFX (`SlashArc`, `Projectile`, `AoERing`, `FloatingDamage`), `Hud`, `PauseModal`, & arena playable `Main.tscn` (5 mob) — `verify_phase3.gd` **100% PASS (`0 errors`)** |
| **Phase 4** | World Maps (6 Zona Lv.1–100), Guild & Gov Quests | `[ ] Pending` | - | Bangun 6 scene (`StarlightForest` start → `SunnyHarbor` Guild & Gov → `SunnyMeadow` → `ShroomForest` → `StarlightRuins` → `AstralSanctum`) |
| **Phase 5** | 4-Tier Job Advancement (21 Jobs), Passives & 45 Skills | `[ ] Pending` | - | NPC Job Master (Lv.20/50/80), pohon Job 4-Tier, bonus stat & Passive Trait, weapon swap (+glow T4), 6-slot loadout |
| **Phase 6** | Universal Pet System (Evolution Lv.25/60 & Mount) | `[ ] Pending` | - | Pet bebas semua Job, Hatch Egg, Auto-Loot, Feed, Evolusi Lv.25/60 (Lv.100), **Mount (`M`) +45%/+75% speed & Quick Dismount** |
| **Phase 7** | Figma UI Polish, Audacity Audio, Boss Lv.100 & Export | `[ ] Pending` | - | Integrasi `Starlight.svg` + 8 frame Figma, SFX/BGM Audacity `.ogg`/`.wav`, Final Boss Celestial Starlight Dragon, Save/Load QA, export `.exe` |

---

## Checklist Detail Phase 0 & Phase 1 (Selesai)
- [x] Verifikasi seluruh toolchain lokal (`git`, `Godot_v4.7.2-stable_win64_console.exe`, `blender.exe`, `VRoidStudio.exe`, `Figma.exe` + MCP, `audacity.exe`)
- [x] Inisialisasi proyek `Starlight Tales` (`project.godot` 3D Forward+, 7 Collision Layer, InputMap lengkap, struktur *change-ready*)
- [x] Konversi & kurasi 191 model `.glb`/`.gltf` (`characters`, `npcs`, `monsters`, `pets`, `weapons`, `items`, `env_nature`, `env_town`, `env_ruins`) + `toon_base.gdshader`
- [x] Konversi `AvatarSample_A.vrm` (Cewek/Lyra) & `AvatarSample_C.vrm` (Cowok/Kael) via `tools/chibify_vroid_to_glb.py` → 6 karakter VRoid Chibi 2.85 kepala per-Job (`player_*_m/f.glb`) + uji impor bersih Godot 4.7.2 (`0 errors`)
- [x] Prototipe gaya anime ramping tanpa kacamata (`player_starlight_styled.glb`) via `tools/style_vrm_anime_hero.py` terimpor bersih di Godot 4.7.2 *(untracked / menunggu keputusan user untuk dipakai atau dipoles dagu)*
- [x] Sinkronisasi penuh seluruh dokumen SDD (`sdd/` & `Starlight Tales/docs/sdd/`) dengan inventaris aset aktual

## Checklist Detail Phase 2 (Selesai)
- [x] 8 `Resource` bertipe ketat di `scripts/resources/` (`JobData`, `SkillData`, `MonsterData`, `PetData`, `ItemData`, `QuestData`, `StoreItemData`, `FeatureFlags`)
- [x] 5 Autoload singletons terdaftar di `project.godot` (`EventBus`, `DataRegistry`, `GameState`, `AudioManager`, `SaveManager`)
- [x] `StatCalculator.gd` & `DamageSystem.gd` sesuai formula eksak SDD Lv. 1–100 + stacking passive Job + Pet Affinity & Mount Speed
- [x] Generator `tools/generate_data_tres.gd` → menghasilkan **114 file `.tres`** (`1` FeatureFlags, `21` Jobs, `45` Skills, `15` Monsters, `3` Universal Pets, `13` Items, `10` Quests, `6` Store Items) dengan seluruh path model 3D terverifikasi ada
- [x] Self-test headless `tools/verify_data_layer.gd` lulus 100% di Godot 4.7.2 (`exit code 0`, `0 errors`)

## Checklist Detail Phase 3 (Selesai)
- [x] `StarlightThemeHelper.gd` (palet pastel Celestia Luna) + `SettingsModal.tscn` + `StoreModal.tscn`
- [x] `MainMenu.tscn` dengan diorama 3D hidup, kartu preview Save (`Lanjutkan`), konfirmasi `Mulai Baru`, `Store`, `Settings`, & `Exit`
- [x] `CharacterCreation.tscn` & `CharacterAppearanceApplier.gd` (Gender Cowok/Cewek → `player_*_m/f.glb`, warna rambut, aksesori kepala, turntable 360°, preview 3 Base Job + 3 skill awal)
- [x] `Player.tscn` + `PlayerController.gd` + `CameraRig.gd` + `SkillExecutor.gd` + 4 VFX (`SlashArc`, `Projectile`, `AoERing`, `FloatingDamage`) + `TargetRingDecal` + mode Auto-Battle (`T`)
- [x] `Hud.tscn` (HP/MP/EXP, Target Bar, Hotbar `[LMB]`/`[1-5]`/`[R]`/`[Q]`/`[T]`, Combat Log) + `PauseModal.tscn` (`Esc`) + arena playable `Main.tscn` (5 mob aktif `TrainingMonster.gd`)
- [x] Uji integrasi headless `tools/verify_phase3.gd` lulus 100% (`0 errors`, `exit code 0`) di Godot 4.7.2

## Checklist Berikutnya (Phase 4)
- [ ] Bangun `MonsterBase.tscn` + `MonsterAI.gd`, `MobSpawner.gd`, `LootDrop.tscn`, `ZonePortal.gd`, & `NpcInteractable.gd`
- [ ] Susun 6 zona 3D penuh (`StarlightForest`, `SunnyHarbor` [Balai Guild + Kantor Pemerintah + Toko], `SunnyMeadow`, `ShroomForest`, `StarlightRuins`, `AstralSanctum`)
- [ ] Bangun `StatsModal.tscn`, `QuestBoardModal.tscn` (Guild & Gov + Repeatable), `BagShopModal.tscn`, & `Minimap.tscn`

---

## Log Keputusan & Issue Terbuka
- `2026-12-14`: SDD modular selesai dibuat & Phase 0 ter-commit (`20f8a81`).
- `2026-12-15`: Prototipe karakter prosedural Blender lama dihapus; diganti permanen dengan pipeline **VRoid Studio 2.17.1** (`player_fighter/rogue/mage_m/f.glb`, commit `faaa5a2`). Kesiapan aset 3D kini **~99%**.
- **Catatan Prototipe `player_starlight_styled.glb`:** Sudah terimpor di Godot (`0 errors`), namun jika ingin dijadikan model playable (bukan sekadar prototipe), ujung dagu perlu dihaluskan agar tidak terlalu lancip ke bawah + perlu ditambah 7 klip animasi gameplay & 4 socket.
- **Gap Tersisa (Non-Blocker untuk Phase 2–6):**
  1. **UI 2D (`res://assets/ui/`):** Masih kosong (ada `Starlight.svg` di root `Ide Game\` untuk logo); Phase 2–6 memakai fallback `StyleBoxFlat` pastel, dipoles Figma di Phase 7.
  2. **Audio BGM/SFX (`res://assets/audio/`):** Masih kosong; siapkan aset CC0 & olah di Audacity pada Phase 7.
  3. **Animasi Ekspansi *(Opsional)*:** `Elf/Orc` (`npcs/`) dan `Imp/Puglin` (`monsters/`) belum memiliki klip animasi (`0 anims`).
