"""Prepare optimized CC0 Poly Haven GLBs, California Palm, clean character, and hero Stratocaster in Blender 5.3."""
from __future__ import annotations

import json
import math
import random
from pathlib import Path
import bpy
import bmesh
from mathutils import Vector

import sys
sys.path.insert(0, str(Path(__file__).resolve().parent))
import generate_assets as ga  # Reuse clean curve/extrusion helpers
import build_characters as bc  # Reuse Quaternius UAL animation retargeting

ROOT = Path(__file__).resolve().parent.parent
VENDOR_PH = ROOT / "tools" / "vendor" / "polyhaven"
BENCH_DIR = ROOT / "godot_project" / "assets" / "models" / "benchmark"
BENCH_DIR.mkdir(parents=True, exist_ok=True)


def _thin_leaf_islands(obj: bpy.types.Object, keep_every: int, scale_mult: float) -> None:
    """Thin disconnected foliage leaf cards and expand survivors so canopies stay full at low polycount."""
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.verts.ensure_lookup_table()
    bm.faces.ensure_lookup_table()

    visited: set[int] = set()
    islands: list[list[bmesh.types.BMFace]] = []
    for f in bm.faces:
        if f.index in visited:
            continue
        stack = [f]
        comp: list[bmesh.types.BMFace] = []
        visited.add(f.index)
        while stack:
            cur = stack.pop()
            comp.append(cur)
            for e in cur.edges:
                for lf in e.link_faces:
                    if lf.index not in visited:
                        visited.add(lf.index)
                        stack.append(lf)
        islands.append(comp)

    if len(islands) < 60:
        bm.free()
        return

    del_faces: list[bmesh.types.BMFace] = []
    for idx, comp in enumerate(islands):
        if idx % keep_every != 0:
            del_faces.extend(comp)
            continue
        verts = {v for f in comp for v in f.verts}
        center = sum((v.co for v in verts), Vector((0.0, 0.0, 0.0))) / max(1, len(verts))
        for v in verts:
            v.co = center + (v.co - center) * scale_mult

    if del_faces:
        bmesh.ops.delete(bm, geom=del_faces, context="FACES")
    bm.to_mesh(obj.data)
    bm.free()


def _decimate_obj(obj: bpy.types.Object, target_tris: int) -> None:
    poly_cnt = len(obj.data.polygons)
    if poly_cnt <= target_tris or target_tris <= 0:
        return
    ratio = max(0.015, min(1.0, float(target_tris) / float(poly_cnt)))
    bpy.context.view_layer.objects.active = obj
    mod = obj.modifiers.new(name="OptDecimate", type="DECIMATE")
    mod.decimate_type = "COLLAPSE"
    mod.ratio = ratio
    mod.use_collapse_triangulate = True
    bpy.ops.object.modifier_apply(modifier=mod.name)


def _optimize_imported_model(local_name: str) -> None:
    """Apply practical game-ready polygon budgets without destroying silhouettes."""
    if local_name in ("ph_shade_tree", "ph_palm_tree", "ph_courtyard_tree"):
        is_jacaranda = (local_name == "ph_shade_tree")
        leaf_keep = 36 if is_jacaranda else 22
        leaf_scale = 2.05 if is_jacaranda else 1.75
        trunk_budget = 10000
        for obj in list(bpy.data.objects):
            if obj.type != "MESH" or len(obj.data.polygons) < 4000:
                continue
            bpy.ops.object.select_all(action="DESELECT")
            obj.select_set(True)
            bpy.context.view_layer.objects.active = obj
            if len(obj.data.materials) > 1:
                bpy.ops.mesh.separate(type="MATERIAL")
        for obj in list(bpy.data.objects):
            if obj.type != "MESH":
                continue
            mat_names = " ".join(m.name.lower() for m in obj.data.materials if m)
            if "leaf" in mat_names or "leaves" in mat_names or "frond" in mat_names:
                _thin_leaf_islands(obj, keep_every=leaf_keep, scale_mult=leaf_scale)
                _decimate_obj(obj, 12000)
            else:
                _decimate_obj(obj, trunk_budget)
        return

    budgets = {
        "ph_shrub": 11000,
        "ph_fire_hydrant": 7500,
        "ph_street_lamp": 8500,
        "ph_desk_lamp": 5000,
    }
    if local_name == "ph_potted_plant":
        for obj in list(bpy.data.objects):
            if obj.type != "MESH":
                continue
            nm = obj.name.lower()
            if "dirt" in nm:
                _decimate_obj(obj, 900)
            elif "pot" in nm:
                _decimate_obj(obj, 1800)
            else:
                _decimate_obj(obj, 4800)
        return

    if local_name in budgets:
        meshes = [o for o in bpy.data.objects if o.type == "MESH"]
        total = sum(len(o.data.polygons) for o in meshes)
        if total > budgets[local_name]:
            scale_r = float(budgets[local_name]) / float(total)
            for o in meshes:
                _decimate_obj(o, max(300, int(len(o.data.polygons) * scale_r)))


def pack_polyhaven_models() -> None:
    manifest_path = VENDOR_PH / "manifest_polyhaven.json"
    if not manifest_path.exists():
        print("manifest_polyhaven.json missing; run fetch_polyhaven_benchmark.py first.")
        return
    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    for local_name, info in manifest.get("models", {}).items():
        gltf_path = ROOT / info["gltf_path"]
        if not gltf_path.exists():
            continue
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=str(gltf_path))
        _optimize_imported_model(local_name)
        bpy.ops.object.select_all(action="DESELECT")

        # Measure combined world bounding box and snap lowest point cleanly to z = 0
        min_z = float("inf")
        min_x = float("inf")
        max_x = float("-inf")
        min_y = float("inf")
        max_y = float("-inf")
        for obj in bpy.data.objects:
            if obj.type != "MESH":
                continue
            for v in obj.data.vertices:
                wp = obj.matrix_world @ v.co
                min_z = min(min_z, wp.z)
                min_x = min(min_x, wp.x)
                max_x = max(max_x, wp.x)
                min_y = min(min_y, wp.y)
                max_y = max(max_y, wp.y)

        if math.isfinite(min_z):
            cx = 0.5 * (min_x + max_x)
            cy = 0.5 * (min_y + max_y)
            bpy.ops.object.empty_add(type="PLAIN_AXES", location=(0.0, 0.0, 0.0))
            root = bpy.context.active_object
            root.name = local_name
            for obj in list(bpy.data.objects):
                if obj != root and obj.parent is None:
                    obj.location = (obj.location.x - cx, obj.location.y - cy, obj.location.z - min_z)
                    obj.parent = root

        # Export Mediterranean island_tree_01 as ph_courtyard_tree.glb (realistic olive/coastal tree)
        out_name = "ph_courtyard_tree.glb" if local_name == "ph_palm_tree" else f"{local_name}.glb"
        out_glb = BENCH_DIR / out_name
        bpy.ops.export_scene.gltf(
            filepath=str(out_glb),
            export_format="GLB",
            use_selection=False,
            export_apply=False,
            export_image_format="JPEG",
            export_jpeg_quality=85,
        )
        tris = sum(len(o.data.polygons) for o in bpy.data.objects if o.type == "MESH")
        print(f"Packed {out_glb.name} (tris={tris})")


def build_california_fan_palm() -> None:
    """Build an optimized tall SoCal Washingtonia Fan Palm (~3.5K tris) with curved ringed trunk & drooping fronds."""
    ga.clear_scene()
    bark_mat = ga.make_mat("PalmBark", (0.34, 0.27, 0.21, 1.0), roughness=0.90, metallic=0.0)
    skirt_mat = ga.make_mat("PalmSkirt", (0.46, 0.36, 0.24, 1.0), roughness=0.92, metallic=0.0)
    frond_mat = ga.make_mat("PalmFrond", (0.20, 0.40, 0.16, 1.0), roughness=0.58, metallic=0.0)
    frond_dark = ga.make_mat("PalmFrondShade", (0.15, 0.33, 0.13, 1.0), roughness=0.62, metallic=0.0)

    height = 7.4
    segs_h = 18
    rings = 11
    bm = bmesh.new()

    def trunk_center(t: float) -> Vector:
        # Gentle Southern California coastal sweep along +X
        return Vector((0.26 * math.sin(t * math.pi * 0.85), 0.10 * (1.0 - math.cos(t * math.pi * 0.5)), t * height))

    ring_loops: list[list[bmesh.types.BMVert]] = []
    for i in range(segs_h + 1):
        t = i / segs_h
        c = trunk_center(t)
        r_base = 0.23 * (1.0 - 0.34 * t) + (0.045 if i == 0 else 0.0)
        r_step = r_base + 0.014 * ((i % 2) * 2 - 1)
        loop: list[bmesh.types.BMVert] = []
        for k in range(rings):
            a = (2.0 * math.pi * k) / rings
            loop.append(bm.verts.new((c.x + math.cos(a) * r_step, c.y + math.sin(a) * r_step, c.z)))
        ring_loops.append(loop)

    for i in range(segs_h):
        l0 = ring_loops[i]
        l1 = ring_loops[i + 1]
        for k in range(rings):
            nk = (k + 1) % rings
            bm.faces.new((l0[k], l0[nk], l1[nk], l1[k]))

    trunk_mesh = bpy.data.meshes.new("PalmTrunkMesh")
    bm.to_mesh(trunk_mesh)
    bm.free()
    for p in trunk_mesh.polygons:
        p.use_smooth = True
    trunk_obj = bpy.data.objects.new("PalmTrunk", trunk_mesh)
    bpy.context.collection.objects.link(trunk_obj)
    trunk_obj.data.materials.append(bark_mat)

    top = trunk_center(1.0)
    # Dried frond petticoat collar under live crown
    ga.add_cyl("PalmCrownCollar", 0.22, 0.55, (top.x, top.y, top.z - 0.22), skirt_mat, segs=12)

    # 20 multi-segment V-pleated arched fronds fanning around the crown
    rng = random.Random(42)
    bm_f = bmesh.new()
    for f_idx in range(22):
        tier = f_idx // 8
        az = (2.0 * math.pi * (f_idx % 8)) / 8.0 + tier * 0.42 + rng.uniform(-0.12, 0.12)
        pitch = 0.58 - tier * 0.34  # upper fronds reach upward, lower droop down
        flen = 2.15 - tier * 0.15
        dir_xy = Vector((math.cos(az), math.sin(az), 0.0))
        side = Vector((-math.sin(az), math.cos(az), 0.0))

        prev_l = prev_m = prev_r = None
        steps = 7
        for s in range(steps + 1):
            u = s / steps
            dist = u * flen
            arc_z = dist * math.sin(pitch) - 1.05 * (u ** 2.1)
            center = Vector((top.x, top.y, top.z + 0.05)) + dir_xy * dist + Vector((0.0, 0.0, arc_z))
            half_w = 0.46 * math.sin(math.pi * min(1.0, 0.15 + u * 0.85))
            droop_v = 0.09 * half_w
            vm = bm_f.verts.new(center + Vector((0.0, 0.0, 0.015)))
            vl = bm_f.verts.new(center + side * half_w - Vector((0.0, 0.0, droop_v)))
            vr = bm_f.verts.new(center - side * half_w - Vector((0.0, 0.0, droop_v)))
            if s > 0:
                mat_i = 0 if (f_idx % 2 == 0) else 1
                f1 = bm_f.faces.new((prev_l, prev_m, vm, vl))
                f2 = bm_f.faces.new((prev_m, prev_r, vr, vm))
                f1.material_index = mat_i
                f2.material_index = mat_i
            prev_l, prev_m, prev_r = vl, vm, vr

    frond_mesh = bpy.data.meshes.new("PalmFrondsMesh")
    bm_f.to_mesh(frond_mesh)
    bm_f.free()
    for p in frond_mesh.polygons:
        p.use_smooth = True
    frond_obj = bpy.data.objects.new("PalmFronds", frond_mesh)
    bpy.context.collection.objects.link(frond_obj)
    frond_obj.data.materials.append(frond_mat)
    frond_obj.data.materials.append(frond_dark)

    out_glb = BENCH_DIR / "ph_palm_tree.glb"
    ga.export_glb(str(out_glb.relative_to(ga.OUT_DIR)).replace("\\", "/"))


def build_upgraded_character() -> None:
    """Keep crisp Quaternius facial/eye/hair features while smoothing clothing & body seams per-material."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    base_glb = bc.VENDOR_DIR / "man_casual.glb"
    bpy.ops.import_scene.gltf(filepath=str(base_glb))
    arm = next((o for o in bpy.data.objects if o.type == "ARMATURE"), None)
    if arm is None:
        return

    bc.standardize_materials(arm, "male_casual")

    # Apply smooth shading on Body/Legs/Feet cleanly; keep Head un-welded so Hair/Eye/Eyebrow never tear or poke through!
    for obj in list(bpy.data.objects):
        if obj.type != "MESH":
            continue
        if "head" not in obj.name.lower():
            bm = bmesh.new()
            bm.from_mesh(obj.data)
            bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.00012)
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            bm.to_mesh(obj.data)
            bm.free()
        for p in obj.data.polygons:
            p.use_smooth = True

    bc.bake_retargeted_animations(arm)

    bpy.ops.object.select_all(action="SELECT")
    out_glb = BENCH_DIR / "character_benchmark_pro.glb"
    bpy.ops.export_scene.gltf(
        filepath=str(out_glb),
        export_format="GLB",
        use_selection=True,
        export_animations=True,
        export_nla_strips=True,
        export_materials="EXPORT",
    )
    tris = sum(len(o.data.polygons) for o in bpy.data.objects if o.type == "MESH")
    print(f"Exported upgraded character -> {out_glb} (tris={tris})")


def _add_string_seg(name: str, p0: tuple[float, float, float], p1: tuple[float, float, float], radius: float, mat: bpy.types.Material) -> bpy.types.Object:
    v0 = Vector(p0)
    v1 = Vector(p1)
    seg = v1 - v0
    mid = 0.5 * (v0 + v1)
    rot = Vector((0.0, 0.0, 1.0)).rotation_difference(seg.normalized()).to_euler()
    return ga.add_cyl(name, radius, seg.length, (mid.x, mid.y, mid.z), mat, rot=(rot.x, rot.y, rot.z), segs=10)


def build_hero_strat_guitar() -> None:
    """Build a crisp benchmark Stratocaster with stepped headstock, flush tuners, clean inlays & pivoted PegPivot_0..5."""
    ga.clear_scene()
    body_mat = ga.make_mat("BodyMat", (0.10, 0.32, 0.56, 1.0), roughness=0.14, metallic=0.22)
    neck_mat = ga.make_mat("NeckMat", (0.80, 0.63, 0.39, 1.0), roughness=0.36, metallic=0.0)
    fb_mat = ga.make_mat("FretboardMat", (0.19, 0.11, 0.07, 1.0), roughness=0.42, metallic=0.0)
    hw_mat = ga.make_mat("HardwareMat", (0.88, 0.90, 0.93, 1.0), roughness=0.14, metallic=0.96)
    str_mat = ga.make_mat("StringMat", (0.88, 0.90, 0.94, 1.0), roughness=0.16, metallic=0.96)
    pg_mat = ga.make_mat("Pickguard", (0.95, 0.94, 0.89, 1.0), roughness=0.24, metallic=0.0)
    cream = ga.make_mat("Cream", (0.94, 0.92, 0.86, 1.0), roughness=0.30, metallic=0.0)
    pearl = ga.make_mat("PearlInlay", (0.93, 0.95, 0.97, 1.0), roughness=0.16, metallic=0.08)
    walnut = ga.make_mat("WalnutPlug", (0.26, 0.15, 0.09, 1.0), roughness=0.45, metallic=0.0)

    scale_len = 0.6477
    thickness = 0.045
    y_front = -thickness * 0.5  # -0.0225
    bridge_z = 0.175

    ctrl = [
        (0.0, 0.002), (0.102, 0.015), (0.158, 0.084), (0.154, 0.166),
        (0.104, 0.242), (0.096, 0.298), (0.112, 0.376), (0.102, 0.422),
        (0.078, 0.426), (0.054, 0.380), (0.030, 0.388), (-0.032, 0.388),
        (-0.058, 0.442), (-0.090, 0.478), (-0.112, 0.464), (-0.106, 0.372),
        (-0.098, 0.278), (-0.132, 0.214), (-0.160, 0.144), (-0.152, 0.072),
        (-0.098, 0.014),
    ]
    body = ga.build_extruded_xz("Body", ga.catmull_rom_closed(ctrl, 8), thickness, body_mat, bevel=0.011)
    for v in body.data.vertices:
        if v.co.y < -0.010 and v.co.x > 0.055 and v.co.z < 0.22:
            t = min(1.0, (v.co.x - 0.055) / 0.10)
            v.co.y += t * 0.0065
    body.data.update()

    # Tight Stratocaster 3-ply Pickguard well clear of lower treble edge and output jack
    pg_ctrl = [
        (-0.040, 0.195), (-0.058, 0.245), (-0.064, 0.312), (-0.050, 0.362), (-0.034, 0.382),
        (-0.024, 0.382), (-0.024, 0.352), (0.024, 0.352), (0.024, 0.382), (0.038, 0.382),
        (0.062, 0.368), (0.070, 0.335), (0.058, 0.292), (0.074, 0.238), (0.098, 0.182),
        (0.106, 0.118), (0.096, 0.076), (0.070, 0.072), (0.044, 0.112), (0.038, 0.162),
        (0.035, 0.195), (0.000, 0.197),
    ]
    ga.build_extruded_xz("Pickguard", ga.catmull_rom_closed(pg_ctrl, 4), 0.0028, pg_mat, y_center=y_front - 0.0018, bevel=0.0006)
    for si, (sx, sz) in enumerate([(-0.050, 0.22), (-0.058, 0.325), (0.048, 0.345), (0.072, 0.248), (0.098, 0.125), (0.064, 0.088), (0.012, 0.199)]):
        ga.add_cyl(f"PGScrew_{si}", 0.0016, 0.0012, (sx, y_front - 0.0033, sz), hw_mat, rot=(math.radians(90), 0, 0), segs=10)

    # 3 Single-coil pickups with 6 chrome pole pieces each
    for pi, dz in enumerate([0.052, 0.118, 0.184]):
        pz = bridge_z + dz
        ang = math.radians(-8.0 if pi == 0 else 0.0)
        ga.add_box(f"Pickup_{pi}", (0.072, 0.009, 0.018), (0.0, y_front - 0.004, pz), cream, rot=(0.0, ang, 0.0), bevel=0.0025)
        for p_idx in range(6):
            px_local = -0.025 + p_idx * 0.010
            px = px_local * math.cos(ang)
            pz_off = -px_local * math.sin(ang)
            ga.add_cyl(f"Pole_{pi}_{p_idx}", 0.0024, 0.0022, (px, y_front - 0.0085, pz + pz_off), hw_mat, rot=(math.radians(90), 0, 0), segs=12)

    # Recessed Boat Output Jack + 5-way Switch + 3 Knobs
    ga.add_box("JackPlate", (0.018, 0.005, 0.040), (0.124, y_front - 0.0015, 0.078), hw_mat, rot=(0.0, math.radians(-28), 0.0), bevel=0.002)
    ga.add_box("SwitchSlot", (0.0045, 0.0025, 0.034), (0.082, y_front - 0.0038, 0.135), hw_mat, rot=(0.0, math.radians(15), 0.0))
    ga.add_box("SwitchTip", (0.0075, 0.015, 0.010), (0.084, y_front - 0.0105, 0.145), cream, bevel=0.002)
    for ki in range(3):
        kx = 0.064 + ki * 0.011
        kz = bridge_z - 0.015 - ki * 0.032
        ga.add_cyl(f"KnobBase_{ki}", 0.0110, 0.0035, (kx, y_front - 0.0042, kz), cream, rot=(math.radians(90), 0, 0), segs=24)
        ga.add_cyl(f"Knob_{ki}", 0.0090, 0.0105, (kx, y_front - 0.0085, kz), cream, rot=(math.radians(90), 0, 0), segs=24)

    # Neck & Rosewood Fretboard (clean non-overlapping Y stack: Neck top=-0.0225, Fretboard=-0.0285, Frets=-0.0298)
    nut_z = bridge_z + scale_len
    ga.add_box("Neck", (0.044, 0.020, nut_z - 0.365 + 0.012), (0.0, y_front + 0.0105, 0.5 * (0.365 + nut_z)), neck_mat, bevel=0.003)
    ga.add_box("Fretboard", (0.046, 0.006, nut_z - 0.365), (0.0, y_front - 0.0030, 0.5 * (0.365 + nut_z)), fb_mat, bevel=0.0005)
    ga.add_box("Nut", (0.046, 0.005, 0.0045), (0.0, y_front - 0.0068, nut_z), cream, bevel=0.0006)
    for f in range(1, 23):
        fz = bridge_z + scale_len * (2.0 ** (-f / 12.0))
        fw = 0.041 + (1.0 - (fz - 0.365) / (nut_z - 0.365)) * 0.009
        ga.add_box(f"Fret_{f}", (fw, 0.0022, 0.0018), (0.0, y_front - 0.0068, fz), hw_mat, bevel=0.0004)
        if f in (3, 5, 7, 9, 15, 17, 19, 21):
            fz_prev = bridge_z + scale_len * (2.0 ** (-(f - 1) / 12.0))
            ga.add_cyl(f"Inlay_{f}", 0.0028, 0.0006, (0.0, y_front - 0.0061, 0.5 * (fz + fz_prev)), pearl, rot=(math.radians(90), 0, 0), segs=16)
        elif f == 12:
            fz_prev = bridge_z + scale_len * (2.0 ** (-11 / 12.0))
            for ox in (-0.010, 0.010):
                ga.add_cyl(f"Inlay12_{ox:.2f}", 0.0026, 0.0006, (ox, y_front - 0.0061, 0.5 * (fz + fz_prev)), pearl, rot=(math.radians(90), 0, 0), segs=16)

    # Stepped Stratocaster 6-in-line Headstock (front at y = -0.0145 -> recessed below fretboard!)
    y_hs_front = y_front + 0.0080  # -0.0145
    hs_ctrl = [
        (-0.021, nut_z), (0.021, nut_z), (0.024, nut_z + 0.032), (0.018, nut_z + 0.068),
        (0.016, nut_z + 0.125), (0.028, nut_z + 0.148), (0.016, nut_z + 0.174),
        (-0.006, nut_z + 0.178), (-0.024, nut_z + 0.162), (-0.032, nut_z + 0.115),
        (-0.026, nut_z + 0.045), (-0.024, nut_z + 0.016),
    ]
    ga.build_extruded_xz("Headstock", ga.catmull_rom_closed(hs_ctrl, 5), 0.015, neck_mat, y_center=y_hs_front + 0.0075, bevel=0.002)
    ga.add_cyl("TrussPlug", 0.0042, 0.003, (0.0, y_hs_front - 0.0008, nut_z + 0.010), walnut, rot=(math.radians(90), 0, 0), segs=12)

    ga.add_box("BridgePlate", (0.082, 0.005, 0.042), (0.0, y_front - 0.0025, bridge_z - 0.008), hw_mat, bevel=0.001)
    ga.add_cyl("TremArm", 0.0026, 0.125, (0.048, y_front - 0.022, bridge_z - 0.035), hw_mat, rot=(math.radians(78), 0, math.radians(-18)), segs=12)

    x_b_str = [-0.025 + i * 0.0100 for i in range(6)]
    x_n_str = [-0.0175 + i * 0.0070 for i in range(6)]
    for i in range(6):
        ga.add_box(f"Saddle_{i}", (0.0090, 0.0055, 0.015), (x_b_str[i], y_front - 0.006, bridge_z - 0.002), hw_mat, bevel=0.0012)
        post_x = -0.014 - i * 0.0014
        post_z = nut_z + 0.032 + i * 0.022
        # Mount tuner bushing flush on headstock front and housing cleanly behind
        ga.add_cyl(f"TunerBushing_{i}", 0.0046, 0.0028, (post_x, y_hs_front - 0.0012, post_z), hw_mat, rot=(math.radians(90), 0, 0), segs=14)
        ga.add_cyl(f"TunerPost_{i}", 0.0028, 0.016, (post_x, y_hs_front - 0.0040, post_z), hw_mat, rot=(math.radians(90), 0, 0), segs=14)
        ga.add_box(f"TunerHousing_{i}", (0.012, 0.010, 0.013), (post_x - 0.003, y_hs_front + 0.018, post_z), hw_mat, bevel=0.0018)

        # Mechanical peg pivot attached directly to rear tuner gear housing
        bpy.ops.object.empty_add(type="PLAIN_AXES", location=(post_x - 0.008, y_hs_front + 0.018, post_z))
        piv = bpy.context.active_object
        piv.name = f"PegPivot_{i}"
        shaft = ga.add_cyl(f"PegShaft_{i}", 0.0019, 0.016, (post_x - 0.016, y_hs_front + 0.018, post_z), hw_mat, rot=(0, math.radians(90), 0), segs=12)
        btn = ga.add_box(f"PegBtn_{i}", (0.005, 0.014, 0.010), (post_x - 0.026, y_hs_front + 0.018, post_z), hw_mat, bevel=0.002)
        shaft.parent = piv
        shaft.matrix_parent_inverse = piv.matrix_world.inverted()
        btn.parent = piv
        btn.matrix_parent_inverse = piv.matrix_world.inverted()

        r_str = 0.00080 + (5 - i) * 0.00012
        _add_string_seg(f"StringMain_{i}", (x_b_str[i], y_front - 0.0095, bridge_z), (x_n_str[i], y_front - 0.0095, nut_z), r_str, str_mat)
        _add_string_seg(f"StringHead_{i}", (x_n_str[i], y_front - 0.0095, nut_z), (post_x, y_hs_front - 0.0085, post_z), r_str, str_mat)

    out_glb = BENCH_DIR / "guitar_hero_strat_benchmark.glb"
    ga.export_glb(str(out_glb.relative_to(ga.OUT_DIR)).replace("\\", "/"))


if __name__ == "__main__":
    hero_only = "--hero-only" in sys.argv
    if not hero_only:
        pack_polyhaven_models()
    build_california_fan_palm()
    build_upgraded_character()
    build_hero_strat_guitar()
    print("Benchmark Blender assets complete.")
