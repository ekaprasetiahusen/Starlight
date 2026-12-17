r"""
polish_sunnyharbor_town.py — Upgrades all 49 env_town/ models for Starlight Tales:
  1. Smooth cozy Chibi geometry (weld doubles, architectural bevels + weighted normals,
     and smooth creased subdivision on rounded props like barrels, wells, dummies, targets).
  2. Bright fairytale pastel "SunnyHarbor" color palette (warm cream plaster, sky-blue &
     coral-terracotta roofs, honey timber, bright limestone, gleaming gold, crystal water).
  3. Fixes town_bridge.glb proportions into a charming walkable arched bridge.
  4. Normalizes all 49 assets from miniature RTS scale (1.3-2.9m) to true Chibi RPG
     world scale matching our 1.50m Chibi Heroes (grounded at Z=0, XY centered).
"""
import bpy
import bmesh
import math
import os
import shutil
from mathutils import Vector

TOWN_DIR = r"C:\Users\ADMIN\Documents\Create Game\Ide Game\Starlight Tales\assets\models\env_town"
BACKUP_DIR = r"C:\Users\ADMIN\.gemini\antigravity\brain\c8ebae8f-a587-4490-8603-fb2dfc257ab9\scratch\env_town_before"

# Backup originals once (never overwrite true originals on reruns)
os.makedirs(BACKUP_DIR, exist_ok=True)
if len([f for f in os.listdir(BACKUP_DIR) if f.endswith((".glb", ".gltf"))]) == 0:
    for fn in os.listdir(TOWN_DIR):
        if fn.endswith((".glb", ".gltf")):
            shutil.copy2(os.path.join(TOWN_DIR, fn), os.path.join(BACKUP_DIR, fn))
    print("Backed up all 49 original env_town models to scratch/env_town_before/")

# Starlight Tales Cozy Pastel Chibi Palette (RGBA, metallic, roughness)
PALETTE = {
    "Walls":        ((0.96, 0.91, 0.80, 1.0), 0.00, 0.72),
    "White":        ((0.97, 0.97, 0.99, 1.0), 0.00, 0.62),
    "Main":         ((0.88, 0.30, 0.25, 1.0), 0.04, 0.56),  # Terracotta-coral (overridden to Azure on harbor landmarks)
    "Stone_Light":  ((0.84, 0.83, 0.80, 1.0), 0.00, 0.65),
    "Stone":        ((0.60, 0.65, 0.72, 1.0), 0.00, 0.68),
    "LightRock":    ((0.78, 0.80, 0.84, 1.0), 0.00, 0.65),
    "Wood_Light":   ((0.80, 0.57, 0.32, 1.0), 0.00, 0.58),
    "LightWood":    ((0.78, 0.55, 0.30, 1.0), 0.00, 0.58),
    "Wood":         ((0.56, 0.36, 0.19, 1.0), 0.00, 0.62),
    "DarkWood":     ((0.36, 0.22, 0.12, 1.0), 0.00, 0.64),
    "Gold":         ((1.00, 0.82, 0.28, 1.0), 0.76, 0.24),
    "Metal_Light":  ((0.78, 0.82, 0.88, 1.0), 0.72, 0.28),
    "Green":        ((0.32, 0.76, 0.32, 1.0), 0.00, 0.66),
    "Red":          ((0.92, 0.26, 0.28, 1.0), 0.00, 0.56),
    "Celing":       ((0.90, 0.28, 0.26, 1.0), 0.00, 0.56),
    "Yellow":       ((0.99, 0.84, 0.26, 1.0), 0.00, 0.52),
    "Banner":       ((0.26, 0.64, 0.98, 1.0), 0.00, 0.56),
    "Water":        ((0.22, 0.78, 0.98, 1.0), 0.05, 0.12),
    "Dirt":         ((0.52, 0.38, 0.24, 1.0), 0.00, 0.78),
    "Fabric":       ((0.93, 0.84, 0.66, 1.0), 0.00, 0.72),
    "Leather":      ((0.78, 0.50, 0.24, 1.0), 0.00, 0.60),
    "Material.006": ((0.80, 0.66, 0.44, 1.0), 0.00, 0.70),  # Bridge ropes
}

# Landmarks that get iconic SunnyHarbor Azure-Blue roofs/accents on their "Main" material
AZURE_LANDMARKS = (
    "TownCenter", "Archery_SecondAge", "Barracks_SecondAge_Level3",
    "Port_", "Temple_", "Wonder_", "Houses_SecondAge_1"
)

# Round/organic props that get smooth creased Subsurf(2) for plush chibi smoothness
SUBSURF_PROPS = (
    "Barrel.gltf", "town_well.glb", "training_dummy.glb",
    "archery_target.glb", "archery_target_arrows.glb", "town_banner_2017.glb"
)

# Cozy Chibi RPG target max dimension (meters) matched to our 1.50m Chibi Hero!
def target_max_dim(fn):
    low = fn.lower()
    if fn == "Barrel.gltf":              return 0.95
    if fn == "Crate.gltf":               return 0.90
    if fn == "Crate_Stack1.gltf":        return 1.45
    if fn == "training_dummy.glb":       return 1.65
    if "archery_target" in low:          return 1.55
    if fn == "town_well.glb":            return 2.35
    if fn == "town_bridge.glb":          return 5.20
    if fn == "town_banner_2017.glb":     return 2.65
    if low.startswith("dock_"):          return 4.80
    if low.startswith("watchtower_"):    return 5.80
    if low.startswith("wall_"):          return 4.60
    if low.startswith("walltowers_"):    return 5.80
    if low.startswith("windmill_"):      return 8.60
    if low.startswith("temple_"):        return 9.20
    if low.startswith("wonder_"):        return 10.20
    if low.startswith("storage_"):       return 5.40
    if low.startswith("farm_"):          return 6.20
    if low.startswith("port_"):          return 7.80 if "level1" in low else 9.20
    if low.startswith("houses_"):        return 5.20 if "firstage" in low else 5.80
    if low.startswith("market_"):
        if "level3" in low: return 7.60
        if "level2" in low: return 6.60
        return 5.60
    if low.startswith("archery_"):
        if "level3" in low: return 8.40
        if "level2" in low: return 7.40
        return 6.40
    if low.startswith("barracks_"):
        if "level3" in low: return 9.60
        if "level2" in low: return 8.40
        return 7.20
    if low.startswith("towncenter_"):
        if "level3" in low: return 9.40
        if "level2" in low: return 8.40
        return 7.40
    return 5.50


def upgrade_materials(fn):
    use_azure = any(fn.startswith(p) for p in AZURE_LANDMARKS)
    for m in bpy.data.materials:
        if not m.use_nodes:
            continue
        bsdf = m.node_tree.nodes.get("Principled BSDF")
        if not bsdf:
            continue
        base_key = m.name.split(".")[0] if m.name not in PALETTE else m.name
        if base_key in PALETTE:
            rgba, metal, rough = PALETTE[base_key]
            if base_key == "Main" and use_azure:
                rgba = (0.24, 0.58, 0.96, 1.0)
            bsdf.inputs["Base Color"].default_value = rgba
            bsdf.inputs["Metallic"].default_value = metal
            bsdf.inputs["Roughness"].default_value = rough
            if base_key == "Water" and "Specular IOR Level" in bsdf.inputs:
                bsdf.inputs["Specular IOR Level"].default_value = 0.85
        else:
            # Safety fallback: gently brighten any unexpected dark material
            c = bsdf.inputs["Base Color"].default_value
            bsdf.inputs["Base Color"].default_value = (
                min(0.95, c[0] * 1.4 + 0.14),
                min(0.95, c[1] * 1.4 + 0.14),
                min(0.95, c[2] * 1.4 + 0.14),
                1.0
            )
            bsdf.inputs["Roughness"].default_value = 0.62


def build_cozy_chibi_bridge(dst_path):
    """Builds a charming cozy arched Chibi wooden-and-stone footbridge with rounded railings & starlight lanterns."""
    bpy.ops.wm.read_factory_settings(use_empty=True)

    def mk_mat(name, rgba, metal=0.0, rough=0.60, emit=None, emit_s=0.0):
        m = bpy.data.materials.new(name)
        b = m.node_tree.nodes.get("Principled BSDF")
        b.inputs["Base Color"].default_value = rgba
        b.inputs["Metallic"].default_value = metal
        b.inputs["Roughness"].default_value = rough
        if emit:
            b.inputs["Emission Color"].default_value = emit
            b.inputs["Emission Strength"].default_value = emit_s
        return m

    m_wood_l = mk_mat("Bridge_HoneyWood",  (0.82, 0.58, 0.32, 1.0), 0.0, 0.58)
    m_wood_d = mk_mat("Bridge_CedarWood",  (0.54, 0.34, 0.18, 1.0), 0.0, 0.62)
    m_stone  = mk_mat("Bridge_PastelStone",(0.76, 0.79, 0.84, 1.0), 0.0, 0.66)
    m_gold   = mk_mat("Bridge_GoldTrim",   (1.00, 0.82, 0.28, 1.0), 0.72, 0.28)
    m_glow   = mk_mat("Bridge_LanternGlow",(1.00, 0.90, 0.52, 1.0), 0.0, 0.15, (1.00, 0.88, 0.45, 1.0), 2.2)

    # 13 curved wooden bridge planks forming a gentle cozy arch along X (-2.5m .. +2.5m, width Y=2.1m)
    n_planks = 13
    span_x = 5.0
    width_y = 2.15
    arch_h = 0.68
    for i in range(n_planks):
        t = (i / (n_planks - 1)) * 2.0 - 1.0  # -1..1
        px = t * (span_x * 0.48)
        pz = arch_h * (1.0 - t * t) + 0.12
        slope = math.atan(-2.0 * arch_h * t / (span_x * 0.48))
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(px, 0.0, pz), rotation=(0.0, slope, 0.0))
        pl = bpy.context.active_object
        pl.name = f"BridgePlank_{i}"
        pl.scale = (0.37, width_y, 0.12)
        pl.data.materials.append(m_wood_l if i % 2 == 0 else m_wood_d)

    # Two arched side support beams + curved top handrails + rounded posts + stone entrance piers + lanterns!
    for sy in (-1.0, 1.0):
        ry = sy * (width_y * 0.48)
        # Side arched deck stringer + handrail segments
        for i in range(n_planks - 1):
            t0 = (i / (n_planks - 1)) * 2.0 - 1.0
            t1 = ((i + 1) / (n_planks - 1)) * 2.0 - 1.0
            tm = (t0 + t1) * 0.5
            x0, x1 = t0 * (span_x * 0.48), t1 * (span_x * 0.48)
            z0, z1 = arch_h * (1.0 - t0 * t0), arch_h * (1.0 - t1 * t1)
            seg_len = math.hypot(x1 - x0, z1 - z0) + 0.06
            ang = math.atan2(-(z1 - z0), x1 - x0)
            # Lower arch beam
            bpy.ops.mesh.primitive_cube_add(size=1.0, location=((x0 + x1) * 0.5, ry, (z0 + z1) * 0.5 + 0.08), rotation=(0.0, ang, 0.0))
            b1 = bpy.context.active_object; b1.scale = (seg_len, 0.16, 0.22); b1.data.materials.append(m_wood_d)
            # Top handrail
            bpy.ops.mesh.primitive_cube_add(size=1.0, location=((x0 + x1) * 0.5, ry, (z0 + z1) * 0.5 + 0.92), rotation=(0.0, ang, 0.0))
            b2 = bpy.context.active_object; b2.scale = (seg_len, 0.13, 0.12); b2.data.materials.append(m_wood_l)

        # Vertical balustrade posts (5 per side) + Stone piers & glowing Starlight lanterns at ends!
        for t_p in (-1.0, -0.5, 0.0, 0.5, 1.0):
            px = t_p * (span_x * 0.48)
            pz = arch_h * (1.0 - t_p * t_p)
            is_end = abs(t_p) > 0.9
            if is_end:
                # Cozy rounded stone pier
                bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=0.22, depth=1.18, location=(px, ry, pz + 0.56))
                pier = bpy.context.active_object; pier.data.materials.append(m_stone)
                bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=0.26, depth=0.14, location=(px, ry, pz + 1.15))
                cap = bpy.context.active_object; cap.data.materials.append(m_gold)
                # Glowing golden chibi lantern orb on each corner pier!
                bpy.ops.mesh.primitive_uv_sphere_add(segments=14, ring_count=10, radius=0.14, location=(px, ry, pz + 1.36))
                orb = bpy.context.active_object; orb.data.materials.append(m_glow)
                bpy.ops.mesh.primitive_cone_add(vertices=12, radius1=0.20, radius2=0.03, depth=0.16, location=(px, ry, pz + 1.54))
                hat = bpy.context.active_object; hat.data.materials.append(m_wood_d)
            else:
                bpy.ops.mesh.primitive_cylinder_add(vertices=10, radius=0.075, depth=0.88, location=(px, ry, pz + 0.50))
                post = bpy.context.active_object; post.data.materials.append(m_wood_d)

    # Apply transforms, smooth bevel & normals cleanly
    meshes = [o for o in bpy.data.objects if o.type == 'MESH']
    for o in meshes:
        bpy.ops.object.select_all(action='DESELECT')
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        if len(o.data.polygons) <= 12:
            bev = o.modifiers.new("BridgeBevel", 'BEVEL')
            bev.segments = 2
            bev.width = 0.022
            bev.use_clamp_overlap = True
            bpy.ops.object.modifier_apply(modifier=bev.name)
        for p in o.data.polygons:
            p.use_smooth = True

    # Ground cleanly at min_z = 0
    pts = [v.co for o in meshes for v in o.data.vertices]
    mn_z = min(p.z for p in pts)
    for o in meshes:
        for v in o.data.vertices:
            v.co.z -= mn_z
        o.data.update()

    bpy.ops.export_scene.gltf(filepath=dst_path, export_format='GLB', export_yup=True, export_materials='EXPORT', export_normals=True)
    print(f"POLISHED | {'town_bridge.glb':34s} | Cozy Arched Chibi Bridge w/ Lanterns (5.20m)")


def polish_model(fn):
    src = os.path.join(BACKUP_DIR, fn)
    dst = os.path.join(TOWN_DIR, fn)
    if fn == "town_bridge.glb":
        build_cozy_chibi_bridge(dst)
        return
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=src)

    meshes = [o for o in bpy.data.objects if o.type == 'MESH']
    if not meshes:
        print(f"SKIP EMPTY: {fn}")
        return

    # Bake existing object transforms into mesh vertices first
    bpy.ops.object.select_all(action='DESELECT')
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    # Special proportion polish for town_bridge.glb -> charming walkable arched bridge
    if fn == "town_bridge.glb":
        for o in meshes:
            for v in o.data.vertices:
                v.co.x *= 1.30
                v.co.y *= 1.65
                v.co.z *= 0.78
            o.data.update()

    # Subtle cozy fairytale height lift on houses/towers/windmills/temples
    if any(fn.startswith(p) for p in ("Houses_", "WatchTower_", "Windmill_", "Temple_", "Storage_")):
        for o in meshes:
            for v in o.data.vertices:
                v.co.z *= 1.07
            o.data.update()

    # Compute pre-scale max dim
    pts = [v.co for o in meshes for v in o.data.vertices]
    mn = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    mx = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    dims = mx - mn
    cur_max = max(0.05, dims.x, dims.y, dims.z)
    tgt = target_max_dim(fn)
    sf = tgt / cur_max

    # Scale to true Chibi RPG meters, center XY, ground at Z=0
    cx = (mn.x + mx.x) * 0.5
    cy = (mn.y + mx.y) * 0.5
    for o in meshes:
        for v in o.data.vertices:
            v.co.x = (v.co.x - cx) * sf
            v.co.y = (v.co.y - cy) * sf
            v.co.z = (v.co.z - mn.z) * sf
        o.data.update()

    # Geometry smoothing (weld doubles + bevel or creased subsurf + smooth shading)
    total_polys_before = sum(len(o.data.polygons) for o in meshes)
    is_subsurf_prop = fn in SUBSURF_PROPS

    for o in meshes:
        me = o.data
        bm = bmesh.new()
        bm.from_mesh(me)
        # Weld split low-poly edges cleanly
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.002 * sf)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)

        if is_subsurf_prop:
            # Mark sharp creases on hard corners (>44 deg) using Blender 4+/5+ named crease_edge layer
            crease_layer = bm.edges.layers.float.get("crease_edge") or bm.edges.layers.float.new("crease_edge")
            for e in bm.edges:
                if len(e.link_faces) == 2:
                    ang = e.calc_face_angle(0.0)
                    if ang > math.radians(44):
                        e[crease_layer] = 0.72
                else:
                    e[crease_layer] = 0.75

        bm.to_mesh(me)
        bm.free()
        me.update()

        bpy.ops.object.select_all(action='DESELECT')
        o.select_set(True)
        bpy.context.view_layer.objects.active = o

        if is_subsurf_prop:
            sub = o.modifiers.new("ChibiSmoothSubsurf", 'SUBSURF')
            sub.levels = 2
            sub.render_levels = 2
            bpy.ops.object.modifier_apply(modifier=sub.name)
            for p in o.data.polygons:
                p.use_smooth = True
        else:
            # Architectural cozy Chibi bevel: softens jagged corners without melting silhouettes!
            bev = o.modifiers.new("ChibiBevel", 'BEVEL')
            bev.limit_method = 'ANGLE'
            bev.angle_limit = math.radians(32)
            bev.use_clamp_overlap = True
            if fn.startswith("Crate"):
                # Crates have tight inner plank joints; keep subtle clean bevel to prevent spikes
                bev.segments = 2
                bev.width = 0.006
            elif total_polys_before < 1200:
                bev.segments = 3
                bev.width = max(0.015, tgt * 0.014)
            elif total_polys_before < 5500:
                bev.segments = 2
                bev.width = max(0.018, tgt * 0.0085)
            else:
                bev.segments = 1
                bev.width = max(0.016, tgt * 0.0065)
            bpy.ops.object.modifier_apply(modifier=bev.name)

            # Smooth shading + Weighted Normal for spotless flat walls & buttery rounded bevel edges!
            for p in o.data.polygons:
                p.use_smooth = True
            wn = o.modifiers.new("ChibiWeightedNormal", 'WEIGHTED_NORMAL')
            wn.weight = 70
            wn.keep_sharp = False
            bpy.ops.object.modifier_apply(modifier=wn.name)

    # Upgrade to Cozy SunnyHarbor Starlight Pastel Palette
    upgrade_materials(fn)

    # Re-ground min_z = 0 cleanly after modifiers
    pts2 = [v.co for o in meshes for v in o.data.vertices]
    mn2_z = min(p.z for p in pts2)
    if abs(mn2_z) > 1e-4:
        for o in meshes:
            for v in o.data.vertices:
                v.co.z -= mn2_z
            o.data.update()

    # Export in original extension (.glb -> GLB, .gltf -> GLTF_SEPARATE) so zero Godot paths break!
    fmt = 'GLB' if fn.lower().endswith('.glb') else 'GLTF_SEPARATE'
    bpy.ops.export_scene.gltf(
        filepath=dst,
        export_format=fmt,
        export_yup=True,
        export_materials='EXPORT',
        export_normals=True,
    )
    total_polys_after = sum(len(o.data.polygons) for o in meshes)
    print(f"POLISHED | {fn:34s} | {cur_max:4.2f}m -> {tgt:5.2f}m | Polys: {total_polys_before:5d} -> {total_polys_after:6d}")


files = sorted([f for f in os.listdir(BACKUP_DIR) if f.endswith((".glb", ".gltf"))])
print(f"=== POLISHING {len(files)} SUNNYHARBOR TOWN ASSETS (COZY CHIBI EDITION) ===")
for fn in files:
    polish_model(fn)
print("ALL 49 SUNNYHARBOR TOWN ASSETS POLISHED SUCCESSFULLY!")
