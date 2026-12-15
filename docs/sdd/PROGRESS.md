# **Starlight Tales** — Execution Progress Tracker

> **Instruksi AI:** Selalu baca file ini di awal sesi dan perbarui setelah menyelesaikan setiap sub-tugas atau fase.

---

## Status Global
- **Fase Aktif:** `Phase 2 — Core Architecture & Data Layer (Change-Ready)`
- **Last Completed Phase:** `Phase 1 — Asset Pipeline & 6 VRoid Chibi Per-Job Characters (Verified 0 Errors in Blender & Godot 4.7.2)`
- **Target Repo:** `https://github.com/ekaprasetiahusen/Starlight.git`
- **Godot Project Path:** `C:\Users\ADMIN\Documents\Create Game\Ide Game\Starlight Tales`
- **Godot Console CLI:** `C:\Users\ADMIN\Documents\Aplikasi\Godot_v4.7.2-stable_win64_console.exe` (`4.7.2.stable.official.ed1daf0bf`, wrapper `tools\godot_console.cmd`)
- **Figma MCP:** Aktif (`Devi Novita Sari`, Starter plan)
- **Last Verified Commit:** `phase-1 (local main)`

---

## Ringkasan Progres Fase

| Fase | Nama Fase | Status | Commit Hash | Catatan |
| :--- | :--- | :---: | :---: | :--- |
| **Phase 0** | Repo, Workspace & Godot 4.7.2 Bootstrap | `[x] Done` | `20f8a81` | Repo Git `Starlight` (`main`), `.gitignore`, `docs/sdd/`, `project.godot` (3D, 7 Collision Layer, full InputMap), `MainMenu.tscn`, `Main.tscn`, `toon_base.gdshader`, Godot import 0 error |
| **Phase 1** | Asset Pipeline (Blender → GLB) & VRoid Chibi Rig | `[x] Done` | `phase-1` | 6 karakter VRoid Chibi 2.85 kepala per-Job (`player_fighter/rogue/mage_m/f.glb`, 91–135 bone, continuous skinned mesh, Face ShapeKeys, 4 socket, 7 animasi + genggaman 5 jari) + 260 aset dunia/monster/pet/senjata terimport bersih di Godot 4.7.2 (`0 error`) |
| **Phase 2** | Core Architecture & Data Layer (Change-Ready) | `[ ] Pending` | - | `EventBus`, auto-scan `DataRegistry`, `FeatureFlags`, `SaveManager` (migration + Settings), 21 Job/45 Skill/15 Mob/Pet/Store |
| **Phase 3** | Main Menu, Character Creation & Real-Time Combat | `[ ] Pending` | - | `MainMenu` (New/Load/Settings/Store/Exit), `CharacterCreation` (+Base Job → `StarlightForest`), WASD/Dash, HUD `[1-5][R]` |
| **Phase 4** | World Maps (6 Zona Lv.1–100), Guild & Gov Quests | `[ ] Pending` | - | Bangun 6 scene (`StarlightForest` start → `SunnyHarbor` Guild & Gov → `SunnyMeadow` → `ShroomForest` → `StarlightRuins` → `AstralSanctum`) |
| **Phase 5** | 4-Tier Job Advancement (21 Jobs), Passives & 45 Skills | `[ ] Pending` | - | NPC Job Master (Lv.20/50/80), pohon Job 4-Tier, bonus stat & Passive Trait, weapon swap (+glow T4), 6-slot loadout |
| **Phase 6** | Universal Pet System (Evolution Lv.25/60 & Mount) | `[ ] Pending` | - | Pet bebas semua Job, Hatch Egg, Auto-Loot, Feed, Evolusi Lv.25/60 (Lv.100), **Mount (`M`) +45%/+75% speed & Quick Dismount** |
| **Phase 7** | Figma UI Polish, Audacity Audio, Boss Lv.100 & Export | `[ ] Pending` | - | Integrasi 8 frame Figma, SFX/BGM Audacity `.ogg`, Final Boss Celestial Starlight Dragon, Save/Load QA, export `.exe` |

---

## Checklist Detail Fase 0 (Selesai)
- [x] Verifikasi tool lokal (`git`, `Godot_v4.7.2-stable_win64_console.exe`, `blender.exe`, `Figma.exe` + Figma MCP, `audacity.exe`, `VRoidStudio.exe`)
- [x] Buat folder proyek `C:\Users\ADMIN\Documents\Create Game\Ide Game\Starlight Tales` + helper `tools\godot_console.cmd`
- [x] Inisialisasi repo Git `https://github.com/ekaprasetiahusen/Starlight.git` (`main`) di `Starlight Tales`
- [x] Salin folder `sdd/` ke dalam repo `Starlight Tales\docs\sdd\`
- [x] Buat `.gitignore` khusus Godot 4 + Blender + OS
- [x] Inisialisasi `project.godot` (Godot 4.7.2, Forward+, 1280×720, 7 Collision Layer 3D, full InputMap termasuk `[1-5]`, `[R]`, `[M]`)
- [x] Buat kerangka direktori `res://` (*change-ready*: `data/config`, `data/overrides`, `scripts/extensions`), `toon_base.gdshader`, `MainMenu.tscn`, `Main.tscn`
- [x] Verifikasi buka/import headless dengan `Godot_v4.7.2-stable_win64_console.exe --headless --import` (`191 aset, 0 error`)
- [x] Commit awal (`phase-0: initialize Starlight Tales Godot 4.7.2 project and SDD`)

## Checklist Berikutnya (Phase 2)
- [x] Ekspor `AvatarSample_A.vrm` (Cewe) & `AvatarSample_C.vrm` (Cowo) dari VRoid Studio 2.17.1 → konversi ke 6 karakter per-Job (`player_fighter/rogue/mage_m/f.glb`) & import bersih di Godot 4.7.2
- [ ] Mulai Phase 2: Autoload singletons (`EventBus`, `DataRegistry`, `GameState`, `AudioManager`, `SaveManager`) & 8 Resource schemas + `.tres` data layer (21 Job, 45 Skill, 15 Monster, 3 Pet, 8 Quest, Store)

---

## Log Keputusan & Issue Terbuka
- `2026-12-14`: SDD modular selesai dibuat berdasarkan inventaris nyata 9 pack aset Quaternius di `C:\Users\ADMIN\Documents\Create Game\Ide Game`.
- **Gap Aset Tercatat:** Belum ada model 3D humanoid *chibi* untuk Player & NPC di folder `Ide Game` → diselesaikan di Phase 1 (generate/rig via Blender script atau tambah pack *KayKit Adventurers* / *Quaternius Modular Characters*).
- **Gap Audio Tercatat:** Belum ada file BGM/SFX di folder `Ide Game` → siapkan aset CC0 (Pixabay/Freesound) & proses di Audacity pada Phase 7 (placeholder audio disiapkan lebih awal jika perlu).
