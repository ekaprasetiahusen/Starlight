r"""
polish_accessories_and_hairs.py — Normalizes & polishes ALL 8 accessories + 4 modular anime hairs
for Starlight Tales (SDD v3.0):
  - 5 Head Accessories -> uniform 0.38m-0.45m scale, pivot at HeadAccessorySocket (0,0,0), smooth normals
  - 3 Back Accessories -> uniform 0.85m-1.15m span, pivot at BackAccessorySocket (0,0,0), sleek layered anime shapes
  - 4 Modular Hairs -> smooth anime-layered hair caps & locks (replacing old blocky icospheres)
"""
import bpy
import bmesh
import math
import os
from mathutils import Euler, Vector

ST_DIR = r"C:\Users\ADMIN\Documents\Create Game\Ide Game\Starlight Tales"
CHAR_DIR = os.path.join(ST_DIR, "assets", "models", "characters")
ACC_DIR = os.path.join(CHAR_DIR, "accessories")
os.makedirs(ACC_DIR, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name, rgba, metallic=0.1, roughness=0.38, emit=None, emit_str=0.0):
    m = bpy.data.materials.new(name=name)
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = rgba
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    if emit and "Emission Color" in bsdf.inputs:
        bsdf.inputs["Emission Color"].default_value = emit
        bsdf.inputs["Emission Strength"].default_value = emit_str
    return m


def smooth_all():
    for o in bpy.data.objects:
        if o.type == 'MESH':
            for p in o.data.polygons:
                p.use_smooth = True


def apply_all_transforms():
    bpy.ops.object.select_all(action='DESELECT')
    for o in bpy.data.objects:
        if o.type == 'MESH':
            o.select_set(True)
    if bpy.context.selected_objects:
        bpy.context.view_layer.objects.active = bpy.context.selected_objects[0]
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)


def export_glb(path):
    smooth_all()
    apply_all_transforms()
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', export_yup=True, export_materials='EXPORT')
    # Measure exact bounding box
    pts = [o.matrix_world @ Vector(c) for o in bpy.data.objects if o.type == 'MESH' for c in o.bound_box]
    dx = max(p.x for p in pts) - min(p.x for p in pts)
    dy = max(p.y for p in pts) - min(p.y for p in pts)
    dz = max(p.z for p in pts) - min(p.z for p in pts)
    print(f"POLISHED: {os.path.basename(path):24s} | Size: {dx:.2f} x {dy:.2f} x {dz:.2f} m")


def add_tapered_blade(name, length, width, thickness, mat, loc=(0, 0, 0), rot_deg=(0, 0, 0), curve_z=0.0, mirror_x=False):
    """Creates a smooth sculpted anime feather / crystal wing blade / hair lock with exact X-mirroring support."""
    bm = bmesh.new()
    segs = 8
    rings = []
    for i in range(segs + 1):
        t = i / segs
        w = width * math.sin(t * math.pi) ** 0.72 * (1.0 - 0.15 * t) + 0.003
        th = thickness * (1.0 - 0.78 * t) + 0.002
        x = t * length
        z = curve_z * (t ** 1.6)
        v0 = bm.verts.new((x, -w * 0.5, z))
        v1 = bm.verts.new((x, 0.0, z + th * 0.5))
        v2 = bm.verts.new((x, w * 0.5, z))
        v3 = bm.verts.new((x, 0.0, z - th * 0.5))
        rings.append((v0, v1, v2, v3))
    for i in range(segs):
        a = rings[i]
        b = rings[i + 1]
        for k in range(4):
            k2 = (k + 1) % 4
            bm.faces.new((a[k], b[k], b[k2], a[k2]))
    # Rotate in local space FIRST, then mirror X cleanly so left & right wings are 100% mathematically symmetric!
    rmat = Euler(tuple(math.radians(a) for a in rot_deg), 'XYZ').to_matrix()
    for v in bm.verts:
        co = rmat @ v.co
        if mirror_x:
            co.x = -co.x
        v.co = co + Vector((-loc[0] if mirror_x else loc[0], loc[1], loc[2]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    obj = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(obj)
    obj.data.materials.append(mat)
    return obj


# --- 5 HEAD ACCESSORIES (uniform 0.38m - 0.45m scale, pivot at HeadAccessorySocket = top of head) ---

def build_hat_cat_ears():
    clear_scene()
    m_band = make_mat("CatBand_Velvet", (0.24, 0.20, 0.34, 1.0), 0.1, 0.42)
    m_fur  = make_mat("CatEar_Fur",     (0.32, 0.26, 0.42, 1.0), 0.05, 0.55)
    m_pink = make_mat("CatEar_Pink",    (1.00, 0.62, 0.76, 1.0), 0.0, 0.45, (1.0, 0.62, 0.76, 1.0), 0.15)
    m_bell = make_mat("CatEar_Gold",    (1.00, 0.82, 0.28, 1.0), 0.82, 0.22)

    # Smooth curved headband arch
    bpy.ops.mesh.primitive_torus_add(major_segments=36, minor_segments=12, major_radius=0.19, minor_radius=0.018, location=(0, 0, -0.06), rotation=(math.radians(90), 0, 0))
    band = bpy.context.active_object
    band.data.materials.append(m_band)
    # Trim lower half of headband so it hugs the top of the head cleanly
    bm = bmesh.new(); bm.from_mesh(band.data)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.calc_center_median().z < -0.04], context='FACES')
    bm.to_mesh(band.data); bm.free()

    for sign in (-1, 1):
        bpy.ops.mesh.primitive_cone_add(vertices=20, radius1=0.072, radius2=0.008, depth=0.175, location=(sign * 0.125, -0.01, 0.14), rotation=(math.radians(-6), math.radians(-sign * 20), 0))
        ear = bpy.context.active_object
        ear.scale = (1.0, 0.52, 1.0)
        ear.data.materials.append(m_fur)

        bpy.ops.mesh.primitive_cone_add(vertices=16, radius1=0.046, radius2=0.005, depth=0.125, location=(sign * 0.122, -0.028, 0.132), rotation=(math.radians(-6), math.radians(-sign * 20), 0))
        inn = bpy.context.active_object
        inn.scale = (1.0, 0.36, 1.0)
        inn.data.materials.append(m_pink)

    bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=12, radius=0.022, location=(0.14, -0.045, 0.085))
    bpy.context.active_object.data.materials.append(m_bell)
    export_glb(os.path.join(ACC_DIR, "hat_cat_ears.glb"))


def build_hat_wizard_star():
    clear_scene()
    m_hat  = make_mat("WizHat_Royal", (0.24, 0.36, 0.82, 1.0), 0.10, 0.45)
    m_band = make_mat("WizHat_Gold",  (1.00, 0.80, 0.24, 1.0), 0.80, 0.22, (1.0, 0.80, 0.24, 1.0), 0.35)
    m_star = make_mat("WizHat_Star",  (0.45, 0.92, 1.00, 1.0), 0.10, 0.15, (0.45, 0.92, 1.00, 1.0), 1.8)

    # Wide ruffled brim (~0.44m)
    bpy.ops.mesh.primitive_cylinder_add(vertices=36, radius=0.22, depth=0.022, location=(0, 0, 0.01))
    brim = bpy.context.active_object
    brim.data.materials.append(m_hat)
    # Sculpted curved witch/wizard cone (bent tip backward +Y)
    bm = bmesh.new()
    rings = []
    segs = 10
    for i in range(segs + 1):
        t = i / segs
        rad = 0.145 * ((1.0 - t) ** 1.15) + 0.005
        z = 0.015 + t * 0.38
        y_bend = (t ** 2.1) * 0.11
        ring = []
        for k in range(28):
            a = k * math.tau / 28
            ring.append(bm.verts.new((math.cos(a) * rad, math.sin(a) * rad + y_bend, z)))
        rings.append(ring)
    for i in range(segs):
        for k in range(28):
            k2 = (k + 1) % 28
            bm.faces.new((rings[i][k], rings[i][k2], rings[i + 1][k2], rings[i + 1][k]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new("WizCone"); bm.to_mesh(me); bm.free()
    cone = bpy.data.objects.new("WizCone", me)
    bpy.context.scene.collection.objects.link(cone)
    cone.data.materials.append(m_hat)

    # Golden hat band & star crystal charm on tip
    bpy.ops.mesh.primitive_torus_add(major_segments=32, minor_segments=12, major_radius=0.145, minor_radius=0.020, location=(0, 0.005, 0.036))
    bpy.context.active_object.data.materials.append(m_band)
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=0.034, location=(0, 0.115, 0.395))
    bpy.context.active_object.data.materials.append(m_star)
    export_glb(os.path.join(ACC_DIR, "hat_wizard_star.glb"))


def normalize_knight_helmet():
    """Builds a sleek, solid, smooth Anime Paladin Knight Helmet (~0.42m) centered cleanly on HeadAccessorySocket."""
    path = os.path.join(ACC_DIR, "knight_helmet.glb")
    clear_scene()
    m_steel = make_mat("Helm_Steel", (0.76, 0.80, 0.88, 1.0), 0.82, 0.24)
    m_gold  = make_mat("Helm_Gold",  (1.00, 0.80, 0.24, 1.0), 0.86, 0.20)
    m_plume = make_mat("Helm_Plume", (0.86, 0.18, 0.28, 1.0), 0.08, 0.45)

    # Smooth closed dome cap sitting neatly on top of anime head
    bpy.ops.mesh.primitive_uv_sphere_add(segments=32, ring_count=18, radius=0.195, location=(0, 0.01, -0.02))
    dome = bpy.context.active_object
    dome.scale = (1.02, 1.06, 0.92)
    bm = bmesh.new(); bm.from_mesh(dome.data)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.calc_center_median().z < -0.09], context='FACES')
    bm.to_mesh(dome.data); bm.free()
    dome.data.materials.append(m_steel)

    # Golden brow band & royal crest ridge
    bpy.ops.mesh.primitive_torus_add(major_segments=36, minor_segments=12, major_radius=0.195, minor_radius=0.020, location=(0, 0.01, -0.04))
    bpy.context.active_object.data.materials.append(m_gold)

    # Sculpted curved crimson plume flowing backward (+Y)
    for i, (dz, dy, ln, wd) in enumerate([(0.16, -0.02, 0.28, 0.068), (0.13, 0.02, 0.26, 0.062), (0.09, 0.05, 0.22, 0.052)]):
        add_tapered_blade(f"Plume_{i}", ln, wd, 0.036, m_plume, loc=(0, dy, dz), rot_deg=(0, 26 + i * 16, 90), curve_z=-0.06)

    # Twin small golden wing-ears on helmet sides (keeps total width cleanly <= 0.46m!)
    for mir in (False, True):
        add_tapered_blade(f"HelmWing_{mir}", 0.095, 0.048, 0.015, m_gold, loc=(0.175, 0.0, 0.02), rot_deg=(0, -36, 24), curve_z=0.02, mirror_x=mir)

    export_glb(path)


def build_crown_starlight():
    clear_scene()
    m_gold = make_mat("Crown_Gold", (1.00, 0.80, 0.22, 1.0), 0.86, 0.18, (1.0, 0.80, 0.25, 1.0), 0.22)
    m_gem  = make_mat("Crown_Cyan", (0.28, 0.88, 1.00, 1.0), 0.10, 0.10, (0.30, 0.90, 1.0, 1.0), 2.0)
    m_velv = make_mat("Crown_Velv", (0.68, 0.14, 0.26, 1.0), 0.05, 0.55)

    # Circlet (~0.38m diameter so it fits chibi heads cleanly without looking tiny!)
    bpy.ops.mesh.primitive_torus_add(major_segments=40, minor_segments=14, major_radius=0.175, minor_radius=0.026, location=(0, 0, 0.02))
    bpy.context.active_object.data.materials.append(m_gold)
    bpy.ops.mesh.primitive_cylinder_add(vertices=32, radius=0.165, depth=0.07, location=(0, 0, 0.055))
    bpy.context.active_object.data.materials.append(m_velv)

    for i in range(8):
        a = i * (math.tau / 8.0)
        h_spire = 0.18 if (i % 2 == 0) else 0.12
        bpy.ops.mesh.primitive_cone_add(vertices=12, radius1=0.036, radius2=0.006, depth=h_spire, location=(math.cos(a) * 0.172, math.sin(a) * 0.172, 0.03 + h_spire * 0.5))
        bpy.context.active_object.data.materials.append(m_gold)
        if i % 2 == 0:
            bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, radius=0.018, location=(math.cos(a) * 0.172, math.sin(a) * 0.172, 0.035 + h_spire))
            bpy.context.active_object.data.materials.append(m_gem)

    # Front central starlight jewel
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=0.040, location=(0, -0.185, 0.075))
    bpy.context.active_object.data.materials.append(m_gem)
    export_glb(os.path.join(ACC_DIR, "crown_starlight.glb"))


def build_bandana_rogue():
    clear_scene()
    m_band = make_mat("Bandana_Crimson", (0.76, 0.15, 0.24, 1.0), 0.05, 0.50)
    m_gold = make_mat("Bandana_Emblem",  (0.98, 0.80, 0.26, 1.0), 0.82, 0.22)
    m_gem  = make_mat("Bandana_Gem",     (0.32, 0.90, 1.00, 1.0), 0.10, 0.12, (0.32, 0.90, 1.0, 1.0), 1.6)

    # Snug forehead bandana (~0.40m wide, sits right around forehead below HeadAccessorySocket)
    bpy.ops.mesh.primitive_torus_add(major_segments=40, minor_segments=14, major_radius=0.195, minor_radius=0.028, location=(0, 0, -0.06))
    band = bpy.context.active_object
    band.scale = (1.0, 1.02, 1.45)
    band.data.materials.append(m_band)

    # Sculpted forehead plate + starlight gem
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0, -0.215, -0.055))
    pl = bpy.context.active_object
    pl.scale = (0.14, 0.024, 0.065)
    mod = pl.modifiers.new("Bev", 'BEVEL'); mod.width = 0.008; mod.segments = 3
    bpy.context.view_layer.objects.active = pl; bpy.ops.object.modifier_apply(modifier="Bev")
    pl.data.materials.append(m_gold)

    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=0.022, location=(0, -0.228, -0.055))
    bpy.context.active_object.data.materials.append(m_gem)

    # Knot + twin flowing smooth silk ribbons trailing behind (+Y)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=12, radius=0.036, location=(0, 0.21, -0.065))
    bpy.context.active_object.data.materials.append(m_band)
    for sign in (-1, 1):
        add_tapered_blade(f"Ribbon_{sign}", 0.26, 0.055, 0.014, m_band, loc=(sign * 0.015, 0.21, -0.068), rot_deg=(0, 28, 90 - sign * 24), curve_z=-0.06)

    export_glb(os.path.join(ACC_DIR, "bandana_rogue.glb"))


# --- 3 BACK ACCESSORIES (uniform 0.85m - 1.15m span, pivot at BackAccessorySocket = upper back) ---

def build_wing_starlight():
    clear_scene()
    m_crys = make_mat("StarWing_Crystal", (0.30, 0.86, 1.00, 1.0), 0.15, 0.14, (0.32, 0.88, 1.0, 1.0), 1.65)
    m_gold = make_mat("StarWing_Gold",    (1.00, 0.82, 0.26, 1.0), 0.82, 0.20, (1.0, 0.82, 0.28, 1.0), 0.55)
    m_core = make_mat("StarWing_Core",    (0.85, 0.96, 1.00, 1.0), 0.10, 0.10, (0.70, 0.94, 1.0, 1.0), 2.4)

    # Central starlight crest + ring
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=3, radius=0.068, location=(0, 0.04, 0.02))
    bpy.context.active_object.data.materials.append(m_core)
    bpy.ops.mesh.primitive_torus_add(major_segments=32, minor_segments=12, major_radius=0.11, minor_radius=0.014, location=(0, 0.04, 0.02), rotation=(math.radians(90), 0, 0))
    bpy.context.active_object.data.materials.append(m_gold)

    # 4 sleek arched crystal wing-blades per side (~1.12m total span, 100% exact X-mirror!)
    blade_specs = [
        (0.54, 0.14, 0.032, 26, 0.08, 0.12, m_crys),
        (0.58, 0.12, 0.028, 10, 0.05, 0.04, m_gold),
        (0.46, 0.11, 0.025, -8, 0.03, -0.04, m_crys),
        (0.36, 0.09, 0.022, -26, -0.02, -0.10, m_crys),
    ]
    for mir in (False, True):
        for idx, (ln, wd, th, pitch, curv, dz, mat) in enumerate(blade_specs):
            add_tapered_blade(f"StarBlade_{int(mir)}_{idx}", ln, wd, th, mat, loc=(0.06, 0.05, dz), rot_deg=(12, -pitch, 16), curve_z=curv, mirror_x=mir)
    export_glb(os.path.join(ACC_DIR, "wing_starlight.glb"))


def build_wing_angel():
    clear_scene()
    m_feath = make_mat("AngelWing_Snow",  (0.98, 0.98, 1.00, 1.0), 0.0, 0.36, (0.94, 0.97, 1.0, 1.0), 0.28)
    m_inner = make_mat("AngelWing_Cream", (0.96, 0.94, 0.88, 1.0), 0.0, 0.42)
    m_gold  = make_mat("AngelWing_Gold",  (1.00, 0.82, 0.30, 1.0), 0.80, 0.22)

    # Sweeping arched feathered wings (~1.14m span, 100% exact X-mirror!)
    for mir in (False, True):
        add_tapered_blade(f"WingRib_{int(mir)}", 0.44, 0.048, 0.032, m_gold, loc=(0.04, 0.04, 0.08), rot_deg=(10, -28, 22), curve_z=0.06, mirror_x=mir)
        for i in range(6):
            t = i / 5.0
            ln = 0.56 - t * 0.18
            wd = 0.115 - t * 0.02
            ang = 24 - i * 13
            dz = 0.16 - i * 0.068
            dx = 0.08 + (1.0 - t) * 0.05
            add_tapered_blade(f"PrimF_{int(mir)}_{i}", ln, wd, 0.022, m_feath, loc=(dx, 0.06 + i * 0.008, dz), rot_deg=(14, -ang, 20), curve_z=-0.05, mirror_x=mir)
        for i in range(4):
            t = i / 3.0
            ln = 0.34 - t * 0.08
            ang = 18 - i * 14
            dz = 0.13 - i * 0.065
            add_tapered_blade(f"CovF_{int(mir)}_{i}", ln, 0.095, 0.024, m_inner, loc=(0.07, 0.09, dz), rot_deg=(18, -ang, 18), curve_z=-0.03, mirror_x=mir)
    export_glb(os.path.join(ACC_DIR, "wing_angel.glb"))


def build_cape_royal():
    clear_scene()
    m_cape = make_mat("RoyalCape_Navy", (0.14, 0.26, 0.64, 1.0), 0.08, 0.48)
    m_gold = make_mat("RoyalCape_Gold", (1.00, 0.80, 0.24, 1.0), 0.82, 0.20)
    m_ruby = make_mat("RoyalCape_Ruby", (0.90, 0.16, 0.26, 1.0), 0.15, 0.15, (0.9, 0.16, 0.26, 1.0), 0.6)

    # Sculpted pleated flowing cape (~0.56m wide at hem, ~0.88m tall from BackAccessorySocket)
    bm = bmesh.new()
    cols, rows = 14, 10
    grid = []
    for r in range(rows + 1):
        v = r / rows
        z = 0.05 - v * 0.88
        half_w = 0.17 + v * 0.13
        y_base = 0.03 + v * 0.22 + 0.04 * math.sin(v * math.pi)
        row = []
        for c in range(cols + 1):
            u = (c / cols) * 2.0 - 1.0  # -1..1
            x = u * half_w
            # Soft vertical cloak pleats + curved wrap around shoulders
            pleat = 0.022 * v * math.sin(u * math.pi * 3.0)
            wrap = -0.055 * (1.0 - u * u)
            row.append(bm.verts.new((x, y_base + pleat + wrap, z)))
        grid.append(row)
    for r in range(rows):
        for c in range(cols):
            f = bm.faces.new((grid[r][c], grid[r][c + 1], grid[r + 1][c + 1], grid[r + 1][c]))
            f.material_index = 1 if r >= rows - 1 else 0
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new("RoyalCapeMesh"); bm.to_mesh(me); bm.free()
    cape = bpy.data.objects.new("RoyalCape", me)
    bpy.context.scene.collection.objects.link(cape)
    cape.data.materials.append(m_cape)
    cape.data.materials.append(m_gold)
    sol = cape.modifiers.new("Thick", 'SOLIDIFY'); sol.thickness = 0.016
    bpy.context.view_layer.objects.active = cape; bpy.ops.object.modifier_apply(modifier="Thick")

    # Golden collar + twin ruby clasps
    bpy.ops.mesh.primitive_torus_add(major_segments=32, minor_segments=12, major_radius=0.14, minor_radius=0.024, location=(0, -0.01, 0.06))
    bpy.context.active_object.data.materials.append(m_gold)
    for sign in (-1, 1):
        bpy.ops.mesh.primitive_uv_sphere_add(segments=14, ring_count=10, radius=0.028, location=(sign * 0.12, -0.07, 0.055))
        bpy.context.active_object.data.materials.append(m_ruby)
    export_glb(os.path.join(ACC_DIR, "cape_royal.glb"))


# --- 4 MODULAR ANIME HAIRS (smooth sculpted dome + tapered locks, ~0.42-0.46m head scale) ---

def _add_anime_hair_cap(mat):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=28, ring_count=18, radius=0.21, location=(0, 0.01, -0.05))
    cap = bpy.context.active_object
    cap.scale = (1.02, 1.06, 0.96)
    bm = bmesh.new(); bm.from_mesh(cap.data)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.calc_center_median().z < -0.10 and f.calc_center_median().y < -0.03], context='FACES')
    bm.to_mesh(cap.data); bm.free()
    cap.data.materials.append(mat)
    return cap


def build_4_anime_hairs():
    # 1. hair_spiky.glb (dynamic anime shonen spikes + bangs)
    clear_scene()
    m = make_mat("Hair_Spiky", (0.28, 0.56, 0.92, 1.0), 0.05, 0.36)
    _add_anime_hair_cap(m)
    # Layered crown & back spikes
    for i in range(9):
        a = -110 + i * 27.5
        rad = math.radians(a)
        add_tapered_blade(f"Spk_{i}", 0.24, 0.085, 0.048, m, loc=(math.sin(rad) * 0.12, math.cos(rad) * 0.10, 0.06), rot_deg=(0, -32, 90 - a), curve_z=-0.04)
    # Front bangs
    for i, bx in enumerate([-0.10, -0.04, 0.03, 0.10]):
        add_tapered_blade(f"Bang_{i}", 0.20, 0.065, 0.032, m, loc=(bx, -0.15, 0.02), rot_deg=(0, 76, -90 + bx * 90), curve_z=-0.03)
    export_glb(os.path.join(CHAR_DIR, "hair_spiky.glb"))

    # 2. hair_bob.glb (smooth anime bob with curved side locks & wispy bangs)
    clear_scene()
    m = make_mat("Hair_Bob", (0.36, 0.26, 0.32, 1.0), 0.05, 0.36)
    _add_anime_hair_cap(m)
    for i in range(12):
        a = math.radians(-165 + i * 30)
        add_tapered_blade(f"BobLock_{i}", 0.28, 0.10, 0.042, m, loc=(math.sin(a) * 0.19, math.cos(a) * 0.18, -0.02), rot_deg=(0, 82, 90 - math.degrees(a)), curve_z=0.05)
    for i, bx in enumerate([-0.09, -0.03, 0.03, 0.09]):
        add_tapered_blade(f"BobBang_{i}", 0.16, 0.058, 0.028, m, loc=(bx, -0.16, 0.01), rot_deg=(0, 80, -90), curve_z=-0.02)
    export_glb(os.path.join(CHAR_DIR, "hair_bob.glb"))

    # 3. hair_ponytail.glb (sleek high ponytail with golden ribbon tie)
    clear_scene()
    m = make_mat("Hair_Ponytail", (0.92, 0.72, 0.34, 1.0), 0.05, 0.34)
    m_tie = make_mat("Hair_TieGold", (0.98, 0.32, 0.44, 1.0), 0.15, 0.35)
    _add_anime_hair_cap(m)
    bpy.ops.mesh.primitive_torus_add(major_segments=24, minor_segments=10, major_radius=0.052, minor_radius=0.018, location=(0, 0.20, 0.04), rotation=(math.radians(65), 0, 0))
    bpy.context.active_object.data.materials.append(m_tie)
    for i, off in enumerate([-0.04, 0.0, 0.04]):
        add_tapered_blade(f"Pony_{i}", 0.42, 0.11, 0.055, m, loc=(off, 0.21, 0.04), rot_deg=(0, 58, 90 - off * 180), curve_z=-0.12)
    for i, bx in enumerate([-0.09, -0.03, 0.03, 0.09]):
        add_tapered_blade(f"PonyBang_{i}", 0.18, 0.06, 0.028, m, loc=(bx, -0.16, 0.01), rot_deg=(0, 78, -90), curve_z=-0.02)
    export_glb(os.path.join(CHAR_DIR, "hair_ponytail.glb"))

    # 4. hair_long.glb (flowing layered long anime hair down to mid-back)
    clear_scene()
    m = make_mat("Hair_Long", (0.86, 0.88, 0.98, 1.0), 0.05, 0.32)
    _add_anime_hair_cap(m)
    for i in range(10):
        a = math.radians(-115 + i * 25.5)
        add_tapered_blade(f"LongStr_{i}", 0.48, 0.11, 0.042, m, loc=(math.sin(a) * 0.185, math.cos(a) * 0.185, -0.02), rot_deg=(0, 82, 90 - math.degrees(a)), curve_z=-0.04)
    for i, bx in enumerate([-0.10, -0.04, 0.04, 0.10]):
        add_tapered_blade(f"LongBang_{i}", 0.20, 0.062, 0.028, m, loc=(bx, -0.16, 0.01), rot_deg=(0, 78, -90), curve_z=-0.02)
    export_glb(os.path.join(CHAR_DIR, "hair_long.glb"))


if __name__ == "__main__":
    print("=== POLISHING 5 HEAD ACCESSORIES ===")
    build_hat_cat_ears()
    build_hat_wizard_star()
    normalize_knight_helmet()
    build_crown_starlight()
    build_bandana_rogue()
    print("=== POLISHING 3 BACK ACCESSORIES ===")
    build_wing_starlight()
    build_wing_angel()
    build_cape_royal()
    print("=== POLISHING 4 MODULAR ANIME HAIRS ===")
    build_4_anime_hairs()
    print("ALL 12 ACCESSORIES & HAIRS NORMALIZED & POLISHED!")
