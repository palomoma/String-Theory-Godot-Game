"""Blender 5.3 generator for rigged stylized human character + organic vegetation.

Coordinate standard: +Z Up, -Y Front (facing viewer in Godot +Z), +X Right, floor at z=0.0.
Exports into godot_project/assets/models/:
  - character_human.glb  (Armature + skinned mesh + Idle, Walk, Talk animations)
  - palm_tree.glb        (Ringed curved trunk + 14 arched multi-segment fronds)
  - street_tree.glb      (Branched trunk + organic layered canopy)
  - planter_shrub.glb    (Terracotta/stone planter + leafy shrubs)
  - streetlamp.glb       (Fluted base + curved gooseneck + lantern)
"""

from __future__ import annotations

import math
from pathlib import Path
import bpy
import bmesh
from mathutils import Euler, Matrix, Vector

OUT_DIR = Path(__file__).resolve().parent.parent / "godot_project" / "assets" / "models"
OUT_DIR.mkdir(parents=True, exist_ok=True)


def clear_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name: str, rgba: tuple[float, float, float, float], roughness: float = 0.65, metallic: float = 0.0) -> bpy.types.Material:
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = rgba
        bsdf.inputs["Roughness"].default_value = roughness
        bsdf.inputs["Metallic"].default_value = metallic
    return mat


def assign_mat(obj: bpy.types.Object, mat: bpy.types.Material) -> None:
    if obj.data.materials:
        obj.data.materials[0] = mat
    else:
        obj.data.materials.append(mat)


def smooth_obj(obj: bpy.types.Object) -> None:
    for p in obj.data.polygons:
        p.use_smooth = True


def add_limb_capsule(
    name: str,
    p0: tuple[float, float, float],
    p1: tuple[float, float, float],
    r0: float,
    r1: float,
    mat: bpy.types.Material,
    segs: int = 12,
) -> bpy.types.Object:
    """Tapered smooth limb tube between p0 and p1 with rounded caps."""
    v0 = Vector(p0)
    v1 = Vector(p1)
    axis = v1 - v0
    length = axis.length
    mid = (v0 + v1) * 0.5
    quat = Vector((0, 0, 1)).rotation_difference(axis.normalized())

    mesh = bpy.data.meshes.new(name)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    bm = bmesh.new()

    rings = 5
    ring_verts = []
    for r_idx in range(rings + 1):
        t = r_idx / rings
        z = (t - 0.5) * length
        rad = r0 * (1.0 - t) + r1 * t
        verts = []
        for s in range(segs):
            ang = 2.0 * math.pi * s / segs
            verts.append(bm.verts.new((math.cos(ang) * rad, math.sin(ang) * rad, z)))
        ring_verts.append(verts)

    for r_idx in range(rings):
        a = ring_verts[r_idx]
        b = ring_verts[r_idx + 1]
        for s in range(segs):
            sn = (s + 1) % segs
            bm.faces.new([a[s], a[sn], b[sn], b[s]])

    # Bottom and top domes
    bot_c = bm.verts.new((0, 0, -length * 0.5 - r0 * 0.45))
    top_c = bm.verts.new((0, 0, length * 0.5 + r1 * 0.45))
    for s in range(segs):
        sn = (s + 1) % segs
        bm.faces.new([ring_verts[0][sn], ring_verts[0][s], bot_c])
        bm.faces.new([ring_verts[-1][s], ring_verts[-1][sn], top_c])

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()

    obj.location = mid
    obj.rotation_euler = quat.to_euler()
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    smooth_obj(obj)
    assign_mat(obj, mat)
    return obj


def build_character_human() -> None:
    clear_scene()

    m_skin = make_mat("Mat_Skin", (0.87, 0.70, 0.57, 1.0), 0.62)
    m_hair = make_mat("Mat_Hair", (0.16, 0.12, 0.09, 1.0), 0.72)
    m_jacket = make_mat("Mat_Jacket", (0.18, 0.34, 0.54, 1.0), 0.78)
    m_shirt = make_mat("Mat_Shirt", (0.88, 0.90, 0.92, 1.0), 0.80)
    m_pants = make_mat("Mat_Pants", (0.16, 0.19, 0.25, 1.0), 0.84)
    m_shoes = make_mat("Mat_Shoes", (0.10, 0.10, 0.12, 1.0), 0.52)
    m_eyes = make_mat("Mat_Eyes", (0.07, 0.08, 0.10, 1.0), 0.20)

    # Create Armature
    bpy.ops.object.armature_add(enter_editmode=True, location=(0.0, 0.0, 0.0))
    arm_obj = bpy.context.active_object
    arm_obj.name = "CharacterRig"
    arm = arm_obj.data
    arm.edit_bones.remove(arm.edit_bones[0])

    def add_bone(name: str, head: tuple[float, float, float], tail: tuple[float, float, float], parent_name: str | None = None, connected: bool = False) -> None:
        b = arm.edit_bones.new(name)
        b.head = head
        b.tail = tail
        if parent_name:
            b.parent = arm.edit_bones[parent_name]
            b.use_connect = connected

    add_bone("Hips", (0, 0, 0.88), (0, 0, 1.02))
    add_bone("Spine", (0, 0, 1.02), (0, 0, 1.24), "Hips", True)
    add_bone("Chest", (0, 0, 1.24), (0, 0, 1.44), "Spine", True)
    add_bone("Neck", (0, 0, 1.44), (0, 0, 1.53), "Chest", True)
    add_bone("Head", (0, 0, 1.53), (0, 0, 1.74), "Neck", True)

    for side, sx in (("L", -1.0), ("R", 1.0)):
        add_bone(f"UpperArm.{side}", (sx * 0.21, 0, 1.40), (sx * 0.25, 0, 1.15), "Chest")
        add_bone(f"Forearm.{side}", (sx * 0.25, 0, 1.15), (sx * 0.26, -0.04, 0.90), f"UpperArm.{side}", True)
        add_bone(f"Hand.{side}", (sx * 0.26, -0.04, 0.90), (sx * 0.26, -0.05, 0.78), f"Forearm.{side}", True)
        add_bone(f"Thigh.{side}", (sx * 0.10, 0, 0.88), (sx * 0.10, 0, 0.48), "Hips")
        add_bone(f"Shin.{side}", (sx * 0.10, 0, 0.48), (sx * 0.10, 0, 0.08), f"Thigh.{side}", True)

    bpy.ops.object.mode_set(mode="OBJECT")

    parts_with_bones: list[tuple[bpy.types.Object, str]] = []

    # Pelvis & Sculpted Torso (jacket outer shell + inner shirt front)
    pelvis = add_limb_capsule("Pelvis", (0, 0, 0.88), (0, 0, 1.01), 0.145, 0.132, m_pants, 14)
    pelvis.scale = (1.15, 0.78, 1.0)
    parts_with_bones.append((pelvis, "Hips"))

    torso = add_limb_capsule("TorsoJacket", (0, 0.01, 1.04), (0, 0.0, 1.41), 0.135, 0.175, m_jacket, 16)
    torso.scale = (1.18, 0.72, 1.0)
    parts_with_bones.append((torso, "Chest"))

    shirt = add_limb_capsule("TorsoShirt", (0, -0.065, 1.06), (0, -0.075, 1.41), 0.072, 0.082, m_shirt, 12)
    shirt.scale = (1.0, 0.55, 1.0)
    parts_with_bones.append((shirt, "Chest"))

    # Neck & Sculpted Stylized Head + Hair + Eyes + Nose
    neck = add_limb_capsule("NeckMesh", (0, 0, 1.43), (0, 0, 1.54), 0.052, 0.048, m_skin, 12)
    parts_with_bones.append((neck, "Neck"))

    bpy.ops.mesh.primitive_uv_sphere_add(segments=18, ring_count=12, radius=0.115, location=(0, -0.008, 1.635))
    head = bpy.context.active_object
    head.name = "HeadMesh"
    head.scale = (0.88, 0.96, 1.10)
    bpy.ops.object.transform_apply(scale=True)
    smooth_obj(head)
    assign_mat(head, m_skin)
    parts_with_bones.append((head, "Head"))

    # Nose bridge & ears
    nose = add_limb_capsule("Nose", (0, -0.105, 1.62), (0, -0.120, 1.645), 0.016, 0.010, m_skin, 8)
    parts_with_bones.append((nose, "Head"))
    for sx in (-1.0, 1.0):
        bpy.ops.mesh.primitive_uv_sphere_add(segments=10, ring_count=8, radius=0.024, location=(sx * 0.10, 0.0, 1.63))
        ear = bpy.context.active_object
        ear.scale = (0.45, 0.75, 1.15)
        bpy.ops.object.transform_apply(scale=True)
        smooth_obj(ear)
        assign_mat(ear, m_skin)
        parts_with_bones.append((ear, "Head"))

        # Eyes
        bpy.ops.mesh.primitive_uv_sphere_add(segments=10, ring_count=8, radius=0.013, location=(sx * 0.036, -0.098, 1.655))
        eye = bpy.context.active_object
        smooth_obj(eye)
        assign_mat(eye, m_eyes)
        parts_with_bones.append((eye, "Head"))

    # Hair volume (crown + back + slight fringe)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=10, radius=0.124, location=(0, 0.008, 1.665))
    hair = bpy.context.active_object
    hair.name = "HairCap"
    hair.scale = (0.92, 1.00, 0.96)
    bpy.ops.object.transform_apply(scale=True)
    # Trim lower front face of hair sphere so face stays completely clear
    for v in hair.data.vertices:
        if v.co.y < -0.04 and v.co.z < 1.695:
            v.co.y = -0.035
            v.co.z = max(v.co.z, 1.67)
    smooth_obj(hair)
    assign_mat(hair, m_hair)
    parts_with_bones.append((hair, "Head"))

    # Arms, Forearms, Hands & Finger block + Thumb
    for side, sx in (("L", -1.0), ("R", 1.0)):
        uarm = add_limb_capsule(f"UArm_{side}", (sx * 0.21, 0, 1.38), (sx * 0.248, 0, 1.16), 0.055, 0.046, m_jacket, 12)
        parts_with_bones.append((uarm, f"UpperArm.{side}"))
        farm = add_limb_capsule(f"FArm_{side}", (sx * 0.25, 0, 1.14), (sx * 0.26, -0.035, 0.91), 0.044, 0.035, m_jacket, 12)
        parts_with_bones.append((farm, f"Forearm.{side}"))
        palm = add_limb_capsule(f"Hand_{side}", (sx * 0.26, -0.035, 0.89), (sx * 0.26, -0.045, 0.81), 0.032, 0.026, m_skin, 10)
        palm.scale = (0.65, 1.0, 1.0)
        parts_with_bones.append((palm, f"Hand.{side}"))
        fingers = add_limb_capsule(f"Fingers_{side}", (sx * 0.26, -0.045, 0.81), (sx * 0.26, -0.050, 0.755), 0.025, 0.018, m_skin, 10)
        fingers.scale = (0.60, 1.0, 1.0)
        parts_with_bones.append((fingers, f"Hand.{side}"))
        thumb = add_limb_capsule(f"Thumb_{side}", (sx * 0.245, -0.06, 0.86), (sx * 0.235, -0.085, 0.815), 0.012, 0.009, m_skin, 8)
        parts_with_bones.append((thumb, f"Hand.{side}"))

        # Legs & Shoes
        thigh = add_limb_capsule(f"Thigh_{side}", (sx * 0.10, 0, 0.87), (sx * 0.10, 0, 0.49), 0.078, 0.062, m_pants, 12)
        parts_with_bones.append((thigh, f"Thigh.{side}"))
        shin = add_limb_capsule(f"Shin_{side}", (sx * 0.10, 0, 0.47), (sx * 0.10, 0, 0.09), 0.058, 0.044, m_pants, 12)
        parts_with_bones.append((shin, f"Shin.{side}"))
        shoe = add_limb_capsule(f"Shoe_{side}", (sx * 0.10, 0.02, 0.042), (sx * 0.10, -0.10, 0.036), 0.048, 0.038, m_shoes, 12)
        shoe.scale = (1.0, 1.0, 0.78)
        parts_with_bones.append((shoe, f"Shin.{side}"))

    # Join all body parts into one skinned Mesh parented to CharacterRig
    bpy.ops.object.select_all(action="DESELECT")
    base_mesh = parts_with_bones[0][0]
    for obj, bname in parts_with_bones:
        vg = obj.vertex_groups.new(name=bname)
        vg.add([v.index for v in obj.data.vertices], 1.0, "REPLACE")
        obj.select_set(True)
    bpy.context.view_layer.objects.active = base_mesh
    bpy.ops.object.join()
    base_mesh.name = "CharacterMesh"
    base_mesh.parent = arm_obj
    mod = base_mesh.modifiers.new(name="Armature", type="ARMATURE")
    mod.object = arm_obj

    # Bake 3 clean NLA animations: Idle, Walk, Talk
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.mode_set(mode="POSE")
    p_bones = arm_obj.pose.bones
    for pb in p_bones:
        pb.rotation_mode = "XYZ"

    def make_action(act_name: str, fps_len: int, key_fn) -> None:
        act = bpy.data.actions.new(name=act_name)
        arm_obj.animation_data_create()
        arm_obj.animation_data.action = act
        for f in range(0, fps_len + 1, 6):
            bpy.context.scene.frame_set(f)
            for pb in p_bones:
                pb.location = (0, 0, 0)
                pb.rotation_euler = (0, 0, 0)
            key_fn(f / fps_len)
            for pb in p_bones:
                pb.keyframe_insert(data_path="rotation_euler", frame=f)
                if pb.name == "Hips":
                    pb.keyframe_insert(data_path="location", frame=f)
        track = arm_obj.animation_data.nla_tracks.new()
        track.name = act_name
        strip = track.strips.new(act_name, 0, act)
        strip.name = act_name
        arm_obj.animation_data.action = None

    def idle_keys(u: float) -> None:
        s = math.sin(u * math.tau)
        p_bones["Chest"].rotation_euler = (0.025 * s, 0.0, 0.0)
        p_bones["Head"].rotation_euler = (-0.02 * s, 0.03 * math.sin(u * math.tau * 0.5), 0.0)
        p_bones["UpperArm.L"].rotation_euler = (0.04 * s, 0.08, 0.04)
        p_bones["UpperArm.R"].rotation_euler = (-0.04 * s, -0.08, -0.04)
        p_bones["Forearm.L"].rotation_euler = (0.14, 0, 0)
        p_bones["Forearm.R"].rotation_euler = (0.14, 0, 0)

    def walk_keys(u: float) -> None:
        s = math.sin(u * math.tau)
        p_bones["Hips"].location = (0.0, 0.0, 0.025 * abs(s))
        p_bones["Thigh.L"].rotation_euler = (0.45 * s, 0, 0)
        p_bones["Thigh.R"].rotation_euler = (-0.45 * s, 0, 0)
        p_bones["Shin.L"].rotation_euler = (max(0.0, -0.55 * s), 0, 0)
        p_bones["Shin.R"].rotation_euler = (max(0.0, 0.55 * s), 0, 0)
        p_bones["UpperArm.L"].rotation_euler = (-0.36 * s, 0.06, 0.0)
        p_bones["UpperArm.R"].rotation_euler = (0.36 * s, -0.06, 0.0)
        p_bones["Forearm.L"].rotation_euler = (0.22, 0, 0)
        p_bones["Forearm.R"].rotation_euler = (0.22, 0, 0)

    def talk_keys(u: float) -> None:
        s = math.sin(u * math.tau)
        c = math.cos(u * math.tau * 2.0)
        p_bones["Head"].rotation_euler = (0.06 * c, 0.08 * s, 0.0)
        p_bones["UpperArm.L"].rotation_euler = (0.28 + 0.14 * s, 0.15, 0.10)
        p_bones["Forearm.L"].rotation_euler = (0.65 + 0.18 * c, 0.0, -0.25)
        p_bones["UpperArm.R"].rotation_euler = (0.22 - 0.12 * s, -0.15, -0.10)
        p_bones["Forearm.R"].rotation_euler = (0.55 - 0.15 * c, 0.0, 0.25)

    make_action("Idle", 48, idle_keys)
    make_action("Walk", 36, walk_keys)
    make_action("Talk", 48, talk_keys)
    bpy.ops.object.mode_set(mode="OBJECT")

    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(
        filepath=str(OUT_DIR / "character_human.glb"),
        export_format="GLB",
        use_selection=True,
        export_animations=True,
        export_nla_strips=True,
        export_materials="EXPORT",
    )
    print("Exported character_human.glb")


# ---------------------------------------------------------------------------
# IMPROVED VEGETATION & STREETSCAPE
# ---------------------------------------------------------------------------

def export_rooted_glb(filename: str) -> None:
    bpy.ops.object.empty_add(type="PLAIN_AXES", location=(0.0, 0.0, 0.0))
    root = bpy.context.active_object
    root.name = Path(filename).stem
    for obj in list(bpy.context.scene.objects):
        if obj != root and obj.parent is None:
            obj.parent = root
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(
        filepath=str(OUT_DIR / filename),
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_materials="EXPORT",
    )
    print(f"Exported {filename}")


def build_palm_tree() -> None:
    clear_scene()
    bark = make_mat("PalmBark", (0.42, 0.31, 0.22, 1.0), 0.90)
    bark_dark = make_mat("PalmBarkRing", (0.30, 0.22, 0.16, 1.0), 0.94)
    frond_dark = make_mat("PalmFrondDark", (0.14, 0.36, 0.15, 1.0), 0.68)
    frond_mid = make_mat("PalmFrond", (0.20, 0.45, 0.18, 1.0), 0.64)
    frond_tip = make_mat("PalmFrondTip", (0.28, 0.54, 0.22, 1.0), 0.62)
    nut_mat = make_mat("Coconut", (0.26, 0.17, 0.09, 1.0), 0.85)

    segs = 15
    h_step = 0.40
    prev_pt = Vector((0.0, 0.0, 0.0))
    for i in range(segs):
        t = i / (segs - 1)
        next_pt = Vector((math.sin(t * 1.35) * 0.42, math.cos(t * 1.05) * 0.12 - 0.12, (i + 1) * h_step))
        r_bot = 0.29 * (1.0 - 0.50 * t)
        r_top = 0.24 * (1.0 - 0.50 * t)
        seg_obj = add_limb_capsule(f"TrunkRing_{i}", prev_pt, next_pt, r_bot, r_top, bark if i % 2 == 0 else bark_dark, 10)
        seg_obj.name = f"Trunk_{i}"
        prev_pt = next_pt

    crown = prev_pt
    # Fibrous crownshaft & coconut cluster
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=0.22, location=crown + Vector((0, 0, 0.04)))
    shaft = bpy.context.active_object
    shaft.scale = (1.0, 1.0, 1.3)
    bpy.ops.object.transform_apply(scale=True)
    assign_mat(shaft, bark_dark)
    for ci in range(4):
        ca = ci * (math.tau / 4.0) + 0.4
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=0.09, location=crown + Vector((math.cos(ca) * 0.18, math.sin(ca) * 0.18, -0.06)))
        assign_mat(bpy.context.active_object, nut_mat)

    # 18 broad arched V-folded palm fronds with flat leaf blades
    mesh = bpy.data.meshes.new("PalmFronds")
    frond_obj = bpy.data.objects.new("PalmFronds", mesh)
    bpy.context.collection.objects.link(frond_obj)
    frond_obj.data.materials.append(frond_dark)
    frond_obj.data.materials.append(frond_mid)
    frond_obj.data.materials.append(frond_tip)
    bm = bmesh.new()

    rings = [(7, 0.55, 1.95, 0.35), (6, 0.18, 2.35, 0.72), (5, -0.18, 2.05, 1.05)]
    for ring_idx, (count, lift_mul, reach_base, droop_mul) in enumerate(rings):
        for f in range(count):
            az = f * (math.tau / count) + ring_idx * 0.42
            reach = reach_base + ((f + ring_idx) % 2) * 0.25
            dir_xy = Vector((math.cos(az), math.sin(az), 0.0))
            side = Vector((-dir_xy.y, dir_xy.x, 0.0))
            mat_idx = 2 if ring_idx == 0 else (1 if ring_idx == 1 else 0)

            steps = 7
            spine_pts = []
            for k in range(steps + 1):
                u = k / steps
                z_off = math.sin(u * math.pi * 0.78) * (0.65 * lift_mul + 0.38) - (u * u) * droop_mul
                spine_pts.append(crown + dir_xy * (u * reach) + Vector((0, 0, z_off)))

            # Build flat arched central stem + angled paired leaf blades
            for k in range(steps):
                u = (k + 0.5) / steps
                p0, p1 = spine_pts[k], spine_pts[k + 1]
                width_factor = math.sin(max(0.08, u) * math.pi * 0.92)
                blade_w = 0.58 * width_factor
                droop_z = -0.22 * width_factor
                for sgn in (-1.0, 1.0):
                    v0 = bm.verts.new(p0)
                    v1 = bm.verts.new(p1)
                    tip = p0.lerp(p1, 0.85) + side * (sgn * blade_w) + dir_xy * (0.14 * u) + Vector((0, 0, droop_z))
                    vt = bm.verts.new(tip)
                    face = bm.faces.new([v0, v1, vt] if sgn > 0 else [v1, v0, vt])
                    face.material_index = mat_idx

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    export_rooted_glb("palm_tree.glb")


def build_street_tree() -> None:
    clear_scene()
    bark = make_mat("TreeBark", (0.33, 0.23, 0.16, 1.0), 0.92)
    leaf_dark = make_mat("LeafDark", (0.14, 0.34, 0.14, 1.0), 0.80)
    leaf_mid = make_mat("LeafMid", (0.21, 0.44, 0.17, 1.0), 0.76)
    leaf_sun = make_mat("LeafSun", (0.30, 0.54, 0.22, 1.0), 0.74)

    # Flared root base + tapered organic trunk splitting into 5 major limbs & sub-branches
    add_limb_capsule("RootFlare", (0, 0, 0.0), (0, 0, 0.45), 0.32, 0.22, bark, 10)
    add_limb_capsule("TrunkMid", (0, 0, 0.40), (0.06, -0.04, 1.95), 0.22, 0.14, bark, 10)
    limbs = [
        ((0.04, -0.02, 1.72), (-0.98, 0.48, 2.95), 0.10, 0.045),
        ((0.04, -0.02, 1.78), (0.96, -0.42, 3.05), 0.10, 0.045),
        ((0.05, -0.02, 1.85), (0.24, 0.95, 3.12), 0.095, 0.042),
        ((0.03, -0.03, 1.82), (-0.28, -0.92, 2.98), 0.095, 0.042),
        ((0.06, -0.04, 1.92), (0.02, 0.08, 3.35), 0.09, 0.040),
    ]

    leaf_mats = [leaf_dark, leaf_mid, leaf_sun]

    def add_leaf_tuft(center: Vector, radius: float, mat_idx: int, seed: int) -> None:
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=radius, location=center)
        obj = bpy.context.active_object
        # Slightly varied organic flat-ish foliage silhouette (crisp stylized look, NOT smooth green balls!)
        sx = 1.15 + ((seed * 17) % 10) * 0.03
        sy = 1.08 + ((seed * 23) % 10) * 0.03
        sz = 0.62 + ((seed * 13) % 8) * 0.03
        obj.scale = (sx, sy, sz)
        obj.rotation_euler = (
            ((seed * 7) % 5 - 2) * 0.08,
            ((seed * 11) % 5 - 2) * 0.08,
            seed * 0.72,
        )
        bpy.ops.object.transform_apply(rotation=True, scale=True)
        for p in obj.data.polygons:
            p.use_smooth = False
        assign_mat(obj, leaf_mats[mat_idx])

    for i, (p0, p1, r0, r1) in enumerate(limbs):
        add_limb_capsule(f"Branch_{i}", p0, p1, r0, r1, bark, 7)
        vp1 = Vector(p1)
        # 2 secondary twigs per major limb
        for t_i in (-1, 1):
            ang = i * 1.25 + t_i * 0.85
            twig_end = vp1 + Vector((math.cos(ang) * 0.55, math.sin(ang) * 0.55, 0.42))
            add_limb_capsule(f"Twig_{i}_{t_i}", vp1, twig_end, 0.042, 0.020, bark, 5)
            add_leaf_tuft(twig_end + Vector((0, 0, 0.14)), 0.52, 1 if t_i < 0 else 2, i * 10 + t_i + 5)
            add_leaf_tuft(twig_end + Vector((math.cos(ang) * 0.25, math.sin(ang) * 0.25, -0.08)), 0.42, 0, i * 12 + t_i + 9)
        add_leaf_tuft(vp1 + Vector((0, 0, 0.22)), 0.58, 1 if i % 2 else 0, i * 7 + 3)

    # Multi-layered sunlit crown tufts
    add_leaf_tuft(Vector((0.0, 0.0, 3.72)), 0.72, 2, 91)
    add_leaf_tuft(Vector((0.42, -0.25, 3.55)), 0.54, 2, 92)
    add_leaf_tuft(Vector((-0.45, 0.28, 3.52)), 0.56, 1, 93)
    export_rooted_glb("street_tree.glb")


def build_planter_shrub() -> None:
    clear_scene()
    stone = make_mat("PlanterStone", (0.72, 0.68, 0.62, 1.0), 0.86)
    rim_mat = make_mat("PlanterRim", (0.58, 0.30, 0.20, 1.0), 0.82)
    soil = make_mat("Soil", (0.20, 0.14, 0.10, 1.0), 0.95)
    bush_dark = make_mat("ShrubDark", (0.15, 0.36, 0.15, 1.0), 0.80)
    bush_light = make_mat("ShrubLight", (0.24, 0.48, 0.20, 1.0), 0.76)

    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0, 0, 0.24))
    box = bpy.context.active_object
    box.scale = (1.15, 1.15, 0.48)
    bpy.ops.object.transform_apply(scale=True)
    mod = box.modifiers.new("Bevel", "BEVEL")
    mod.width = 0.025
    bpy.ops.object.modifier_apply(modifier=mod.name)
    assign_mat(box, stone)

    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0, 0, 0.50))
    rim = bpy.context.active_object
    rim.scale = (1.24, 1.24, 0.08)
    bpy.ops.object.transform_apply(scale=True)
    assign_mat(rim, rim_mat)

    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0, 0, 0.51))
    s_obj = bpy.context.active_object
    s_obj.scale = (1.02, 1.02, 0.04)
    bpy.ops.object.transform_apply(scale=True)
    assign_mat(s_obj, soil)

    for i in range(7):
        ang = i * math.tau / 7.0
        rad = 0.28 if i < 6 else 0.0
        pos = (math.cos(ang) * rad, math.sin(ang) * rad, 0.68 + (i % 2) * 0.10 + (0.14 if i == 6 else 0.0))
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=0.25 if i < 6 else 0.30, location=pos)
        sh = bpy.context.active_object
        sh.scale = (1.1, 1.05, 0.78)
        sh.rotation_euler = (0.15, -0.12, ang)
        bpy.ops.object.transform_apply(rotation=True, scale=True)
        for p in sh.data.polygons:
            p.use_smooth = False
        assign_mat(sh, bush_dark if i % 2 == 0 else bush_light)
    export_rooted_glb("planter_shrub.glb")


def build_streetlamp() -> None:
    clear_scene()
    iron = make_mat("LampIron", (0.14, 0.16, 0.19, 1.0), 0.38, 0.80)
    bulb = make_mat("LampBulb", (1.0, 0.92, 0.72, 1.0), 0.20, 0.0)
    add_limb_capsule("Base", (0, 0, 0.0), (0, 0, 0.55), 0.16, 0.09, iron, 10)
    add_limb_capsule("Post", (0, 0, 0.55), (0, 0, 4.35), 0.075, 0.052, iron, 10)
    add_limb_capsule("Arm", (0, 0, 4.35), (0, -0.78, 4.65), 0.045, 0.036, iron, 8)
    add_limb_capsule("Hood", (0, -0.78, 4.65), (0, -0.82, 4.52), 0.16, 0.12, iron, 10)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=10, ring_count=8, radius=0.09, location=(0, -0.82, 4.48))
    b_obj = bpy.context.active_object
    smooth_obj(b_obj)
    assign_mat(b_obj, bulb)
    export_rooted_glb("streetlamp.glb")


def main() -> None:
    build_character_human()
    build_palm_tree()
    build_street_tree()
    build_planter_shrub()
    build_streetlamp()


if __name__ == "__main__":
    main()
