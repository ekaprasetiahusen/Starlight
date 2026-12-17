# Starlight Tales — Living Change Log & Future Extension Slots

> **Fungsi File Ini:** Mencatat setiap perubahan desain, penambahan fitur, atau revisi di tengah pengembangan agar AI di sesi berikutnya selalu mengikuti keputusan terbaru tanpa konflik dengan fase yang sudah berjalan.

---

## Aturan Perubahan Tengah Jalan (Mid-Dev Change Protocol)
1. **Catat Dulu di Sini:** Setiap perubahan mekanik/konten dicatat pada tabel **Change Log** beserta tanggal dan file SDD yang terdampak.
2. **Tambah Data Tanpa Ubah Kode Inti:** Penambahan Job, Skill, Pet, Monster, Item, Store, atau Quest cukup menambah file `.tres` baru di `res://data/<kategori>/` — `DataRegistry` memuatnya otomatis saat startup.
3. **Jaga Kompatibilitas Save:** Setiap penambahan field baru di `GameState` wajib diberi nilai default di `SaveManager.merge_defaults()` agar file save lama tidak error.
4. **Gunakan Slot Ekstensi:** Sistem baru yang muncul di tengah jalan (misal *Crafting*, *Housing*, *Party/Multiplayer*, *Dungeon Raid*, *Guild War*, *Fishing*) ditempatkan sebagai modul terpisah di `res://scripts/extensions/<nama_fitur>/` dan dihubungkan lewat `EventBus` + `FeatureFlags`.

---

## Slot Ekstensi yang Sudah Disiapkan di Arsitektur
| Slot / Direktori | Fungsi untuk Perubahan Masa Depan |
| :--- | :--- |
| `res://data/config/feature_flags.tres` | Menyalakan/mematikan fitur eksperimental atau WIP dengan aman |
| `res://data/overrides/` | Menimpa angka balancing (EXP, drop rate, damage) tanpa mengedit `.tres` utama |
| `res://scripts/extensions/` | Rumah modul fitur tambahan di tengah jalan (Crafting, Mount Skin, Dungeon, Multiplayer, dll.) |
| `Player` Sockets (`Head`, `Back`, `RightHand`, `LeftHand`) | Tempat instan pasang aksesoris/sayap/senjata baru tanpa ubah rig |
| `Pet` Socket (`MountSeatSocket`) | Tempat duduk karakter saat menunggangi Pet Stage 2 / Stage 3 |

---

## Riwayat Perubahan (Change Log)
| Tanggal | ID | Perubahan | Dokumen Terdampak |
| :--- | :---: | :--- | :--- |
| 2026-12-14 | `CHG-001` | Penetapan sistem combat **Real-Time Open-Field Action** (non *turn-based*). | `00`, `01`, `02`, `04`, `05` |
| 2026-12-14 | `CHG-002` | Penambahan alur awal **Main Menu** (Mulai Baru, Lanjutkan/Load, Pengaturan, Store, Keluar) + **Character Creation & Pilih Base Job**. | `01`, `02`, `03`, `04`, `05` |
| 2026-12-14 | `CHG-003` | Peningkatan **Max Level → 100**, perluasan menjadi **4 Tier Job (21 Job, 45 Skill Aktif, 21 Passive Trait)**, hotbar **6 slot (`[1]–[5]` + `[R]`)**, dan zona endgame `AstralSanctum`. | `00`, `01`, `02`, `03`, `04`, `05` |
| 2026-12-14 | `CHG-004` | Kunci judul resmi **`Starlight Tales`**, prolog pendatang baru di **Hutan Starlight (`StarlightForest`)**, serta Kota `SunnyHarbor` dengan **Balai Guild** & **Kantor Pemerintah** (*Guild Quest* + *Government Quest*). | `00`, `01`, `02`, `03`, `04`, `05` |
| 2026-12-14 | `CHG-005` | Menambahkan arsitektur **Change-Ready** (`CHANGE_LOG.md`, `extensions/`, `FeatureFlags`, auto-scan `DataRegistry`, `SaveManager` migration) + aturan **Pet Universal untuk semua Job** & **Pet Mount (dapat ditunggangi mulai Evolusi Stage 2 / Lv. 25)**. | `00`, `01`, `02`, `03`, `04`, `05`, `CHANGE_LOG` |
| 2026-12-14 | `CHG-006` | Penetapan folder proyek resmi di `C:\Users\ADMIN\Documents\Create Game\Ide Game\Starlight Tales`, verifikasi penuh **3D** (Godot 4.7.2 `_console.exe` + `tools\godot_console.cmd`), dan integrasi **Figma MCP** (`Devi Novita Sari`). | `00`, `03`, `05`, `PROGRESS`, `PRE_PRODUCTION_AUDIT` |
| 2026-12-14 | `CHG-007` | Adopsi aset baru **`KayKit_Adventurers_2.0_FREE`** (6 karakter `.glb` + 26 animasi), **`KayKit_FantasyWeaponsBits_1.0_FREE`** (31 senjata `.gltf`), **`KayKit_Dungeon_Pack_1.1_FREE`** (211 dungeon `.gltf`), plus katalog `Characters - Fantasy Races Kit` & `Bestiary` (catatan: butuh tambah animasi). | `03`, `PRE_PRODUCTION_AUDIT`, `CHANGE_LOG` |
| 2026-12-15 | `CHG-008` | Penggantian permanen prototipe karakter prosedural dengan pipeline **VRoid Studio 2.17.1** (`tools/chibify_vroid_to_glb.py`): menghasilkan **6 karakter utama Chibi 2.85 kepala per-Job Cowok/Cewek** (`player_fighter/rogue/mage_m/f.glb`, 91–135 bone, *continuous skinned mesh*, 58 Facial Shape Keys, 4 socket, 7 animasi incl. genggaman 5 jari) + prototipe opsional anime ramping `player_starlight_styled.glb`. `KayKit_Adventurers` (+`Rig_Medium_CombatMount.glb`, 32 animasi total) kini bertugas sebagai NPC/Guard beranimasi. | `00`, `02`, `03`, `05`, `PRE_PRODUCTION_AUDIT`, `PROGRESS`, `CHANGE_LOG` |
| 2026-12-15 | `CHG-009` | Sinkronisasi penuh seluruh dokumen SDD dengan inventaris aset aktual pasca-Phase 1 (**191 model 3D `.glb`/`.gltf`** terverifikasi `0 errors` di Godot 4.7.2 + 7 script otomasi `tools/` + katalog aset sumber baru `Starlight.svg`, `Kael/Lyra.vroid`, `frieren`, `stark`). Status kesiapan aset 3D naik menjadi **~99%** (hanya tersisa UI 2D Figma, Audio Audacity, VFX in-engine, & animasi opsional `Elf/Orc`/`Imp/Puglin`). | `00`, `02`, `03`, `05`, `PRE_PRODUCTION_AUDIT`, `PROGRESS`, `CHANGE_LOG` |
| 2026-12-15 | `CHG-010` | **SDD v2.0 — Audit Utilisasi Penuh 750+ Aset Lokal & Blueprint Ekspansi Phase 8:** Menambahkan Sistem **3 Ras (`Human / Starlight Elf / Iron Orc`)**, **6 Mentor Job KayKit**, **2 Legendary Chibi NPC/Hero** (*recolor* orisinal dari `stark`/`frieren`), **Pet Universal ke-4 (`Starlight Puglin`) + Monster `Imp`/`Puglin`**, **Training Ground (`Dummy`/`Target`/`Bridge`/`Well`) & `AnimatedChest`**, **Starlight Farm & Cooking (16 tanaman Crops)**, **Upgrade Visual Kota `SunnyHarbor` (RTS Lv.1–3)**, serta **3 Bioma Ekspansi** (`SuncoastOasis`, `AmberGrove`, `FrostpeakPass`). | `01`, `03`, `05`, `CHANGE_LOG` |
| 2026-12-15 | `CHG-011` | **SDD v3.0 — Full-Scale MMORPG Edition (Phase 0–10):** Peningkatan skala penuh meliputi (1) **Multi-Preset Karakter Cowok/Cewek (4+4 preset)** & **11-Slot Equipment + 6-Slot Modular Costume Set** (*Top, Bottom, Gloves, Boots, Head, Back* + 2/4/6-Pc Set Bonus), (2) **Hunting Loot 6 Rarity + Random Affixes + Loot Beam**, (3) **Blacksmith Tempa `+1..+7` (`+10`) dengan Aura Senjata Menyala** (*Blue → Violet → Gold → Celestial*) + **Gem Socket + Salvage + Transmog**, (4) **Crafting/Farming/Cooking & Warehouse Bank 120 Slot**, (5) **9 Zona Open-Field + 3 Instanced Dungeon + World Boss + Monster Codex + Titles + Endless Starlight Tower (50 Lantai)**, serta Save Schema v2 bermigrasi otomatis. | `00`, `01`, `02`, `03`, `04`, `05`, `PRE_PRODUCTION_AUDIT`, `PROGRESS`, `CHANGE_LOG` |
| 2026-12-16 | `CHG-012` | **Branding & Logo Resmi Starlight Tales:** Penambahan dan integrasi aset logo resmi **`res://assets/ui/logo/starlight_tales_logo.png`** (`929×593` ARGB transparan: bulan sabit emas, kristal bintang biru bersayap, tipografi emas *STARLIGHT* & pita biru *TALES*) pada `MainMenu.tscn`, ikon aplikasi **`res://assets/ui/logo/starlight_tales_icon.png`** (`512×512`) & `res://icon.png` (`config/icon` di `project.godot`), serta banner horizontal `res://assets/ui/logo_starlight.png` (`1024×260`). | `00`, `02`, `03`, `04`, `PRE_PRODUCTION_AUDIT`, `PROGRESS`, `CHANGE_LOG` |
| 2026-12-17 | `CHG-013` | **Sinkronisasi Penuh Aset Modernized (`346 Model 3D`, `58 Audio CC0`, `4 Shader`, `12 Map`, `178 .tres`):** (1) **11 Karakter Player** (7 Preset, 12 animasi penuh + 4 socket; `Orc` khusus NPC), (2) **18 NPC Chibi** (`6 Human` + `8 Unik Non-Player` + `4 Elf/Orc`), (3) **24 Monster** (`12 Chibi Smooth` + Aqua Blue Slime `#4ED8FF` + `12 Varian Elite Ganas`), (4) **Penggantian Pet Slime/Puglin → 12 Pet & Mount Lucu** (`Starlight Bird`, `Starlight Pegasus`, Smooth `Moon Wing`, Smooth `Luna Drake` + pelana jelas & `MountSeatSocket`), (5) **60 Senjata** (`53 PBR` normalisasi + `7 Senjata Mythic Naga`), (6) **49 Aset Kota `SunnyHarbor` Cozy Chibi Smooth** + **12 Scene Map (`scenes/maps/`)** + `stylized_water` & `terrain_road_blend` shader, (7) **58 Audio CC0 Asli (`25 BGM + 33 SFX`)**, dan (8) **Ekspansi 50 Quest Lv.1–100 (`20 Main`, `18 Side`, `12 Daily`)** + 27 Monster & 24 Item `.tres` (`103/103 PASS` Blender + `0 errors` Godot 4.7.2). | Seluruh Dokumen SDD (`00`–`05`, `ASSET_CHECKLIST`, `PRE_PRODUCTION_AUDIT`, `PROGRESS`, `CHANGE_LOG`) |
