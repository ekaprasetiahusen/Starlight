# Pre-Production Audit — Toolchain & Asset Inventory (**Starlight Tales**)

> **Tanggal Audit:** 2026-12-14  
> **Lingkup:** Verifikasi langsung seluruh aplikasi lokal di PC + pengujian teknis 9 pack aset 3D di `C:\Users\ADMIN\Documents\Create Game\Ide Game` terhadap kebutuhan SDD **Starlight Tales**.

---

## 1. Audit Toolchain Lokal (Status & Rekomendasi Upgrade)

| Tool | Status Verifikasi | Temuan Teknis | Perlu Upgrade / Tambahan? |
| :--- | :---: | :--- | :--- |
| **Godot 4.7.2** (`Godot_v4.7.2-stable_win64.exe` & `_console.exe`) | ✅ **Ada & Teruji** | Kedua binary **sudah ada berdampingan** di `C:\Users\ADMIN\Documents\Aplikasi\`! Uji `_console.exe --version` menghasilkan **`4.7.2.stable.official.ed1daf0bf`** langsung di stdout. Wrapper `Starlight Tales\tools\godot_console.cmd` telah dibuat (file `_console.exe` 198 KB memang harus tetap berdampingan dengan `.exe` utama 180 MB agar bisa berjalan). | **Siap pakai.** Pastikan Export Templates 4.7.2 terpasang sebelum Phase 7. |
| **Blender 5.3.0** (`blender.exe` + `blender-launcher.exe`) | ✅ **Ada & Teruji** | Terverifikasi `Blender 5.3.0 (2026-11-10)`. **Berhasil membuka file `.blend` Quaternius 2017–2020** beserta armature & seluruh animasinya via CLI `--background`. | **Tidak perlu upgrade** (sudah sangat baru). Cukup terapkan script auto-upgrade material (`BSDF_DIFFUSE` → `BSDF_PRINCIPLED`) saat ekspor `.glb` untuk pack 2017. |
| **Figma Desktop + Figma MCP** (`app-126.8.18\Figma.exe`) | ✅ **Aktif & Login** | Terverifikasi login via `figma_figma/whoami` atas nama **`Devi Novita Sari`** (`devinovita0910@gmail.com`, Starter plan, `code_layers_enabled: true`). | **Catatan Seat:** Seat saat ini `View` (bisa baca/inspeksi/ambil konteks desain & screenshot via MCP; untuk pembuatan/edit file desain bisa langsung di Figma Desktop lalu dibaca/diintegrasikan AI via MCP). |
| **Audacity** (`audacity.exe`) | ✅ **Ada** | Terinstal & siap untuk trim, normalize, dan ekspor `.ogg` (BGM) & `.wav` (SFX). | **Tidak perlu upgrade.** |
| **Git** (`git.exe`) | ✅ **Ada & Teruji** | `git version 2.50.0.windows.1` aktif di PATH. | **Belum dilakukan:** Clone/init repo `https://github.com/ekaprasetiahusen/Starlight.git` ke `C:\Users\ADMIN\Documents\Create Game\Starlight` (masuk Phase 0). |
| **Tools Pendukung Tambahan *(Opsional)*** | ℹ️ **Opsional** | Saat ini belum ada editor gambar raster khusus (untuk *portrait* karakter chibi 2D / ikon skill warna-warni). | **Opsional:** **Krita** (gratis) jika ingin menggambar *portrait* chibi sendiri, atau gunakan **Figma + Game-Icons.net** untuk ikon skill & UI tanpa install software tambahan. |

---

## 2. Audit 9 Pack Aset 3D yang Tersedia (`Ide Game`)

Total 9 pack sudah di-ekstrak (~485 MB folder + zip arsip). Semua berasal dari **@Quaternius (CC0 Public Domain)**.

| Pack Aset | Status | Hasil Uji Teknis Blender 5.3 | Perlu Di-Upgrade? |
| :--- | :---: | :--- | :--- |
| **1. `Animated Monster Pack`** (4 mob) | ✅ **Sangat Siap** | `Slime` (4 anim), `Bat` (5 anim), `Dragon` (5 anim), `Skeleton` (5 anim) — seluruhnya sudah `Principled BSDF` & animasi utuh! | **Upgrade Ringan (Phase 1):** Ekspor ke `.glb`, tambah varian warna/mahkota & `MountSeatSocket` untuk evolusi Pet Stage 2 & 3. |
| **2. `Easy Animated Enemy Pack`** (6 mob) | ✅ **Sangat Siap** | `Frog` (4 anim), `Rat` (6 anim), `Snake` & `Snake_Angry` (5 anim), `Spider` (5 anim), `Wasp` (3 anim) — semua `Principled BSDF` & siap pakai! | **Konversi ke `.glb` saja** + scale `1.8x` untuk *Alpha Viper Mini-Boss*. |
| **3. `Medieval Weapons Pack`** (24 item) | ✅ **Sangat Siap** | `Sword`, `Claymore`, `Dagger`, `Bow`, `Arrow`, `Shield`, `Axe_Double`, `Hammer_Double`, `Scythe` — `Principled BSDF` & warna utuh. | **Upgrade Ringan (Phase 1/5):** Cek titik pivot (*origin*) di gagang senjata + tambah efek *Starlight Glow* shader untuk senjata Tier 4. |
| **4. `Ultimate Fantasy RTS`** (128 item) | ✅ **Langsung Pakai!** | Sudah punya folder **`glTF/`** (`Houses`, `Market`, `TownCenter`, `Barracks`, `Archery`, `Port`, `Dock`, `Windmill`, `Temple`, `Wonder`) siap masuk Godot 4 tanpa konversi Blender! | **Tidak perlu konversi.** Cukup pilih ~20 bangunan inti untuk `SunnyHarbor` (Balai Guild, Kantor Pemerintah, Toko, Dermaga) & `AstralSanctum`. |
| **5. `Ultimate Nature Pack`** (150 item) | ✅ **Siap Pakai** | `CommonTree`, `BirchTree`, `PineTree`, `Willow`, `Flowers`, `Grass`, `Rock` — sudah `Principled BSDF` & warna utuh. | **Ekspor `.glb` selektif** (~25–30 model inti untuk `StarlightForest`, `SunnyMeadow`, `ShroomForest`) agar repo tidak bengkak. |
| **6. `Nature Crops Pack`** (102 item) | ✅ **Siap Pakai** | `Mushroom_1..`, `Apple`, `Carrot`, `BushBerries`, `Pumpkin` — sudah `Principled BSDF`. | **Ekspor `.glb` selektif** (~10 model saja: jamur raksasa untuk `ShroomForest` + 4 buah untuk makanan Pet). |
| **7. `Modular Dungeon Pack`** (41 item) | ✅ **Siap Pakai** | `Potion`..`Potion6`, `ModularFloor`, `ModularStoneWall`, `Column`, `Torch`, `Chest` — sudah `Principled BSDF`. | **Ekspor `.glb` selektif** (~20 model) untuk `StarlightRuins`, `AstralSanctum`, dan item Potion. |
| **8. `RPG Asset Pack - May 2017`** (14 item) | ⚠️ **Perlu Upgrade Material** | **Temuan Penting:** `Staff.blend`, `IceStaff.blend`, `WoodenStaff.blend`, `Gems.blend` memakai material **Blender lama (non-Principled BSDF)** sehingga warna terbaca abu-abu `(0.8, 0.8, 0.8)` saat dibuka di Blender 5.3! | **WAJIB Upgrade (Otomatis via Script Phase 1):** Konversi node material lama ke `Principled BSDF` + beri warna kayu/kristal pastel yang cerah (biru es, emas suci, ungu bintang) sebelum ekspor `.glb`. |
| **9. `Modular Medieval Buildings - Jul 2017`** (30 item) | ⚠️ **Perlu Upgrade Material** | **Temuan Penting:** Sama seperti pack 2017 di atas (`bsdf=False`, warna abu-abu). | **Opsional / Upgrade Ringan:** Mayoritas bangunan kota sudah tercukupi oleh **`Ultimate Fantasy RTS` (glTF baru)**; hanya `Banner`, `Bridge`, `Dummy`, `Target` yang perlu di-recolor otomatis ke `Principled BSDF`. |

---

## 2B. Update Audit — 5 Pack Baru yang Baru Ditambahkan (Hasil Uji Blender 5.3)

| Pack Baru | Status | Hasil Uji Teknis Blender 5.3 | Peran & Upgrade yang Diperlukan |
| :--- | :---: | :--- | :--- |
| **`KayKit_Adventurers_2.0_FREE`** | ✅ **P0 TERATASI!** | **6 karakter `.glb` native** (`Knight`, `Barbarian`, `Ranger`, `Rogue`, `Rogue_Hooded`, `Mage`, rig bersih **23 bone `Rig_Medium`**) + **26 animasi** (`Idle_A/B`, `Walking_A/B/C`, `Running_A/B`, `Jump_*`, `Hit_A/B`, `Death_A/B`, `Interact`, `PickUp`, `Throw`, `Use_Item`) + 31 gear `.gltf`! | **Upgrade Wajib (Ringan):** Pack FREE ini **belum punya animasi Combat & Mount** (`Attack_Melee`, `Attack_Bow`, `Attack_Cast`, `Dash`, `Sit_Mount`). AI akan membuatkan 1 file `Rig_Medium_CombatMount.glb` lewat Blender 5.3 (atau Mixamo) yang langsung dipakai bersama oleh seluruh 6 karakter! |
| **`KayKit_FantasyWeaponsBits_1.0_FREE`** | ✅ **Sangat Siap** | 31 senjata `.gltf` PBR modern (`sword_A..E`, `staff_A..B`, `bow_A..B`, `dagger_A..B`, `axe_A..C`, `hammer_A..C`, `shield_A..C`, `spear_A`, `halberd`). | **Menggantikan `RPG Asset Pack 2017` yang materialnya rusak!** Cukup tambah *Starlight Glow* shader untuk senjata Tier 4. |
| **`KayKit_Dungeon_Pack_1.1_FREE`** | ✅ **Sangat Siap** | **211 aset `.gltf` PBR modern** (tembok, pilar, gerbang, lantai, banner warna-warni, peti, obor) — jauh lebih rapi & serasi daripada `Modular Medieval 2017` & `Dungeon 1.0`. | Langsung pakai untuk `StarlightRuins`, `AstralSanctum`, dan dekorasi **Balai Guild / Kantor Pemerintah**. *(Abaikan versi lama `Dungeon Pack 1.0` yang ter-ekstrak lepas di root).* |
| **`Characters - Fantasy Races Kit[Standard]`** | ⚠️ **Belum Ada Animasi** | 4 model `.glb` (`Elf_Female`, `Elf_Male`, `Orc_Female`, `Orc_Male`, **65 bone**, 38 tekstur PNG) — **`Acts(0): []`** (belum berisi klip animasi). | **Perlu Upgrade Animasi** (retarget via Mixamo/Blender) jika dipakai sebagai Player/NPC aktif; cocok untuk variasi NPC kota (*Guild Receptionist*, *Governor*, *Pemandu Hutan*) atau opsi Ras di Character Creation. |
| **`Bestiary - Dungeon Monsters Kit[Standard]`** | ⚠️ **Belum Ada Animasi** | 2 monster `.glb` (`Imp`, `Puglin`, **55 bone**, 16 tekstur PNG) — **`Acts(0): []`** (belum berisi klip animasi). | **Perlu Upgrade Animasi** (Mixamo/Blender) sebelum masuk combat; `Puglin` sangat lucu sebagai kandidat monster hutan atau Pet ke-4 di masa depan! |
| **`craftpix-781618-free-tree-3d-low-poly-pack.zip`** | ℹ️ **Opsional** | Masih berupa `.zip` (476 KB). | Opsional (boleh diekstrak bila ingin variasi pohon tambahan di luar `Ultimate Nature Pack`). |

---

## 3. Daftar Aset Baru & Upgrade yang Masih Tersisa (Updated Gap List)

### 🔴 Prioritas P0 — Wajib Dibuat / Di-Upgrade (Sangat Ringan Sekarang!)
1. **Animasi Combat & Mount untuk `KayKit_Adventurers` (`Rig_Medium_CombatMount.glb`):**
   - Hanya perlu **5–6 animasi tambahan** (`Attack_Melee`, `Attack_Heavy`, `Attack_Bow`, `Attack_Cast`, `Dash`, `Sit_Mount`) pada rig 23-bone `Rig_Medium` (dibuat otomatis via Blender 5.3 di Phase 1 atau retarget dari Mixamo).
   - *(Opsional untuk Character Creation: 4 sub-mesh rambut kecil yang menempel ke kepala saat helm/hood disembunyikan).*

### 🟠 Prioritas P1 — Pet Evolution, Mount, Loot & VFX
2. **Varian Evolusi Pet Stage 2 & Stage 3 + `MountSeatSocket`:** Dibuat di Blender 5.3 dari `Slime.blend`, `Bat.blend`, `Dragon.blend` (sudah punya animasi lengkap!).
3. **Item Drop & Aksesoris Store (`pet_egg.glb`, `gold_coin.glb`, `hat_wizard_star.glb`, `hat_cat_ears.glb`):** Dibuat otomatis via Blender 5.3.
4. **Animasi untuk `Elf/Orc` & `Imp/Puglin` *(Opsional / Tahap Lanjutan)*:** Tambahkan animasi `Idle/Walk/Attack` via Mixamo atau Blender jika ingin memakai `Elf` sebagai NPC beranimasi & `Imp/Puglin` sebagai monster ekstra.
5. **VFX 3D & Toon Shader (di Godot 4.7.2):** `SlashArc`, `Projectile`, `AoETelegraph`, `TargetRingDecal`, `LevelUpFx`, `EvolutionFx`, `WeaponGlowT4`.

### 🟡 Prioritas P2 — UI 2D (Figma) & Audio (Audacity)
6. **UI 2D & Ikon (`res://assets/ui/`):** 8 frame Figma (`StarlightTales_UI`), 21 ikon Job, & 45 ikon Skill (bisa pakai Figma + https://game-icons.net).
7. **Audio BGM & SFX (`res://assets/audio/`):** 5 BGM loop (`.ogg`) + 10+ SFX (`.wav`) dari Pixabay/Freesound CC0 yang dirapikan di Audacity.

---

## 4. Kesimpulan Terbaru
- **Kesiapan Aset 3D sekarang naik dari ~85% → ~95% SIAP!**
- Kita **TIDAK perlu lagi membuat model karakter manusia dari nol** dan **TIDAK bergantung lagi pada pack 2017 yang materialnya rusak**.
- Yang tersisa untuk dibuat/di-upgrade hanyalah: **(1) 5–6 animasi Combat & Mount untuk rig KayKit**, **(2) evolusi Pet + `MountSeatSocket` + `pet_egg`/`gold_coin`**, **(3) VFX 3D di Godot**, serta **(4) UI Figma & Audio Audacity**.
