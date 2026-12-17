# **Starlight Tales** — Software Design Document (SDD) Master Index

> **Dokumen ini dirancang modular agar dapat dibaca dan dieksekusi bertahap oleh AI Coding Agent** tanpa membebani konteks dalam satu sesi.

---

## 1. Identitas Proyek
| Field | Nilai |
| :--- | :--- |
| **Judul Resmi Game** | **Starlight Tales** *(terkunci)* |
| **Logo & Ikon Resmi** | Title Logo: `res://assets/ui/logo/starlight_tales_logo.png` (`929×593` ARGB transparan — bulan sabit emas, kristal bintang biru bersayap, tipografi emas **STARLIGHT** + pita biru **TALES**)<br>App Icon: `res://assets/ui/logo/starlight_tales_icon.png` (`512×512`) & `res://icon.png` (`config/icon`)<br>Horizontal Banner: `res://assets/ui/logo_starlight.png` (`1024×260`) |
| **Konsep Cerita** | Pendatang baru tiba di Dunia Starlight — mulai di **Hutan Starlight (`StarlightForest`)**, lalu masuk ke **Kota `SunnyHarbor`** (Balai Guild & Kantor Pemerintah) |
| **Genre** | **Full-Scale 3D Stylized Fantasy Open-Field Action RPG** (Real-Time Non Turn-Based, MMORPG-Grade Systems ala Celestia Luna) |
| **Skala Game (SDD v3.0)** | **Multi-Preset Gender & Ras (11 Model Player / 7 Preset)**, **11-Slot Gear + 6-Slot Kostum Set Modular**, **4-Tier Job (21 Job, 45 Skill)**, **Hunting Loot 6 Rarity + Random Affixes**, **Tempa Senjata/Armor `+1`–`+7` (`+10`) Menyala + Gem Socket**, **Crafting/Farming/Cooking**, **4 Pet Universal + Mount (`Starlight Bird`, `Starlight Pegasus`, `Moon Wing`, `Luna Drake`)**, **50 Quest Lv.1–100 (20 Main, 18 Side, 12 Daily)**, **9 Zona Open-Field + 3 Instanced Dungeon + World Boss + Starlight Tower (50 Lantai)** |
| **Inspirasi Utama** | Celestia Luna (progresi Job bercabang, Pet pendamping + Auto-Loot + Evolusi, dunia cerah) |
| **Target Platform** | Windows PC (MVP utama, kontrol WASD + Mouse + Hotkey `1–5`, `R` Ult, `Q`, `Space`, `AUTO`) |
| **Repository GitHub** | https://github.com/ekaprasetiahusen/Starlight.git |
| **Direktori Aset Mentah** | `C:\Users\ADMIN\Documents\Create Game\Ide Game` |
| **Direktori Proyek Game** | `C:\Users\ADMIN\Documents\Create Game\Ide Game\Starlight Tales` *(folder proyek & clone/init repo GitHub)* |

---

## 2. Lingkungan & Toolchain Lokal (Wajib Dipatuhi AI)
| Tool | Path Eksak di PC | Peran dalam Pipeline |
| :--- | :--- | :--- |
| **Godot Engine 4.7.2** | GUI: `C:\Users\ADMIN\Documents\Aplikasi\Godot_v4.7.2-stable_win64.exe`<br>CLI/Log: `C:\Users\ADMIN\Documents\Aplikasi\Godot_v4.7.2-stable_win64_console.exe` *(helper proyek: `tools\godot_console.cmd`)* | Game engine 3D utama (`4.7.2.stable.official`), GDScript 2.0, scene, shader, headless import/log error langsung di terminal, export Windows `.exe` |
| **Blender 5.3.0** | `C:\Program Files\Blender Foundation\Blender 5.3\blender-launcher.exe` *(CLI headless: `C:\Program Files\Blender Foundation\Blender 5.3\blender.exe`)* | Konversi batch `.blend`/`.fbx` → `.glb`, upgrade material 2017 → `Principled BSDF`, auto-chibify VRoid (`tools/chibify_vroid_to_glb.py`), & evolusi pet + `MountSeatSocket` |
| **VRoid Studio 2.17.1** | `C:\Users\ADMIN\AppData\Local\Programs\VRoidStudio\2.17.1\VRoidStudio.exe` | Pembuatan karakter 3D anime berkualitas tinggi (mata anime + kedip 58 Shape Keys, 5 jari, rambut berlapis) → ekspor `.vrm` (`AvatarSample_A/C.vrm`) lalu dikonversi ke 6 karakter Chibi 2.85 kepala per-Job via `tools/chibify_vroid_to_glb.py` atau gaya anime ramping via `tools/style_vrm_anime_hero.py` |
| **Figma Desktop + Figma MCP** | `C:\Users\ADMIN\AppData\Local\Figma\app-126.8.18\Figma.exe` + **Figma MCP aktif** (`Devi Novita Sari`, Starter plan) | Desain 12 frame UI 2D (`StarlightTales_UI`), inspeksi konteks/variabel/screenshot via MCP, ekspor PNG `@2x` ke `res://assets/ui/` |
| **Audacity** | `C:\Program Files (x86)\Audacity\audacity.exe` | Trim, normalize, noise-cleanup, dan ekspor audio BGM (`.ogg`) & SFX (`.wav`/`.ogg`) |
| **Git / GitHub** | `git` CLI → `https://github.com/ekaprasetiahusen/Starlight.git` | Version control per fase (1 fase = minimal 1 commit bersih yang terverifikasi) |

---

## 3. Peta Modul Dokumen SDD (Urutan Baca AI)
Baca dokumen sesuai kebutuhan fase agar hemat konteks:

1. **`00_MASTER_INDEX.md`** *(file ini)* — Gambaran besar, path toolchain, dan aturan eksekusi AI.
2. **`PROGRESS.md`** — Status terkini (fase mana yang sudah selesai, commit terakhir, *blocker*, dan fase berikutnya). **WAJIB dibaca pertama kali di setiap sesi baru.**
3. **`CHANGE_LOG.md`** — Catatan perubahan desain tengah jalan (*mid-dev changes*) dan slot ekstensi arsitektur. **Wajib dicek & diperbarui setiap ada perubahan desain.**
4. **`01_GAME_DESIGN_AND_SYSTEMS.md`** — Mekanik gameplay *real-time*, formula EXP & stat, pohon Job 4-tier + tabel skill, sistem Pet & Mount, daftar monster/boss, loot, dan ekonomi.
5. **`02_TECHNICAL_ARCHITECTURE.md`** — Arsitektur Godot 4.7.2 *change-ready*, struktur folder `res://`, Autoload singletons, *scene tree*, skema `Resource`, state machine combat & AI, serta format Save JSON bermigrasi.
6. **`03_ASSET_AND_TOOL_PIPELINE.md`** — Inventaris eksak **346 model 3D `.glb`/`.gltf` terverifikasi (`103/103 PASS`)** di `Starlight Tales\assets\models\` (11 Player 12-anim, 18 NPC Chibi, 24 Monster Smooth+Elite, 12 Cute Pet & Mount, 60 Senjata incl. 7 Mythic Naga, 21 Item, 179 Lingkungan Cozy Chibi/Bioma/Crops/Interior), **4 shader**, **9 VFX**, **12 scene map**, **58 audio CC0 (`25 BGM + 33 SFX`)**, logo/ikon resmi, & **178 `.tres`**.
7. **`04_UI_UX_AND_FIGMA_SPEC.md`** — Spesifikasi detail layout HUD & 12 frame modal UI untuk dibuat di Figma dan diimplementasikan sebagai `Control` scene di Godot.
8. **`05_PHASED_EXECUTION_ROADMAP.md`** — Panduan eksekusi bertahap **Fase 0 s/d Fase 10** lengkap dengan daftar file acuan, langkah atomik, perintah verifikasi CLI, dan *Definition of Done (DoD)*.
9. **`06_STORY_LORE_AND_DIALOGUES.md`** — World Lore (*The Shattered Starcore*), profil 14 NPC Chibi, Prolog 4-slide, naskah dialog lengkap **20 Chapter Main Quest (`Act I – Act V`)**, & Ending Epilogue (tertanam di `data/quests/*.tres` & `data/config/story_cutscenes.json`).
10. **`ASSET_CHECKLIST.md` & `PRE_PRODUCTION_AUDIT.md`** — Checklist pemantauan status kesiapan setiap domain aset 3D, shader, UI, audio CC0, & data layer.

---

## 4. Protokol Eksekusi Bertahap untuk AI
Setiap kali pengguna meminta AI melanjutkan pembangunan game (misalnya: *"Lanjutkan eksekusi SDD Fase X"*):

1. **Orientasi Cepat:** Baca `00_MASTER_INDEX.md` dan `PROGRESS.md` terlebih dahulu untuk mengetahui posisi saat ini.
2. **Baca Modul Terkait Saja:** Buka `05_PHASED_EXECUTION_ROADMAP.md` pada bagian fase target, lalu baca hanya bagian spesifik dari `01`–`04` yang dirujuk oleh fase tersebut.
3. **Kerjakan Maksimal 1 Fase per Sesi (atau 1 Sub-Milestone):** Jangan melompat ke fase berikutnya sebelum *Definition of Done* fase berjalan terpenuhi.
4. **Verifikasi Otomatis Sebelum Commit:**
   - Jalankan Godot headless check (`--headless --quit` / import & script validation) untuk memastikan tidak ada parse error atau broken resource path.
   - Uji fitur secara fungsional bila tersedia.
5. **Update Tracker & Git:**
   - Perbarui `PROGRESS.md` (centang tugas selesai, catat file baru & catatan teknis).
   - Commit perubahan ke branch kerja / `main` dengan format pesan: `phase-X: <ringkasan singkat>`.
   - Jangan pernah mem-push aset `.zip` mentah atau file sementara besar ke GitHub (pastikan `.gitignore` aktif).

---

## 5. Prinsip Desain Inti (Jangan Dilanggar Saat Implementasi)
- **Strict Real-Time Open-Field Action:** Tidak ada transisi layar battle, tidak ada *turn order*, tidak ada grid taktis. Pemain bebas bergerak dan langsung memukul monster yang ditemui di map.
- **Auto-Battle adalah Opsional:** Manual control (WASD + klik/tombol skill + Dash) harus terasa responsif terlebih dahulu; tombol `AUTO` hanyalah AI pembantu *grinding* santai.
- **Data-Driven & Change-Ready:** Semua angka Job, Skill, Monster, Pet, dan Item disimpan sebagai Godot `Resource` (`.tres`) yang dimuat otomatis via folder scan di `DataRegistry` — bukan *hardcode*. Fitur tambahan di tengah jalan ditempatkan di `res://scripts/extensions/`, dikontrol via `FeatureFlags`, dan dijamin aman bagi save lama lewat `SaveManager.merge_defaults()`.
- **Scope Besar Bertahap (Modular Phase 0–10, Zero Breaking Change):** Phase 0–3 fondasi sudah selesai; **Phase 4–7** menuntaskan Core Playable RPG (6 Zona, Hunting Loot 6 Rarity, Tempa `+1`–`+7` Menyala, 4-Tier Job, Pet Mount, Figma UI & Audacity Audio); **Phase 8–10** menuntaskan ekspansi besar (*Multi-Race 8 Preset Karakter, 11-Slot Equipment & Kostum Set Modular, Crafting/Farming/Warehouse, 3 Bioma Baru, 3 Instanced Dungeon, World Boss, Monster Codex, & Starlight Tower 50 Lantai*).
