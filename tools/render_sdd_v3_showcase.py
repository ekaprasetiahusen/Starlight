r"""
render_sdd_v3_showcase.py — Renders a clean 1280x720 showcase of all newly created & upgraded SDD v3.0 assets:
Row 1 (Back/Center): Elf_Male, Orc_Male, player_vanguard_m, player_sage_f, player_starlight_styled (polished chin!)
Row 2 (Front): pet_puglin_t1/t2/t3, wing_starlight, wing_angel, crown_starlight, starlight_stone, starlight_core, 5 gems, training_dummy!
"""
import bpy
import math
import os
from mathutils import Vector

ST_DIR = r"C:\Users\ADMIN\Documents\Create Game\Ide Game\Starlight Tales"
MOD = os.path.join(ST_DIR, "assets", "models")
OUT_PNG = r"C:\Users\ADMIN\.gemini\antigravity\brain\f1836dfd-7f3d-4570-bc1d-fee5e704b983\starlight_tales_sdd_v3_assets_showcase.png"


def place_glb(rel_path, loc, rot_z_deg=0.0, scale_f=1.0):
    full = os.path.join(MOD, rel_path)
    if not os.path.exists(full):
        print("MISSING FOR SHOWCASE:", rel_path)
        return
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=full)
    new_objs = set(bpy.data.objects) - before
    roots = [o for o in new_objs if o.parent is None]
    holder = bpy.data.objects.new(os.path.basename(rel_path), None)
    bpy.context.scene.collection.objects.link(holder)
    for r in roots:
        r.parent = holder
    holder.location = loc
    holder.rotation_euler = (0.0, 0.0, math.radians(rot_z_deg))
    holder.scale = (scale_f, scale_f, scale_f)


if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = 'CYCLES'
    scene.cycles.device = 'CPU'
    scene.cycles.samples = 24
    scene.cycles.use_denoising = True
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 720
    scene.render.image_settings.file_format = 'PNG'
    scene.view_settings.view_transform = 'Standard'

    world = bpy.data.worlds.new("ShowWorld")
    scene.world = world
    bg = world.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = (0.42, 0.68, 0.90, 1.0)
    bg.inputs["Strength"].default_value = 0.85

    # Ground meadow
    bpy.ops.mesh.primitive_plane_add(size=40.0, location=(0, 0, 0))
    gmat = bpy.data.materials.new("GroundMat")
    gmat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.46, 0.72, 0.44, 1.0)
    gmat.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.9
    bpy.context.active_object.data.materials.append(gmat)

    # Lights
    bpy.ops.object.light_add(type='SUN', location=(5, -8, 12))
    sun = bpy.context.active_object
    sun.data.energy = 2.6
    sun.rotation_euler = (math.radians(42), 0, math.radians(22))

    # Back row: 3 Expansion Biomes + Training Dummy
    place_glb("env_biomes/autumn/commontree_autumn_1.glb", (-4.8, 3.6, 0.0), 15, 0.85)
    place_glb("env_biomes/snow/pinetree_snow_1.glb", (0.2, 4.2, 0.0), -10, 0.85)
    place_glb("env_biomes/desert/palmtree_1.glb", (4.8, 3.6, 0.0), 25, 0.85)
    place_glb("env_town/training_dummy.glb", (4.3, 0.4, 0.0), -25, 0.9)

    # Hero Row (5 newly upgraded characters!)
    place_glb("characters/player_elf_m.glb", (-3.1, 0.2, 0.0), 12, 1.0)
    place_glb("characters/player_orc_m.glb", (-1.55, 0.2, 0.0), 6, 1.0)
    place_glb("characters/player_vanguard_m.glb", (0.0, 0.1, 0.0), 0, 1.0)
    place_glb("characters/player_sage_f.glb", (1.45, 0.1, 0.0), -6, 1.0)
    place_glb("characters/player_starlight_styled.glb", (2.95, 0.2, 0.0), -12, 1.0)

    # Front Row: Pet #4 Puglin (T1/T2/T3) + Accessories + Upgrade Items & Gems!
    place_glb("pets/pet_puglin_t1.glb", (-2.65, -1.55, 0.0), 18, 1.0)
    place_glb("pets/pet_puglin_t2.glb", (-1.65, -1.60, 0.0), 12, 0.78)
    place_glb("pets/pet_puglin_t3.glb", (-0.55, -1.65, 0.0), 6, 0.68)

    place_glb("characters/accessories/wing_starlight.glb", (0.85, -1.65, 0.55), 0, 0.85)
    place_glb("characters/accessories/wing_angel.glb", (1.95, -1.65, 0.55), 0, 0.85)
    place_glb("characters/accessories/crown_starlight.glb", (2.85, -1.65, 0.25), 0, 1.35)

    # Front-most tabletop of upgrade stones, core, key, & 5 gems
    items_row = [
        ("items/starlight_stone.glb", -1.9),
        ("items/starlight_core.glb", -1.3),
        ("items/protection_scroll.glb", -0.7),
        ("items/dungeon_key.glb", -0.1),
        ("items/gem_ruby.glb", 0.5),
        ("items/gem_sapphire.glb", 0.95),
        ("items/gem_emerald.glb", 1.4),
        ("items/gem_topaz.glb", 1.85),
        ("items/gem_diamond.glb", 2.3),
    ]
    for rel, ix in items_row:
        place_glb(rel, (ix, -2.85, 0.0), 0, 1.15)

    bpy.ops.object.camera_add(location=(0.1, -7.8, 2.35))
    cam = bpy.context.active_object
    scene.camera = cam
    cam.data.lens = 36.0
    cam.rotation_euler = (Vector((0.1, -0.3, 0.85)) - cam.location).to_track_quat('-Z', 'Y').to_euler()

    scene.render.filepath = OUT_PNG
    bpy.ops.render.render(write_still=True)
    print("RENDERED SHOWCASE:", OUT_PNG)
