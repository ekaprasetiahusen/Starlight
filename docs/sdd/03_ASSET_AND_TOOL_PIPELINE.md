# 03 — Asset Inventory & Tool Pipeline Specification (**Starlight Tales**)

> **Terakhir Diperbarui:** 2026-12-17 *(Sinkronisasi Penuh — **346 model 3D `.glb`/`.gltf`**, **4 shader**, **9 VFX**, **12 scene map**, **logo/ikon resmi**, **58 audio CC0 [`25 BGM + 33 SFX`]**, & **178 `.tres`** terverifikasi `103/103 PASS` Blender & `0 errors` Godot 4.7.2)*

Dokumen ini mendefinisikan alur kerja otomatis antar aplikasi lokal (**VRoid Studio 2.17.1**, **Blender 5.3.0**, **Godot 4.7.2**, **Figma Desktop + MCP**, **Audacity**, **Git**) serta inventaris eksak **346 model 3D `.glb`/`.gltf` terverifikasi**, **4 shader**, **9 VFX scene**, **12 map scene**, **logo/ikon resmi**, dan **58 file audio CC0** yang sudah siap pakai di `C:\Users\ADMIN\Documents\Create Game\Ide Game\Starlight Tales\assets\`.

---

## 1. Referensi Perintah CLI Toolchain Lokal & Script Pipeline

> **Catatan Windows PowerShell 5.1:** Selalu kutip path yang mengandung spasi menggunakan `& "path"`. Untuk Blender headless gunakan `blender.exe` di folder yang sama dengan `blender-launcher.exe`.

| Tool | Executable Path | Peran & Contoh Penggunaan AI / CLI |
| :--- | :--- | :--- |
| **Godot 4.7.2 CLI (Log Error)** | `C:\Users\ADMIN\Documents\Aplikasi\Godot_v4.7.2-stable_win64_console.exe` *(wrapper: `tools\godot_console.cmd`)* | `& "C:\Users\ADMIN\Documents\Aplikasi\Godot_v4.7.2-stable_win64_console.exe" --path "C:\Users\ADMIN\Documents\Create Game\Ide Game\Starlight Tales" --headless --import` |
| **Godot Run Game (GUI)** | `C:\Users\ADMIN\Documents\Aplikasi\Godot_v4.7.2-stable_win64.exe` | `& "C:\Users\ADMIN\Documents\Aplikasi\Godot_v4.7.2-stable_win64.exe" --path "C:\Users\ADMIN\Documents\Create Game\Ide Game\Starlight Tales"` |
| **VRoid Studio 2.17.1** | `C:\Users\ADMIN\AppData\Local\Programs\VRoidStudio\2.17.1\VRoidStudio.exe` | Pembuatan avatar anime organik (1 continuous mesh, 5 jari, mata putih+iris, 58 Shape Keys ekspresi) → ekspor `.vrm` (`AvatarSample_A.vrm`, `AvatarSample_C.vrm`, `Kael.vroid`, `Lyra.vroid`) |
| **Blender 5.3.0 CLI & GUI** | CLI: `C:\Program Files\Blender Foundation\Blender 5.3\blender.exe`<br>GUI: `...\blender-launcher.exe` | Ekspor batch Quaternius, konversi `.vrm` → Chibi/Anime `.glb`, pembuatan evolusi Pet + `MountSeatSocket`, animasi combat KayKit, & verifikasi aset |
| **Figma Desktop + MCP** | `C:\Users\ADMIN\AppData\Local\Figma\app-126.8.18\Figma.exe` + **Figma MCP** (`Devi Novita Sari`) | Desain UI 2D (8 frame `StarlightTales_UI`), inspeksi konteks/screenshot/variable lewat MCP, ekspor PNG `@2x` ke `res://assets/ui/` |
| **Audacity** | `C:\Program Files (x86)\Audacity\audacity.exe` | Trim, normalize `-14 LUFS` (BGM `.ogg`) / `-6 dB` (SFX `.wav`) |
| **Git** | `git` (PATH, `2.50.0.windows.1`) | Remote: `https://github.com/ekaprasetiahusen/Starlight.git` (branch `main`) |

### Script Otomatis Tersedia di `Starlight Tales\tools\`
| Script | Fungsi |
| :--- | :--- |
| `tools/chibify_vroid_to_glb.py` | Mengonversi `AvatarSample_A/C.vrm` menjadi 6 karakter VRoid Chibi 2.85 kepala per-Job (`player_*_m/f.glb`) + 4 socket & 12 animasi |
| `tools/style_vrm_anime_hero.py` | Transformasi `AvatarSample_C.vrm` menjadi `player_starlight_styled.glb` (Chibi 2.85 kepala, 135 bone, 58 Shape Keys, 12 animasi & 4 socket) |
| `tools/build_human_chibi_npcs.py` | Membangun **6 NPC Human Chibi** (`npc_guild_master`, `npc_governor`, `npc_blacksmith`, `npc_quest_receptionist`, `npc_potion_merchant`, `npc_forest_guide`) |
| `tools/build_unique_chibi_npcs.py` | Membangun **8 NPC Chibi Unik Non-Player** (wajah & siluet berbeda dari Player, 4 socket, 3–4 animasi) |
| `tools/chibify_and_smooth_monsters.py` | Chibify (`0.48–1.90m`) + weld + Catmull-Clark Subsurf & Smooth Shading **12 monster dasar** (+Aqua Blue Slime `#4ED8FF`) |
| `tools/build_elite_fierce_monsters.py` | Membangun **12 monster varian Elite/Ganas** (`1.20–1.28×`, warna ganas menyala + tanduk/mahkota/kristal/halo bone-parented) |
| `tools/build_cute_pets_and_mounts.py` | Membangun **12 Pet & Mount lucu** (`pet_bird`, `pet_pegasus`, smooth `pet_bat`, smooth `pet_dragon` T1–T3 + pelana jelas & `MountSeatSocket`) |
| `tools/build_dragon_weapons.py` | Membangun **7 senjata Mythic Naga** + normalisasi skala 8 senjata Quaternius (`1.28–2.55m`) |
| `tools/polish_sunnyharbor_town.py` | Penghalusan **49 bangunan & prop `SunnyHarbor`** (Cozy Chibi Smooth + palet pastel + jembatan berlentera) |
| `tools/install_cc0_audio.py` | Mengonversi & memasang **58 file audio CC0** (`25 BGM` + `33 SFX`) ke `assets/audio/` |
| `tools/generate_data_tres.gd` | Generator otomatis **178 file data `.tres`** (`21` Jobs, `45` Skills, `27` Monsters, `4` Pets, `24` Items, `50` Quests, `6` Store, `1` Config) |
| `tools/verify_all_assets.py` | Audit otomatis seluruh **103 aset kunci `.glb`** via Blender CLI (**103/103 PASS, 0 FAILED**) |
| `tools/verify_data_layer.gd` & `verify_phase3.gd` | Verifikasi headless otomatis Godot 4.7.2 (`0 errors, 0 leaks`) |
| `tools/godot_console.cmd` | Wrapper cepat untuk menjalankan `Godot_v4.7.2-stable_win64_console.exe` |

---

## 2. Inventaris Aset 3D Terverifikasi di `Starlight Tales\assets\models\` (`346 Model`, `103/103 PASS` & `0 Errors` di Godot 4.7.2)

### 2.1 Karakter Player, Rambut & Aksesoris (`32 Model`) — `res://assets/models/characters/`
| Kategori | File Tersedia (`.glb`) | Spesifikasi Teknis Terverifikasi | Peran di Game |
| :--- | :--- | :--- | :--- |
| **Player VRoid Chibi Per-Job (6)** | `player_fighter/rogue/mage_m.glb` & `_f.glb` | Chibi 2.85 kepala (proporsi 3-zona, `1.48–1.51m`), 91–135 bone, 58 Facial Shape Keys, 4 socket, **12 animasi penuh** (`Idle`, `Run`, `Walk`, `Jump`, `Attack_Melee`, `Attack_Bow`, `Attack_Cast`, `Dash`, `Hit_React`, `Death`, `Victory`, `Sit_Mount`) | Karakter utama Cowok (*Kael*) & Cewek (*Lyra*) |
| **Player Ras Elf & Anime Chibi (5)** | `player_elf_m/f.glb`, `player_vanguard_m.glb`, `player_sage_f.glb`, `player_starlight_styled.glb` | Skala seragam `1.48–1.53m`, berpakaian fantasi/recolor orisinal, 4 socket, **12 animasi penuh** | Preset karakter ekspansi aktif di `CharacterCreation` & `Main.tscn` |
| **NPC KayKit + Rig (9)** | `Knight`, `Barbarian`, `Ranger`, `Rogue`, `Rogue_Hooded`, `Mage` + 3 shared rigs (`General`, `MovementBasic`, `CombatMount` = **32 animasi**) | Siap pakai untuk 6 Mentor Job & penjaga kota | Mentor Job & NPC berarmor |
| **Rambut & Aksesoris 6-Slot (12)** | `hair_spiky/bob/ponytail/long.glb` (4)<br>`accessories/hat_cat_ears`, `hat_wizard_star`, `knight_helmet`, `crown_starlight`, `bandana_rogue`, `wing_starlight`, `wing_angel`, `cape_royal` (8) | Skala terkalibrasi, sayap 100% simetri cermin X, aktif di `HeadAccessorySocket` & `BackAccessorySocket` | Kustomisasi `CharacterCreation`, 6-Slot Costume & **Starlight Store** |

### 2.2 NPC Kota, Hutan & Ras (`18 Model`) — `res://assets/models/npcs/`
| Kategori | File Tersedia (`.glb`) | Status Animasi | Dipakai Sebagai |
| :--- | :--- | :---: | :--- |
| **NPC Human Chibi (6)** | `npc_guild_master`, `npc_governor`, `npc_blacksmith`, `npc_quest_receptionist`, `npc_potion_merchant`, `npc_forest_guide` | ✅ **3–4 Animasi NPC** (`Idle`/`Talk`/`Wave`+`Work`) & 4 socket | Standar VRoid Chibi 2.85 kepala — tokoh kunci Hutan & `SunnyHarbor` |
| **NPC Chibi Unik Non-Player (8)** | `npc_arena_captain`, `npc_arcane_elder`, `npc_town_guard`, `npc_dwarf_smith`, `npc_tower_wizard`, `npc_hunter_master`, `npc_relic_trader`, `npc_village_elder` | ✅ **3–4 Animasi NPC** & 4 socket | Wajah & siluet 100% berbeda dari Player — pemberi Main/Side/Daily Quest & Mentor |
| **NPC Ras Fantasi (4)** | `Elf_Male/Female.glb`, `Orc_Male/Female.glb` *(Orc ditetapkan khusus sebagai NPC)* | ✅ **12 Animasi** & 4 socket | NPC ras fantasi di Balai Kota, Blacksmith, & pasar |

### 2.3 Monster & Boss Chibi Smooth (`24 Model`: `12 Dasar` + `12 Elite Ganas`) — `res://assets/models/monsters/`
| Kelompok | File Tersedia (`.glb`) | Status Rig & Visual | Dipakai Sebagai (27 Monster `.tres`, Lv. 2–100) |
| :--- | :--- | :---: | :--- |
| **12 Monster Dasar Chibi Smooth** | `slime` *(Aqua Blue `#4ED8FF` glossy)*, `frog`, `rat`, `snake`, `snake_boss`, `spider`, `wasp`, `bat`, `skeleton`, `dragon`, `puglin`, `imp` | ✅ Smooth Subsurf (`0.48–1.90m`), **4–6 animasi combat** | Seluruh mob lapangan & mini-boss 9 zona (`StarlightForest` → `AstralSanctum` + Bioma) |
| **12 Monster Varian Elite Ganas** | `slime_crimson`, `frog_venom`, `rat_shadow`, `snake_flame`, `snake_boss_abyss`, `spider_frost`, `wasp_crimson`, `bat_blood`, `skeleton_lord`, `dragon_celestial`, `puglin_berserker`, `imp_overlord` | ✅ Skala `1.20–1.28×`, recolor ganas menyala + ornamen 3D bone-parented, **animasi utuh** | Target Boss Dungeon, Side Quest, Daily Bounty, & **Final Boss Lv. 100 (`dragon_celestial.glb`)** |

### 2.4 Pet Universal & Tunggangan / Mount (`12 Model` — Cute Chibi Smooth Edition) — `res://assets/models/pets/`
Seluruh 4 jalur evolusi Pet lucu sudah selesai dibuat (`tools/build_cute_pets_and_mounts.py`) dengan skala 1:1 terhadap Hero Chibi (`0.64m–2.50m`), pelana (*Mount Saddle*) jelas + `MountSeatSocket` pada Stage 2 & Stage 3, serta Mahkota & Halo Bintang di Stage 3:
- **Starlight Bird *(Baru)*:** `pet_bird_t1.glb` *(Starlight Chick)* → `pet_bird_t2.glb` *(Sky Griffon Bird Mount + Pelana Merah-Emas)* → `pet_bird_t3.glb` *(Celestial Starlight Phoenix Mount)*
- **Starlight Pegasus *(Baru)*:** `pet_pegasus_t1.glb` *(Baby Starlight Pony)* → `pet_pegasus_t2.glb` *(Sky Wing Pegasus Mount + Pelana Royal-Blue)* → `pet_pegasus_t3.glb` *(Celestial Alicorn Pegasus + Tanduk Emas)*
- **Moon Wing *(Upgraded Smooth)*:** `pet_bat_t1.glb` → `pet_bat_t2.glb` *(Mount + Pelana Ungu-Emas)* → `pet_bat_t3.glb` *(Awakened Mount)*
- **Luna Drake *(Upgraded Smooth)*:** `pet_dragon_t1.glb` → `pet_dragon_t2.glb` *(Mount + Pelana Merah-Emas)* → `pet_dragon_t3.glb` *(Awakened Mount)*

### 2.5 Senjata & Perisai 4-Tier + 7 Senjata Mythic Naga (`60 Model`) — `res://assets/models/weapons/`
Seluruh kebutuhan senjata untuk **21 Job (Tier 1–4)** + seri Mythic Naga sudah tersedia dalam `.gltf`/`.glb` PBR dengan skala seragam `1.28–2.55m` (8 file Quaternius telah dinormalisasi):
- **Pedang, Greatsword & Perisai (Fighter/Knight/Paladin/Crusader):** `sword_A..E.gltf`, `sword_golden.glb`, `claymore.glb`, **`weapon_dragon_sword.glb`**, `shield_A..C.gltf`, `shield_badge_color.gltf`, `shield_round_color.gltf`, `shield_square_color.gltf`, `shield_celtic_golden.glb`, **`weapon_dragon_shield.glb`**
- **Kapak, Palu & Tombak (Warrior/Gladiator/Destroyer):** `axe_A..C.gltf`, `axe_2handed.gltf`, `axe_double.glb`, **`weapon_dragon_greataxe.glb`**, `hammer_A..C.gltf`, `hammer_double.glb`, `spear_A.gltf`, `halberd.gltf`, `scythe.glb`
- **Busur, Belati & Fist (Rogue/Ranger/Sniper/Hawkeye/Assassin/Shadow/Phantom):** `bow_A.gltf`, `bow_A_withString.gltf`, `bow_B.gltf`, `bow_B_withString.gltf`, `bow_withString.gltf`, `bow_golden.glb`, `bow_evil.glb`, **`weapon_dragon_bow.glb`**, `crossbow_2handed.gltf`, `arrow_A..B.gltf`, `quiver.gltf`, `dagger.gltf`, `dagger_A..B.gltf`, **`weapon_dragon_dagger.glb`**, `fistweapon_A..B.gltf`
- **Tongkat & Buku Sihir (Mage/Wizard/Archmage/Starweaver/Cleric/Bishop/Saint):** `staff.gltf`, `staff_A..B.gltf`, `wooden_staff.glb`, `ice_staff.glb`, **`weapon_dragon_staff.glb`**, `staff_holy.glb`, **`weapon_dragon_holy_staff.glb`**, `wand.gltf`, `wand_A.gltf`, `spellbook_open.gltf`

### 2.6 Lingkungan 6 Zona Map (`79 Model`)
| Folder (`res://assets/models/`) | Jumlah | File Kunci yang Sudah Siap | Dipakai pada Zona |
| :--- | :---: | :--- | :--- |
| **`env_nature/`** | 26 `.glb` | `commontree_1..3`, `birchtree_1..3`, `pinetree_1..3`, `willow_1..2`, `bush_1..2`, `bushberries_1`, `flowers`, `grass`, `grass_2`, `mushroom_1..4`, `rock_1..3`, `treestump`, `woodlog_moss` | `StarlightForest` (Start), `SunnyMeadow`, `ShroomForest` (jamur scale `3x–5x`) |
| **`env_town/`** | 23 `.gltf` | `TownCenter_FirstAge_Level1/2`, `TownCenter_SecondAge_Level2` (**Kantor Pemerintah**), `Barracks_FirstAge_Level1/2` & `Archery_FirstAge_Level1` (**Balai Guild**), `Market_FirstAge_Level1/2` (**Toko Potion & Pet**), `Houses_FirstAge_1..3`, `Port_*`, `Dock_*`, `Windmill_*`, `WatchTower_*`, `Wall*`, `Temple_*`, `Wonder_*`, `Barrel`, `Crate*` | `SunnyHarbor` (Kota Utama), gerbang `SunnyMeadow`, & kuil `AstralSanctum` |
| **`env_ruins/`** | 30 `.gltf` | `floor_tile_*`, `floor_dirt_large`, `wall*` (`arched`, `broken`, `corner`, `cracked`, `doorway`), `pillar*`, `stairs*`, `rubble_*`, `torch*`, `chest`, `chest_gold`, `banner_*` (`blue/green/red/yellow`), `table_long`, `chair`, `barrel_large`, `crates_stacked` | `StarlightRuins`, `AstralSanctum`, & interior/banner **Balai Guild** + **Kantor Pemerintah** |

### 2.7 Item Drop, Shader, Logo Resmi & Aset Sumber Cadangan (`Ide Game\`)
- **Logo & Ikon Resmi (`res://assets/ui/` — ✅ SUDAH TERSEDIA & TERPASANG):**
  - `res://assets/ui/logo/starlight_tales_logo.png` (`929×593 px`, 32-bit ARGB transparan) — **Logo Utama Resmi** (*Main Menu*, *Splash Screen*, & materi promosi: bulan sabit emas + kristal bintang biru bersayap + tipografi emas **STARLIGHT** & pita biru **TALES**).
  - `res://assets/ui/logo/starlight_tales_icon.png` (`512×512 px`) & `res://icon.png` (`config/icon` di `project.godot`) — **Ikon Aplikasi / Launcher Resmi** (bingkai emas berukir + kristal bintang biru bersayap di langit malam).
  - `res://assets/ui/logo_starlight.png` (`1024×260 px`, 32-bit ARGB transparan) — Variasi banner horizontal ringkas.
- **Item 3D (`res://assets/models/items/`, `11+ .glb`):** `potion_s/m/l.glb`, `food_apple/berries/carrot/pumpkin.glb`, `gold_coin.glb`, `pet_egg.glb`, `reset_scroll.glb`, `starlight_gems.glb` *(plus material tempa & gem 3D v3.0)*.
- **Material & Shader (`res://assets/materials/`):** `toon_base.gdshader` & `weapon_enhance_aura.gdshader`.
- **Aset Sumber Tambahan di Root `C:\Users\ADMIN\Documents\Create Game\Ide Game\` *(Belum diimpor ke Godot — arsip sumber)*:**
  - `Starlight.svg` *(12.1 MB arsip vektor sumber di luar repo Git)*
  - `Kael.vroid`, `Lyra.vroid`, `Kael.xwear`, `AvatarSample_A.vrm`, `AvatarSample_C.vrm` *(sumber VRoid Studio untuk iterasi kostum/rambut masa depan)*
  - `frieren model.blend` / `.fbx` & `stark.blend` / `.fbx` *(model anime referensi/cameo opsional — perhatikan hak cipta bila dirilis komersial; gunakan hanya sebagai referensi atau pengujian lokal)*
  - `craftpix-781618-free-tree-3d-low-poly-pack.zip` *(variasi pohon cadangan)*

---

## 3. Audit Ulang Status Aset SDD v3.0: Siap vs Tersisa (Pasca-Asset Upgrade Pack)

### 3.1 ✅ A — Sudah Ada, Terverifikasi (`103/103 PASS` Blender + `0 Errors` Godot 4.7.2) & Siap Pakai Langsung
- **Total Model 3D di `Starlight Tales\assets\models\` (`346 Model` — `103/103 PASS` Blender + `0 Errors` Godot 4.7.2):**
  - **Karakter Player, Rambut & Aksesoris (`32 .glb` di `characters/`):** 6 VRoid Chibi (`player_fighter/rogue/mage_m/f.glb`), 2 Elf berpakaian fantasi (`player_elf_m/f.glb`), 2 Stylized Anime Chibi orisinal (`player_vanguard_m.glb`, `player_sage_f.glb`), `player_starlight_styled.glb` (135 bone, Chibi 2.85 kepala) — seluruh **11 model Player** punya **12 animasi penuh & 4 socket**; plus 6 KayKit NPC + 3 rig (32 anims), 4 rambut modular halus, & **8 aksesoris 6-slot** (`hat_*`, `crown_starlight`, `bandana_rogue`, `wing_starlight`, `wing_angel`, `cape_royal`).
  - **NPC Kota, Hutan & Mentors (`18 .glb` di `npcs/`):**
    * **8 NPC Chibi Unik *(Non-Player Assets — `tools/build_unique_chibi_npcs.py` — 100% wajah/siluet berbeda dari karakter utama!)***: `npc_arena_captain.glb`, `npc_arcane_elder.glb` (Anime Chibi 60–61 bone, 16 ShapeKeys), `npc_town_guard.glb`, `npc_dwarf_smith.glb`, `npc_tower_wizard.glb`, `npc_hunter_master.glb`, `npc_relic_trader.glb`, & `npc_village_elder.glb` (swapped bearded elder head dari `extra heads/`) — seluruhnya punya 4 socket & 3–4 animasi (`Idle`/`Talk`/`Wave`+`Work`).
    * **6 NPC Human Chibi *(Standar VRoid Chibi 2.85 Kepala — `tools/build_human_chibi_npcs.py`)***: `npc_guild_master.glb`, `npc_governor.glb`, `npc_blacksmith.glb`, `npc_quest_receptionist.glb`, `npc_potion_merchant.glb`, & `npc_forest_guide.glb`.
    * **4 NPC Ras Fantasi:** `Elf_Male/Female`, `Orc_Male/Female` — berpakaian fantasi penuh, 12 animasi & 4 socket.
  - **Monster & Boss Chibi Smooth (`24 .glb` di `monsters/` — `12 Dasar` + `12 Varian Elite/Ganas`):**
    * **12 Monster Dasar Chibi Smooth (`tools/chibify_and_smooth_monsters.py`):** `slime` (**Biru Muda Air `#4ED8FF` glossy**), `frog`, `rat`, `snake`, `snake_boss`, `spider`, `wasp`, `bat`, `skeleton`, `dragon`, `puglin`, `imp` (`0.48m–1.90m`, weld + Catmull-Clark Subsurf + Smooth Shading).
    * **12 Monster Varian Lebih Kuat & Ganas (`tools/build_elite_fierce_monsters.py`, skala `1.20×–1.28×` + recolor ganas + ornamen tanduk/mahkota/kristal/halo bone-parented):** `slime_crimson`, `frog_venom`, `rat_shadow`, `snake_flame`, `snake_boss_abyss`, `spider_frost`, `wasp_crimson`, `bat_blood`, `skeleton_lord`, **`dragon_celestial`** *(Final Boss Lv.100)*, `puglin_berserker`, & `imp_overlord` — seluruh animasi utuh (**97/97 PASS**).
  - **Pet Universal & Mount (`12 .glb` di `pets/` — Cute Chibi Smooth Edition):** 4 lini Pet lucu lengkap (**`pet_bird_t1..t3.glb`**, **`pet_pegasus_t1..t3.glb`**, **`pet_bat_t1..t3.glb`**, & **`pet_dragon_t1..t3.glb`** — menggantikan Slime & Puglin lama; skala 1:1, sayap/badan mulus, pelana jelas + `MountSeatSocket` di T2/T3, mahkota & halo di T3, 4–5 animasi; **103/103 PASS**).
  - **Senjata 4-Tier + 7 Senjata Mythic Naga (`60 model` di `weapons/`):** Mencakup seluruh 21 Job Tier 1–4, 8 senjata Quaternius dinormalisasi ke skala KayKit (`1.30–2.55m`), plus **7 Senjata Naga kustom (`weapon_dragon_sword`, `weapon_dragon_shield`, `weapon_dragon_greataxe`, `weapon_dragon_bow`, `weapon_dragon_dagger`, `weapon_dragon_staff`, `weapon_dragon_holy_staff`)**.
  - **Item Drop, Tempa, Gem & Kunci (`21 .glb` di `items/`):** 11 item dasar + **10 item SDD v3.0** (`starlight_stone`, `starlight_core`, `protection_scroll`, `dungeon_key`, `monster_essence`, `gem_ruby`, `gem_sapphire`, `gem_emerald`, `gem_topaz`, `gem_diamond`).
  - **Dunia, Kota, Bioma, Crops & Interior (`179 model`):** `env_nature` (26), `env_town` (49 — termasuk props 2017 BSDF-fixed `training_dummy`, `archery_target*`, `town_bridge`, `town_well`, `town_banner_2017` + 20 bangunan RTS Lv.2–3), `env_ruins` (33 — termasuk `animated_chest`, `book_open`, `candelabrum_tall`), **`env_crops` (20 tanaman Starlight Farm)**, **`env_biomes` (28 model Autumn/Snow/Desert)**, & **`env_interior` (23 prop KayKit Dungeon 1.1)**.
- **Logo & Ikon Resmi (`res://assets/ui/logo/` + `res://icon.png`):** `starlight_tales_logo.png` (`929×593` transparan untuk Main Menu), `starlight_tales_icon.png` (`512×512`) & `res://icon.png` (terdaftar di `project.godot`), plus banner `logo_starlight.png` (`1024×260`).
- **Shader, Map 3D & VFX (`4 Shader` + `12 Scene Map` + `9 VFX Scene`):**
  - `toon_base.gdshader`, `weapon_enhance_aura.gdshader` (`+1..+10`), `stylized_water.gdshader`, & `terrain_road_blend.gdshader`.
  - **12 Scene Map (`scenes/maps/*.tscn`):** 6 Zona Utama (`StarlightForest`, `SunnyHarbor`, `SunnyMeadow`, `ShroomForest`, `StarlightRuins`, `AstralSanctum`), 3 Bioma Ekspansi (`SuncoastOasis`, `AmberGrove`, `FrostpeakPass`), & 3 Instanced Dungeon (`SlimeCavern`, `ViperCrypt`, `CelestialCitadel`).
  - **9 VFX Scene (`scenes/vfx/`):** `SlashArc`, `Projectile`, `AoERing`, `FloatingDamage`, `EnhanceAuraFx`, `LootBeam` (6 Rarity), `AoETelegraph`, `LevelUpFx`, & `EvolutionFx`.
- **Audio CC0 Asli (`res://assets/audio/` — `58 File` Terimpor & Terhubung Penuh ke Gameplay!):**
  - **25 Track BGM CC0 (`.ogg`/`.mp3`, loop per zona):** `main_menu.mp3/ogg`, `char_create.ogg`, 3 Town/Guild (`town`, `town_guild`, `town_happy`), 13 Forest/Meadow/Bioma/Night (`forest_start`, `forest_happy`, `forest_deep`, `meadow`, `meadow_field`, `field`, `shroom_forest`, `autumn_grove`, `desert_oasis`, `snow_peak`, `starlight_night`, `astral_sanctum`), 4 Dungeon (`dungeon`, `dungeon_battle`, `dungeon_crypt`, `dungeon_citadel`), `starlight_tower.mp3`, & 2 Boss (`ruins_boss`, `world_boss`).
  - **33 SFX CC0 (`.wav`/`.ogg`):** `slash`, `arrow`, `magic`, `magic_cast`, `hit`, `crit`, `coin`, `loot_legendary`, `enhance_ok`, `enhance_fail`, `anvil`, `equip`, `levelup`, `potion`, `evolve`, `mount`, `ui_click`, `ui_panel`, `dash`, `footstep`, `footstep_grass`, `footstep_stone`, `jump`, `player_hurt`, `door`, `chest_open`, `portal_warp`, `quest_complete`, `monster_slime`, `monster_beast`, `monster_ogre` — terhubung penuh ke `AudioManager` (`0 missing`).

### 3.2 🔧 B — Tersisa untuk Tahap Poles Phase 7 & Ekspansi (Non-Blocker untuk Phase 4–6)
1. **UI 2D & Ikon Figma (`res://assets/ui/` — Phase 7):** 12 frame Figma (`StarlightTales_UI`), 21 ikon Job, 45+ ikon Skill, ikon 11-slot Equipment/Costume, ikon Gem/Material Tempa, & ikon Rarity frame *(Phase 2–6 aman memakai `StyleBoxFlat` pastel)*.
2. **Voice Karakter & Kostum Set 3D Modular Per-Part *(Opsional Phase 8+ / Opsi 2)*:** Bila kelak ingin menambah voice cowok/cewek atau menaikkan Kostum Set dari Opsi 1 (swap warna/tekstur per slot + mesh `Head/Back/Weapon`) menjadi Opsi 2 (siluet 3D baju/celana/gloves/sepatu berbeda bentuk), ekspor pakaian terpisah dari **VRoid Studio (`.vrm`/`.xwear`)** atau **Blender**.
3. **Monitoring Progres Terpusat:** Lihat status detail seluruh 6 domain aset di `ASSET_CHECKLIST.md`.

---

## 4. Aturan Teknis Pipeline Blender 5.3 → Godot 4.7.2 (`.glb`)
- **Format Wajib:** **glTF 2.0 Binary (`.glb`)** atau `.gltf` PBR (`export_yup=True`, `export_animations=True`, `export_morph=True`, `export_materials='EXPORT'`).
- **Aturan Khusus VRoid `.vrm`:**
  - Salin sementara `.vrm` → `.glb` untuk diimpor ke Blender 5.3.
  - Material VRoid memakai `KHR_materials_unlit` (`ShaderNodeEmission` + `TEX_IMAGE`); recolor wajib langsung pada `img.pixels` (via `numpy`) lalu `img.pack()` agar warna tampil 100% identik di Godot 4.7.2.
  - **Jangan** terapkan `SOLIDIFY` outline pada mesh `Hair` (pita terbuka) maupun `Face` (dekat bola mata / Z-fighting).
  - Gunakan *continuous piecewise warp* identik pada `Basis` + semua 58 `Shape Keys` + `edit_bones` agar skin weights & kedip mata 100% utuh.
- **Aturan Khusus Quaternius `.blend` Lama:** Bangun ulang material menjadi 1 `Principled BSDF -> Material Output` agar tidak terekspor putih `(1,1,1)`.
- **Aturan Repository:** File `.zip`, `.blend`, `.vroid`, dan `.vrm` mentah tetap di `Ide Game\` (TIDAK masuk repo Git); hanya `.glb`/`.gltf` terpilih yang masuk `Starlight Tales\assets\models\`.

---

## 5. Pipeline Figma → Godot UI (`res://assets/ui/`) & Audacity → Audio (`res://assets/audio/`)
- **Figma (`1280 × 720`):** Panel 9-slice (`NinePatchRect` / `StyleBoxTexture`), tombol (`normal`/`hover`/`pressed`), bar HP/MP/EXP, ikon skill/job `128×128 PNG (@2x)`. Selama Phase 2–6 gunakan `StyleBoxFlat` pastel sesuai `04_UI_UX_AND_FIGMA_SPEC.md`, lalu ganti aset PNG di Phase 7 tanpa mengubah kode logika.
- **Audacity:**
  - **BGM (`town.ogg`, `forest_start.ogg`, `meadow.ogg`, `shroom.ogg`, `ruins_boss.ogg`):** Stereo `44100 Hz`, `-14 LUFS`, Ogg Vorbis kualitas `5`, `loop = true`.
  - **SFX (`slash.wav`, `arrow.wav`, `magic.wav`, `hit.wav`, `crit.wav`, `coin.wav`, `levelup.wav`, `potion.wav`, `evolve.wav`, `mount.wav`, `ui_click.wav`):** Mono `44100 Hz`, trim silence (< 5ms), `-6 dB`, WAV 16-bit PCM.
