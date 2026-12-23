# 06 — Story Lore, Cast NPC & Naskah Main Quest (`Ch.1 – Ch.20`) — **Starlight Tales**

> **Status Integrasi Data:** Seluruh naskah Prolog, 5 Act, 20 Chapter Main Quest (`accept_dialogue`, `progress_dialogue`, `complete_dialogue`), dan Ending sudah tertanam langsung di **`res://data/quests/*.tres`** ([QuestData.gd](file:///C:/Users/ADMIN/Documents/Create%20Game/Ide%20Game/Starlight%20Tales/scripts/resources/QuestData.gd)) dan **`res://data/config/story_cutscenes.json`**, serta lulus 100% verifikasi Godot 4.7.2 (`0 errors`).

---

## 1. World Lore & Premis Utama — *"Cahaya Bintang yang Terpecah (The Shattered Starcore)"*

- **Dunia Starlight:** Negeri fantasi cerah dan hangat di atas awan biru tempat manusia, elf, orc, dan makhluk bintang (*Starlight Bird*, *Starlight Pegasus*, *Moon Wing*, *Luna Drake*) hidup berdampingan. Kedamaiannya selama ratusan tahun dijaga oleh **Kristal Bintang Agung (*Grand Starcore*)** di puncak `AstralSanctum` bersama sang naga penjaga suci, **Aurelion — Celestial Starlight Dragon**.
- **Insiden Hujan Bintang Retak (*Starfall Rift*):** Suatu malam, hujan bintang memecah energi *Grand Starcore* menjadi serpihan cahaya yang tersebar ke seluruh benua (dikenal sebagai **Starlight Stones** & **Starlight Cores**). Akibatnya:
  1. Monster-monster liar menyerap serpihan energi tak stabil hingga muncul **Varian Elite Ganas** (*Crimson Slime*, *Venom Frog*, *Flame Viper*, *Frost Spider*, *Imp Overlord*, dll.).
  2. Sang naga penjaga **Aurelion** terjebak dalam kabut *Astral Storm* dan tak terkendali di puncak `AstralSanctum`.
- **Siapa Pemain (*The Starborn Newcomer*)?** Saat *Starfall Rift* terjadi, sebutir cahaya bintang memanggil seorang pendatang baru berhati murni dari dunia luar — **pemain** — yang terbangun di **Hutan Starlight (`StarlightForest`)** dengan **Tanda Bintang (*Starlight Mark*)** di punggung tangan. Tanda inilah yang membuat **seluruh Pet langsung menyukai pemain tanpa batasan Job**, dan hanya *Starborn* yang sanggup menyalakan kembali **4 Segel Bintang** untuk menenangkan Aurelion.

---

## 2. Daftar Tokoh Utama (14 NPC Chibi)

| NPC ID (`.glb`) | Nama & Peran | Sifat & Peran dalam Cerita |
| :--- | :--- | :--- |
| `npc_forest_guide` | **Lina** — Pemandu Hutan | Ceria, hangat, penemu pemain di Hutan Starlight & pemberi **Starlight Bird Egg** pertama |
| `npc_governor` | **Governor Aldric** — Gubernur SunnyHarbor | Bijaksana, pemimpin Pemerintah Starlight, pemberi gelar resmi & izin akses zona |
| `npc_quest_receptionist` | **Mira** — Resepsionis Balai Guild | Energik, mencatat kontrak berburu harian & kenaikan Guild Rank |
| `npc_guild_master` | **Master Vance** — Pemimpin Balai Guild | Tegas tapi suportif, penguji resmi **Ujian Naik Job Tier 2, 3, & 4** |
| `npc_blacksmith` | **Bram** — Pandai Besi SunnyHarbor | Bersemangat, penemu teknik tempa *Starlight Stone* (`+1..+7` menyala) |
| `npc_town_guard` | **Kapten Rowan** — Komandan Penjaga Kota | Disiplin, menjaga keamanan mata air *Slime Cavern* (Segel Bintang I) |
| `npc_hunter_master` | **Sera** — Master Pemburu | Tenang & tajam, pemimpin pengintai `ShroomForest` & `FrostpeakPass` (Segel Bintang III) |
| `npc_arena_captain` | **Kapten Leo** — Juara Arena | Suka tantangan, memimpin garis depan `AmberGrove` & `CelestialCitadel` (Segel Bintang IV) |
| `npc_arcane_elder` | **Tetua Lyraen** — Tetua Sihir | Bijak, penjaga sejarah *Grand Starcore*, pembimbing `ViperCrypt` (Segel Bintang II) & `AstralSanctum` |
| `npc_tower_wizard` | **Archmage Orin** — Penyihir Menara | Jenius eksentrik, pemecah segel `StarlightRuins` & penjaga *Endless Starlight Tower* |
| `npc_village_elder` / `npc_potion_merchant` / `npc_dwarf_smith` / `npc_relic_trader` | **Tetua Barnaby, Tobi, Dori, & Kira** | Tokoh kota & pedagang yang membawakan rangkaian **18 Side Quest** & logistik harian |

---

## 3. Prolog Pembuka (`story_cutscenes.json → prologue`)

1. **Slide 1 (Narator):** *"Jauh di atas awan biru, terbentang Dunia Starlight — negeri penuh padang bunga, pelabuhan ceria, dan makhluk bintang yang hidup berdampingan bersama para petualang."*
2. **Slide 2 (Narator):** *"Selama ratusan tahun, kedamaian dunia ini dijaga oleh Kristal Bintang Agung (Grand Starcore) dan sang naga penjaga suci, Aurelion — Celestial Starlight Dragon."*
3. **Slide 3 (Narator):** *"Namun suatu malam, Hujan Bintang Retak memecah energi Grand Starcore ke seluruh penjuru benua. Monster-monster liar mulai gelisah, dan Aurelion tertidur dalam badai astral..."*
4. **Slide 4 (Narator):** *"Di saat yang sama, sebutir cahaya bintang memanggil seorang pendatang baru berhati murni dari dunia luar — dirimu. Petualanganmu di Hutan Starlight pun dimulai!"*

---

## 4. Naskah Lengkap 5 Babak Main Quest (`Ch.1 – Ch.20`, Lv. 1 → Lv. 100)

### ACT I — Awal Sang Starborn (`Ch.1 – Ch.6`, Lv. 1–20)

- **Ch.1 (`mq_01_arrival_forest`, Lv. 1 — Lina di `StarlightForest`):**
  - *Terima:* Lina kaget menemukan pemain terbangun setelah hujan bintang dan melihat *Starlight Mark* bersinar di tangan pemain. Ia mengajak pemain berlatih melawan 3 Blue Slime lalu menuju `SunnyHarbor`.
  - *Selesai:* Lina memuji kelincahan pemain dan menghadiahkan **1 Starlight Bird Egg** gratis.
- **Ch.2 (`mq_02_citizen_register`, Lv. 4 — Governor Aldric & Mira di `SunnyHarbor`):**
  - *Terima:* Governor Aldric menyambut pendatang baru di Balai Kota dan memintanya mendaftar ke Mira di Balai Guild.
  - *Selesai:* Pemain resmi menyandang **Guild Rank E** & gelar **Citizen of SunnyHarbor**; gerbang `SunnyMeadow` terbuka.
- **Ch.3 (`mq_03_forest_threat`, Lv. 8 — Mira di `StarlightForest`):**
  - *Terima:* Laporan mendesak dari pinggiran hutan — katak hutan mengamuk dan muncul **Crimson Slime Elite** beraura merah.
  - *Selesai:* Pemain menemukan **Starlight Stone** dari tubuh Elite, mengungkap misteri serpihan energi langit yang mengubah monster biasa menjadi Elite.
- **Ch.4 (`mq_04_meadow_patrol`, Lv. 12 — Governor Aldric di `SunnyMeadow`):**
  - *Terima:* Jalur panen petani terganggu oleh 8 Meadow Frog & 4 Field Rat.
  - *Selesai:* Kereta hasil panen kembali aman ke pasar kota; Governor memberi Starlight Coins dan memberi tahu bahwa Blacksmith Bram mencari pemain.
- **Ch.5 (`mq_05_blacksmith_call`, Lv. 16 — Bram di `SunnyHarbor`):**
  - *Terima:* Bram antusias melihat *Starlight Stone* dan meminta 3 Monster Essence untuk menempa senjata pertama ke **`+2`**.
  - *Selesai:* Bilah senjata mulai berkilau! Bram menyarankan pemain menghadap Master Vance untuk Ujian Job Tier 2.
- **Ch.6 (`q3_tier2`, Lv. 20 — Master Vance di `SunnyMeadow`):**
  - *Terima:* Master Vance menguji kelayakan *Starborn*: capai Lv. 20, kalahkan 8 Field Rat & penguasa padang rumput **King Slime**.
  - *Selesai:* Pemain naik ke **Guild Rank D**, membuka **Job Tier 2**, memperoleh **Dungeon Key**, & membuka `ShroomForest`.

---

### ACT II — Segel Gua & Hutan Jamur (`Ch.7 – Ch.11`, Lv. 25–50)

- **Ch.7 (`mq_07_slime_cavern_seal`, Lv. 25 — Kapten Rowan di `SlimeCavern`):**
  - *Terima:* Dua Crimson Slime Elite mengotori mata air kota di dalam Dungeon I (*Slime Cavern*).
  - *Selesai:* Air kembali jernih & cahaya tangan pemain menyalakan **Segel Bintang Pertama**! Jalur pantai `SuncoastOasis` terbuka.
- **Ch.8 (`mq_08_shroom_outpost`, Lv. 30 — Sera di `ShroomForest`):**
  - *Terima:* Sera mengajak pemain mengamankan pos pengintai Hutan Jamur dari 10 Forest Snake.
  - *Selesai:* Pos perbatasan aman, namun laba-laba raksasa dan katak beracun mulai menutup jalur dagang tengah.
- **Ch.9 (`mq_09_shroom_patrol`, Lv. 36 — Governor Aldric di `ShroomForest`):**
  - *Terima:* Perintah resmi Pemerintah menumpas 10 Shroom Spider & 1 Venom Frog Elite.
  - *Selesai:* Pemain meraih gelar **City Guardian**, **Guild Rank C**, dan izin masuk ke hutan musim gugur `AmberGrove` yang langitnya mulai memerah.
- **Ch.10 (`mq_10_amber_flames`, Lv. 43 — Kapten Leo di `AmberGrove`):**
  - *Terima:* Serpihan *Starcore* api jatuh di `AmberGrove` membuat 10 Amber Fire Imp & 1 Flame Viper Elite mengamuk.
  - *Selesai:* Api liar padam dan daun keemasan kembali tenang; Kapten Leo menghadiahkan **Protection Scroll** & mengarahkan pemain ke Ujian Tier 3.
- **Ch.11 (`q5_tier3`, Lv. 50 — Master Vance di `ShroomForest`):**
  - *Terima:* Ujian Master — capai Lv. 50, sapu 12 Giant Wasp, & tumbangkan **Alpha Viper**.
  - *Selesai:* Pemain naik ke **Guild Rank B**, membuka **Job Tier 3 (Master)**, & membuka jalan menuju `StarlightRuins`.

---

### ACT III — Kripta & Reruntuhan Malam (`Ch.12 – Ch.16`, Lv. 56–80)

- **Ch.12 (`mq_12_viper_crypt_raid`, Lv. 56 — Tetua Lyraen di `ViperCrypt`):**
  - *Terima:* Tetua Lyraen mengungkap kebenaran *Shattered Starcore*, badai astral yang menjebak Aurelion, dan lokasi **Segel Bintang Kedua** di Dungeon II (*Viper Crypt*) yang dijaga **Abyss Viper Sovereign**.
  - *Selesai:* Cahaya safir memancar ke langit — **Segel Bintang Kedua** pulih sepenuhnya!
- **Ch.13 (`mq_13_ruins_expedition`, Lv. 62 — Governor Aldric di `StarlightRuins`):**
  - *Terima:* Ekspedisi resmi membersihkan 12 Starlight Bat & 1 Blood Bat Elite agar para sarjana bisa memetakan jalan ke gunung salju.
  - *Selesai:* Pemain meraih gelar **Royal Protector** & membuka `FrostpeakPass`.
- **Ch.14 (`mq_14_frostpeak_trial`, Lv. 68 — Sera di `FrostpeakPass`):**
  - *Terima:* Serpihan *Starcore* es membekukan altar **Segel Bintang Ketiga**, dijaga 10 Ruin Skeleton & 1 Frost Spider Elite.
  - *Selesai:* Cahaya bintang mencairkan es abadi dan menyalakan **Segel Bintang Ketiga**!
- **Ch.15 (`mq_15_skeleton_citadel`, Lv. 74 — Archmage Orin di `StarlightRuins`):**
  - *Terima:* Archmage Orin mengurai mantra gerbang Kuil Malam sementara pemain menumbangkan 15 Ruin Skeleton & 1 Ancient Ruin Lord.
  - *Selesai:* Gerbang dalam kuil terbuka & memunculkan **Starlight Core** murni — jalan menuju sang penjaga ujian terakhir terbuka.
- **Ch.16 (`q7_tier4`, Lv. 80 — Master Vance di `StarlightRuins`):**
  - *Terima:* Ujian Kebangkitan Starlight — capai Lv. 80, kalahkan 15 Ruin Skeleton & **Starlight Drake** untuk membangkitkan *Ultimate Skill `[R]`*.
  - *Selesai:* Pemain meraih **Guild Rank A**, membuka **Job Tier 4 (Ascended)**, & membuka gerbang langit `AstralSanctum`!

---

### ACT IV — Langit Astral & Benteng Bintang (`Ch.17 – Ch.19`, Lv. 85–95)

- **Ch.17 (`mq_17_astral_gateway`, Lv. 85 — Governor Aldric di `AstralSanctum`):**
  - *Terima:* Seluruh SunnyHarbor menatap ke langit penuh harapan. Pemain membersihkan 12 Astral Wraith Bat & 1 Imp Overlord Elite di pelataran langit.
  - *Selesai:* Aliansi Guild & Pemerintah membangun kemah di atas awan; Kapten Leo menunggu di depan *Celestial Citadel*.
- **Ch.18 (`mq_18_citadel_vanguard`, Lv. 90 — Kapten Leo di `CelestialCitadel`):**
  - *Terima:* Serbuan Dungeon III (*Celestial Citadel*) — tumbangkan 2 Ancient Ruin Lord & 1 Puglin Berserker Elite.
  - *Selesai:* **Segel Bintang Keempat** menyala! Pilar cahaya pelangi membelah awan membentuk jembatan menuju Altar Langit.
- **Ch.19 (`mq_19_ancient_guardians`, Lv. 95 — Tetua Lyraen di `AstralSanctum`):**
  - *Terima:* Mengalahkan 10 Ancient Ruin Lord & 1 Starlight Drake di jembatan langit agar Tetua Lyraen menyalurkan keempat segel ke altar.
  - *Selesai:* Jembatan menuju puncak terbuka & pemain menerima **Starlight Diamond**. Tetua Lyraen berpesan: *"Aurelion bukan naga jahat — tenangkan hatinya!"*

---

### ACT V — Legenda Langit Starlight (`Ch.20`, Lv. 98–100 & Ending)

- **Ch.20 (`mq_20_starlight_legend`, Lv. 98–100 — Governor Aldric, Master Vance & Lina di `AstralSanctum`):**
  - *Terima:* Seluruh sahabat sejak Lv. 1 melepas pemain bersama Pet kesayangannya menuju puncak altar untuk menenangkan **Aurelion — Celestial Starlight Dragon (Lv. 100)**.
  - *Selesai & Ending (`story_cutscenes.json → ending`, 5 slide):*
    1. Aurelion tersadar dari badai astral berkat kehangatan cahaya *Starborn* dan berterima kasih.
    2. Keempat Segel Bintang menyatu kembali memulihkan *Grand Starcore* — seluruh benua Starlight kembali damai berkilauan.
    3. Governor Aldric menganugerahkan **Guild Rank S**, **Starlight Crown**, **Starlight Pegasus Egg**, dan gelar abadi **Legend of Starlight**.
    4. Lina & Master Vance merayakan perjalanan sang pendatang baru yang kini menjadi legenda bersama Pet setianya.
    5. Kembang api menghiasi langit `SunnyHarbor` — sekaligus membuka tantangan *Post-Game*: **Endless Starlight Tower (50 Lantai)**, **World Boss**, dan koleksi penuh **Monster Codex**!
