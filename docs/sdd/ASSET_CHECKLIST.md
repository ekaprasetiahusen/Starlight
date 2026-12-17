# Master Asset Monitoring Checklist — **Starlight Tales** (SDD v3.0)

> **Terakhir Diperbarui:** 2026-12-17 *(Sinkronisasi Penuh — **346 Model 3D**, **58 Audio CC0**, **4 Shader**, **12 Scene Map**, **9 VFX**, & **178 `.tres` [50 Quest]** — **103/103 PASS** Blender + **0 Errors** Godot 4.7.2)*  
> **Lokasi Proyek:** `C:\Users\ADMIN\Documents\Create Game\Ide Game\Starlight Tales`

---

## Legenda Status Pipeline (5 Tahap) & Prioritas

| Kode Status | Arti | Prioritas | Arti |
| :-: | :--- | :-: | :--- |
| `[ ] 0 — Missing` | Belum ada file mentah maupun jadi | **P0** | Core wajib gameplay (Phase 4–6) |
| `[~] 1 — Raw` | File mentah ada di `Ide Game\`, belum diolah | **P1** | Polish rilis MVP (Phase 7) |
| `[~] 2 — Placeholder` | Jalan sementara (`StyleBoxFlat` UI) | **P2** | Ekspansi konten (Phase 8–10) |
| `[x] 3 — Verified` | Final di `assets/`, lulus audit & Godot `0 errors` | | |
| `[★] 4 — Wired` | Aktif tampil / terdengar langsung di gameplay | | |

### Quality Gate Wajib per Domain
- **Model 3D & Rigging:** Skala meter konsisten (`1.48–1.53m` seragam chibi di seluruh **11 karakter Player**), 4 socket terkalibrasi, **12 animasi Player** / 4–6 animasi Monster & Pet, material berwarna bersih (bukan abu-abu), impor Godot `0 errors`, lolos inspeksi visual studio (**103/103 PASS**).
- **Shader & VFX:** Kompilasi `0 errors` di Godot 4.7.2, spawn & auto-free bersih.
- **UI 2D & Ikon:** PNG transparan tajam (`@2x`), serasi palet pastel *Starlight Tales*.
- **Audio:** Lisensi CC0 asli, BGM `.ogg` loop `-14 LUFS`, SFX `.wav` 16-bit PCM mono `-6 dB`, `0 missing` saat dipanggil `AudioManager`.

---

## Domain 1 — Model 3D (`assets/models/` — 346 Model)

| Item / Kelompok Aset | Jumlah | Prioritas | Status | Catatan & Quality Gate |
| :--- | :-: | :-: | :-: | :--- |
| Player VRoid Chibi Cewek (`player_fighter/rogue/mage_f.glb`) | 3 | P0 | `[★] 4` | Proporsi 3-zona (kaki 33.6%, lengan 0.35m, simetri 0.000m), 3 warna job (Crimson/Emerald/Blue), **12 animasi** |
| Player VRoid Chibi Cowok (`player_fighter/rogue/mage_m.glb`) | 3 | P0 | `[★] 4` | Proporsi 3-zona (kaki 34.2%, lengan 0.35m, simetri 0.000m), 3 warna job kontras, **12 animasi** |
| Player Stylized Chibi (`player_vanguard_m`, `player_sage_f`) | 2 | P2 | `[★] 4` | **12 animasi + terdaftar aktif di `CharacterCreation` & `Main.tscn`** |
| Player Awakened Hero (`player_starlight_styled.glb`) | 1 | P2 | `[★] 4` | **Chibi 2.85 kepala, 12 animasi + terdaftar aktif di `CharacterCreation` & `Main.tscn`** |
| Player Ras Elf (`player_elf_m/f.glb`) | 2 | P2 | `[★] 4` | **Berpakaian fantasi penuh ter-skinning, skala `1.48–1.53m`, 12 animasi, aktif di `CharacterCreation`** |
| NPC Human Chibi — VRoid 2.85 Kepala (`npcs/npc_guild_master..forest_guide`) | 6 | P0 | `[x] 3` | **6 tokoh utama kota & hutan**, 91–135 bone, 4 socket, animasi `Idle`/`Talk`/`Wave`+`Work` |
| NPC Chibi Unik Non-Player (`npcs/npc_arena_captain..village_elder`) | 8 | P0/P2 | `[x] 3` | **Wajah & siluet 100% berbeda dari Player**, 4 socket, 3–4 animasi NPC |
| NPC Ras Fantasi — Elf & **Orc (Khusus NPC)** (`npcs/Elf_Male/Female`, `npcs/Orc_Male/Female`) | 4 | P0/P2 | `[x] 3` | **Orc ditetapkan khusus sebagai NPC (Blacksmith/Guard/Governor/Merchant)**; 12 animasi & 4 socket |
| Aksesoris Kepala (`hat_cat_ears`, `hat_wizard_star`, `knight_helmet`, `crown_starlight`, `bandana_rogue`) | 5 | P0 | `[★] 4` | **Skala seragam `0.38–0.49m`, polish halus, semua 5 aktif di `HeadAccessorySocket`** |
| Aksesoris Punggung (`wing_starlight`, `wing_angel`, `cape_royal`) | 3 | P1 | `[★] 4` | **Skala `0.85–1.15m`, 100% simetri cermin X, aktif di `BackAccessorySocket`** |
| Rambut Modular Anime (`hair_spiky`, `hair_bob`, `hair_ponytail`, `hair_long`) | 4 | P1 | `[x] 3` | **Dipoles helai rambut anime halus (`0.43–0.69m`)** |
| NPC Beranimasi KayKit (`Knight..Mage` + 3 shared rigs) | 9 | P0 | `[x] 3` | 32 animasi siap pakai untuk 6 Mentor Job & penjaga kota |
| Monster Dasar Chibi Smooth (`slime` Aqua Blue `#4ED8FF`..`dragon`, `imp`, `puglin`) | 12 | P0 | `[x] 3` | **Chibi `0.48–1.90m`, weld + Subsurf + Smooth Shading, 4–6 animasi combat** |
| Monster Varian Elite / Ganas (`slime_crimson`..`dragon_celestial`, `puglin_berserker`, `imp_overlord`) | 12 | P0/P2 | `[x] 3` | **Skala `1.20–1.28×`, recolor ganas menyala + tanduk/mahkota/kristal/halo bone-parented, animasi utuh** |
| Pet Universal & Mount Lucu (**`pet_bird`**, **`pet_pegasus`**, smooth `pet_bat`, smooth `pet_dragon` T1–T3) | 12 | P0 | `[★] 4` | **Menggantikan Slime & Puglin**; skala 1:1, sayap/badan mulus, pelana jelas + `MountSeatSocket` (T2/T3), mahkota & halo (T3), aktif di `MainMenu` & `Main` |
| Senjata & Perisai 4-Tier + **7 Senjata Mythic Naga** (`weapons/`) | 60 | P0 | `[★] 4` | 53 senjata 4-Tier (8 Quaternius telah dinormalisasi) + **7 Senjata Naga kustom**, skala seragam `1.28–2.55m` |
| Item Drop, Material Tempa, Gem & Kunci (`items/`) | 21 | P0 | `[x] 3` | 11 item dasar + 5 material tempa/kunci + 5 gem socket |
| Lingkungan 6 Zona Inti (`env_nature` 26, `env_town` 49 **Cozy Chibi Smooth**, `env_ruins` 33) | 108 | P0 | `[★] 4` | Seluruh 49 bangunan & prop `env_town` sudah dihaluskan + terpasang pada **12 Scene Map (`scenes/maps/*.tscn`)** |
| Lingkungan Ekspansi (`env_crops` 20, `env_biomes` 28, `env_interior` 23) | 71 | P2 | `[★] 4` | 20 tanaman Farm, 3 bioma (Autumn 9 / Desert 9 / Snow 10), & 23 interior Dungeon |

---

## Domain 2 — Rigging & Animasi

| Kelompok Animasi | Jumlah Klip | Prioritas | Status | Catatan |
| :--- | :---: | :-: | :-: | :--- |
| Player Penuh (11 karakter / 7 preset) | **12 klip** (`Idle`, `Run`, `Walk`, `Jump`, `Attack_Melee`, `Attack_Bow`, `Attack_Cast`, `Dash`, `Hit_React`, `Death`, `Victory`, `Sit_Mount`) | P0/P1 | `[★] 4` | Seluruh 12 klip lulus audit Blender & aktif terpanggil di `PlayerController.gd` |
| Monster & Pet (**36 model**: 24 Monster + 12 Pet) | 4–6 klip (`Idle`, `Walk`, `Attack`/`Fly_Mount`, `Death`/`Happy`) | P0 | `[x] 3` | Lulus audit Blender **103/103 PASS** |
| NPC Chibi & KayKit (**24 model**: 18 `npcs/` + 6 KayKit) | 3–32 klip (`Idle`, `Talk`, `Wave`, `Work`, dll.) | P0 | `[x] 3` | Siap pakai di seluruh 12 map Phase 4 |

---

## Domain 3 — Shader & VFX (`assets/materials/`, `scenes/vfx/`)

| Aset | Prioritas | Status | Catatan |
| :--- | :-: | :-: | :--- |
| `toon_base.gdshader` | P0 | `[x] 3` | Cel-shading 2-band + rim light |
| `terrain_road_blend.gdshader` & `stylized_water.gdshader` | P0 | `[★] 4` | Aktif di seluruh 12 scene map (`scenes/maps/*.tscn`) — terrain berkontur + jalan berkelok + air animasi |
| `weapon_enhance_aura.gdshader` + `EnhanceAuraFx.tscn` | P0 | `[x] 3` | Glow tempa `+1..+10` siap untuk Phase 5 |
| VFX Combat Phase 3 (`SlashArc`, `Projectile`, `AoERing`, `FloatingDamage`) | P0 | `[★] 4` | Aktif di `PlayerController`, `SkillExecutor`, `MainController` |
| VFX SDD v3.0 (`LootBeam`, `AoETelegraph`, `LevelUpFx`, `EvolutionFx`) | P0 | `[x] 3` | Siap dipakai Phase 4–6 |

---

## Domain 4 — UI 2D, Logo & Ikon (`assets/ui/`)

| Aset | Prioritas | Status | Catatan |
| :--- | :-: | :-: | :--- |
| Logo & Ikon Aplikasi (`starlight_tales_logo.png`, `starlight_tales_icon.png`, `logo_starlight.png`, `res://icon.png`) | P0 | `[★] 4` | Terpasang di `project.godot` & `MainMenu.tscn` |
| 12 Frame UI Figma (`StarlightTales_UI`) | P1 | `[~] 2` | Fallback `StyleBoxFlat` pastel aktif; dipoles Figma di Phase 7 |
| Ikon 45 Skill (21 Job + 6 Ultimate) & 3 Ikon HUD (`assets/ui/icons/skills/*.png`) | P0 | `[★] 4` | **48 ikon 128×128 PNG kustom terpasang di `SkillData`, HUD Hotbar (`HudController`), & `CharacterCreation`** |
| Ikon 2D Lainnya (21 Job emblem, 11-Slot Gear/Costume, Gem/Material, Rarity) | P1 | `[ ] 0` | Disiapkan di Figma / Phase 7 |

---

## Domain 5 — Audio CC0 Asli (`assets/audio/` — 25 BGM + 33 Core SFX + 45 Skill SFX = 103 File)

| Aset | Prioritas | Status | Catatan |
| :--- | :-: | :-: | :--- |
| **25 Track BGM CC0 (`.ogg`/`.mp3`, loop per zona):** `main_menu` (upbeat), `char_create`, 3 Town/Guild, 13 Forest/Meadow/Bioma/Night, 4 Dungeon, `starlight_tower`, & 2 Boss (`ruins_boss`, `world_boss`) | P0 | `[★] 4` | 100% CC0 asli terpasang & terpetakan per zona di `AudioManager.ZONE_BGM_MAP` |
| **33 Core SFX CC0 (`.wav`/`.ogg`):** combat, monster, gerak, sistem, tempa, levelup, evolve, mount, quest, UI | P0 | `[★] 4` | 100% CC0 asli (Kenney + OpenGameArt), `0 missing` di `verify_phase3.gd` & aktif di gameplay |
| **45 Unique Skill SFX (`assets/audio/sfx/skills/<skill_id>.wav`, `-6 dB` mono):** 1 audio khas untuk setiap skill dari seluruh 21 Job + 6 Ultimate Tier 4 | P0 | `[★] 4` | **Terpasang ke `SkillData.sfx_path`, `AudioManager.play_skill_sfx()`, `SkillExecutor`, & preview di `CharacterCreation`** |
| Voice Karakter Cowok/Cewek *(Opsional)* | P2 | `[ ] 0` | Opsional ekspansi Phase 8+ |

---

## Domain 6 — Data Layer & World Scenes (`data/` & `scenes/`)

| Kelompok | Jumlah | Status | Catatan |
| :--- | :-: | :-: | :--- |
| Data `.tres` (`21` Jobs, `45` Skills, `27` Monsters, `4` Universal Pets, `24` Items, **`50` Quests [20 Main / 18 Side / 12 Daily]**, `6` Store, `1` Config) | **178** | `[★] 4` | Lulus 100% `verify_data_layer.gd` (`0 errors`) |
| Scene Map 3D (`6` Zona Utama + `3` Bioma Ekspansi + `3` Instanced Dungeon di `scenes/maps/`) | **12** | `[x] 3` | Terbangun dengan `terrain_road_blend` & `stylized_water` shader |

---

## Domain 7 — Source / Aset Mentah (`C:\Users\ADMIN\Documents\Create Game\Ide Game\` — di luar Git)

| Kelompok Source | Status | Lokasi |
| :--- | :-: | :--- |
| VRoid (`AvatarSample_A/C.vrm`, `Kael/Lyra.vroid`, `Kael.xwear`) | `[x] 3` | Root `Ide Game\` |
| Anime Stylized (`stark.blend/.fbx`, `frieren model.blend/.fbx`) | `[x] 3` | Root `Ide Game\` |
| Vector Logo (`Starlight.svg`) | `[x] 3` | Root `Ide Game\` |
| Audio CC0 Mentah (`audio_raw/` — BGM & SFX Kenney/OGA) | `[x] 3` | `Ide Game\audio_raw\` |
| Pack 3D Mentah Quaternius / KayKit / Fantasy Races / Bestiary / Nature | `[x] 3` | Subfolder `Ide Game\` |
