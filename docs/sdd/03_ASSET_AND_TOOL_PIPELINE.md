# 03 — Asset Inventory & Tool Pipeline Specification (**Starlight Tales**)

> **Terakhir Diperbarui:** 2026-12-15 (Sinkronisasi penuh pasca-Phase 1 dengan inventaris aktual di `Starlight Tales\assets\`)

Dokumen ini mendefinisikan alur kerja otomatis antar aplikasi lokal (**VRoid Studio 2.17.1**, **Blender 5.3.0**, **Godot 4.7.2**, **Figma Desktop + MCP**, **Audacity**, **Git**) serta inventaris eksak **191 model 3D `.glb`/`.gltf` terverifikasi** yang sudah siap pakai di `C:\Users\ADMIN\Documents\Create Game\Ide Game\Starlight Tales\assets\`.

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
| `tools/chibify_vroid_to_glb.py` | Mengonversi `AvatarSample_A.vrm` (Cewek/Lyra) & `AvatarSample_C.vrm` (Cowok/Kael) menjadi 6 karakter Chibi 2.85 kepala per-Job (`player_*_m/f.glb`) lengkap dengan 4 socket & 7 animasi |
| `tools/style_vrm_anime_hero.py` | Transformasi `AvatarSample_C.vrm` menjadi prototipe pahlawan anime ramping (`player_starlight_styled.glb`, ~5.75 kepala, 135 bone, 58 Shape Keys) + render *character sheet* 7 panel |
| `tools/build_kaykit_combat_anims.py` | Membuat `Rig_Medium_CombatMount.glb` (6 animasi combat/mount) + 4 rambut modular (`hair_*.glb`) & aksesori (`hat_*.glb`) untuk rig KayKit |
| `tools/build_pet_evolutions_and_items.py` | Membuat 9 model evolusi Pet (`pet_*_t1..t3.glb` + `MountSeatSocket` di T2/T3) + item (`gold_coin`, `pet_egg`, `reset_scroll`, `starlight_gems`) |
| `tools/batch_export_quaternius.py` | Ekspor batch monster, senjata, item, & alam Quaternius ke `.glb` (termasuk perbaikan material duplikat `Material Output` → single `Principled BSDF`) |
| `tools/verify_all_assets.py` | Audit otomatis seluruh `.glb` via Blender CLI (cek bone, mesh, material, animasi — 21/21 PASS) |
| `tools/godot_console.cmd` | Wrapper cepat untuk menjalankan `Godot_v4.7.2-stable_win64_console.exe` |

---

## 2. Inventaris Aset 3D Terverifikasi di `Starlight Tales\assets\models\` (`191 Model`, `0 Errors` di Godot 4.7.2)

### 2.1 Karakter Player Utama (VRoid Studio → Blender 5.3 Pipeline) — `res://assets/models/characters/`
| Kategori | File Tersedia (`.glb`) | Spesifikasi Teknis Terverifikasi | Peran di Game |
| :--- | :--- | :--- | :--- |
| **Player Chibi Per-Job (Cowok — Kael)** | `player_fighter_m.glb`, `player_rogue_m.glb`, `player_mage_m.glb` | Sumber `AvatarSample_C.vrm`: proporsi **Chibi 2.85 kepala**, **135 bone**, 3 *continuous skinned mesh* (`Body`, `Face`, `Hair`), **58 Facial Shape Keys**, 4 socket (`RightHandSocket`, `LeftHandSocket`, `HeadAccessorySocket`, `BackAccessorySocket`), **7 animasi** (`Idle` genggaman 5 jari, `Run`, `Attack_Melee`, `Attack_Bow`, `Attack_Cast`, `Dash`, `Sit_Mount`) | Karakter utama Cowok untuk seluruh jalur Fighter / Rogue / Mage (Tier 1–4) |
| **Player Chibi Per-Job (Cewek — Lyra)** | `player_fighter_f.glb`, `player_rogue_f.glb`, `player_mage_f.glb` | Sumber `AvatarSample_A.vrm`: proporsi **Chibi 2.85 kepala**, **91 bone**, 3 *continuous skinned mesh*, **58 Facial Shape Keys**, 4 socket & **7 animasi** identik | Karakter utama Cewek untuk seluruh jalur Fighter / Rogue / Mage (Tier 1–4) |
| **Prototipe Anime Hero Ramping *(Opsional)*** | `player_starlight_styled.glb` | Sumber `AvatarSample_C.vrm`: proporsi anime ramping (~5.75 kepala), **135 bone**, **58 Shape Keys**, rambut putih salju, mata biru kristal tanpa kacamata, seragam *high-collar* biru dongker + pin emas | Opsi tampilan *Anime Hero* / kostum alternatif *(catatan: perlu penghalusan ujung dagu + penambahan 7 animasi & 4 socket jika dipilih jadi model gameplay utama)* |
| **Rambut Modular & Aksesoris Store** | `hair_spiky.glb`, `hair_bob.glb`, `hair_ponytail.glb`, `hair_long.glb`<br>`accessories/hat_cat_ears.glb`, `hat_wizard_star.glb`, `knight_helmet.glb` | 7 `.glb` ringan siap tempel ke `HeadAccessorySocket` | Kustomisasi `CharacterCreation` & kosmetik **Starlight Store** |

### 2.2 NPC Kota, Penjaga & Ras Tambahan — `res://assets/models/characters/` & `npcs/`
| Kategori | File Tersedia (`.glb`) | Status Animasi | Dipakai Sebagai |
| :--- | :--- | :---: | :--- |
| **NPC Beranimasi (KayKit Adventurers 2.0)** | `Knight.glb`, `Barbarian.glb`, `Ranger.glb`, `Rogue.glb`, `Rogue_Hooded.glb`, `Mage.glb` + 3 rig animasi bersama (`Rig_Medium_General.glb`, `Rig_Medium_MovementBasic.glb`, `Rig_Medium_CombatMount.glb`) | ✅ **32 Animasi Siap!** (26 bawaan + 6 combat/mount) | **Job Master**, **Penjaga Gerbang `SunnyHarbor`**, **Guild Master**, **Pemandu Hutan**, **Pet/Potion Shopkeeper**, serta skin NPC armor |
| **NPC Ras Fantasi (`res://assets/models/npcs/`)** | `Elf_Female.glb`, `Elf_Male.glb`, `Orc_Female.glb`, `Orc_Male.glb` (65 bone + 38 tekstur PBR) | ⚠️ `0 Animasi` | Kandidat *Guild Receptionist* / *Governor* / NPC ras ekspansi *(perlu retarget animasi Idle/Talk via Mixamo/Blender sebelum dipakai aktif)* |

### 2.3 Monster & Boss (`12 Model`) — `res://assets/models/monsters/`
| File Tersedia (`.glb`) | Status Rig & Animasi | Dipakai Sebagai (Zona & Level) |
| :--- | :---: | :--- |
| `slime.glb` | ✅ Animated (4 anim, BSDF fixed) | **Blue Slime** (`StarlightForest` & `SunnyMeadow`), **King Slime Mini-Boss** (scale `2.0x`) |
| `frog.glb` | ✅ Animated (4 anim, BSDF fixed) | **Forest Frog** (`StarlightForest`), **Meadow Frog** (`SunnyMeadow`) |
| `rat.glb` | ✅ Animated (6 anim, BSDF fixed) | **Field Rat** (`SunnyMeadow`) |
| `snake.glb` | ✅ Animated (5 anim, BSDF fixed) | **Forest Snake** (`ShroomForest`) |
| `snake_boss.glb` | ✅ Animated (5 anim, BSDF fixed) | **Alpha Viper Mini-Boss** (`ShroomForest`, scale `1.8x`) |
| `spider.glb` | ✅ Animated (5 anim, BSDF fixed) | **Shroom Spider** (`ShroomForest`) |
| `wasp.glb` | ✅ Animated (3 anim, BSDF fixed) | **Giant Wasp** (`ShroomForest`) |
| `bat.glb` | ✅ Animated (5 anim, BSDF fixed) | **Starlight Bat** (`StarlightRuins`), **Astral Wraith Bat** (`AstralSanctum`) |
| `skeleton.glb` | ✅ Animated (5 anim, BSDF fixed) | **Ruin Skeleton** (`StarlightRuins`), **Ancient Ruin Lord** (`AstralSanctum`, ungu-emas `1.3x`) |
| `dragon.glb` | ✅ Animated (5 anim, BSDF fixed) | **Starlight Drake Boss T4** (`StarlightRuins`, `1.8x`), **Celestial Starlight Dragon Lv.100** (`AstralSanctum`, `2.5x`) |
| `imp.glb`, `puglin.glb` | ⚠️ 55 bone, PBR lengkap, `0 Animasi` | Monster ekspansi / kandidat Pet ke-4 (`Bestiary Kit`) — diaktifkan setelah ditambah animasi |

### 2.4 Pet Universal & Tunggangan / Mount (`9 Model`) — `res://assets/models/pets/`
Semua 3 jalur evolusi Pet sudah selesai dibuat dan diverifikasi dengan `MountSeatSocket` pada Stage 2 & Stage 3:
- **Pudding Slime:** `pet_slime_t1.glb` *(Lv.1 Companion)* → `pet_slime_t2.glb` *(Lv.25 Mount `+45% Speed` + mahkota & `MountSeatSocket`)* → `pet_slime_t3.glb` *(Lv.60 Awakened Mount `+75% Speed`)*
- **Moon Wing:** `pet_bat_t1.glb` → `pet_bat_t2.glb` *(Mount)* → `pet_bat_t3.glb` *(Awakened Mount)*
- **Luna Drake:** `pet_dragon_t1.glb` → `pet_dragon_t2.glb` *(Mount)* → `pet_dragon_t3.glb` *(Awakened Mount)*

### 2.5 Senjata & Perisai 4-Tier (`53 Model`) — `res://assets/models/weapons/`
Seluruh kebutuhan senjata untuk **21 Job (Tier 1–4)** sudah tersedia dalam `.gltf`/`.glb` PBR:
- **Pedang, Greatsword & Perisai (Fighter/Knight/Paladin/Crusader):** `sword_A..E.gltf`, `sword_golden.glb`, `claymore.glb`, `shield_A..C.gltf`, `shield_badge_color.gltf`, `shield_round_color.gltf`, `shield_square_color.gltf`, `shield_celtic_golden.glb`
- **Kapak, Palu & Tombak (Warrior/Gladiator/Destroyer):** `axe_A..C.gltf`, `axe_2handed.gltf`, `axe_double.glb`, `hammer_A..C.gltf`, `hammer_double.glb`, `spear_A.gltf`, `halberd.gltf`, `scythe.glb`
- **Busur, Belati & Fist (Rogue/Ranger/Sniper/Hawkeye/Assassin/Shadow/Phantom):** `bow_A.gltf`, `bow_A_withString.gltf`, `bow_B.gltf`, `bow_B_withString.gltf`, `bow_withString.gltf`, `bow_golden.glb`, `bow_evil.glb`, `crossbow_2handed.gltf`, `arrow_A..B.gltf`, `quiver.gltf`, `dagger.gltf`, `dagger_A..B.gltf`, `fistweapon_A..B.gltf`
- **Tongkat & Buku Sihir (Mage/Wizard/Archmage/Starweaver/Cleric/Bishop/Saint):** `staff.gltf`, `staff_A..B.gltf`, `wooden_staff.glb`, `ice_staff.glb`, `staff_holy.glb`, `wand.gltf`, `wand_A.gltf`, `spellbook_open.gltf`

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

## 3. Audit Ulang Status Aset SDD v3.0: Siap vs Perlu Update vs Belum Ada

### 3.1 ✅ A — Sudah Ada & Siap Pakai Langsung (`191 Model` di `Starlight Tales\assets\models\`)
- **Player Chibi VRoid (6 `.glb`):** `player_fighter/rogue/mage_m/f.glb` (91–135 bone, 58 ShapeKeys, 4 socket, 7 animasi, slot material terpisah `Tops`, `Bottoms`, `Shoes`, `Body_SKIN` siap untuk Kostum Set Opsi 1!).
- **NPC Beranimasi KayKit (6 `.glb` + 32 animasi):** Siap langsung untuk 6 Mentor Cabang Job di Balai Guild & penjaga kota.
- **Monster & Boss Beranimasi (10 `.glb`):** Seluruh mob inti (`slime`, `frog`, `rat`, `snake`, `snake_boss`, `spider`, `wasp`, `bat`, `skeleton`, `dragon`) beranimasi & material BSDF utuh.
- **Pet & Mount (9 `.glb`):** `pet_slime/bat/dragon_t1..t3.glb` + `MountSeatSocket`.
- **Logo & Ikon Resmi (`res://assets/ui/logo/` + `res://icon.png`):** `starlight_tales_logo.png` (`929×593` transparan untuk Main Menu), `starlight_tales_icon.png` (`512×512`) & `res://icon.png` (terdaftar di `project.godot`), plus banner `logo_starlight.png` (`1024×260`).
- **Senjata 4-Tier (53 model PBR)**, **Item Drop (11 `.glb`)**, **Lingkungan 6 Zona (79 model)**, **`toon_base.gdshader`**, & **4 VFX Dasar Phase 3** (`SlashArc`, `Projectile`, `AoERing`, `FloatingDamage`).

### 3.2 🔧 B — Sudah Ada di Lokal, WAJIB Di-Update / Upgrade Sebelum Masuk Gameplay
1. **`Elf_Female/Male` & `Orc_Female/Male` (`npcs/`, 65 bone):** Tambah animasi (`Idle`, `Talk`, `Run`, `Attack_Melee`, `Attack_Cast`, `Dash`, `Sit_Mount`) & 4 socket untuk **Sistem 3 Ras** (Cowok/Cewek) + NPC Governor/Blacksmith.
2. **`Imp` & `Puglin` (`monsters/`, 55 bone):** Tambah animasi (`Idle`, `Walk`, `Attack`, `Death`) + bangun `pet_puglin_t1..t3.glb` (+`MountSeatSocket`) untuk **Pet ke-4 (`Starlight Puglin`)**.
3. **`stark.blend` & `frieren model.blend` (`Ide Game\`, 3.7k–4.5k poly, 60–61 bone, 16 ShapeKeys):** Pack tekstur `128×128`, **recolor palet orisinal**, pisah senjata, *chibify* ke 2.85 kepala + 7 animasi & 4 socket → 2 preset karakter Cowok/Cewek tambahan (*Crimson Vanguard* & *Silver Sage*).
4. **`player_starlight_styled.glb` (`characters/`):** Haluskan ujung dagu + pasang 7 animasi & 4 socket bila diaktifkan sebagai preset/kostum *Awakened Hero*.
5. **Props 2017 (`Dummy`, `Target`, `TargetWithArrows`, `Bridge`, `Well`, `AnimatedChest`):** Konversi material Blender 2017 lama ke single `Principled BSDF` via Blender CLI untuk **Training Ground & Treasure Chest** (Phase 4).
6. **Ekspansi Bioma, Crops, Kota & Dungeon (`Ide Game\` mentah):** Ekspor `.glb` selektif untuk 16 tanaman `Nature Crops` (`Wheat`–`Watermelon`), bangunan `RTS Level 2–3` & `Farm/Mine/Storage`, 3 bioma `Ultimate Nature` (`Autumn`, `Snow`, `Desert/Palm`), & prop interior `KayKit Dungeon` (`bed`, `table`, `shelves`, `keg`, `key`, `bottle`).
*(Catatan: Logo resmi `starlight_tales_logo.png`, `starlight_tales_icon.png`, `logo_starlight.png`, & `res://icon.png` sudah selesai dibuat dan dipindahkan ke Kategori 3.1 Siap Pakai!)*

### 3.3 ❌ C — Belum Ada di Lokal (Wajib Dibuat / Diunduh)
1. **Shader & VFX Sistem Tempa & Loot (Godot 4.7.2 — Phase 4–5):**
   - `assets/materials/weapon_enhance_aura.gdshader` + `EnhanceAuraFx.tscn` (efek senjata menyala bertahap `+1`–`+3` putih-biru, `+4` Biru Kristal, `+5` Ungu Astral, `+6` Emas, `+7` Merah-Emas Kosmik + cincin rune).
   - `LootBeam.tscn` (pilar cahaya drop 6 Rarity), `AoETelegraph.tscn`, `LevelUpFx.tscn`, `EvolutionFx.tscn`, & `StarlightAuraFx`.
2. **UI 2D & Ikon (`res://assets/ui/` — Phase 7):** 12 frame Figma (`StarlightTales_UI`), 21 ikon Job, 45+ ikon Skill, ikon 11-slot Equipment/Costume, ikon Gem/Material Tempa, & ikon Rarity frame *(Phase 2–6 aman memakai `StyleBoxFlat` pastel)*.
3. **Audio BGM & SFX (`res://assets/audio/` — Phase 7):** 7 BGM loop (`.ogg`, `-14 LUFS` — termasuk Dungeon & Tower) + 15+ SFX (`.wav`, `-6 dB` — termasuk *enhance success/fail*, *legendary loot chime*, *anvil hammer*) diolah via **Audacity**.
4. **Kostum Set 3D Modular Per-Part *(Opsional Tahap 2 / Opsi 2)*:** Bila kelak ingin menaikkan Kostum Set dari Opsi 1 (swap material/tekstur per slot + mesh `Head/Back/Weapon`) menjadi Opsi 2 (siluet 3D baju/celana/gloves/sepatu berbeda bentuk), ekspor pakaian terpisah dari **VRoid Studio (`.vrm`/`.xwear`)** atau **Blender** yang ter-skinning pada skeleton yang sama.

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
