# 02 — Technical Architecture Specification (**Starlight Tales** — Godot 4.7.2)

Dokumen ini mendefinisikan arsitektur kode, struktur folder `res://`, pola komunikasi antar sistem, *scene tree*, skema `Resource`, dan format penyimpanan untuk **Starlight Tales** di **Godot 4.7.2 (GDScript 2.0, Typed)**.

---

## 1. Konfigurasi Engine (`project.godot`)
- **Engine:** Godot `4.7.2-stable` (Windows 64-bit)
- **Renderer:** `forward_plus` *(fallback `gl_compatibility` jika GPU target ringan)*
- **Resolusi Viewport:** `1280 x 720` (16:9), Stretch Mode `canvas_items`, Aspect `expand`
- **Physics:** 3D Jolt / GodotPhysics3D (`60 Hz`), `NavigationServer3D` untuk AI Pet & Monster
- **Style GDScript:** Wajib *static typing* (`var hp: int = 100`, `func take_damage(amount: int) -> void:`) agar mudah divalidasi oleh Godot CLI.

---

## 2. Struktur Direktori Proyek (`res://`)
```text
Starlight/
├── project.godot
├── .gitignore
├── docs/
│   └── sdd/                      # Salinan SDD ini + PROGRESS.md
├── tools/
│   ├── chibify_vroid_to_glb.py            # Konversi .vrm VRoid → 6 karakter Chibi 2.85 kepala per-Job (.glb)
│   ├── style_vrm_anime_hero.py            # Awakened Hero Chibi 2.85 kepala (player_starlight_styled.glb)
│   ├── build_human_chibi_npcs.py          # 6 NPC Human Chibi (standar VRoid 2.85 kepala)
│   ├── build_unique_chibi_npcs.py         # 8 NPC Chibi Unik Non-Player (wajah & siluet berbeda dari Player)
│   ├── chibify_and_smooth_monsters.py     # Penghalusan & chibify 12 monster dasar (+Aqua Blue Slime #4ED8FF)
│   ├── build_elite_fierce_monsters.py     # 12 monster varian Elite/Ganas (tanduk/mahkota/kristal/halo)
│   ├── build_cute_pets_and_mounts.py      # 12 Pet & Mount lucu (Bird, Pegasus, Bat, Dragon T1–T3 + MountSeatSocket)
│   ├── build_dragon_weapons.py            # 7 senjata Mythic Naga + normalisasi skala 8 senjata Quaternius
│   ├── polish_sunnyharbor_town.py         # Penghalusan 49 bangunan & prop SunnyHarbor (Cozy Chibi + Jembatan)
│   ├── install_cc0_audio.py               # Instalasi & normalisasi 58 file audio CC0 (25 BGM + 33 SFX)
│   ├── generate_data_tres.gd              # Generator 178 file data .tres (Jobs, Skills, Monsters, Pets, Items, 50 Quests)
│   ├── verify_all_assets.py               # Audit otomatis seluruh 103 aset kunci via Blender CLI (103/103 PASS)
│   ├── verify_data_layer.gd / verify_phase3.gd  # Automated headless verification Godot 4.7.2 (0 errors)
│   └── godot_console.cmd                  # Wrapper Godot 4.7.2 console CLI
├── assets/
│   ├── models/                            # TOTAL 346 MODEL 3D (.glb/.gltf) TERVERIFIKASI
│   │   ├── characters/           # 32 glb: 11 Player (12 anim & 4 socket), 6 KayKit NPC + 3 Rig (32 anim), 4 hair_*.glb, 8 accessories/*.glb
│   │   ├── npcs/                 # 18 glb: 8 NPC Chibi Unik + 6 NPC Human Chibi + 4 Elf/Orc (semua beranimasi & 4 socket)
│   │   ├── monsters/             # 24 glb: 12 Chibi Smooth (slime Aqua Blue..imp) + 12 Elite Ganas (slime_crimson..dragon_celestial)
│   │   ├── pets/                 # 12 glb: pet_bird_t1..t3, pet_pegasus_t1..t3, pet_bat_t1..t3, pet_dragon_t1..t3 (+MountSeatSocket)
│   │   ├── weapons/              # 60 model: 53 senjata PBR 4-tier (skala seragam) + 7 senjata Mythic Naga kustom
│   │   ├── items/                # 21 glb: 11 item dasar + 10 material tempa/gem/kunci (starlight_stone..gem_diamond)
│   │   ├── env_town/             # 49 model: Cozy Chibi SunnyHarbor (RTS Lv.1–3, props 2017 BSDF-fixed, jembatan berlentera)
│   │   ├── env_nature/           # 26 glb: Pohon, semak, bunga, rumput, 4 jamur, batu, tunggul
│   │   ├── env_ruins/            # 33 model: KayKit Dungeon 1.1 + animated_chest, book_open, candelabrum_tall
│   │   ├── env_biomes/           # 28 glb: autumn (9), desert (9), snow (10)
│   │   ├── env_crops/            # 20 glb: Tanaman Starlight Farm (tahap tumbuh & panen)
│   │   └── env_interior/         # 23 model: Prop interior Guild/Pemerintah & Instanced Dungeon
│   ├── materials/                # 4 shader: toon_base, weapon_enhance_aura, stylized_water, terrain_road_blend
│   ├── ui/                       # logo/starlight_tales_logo.png (929x593), starlight_tales_icon.png (512x512), logo_starlight.png (1024x260)
│   └── audio/                    # TOTAL 58 FILE AUDIO CC0 ASLI (terhubung penuh ke AudioManager)
│       ├── bgm/                  # 25 track BGM (.ogg/.mp3): main_menu, char_create, 3 Town/Guild, 13 Forest/Field/Bioma, 4 Dungeon, Tower, 2 Boss
│       └── sfx/                  # 33 SFX (.wav/.ogg): combat, weapon, crit, monster, footsteps, dash, jump, anvil, enhance, levelup, evolve, mount, quest, UI
├── data/                         # TOTAL 178 FILE .tres TERVERIFIKASI
│   ├── config/                   # 1: feature_flags.tres
│   ├── overrides/                # override balancing opsional untuk eksperimen tengah jalan
│   ├── jobs/                     # 21: fighter.tres .. saint.tres (4-Tier Job Tree)
│   ├── skills/                   # 45: f_slash.tres .. st_miracle.tres
│   ├── monsters/                 # 27: 15 Core + 2 Bioma + 10 Fierce Elites (Lv. 2–100)
│   ├── pets/                     # 4: pet_bird, pet_pegasus, pet_bat, pet_dragon (universal semua Job)
│   ├── items/                    # 24: potion, food, 4 pet eggs, scrolls, crown, + 10 material tempa/gem/kunci
│   ├── store/                    # 6: katalog kosmetik, skin Pegasus, & bundle Store
│   └── quests/                   # 50: 20 Main (mq_01..mq_20) + 18 Side (sq_01..sq_18) + 12 Daily (dq_01..dq_12)
├── scenes/                       # TOTAL 29 SCENE .tscn
│   ├── main/                     # Main.tscn
│   ├── menus/                    # MainMenu.tscn (run/main_scene), CharacterCreation.tscn
│   ├── maps/                     # 12 Map 3D: 6 Zona Utama + 3 Bioma Ekspansi + 3 Instanced Dungeon
│   ├── entities/                 # Player.tscn (+ MonsterBase/Pet/Npc di Phase 4–6)
│   ├── vfx/                      # 9 VFX: SlashArc, Projectile, AoERing, FloatingDamage, EnhanceAuraFx, LootBeam, AoETelegraph, LevelUpFx, EvolutionFx
│   └── ui/                       # Hud, PauseModal, SettingsModal, StoreModal (+ modal Phase 4–10)
└── scripts/
    ├── autoload/                 # EventBus.gd, GameState.gd, DataRegistry.gd, AudioManager.gd, SaveManager.gd
    ├── resources/                # JobData, SkillData, MonsterData, PetData, ItemData, QuestData, StoreItemData, FeatureFlags + v3.0: EquipmentData, CostumeSetData, GemData, RecipeData, DungeonData, TitleData
    ├── combat/                   # StatCalculator.gd, DamageSystem.gd, Hitbox3D.gd, Hurtbox3D.gd, SkillExecutor.gd
    ├── systems/                  # LootGenerator.gd (6 Rarity + Affixes), UpgradeSystem.gd (Tempa +1..+10 & Gem Socket), CraftingSystem.gd, CodexTitleSystem.gd
    ├── entities/                 # PlayerController.gd, CharacterAppearanceApplier.gd (Multi-Preset + 6-Slot Modular Costume + Weapon Aura), MountController.gd, CameraRig.gd, MonsterAI.gd, BossAI.gd, PetAI.gd, NpcInteractable.gd, LootDrop.gd
    ├── menus/                    # MainMenuController.gd, CharacterCreationController.gd
    ├── world/                    # ZonePortal.gd, MobSpawner.gd, WorldBossScheduler.gd, DungeonInstanceController.gd, TowerController.gd
    ├── ui/                       # HudController.gd, EquipmentModalController.gd, BlacksmithController.gd, CraftingController.gd, JobTreeController.gd, PetModalController.gd, SettingsController.gd, StoreController.gd, ...
    └── extensions/               # Slot modul ekspansi tengah jalan (farming/, housing/, multiplayer/, dll.) tanpa menyentuh core!
```

---

## 3. Autoload Singletons (`project.godot` → `[autoload]`)
| Urutan | Nama | Script | Tanggung Jawab |
| :---: | :--- | :--- | :--- |
| 1 | `EventBus` | `res://scripts/autoload/EventBus.gd` | Signal global agar UI, Combat, Quest, dan Audio tidak saling terikat (*decoupled*) |
| 2 | `DataRegistry` | `res://scripts/autoload/DataRegistry.gd` | **Auto-scan dinamis** seluruh `.tres` di `res://data/` (`jobs`, `skills`, `monsters`, `pets`, `items`, `quests`, `store`, `config/feature_flags`) + menerapkan `data/overrides/` bila ada — menambah konten baru tidak perlu ubah kode! |
| 3 | `GameState` | `res://scripts/autoload/GameState.gd` | Menyimpan state runtime pemain (Nama, Appearance, Guild Rank, Citizen Title, Level, EXP, Stats, Job ID, unlocked skills, hotbar, Gold, Starlight Coins, Inventory, Store Cosmetics, Pets, Active Pet, `is_mounted`, Quests, Current Zone) |
| 4 | `AudioManager` | `res://scripts/autoload/AudioManager.gd` | Memutar BGM lintas-map dengan crossfade dan pool SFX 3D/2D (`AudioStreamPlayer`) |
| 5 | `SaveManager` | `res://scripts/autoload/SaveManager.gd` | Serialisasi & deserialisasi `GameState` ke `user://starlight_save.json` dengan **`merge_defaults()` + `migrate_save(version)`** (save lama aman jika ada field baru di tengah proyek!), `has_save_file()`, `get_save_preview()`, dan `user://starlight_settings.json` |

### Alur Transisi Scene Utama (`run/main_scene`)
```text
[Boot] → MainMenu.tscn
          ├── (New Game)       → CharacterCreation.tscn → (Start Adventure) → Main.tscn (StarlightForest — Prolog)
          │                                                                     └── Portal Keluar Hutan → SunnyHarbor (Kota: Guild + Pemerintah)
          ├── (Continue/Load)  → SaveManager.load_game() → Main.tscn (Saved Zone)
          ├── (Settings)       → SettingsModal.tscn (overlay, simpan ke user://starlight_settings.json)
          ├── (Store)          → StoreModal.tscn (overlay, beli & equip kosmetik/bundle)
          └── (Exit)           → get_tree().quit()
```

### Daftar Signal Utama di `EventBus.gd`
- `player_stats_changed()`
- `player_hp_mp_changed(hp: int, max_hp: int, mp: int, max_mp: int)`
- `player_exp_changed(exp: int, exp_req: int, level: int)`
- `player_leveled_up(new_level: int)`
- `player_job_changed(new_job_id: String)`
- `target_changed(target_node: Node3D)`
- `damage_dealt(world_pos: Vector3, amount: int, is_crit: bool, is_heal: bool)`
- `monster_killed(mob_id: String, exp_reward: int, gold_reward: int)`
- `loot_collected(item_id: String, amount: int, gold: int)`
- `pet_updated(active_pet_state: Dictionary)`
- `mount_state_changed(is_mounted: bool, pet_id: String, stage: int)`
- `boss_engaged(boss_node: Node3D)` / `boss_disengaged()`
- `zone_change_requested(target_zone: String, spawn_tag: String)`
- `quest_updated(quest_id: String)`
- `ui_toast_requested(message: String)`

---

## 4. Collision Layers (3D Physics)
Tetapkan nama layer secara konsisten di `project.godot`:
| Bit | Nama Layer | Penggunaan |
| :---: | :--- | :--- |
| 1 | `World` | Terrain, lantai, bangunan, tembok, pohon |
| 2 | `Player` | `CharacterBody3D` Player |
| 3 | `Monster` | `CharacterBody3D` Monster & Boss |
| 4 | `Pet` | `CharacterBody3D` Pet (tidak saling tabrak dengan Player/Monster) |
| 5 | `Interactable` | `Area3D` NPC, ZonePortal, LootDrop |
| 6 | `PlayerHitbox` | `Area3D` serangan / proyektil milik Player & Pet |
| 7 | `MonsterHitbox` | `Area3D` serangan / AoE milik Monster & Boss |

---

## 5. Skema Custom Resources (`res://scripts/resources/`)
```gdscript
# JobData.gd
class_name JobData extends Resource
@export var id: String
@export var display_name: String
@export var role_summary: String = ""
@export var tier: int = 1                     # 1, 2, 3, 4
@export var parent_job_id: String = ""        # "" untuk Base Job
@export var required_level: int = 1           # 1, 20, 50, 80
@export var required_quest_id: String = ""    # "", "q3_tier2", "q5_tier3", "q7_tier4"
@export var advancement_cost_gold: int = 0    # 0, 500, 3000, 12000
@export var weapon_type: String = "sword"     # sword, greatsword, axe, bow, dagger, staff
@export var weapon_mesh_path: String = ""
@export var offhand_mesh_path: String = ""
@export var weapon_has_starlight_glow: bool = false
@export var bonus_str: int = 0
@export var bonus_agi: int = 0
@export var bonus_int: int = 0
@export var bonus_vit: int = 0
@export var passive_id: String = ""
@export var passive_name: String = ""
@export var passive_description: String = ""
@export var passive_modifiers: Dictionary = {} # contoh: {"def_pct": 0.15, "crit_rate": 10.0}
@export var unlocked_skill_ids: Array[String] = []
@export var icon: Texture2D
```
*Skema serupa (`class_name SkillData`, `MonsterData`, `PetData`, `ItemData`, `QuestData`, `StoreItemData`, `FeatureFlags`) sudah selesai di Phase 2. Pada **SDD v3.0**, ditambahkan 6 skema `Resource` baru untuk sistem RPG skala besar:*

```gdscript
# EquipmentData.gd (Senjata & 11-Slot Gear + Tempa +1..+10)
class_name EquipmentData extends Resource
@export var id: String
@export var display_name: String
@export var slot: String = "weapon"           # weapon, offhand, head, top, bottom, gloves, boots, back, ring, necklace, earring
@export var set_id: String = ""               # opsional: tautan ke CostumeSetData untuk 2/4/6-Pc Set Bonus
@export var allowed_base_jobs: Array[String] = [] # kosong = semua Job
@export var required_level: int = 1
@export var base_patk: int = 0
@export var base_matk: int = 0
@export var base_def: int = 0
@export var base_hp: int = 0
@export var mesh_path_male: String = ""
@export var mesh_path_female: String = ""
@export var material_override_path: String = "" # untuk Opsi 1 swap material per-slot (Tops/Bottoms/Gloves/Shoes)
@export var icon: Texture2D

# CostumeSetData.gd (Set Bonus 2/4/6-Pc + Palet Modular Cowok/Cewek)
class_name CostumeSetData extends Resource
@export var id: String
@export var display_name: String
@export var is_fashion_only: bool = false
@export var part_colors: Dictionary = {}      # {"top": "#...", "bottom": "#...", "gloves": "#...", "boots": "#..."}
@export var head_mesh_path: String = ""
@export var back_mesh_path: String = ""
@export var bonus_2pc: Dictionary = {}
@export var bonus_4pc: Dictionary = {}
@export var bonus_6pc: Dictionary = {}

# GemData.gd, RecipeData.gd, DungeonData.gd, TitleData.gd
# - GemData: id, gem_type (ruby/sapphire/emerald/topaz/diamond), tier (1..5), stat_modifiers: Dictionary
# - RecipeData: id, station (blacksmith/cooking/alchemy), ingredients: Array[Dictionary], result_item_id, gold_cost
# - DungeonData: id, display_name, required_level, key_item_id, scene_path, boss_id, reward_table
# - TitleData: id, display_name, unlock_condition: Dictionary, passive_bonuses: Dictionary
```

### 5.2 Arsitektur Sistem Tempa Menyala (`UpgradeSystem.gd` & `weapon_enhance_aura.gdshader`)
- **`UpgradeSystem.gd`:** Mengelola probabilitas sukses `+1..+10`, konsumsi `Starlight Stone` / `Starlight Core` + Gold, proteksi penurunan level lewat `Blessed Protection Scroll`, kalkulasi pengali stat tempa (`+10%` di `+1` hingga `+125%` di `+7` dan `+250%` di `+10`), *Gem Socketing*, dan *Dismantle/Salvage* gear ke `Starlight Dust`.
- **`weapon_enhance_aura.gdshader` + `EnhanceAuraFx.tscn`:** Dipasang secara dinamis oleh `CharacterAppearanceApplier.gd` pada mesh di `RightHandSocket` berdasarkan `enhance_level`:
  - `+1..+3`: Fresnel sheen putih-biru lembut (`emission_energy = 0.6..1.0`).
  - `+4`: **Starlight Blue Glow** (`#38D4FF`, `energy = 1.8`).
  - `+5`: **Violet Astral Flame** (`#A855F7`, `energy = 2.4` + `GPUParticles3D` bintang).
  - `+6`: **Golden Radiance** (`#FFD859`, `energy = 3.0` + warna trail tebasan emas).
  - `+7+`: **Celestial Crimson-Gold / Rainbow Aura** (`energy = 3.8` + cincin rune berputar + burst trail).
- **`LootGenerator.gd`:** Memutar roll rarity (`Common → Starlight Mythic`), men-generate `0–4` *Random Affixes* sesuai level monster, membuka `0–3` Gem Slot, dan men-spawn `LootDrop.tscn` + `LootBeam.tscn` berwarna sesuai rarity.

---

## 6. Scene Tree Blueprint Entitas Inti

### 6.1 `Player.tscn` (`CharacterBody3D`)
```text
Player (CharacterBody3D — PlayerController.gd)
├── CollisionShape3D (CapsuleShape3D, r=0.45, h=1.5)
├── VisualRoot (Node3D — diputar halus mengikuti arah gerak/target)
│   ├── ModelRig (instance player_{job}_{m|f}.glb [VRoid Chibi 91–135 bone, 58 ShapeKeys, 7 anims] + AnimationPlayer + CharacterAppearanceApplier.gd)
│   ├── HeadAccessorySocket (node bawaan di dalam .glb / BoneAttachment3D — topi & aksesoris Store)
│   ├── BackAccessorySocket (node bawaan di dalam .glb — slot sayap/jubah masa depan)
│   ├── RightHandSocket (node bawaan di telapak kanan .glb — senjata utama, sinkron genggaman 5 jari)
│   ├── LeftHandSocket (node bawaan di telapak kiri .glb — shield / dagger kedua / spellbook)
│   └── LevelUpAnchor (Marker3D)
├── MountController (Node — MountController.gd: kelola naik/turun Pet Stage 2+, pindah VisualRoot ke MountSeatSocket & bonus speed)
├── CameraRig (Node3D — CameraRig.gd)
│   └── SpringArm3D (pitch -30°, length 10m, collision mask World)
│       └── Camera3D (FOV 50°)
├── MeleeHitbox (Area3D — layer PlayerHitbox, mask Monster)
├── TargetScanner (Area3D — radius 14m, mask Monster)
├── SkillExecutor (Node — SkillExecutor.gd, kelola CD & eksekusi skill)
└── TargetRingDecal (Node3D/MeshInstance3D — dipindahkan ke bawah target aktif)
```

### 6.2 `MonsterBase.tscn` (`CharacterBody3D`)
- **AI State Machine:** `IDLE` → `WANDER` (radius 6m dari spawn) → `CHASE` (aggro saat diserang atau dalam jarak aggro 6m untuk tipe agresif) → `ATTACK` (real-time cooldown) → `RETURN_LEASH` (jika jarak dari spawn > 18m, reset HP penuh) → `DEAD` (animasi mati, spawn `LootDrop`, sinyal `monster_killed`, `queue_free()`).
- **Overhead UI:** `SubViewport` atau `Sprite3D` (Billboard) menampilkan `[Lv. X] Nama` + HP bar merah kompak saat monster terlihat/terluka.

### 6.3 `Pet.tscn` (`CharacterBody3D`)
- **Universal Semua Job:** Tidak ada pembatasan Job (`PetData.allowed_jobs = []`).
- **AI State Machine:**
  1. `MOUNTED`: Saat pemain menekan `M` dan `evolution_stage >= 2` (`Lv. 25+`), Pet bergabung ke posisi pemain sebagai tunggangan (`MountSeatSocket`), menaikkan kecepatan gerak (`+45%` Stage 2 / `+75%` Stage 3), sambil tetap mengaktifkan Passive Buff & Auto-Loot radius 12m. Menekan tombol serang/skill langsung memicu *Quick Dismount*.
  2. `SEEK_LOOT`: Jika `Hunger > 0` dan ada `LootDrop` dalam radius 12m dari Player, berlari mengambil loot.
  3. `CAST_SKILL`: Setiap 10s saat Player sedang dalam combat, lepaskan skill aktif Pet (Heal/Buff/Attack).
  4. `FOLLOW`: Mengikuti offset kanan-belakang Player (`2.0m`). Teleport halus jika jarak > 18m.
- **Visual Evolution:** Membaca `evolution_stage` (`1`, `2`, `3`) dan mengganti instance model di `PetVisualRoot` (`scale` + mesh evolusi + `MountSeatSocket` untuk Stage 2/3 + partikel aura).

---

## 7. Cel / Toon Shading Ringan (Gaya Celestia Luna)
Untuk mendapatkan tampilan 3D cerah *stylized anime* seperti mockup:
- **Lighting di setiap Zona:** `DirectionalLight3D` hangat + `WorldEnvironment` dengan *ProceduralSkyMaterial* biru pastel (atau malam berbintang untuk `StarlightRuins`) + *Ambient Light* lembut agar bayangan tidak hitam pekat.
- **Material:** Gunakan `StandardMaterial3D` dengan `diffuse_mode = DIFFUSE_TOON`, `specular_mode = SPECULAR_TOON`, `roughness = 0.7`, atau custom `toon_base.gdshader` 2-band cel shading + rim light lembut.

---

## 8. Skema Save File v2 (`user://starlight_save.json` — Backward-Compatible v1 → v2) & Settings
> **Aturan Migrasi:** `SaveManager.migrate_save()` otomatis meningkatkan save `version: 1` (Phase 2–3) ke `version: 2` melalui `merge_defaults()` sehingga save lama pemain **tidak pernah hilang atau error** saat sistem v3.0 aktif.

```json
{
  "version": 2,
  "saved_at": "2026-12-15T21:10:00",
  "zone": "StarlightForest",
  "unlocked_zones": ["StarlightForest", "SunnyHarbor", "SunnyMeadow"],
  "city_upgrade_level": 1,
  "player": {
    "name": "Kael",
    "race_id": "human",
    "character_preset_id": "kael_vroid",
    "guild_rank": "E",
    "guild_exp": 0,
    "citizen_title": "Newcomer",
    "active_title_id": "title_newcomer",
    "unlocked_titles": ["title_newcomer"],
    "gov_reputation": 0,
    "appearance": {
      "gender": "male",
      "model_variant": "chibi_vroid",
      "hair_style": "hair_spiky",
      "hair_color": "#5AB2E8",
      "skin_color": "#FFE0C2",
      "eye_style": "eye_bright",
      "head_accessory": ""
    },
    "level": 12,
    "exp": 840,
    "job_id": "fighter",
    "stat_points": 3,
    "skill_points": 2,
    "stats": { "str": 20, "agi": 10, "int": 5, "vit": 16 },
    "skill_levels": { "f_slash": 3, "f_guard": 2, "f_charge": 1 },
    "hotbar": ["f_slash", "f_guard", "f_charge", "", "", ""],
    "gold": 450,
    "starlight_coins": 120,
    "hp": 390,
    "mp": 146
  },
  "equipment": {
    "weapon": { "eq_id": "eq_sword_starlight", "rarity": "epic", "enhance": 5, "affixes": {"str": 6, "crit_rate": 4.5}, "gems": ["gem_ruby_t2"], "transmog_id": "" },
    "offhand": {}, "head": {}, "top": {}, "bottom": {}, "gloves": {}, "boots": {}, "back": {}, "ring": {}, "necklace": {}, "earring": {}
  },
  "costume": { "head": "", "top": "set_adventurer_top", "bottom": "set_adventurer_bottom", "gloves": "", "boots": "", "back": "" },
  "store": { "unlocked_cosmetics": ["store_hat_wizard_star"] },
  "inventory": [
    { "item_id": "potion_s", "qty": 5 },
    { "item_id": "starlight_stone", "qty": 12 }
  ],
  "gear_bag": [],
  "warehouse": [],
  "codex": { "slime_blue": { "kills": 24, "tier_claimed": 1 } },
  "farm": { "plots": [] },
  "tower": { "highest_floor": 0 },
  "pets": {
    "active_index": 0,
    "auto_loot": true,
    "owned": [
      { "pet_id": "pet_bird", "nickname": "Pipi", "level": 25, "exp": 120, "stage": 2, "affinity": 90, "hunger": 100 }
    ]
  },
  "quests": {
    "q1_newcomer_forest": { "status": "completed", "progress": 1 }
  }
}
```

### Skema Pengaturan (`user://starlight_settings.json`)
```json
{
  "audio": { "master": 0.9, "bgm": 0.75, "sfx": 0.85 },
  "display": { "fullscreen": false, "resolution": "1280x720", "vsync": true },
  "graphics": { "shadows": true, "glow": true },
  "controls": { "camera_sensitivity": 1.0, "invert_y": false }
}
```
