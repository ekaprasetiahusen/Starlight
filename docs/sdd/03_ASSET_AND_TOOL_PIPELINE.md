# 03 — Asset Inventory & Tool Pipeline Specification

Dokumen ini mendefinisikan alur kerja otomatis antar aplikasi lokal (**Blender 5.3**, **Godot 4.7.2**, **Figma**, **Audacity**, **Git**) serta pemetaan eksak **9 pack aset 3D Quaternius** yang sudah tersimpan di `C:\Users\ADMIN\Documents\Create Game\Ide Game`.

---

## 1. Referensi Perintah CLI Toolchain Lokal

> **Catatan Windows PowerShell 5.1:** Selalu kutip path yang mengandung spasi menggunakan `& "path"`. Untuk Blender headless gunakan `blender.exe` di folder yang sama dengan `blender-launcher.exe`.

| Tool | Executable Path | Contoh Penggunaan AI / CLI |
| :--- | :--- | :--- |
| **Godot 4.7.2 CLI (Log Error)** | `C:\Users\ADMIN\Documents\Aplikasi\Godot_v4.7.2-stable_win64_console.exe` *(wrapper: `tools\godot_console.cmd`)* | `& "C:\Users\ADMIN\Documents\Aplikasi\Godot_v4.7.2-stable_win64_console.exe" --path "C:\Users\ADMIN\Documents\Create Game\Ide Game\Starlight Tales" --headless --import` |
| **Godot Run Game (GUI)** | `C:\Users\ADMIN\Documents\Aplikasi\Godot_v4.7.2-stable_win64.exe` | `& "C:\Users\ADMIN\Documents\Aplikasi\Godot_v4.7.2-stable_win64.exe" --path "C:\Users\ADMIN\Documents\Create Game\Ide Game\Starlight Tales"` |
| **Blender 5.3 GUI** | `C:\Program Files\Blender Foundation\Blender 5.3\blender-launcher.exe` | Buka manual untuk inspeksi visual / editing mesh 3D |
| **Blender 5.3 CLI** | `C:\Program Files\Blender Foundation\Blender 5.3\blender.exe` | `& "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --python "tools/blender_batch_export.py"` |
| **Figma Desktop + MCP** | `C:\Users\ADMIN\AppData\Local\Figma\app-126.8.18\Figma.exe` + **Figma MCP** (`Devi Novita Sari`) | Desain UI 2D (8 frame), baca design context/screenshot/variable lewat Figma MCP, ekspor PNG `@2x` ke `res://assets/ui/` |
| **Audacity** | `C:\Program Files (x86)\Audacity\audacity.exe` | Trim, normalize `-14 LUFS` (BGM) / `-6 dB` (SFX), ekspor `.ogg` / `.wav` |
| **Git** | `git` (PATH) | Remote: `https://github.com/ekaprasetiahusen/Starlight.git` |

---

## 2. Pemetaan Aset Nyata di `C:\Users\ADMIN\Documents\Create Game\Ide Game`

### 2.1 Monster & Boss *(Semua sudah memiliki rig & animasi!)*
| Sumber Folder di `Ide Game` | File Sumber (`.blend` / `.fbx`) | Target di Godot (`res://assets/models/monsters/`) | Dipakai Sebagai |
| :--- | :--- | :--- | :--- |
| `Animated Monster Pack by @Quaternius\Blend\` | `Slime.blend` | `slime.glb` | **Blue Slime** (`SunnyMeadow`), **King Slime Mini-Boss** (scale `2.0x`), + base **Pudding Slime Pet** |
| `Easy Animated Enemy Pack - Jan 2019\Blends\` | `Frog.blend` | `frog.glb` | **Meadow Frog** (`SunnyMeadow`) |
| `Easy Animated Enemy Pack - Jan 2019\Blends\` | `Rat.blend` | `rat.glb` | **Field Rat** (`SunnyMeadow`) |
| `Easy Animated Enemy Pack - Jan 2019\Blends\` | `Snake.blend` | `snake.glb` | **Forest Snake** (`ShroomForest`) |
| `Easy Animated Enemy Pack - Jan 2019\Blends\` | `Snake_Angry.blend` | `snake_boss.glb` | **Alpha Viper Mini-Boss** (`ShroomForest`, scale `1.8x`) |
| `Easy Animated Enemy Pack - Jan 2019\Blends\` | `Spider.blend` | `spider.glb` | **Shroom Spider** (`ShroomForest`) |
| `Easy Animated Enemy Pack - Jan 2019\Blends\` | `Wasp.blend` | `wasp.glb` | **Giant Wasp** (`ShroomForest`) |
| `Animated Monster Pack by @Quaternius\Blend\` | `Bat.blend` | `bat.glb` | **Starlight Bat** (`StarlightRuins`), **Astral Wraith Bat** (`AstralSanctum`), + base **Moon Wing Pet** |
| `Animated Monster Pack by @Quaternius\Blend\` | `Skeleton.blend` | `skeleton.glb` | **Ruin Skeleton** (`StarlightRuins`) & **Ancient Ruin Lord** (`AstralSanctum`, warna ungu-emas, scale `1.3x`) |
| `Animated Monster Pack by @Quaternius\Blend\` | `Dragon.blend` | `dragon.glb` | **Starlight Drake Boss T4** (`StarlightRuins`, `1.8x`), **Celestial Starlight Dragon Lv.100** (`AstralSanctum`, `2.5x`), + **Luna Drake Pet** |

### 2.2 Karakter Player, NPC & Senjata 4 Tier (Upgrade ke KayKit 2.0 PBR `.glb`/`.gltf`!)
| Kategori | Sumber Folder di `Ide Game` | File Utama | Dipakai Sebagai |
| :--- | :--- | :--- | :--- |
| **Player Base & Job Models** | `KayKit_Adventurers_2.0_FREE\Characters\gltf\` | `Knight.glb`, `Barbarian.glb`, `Ranger.glb`, `Rogue.glb`, `Rogue_Hooded.glb`, `Mage.glb` | 6 model 3D karakter utama untuk seluruh jalur 4-Tier Job (`Rig_Medium`, 23 bone) |
| **Animasi Bersama** | `KayKit_Adventurers_2.0_FREE\Animations\gltf\Rig_Medium\` | `Rig_Medium_General.glb` (15 anim), `Rig_Medium_MovementBasic.glb` (11 anim), + **`Rig_Medium_CombatMount.glb`** *(dibuat di Phase 1)* | Shared `AnimationLibrary` di Godot 4.7.2 untuk semua karakter Player & NPC KayKit |
| **NPC & Ras Tambahan** | `Characters - Fantasy Races Kit[Standard]\` *(perlu tambah animasi Idle)* + variasi warna `KayKit_Adventurers` | `Elf_Female.glb`, `Elf_Male.glb`, `Orc_Female.glb`, `Orc_Male.glb` | NPC kota (*Guild Receptionist*, *Governor*, *Pemandu Hutan*, *Pet Shop*) |
| **Senjata 4-Tier (`.gltf` PBR)** | `KayKit_FantasyWeaponsBits_1.0_FREE\` + `KayKit_Adventurers_2.0_FREE\` + `Medieval Weapons Pack` | `sword_A..E`, `shield_A..C`, `axe_A..C`, `hammer_A..C`, `dagger_A..B`, `bow_A..B`, `arrow_A..B`, `staff_A..B`, `spellbook_open`, `Sword_Golden`, `Shield_Celtic_Golden` | Seluruh senjata 21 Job (Tier 1–3 + *Starlight Glow* shader untuk Tier 4) |
| **Dungeon & Dekorasi Kota** | `KayKit_Dungeon_Pack_1.1_FREE\` (211 `.gltf`) | `banner_*`, `wall_*`, `pillar_*`, `floor_*`, `chest_*`, `torch_*` | Dekorasi **Balai Guild** & **Kantor Pemerintah**, serta seluruh struktur `StarlightRuins` & `AstralSanctum` |

### 2.3 Lingkungan 6 Zona Map
| Zona | Sumber Folder | Aset Kunci yang Dipakai |
| :--- | :--- | :--- |
| **Hutan Starlight (`StarlightForest`)** *(Start, Lv.1–10)* | `Ultimate Nature Pack - Jun 2019\Blends\` + `RPG Asset Pack` (`Gems`) | `CommonTree_*`, `BirchTree_*`, `Flowers_*`, `Grass_*`, `BushBerries_*`, `WoodLog`, batu kristal bintang lembut, jalan setapak menuju gerbang kota |
| **Sunny Harbor** *(Kota Utama)* | `Ultimate Fantasy RTS - Aug 2022\glTF\` *(langsung pakai `.gltf`!)* + `Modular Medieval Buildings - Jul 2017\Blends\` | **`TownCenter_*`** *(Kantor Pemerintah)*, **`Barracks_*` / `Archery_*`** *(Balai Guild)*, `Market_*` *(Potion & Pet Shop)*, `Houses_*`, `Port_*`, `Dock_*`, `Windmill_*`, `WatchTower_*`, `Wall_*`, `Banner`, `Dummy` |
| **Sunny Meadow** *(Lv.10–25)* | `Ultimate Nature Pack - Jun 2019\Blends\` + `Ultimate Fantasy RTS - Aug 2022\glTF\` | `CommonTree_*`, `PineTree_*`, `Bush_*`, `Flowers_*`, `Grass_*`, `Rock_*`, `Wall_*` (gerbang kota di kejauhan), `Windmill_*` |
| **Shroom Forest** *(Lv.25–55)* | `Ultimate Nature Pack - Jun 2019\Blends\` + `Nature Crops Pack - Jan 2020\Blends\` | `BirchTree_*`, `Willow_*`, `WoodLog_Moss`, `TreeStump_*`, `Mushroom_*` (di-scale `3x–5x` menjadi jamur raksasa!) |
| **Starlight Ruins** *(Lv.55–82)* | `Modular Dungeon Pack - Jan 2018\Blends\` + `RPG Asset Pack - May 2017\Blends\` | `ModularFloor`, `ModularStoneWall_*`, `Column`, `Column_Broken*`, `Entrance*`, `Stairs`, `Torch`, `Chest_gold`, `Gems` |
| **Astral Sanctum** *(Lv.82–100)* | `Modular Dungeon Pack - Jan 2018\Blends\` + `RPG Asset Pack - May 2017\Blends\` + `Ultimate Fantasy RTS` (`Temple`, `Wonder`) | Arena batu melayang + pilar kristal `Gems.blend` bersinar ungu-emas + `Candelabrum_tall` + langit kosmik |

### 2.4 Item Drop, Potion & Makanan Pet
| Sumber Folder | File Sumber | Target (`res://assets/models/items/`) | Fungsi di Game |
| :--- | :--- | :--- | :--- |
| `Modular Dungeon Pack - Jan 2018\Blends\` | `Potion.blend`, `Potion2.blend`, `Potion3.blend` | `potion_s.glb`, `potion_m.glb`, `potion_l.glb` | HP Potion S / M / L |
| `Nature Crops Pack - Jan 2020\Blends\` | `Apple_1.blend`, `Carrot_1.blend`, `BushBerries_1.blend`, `Pumpkin_1.blend` | `food_apple.glb`, `food_carrot.glb`, `food_berries.glb`, `food_pumpkin.glb` | Pet Food (`+35 Hunger`, `+5% Affinity`) |
| `RPG Asset Pack - May 2017\Blends\` | `Gems.blend`, `Scroll.blend`, `KnightHelmet.blend` | `gems.glb`, `scroll.glb`, `knight_helmet.glb` | Drop langka, Job Scroll, aksesori |

---

## 3. Daftar Gap Aset & Solusi Otomatis (Phase 1 & Phase 7)
1. **Animasi Combat & Mount untuk `KayKit_Adventurers` *(Satu-satunya gap animasi utama)*:**
   - Model 3D karakter utama kini **langsung memakai `KayKit_Adventurers_2.0_FREE` (`Knight`, `Barbarian`, `Ranger`, `Rogue`, `Rogue_Hooded`, `Mage`)** yang sudah punya 26 animasi gerak/idle/hit/death pada rig 23-bone `Rig_Medium`.
   - Di Phase 1, script Blender 5.3 (`tools/generate_kaykit_combat_anims.py`) membuatkan **6 animasi tambahan** (`Attack_Melee`, `Attack_Heavy`, `Attack_Bow`, `Attack_Cast`, `Dash`, `Sit_Mount`) menjadi `Rig_Medium_CombatMount.glb` (+ 4 opsi rambut modular opsional saat helm disembunyikan).
   - Model tambahan `Elf`/`Orc` & `Imp`/`Puglin` (`Acts=0`) diberi animasi *Idle/Walk/Attack* di Blender/Mixamo bila diaktifkan pada fase ekspansi.
2. **Model Pet Egg & Gold Coin:** Dibuat instan via Blender CLI (`pet_egg.glb` telur pastel berkilau, `gold_coin.glb` koin emas berputar) di Phase 1.
3. **Model Evolusi Pet Stage 1–3 (+ Mount Seat):** Dibuat dari `Slime.blend`, `Bat.blend`, `Dragon.blend` melalui script Blender (variasi skala, warna pastel/emas, tambahan mahkota kecil/sayap cahaya untuk Stage 2 & Stage 3, serta node `MountSeatSocket` pada punggung Stage 2 & Stage 3 agar dapat ditunggangi).
4. **Audio BGM & SFX *(Belum ada di folder `Ide Game`)*:** Di Phase 7, unduh aset CC0 (Pixabay/Freesound) atau hasilkan placeholder SFX ringan, lalu rapikan di **Audacity** dan simpan ke `res://assets/audio/`.

---

## 4. Pipeline Blender 5.3 → Godot 4.7.2 (`.glb`)
Godot 4 bekerja paling cepat dan stabil dengan format **glTF 2.0 Binary (`.glb`)** (bukan `.blend` mentah di repo GitHub yang besar):
- **Aturan Export `.glb` di `tools/blender_batch_export.py`:**
  - `export_format='GLB'`
  - `export_yup=True` *(Godot memakai +Y Up)*
  - `export_apply=True` *(apply modifiers & scale untuk static mesh; matikan apply armature untuk karakter/monster beranimasi)*
  - `export_animations=True`, `export_nla_strips=True` *(untuk monster & karakter beranimasi)*
  - `export_materials='EXPORT'`
- **Aturan Repository:** File `.zip` dan `.blend` sumber tetap di `C:\Users\ADMIN\Documents\Create Game\Ide Game` (TIDAK di-copy seluruhnya ke repo Git). Hanya `.glb` terpilih yang benar-benar dipakai game yang disimpan ke `Starlight/assets/models/`.

---

## 5. Pipeline Figma → Godot UI (`res://assets/ui/`)
- **Ukuran Canvas Acuan:** `1280 x 720` (Desktop 16:9).
- **Ekspor:** Semua frame panel (9-slice), tombol (`normal`, `hover`, `pressed`), bar HP/MP/EXP, dan icon skill (`64x64` → ekspor `@2x` menjadi `128x128 PNG`) disimpan ke `res://assets/ui/`.
- **Integrasi Godot:**
  - Panel bingkai memakai `NinePatchRect` / `StyleBoxTexture` agar tajam di berbagai rasio layar.
  - Apabila pada fase awal (Phase 2–6) aset Figma belum diekspor, Godot menggunakan `StyleBoxFlat` pastel biru-krem-emas sesuai palet di `04_UI_UX_AND_FIGMA_SPEC.md`, lalu diganti tekstur PNG Figma di Phase 7 tanpa ubah logika skrip.

---

## 6. Pipeline Audacity → Godot Audio (`res://assets/audio/`)
- **BGM (`town.ogg`, `meadow.ogg`, `forest.ogg`, `ruins_boss.ogg`):**
  - Stereo `44100 Hz`, normalize puncak ke `-3 dB` (atau loudness `-14 LUFS`), aktifkan loop di Godot (`loop = true`), format **Ogg Vorbis** (kualitas `5`).
- **SFX (`slash.wav`, `hit.wav`, `crit.wav`, `coin.wav`, `levelup.wav`, `potion.wav`, `evolve.wav`, `ui_click.wav`):**
  - Mono `44100 Hz`, potong *silence* di awal & akhir (< 5ms lead-in), normalize ke `-6 dB`, ekspor **WAV 16-bit PCM** untuk SFX pendek (< 2 detik) agar zero-latency.
