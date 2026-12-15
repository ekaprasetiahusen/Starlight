import bpy
import os

ROOT = r"C:\Users\ADMIN\Documents\Create Game\Ide Game\Starlight Tales\assets\models"

checks = [
    ("characters/Rig_Medium_CombatMount.glb", True, False),
    ("npcs/Elf_Female.glb", True, False),
    ("npcs/Orc_Male.glb", True, False),
    ("monsters/imp.glb", True, False),
    ("monsters/puglin.glb", True, False),
    ("monsters/slime.glb", True, False),
    ("monsters/dragon.glb", True, False),
    ("monsters/snake_boss.glb", True, False),
    ("pets/pet_slime_t1.glb", True, False),
    ("pets/pet_slime_t2.glb", True, True),
    ("pets/pet_slime_t3.glb", True, True),
    ("pets/pet_bat_t2.glb", True, True),
    ("pets/pet_bat_t3.glb", True, True),
    ("pets/pet_dragon_t2.glb", True, True),
    ("pets/pet_dragon_t3.glb", True, True),
    ("weapons/ice_staff.glb", False, False),
    ("weapons/staff_holy.glb", False, False),
    ("items/pet_egg.glb", False, False),
    ("items/gold_coin.glb", False, False),
    ("characters/hair_spiky.glb", False, False),
    ("characters/accessories/hat_wizard_star.glb", False, False),
]

failures = 0
for rel, expect_anim, expect_mount in checks:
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
    mats = []
    for m in bpy.data.materials[:2]:
        bsdf = m.node_tree.nodes.get("Principled BSDF") if m.node_tree else None
        rgb = tuple(round(c, 2) for c in bsdf.inputs["Base Color"].default_value[:3]) if bsdf else None
        mats.append(f"{m.name}:{rgb}")

    ok = True
    if expect_anim and len(acts) == 0:
        ok = False
    if expect_mount and not has_mount:
        ok = False
    status = "PASS" if ok else "FAIL"
    if not ok:
        failures += 1
    print(f"{status} | {rel} | Acts({len(acts)}):{acts[:6]} | MountSocket:{has_mount} | Mats:{mats}")

print(f"\nSUMMARY: {len(checks) - failures}/{len(checks)} PASSED, {failures} FAILED")
