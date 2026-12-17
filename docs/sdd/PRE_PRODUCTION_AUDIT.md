# Asset & Toolchain Audit — Post-Phase 1 Status (**Starlight Tales**)

> **Tanggal Audit Awal:** 2026-12-14  
> **Pembaruan Terakhir:** 2026-12-16 *(Pasca-SDD v3.0 Asset Pack + 14 NPC Chibi [6 Human + 8 Non-Player Chibi Unik] — Verifikasi **329 Model 3D**, `66/66 PASS` Blender, `0 errors` di Godot 4.7.2)*  
> **Lingkup:** Verifikasi seluruh toolchain lokal + audit inventaris aktual aset 3D, VFX, UI, & audio di `C:\Users\ADMIN\Documents\Create Game\Ide Game\Starlight Tales\assets\` dan folder mentah `Ide Game\`.

---

## 1. Audit Toolchain Lokal (Seluruhnya Terverifikasi)

| Tool | Status Verifikasi | Temuan Teknis | Status Kesiapan |
| :--- | :---: | :--- | :--- |
| **Godot 4.7.2** (`Godot_v4.7.2-stable_win64.exe` & `_console.exe`) | ✅ **Aktif & Teruji** | `4.7.2.stable.official.ed1daf0bf` di `C:\Users\ADMIN\Documents\Aplikasi\` + wrapper `tools\godot_console.cmd`. Berhasil `--headless --import` seluruh 191+ aset (`0 errors`). | **Siap pakai.** Pastikan Export Templates 4.7.2 terpasang sebelum Phase 7. |
| **Blender 5.3.0** (`blender.exe` + `blender-launcher.exe`) | ✅ **Aktif & Teruji** | `Blender 5.3.0` berhasil mengekspor semua Quaternius `.blend`, mem-fix material lama, membuat evolusi Pet, & mengonversi `.vrm` VRoid via CLI headless. | **Siap pakai** (7 script otomatisasi sudah ada di `tools/`). |
| **VRoid Studio 2.17.1** (`VRoidStudio.exe`) | ✅ **Aktif & Terpakai** | Sudah menghasilkan `AvatarSample_A.vrm` (Lyra/Cewek), `AvatarSample_C.vrm` (Kael/Cowok), `Kael.vroid`, & `Lyra.vroid` sebagai fondasi karakter utama anime berkualitas tinggi. | **Siap pakai** untuk ekspansi kostum/rambut. |
| **Figma Desktop + Figma MCP** (`app-126.8.18\Figma.exe`) | ✅ **Aktif & Login** | Login terverifikasi via `whoami` atas nama **`Devi Novita Sari`** (`Starter`, `View` seat). | Desain 8 frame UI dibuat di Figma Desktop lalu diinspeksi/ekspor via MCP pada Phase 7. |
| **Audacity** (`audacity.exe`) | ✅ **Ada** | Siap untuk trim, normalize, dan ekspor `.ogg` (BGM) & `.wav` (SFX). | Dipakai pada Phase 7 saat aset audio CC0 masuk. |
| **Git** (`git.exe`) | ✅ **Aktif & Terinisialisasi** | `git 2.50.0`, repo lokal `Starlight Tales` (`main`) sudah terhubung ke `https://github.com/ekaprasetiahusen/Starlight.git` (2 commit lokal: `20f8a81`, `faaa5a2`). | Siap commit Phase 2+ & push ke remote saat dikonfirmasi user. |

---

## 2. Audit Inventaris Aset 3D yang Sudah Tersedia di Proyek (`Starlight Tales\assets\models\`)

Seluruh aset di bawah ini **sudah dikonversi/dikurasi, diverifikasi via `tools/verify_all_assets.py` (21/21 PASS), dan terimpor bersih (`0 errors`) di Godot 4.7.2**:

| Kategori Folder | Jumlah Model | Daftar Aset Kunci | Status & Catatan Teknis |
| :--- | :---: | :--- | :--- |
| **`characters/` (Player VRoid Chibi)** | **6 `.glb`** | `player_fighter_m/f.glb`, `player_rogue_m/f.glb`, `player_mage_m/f.glb` | ✅ **SIAP GAMEPLAY!** Chibi 2.85 kepala, 91–135 bone, *continuous skinned mesh*, 58 Facial Shape Keys, 4 socket, **7 animasi** termasuk genggaman 5 jari & `Sit_Mount`. |
| **`characters/` (Anime Hero Prototipe)** | **1 `.glb`** | `player_starlight_styled.glb` | 🟡 **Prototipe Visual Siap** (~5.75 kepala, 135 bone, 58 Shape Keys, tanpa kacamata). Jika ingin dipakai di gameplay, perlu polesan ringan ujung dagu + pasang 7 animasi & 4 socket. |
| **`characters/` (KayKit NPC + Hair)** | **13 `.glb`** | 6 Adventurers (`Knight`, `Barbarian`, `Ranger`, `Rogue`, `Rogue_Hooded`, `Mage`), 3 shared anim rigs (`General`, `MovementBasic`, `CombatMount` = **32 animasi**), 4 rambut modular (`hair_spiky/bob/ponytail/long`) | ✅ **SIAP GAMEPLAY!** Berfungsi sebagai NPC beranimasi (*Job Master*, *Penjaga*, *Guild Master*, *Shopkeeper*) & variasi rambut. |
| **`characters/accessories/`** | **3 `.glb`** | `hat_cat_ears.glb`, `hat_wizard_star.glb`, `knight_helmet.glb` | ✅ **SIAP!** Untuk kosmetik **Starlight Store** & `HeadAccessorySocket`. |
| **`npcs/` (Fantasy Races Kit)** | **4 `.glb`** | `Elf_Female.glb`, `Elf_Male.glb`, `Orc_Female.glb`, `Orc_Male.glb` (65 bone + 38 tekstur PBR) | ⚠️ **`0 Animasi`** — siap dipakai sebagai NPC ekstra setelah retarget animasi Idle/Talk. |
| **`monsters/`** | **12 `.glb`** | **10 Animated Quaternius:** `slime`, `frog`, `rat`, `snake`, `snake_boss`, `spider`, `wasp`, `bat`, `skeleton`, `dragon` (semua material BSDF sudah diperbaiki)<br>**2 Bestiary Ekspansi:** `imp.glb`, `puglin.glb` (55 bone, `0 anim`) | ✅ **10/10 Monster & Boss Inti SIAP!** `imp` & `puglin` siap sebagai konten ekspansi setelah diberi animasi. |
| **`pets/`** | **12 `.glb`** | `pet_bird_t1..t3`, `pet_pegasus_t1..t3`, `pet_bat_t1..t3`, `pet_dragon_t1..t3` | ✅ **SIAP! (Cute Chibi Smooth Edition)** Menggantikan Slime & Puglin; skala 1:1, pelana jelas + `MountSeatSocket` di T2 & T3, mahkota & halo di T3, 4–5 animasi. |
| **`weapons/`** | **53 `.gltf`/`.glb`** | `sword_A..E`, `sword_golden`, `claymore`, `shield_A..C`, `shield_celtic_golden`, `axe_A..C`, `axe_double`, `hammer_A..C`, `hammer_double`, `dagger_A..B`, `bow_A..B`, `bow_golden`, `bow_evil`, `staff_A..B`, `ice_staff`, `wooden_staff`, `staff_holy`, `spellbook_open`, `scythe`, `spear_A`, `halberd`, `fistweapon_A..B`, dll. | ✅ **SIAP!** Mencakup seluruh senjata 21 Job (Tier 1–4); tinggal tambah shader *Starlight Glow* untuk Tier 4 di Phase 5. |
| **`items/`** | **11 `.glb`** | `potion_s/m/l`, `food_apple/berries/carrot/pumpkin`, `gold_coin`, `pet_egg`, `reset_scroll`, `starlight_gems` | ✅ **SIAP!** Mencakup seluruh item drop, potion, makanan Pet, telur, & scroll reset. |
| **`env_nature/`** | **26 `.glb`** | Pohon (`common`, `birch`, `pine`, `willow`), semak, bunga, rumput, 4 jamur, 3 batu, tunggul, batang berlumut | ✅ **SIAP!** Mencakup `StarlightForest`, `SunnyMeadow`, & `ShroomForest`. |
| **`env_town/`** | **23 `.gltf`** | `TownCenter_*` (Pemerintah), `Barracks_*` & `Archery_*` (Guild), `Market_*`, `Houses_*`, `Port_*`, `Dock_*`, `Windmill`, `WatchTower`, `Wall*`, `Temple`, `Wonder`, peti/tong | ✅ **SIAP!** Mencakup seluruh Kota `SunnyHarbor` & kuil `AstralSanctum`. |
| **`env_ruins/`** | **30 `.gltf`** | Lantai, tembok modular, pilar, tangga, reruntuhan, obor, peti emas, 6 banner warna, meja/kursi | ✅ **SIAP!** Mencakup `StarlightRuins`, `AstralSanctum`, & dekorasi Guild/Pemerintah. |
| **`materials/`** | **1 `.gdshader`** | `toon_base.gdshader` | ✅ **SIAP!** Cel-shading 2-band + rim light lembut. |

### Aset Sumber Tambahan di Root `Ide Game\` *(Belum Dipindahkan ke Proyek)*
- **`Starlight.svg` (11.8 MB):** Aset vektor logo/ilustrasi *Starlight* — dapat dirasterisasi menjadi logo PNG tajam untuk `MainMenu.tscn`.
- **`Kael.vroid`, `Lyra.vroid`, `Kael.xwear`, `AvatarSample_A.vrm`, `AvatarSample_C.vrm`:** File mentah VRoid Studio untuk membuat variasi kostum/rambut baru.
- **`frieren model.blend`/`.fbx` & `stark.blend`/`.fbx`:** Model anime tambahan di folder lokal *(opsional/referensi pribadi — hindari distribusi komersial)*.
- **`craftpix-781618-free-tree-3d-low-poly-pack.zip`:** Variasi pohon low-poly opsional.

---

## 3. Daftar Status Aset SDD v3.0 (Pasca-Eksekusi Paket Upgrade Aset)

### ✅ A — Sudah Selesai, Terverifikasi (`103/103 PASS` Blender + `0 Errors` Godot 4.7.2) & Siap Pakai
- **Logo & Ikon Resmi (`res://assets/ui/logo/` + `res://icon.png`):** `starlight_tales_logo.png` (`929×593` transparan), `starlight_tales_icon.png` (`512×512`) + `res://icon.png` (`config/icon`), & `logo_starlight.png` (`1024×260`).
- **329 Model 3D `.glb`/`.gltf`** lengkap di `assets/models/`:
  - **13 Karakter Player beranimasi penuh** (`player_fighter/rogue/mage_m/f`, `player_elf_m/f`, `player_orc_m/f`, `player_vanguard_m`, `player_sage_f`, `player_starlight_styled`) — seluruhnya punya **12 animasi gameplay & 4 socket standar**.
  - **8 NPC Chibi Unik Non-Player (`npcs/`):** `npc_arena_captain`, `npc_arcane_elder`, `npc_town_guard`, `npc_dwarf_smith`, `npc_tower_wizard`, `npc_hunter_master`, `npc_relic_trader`, `npc_village_elder` (wajah & siluet 100% berbeda dari karakter utama, 4 socket, 3–4 animasi NPC).
  - **6 NPC Human Chibi (VRoid 2.85 Kepala — `npcs/`):** `npc_guild_master`, `npc_governor`, `npc_blacksmith`, `npc_quest_receptionist`, `npc_potion_merchant`, `npc_forest_guide`.
  - **8 Aksesoris 6-slot** (`hat_*`, `wing_starlight`, `wing_angel`, `cape_royal`, `crown_starlight`, `bandana_rogue`), **6 NPC KayKit (32 anim)**, & **4 NPC Elf/Orc beranimasi**.
  - **12 Monster & Boss beranimasi** (termasuk `imp.glb` & `puglin.glb` 55 bone, 4 animasi combat).
  - **12 Evolusi Pet & Mount Lucu (`pets/`):** **`pet_bird_t1..t3`**, **`pet_pegasus_t1..t3`**, **`pet_bat_t1..t3`**, & **`pet_dragon_t1..t3`** (menggantikan Slime & Puglin; skala 1:1 + pelana jelas + `MountSeatSocket` + 4–5 animasi).
  - **53 Senjata PBR**, **21 Item 3D** (termasuk 5 material tempa/kunci + 5 gem socket), **49 aset Kota** (termasuk props 2017 BSDF-fixed & RTS Lv.2–3), **33 Ruins** (termasuk `animated_chest`), **26 Nature**, **20 Crops**, **28 Bioma (`autumn`, `snow`, `desert`)**, & **23 Interior KayKit**.
- **2 Shader & 9 VFX Scene:** `toon_base.gdshader`, **`weapon_enhance_aura.gdshader` (`+1..+10`)**, `EnhanceAuraFx`, `LootBeam` (6 Rarity), `AoETelegraph`, `LevelUpFx`, `EvolutionFx`, + 4 VFX Phase 3.
- **Audio CC0 Asli (30 File — `0 Missing`):** **6 BGM `.ogg` (`-14 LUFS`)** (`main_menu`, `town`, `forest_start`, `meadow_field`, `dungeon`, `ruins_boss`) & **24 SFX `.wav` (`-6 dB` mono)** — ter-wire penuh ke `AudioManager` & diverifikasi di `verify_phase3.gd`.
- **Master Monitoring Checklist:** `ASSET_CHECKLIST.md` aktif & tersinkron ke `docs/sdd/ASSET_CHECKLIST.md`.

### 🔧 B — Tersisa untuk Integrasi Poles Phase 7 & Ekspansi (Non-Blocker)
1. **UI 2D Figma (`res://assets/ui/` — Phase 7):** 12 frame Figma + ikon 21 Job, 45 Skill, 11-slot Equipment/Costume, Gem & Material Tempa.
2. **Voice Karakter & Full 3D Skinned Costume Parts *(Opsional Opsi 2)*:** Bila ingin voice karakter atau baju/celana/gloves/sepatu berganti siluet 3D penuh di atas Opsi 1, ekspor pakaian modular tambahan dari VRoid Studio (`.vrm`/`.xwear`) atau Blender.

---

## 4. Kesimpulan Kesiapan SDD v3.0
- **Core MVP (Phase 4–7):** **100% aset 3D, shader tempa, VFX, logo, & audio dasar sudah siap di proyek** — langsung lanjut membangun Phase 4 (6 Zona, Hunting Loot 6 Rarity, Blacksmith, Quest) dan wiring audio!
- **Full-Scale Expansion (Phase 8–10):** **~95% aset 3D ekspansi sudah siap** (3 ras, 8 preset, Pet #4 Puglin, 20 crops, 3 bioma baru, bangunan RTS Lv.2–3, & interior dungeon).
