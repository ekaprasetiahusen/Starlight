# 04 — UI/UX & Figma Design Specification

Dokumen ini menjadi acuan desain visual di **Figma** (`C:\Users\ADMIN\AppData\Local\Figma\app-126.8.18\Figma.exe`) sekaligus spesifikasi implementasi `Control` scene di **Godot 4.7.2** agar selaras dengan konsep tampilan **Starlight Tales**.

---

## 1. Design Tokens (Palet Warna & Tipografi)

### 1.1 Warna Utama (**Tema Resmi: *Starlight Astral Royal*** — Serasi Logo Bulan Sabit Emas & Kristal Bintang Biru)
| Token | Hex | Penggunaan |
| :--- | :---: | :--- |
| `royal_surface` | `#0E1B37` *(94%)* | Background utama panel modal & kartu menu (*Midnight Sapphire Glass*) |
| `royal_card` | `#182C55` *(95%)* | Kartu sub-bagian, slot item, tombol sekunder |
| `royal_header` | `#1E3C73` *(96%)* | Header banner modal & judul layar |
| `sky_primary` | `#2A6DB8` | Tombol aksi biru safir, highlight pilihan |
| `crystal_cyan` | `#57D7FF` | Aksen kristal biru bintang, teks harga/preview, kilau ikon |
| `gold_border` | `#D9B058` | Bingkai luar panel & bingkai *Gold Filigree* pada 45 ikon skill |
| `gold_bright` | `#FFD859` | Judul header, tab aktif, tombol `AUTO` aktif, bingkai 6 Ultimate `[R]` |
| `text_light` / `text_sub` | `#F4F8FF` / `#B8D2F2` | Teks utama putih mutiara & deskripsi biru lembut di atas panel safir |
| `ink_dark` | `#1B140A` | Teks gelap kontras tinggi di atas tombol emas terang |
| `hp_red` | `#E84A5F` | HP bar Player & Monster |
| `mp_blue` | `#3FA9FF` | MP bar Player |
| `exp_gold` | `#F6C344` | EXP bar Player |
| `affinity_pink` | `#F06A9B` | Bar Affinity Pet |
| `hunger_orange` | `#F29938` | Bar Mood/Hunger Pet |
| `cta_green` | `#2FA866` | Tombol aksi utama (`LANJUTKAN`, `MULAI PETUALANGAN`, `ADVANCE JOB`, `BUY`) |
| `boss_purple` | `#8B5CF6` | Bingkai Boss HP Bar (`Celestial Starlight Dragon`) |

### 1.2 Tipografi & Ukuran
- **Font Heading / Judul Banner:** Rounded Fantasy Sans (contoh gratis Google Fonts: `Fredoka` Bold / `Nunito` ExtraBold)
- **Font Body / Angka Stat:** `Nunito` SemiBold / Bold (angka jelas terbaca saat combat)
- **Skala Ukuran (pada 1280×720):**
  - Modal Title: `26px` (dengan outline gelap `2px`)
  - Section Header: `16px`
  - HUD Label / Stat: `14px`
  - Keybind Badge (`[1]`, `[Q]`): `11px`
  - Floating Damage: `20px` biasa (putih + outline gelap), `28px` untuk `CRIT!` (kuning-oranye + outline merah tua)

---

## 2. Daftar Frame Figma (`StarlightTales_UI.fig` — 12 Frame SDD v3.0)
Buat 1 file Figma bernama `StarlightTales_UI` dengan **12 frame** ukuran `1280×720` (plus halaman `Components` untuk 9-slice, bingkai 6 Rarity, & icon):

1. **Frame 01 — `Screen_MainMenu`:** Layar utama saat masuk game (menggunakan logo resmi **`res://assets/ui/logo/starlight_tales_logo.png`** `929×593` transparan — bulan sabit emas, kristal bintang biru bersayap, tipografi emas *STARLIGHT* & pita biru *TALES* — tombol **Lanjutkan / Load** + kartu preview save jika ada, **Mulai Baru**, **Store**, **Pengaturan**, **Keluar** di atas latar 3D hidup).
2. **Frame 02 — `Screen_CharacterCreation`:** Layar pembuatan karakter 3D multi-langkah (**Gender → 7 Preset Karakter [Human / Elf / Anime; Orc sebagai NPC] → Edit Rambut/Mata/Kulit/Set Kostum/Aksesoris → Pilih Base Job Lv. 1** + pedestal putar `360°`).
3. **Frame 03 — `HUD_OpenField`:** Overlay layar gameplay *real-time* (Player Status, Pet/Mount, Target/Boss Bar, World Boss Banner, Minimap + Quest Tracker, Hotbar 6 Skill + Potion + AUTO, Combat Log).
4. **Frame 04 — `Modal_Stats_Equipment_Costume`:** Panel alokasi 4 stat (`STR/AGI/INT/VIT`), **Paperdoll 11-Slot Combat Gear** (`weapon`, `offhand`, `head`, `top`, `bottom`, `gloves`, `boots`, `back`, `ring`, `necklace`, `earring`) + **Tab 2: 6-Slot Fashion Costume Set** (menampilkan status Set Bonus `2/4/6-Pc`), lencana **Guild Rank**, **Title**, & tas item (dengan warna bingkai 6 Rarity).
5. **Frame 05 — `Modal_JobTree`:** Pohon Job **4-Tier (21 node: Lv.1 → Lv.20 → Lv.50 → Lv.80)**, panel *preview* job terpilih, angka bonus stat, kotak **Passive Trait**, preview skill & Skill Loadout 6-slot, tombol `ADVANCE JOB` & `RESET BRANCH`.
6. **Frame 06 — `Modal_PetSanctuary`:** Panel Pet aktif (**4 Garis Pet Universal**: `Starlight Bird`, `Starlight Pegasus`, `Moon Wing`, `Luna Drake`, Lv. 1–100, Affinity, Hunger, `FEED`, `HATCH EGG`, `EVOLVE`, jalur Mount Stage 2/3).
7. **Frame 07 — `Modal_Npc_Guild_Gov_Shop`:** Dialog box NPC + **Papan 50 Quest (Tab `Main` / `Side` / `Daily`)** — Balai Guild (*Guild Rank E–S* & Bounty Elite) + Loket Misi Pemerintah (*Gelar, Izin Zona & Progres Upgrade Kota*) + Toko Potion/Pet.
8. **Frame 08 — `Modals_Settings_Store_Pause`:** Overlay **Pengaturan**, **Starlight Store** (Kosmetik, Kostum Set, Pet Skin, Bundle), dan **Pause Menu (`Esc`)**.
9. **Frame 09 — `Modal_Blacksmith_Enhance` *(SDD v3.0)*:** Panel **Tempa Senjata & Armor (`+1` s/d `+7`/`+10`)** dengan preview 3D aura menyala (*Blue / Violet / Gold / Celestial*), slot `Starlight Stone` + toggle `Blessed Protection Scroll`, persentase sukses, **Tab Gem Socket (1–3 slot)**, **Tab Dismantle/Salvage**, & **Tab Transmog**.
10. **Frame 10 — `Modal_Crafting_Cooking_Farm` *(SDD v3.0)*:** Panel resep **Blacksmith Craft (Epic/Legendary)**, **Cooking Buff Food & Gourmet Pet Food**, **Alchemy**, & status kebun **Starlight Farm**.
11. **Frame 11 — `Modal_Warehouse_Bank` *(SDD v3.0)*:** Brankas penyimpanan 120 slot (filter Rarity & Kategori) untuk memindahkan gear & material dari/ke tas.
12. **Frame 12 — `Modal_Dungeon_Tower_Codex` *(SDD v3.0)*:** Gerbang **3 Instanced Dungeon** (cek `Dungeon Key` & preview drop Set), **Endless Starlight Tower (Lantai 1–50)**, serta **Monster Codex & Title Achievement** (klaim bonus stat permanen).

---

## 3. Spesifikasi Layout HUD Real-Time (`scenes/ui/Hud.tscn`)

| Posisi Anchor | Elemen | Detail & Binding |
| :--- | :--- | :--- |
| **Top-Left** | Player Status Frame (`280×96`) | Portrait bulat (56×56), `Lv. X <Job>`, `HPBar`, `MPBar`, `EXPBar`. Tepat di bawahnya: mini portrait Pet aktif + HP/Hunger dot + ikon `Auto-Loot` + tombol kecil **Mount (`[M]`)** *(aktif saat Pet Stage 2+)* |
| **Top-Center** | Target / Boss HP Bar (`360×44` / `480×64`) | Tersembunyi saat tidak ada target. Menampilkan `[Lv. X] Nama Monster` + bar merah. Berubah jadi bingkai ungu-emas saat Boss terdeteksi (`boss_engaged`) |
| **Top-Right** | Circular Minimap (`156×156`) + Quest Tracker | Nama zona di pita atas (`Sunny Meadow`), titik hijau (Player), titik merah (Monster), titik kuning (NPC/Portal). Di bawah minimap: kartu quest aktif (`Defeat Blue Slimes 3/5`) |
| **Bottom-Left** | Compact Combat/System Log (`300×90`) | Transparan gelap lembut, 4 baris terakhir (`+38 EXP`, `Loot: Apple x1`, `Pet collected 12 Gold`) |
| **Bottom-Center** | Real-Time Action Hotbar | Slot berurutan: `[LMB] Hit` \| `[1]` `[2]` `[3]` `[4]` `[5]` \| **`[R] Ult`** *(6 slot skill loadout dari 9 skill terbuka; bingkai emas khusus Ultimate Tier 4; masing-masing dengan `TextureProgressBar` radial cooldown + angka detik)* \| `[Q] Potion (qty)` \| tombol `[AUTO]` menyala emas saat aktif |
| **Bottom-Right** | Quick Menu Buttons | 4 tombol kecil (`44×44`): **Stats (`C`)**, **Job (`J`)**, **Pet (`P`)**, **Bag (`I`)** + indikator titik merah jika ada Stat Point / Job siap naik / Pet siap evolusi |

---

## 4. Spesifikasi Modal Utama

### 4.1 `JobTreeModal.tscn` (Buka via NPC *Job Master* atau tombol `J`)
- **Bagian Kiri (64% lebar):** **4 baris horizontal** dihubungkan garis panah emas:
  - Baris 1 (`Tier 1 — Lv. 1`): `Fighter`, `Rogue`, `Mage`
  - Baris 2 (`Tier 2 — Lv. 20`): `Knight`, `Warrior`, `Ranger`, `Assassin`, `Wizard`, `Cleric`
  - Baris 3 (`Tier 3 — Lv. 50`): `Paladin`, `Gladiator`, `Sniper`, `Shadow`, `Archmage`, `Bishop`
  - Baris 4 (`Tier 4 Ascended — Lv. 80`): `Crusader`, `Destroyer`, `Hawkeye`, `Phantom`, `Starweaver`, `Saint` *(bingkai bintang emas)*
  - *State visual node:* Locked (abu redup), Available (pinggir emas berkedip), Current/Completed (cahaya biru-emas).
- **Bagian Kanan (36% lebar):** Nama Job + deskripsi peran singkat, 3D/2D Preview, angka eksak bonus stat (`+42 INT, +10 VIT`), kotak **Passive Trait Unik**, ikon & detail skill baru, syarat ujian (Level, Quest, Gold), tombol `ADVANCE JOB`, dan tombol kecil `Reset Cabang (Scroll)`.

### 4.2 `PetModal.tscn` (Buka via tombol `P` atau *Pet Shop*)
- **Bagian Kiri (42% lebar):** Pedestal preview Pet (`SubViewport` 3D berputar pelan), nama + level (`Mochi — Lv. 25 / 100`), bar **Affinity (`%`)**, bar **Mood/Hunger**, tombol **FEED** (pilih makanan dari tas) dan **HATCH EGG** (tetaskan telur dari tas).
- **Bagian Kanan Atas:** **Evolution Path** — 3 kotak berpanah (`Lv. 1 Companion → Lv. 25 Mount (+45% Speed) → Lv. 60 Awakened Mount (+75% Speed)`) dengan tahap aktif menyala emas, badge `All Jobs`, tombol **EVOLVE** saat level mencapai 25/60 (+ badge *Starlight Aura* di Lv. 90), dan tombol **Naik / Turun Mount (`M`)**.
- **Bagian Kanan Bawah:** **Pet Abilities** — Toggle `Auto-Loot: ON/OFF`, teks Passive Buff (termasuk bonus `+20%` jika Affinity ≥ 80%), dan ikon Active Pet Skill.

### 4.3 `MainMenu.tscn` (Layar Awal Saat Masuk Game)
- **Latar Belakang:** Mini diorama 3D `StarlightForest` / `SunnyHarbor` hidup dengan kamera *slow pan*, cahaya bintang lembut, dan slime memantul.
- **Atas-Tengah / Kiri:** Logo resmi **Starlight Tales** — **`res://assets/ui/logo/starlight_tales_logo.png`** (`929×593` PNG transparan: bulan sabit emas, kristal bintang biru bersayap, tipografi emas *STARLIGHT* & pita biru *TALES*) melayang bersih tanpa kotak gelap di atas diorama 3D; ikon aplikasi & launcher memakai **`res://assets/ui/logo/starlight_tales_icon.png`** (`512×512`) & `res://icon.png`; versi banner horizontal ringkas tersedia di `res://assets/ui/logo_starlight.png` (`1024×260`).
- **Menu Vertikal Kiri/Tengah (5 Tombol):**
  1. **Lanjutkan (*Continue / Load*)** — Muncul paling atas & menyala hijau/emas **hanya jika `SaveManager.has_save_file()` bernilai `true`** (dilengkapi badge kecil: `StarlightHero • Lv. 12 Fighter • Sunny Harbor`). Jika belum ada save, tombol dalam status nonaktif (*disabled*) atau disembunyikan.
  2. **Mulai Baru (*New Game*)** — Masuk ke `CharacterCreation.tscn` (tampilkan konfirmasi pop-up jika sudah ada save).
  3. **Store (*Starlight Store*)** — Buka `StoreModal.tscn`.
  4. **Pengaturan (*Settings*)** — Buka `SettingsModal.tscn`.
  5. **Keluar (*Exit*)** — Tutup game.

### 4.4 `CharacterCreation.tscn` (Buat Karakter & Pilih Base Job)
Layout 3 kolom responsif:
- **Kolom Kiri (30% — Kustomisasi Karakter):**
  - Field **Nama Karakter** + tombol dadu *Acak Nama*.
  - Pemilih **Gender / Karakter Dasar** (`Cowok — Kael [player_*_m.glb]` / `Cewek — Lyra [player_*_f.glb]`, opsional varian `Anime Styled`) & **Gaya Tubuh** (`Style A` / `Style B`).
  - Pemilih **Gaya Rambut** (`Spiky`, `Bob`, `Ponytail`, `Long`) + grid 8 swatch **Warna Rambut**.
  - Grid 4 swatch **Warna Kulit**, 3 tombol **Gaya Mata**, dan 6 swatch **Warna Outfit**.
- **Kolom Tengah (38% — 3D Chibi Preview Stage):**
  - Karakter 3D berdiri di atas pedestal bintang berputar (*drag* mouse untuk memutar `360°`, tombol zoom wajah/badan).
  - Otomatis mengganti senjata & melakukan animasi pose saat pemain mengklik salah satu Base Job.
- **Kolom Kanan (32% — Pilih Base Job Lv. 1):**
  - 3 kartu besar dapat diklik: **Fighter**, **Rogue**, **Mage** (dengan ikon senjata & deskripsi singkat gaya main).
  - Bar ringkasan kekuatan Job (*HP/DEF*, *ATK*, *Speed/Crit*, *Magic/AoE*) + preview **3 skill awal Lv. 1** + preview cabang Tier 2 yang akan terbuka nanti.
  - Tombol besar hijau di bawah: **MULAI PETUALANGAN** (plus tombol **Kembali ke Menu** di kiri bawah).

### 4.5 `SettingsModal.tscn`, `StoreModal.tscn` & `QuestBoardModal.tscn`
- **SettingsModal:** Tab/bagian *Audio* (Slider Master/BGM/SFX), *Display* (Toggle Fullscreen, Dropdown Resolusi, VSync), *Graphics* (Shadows, Glow), *Controls* (Sensitivitas Kamera) + tombol **Simpan & Tutup** (langsung diterapkan dan disimpan ke `user://starlight_settings.json`).
- **StoreModal:** Header menampilkan saldo **Gold** & **Starlight Coins**; 3 tab (*Kosmetik & Topi*, *Skin Pet*, *Item Bundle*), grid kartu barang lengkap dengan preview, harga, status `Dimiliki / Dipakai`, dan tombol **Beli** / **Pakai**.
- **QuestBoardModal:** Menampilkan **3 Tab (`Main` / `Side` / `Daily`)** untuk 50 Quest Lv. 1–100; dipakai baik oleh **Balai Guild** (tema papan kayu + emblem pedang, tampilkan **Guild Rank E–S** & kontrak berburu/Bounty Elite) maupun **Kantor Pemerintah** (tema bingkai biru-emas resmi, tampilkan **Gelar Warga** & misi logistik/patroli) lengkap dengan tombol **Ambil Quest** dan **Klaim Hadiah**.

---

## 5. Daftar Aset PNG untuk Ekspor dari Figma ke `res://assets/ui/`
### 5.1 Branding & Logo Resmi *(✅ Sudah Tersedia)*
- `logo/starlight_tales_logo.png` *(`929×593`, 32-bit ARGB transparan — Title Logo utama Main Menu & Splash Screen)*
- `logo/starlight_tales_icon.png` *(`512×512` — Master App Icon)* & `res://icon.png` *(terdaftar di `project.godot` `config/icon`)*
- `logo_starlight.png` *(`1024×260`, 32-bit ARGB transparan — Compact Horizontal Banner)*

### 5.2 Panel, Tombol & Ikon UI *(Ekspor dari Figma di Phase 7)*
Gunakan penamaan seragam berikut agar Godot langsung dapat menimpa placeholder `StyleBoxFlat` di Phase 7:
- `panel_cream_9slice.png` *(border 24px untuk `NinePatchRect`)*
- `banner_sky_title.png`
- `btn_green_normal.png`, `btn_green_hover.png`, `btn_gold_auto.png`
- `hud_frame_player.png`, `hud_frame_boss.png`, `hud_minimap_ring.png`, `hud_slot_frame.png`
- `icons/icon_stats.png`, `icon_job.png`, `icon_pet.png`, `icon_bag.png`, `icon_potion.png`, `icon_auto.png`
- `icons/skills/<skill_id>.png` *(45 ikon 128×128)*
- `icons/jobs/<job_id>.png` *(21 ikon 128×128)*
