import bpy
import os
from mathutils import Vector

ROOT = r"C:\Users\ADMIN\Documents\Create Game\Ide Game\Starlight Tales\assets\models"

# Tuple: (rel_path, min_anims, expect_mount_socket, expect_4_char_sockets, max_dim_range_or_None)
checks = [
    # All 13 Player Characters (12 animations, 4 sockets, normal 1.35m-1.85m height!)
    ("characters/player_fighter_m.glb",        12, False, True, (1.35, 1.65)),
    ("characters/player_rogue_m.glb",          12, False, True, (1.35, 1.65)),
    ("characters/player_mage_m.glb",           12, False, True, (1.35, 1.65)),
    ("characters/player_fighter_f.glb",        12, False, True, (1.35, 1.65)),
    ("characters/player_rogue_f.glb",          12, False, True, (1.35, 1.65)),
    ("characters/player_mage_f.glb",           12, False, True, (1.35, 1.65)),
    ("characters/player_elf_m.glb",            12, False, True, (1.35, 1.68)),
    ("characters/player_elf_f.glb",            12, False, True, (1.35, 1.68)),
    ("characters/player_vanguard_m.glb",       12, False, True, (1.25, 1.65)),
    ("characters/player_sage_f.glb",           12, False, True, (1.25, 1.65)),
    ("characters/player_starlight_styled.glb", 12, False, True, (1.35, 1.65)),
    ("characters/Rig_Medium_CombatMount.glb",   6, False, False, None),
    # 5 Head Accessories (uniform ~0.22-0.55m max dimension)
    ("characters/accessories/hat_cat_ears.glb",    0, False, False, (0.25, 0.55)),
    ("characters/accessories/hat_wizard_star.glb", 0, False, False, (0.30, 0.55)),
    ("characters/accessories/knight_helmet.glb",   0, False, False, (0.30, 0.55)),
    ("characters/accessories/crown_starlight.glb", 0, False, False, (0.25, 0.55)),
    ("characters/accessories/bandana_rogue.glb",   0, False, False, (0.30, 0.65)),
    # 3 Back Accessories (uniform ~0.75-1.30m span/height)
    ("characters/accessories/wing_starlight.glb",  0, False, False, (0.80, 1.35)),
    ("characters/accessories/wing_angel.glb",      0, False, False, (0.80, 1.35)),
    ("characters/accessories/cape_royal.glb",      0, False, False, (0.75, 1.15)),
    # 4 Modular Anime Hairs
    ("characters/hair_spiky.glb",    0, False, False, (0.35, 0.78)),
    ("characters/hair_bob.glb",      0, False, False, (0.35, 0.75)),
    ("characters/hair_ponytail.glb", 0, False, False, (0.35, 0.75)),
    ("characters/hair_long.glb",     0, False, False, (0.35, 0.78)),
    # 6 Human Chibi NPCs (VRoid 2.85-head standard, 91-135 bones, 4 sockets, 3-4 NPC animations)
    ("npcs/npc_guild_master.glb",       3, False, True, (1.35, 1.75)),
    ("npcs/npc_governor.glb",           3, False, True, (1.35, 1.75)),
    ("npcs/npc_blacksmith.glb",         4, False, True, (1.35, 1.75)),
    ("npcs/npc_quest_receptionist.glb", 3, False, True, (1.35, 1.75)),
    ("npcs/npc_potion_merchant.glb",    3, False, True, (1.35, 1.75)),
    ("npcs/npc_forest_guide.glb",       3, False, True, (1.35, 1.75)),
    # 8 Unique Non-Player Chibi NPCs (Anime Mentors + KayKit Chibi Specialists & Swapped-Head Elder)
    ("npcs/npc_arena_captain.glb",      3, False, True, (1.25, 1.80)),
    ("npcs/npc_arcane_elder.glb",       3, False, True, (1.25, 1.85)),
    ("npcs/npc_town_guard.glb",         3, False, True, (1.25, 1.85)),
    ("npcs/npc_dwarf_smith.glb",        4, False, True, (1.25, 1.98)),
    ("npcs/npc_tower_wizard.glb",       3, False, True, (1.25, 1.90)),
    ("npcs/npc_hunter_master.glb",      3, False, True, (1.25, 1.80)),
    ("npcs/npc_relic_trader.glb",       3, False, True, (1.25, 1.80)),
    ("npcs/npc_village_elder.glb",      3, False, True, (1.25, 1.85)),
    # Animated Clothed NPCs (Elf + Orc NPC-only) & Monsters
    ("npcs/Elf_Female.glb", 12, False, True, (1.35, 1.68)),
    ("npcs/Orc_Male.glb",   12, False, True, (1.35, 1.72)),
    ("npcs/Orc_Female.glb", 12, False, True, (1.35, 1.68)),
    # All 12 Chibi Smoothed Monsters
    ("monsters/slime.glb",      4, False, False, (0.65, 1.50)),
    ("monsters/frog.glb",       4, False, False, (0.60, 2.00)),
    ("monsters/rat.glb",        6, False, False, (0.55, 2.40)),
    ("monsters/snake.glb",      5, False, False, (0.75, 1.40)),
    ("monsters/snake_boss.glb", 5, False, False, (1.20, 2.00)),
    ("monsters/spider.glb",     5, False, False, (0.65, 2.60)),
    ("monsters/wasp.glb",       3, False, False, (0.75, 1.80)),
    ("monsters/bat.glb",        5, False, False, (0.70, 1.60)),
    ("monsters/skeleton.glb",   5, False, False, (1.00, 1.70)),
    ("monsters/dragon.glb",     5, False, False, (1.60, 2.80)),
    ("monsters/puglin.glb",     4, False, False, (0.80, 1.60)),
    ("monsters/imp.glb",        4, False, False, (0.90, 1.65)),
    # All 12 Fierce Elite Monster Variants
    ("monsters/slime_crimson.glb",    4, False, False, (0.85, 2.00)),
    ("monsters/frog_venom.glb",       4, False, False, (0.75, 2.40)),
    ("monsters/rat_shadow.glb",       6, False, False, (0.65, 2.80)),
    ("monsters/snake_flame.glb",      5, False, False, (1.00, 1.85)),
    ("monsters/snake_boss_abyss.glb", 5, False, False, (1.50, 2.60)),
    ("monsters/spider_frost.glb",     5, False, False, (0.70, 2.80)),
    ("monsters/wasp_crimson.glb",     3, False, False, (0.90, 2.30)),
    ("monsters/bat_blood.glb",        5, False, False, (0.90, 2.20)),
    ("monsters/skeleton_lord.glb",    5, False, False, (1.35, 2.30)),
    ("monsters/dragon_celestial.glb", 5, False, False, (2.00, 3.60)),
    ("monsters/puglin_berserker.glb", 4, False, False, (1.00, 2.10)),
    ("monsters/imp_overlord.glb",     4, False, False, (1.15, 2.20)),
    # 4 Universal Cute Pet & Mount Families (12 models: Bird, Pegasus, Bat, Dragon)
    ("pets/pet_bird_t1.glb",    4, False, False, (0.50, 1.25)),
    ("pets/pet_bird_t2.glb",    4, True,  False, (1.05, 2.60)),
    ("pets/pet_bird_t3.glb",    4, True,  False, (1.35, 3.60)),
    ("pets/pet_pegasus_t1.glb", 4, False, False, (0.60, 1.35)),
    ("pets/pet_pegasus_t2.glb", 4, True,  False, (1.10, 2.80)),
    ("pets/pet_pegasus_t3.glb", 4, True,  False, (1.40, 3.80)),
    ("pets/pet_bat_t1.glb",     5, False, False, (0.55, 1.40)),
    ("pets/pet_bat_t2.glb",     5, True,  False, (1.00, 2.40)),
    ("pets/pet_bat_t3.glb",     5, True,  False, (1.30, 3.00)),
    ("pets/pet_dragon_t1.glb",  5, False, False, (0.65, 1.60)),
    ("pets/pet_dragon_t2.glb",  5, True,  False, (1.10, 2.60)),
    ("pets/pet_dragon_t3.glb",  5, True,  False, (1.40, 3.20)),
    # 7 Mythic Dragon Weapons (1 per Job weapon class + Dragon Shield)
    ("weapons/weapon_dragon_sword.glb",      0, False, False, (1.80, 2.30)),
    ("weapons/weapon_dragon_shield.glb",     0, False, False, (1.05, 1.50)),
    ("weapons/weapon_dragon_greataxe.glb",   0, False, False, (1.90, 2.40)),
    ("weapons/weapon_dragon_bow.glb",        0, False, False, (1.80, 2.30)),
    ("weapons/weapon_dragon_dagger.glb",     0, False, False, (1.15, 1.60)),
    ("weapons/weapon_dragon_staff.glb",      0, False, False, (2.15, 2.65)),
    ("weapons/weapon_dragon_holy_staff.glb", 0, False, False, (2.15, 2.65)),
    # Normalized Quaternius Weapons (formerly 4.28m-6.59m, now uniform KayKit scale)
    ("weapons/claymore.glb",                 0, False, False, (1.80, 2.60)),
    ("weapons/axe_double.glb",               0, False, False, (1.80, 2.50)),
    ("weapons/bow_golden.glb",               0, False, False, (1.70, 2.30)),
    ("weapons/shield_celtic_golden.glb",     0, False, False, (1.05, 1.55)),
    # Upgrade, Gem & Key Items
    ("items/starlight_stone.glb",    0, False, False, None),
    ("items/starlight_core.glb",     0, False, False, None),
    ("items/protection_scroll.glb",  0, False, False, None),
    ("items/dungeon_key.glb",        0, False, False, None),
    ("items/monster_essence.glb",    0, False, False, None),
    ("items/gem_ruby.glb",           0, False, False, None),
    ("items/gem_diamond.glb",        0, False, False, None),
    # 2017 Fixed Props, Crops & 3 Biomes
    ("env_town/training_dummy.glb",               0, False, False, None),
    ("env_town/town_bridge.glb",                  0, False, False, None),
    ("env_ruins/animated_chest.glb",              0, False, False, None),
    ("env_crops/wheat_3.glb",                     0, False, False, None),
    ("env_crops/watermelon_3.glb",                0, False, False, None),
    ("env_biomes/autumn/commontree_autumn_1.glb", 0, False, False, None),
    ("env_biomes/snow/pinetree_snow_1.glb",       0, False, False, None),
    ("env_biomes/desert/palmtree_1.glb",          0, False, False, None),
]

failures = 0
for rel, min_anims, expect_mount, expect_4sock, dim_rng in checks:
    full = os.path.join(ROOT, rel)
    if not os.path.exists(full):
        print(f"FAIL | MISSING: {rel}")
        failures += 1
        continue
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=full)
    has_arm = any(o.type == 'ARMATURE' for o in bpy.data.objects)
    if has_arm:
        for o in list(bpy.data.objects):
            if o.type == 'MESH' and o.name.startswith("Icosphere") and o.parent is None and len(bpy.data.objects) > 2:
                bpy.data.objects.remove(o, do_unlink=True)
    acts = sorted([a.name for a in bpy.data.actions])
    objs = [o.name for o in bpy.data.objects]
    has_mount = any("MountSeatSocket" in n for n in objs)
    has_4sock = all(any(sk in n for n in objs) for sk in ("RightHandSocket", "LeftHandSocket", "HeadAccessorySocket", "BackAccessorySocket"))

    meshes = [o for o in bpy.data.objects if o.type == 'MESH']
    pts = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
    max_d = 0.0
    if pts:
        dx = max(p.x for p in pts) - min(p.x for p in pts)
        dy = max(p.y for p in pts) - min(p.y for p in pts)
        dz = max(p.z for p in pts) - min(p.z for p in pts)
        max_d = max(dx, dy, dz)

    ok = True
    if len(acts) < min_anims:
        ok = False
    if expect_mount and not has_mount:
        ok = False
    if expect_4sock and not has_4sock:
        ok = False
    if dim_rng and not (dim_rng[0] <= max_d <= dim_rng[1]):
        ok = False
    status = "PASS" if ok else "FAIL"
    if not ok:
        failures += 1
    print(f"{status} | {rel:44s} | Acts({len(acts):2d}) | MaxD:{max_d:.2f}m | Mount:{has_mount} | 4Sock:{has_4sock}")

print(f"\nSUMMARY: {len(checks) - failures}/{len(checks)} PASSED, {failures} FAILED")
if failures > 0:
    raise SystemExit(1)
