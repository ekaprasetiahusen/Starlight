import bpy
import os

ROOT = r"C:\Users\ADMIN\Documents\Create Game\Ide Game\Starlight Tales\assets\models"

# Tuple: (rel_path, min_anims, expect_mount_socket, expect_4_char_sockets)
checks = [
    # Characters (VRoid Chibi + Fantasy Races + Original Low-Poly Chibi + Styled Anime Hero)
    ("characters/player_fighter_m.glb", 7, False, True),
    ("characters/player_mage_f.glb", 7, False, True),
    ("characters/player_elf_m.glb", 7, False, True),
    ("characters/player_elf_f.glb", 7, False, True),
    ("characters/player_orc_m.glb", 7, False, True),
    ("characters/player_orc_f.glb", 7, False, True),
    ("characters/player_vanguard_m.glb", 7, False, True),
    ("characters/player_sage_f.glb", 7, False, True),
    ("characters/player_starlight_styled.glb", 7, False, True),
    ("characters/Rig_Medium_CombatMount.glb", 6, False, False),
    # 6-Slot Modular Accessories
    ("characters/accessories/wing_starlight.glb", 0, False, False),
    ("characters/accessories/wing_angel.glb", 0, False, False),
    ("characters/accessories/cape_royal.glb", 0, False, False),
    ("characters/accessories/crown_starlight.glb", 0, False, False),
    ("characters/accessories/bandana_rogue.glb", 0, False, False),
    # Animated NPCs & Monsters
    ("npcs/Elf_Female.glb", 7, False, True),
    ("npcs/Orc_Male.glb", 7, False, True),
    ("monsters/imp.glb", 4, False, False),
    ("monsters/puglin.glb", 4, False, False),
    ("monsters/slime.glb", 4, False, False),
    ("monsters/dragon.glb", 4, False, False),
    # 4 Universal Pets & Mounts
    ("pets/pet_slime_t2.glb", 3, True, False),
    ("pets/pet_bat_t2.glb", 3, True, False),
    ("pets/pet_dragon_t3.glb", 3, True, False),
    ("pets/pet_puglin_t1.glb", 4, False, False),
    ("pets/pet_puglin_t2.glb", 4, True, False),
    ("pets/pet_puglin_t3.glb", 4, True, False),
    # Upgrade, Gem & Key Items
    ("items/starlight_stone.glb", 0, False, False),
    ("items/starlight_core.glb", 0, False, False),
    ("items/protection_scroll.glb", 0, False, False),
    ("items/dungeon_key.glb", 0, False, False),
    ("items/monster_essence.glb", 0, False, False),
    ("items/gem_ruby.glb", 0, False, False),
    ("items/gem_diamond.glb", 0, False, False),
    # 2017 Fixed Props, Crops & 3 Biomes
    ("env_town/training_dummy.glb", 0, False, False),
    ("env_town/town_bridge.glb", 0, False, False),
    ("env_ruins/animated_chest.glb", 0, False, False),
    ("env_crops/wheat_3.glb", 0, False, False),
    ("env_crops/watermelon_3.glb", 0, False, False),
    ("env_biomes/autumn/commontree_autumn_1.glb", 0, False, False),
    ("env_biomes/snow/pinetree_snow_1.glb", 0, False, False),
    ("env_biomes/desert/palmtree_1.glb", 0, False, False),
]

failures = 0
for rel, min_anims, expect_mount, expect_4sock in checks:
    full = os.path.join(ROOT, rel)
    if not os.path.exists(full):
        print(f"FAIL | MISSING: {rel}")
        failures += 1
        continue
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=full)
    acts = sorted([a.name for a in bpy.data.actions])
    objs = [o.name for o in bpy.data.objects]
    has_mount = any("MountSeatSocket" in n for n in objs)
    has_4sock = all(any(sk in n for n in objs) for sk in ("RightHandSocket", "LeftHandSocket", "HeadAccessorySocket", "BackAccessorySocket"))

    ok = True
    if len(acts) < min_anims:
        ok = False
    if expect_mount and not has_mount:
        ok = False
    if expect_4sock and not has_4sock:
        ok = False
    status = "PASS" if ok else "FAIL"
    if not ok:
        failures += 1
    print(f"{status} | {rel} | Acts({len(acts)}) | Mount:{has_mount} | 4Sock:{has_4sock}")

print(f"\nSUMMARY: {len(checks) - failures}/{len(checks)} PASSED, {failures} FAILED")
if failures > 0:
    raise SystemExit(1)
