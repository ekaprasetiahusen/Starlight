# 01 — Game Design & Systems Specification (**Starlight Tales** — SDD v3.0 Full-Scale Edition)

Dokumen ini berisi seluruh spesifikasi lengkap **Starlight Tales v3.0** sebagai **Full-Scale 3D Open-Field Action RPG** ala *Celestia Luna*: alur prolog, **Multi-Preset Karakter Cowok/Cewek & 3 Ras**, **11-Slot Gear & 6-Slot Kostum Set Modular**, formula **Max Level 100**, pohon **4-Tier Job (21 Job, 45 Skill, 21 Passive)**, sistem **Hunting Loot 6 Rarity + Affixes**, **Blacksmith Upgrade `+1`–`+7` (`+10`) Menyala + Gem Socket**, **Crafting/Cooking/Farming/Warehouse**, **4 Pet Universal + Mount**, **Guild & Pemerintah**, **9 Zona + 3 Instanced Dungeon + World Boss + Endless Starlight Tower (50 Lantai)**, serta **Monster Codex & Title System**.

---

## 1. Konsep Cerita, Alur Masuk Game & Core Gameplay Loop

### 1.0 Konsep Cerita (Prolog Pendatang Baru)
Pemain berperan sebagai **seorang pendatang baru (*Newcomer*)** yang baru saja tiba secara misterius di **Dunia Starlight** — dunia fantasi penuh warna, cahaya bintang, dan makhluk ajaib.
- **Awal Petualangan — Hutan Starlight (`StarlightForest`):** Setelah membuat karakter dan memilih Base Job, pemain terbangun di tengah **Hutan Starlight** (zona awal Lv. 1–10). Di sini pemain bertemu NPC Pemandu Hutan, mempelajari pertarungan *real-time* melawan slime pemula, mendapatkan *Pet Egg* pertama, lalu menyusuri jalan setapak keluar hutan menuju gerbang kota.
- **Masuk ke Kota Utama (`SunnyHarbor`):** Setelah keluar dari Hutan Starlight, pemain tiba di kota pelabuhan utama yang memiliki dua lembaga penting:
  1. **Balai Guild (*Adventurer's Guild Hall*):** Pusat para petualang untuk mendaftar sebagai anggota Guild, mengambil **Guild Quest** (berburu monster, kontrak mini-boss/boss, naik **Guild Rank `E → S`**), serta mengikuti ujian kenaikan **Tier Job** di **Job Master**.
  2. **Kantor Pemerintah (*Starlight Government Hall*):** Balai kota resmi tempat pendatang baru mendaftarkan diri sebagai warga, mengambil **Government Quest** (misi resmi menjaga keamanan wilayah, membantu warga/logistik, membersihkan ancaman reruntuhan) untuk mendapatkan **Gelar Resmi**, *Starlight Coins*, dan izin akses ke zona berlevel tinggi.

### 1.1 Alur Awal Masuk (Boot → Main Menu → Character Creation → Dunia)
Saat game pertama kali dibuka, pemain melewati alur berikut:

1. **Layar Menu Utama (`MainMenu`):** Latar belakang 3D hidup di `SunnyHarbor` dengan 5 menu utama:
   - **Lanjutkan (*Continue / Load*):** Aktif jika file save ditemukan (`user://starlight_save.json`), menampilkan ringkasan karakter (*Nama, Lv, Job, Zona terakhir*).
   - **Mulai Baru (*New Game*):** Membuka layar **Pembuatan Karakter** *(tampilkan konfirmasi jika sudah ada save)*.
   - **Store (*Starlight Store*):** Toko kosmetik & item pendukung berbasis mata uang dalam game (**Gold / Starlight Coins** — *non pay-to-win*). Menjual topi/aksesoris chibi, warna outfit spesial, skin pet, *Stat/Job Reset Scroll*, dan *Potion/Egg Bundle*.
   - **Pengaturan (*Settings*):** Audio (Master, BGM, SFX), Layar (Fullscreen/Windowed, Resolusi, VSync), Grafis (Shadow/Bloom), dan Sensitivitas Kamera.
   - **Keluar (*Exit*):** Menutup aplikasi dengan aman.

2. **Layar Pembuatan Karakter Multi-Preset & Pilih Base Job (`CharacterCreation`):**
   - **Langkah 1 — Pilih Gender:** `Laki-laki` atau `Perempuan`.
   - **Langkah 2 — Pilih Preset Karakter / Ras (7 Preset / 11 Model Player Chibi, Preview 3D berputar `360°`; ras `Iron Orc` ditetapkan khusus sebagai NPC Kota/Blacksmith):**
     * **Laki-laki:** `Kael` (*Starlight Human* — VRoid Chibi `player_*_m.glb`, `+5% EXP Gain`), `Crimson Vanguard` (*Anime Chibi* `player_vanguard_m.glb`, `+5% Crit DMG`), `Starlight Elf Male` (`player_elf_m.glb`, `+5% MATK & +5% Move Speed`), & `Awakened Hero` (`player_starlight_styled.glb`, Chibi 2.85 kepala).
     * **Perempuan:** `Lyra` (*Starlight Human* — VRoid Chibi `player_*_f.glb`, `+5% EXP Gain`), `Silver Sage` (*Anime Chibi* `player_sage_f.glb`, `+5% MP Regen & MATK`), & `Starlight Elf Female` (`player_elf_f.glb`, `+5% MATK & +5% Move Speed`).
   - **Langkah 3 — Edit Tampilan:** Nama Karakter (3–16 huruf + *Acak Nama*), Gaya Rambut (*Spiky, Bob, Ponytail, Long*), 8 Warna Rambut, 4 Warna Kulit, 3 Gaya Mata, & pratinjau **Set Kostum Awal** (Baju, Celana, Tangan, Sepatu, Topi).
   - **Langkah 4 — Pilih Base Job Awal (Lv. 1):** Pilih **Fighter**, **Rogue**, atau **Mage** (karakter di pedestal otomatis berganti senjata & melakukan animasi pose).
   - Klik **Mulai Petualangan** → tampilkan prolog singkat (*"Kamu baru saja tiba di Dunia Starlight..."*) → pemain muncul di zona awal **`StarlightForest` (Hutan Starlight)**.

### 1.2 Core Gameplay Loop (Real-Time Open-Field Action)
1. **Mulai di Hutan Starlight (`StarlightForest` — Lv. 1–10):** Pelajari gerak & serang *real-time*, kalahkan monster awal, lalu berjalan menuju portal gerbang kota **`SunnyHarbor`**.
2. **Kota Utama (`SunnyHarbor`):** Kunjungi **Balai Guild** (ambil *Guild Quest* & ujian *Job Master*), **Kantor Pemerintah** (ambil *Government Quest* & klaim izin zona/gelar), serta **Potion Shop** & **Pet Shop**.
3. **Jelajah Open-Field (`SunnyMeadow` → `ShroomForest` → `StarlightRuins` → `AstralSanctum`):** Gerak bebas di dunia 3D. Monster berkeliaran bebas dengan *nameplate* & HP bar masing-masing.
3. **Ketemu Langsung *Hit* (Non Turn-Based):**
   - Mendekati / mengklik monster → muncul **cincin target merah** di tanah + **Target HP Bar** di atas layar.
   - Tekan **LMB / Space** untuk serangan dasar *real-time*, **1–5** untuk 5 skill pilihan, **R (Slot 6)** untuk *Ultimate Skill* Tier 4 (pemain dapat mengatur 6 dari 9 skill yang terbuka ke hotbar lewat menu Skill/Job), **Shift** untuk **Dash** (*i-frames* hindari AoE merah), dan **Q** untuk Potion.
   - Mode **AUTO (`T`)** mengaktifkan AI pembantu *grinding* santai.
4. **Progresi Lv. 1 → Lv. 100:** Naik level, bagi stat & skill point, naik **4 Tier Job (Lv. 1 → 20 → 50 → 80)**, evolusikan Pet, hingga menaklukkan Final Boss **Celestial Starlight Dragon (Lv. 100)**.

---

## 2. Kontrol Pemain (PC Primary)
| Input | Action (`InputMap` Godot) | Fungsi |
| :--- | :--- | :--- |
| `W / A / S / D` | `move_forward`, `move_back`, `move_left`, `move_right` | Gerak karakter relatif terhadap arah kamera |
| `Mouse Right-Drag` | `camera_orbit` | Putar kamera 3rd-person mengelilingi karakter |
| `Mouse Wheel` | `camera_zoom_in`, `camera_zoom_out` | Zoom kamera (jarak 6m – 16m) |
| `Left Click` / `Space` | `attack_basic` | Serangan dasar *real-time* ke target / arah hadap |
| `Shift` | `dash` | Dash cepat + *i-frames* 0.25s (CD 3.0s) |
| `1`, `2`, `3`, `4`, `5` | `skill_1` .. `skill_5` | Aktifkan skill pada slot hotbar 1–5 |
| `R` | `skill_ult` | Aktifkan *Ultimate Skill* (slot 6, khusus/favorit skill Tier 4) |
| `Q` | `use_potion` | Gunakan HP Potion (CD 5.0s) |
| `E` | `interact` | Bicara dengan NPC / masuk portal map / pungut manual |
| `Tab` | `target_next` | Ganti target monster terdekat |
| `T` | `toggle_auto` | Nyalakan / matikan mode Auto-Battle |
| `M` | `mount_toggle` | **Naik / Turun Pet (*Mount*)** saat Pet aktif sudah mencapai Evolusi Stage 2 (`Lv. 25+`) |
| `C` / `J` / `P` / `I` | `ui_stats`, `ui_job`, `ui_pet`, `ui_bag` | Buka/tutup panel Stats, Job Tree, Pet, Inventory |

---

## 3. Sistem Leveling & Formula Stat (Max Level 100)

### 3.1 Batas Level & Kurva EXP
- **Max Level:** **`Lv. 100`** (berlaku untuk Player & Pet).
- **EXP dari Level `L` ke `L + 1`:**
  ```text
  exp_required(L) = floor(100 * (L ^ 1.62))
  ```
  - Lv. 1 → 2: `100 EXP`
  - Lv. 20 → 21 *(Tier 2 Job)*: `12.813 EXP`
  - Lv. 50 → 51 *(Tier 3 Job)*: `56.536 EXP`
  - Lv. 80 → 81 *(Tier 4 Ascended Job)*: `121.061 EXP`
  - Lv. 99 → 100 *(Cap)*: `170.973 EXP`
- **Hadiah Setiap Naik Level:**
  - `+3 Stat Point` (total `297` poin bebas hingga Lv. 100 + bonus stat permanen dari naik Tier Job)
  - `+1 Skill Point` (setiap skill dapat ditingkatkan hingga `Lv. 10`, `+10%` multiplier per level)
  - HP & MP pulih `100%` + efek partikel *Level Up*.

### 3.2 Empat Stat Utama & Stat Turunan
Base stat awal Lv. 1 sebelum bonus Job: `STR=5, AGI=5, INT=5, VIT=5`.

| Stat Turunan | Formula Dasar *(sebelum Passive Job & Buff Pet)* |
| :--- | :--- |
| **Max HP** | `120 + (Level * 24) + (VIT * 18) + (STR * 4)` |
| **Max MP** | `60 + (Level * 10) + (INT * 12)` |
| **Physical Attack (PATK)** | `14 + (Level * 2.5) + (STR * 2.8) + (AGI * 0.7) + Weapon_PATK` |
| **Magic Attack (MATK)** | `14 + (Level * 2.5) + (INT * 3.2) + Weapon_MATK` |
| **Defense (DEF)** | `6 + (Level * 1.4) + (VIT * 1.9) + Armor_DEF` |
| **Attack Speed (hits/sec)** | `clamp(1.0 + (AGI * 0.008), 1.0, 2.6)` |
| **Crit Rate (%)** | `clamp(5.0 + (AGI * 0.25), 5.0, 65.0)` |
| **Crit Multiplier** | `1.75x` *(dapat ditingkatkan oleh Passive Job)* |
| **Evasion (%)** | `clamp(2.0 + (AGI * 0.18), 2.0, 45.0)` |

### 3.3 Formula Damage Real-Time
```text
raw_dmg = (is_magic ? MATK : PATK) * skill_multiplier * (1.0 + job_dmg_bonus)
mitigation = 150.0 / (150.0 + target.DEF)
variance = randf_range(0.93, 1.07)
is_crit = randf() * 100.0 < attacker.crit_rate
final_dmg = max(1, round(raw_dmg * mitigation * variance * (is_crit ? crit_mult : 1.0)))
```

---

## 4. Sistem Job Bercabang — 4 Tier (21 Job Total)

### 4.1 Peta Pohon Evolusi 4 Tier
```text
Tier 1 (Lv. 1)        Tier 2 (Lv. 20)        Tier 3 (Lv. 50)        Tier 4 (Lv. 80 — Ascended)
──────────────        ───────────────        ───────────────        ──────────────────────────
1. Fighter ─────────┬─► 4. Knight   ───────► 10. Paladin   ───────► 16. Crusader   (Immortal Tank & Aura)
                    └─► 5. Warrior  ───────► 11. Gladiator ───────► 17. Destroyer  (Greatsword Burst AoE)

2. Rogue   ─────────┬─► 6. Ranger   ───────► 12. Sniper    ───────► 18. Hawkeye    (Long-Range Crit Rain)
                    └─► 7. Assassin ───────► 13. Shadow    ───────► 19. Phantom    (Dual Dagger Poison/Speed)

3. Mage    ─────────┬─► 8. Wizard   ───────► 14. Archmage  ───────► 20. Starweaver (Cosmic AoE Nuker)
                    └─► 9. Cleric   ───────► 15. Bishop    ───────► 21. Saint      (Supreme Healer & Holy)
```

### 4.2 Syarat & Alur Kenaikan Job (Advancement Trials)
| Transisi Tier | Syarat Level | Lokasi & NPC | Ujian / Quest Wajib | Biaya Gold | Hadiah Advance |
| :--- | :---: | :--- | :--- | :---: | :--- |
| **Tier 1 (Base)** | **Lv. 1** | Layar *Character Creation* | Pilih 1 dari 3 Base Job | Gratis | Senjata Tier 1 + **3 Skill Dasar** + Bonus Stat T1 |
| **Tier 2** | **Lv. 20** | *Job Master* (`SunnyHarbor`) | **Q3:** Kalahkan `5 Field Rat` & `1 King Slime` di `SunnyMeadow` | `500 G` | Senjata Tier 2 + **2 Skill T2** + Bonus Stat T2 + Passive T2 |
| **Tier 3** | **Lv. 50** | *Job Master* (`SunnyHarbor`) | **Q5:** Kalahkan `10 Giant Wasp` & `1 Alpha Viper` di `ShroomForest` | `3.000 G` | Senjata Tier 3 + **2 Skill T3** + Bonus Stat T3 + Passive T3 |
| **Tier 4 (Ascended)** | **Lv. 80** | *Job Master* (`SunnyHarbor`) | **Q7:** Kalahkan `15 Ruin Skeleton` & `1 Starlight Drake` di `StarlightRuins` | `12.000 G` | Senjata Tier 4 (Glow) + **2 Skill T4 (1 Signature + 1 Ultimate `[R]`)** + Bonus Stat T4 + Passive T4 + Aura Bintang |

### 4.3 Aturan Warisan Skill, Loadout Hotbar & Reset Job/Stat
- **Warisan Skill & Pasif:** Semua skill aktif dan *bonus stat permanen* dari Tier sebelumnya **tetap dipertahankan dan bertumpuk (*stack*)** saat naik Tier. Karakter Lv. 80+ memiliki total **9 Skill Aktif** (3 T1 + 2 T2 + 2 T3 + 2 T4) dan dapat memilih **6 skill favorit** untuk dipasang pada hotbar `[1]–[5]` + `[R]` Ultimate (bisa diganti bebas di luar combat untuk *build* farming AoE vs Boss).
- **Stat Reset Scroll:** Dapat dibeli di *Potion Shop* (`1.000 G`) atau *Store* (`50 Starlight Coins`) untuk mengembalikan seluruh Stat Point bebas.
- **Job Branch Reset Scroll:** Dapat dibeli di *Job Master* (`5.000 G`) atau *Store* (`150 Starlight Coins`) untuk berpindah cabang dalam Base Job yang sama (contoh: `Paladin` ↔ `Gladiator`, `Hawkeye` ↔ `Phantom`, `Starweaver` ↔ `Saint`) dengan mempertahankan level saat ini.

---

### 4.4 Konsep Peran Detail, Angka Eksak Bonus Stat & Passive Trait (Semua 21 Job)

#### A. Jalur FIGHTER *(Fokus Fisik & Pertahanan)*
| ID & Job | Tier | Senjata | Bonus Stat Eksak *(Permanen saat Advance)* | Passive Trait Unik *(Kumulatif)* | Konsep Peran & Rekomendasi Build |
| :--- | :---: | :--- | :--- | :--- | :--- |
| `fighter` **Fighter** | T1 (Lv.1) | Sword + Round Shield | `+4 STR, +4 VIT` | **Sturdy Body:** `+10% Max HP` | Petarung jarak dekat seimbang, mudah dimainkan untuk pemula. Fokus: `STR` & `VIT`. |
| `knight` **Knight** | T2 (Lv.20) | Sword + Heater Shield | `+6 STR, +12 VIT` | **Shield Wall:** `+15% DEF`, `-10% Damage Diterima` | Pelindung tangguh bertameng; nyaman *tanking* gerombolan monster & *auto-grinding* hemat potion. Fokus: `VIT` > `STR`. |
| `paladin` **Paladin** | T3 (Lv.50) | Sword Golden + Heater 2 | `+10 STR, +18 VIT, +6 INT` | **Holy Vigor:** Regen `+1.5% Max HP` tiap 3 detik saat combat | Ksatria suci yang memadukan pertahanan tebal dengan *self-heal* & cahaya. Fokus: `VIT` > `STR`. |
| `crusader` **Crusader** | T4 (Lv.80) | Sword Golden + Celtic Golden Shield *(Aura)* | `+16 STR, +26 VIT, +10 INT` | **Starlight Bastion:** `+20% DEF`, kebal *stun/slow*, refleksikan `15%` damage fisik ke penyerang | **Benteng Cahaya Bintang.** Hampir mustahil tumbang saat duel Boss Lv. 100 sambil melindungi Pet. |
| `warrior` **Warrior** | T2 (Lv.20) | Sword Big | `+14 STR, +4 VIT` | **Battle Fury:** `+12% PATK`, `+10% Attack Speed` | Pendekar pedang besar berfokus *burst damage* dan sapuan area jarak dekat. Fokus: `STR` > `AGI/VIT`. |
| `gladiator` **Gladiator** | T3 (Lv.50) | Claymore | `+22 STR, +6 AGI, +6 VIT` | **Bloodlust:** Setiap kill pulihkan `6% Max HP` & tambah `+15% PATK` selama 6s | Petarung arena agresif, raja *farming* cepat di kerumunan monster. Fokus: `STR` > `AGI`. |
| `destroyer` **Destroyer** | T4 (Lv.80) | Axe Double / Hammer Double *(Glow)* | `+32 STR, +10 AGI, +10 VIT` | **Titan Breaker:** `+20% PATK`, serangan mengabaikan `20% DEF` musuh | **Penghancur Garis Depan.** Spesialis *burst* fisik brutal untuk merobohkan HP Boss tebal. |

#### B. Jalur ROGUE *(Fokus Kecepatan, Crit & Jarak/Racun)*
| ID & Job | Tier | Senjata | Bonus Stat Eksak *(Permanen saat Advance)* | Passive Trait Unik *(Kumulatif)* | Konsep Peran & Rekomendasi Build |
| :--- | :---: | :--- | :--- | :--- | :--- |
| `rogue` **Rogue** | T1 (Lv.1) | Dagger | `+3 STR, +5 AGI` | **Nimble Feet:** `+10% Move Speed`, `+5% Crit Rate` | Karakter lincah dengan mobilitas & *critical* tinggi, enak untuk *hit-and-run*. Fokus: `AGI` & `STR`. |
| `ranger` **Ranger** | T2 (Lv.20) | Bow Wooden + Arrow | `+6 STR, +12 AGI` | **Eagle Eye:** `+2.5m` jangkauan panah, `+10% Crit Rate` | Pemanah jarak jauh spesialis *kiting* sambil menghindari serangan monster. Fokus: `AGI` > `STR`. |
| `sniper` **Sniper** | T3 (Lv.50) | Bow Golden + Arrow | `+10 STR, +24 AGI` | **Lethal Aim:** `+0.35x Crit Multiplier` (`1.75x → 2.10x`) | Penembak jitu berdaya kritis ekstrem yang mampu menumbangkan musuh sebelum mendekat. Fokus: `AGI` > `STR`. |
| `hawkeye` **Hawkeye** | T4 (Lv.80) | Bow Evil *(Starlight Glow)* | `+16 STR, +36 AGI` | **Starlight Barrage:** `25%` peluang setiap tembakan memicu panah bintang ekstra (`0.7x PATK`) | **Pemanah Langit.** Hujan proyektil *critical* non-stop jarak jauh dengan mobilitas puncak. |
| `assassin` **Assassin** | T2 (Lv.20) | Dual Dagger | `+8 STR, +10 AGI` | **Shadow Step:** `+12% Evasion`, `+15% Attack Speed` | Pembunuh bayangan jarak dekat berbasis racun (*DoT*) dan kombo serangan super cepat. Fokus: `AGI` = `STR`. |
| `shadow` **Shadow** | T3 (Lv.50) | Dual Dagger 2 | `+14 STR, +20 AGI` | **Venom Mastery:** Damage racun `+40%`, serang musuh keracunan `+15% Crit Rate` | Penguasa bayangan dengan DPS *single-target* sangat mematikan. Fokus: `AGI` > `STR`. |
| `phantom` **Phantom** | T4 (Lv.80) | Dual Dagger 2 / Scythe *(Glow)* | `+22 STR, +30 AGI` | **Mirage Dance:** Setelah **Dash**, serangan berikutnya pasti **CRIT (`100%`)** dan pulihkan `15 MP` | **Bayangan Tak Tersentuh.** *Playstyle* super lincah: *Dash → Guaranteed Crit Burst → Poison*. |

#### C. Jalur MAGE *(Fokus Sihir AoE, Heal & Support)*
| ID & Job | Tier | Senjata | Bonus Stat Eksak *(Permanen saat Advance)* | Passive Trait Unik *(Kumulatif)* | Konsep Peran & Rekomendasi Build |
| :--- | :---: | :--- | :--- | :--- | :--- |
| `mage` **Mage** | T1 (Lv.1) | Wooden Staff | `+6 INT, +2 VIT` | **Arcane Flow:** Regen `+2 MP/detik`, `+8% Max MP` | Penyihir pemula dengan serangan elemen jarak jauh dan kontrol area. Fokus: `INT`. |
| `wizard` **Wizard** | T2 (Lv.20) | Staff | `+15 INT, +3 VIT` | **Elemental Surge:** `+15% MATK`, radius skill AoE `+15%` | Penyihir destruktif spesialis menyapu banyak monster sekaligus (*AoE farmer* terbaik). Fokus: `INT`. |
| `archmage` **Archmage** | T3 (Lv.50) | Ice Staff | `+28 INT, +6 VIT` | **Spell Weaver:** Cooldown semua skill `-12%`, biaya MP `-10%` | Penyihir agung yang dapat merangkai *combo* meteor dan badai es terus-menerus. Fokus: `INT`. |
| `starweaver` **Starweaver** | T4 (Lv.80) | Ice Staff *(Cosmic Glow)* | `+42 INT, +10 VIT` | **Astral Overload:** `+25% MATK`, setiap skill ke-3 memicu ledakan bintang bonus (`1.2x MATK` AoE) | **Penenun Bintang.** Nuker sihir puncak dengan ledakan kosmik paling masif di game. |
| `cleric` **Cleric** | T2 (Lv.20) | Wooden Staff + Shield | `+11 INT, +7 VIT` | **Graceful Light:** `+20% Heal Power`, `+10% Max HP` | Pendeta cahaya yang tahan lama di lapangan berkat *heal* mandiri & buff Pet. Fokus: `INT` > `VIT`. |
| `bishop` **Bishop** | T3 (Lv.50) | Staff *(Holy Gold)* | `+22 INT, +12 VIT` | **Divine Ward:** Saat HP < 35%, otomatis muncul perisai cahaya `30% Max HP` (CD 30s) | Penjaga suci dengan *sustain* tak terbatas + damage sihir *Holy* yang solid. Fokus: `INT` = `VIT`. |
| `saint` **Saint** | T4 (Lv.80) | Staff *(Halo Glow)* | `+32 INT, +20 VIT` | **Celestial Blessing:** `+35% Heal Power`, Pet aktif menerima `+40%` efektivitas buff & damage | **Orang Suci Bintang.** Sinergi terbaik dengan Pet evolusi tinggi + nyaris kebal mati di Boss Lv. 100. |

---

### 4.5 Daftar Lengkap 45 Skill Aktif (Tier 1 – Tier 4)
Setiap upgrade level skill (`Lv. 1` → `Lv. 10`) menaikkan `Multiplier` sebesar **`+10%`** per level.

#### A. Jalur Fighter (15 Skill: 3 Base + 6 Tank + 6 DPS)
| Job | Skill ID | Nama Skill | Tipe | Mult | MP | CD (s) | Efek Khusus |
| :--- | :--- | :--- | :--- | :---: | :---: | :---: | :--- |
| **Fighter** *(T1)* | `f_slash` | Power Slash | Melee Single | 1.5x | 8 | 3.0 | Tebasan energi cepat |
| **Fighter** *(T1)* | `f_guard` | Iron Stance | Self Buff | - | 12 | 12.0 | `+30% DEF` selama 8s |
| **Fighter** *(T1)* | `f_charge` | Vanguard Charge | Dash Melee 5m | 1.35x | 10 | 5.0 | Menerjang maju ke target + mini knockback |
| **Knight** *(T2)* | `k_bash` | Shield Bash | Melee Cone | 1.8x | 14 | 6.0 | Stun musuh `1.5s` |
| **Knight** *(T2)* | `k_taunt` | Guardian Roar | AoE 5.0m Debuff | 1.1x | 16 | 10.0 | Tarik aggro musuh sekitar + turunkan ATK musuh `-15%` (6s) |
| **Paladin** *(T3)* | `p_holy` | Starlight Aegis | AoE 4.0m + Heal | 2.4x | 26 | 10.0 | Damage cahaya + pulihkan `25% Max HP` |
| **Paladin** *(T3)* | `p_lance` | Radiant Lance | Ranged Line 7m | 2.5x | 22 | 7.5 | Lempar tombak cahaya menembus barisan + buff `+15% PATK` (6s) |
| **Crusader** *(T4)* | `cr_consecrate` | Starlight Consecration | Ground AoE 5.5m | 0.9x/s | 34 | 11.0 | Zona cahaya 5s membakar musuh + regen `3% HP/s` saat di dalamnya |
| **Crusader** *(T4)* | `cr_judgment` | **Heaven's Bastion** *(Ult)* | AoE 6.0m + Buff | 3.8x | 45 | 16.0 | Hantaman cahaya masif + kebal damage `2.5s` + pulihkan `35% HP` |
| **Warrior** *(T2)* | `w_spin` | Whirlwind Spin | Melee AoE 3.5m | 2.0x | 18 | 6.5 | Putaran pedang mengenai semua musuh sekitar |
| **Warrior** *(T2)* | `w_warcry` | Berserk Roar | Self Buff | - | 16 | 14.0 | `+25% PATK` & `+15% Attack Speed` selama 8s |
| **Gladiator** *(T3)* | `g_cleave` | Titan Cleave | Front AoE 4.5m | 3.0x | 28 | 9.0 | Tebasan berat + knockback & `-20% DEF` target (5s) |
| **Gladiator** *(T3)* | `g_rend` | Crimson Rend | Melee Cone + DoT | 2.2x | 22 | 7.0 | Tebasan berdarah (`Bleed 0.45x PATK/s` selama 5s) |
| **Destroyer** *(T4)* | `ds_quake` | Astral Shockwave | Ground Wave 8m | 3.4x | 36 | 9.5 | Gelombang retakan energi menembus depan + Stun `1.2s` |
| **Destroyer** *(T4)* | `ds_cataclysm` | **Starbreaker Slam** *(Ult)* | AoE 6.0m Burst | 4.8x | 48 | 15.0 | Lompat & hantam tanah, retakan bintang 3 gelombang damage fisik |

#### B. Jalur Rogue (15 Skill: 3 Base + 6 Bow + 6 Dagger)
| Job | Skill ID | Nama Skill | Tipe | Mult | MP | CD (s) | Efek Khusus |
| :--- | :--- | :--- | :--- | :---: | :---: | :---: | :--- |
| **Rogue** *(T1)* | `r_dash` | Quick Strike | Dash + Hit | 1.4x | 8 | 3.5 | Menerjang cepat ke target |
| **Rogue** *(T1)* | `r_agility` | Wind Step | Self Buff | - | 12 | 14.0 | `+25% Move Speed` & `+15% Crit Rate` (8s) |
| **Rogue** *(T1)* | `r_throw` | Star Kunai | Ranged Single 8m | 1.35x | 9 | 3.0 | Lempar belati cepat untuk memancing / *kiting* |
| **Ranger** *(T2)* | `rg_volley` | Arrow Rain | Ranged AoE 4.0m | 1.9x | 16 | 6.0 | Hujan panah di lokasi target |
| **Ranger** *(T2)* | `rg_backflip` | Evasive Shot | Backstep + Hit | 1.7x | 14 | 6.5 | Lompat mundur 4m sambil menembak + Slow musuh `35%` (3s) |
| **Sniper** *(T3)* | `sn_pierce` | Starlight Snipe | Ranged Line 11m | 3.1x | 26 | 8.5 | Tembakan menembus garis lurus, `+30% Crit Rate` |
| **Sniper** *(T3)* | `sn_mark` | Hunter's Mark | Debuff 12m | 1.2x | 18 | 11.0 | Tandai musuh 8s: terima `+25%` damage kritis dari Player & Pet |
| **Hawkeye** *(T4)* | `hk_cyclone` | Gale Arrow Storm | Ranged AoE 5.0m | 3.3x | 35 | 10.0 | Pusaran panah angin menarik musuh ke tengah + damage beruntun |
| **Hawkeye** *(T4)* | `hk_meteor_bow` | **Celestial Volley** *(Ult)* | Ranged AoE 6.5m | 4.5x | 44 | 15.0 | 12 panah bintang jatuh beruntun, pasti *slow* 40% (4s) |
| **Assassin** *(T2)* | `as_venom` | Venom Fang | Melee Single | 1.8x | 14 | 5.0 | Racun DoT `0.4x PATK/s` selama 6s |
| **Assassin** *(T2)* | `as_smoke` | Smoke Veil | AoE 3.5m + Buff | - | 16 | 12.0 | Kabut asap: `+35% Evasion` (5s) & turunkan akurasi musuh sekitar |
| **Shadow** *(T3)* | `sh_flurry` | Phantom Flurry | Melee Multi-Hit | 3.0x | 25 | 8.0 | 4 tebasan beruntun sangat cepat |
| **Shadow** *(T3)* | `sh_blink` | Shadow Ambush | Blink 7m + Hit | 2.4x | 20 | 7.0 | Muncul di belakang target, pasti racun + Stun `1.0s` |
| **Phantom** *(T4)* | `ph_blades` | Spinning Moonblades | AoE 4.5m Orbit | 3.5x | 34 | 9.0 | 4 belati berputar mengelilingi karakter + racuni semua musuh |
| **Phantom** *(T4)* | `ph_eclipse` | **Eclipse Assassination** *(Ult)* | Blink + Burst | 4.9x | 46 | 14.0 | Teleport ke belakang target, 6 tebasan bayangan + ledakkan semua stack racun |

#### C. Jalur Mage (15 Skill: 3 Base + 6 AoE + 6 Support)
| Job | Skill ID | Nama Skill | Tipe | Mult | MP | CD (s) | Efek Khusus |
| :--- | :--- | :--- | :--- | :---: | :---: | :---: | :--- |
| **Mage** *(T1)* | `m_bolt` | Star Bolt | Magic Ranged | 1.6x | 10 | 2.5 | Proyektil bintang cepat (`MATK`) |
| **Mage** *(T1)* | `m_nova` | Frost Ring | Magic AoE 3.5m | 1.5x | 16 | 7.0 | Slow musuh `40%` selama 3.5s |
| **Mage** *(T1)* | `m_shield` | Mana Barrier | Self Shield | - | 15 | 13.0 | Perisai sihir serap `20% Max HP + 1.2x MATK` (6s) |
| **Wizard** *(T2)* | `wz_meteor` | Starfall | Magic AoE 4.5m | 2.4x | 22 | 7.5 | Meteor cahaya jatuh di area target |
| **Wizard** *(T2)* | `wz_chain` | Starlight Chain | Magic Chain (4) | 2.1x | 20 | 6.0 | Petir bintang memantul hingga 4 musuh terdekat |
| **Archmage** *(T3)* | `am_supernova` | Cosmic Nova | Magic AoE 5.5m | 3.4x | 34 | 10.5 | Ledakan magic area besar |
| **Archmage** *(T3)* | `am_blizzard` | Astral Blizzard | Ground AoE 5.5m | 0.95x/s | 30 | 9.5 | Badai kristal es 4s + Slow `50%` semua musuh di area |
| **Starweaver** *(T4)* | `sw_blackhole` | Gravity Singularity | Ranged AoE 6.0m | 3.6x | 40 | 11.5 | Lubang bintang menyedot semua monster ke tengah lalu meledak |
| **Starweaver** *(T4)* | `sw_galaxy` | **Astral Cataclysm** *(Ult)* | Magic AoE 7.5m | 5.2x | 55 | 16.0 | Memanggil rasi bintang jatuh menghujani seluruh layar sekitar |
| **Cleric** *(T2)* | `cl_heal` | Blessing Light | Self + Pet Heal | 2.2x* | 20 | 8.0 | Pulihkan HP sebesar `MATK * 2.2` |
| **Cleric** *(T2)* | `cl_smite` | Holy Smite | Magic AoE 2.5m | 2.0x | 16 | 4.5 | Pilar cahaya cepat & hemat MP untuk *solo leveling* |
| **Bishop** *(T3)* | `bs_sanctuary` | Holy Sanctuary | Buff + AoE 4.5m | 2.4x | 30 | 11.0 | Damage suci + regen `6% Max HP/s` selama 6s |
| **Bishop** *(T3)* | `bs_aegis_buff` | Aura of Dawn | Player+Pet Buff | - | 24 | 15.0 | `+20% ATK/MATK`, `+20% DEF`, & hapus debuff selama 10s |
| **Saint** *(T4)* | `st_beam` | Seraphic Ray | Magic Line 10m | 3.5x | 38 | 9.5 | Sinar suci lebar menembus musuh + pulihkan `15% HP` Player & Pet |
| **Saint** *(T4)* | `st_miracle` | **Starlight Miracle** *(Ult)* | Full Heal + AoE 6.5m | 3.9x | 50 | 16.0 | Pulihkan `80% HP`, hapus debuff, `+25%` semua stat (10s) & ledakan suci |

---

## 5. Sistem Pet Universal (Semua Job, Lv. 1–100, Evolusi & Tunggangan / Mount)

### 5.1 Aturan Universal Pet
- **Dapat Digunakan Seluruh Job:** **Semua 21 Job** (Fighter, Rogue, Mage beserta seluruh cabang Tier 2–4) bebas memakai, merawat, mengevolusikan, dan menunggangi **semua jenis Pet** tanpa pembatasan Job.

### 5.2 Empat Garis Keturunan Pet Universal *(Siap Ditambah Lewat `res://data/pets/`)*
| Pet ID | Nama & Tema | Asal Telur | Passive Buff (Lv.1 → Lv.100) | Skill Aktif Pet (CD 10s) | Evolusi Visual & Tunggangan (Lv.1 → Lv.25 → Lv.60) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `pet_bird` | **Starlight Bird** (Tank/Heal) | Pet Shop (250G) / Drop Hutan | `+6% → +24% Max HP & VIT` | **Feather Heal** (Pulihkan 12% HP Player) | Starlight Chick → **Sky Griffon Bird** *(Mount)* → **Celestial Starlight Phoenix** *(Hover Mount)* |
| `pet_pegasus` | **Starlight Pegasus** (Balanced/Aura) | Pet Shop (2500G) / Drop Boss | `+5% → +24% All Stats & Speed` | **Celestial Gallop** (+15% ATK & Speed 6s) | Baby Starlight Pony → **Sky Wing Pegasus** *(Mount)* → **Celestial Alicorn Pegasus** *(Hover Mount)* |
| `pet_bat` | **Moon Wing** (Speed/Crit) | Drop ShroomForest / Shop (1200G) | `+5% → +22% AGI & Crit` | **Sonic Spark** (Magic hit + Buff Speed 4s) | Baby Pastel Bat → **Winged Star Bat** *(Mount)* → **Radiant Astral Wing** *(Hover Mount)* |
| `pet_dragon` | **Luna Drake** (Offense) | Drop Boss / Rare Egg (4000G) | `+6% → +26% PATK & MATK` | **Star Breath** (AoE napas bintang) | Tiny Hatchling Drake → **Sky Wing Drake** *(Mount)* → **Majestic Starlight Dragon** *(Hover Mount)* |

### 5.3 Mekanik Perawatan, Evolusi & Tunggangan (*Mount*)
- **Auto-Loot:** Aktif selama `Hunger > 0`; Pet memungut Gold & item drop dalam radius **12 meter** (tetap aktif saat ditunggangi!).
- **Hunger (0–100):** Berkurang `1 poin / 30 detik` di map combat. Diberi makan `Apple/Carrot/Berries/Pumpkin` (`+35 Hunger`).
- **Affinity (0–100%):** Naik `+5%` per *Feed* & `+1%` per 10 kill bersama. Pada `Affinity >= 80%`, Passive Buff mendapat bonus **`+20%`**.
- **Leveling & 3 Tahap Evolusi (Max Lv. 100):**
  - **Stage 1 (`Lv. 1–24` — Companion):** Ikut bertarung, Auto-Loot, Passive Buff & Active Skill. *(Belum dapat ditunggangi).*
  - **Stage 2 (`Lv. 25–59` — Evolved + Mount Terbuka!):** Wujud membesar & berevolusi, stat buff meningkat, dan **dapat ditunggangi** (`M`) dengan bonus **`+45% Move Speed`**.
  - **Stage 3 (`Lv. 60–100` — Awakened Mount):** Wujud agung + Mahkota Emas & Halo Bintang + efek melayang rendah (*hover glide*), bonus **`+75% Move Speed`**, plus **Starlight Aura** ekstra di **Lv. 90**.
- **Aturan Tunggangan (`M` / Ikon Pelana HUD):**
  - Dapat dinaiki kapan saja di **Kota `SunnyHarbor`** maupun di **semua zona Open-Field**.
  - Saat menunggangi Pet, karakter duduk di `MountSeatSocket` (`Sit_Mount`), **Passive Buff & Auto-Loot tetap aktif**, dan menekan tombol serang/skill (`LMB`/`1–5`/`R`) otomatis memicu **Quick Dismount** (langsung turun & menyerang tanpa jeda!).

---

## 6. Dunia, Monster, Boss & Loot Table (Lv. 1 – Lv. 100)

### 6.1 Peta & Zona (6 Scene Utama)
| Scene ID | Nama Zona | Rentang Level | Tipe | Deskripsi |
| :--- | :--- | :---: | :--- | :--- |
| `StarlightForest` | **Hutan Starlight** *(Start)* | Lv. 1–10 | Awal / Open-Field | Zona pertama tempat pendatang baru tiba; hutan cahaya bintang hangat, NPC Pemandu Hutan, Blue Slime & Meadow Frog pemula, jalan menuju kota |
| `SunnyHarbor` | **Sunny Harbor** | Safe | Kota Utama | Kota pelabuhan pusat: **Balai Guild** (*Guild Board* + *Job Master*), **Kantor Pemerintah** (*Governor*), **Potion Shop**, **Pet Shop**, dermaga & portal zona |
| `SunnyMeadow` | **Sunny Meadow** | Lv. 10–25 | Open-Field | Padang rumput luas luar gerbang kota; Meadow Frog, Field Rat, Mini-Boss King Slime |
| `ShroomForest` | **Shroom Forest** | Lv. 25–55 | Open-Field | Hutan jamur raksasa; Snake, Spider, Wasp, Mini-Boss Alpha Viper |
| `StarlightRuins` | **Starlight Ruins** | Lv. 55–82 | Open-Field + Boss | Reruntuhan kuil malam berbintang; Bat, Skeleton, Boss Starlight Drake (Ujian T4) |
| `AstralSanctum` | **Astral Sanctum** | Lv. 82–100 | Endgame Ruins | Sayap puncak kuil kosmik ungu-emas; Astral Bat, Ancient Ruin Lord, **Final Boss Celestial Starlight Dragon (Lv. 100)** |

### 6.2 Tabel Monster & Boss (27 Monster Data `.tres` dari 24 Model 3D — Lv. 2 s/d Lv. 100)
| Mob ID | Nama | Zona | Lv | HP | ATK | DEF | EXP | Gold | Drop Utama |
| :--- | :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :--- |
| `slime_blue` | Blue Slime *(Aqua Blue)* | StarlightForest | 2 | 85 | 10 | 3 | 42 | 12 | Apple (25%), Monster Essence (15%), **Starlight Bird Egg (2%)** |
| `frog_forest` | Forest Frog | StarlightForest | 6 | 150 | 18 | 6 | 95 | 22 | Carrot (25%), HP Potion S (18%) |
| `frog_meadow` | Meadow Frog | SunnyMeadow | 12 | 290 | 30 | 11 | 210 | 36 | Carrot (25%), HP Potion S (20%), Starlight Stone (12%) |
| `rat_field` | Field Rat | SunnyMeadow | 18 | 520 | 48 | 18 | 490 | 65 | Berries (30%), Essence (20%), **Starlight Bird Egg (3%)** |
| `slime_king` | **King Slime** *(Mini-Boss)* | SunnyMeadow | 22 | 2.600 | 76 | 26 | 2.800 | 350 | **Bird Egg (35%)**, **Pegasus Egg (15%)**, Starlight Stone (80%), 15 SC |
| `snake_green` | Forest Snake | ShroomForest | 28 | 980 | 82 | 30 | 1.150 | 110 | Berries (25%), HP Potion M (20%) |
| `spider_shroom` | Shroom Spider | ShroomForest | 38 | 1.650 | 118 | 44 | 2.100 | 175 | Pumpkin (25%), Moon Wing Egg (2.5%), Starlight Stone (18%) |
| `wasp_giant` | Giant Wasp | ShroomForest | 46 | 2.350 | 148 | 54 | 3.150 | 240 | HP Potion M (25%), Moon Wing Egg (3%) |
| `snake_boss` | **Alpha Viper** *(Mini-Boss)* | ShroomForest | 52 | 11.500 | 210 | 72 | 16.000 | 1.200 | Moon Wing Egg (35%), Dungeon Key (65%), 35 SC |
| `bat_star` | Starlight Bat | StarlightRuins | 58 | 3.600 | 195 | 72 | 5.200 | 360 | Pumpkin (30%), HP Potion L (20%), Monster Essence (30%) |
| `skeleton_guard` | Ruin Skeleton | StarlightRuins | 68 | 5.400 | 245 | 95 | 7.900 | 510 | HP Potion L (25%), Luna Drake Egg (2%), Starlight Stone (25%) |
| `drake_boss` | **Starlight Drake** *(Boss T4)* | StarlightRuins | 80 | 28.000 | 340 | 125 | 42.000 | 3.200 | Luna Drake Egg (40%), Starlight Core (70%), 60 SC |
| `bat_astral` | Astral Wraith Bat | AstralSanctum | 86 | 8.800 | 335 | 132 | 14.500 | 850 | HP Potion L (30%), **Pegasus Egg (4%)**, 3 SC (15%) |
| `skeleton_lord` | **Ancient Ruin Lord** *(Elite)* | AstralSanctum | 94 | 18.500 | 410 | 160 | 24.000 | 1.450 | HP Potion L (35%), Luna Drake Egg (5%), Starlight Core (35%) |
| `dragon_boss` | **Celestial Starlight Dragon** *(Final Boss)* | AstralSanctum | 100 | 65.000 | 520 | 195 | 95.000 | 8.500 | **Luna Drake Egg (75%)**, **Starlight Diamond (60%)**, 150 SC, Starlight Crown |

*Ditambah **2 Monster Bioma (`puglin_oasis` Lv.26, `imp_amber` Lv.42)** & **10 Monster Varian Elite Ganas (`slime_crimson` Lv.10, `rat_shadow` Lv.19, `frog_venom` Lv.36, `snake_flame` Lv.44, `wasp_crimson` Lv.48, `snake_boss_abyss` Lv.56, `bat_blood` Lv.64, `spider_frost` Lv.68, `puglin_berserker` Lv.78, `imp_overlord` Lv.88)** yang seluruhnya terdata di `res://data/monsters/*.tres` sebagai target Main Quest, Side Quest, Dungeon, & Daily Bounty!*

### 6.3 Mekanik Boss
- **AoE Telegraph Indicator:** Boss menampilkan lingkaran merah bercahaya di lantai selama `1.8 detik` sebelum melancarkan serangan area (`2.3x ATK`).
- **Boss HP Bar:** Muncul di atas-tengah layar saat pemain dalam jarak `< 24m`.
- **Respawn Timer:** Monster biasa `8s`, Mini-Boss `45s`, Boss T4 / Final Boss `90s`.

---

## 7. Sistem Quest: Cerita, Guild & Pemerintah (Lv. 1 → Lv. 100)

### 7.1 Dua Lembaga Pemberi Quest di `SunnyHarbor`
| Lembaga | Lokasi & NPC | Fokus Quest | Progresi & Hadiah Khas |
| :--- | :--- | :--- | :--- |
| **Balai Guild (*Adventurer's Guild*)** | Gedung Guild (`Barracks/Hall`) — **Guild Receptionist** & **Job Master** | Kontrak berburu monster (*repeatable* & utama), perburuan Mini-Boss/Boss, serta **Ujian Naik Tier Job** | **Guild Rank** (`E → D → C → B → A → S`), EXP besar, Gold, & diskon Pet/Potion |
| **Kantor Pemerintah (*Starlight Government*)** | Balai Kota (`TownCenter`) — **Governor / Pejabat Kota** | Registrasi pendatang baru, patroli keamanan jalur antar-zona, pasokan warga, & misi resmi pembersihan reruntuhan | **Gelar Resmi** (*Newcomer → Citizen → Guardian → Royal Protector → Legend of Starlight*), **Starlight Coins** (untuk Store), & **Izin Akses Zona** |

### 7.2 Struktur 50 Quest Lengkap Lv. 1 → Lv. 100 (`20 Main` + `18 Side` + `12 Daily`)
Seluruh 50 quest sudah terdaftar di `res://data/quests/*.tres` menggunakan [QuestData.gd](file:///C:/Users/ADMIN/Documents/Create%20Game/Ide%20Game/Starlight%20Tales/scripts/resources/QuestData.gd) dengan 3 kategori tab (`quest_category`: `main` | `side` | `daily`), rantai prasyarat (`prerequisite_quest_id`), Guild EXP, & Government Reputation:

#### A. Main Quest — 20 Chapter Utama (`Lv. 1 → Lv. 100`, berantai `Ch.1` → `Ch.20`)
| Ch | ID Quest | Lv | Lembaga & NPC | Zona & Objektif Utama | Hadiah Kunci & Unlock |
| :-: | :--- | :-: | :--- | :--- | :--- |
| 1 | `mq_01_arrival_forest` | 1 | Story (`npc_forest_guide`) | 3 Blue Slime + kunjungi `SunnyHarbor` | **1 Starlight Bird Egg**, buka `SunnyHarbor` |
| 2 | `mq_02_citizen_register` | 4 | Gov (`npc_governor`) | Lapor Governor + Balai Guild | **Gelar *Citizen***, Guild Rank `E`, buka `SunnyMeadow` |
| 3 | `mq_03_forest_threat` | 8 | Guild (`npc_quest_receptionist`) | 6 Forest Frog + 1 Crimson Slime Elite | 2 Starlight Stone, 750 EXP |
| 4 | `mq_04_meadow_patrol` | 12 | Gov (`npc_governor`) | 8 Meadow Frog + 4 Field Rat | 15 SC, 4 HP Potion S |
| 5 | `mq_05_blacksmith_call` | 16 | Story (`npc_blacksmith`) | 3 Monster Essence + Tempa senjata `+2` | 3 Starlight Stone, 1 Ruby Gem |
| 6 | `q3_tier2` | 20 | Guild (`npc_guild_master`) | 8 Field Rat + 1 **King Slime** | **Ujian Job Tier 2**, Guild Rank `D`, Dungeon Key, buka `ShroomForest` |
| 7 | `mq_07_slime_cavern_seal` | 25 | Gov (`npc_town_guard`) | 2 Crimson Slime Elite (`SlimeCavern` Dungeon I) | 25 SC, 3 Starlight Stone, buka `SuncoastOasis` |
| 8 | `mq_08_shroom_outpost` | 30 | Story (`npc_hunter_master`) | 10 Forest Snake + lapor Hunter Master | 9.500 EXP, 4 HP Potion M |
| 9 | `mq_09_shroom_patrol` | 36 | Gov (`npc_governor`) | 10 Shroom Spider + 1 Venom Frog Elite | **Gelar *City Guardian***, Guild Rank `C`, buka `AmberGrove` |
| 10 | `mq_10_amber_flames` | 43 | Guild (`npc_arena_captain`) | 10 Amber Fire Imp + 1 Flame Viper Elite (`AmberGrove`) | 4 Starlight Stone, **1 Protection Scroll** |
| 11 | `q5_tier3` | 50 | Guild (`npc_guild_master`) | 12 Giant Wasp + 1 **Alpha Viper** | **Ujian Job Tier 3**, Guild Rank `B`, Dungeon Key, buka `StarlightRuins` |
| 12 | `mq_12_viper_crypt_raid` | 56 | Gov (`npc_arcane_elder`) | 1 **Abyss Viper Sovereign** (`ViperCrypt` Dungeon II) | 45 SC, Protection Scroll, Sapphire Gem |
| 13 | `mq_13_ruins_expedition` | 62 | Gov (`npc_governor`) | 12 Starlight Bat + 1 Blood Bat Elite | **Gelar *Royal Protector***, 50 SC, buka `FrostpeakPass` |
| 14 | `mq_14_frostpeak_trial` | 68 | Guild (`npc_hunter_master`) | 10 Ruin Skeleton + 1 Frost Spider Elite (`FrostpeakPass`) | 5 Starlight Stone, Emerald Gem |
| 15 | `mq_15_skeleton_citadel` | 74 | Story (`npc_tower_wizard`) | 15 Ruin Skeleton + 1 Ancient Ruin Lord | **1 Starlight Core**, 4 HP Potion L |
| 16 | `q7_tier4` | 80 | Guild (`npc_guild_master`) | 15 Ruin Skeleton + 1 **Starlight Drake** | **Ujian Job Tier 4 (+Ultimate)**, Guild Rank `A`, buka `AstralSanctum` |
| 17 | `mq_17_astral_gateway` | 85 | Gov (`npc_governor`) | 12 Astral Wraith Bat + 1 Imp Overlord Elite | 65 SC, Starlight Core, Dungeon Key |
| 18 | `mq_18_citadel_vanguard` | 90 | Guild (`npc_arena_captain`) | 2 Ancient Ruin Lord + 1 Puglin Berserker (`CelestialCitadel`) | 2 Starlight Core, Protection Scroll |
| 19 | `mq_19_ancient_guardians` | 95 | Story (`npc_arcane_elder`) | 10 Ancient Ruin Lord + 1 Starlight Drake | 90 SC, **1 Starlight Diamond** |
| 20 | `mq_20_starlight_legend` | 98–100 | Guild + Gov (`npc_governor`) | **Celestial Starlight Dragon (Lv. 100)** | **Guild Rank S**, *Legend of Starlight*, **Starlight Crown**, **Starlight Pegasus Egg** |

#### B. Side Quest — 18 Quest Sampingan (`sq_01` → `sq_18`, `Lv. 3 → Lv. 96`)
Menghubungkan seluruh **14 NPC Chibi**, tutorial fitur besar (Pet, Mount Lv.25, Tempa `+5`/`+7`, Bioma Oasis/Frostpeak, Menara Starlight), perburuan **Monster Elite**, serta hadiah telur Pet langka (`sq_08` → *Moon Wing Egg*, `sq_12` → *Starlight Pegasus Egg*, `sq_17` → *Luna Drake Egg*), Socket Gems, Dungeon Key, & Protection Scroll.

#### C. Daily / Repeatable Quest — 12 Quest Harian (`dq_01` → `dq_12`, `Lv. 2 → Lv. 92+`)
Tersedia di setiap bracket level (`Lv. 2`, `5`, `12`, `15`, `28`, `35`, `45`, `58`, `60`, `70`, `85`, `92+`), terdiri dari **Kontrak Berburu & Bounty Elite (Balai Guild / Hunter Master)** dan **Misi Logistik Panen & Riset Essence (Kantor Pemerintah)** dengan hadiah rutin EXP, Gold, Starlight Coins, `Starlight Stone`, `Protection Scroll`, `Dungeon Key`, dan `Starlight Core`.

---

## 8. Sistem RPG Kompleks Skala Besar (SDD v3.0 — Full-Scale MMORPG Depth)

### 8.1 Sistem 11-Slot Equipment & 6-Slot Kostum Set Modular (Cowok & Cewek)
Karakter memiliki **2 Tab Gear Terpisah** agar pemain bebas mengejar stat tinggi tanpa mengorbankan gaya fashion:
- **Tab 1 — Combat Equipment (11 Slot Stat):**
  1. `weapon` (Senjata Utama — mendukung Tempa `+1..+10` & Gem Socket)
  2. `offhand` (Perisai / Belati ke-2 / Quiver / Spellbook)
  3. `head` (Helm / Mahkota / Topi Stat)
  4. `top` (Baju / Zirah Dada)
  5. `bottom` (Celana / Rok Zirah)
  6. `gloves` (Sarung Tangan / Bracer — *Attack Speed / Crit*)
  7. `boots` (Sepatu / Greaves — *Move Speed / Evasion*)
  8. `back` (Jubah / Sayap Stat)
  9. `ring` (Cincin — *Crit / PATK / MATK*)
  10. `necklace` (Kalung — *Max HP / Regen*)
  11. `earring` (Anting — *MP / Skill DMG*)
- **Tab 2 — Fashion Costume Set (6 Slot Visual Override untuk Cowok & Cewek):**
  - `top` (Baju Kostum), `bottom` (Celana/Rok Kostum), `gloves` (Sarung Tangan Kostum), `boots` (Sepatu Kostum), `head` (Topi/Bando/Rambut Aksesoris), `back` (Sayap Bintang / Jubah).
  - **Set Bonus (`2-Piece`, `4-Piece`, `6-Piece`):** Contoh *Starlight Royal Set*: 2-Pc `+8% Max HP`, 4-Pc `+10% PATK/MATK`, 6-Pc `+15% EXP & Aura Bintang`.
  - **Arsitektur Visual Modular 2 Tahap:** Tahap 1 memanfaatkan slot material terpisah bawaan VRoid (`Tops_01_CLOTH`, `Bottoms_01_CLOTH`, `Shoes_01_CLOTH`, `Body_00_SKIN`) + swap mesh 3D nyata pada `HeadAccessorySocket`, `BackAccessorySocket`, `RightHandSocket`, `LeftHandSocket`; Tahap 2 (*change-ready*) mendukung swap mesh 3D ter-skinning penuh per-bagian dari `.vrm`/`.xwear`/Blender.

---

### 8.2 Sistem Hunting Monster, Drop Item Kompleks, 6 Rarity & Random Affixes
Berburu monster di lapangan terbuka dan dungeon adalah inti progresi gear **Starlight Tales**:
- **6 Tingkat Rarity Gear & Visual Loot Beam:**

| Rarity | Warna & Pilar Cahaya (`LootBeam`) | Jumlah Sub-Stat Acak (*Affixes*) | Pengali Stat Dasar | Peluang Drop Relatif |
| :--- | :--- | :---: | :---: | :---: |
| **Common** | Putih (`#E2E8F0`) — tanpa pilar tinggi | `0` | `1.00x` | Tinggi (Mob Biasa) |
| **Uncommon** | Hijau (`#4EC96B`) — pilar lembut | `1` | `1.15x` | Sedang (Mob Biasa) |
| **Rare** | Biru (`#3B9EFF`) — pilar biru + kilau | `2` (+1 Gem Slot) | `1.35x` | Mob Biasa / Mini-Boss |
| **Epic** | Ungu (`#9B5DE5`) — pilar ungu + partikel | `3` (+2 Gem Slot) | `1.65x` | Mini-Boss / Dungeon / Craft |
| **Legendary** | Emas (`#FFD859`) — pilar emas + suara lonceng | `4` (+3 Gem Slot) | `2.05x` | Boss / Raid / Craft |
| **Starlight Mythic** | Pelangi Bintang (`#FF85F3→#5AB2E8`) — pilar kosmik | `4` + 1 Efek Unik (+3 Gem Slot) | `2.50x` | Final Boss Lv.100 / Tower Lantai 50 |

- **Pool Random Affixes (Sub-Stat):** `+STR`, `+AGI`, `+INT`, `+VIT`, `+Crit Rate%`, `+Crit DMG%`, `+Max HP%`, `+Skill DMG%`, `+Lifesteal%`, `+Attack Speed%`, `+EXP Gain%`, `+Gold/Drop Rate%`.
- **Kategori Drop Monster Lengkap:** Gear & Senjata (6 Rarity), **Starlight Stone** (batu tempa), **Blessed Protection Scroll**, **Starlight Gems** (`Ruby`, `Sapphire`, `Emerald`, `Topaz`), **Monster Essence**, **Ore & Herb**, **Dungeon Key**, **Costume Blueprint**, **Pet Egg**, dan **Gold / Starlight Coins**.

---

### 8.3 Sistem Tempa / Upgrade Senjata & Armor (`+1` s/d `+7` hingga `+10`) + Efek Menyala & Gem Socket
Dikelola oleh **NPC Blacksmith (`Iron Orc`)** di `SunnyHarbor`:

| Level Tempa | Bonus Stat Senjata / Armor | Peluang Sukses | Biaya Material | Risiko Jika Gagal *(Tanpa Protection Scroll)* | Efek Visual Menyala (`WeaponEnhanceAura`) |
| :---: | :---: | :---: | :--- | :--- | :--- |
| **`+1`** | `+10%` | `100%` | `1 Starlight Stone` + `150 G` | Aman | Kilau logam halus |
| **`+2`** | `+22%` | `92%` | `1 Starlight Stone` + `300 G` | Aman | Kilau putih tipis |
| **`+3`** | `+36%` | `82%` | `2 Starlight Stone` + `600 G` | Aman | Cahaya putih-biru lembut di bilah |
| **`+4`** | **`+52%`** | `65%` | `3 Starlight Stone` + `1.200 G` | Turun ke `+3` | **Menyala Biru Kristal (*Starlight Blue Glow*)** |
| **`+5`** | **`+72%`** | `50%` | `4 Starlight Stone` + `2.500 G` | Turun ke `+4` | **Menyala Ungu Astral (*Violet Flame* + partikel bintang)** |
| **`+6`** | **`+95%`** | `35%` | `6 Starlight Stone` + `5.000 G` | Turun ke `+5` | **Menyala Emas Terang (*Golden Radiance* + trail tebasan emas)** |
| **`+7`** | **`+125%`** | `22%` | `8 Starlight Stone` + `10.000 G` | Turun ke `+6` | **Menyala Merah-Emas Kosmik (*Celestial Aura* + cincin rune + burst trail!)** |
| **`+8`–`+10`** *(Endgame)* | `+160% / +200% / +250%` | `14% / 9% / 5%` | `Starlight Core` + `25k–80k G` | Turun `-1` *(tidak pernah hancur)* | **Aura Pelangi Bintang Penuh + Sayap Energi saat Skill** |

- **Blessed Protection Scroll:** Mencegah penurunan level `-1` saat gagal tempa `+4` ke atas (tidak ada mekanik *gear pecah permanen* yang membuat pemain frustrasi — cukup turun level atau aman dengan scroll!).
- **Gem Socketing (1–3 Slot pada Gear `Rare+`):**
  - `Ruby Gem`: `+PATK` | `Sapphire Gem`: `+MATK` | `Emerald Gem`: `+AGI & Crit Rate` | `Topaz Gem`: `+Max HP & DEF` | `Starlight Diamond`: `+All Stats & EXP%`.
- **Dismantle / Salvage:** Hancurkan gear berlebih hasil *hunting* menjadi `Starlight Dust` → gabung jadi `Starlight Stone`!
- **Weapon Transmog:** Ubah model visual senjata ke model lain yang sudah pernah didapatkan tanpa mengubah stat maupun aura tempa `+1..+7`.

---

### 8.4 Crafting, Alkimia, Starlight Farm, Cooking & Warehouse Bank
- **Blacksmith Crafting:** Tempa senjata & set armor **Epic / Legendary** dari resep + *Monster Essence* + *Ore* (memanfaatkan koleksi lengkap 53 senjata PBR & set kostum).
- **Starlight Farm & Cooking (`Nature Crops Pack` — 20 Tanaman + `Farm`/`Mine`/`Storage`):**
  - Kebun di pinggir `SunnyHarbor` dengan 16 tanaman tambahan (`Wheat`, `Corn`, `Rice`, `Tomato`, `Watermelon`, `Beet`, `Lettuce`, `Orange`, `Coconut`, `Bamboo`, dll.).
  - **Cooking & Alchemy:** Masak **Combat Buff Food** (`+15% PATK/MATK` atau `+20% EXP` selama 30 menit), **Gourmet Pet Food** (`+60 Hunger & 2x Affinity`), **Super Elixir**, dan **Protection Scroll**; sekaligus menyuplai **Misi Logistik Kantor Pemerintah**.
- **Warehouse / Storage Bank:** Brankas penyimpanan berkapasitas **120 slot** di `SunnyHarbor` untuk menyimpan koleksi gear, material tempa, telur pet, dan kostum set.

---

### 8.5 Dunia Luas (9 Zona + 3 Instanced Dungeon + World Boss + Endgame Tower & Codex)
- **9 Zona Open-Field:**
  - **6 Zona Utama (Phase 4):** `StarlightForest` (Lv.1–10), `SunnyHarbor` (Kota Utama + **Training Ground `Dummy` DPS Meter** + **6 Mentor Job KayKit** + **Blacksmith** + **Warehouse** + **Interior Guild/Pemerintah**), `SunnyMeadow` (Lv.10–25), `ShroomForest` (Lv.25–55), `StarlightRuins` (Lv.55–82), `AstralSanctum` (Lv.82–100).
  - **3 Bioma Ekspansi Penuh (`Ultimate Nature Pack`, Phase 9):** `SuncoastOasis` *(Pantai/Gurun Tropis, Lv.15–22)*, `AmberGrove` *(Hutan Musim Gugur, Lv.35–48 + Fire Imp)*, `FrostpeakPass` *(Dataran Salju, Lv.68–80)*.
- **Progresi Visual Kota `SunnyHarbor`:** Bangunan Balai Guild & Balai Kota berevolusi dari `FirstAge Lv.1 → Lv.2 → SecondAge Lv.3` (`Ultimate Fantasy RTS`) mengikuti kenaikan **Guild Rank (`E→S`)** & **Reputasi Pemerintah**.
- **3 Instanced Dungeon (`Dungeon Key` + `AnimatedChest`):**
  1. **Slime Cavern (Lv. 25)** — Drop Set Armor *Aqua Knight/Scout/Sage* (`Rare/Epic`) & `Starlight Stone`.
  2. **Viper Crypt (Lv. 55)** — Drop Set Armor *Venom/Twilight* (`Epic`) & `Starlight Gems`.
  3. **Celestial Citadel Raid (Lv. 90)** — Drop Set *Celestial* (`Legendary/Mythic`) & `Starlight Core`.
- **World Boss Terjadwal:** Muncul setiap 15 menit waktu bermain di zona acak dengan pengumuman banner + drop peti `Legendary` & `Starlight Coins`.
- **Endgame Jangka Panjang (Phase 10):**
  - **Endless Starlight Tower (Lantai 1–50):** Tantangan gelombang monster & boss berjenjang dengan hadiah permanen tiap 5 lantai.
  - **Monster Codex / Bestiary:** Rekam jumlah kill tiap monster (`10 / 50 / 200 kill`) → buka **Bonus Stat Permanen** (`+HP`, `+ATK`, `+DEF`, `+Drop Rate`).
  - **Achievement & Title System:** Gelar dari Guild, Pemerintah, Tempa `+7`, & Boss yang memberikan **Bonus Stat Pasif & Aktif**.
  - **4 Garis Pet Universal + Mount Lucu:** **`Starlight Bird`** (Tank/Heal), **`Starlight Pegasus`** (Balanced/Aura), **`Moon Wing`** (Speed/Crit), dan **`Luna Drake`** (Offense) — seluruhnya Smooth Chibi skala 1:1 + pelana jelas & `MountSeatSocket` di Stage 2/3, plus **18 NPC Chibi** (`6 Human` + `8 Unik Non-Player` + `4 Elf/Orc`).
