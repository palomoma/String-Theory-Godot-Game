"""Build stylized-realist rigged characters from Quaternius CC0 bases & UAL animations.

Source assets (CC0 1.0 Public Domain, see tools/vendor/quaternius_cc0/LICENSE_CC0.txt):
  - woman_suit.glb, woman_casual.glb, man_casual.glb, man_suit.glb
  - AnimationLibrary_Godot_Standard.gltf (Idle_Loop, Walk_Loop, Idle_Talking_Loop)

Outputs in godot_project/assets/models/:
  - character_female_suit.glb   (Dr. Anita Penkova + formal female preset, w/ glasses option)
  - character_female_casual.glb (Katrina, Stephanie + casual female preset)
  - character_male_casual.glb   (Andrew + casual male preset)
  - character_male_suit.glb     (formal male preset)
"""

from __future__ import annotations

import math
from pathlib import Path
import bpy
import bmesh
from mathutils import Euler, Matrix, Quaternion, Vector

ROOT_DIR = Path(__file__).resolve().parent.parent
VENDOR_DIR = ROOT_DIR / "tools" / "vendor" / "quaternius_cc0"
OUT_DIR = ROOT_DIR / "godot_project" / "assets" / "models"
OUT_DIR.mkdir(parents=True, exist_ok=True)


# Bone mapping: Target (modular_men/women) <- Source (UAL Godot Standard)
BONE_MAP: dict[str, str] = {
    "Hips": "DEF-hips",
    "Abdomen": "DEF-spine.001",
    "Torso": "DEF-spine.002",
    "Chest": "DEF-spine.003",
    "Neck": "DEF-neck",
    "Head": "DEF-head",
    "Shoulder.L": "DEF-shoulder.L",
    "UpperArm.L": "DEF-upper_arm.L",
    "LowerArm.L": "DEF-forearm.L",
    "Hand.L": "DEF-hand.L",
    "Shoulder.R": "DEF-shoulder.R",
    "UpperArm.R": "DEF-upper_arm.R",
    "LowerArm.R": "DEF-forearm.R",
    "Hand.R": "DEF-hand.R",
    "UpperLeg.L": "DEF-thigh.L",
    "LowerLeg.L": "DEF-shin.L",
    "Foot.L": "DEF-foot.L",
    "UpperLeg.R": "DEF-thigh.R",
    "LowerLeg.R": "DEF-shin.R",
    "Foot.R": "DEF-foot.R",
}


def make_mat(name: str, rgba: tuple[float, float, float, float], roughness: float = 0.65, metallic: float = 0.0) -> bpy.types.Material:
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = rgba
        bsdf.inputs["Roughness"].default_value = roughness
        bsdf.inputs["Metallic"].default_value = metallic
    return mat


def standardize_materials(arm_obj: bpy.types.Object, profile: str) -> None:
    """Rename & smooth materials so StylizedCharacter can tint Skin/Hair/Jacket/Shirt/Pants/Shoes."""
    m_skin = make_mat("Mat_Skin", (0.89, 0.72, 0.60, 1.0), 0.58)
    m_skin_dk = make_mat("Mat_SkinDark", (0.76, 0.58, 0.46, 1.0), 0.62)
    m_hair = make_mat("Mat_Hair", (0.18, 0.12, 0.09, 1.0), 0.72)
    m_brows = make_mat("Mat_Brows", (0.14, 0.10, 0.08, 1.0), 0.72)
    m_eyes = make_mat("Mat_Eyes", (0.06, 0.07, 0.09, 1.0), 0.18)
    m_jacket = make_mat("Mat_Jacket", (0.20, 0.34, 0.54, 1.0), 0.76)
    m_shirt = make_mat("Mat_Shirt", (0.90, 0.91, 0.93, 1.0), 0.80)
    m_pants = make_mat("Mat_Pants", (0.17, 0.20, 0.26, 1.0), 0.82)
    m_shoes = make_mat("Mat_Shoes", (0.11, 0.11, 0.13, 1.0), 0.48)
    m_shoe_trim = make_mat("Mat_ShoeTrim", (0.90, 0.91, 0.93, 1.0), 0.65)

    for obj in bpy.data.objects:
        if obj.type != "MESH":
            continue
        if obj.name.startswith("Icosphere"):
            bpy.data.objects.remove(obj, do_unlink=True)
            continue

        # Smooth shading for stylized-realist surfaces
        for p in obj.data.polygons:
            p.use_smooth = True

        oname = obj.name.lower()
        slots = obj.data.materials
        for i, mat in enumerate(slots):
            mname = (mat.name if mat else "").split(".")[0]
            new_mat = None
            if mname == "Skin":
                new_mat = m_skin
            elif mname == "Skin_Darker":
                new_mat = m_skin_dk
            elif mname in ("Hair", "Hair_Blond"):
                new_mat = m_hair
            elif mname in ("Hair_Brown", "Eyebrows"):
                new_mat = m_brows
            elif mname in ("Eye", "Brown"):
                new_mat = m_eyes
            elif "legs" in oname:
                new_mat = m_pants
            elif "feet" in oname:
                if mname == "White":
                    new_mat = m_shoe_trim
                else:
                    new_mat = m_shoes
            elif "body" in oname:
                if mname in ("White",):
                    new_mat = m_jacket if profile == "woman_casual" else m_shirt
                elif mname in ("Black", "Suit", "LightBrown", "Purple"):
                    new_mat = m_jacket
                elif mname == "Tie":
                    new_mat = m_shirt
            if new_mat is not None:
                slots[i] = new_mat

        # Keep crisp stylized normals on head/face/eyes/brows so features NEVER distort or pinch!
        if "head" in oname:
            for p in obj.data.polygons:
                p.use_smooth = False
        else:
            for p in obj.data.polygons:
                p.use_smooth = True


def add_glasses_to_head(arm_obj: bpy.types.Object) -> None:
    """Add sleek symmetrical glasses positioned strictly from the actual eye mesh bounds."""
    head_bone = arm_obj.data.bones.get("Head")
    if head_bone is None:
        return

    eye_pts: list[Vector] = []
    for obj in bpy.data.objects:
        if obj.type != "MESH" or "head" not in obj.name.lower():
            continue
        mw = obj.matrix_world
        eye_slot_idxs = {
            i for i, m in enumerate(obj.data.materials)
            if m and m.name.startswith("Mat_Eyes")
        }
        if eye_slot_idxs:
            for poly in obj.data.polygons:
                if poly.material_index in eye_slot_idxs:
                    for vi in poly.vertices:
                        eye_pts.append(mw @ obj.data.vertices[vi].co)

    if eye_pts:
        left_pts = [p for p in eye_pts if p.x < 0.0]
        right_pts = [p for p in eye_pts if p.x > 0.0]
        avg_z = sum(p.z for p in eye_pts) / len(eye_pts)
        # Front-most face Y (-Y is forward in Blender before glTF export)
        front_y = min(p.y for p in eye_pts) - 0.018
        if left_pts and right_pts:
            lx = sum(p.x for p in left_pts) / len(left_pts)
            rx = sum(p.x for p in right_pts) / len(right_pts)
            eye_half_x = (abs(lx) + abs(rx)) * 0.5
        else:
            eye_half_x = 0.036
        eye_z = avg_z
    else:
        eye_z = 1.665
        front_y = -0.175
        eye_half_x = 0.036

    m_frame = make_mat("Mat_GlassesFrame", (0.10, 0.09, 0.11, 1.0), 0.22, 0.72)
    parts: list[bpy.types.Object] = []
    for sx in (-1.0, 1.0):
        bpy.ops.mesh.primitive_torus_add(
            major_radius=0.019,
            minor_radius=0.0024,
            major_segments=18,
            minor_segments=6,
            location=(sx * eye_half_x, front_y, eye_z),
            rotation=(math.radians(90.0), 0.0, 0.0),
        )
        rim = bpy.context.active_object
        rim.scale = (1.22, 0.80, 1.0)
        bpy.ops.object.transform_apply(scale=True)
        rim.data.materials.append(m_frame)
        parts.append(rim)

        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(sx * (eye_half_x + 0.025), front_y + 0.056, eye_z + 0.002))
        arm_bar = bpy.context.active_object
        arm_bar.scale = (0.003, 0.112, 0.003)
        bpy.ops.object.transform_apply(scale=True)
        arm_bar.data.materials.append(m_frame)
        parts.append(arm_bar)

    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, front_y - 0.001, eye_z + 0.002))
    bridge = bpy.context.active_object
    bridge.scale = (max(0.012, (eye_half_x - 0.020) * 2.0), 0.0032, 0.0032)
    bpy.ops.object.transform_apply(scale=True)
    bridge.data.materials.append(m_frame)
    parts.append(bridge)

    bpy.ops.object.select_all(action="DESELECT")
    base = parts[0]
    for o in parts:
        o.select_set(True)
    bpy.context.view_layer.objects.active = base
    bpy.ops.object.join()
    base.name = "Glasses"

    # Transform vertices into armature local space so Armature modifier tracks cleanly
    inv = arm_obj.matrix_world.inverted()
    for v in base.data.vertices:
        v.co = inv @ v.co
    base.location = (0, 0, 0)
    base.rotation_euler = (0, 0, 0)
    base.scale = (1, 1, 1)
    base.parent = arm_obj
    base.matrix_parent_inverse.identity()
    vg = base.vertex_groups.new(name="Head")
    vg.add([v.index for v in base.data.vertices], 1.0, "REPLACE")
    mod = base.modifiers.new(name="Armature", type="ARMATURE")
    mod.object = arm_obj


def bake_retargeted_animations(tgt_arm: bpy.types.Object) -> None:
    """Bake grounded Idle, Walk, and Talk NLA tracks tailored to Quaternius modular bone axes."""
    tgt_arm.animation_data_clear()
    tgt_arm.animation_data_create()
    bpy.context.view_layer.objects.active = tgt_arm
    bpy.ops.object.mode_set(mode="POSE")
    p_bones = tgt_arm.pose.bones
    for pb in p_bones:
        pb.rotation_mode = "XYZ"

    def set_rot(name: str, rx: float, ry: float, rz: float) -> None:
        pb = p_bones.get(name)
        if pb:
            pb.rotation_euler = (rx, ry, rz)

    def make_cycle(act_name: str, frames_total: int, key_fn) -> None:
        act = bpy.data.actions.new(name=act_name)
        tgt_arm.animation_data.action = act
        for f in range(0, frames_total + 1, 2):
            bpy.context.scene.frame_set(f)
            for pb in p_bones:
                pb.location = (0.0, 0.0, 0.0)
                pb.rotation_euler = (0.0, 0.0, 0.0)
            key_fn(f / frames_total)
            for pb in p_bones:
                pb.keyframe_insert(data_path="rotation_euler", frame=f)
        track = tgt_arm.animation_data.nla_tracks.new()
        track.name = act_name
        strip = track.strips.new(act_name, 0, act)
        strip.name = act_name
        tgt_arm.animation_data.action = None

    def idle_keys(u: float) -> None:
        s = math.sin(u * math.tau)
        set_rot("Chest", 0.025 * s, 0.0, 0.0)
        set_rot("Head", -0.02 * s, 0.04 * math.sin(u * math.tau), 0.0)
        set_rot("Shoulder.L", -0.10, 0.0, 0.0)
        set_rot("Shoulder.R", -0.10, 0.0, 0.0)
        set_rot("UpperArm.L", -1.26, 0.0, -0.06 - 0.03 * s)
        set_rot("UpperArm.R", -1.26, 0.0, 0.06 + 0.03 * s)
        set_rot("LowerArm.L", 0.0, 0.0, -0.18)
        set_rot("LowerArm.R", 0.0, 0.0, 0.18)
        set_rot("UpperLeg.L", 0.0, 0.0, -0.02)
        set_rot("UpperLeg.R", 0.0, 0.0, 0.02)

    def walk_keys(u: float) -> None:
        s = math.sin(u * math.tau)
        set_rot("Chest", 0.03, 0.06 * s, 0.0)
        set_rot("Shoulder.L", -0.10, 0.0, 0.0)
        set_rot("Shoulder.R", -0.10, 0.0, 0.0)
        set_rot("UpperArm.L", -1.26, 0.0, -0.28 * s)
        set_rot("UpperArm.R", -1.26, 0.0, -0.28 * s)
        set_rot("LowerArm.L", 0.0, 0.0, -0.24 - max(0.0, -0.16 * s))
        set_rot("LowerArm.R", 0.0, 0.0, 0.24 + max(0.0, 0.16 * s))
        set_rot("UpperLeg.L", 0.38 * s, 0.0, 0.0)
        set_rot("UpperLeg.R", -0.38 * s, 0.0, 0.0)
        set_rot("LowerLeg.L", -max(0.0, -0.50 * s), 0.0, 0.0)
        set_rot("LowerLeg.R", -max(0.0, 0.50 * s), 0.0, 0.0)

    def talk_keys(u: float) -> None:
        s = math.sin(u * math.tau)
        c = math.cos(u * math.tau * 2.0)
        set_rot("Chest", 0.03 * c, 0.04 * s, 0.0)
        set_rot("Head", 0.05 * c, 0.09 * s, 0.0)
        set_rot("Shoulder.L", -0.10, 0.0, 0.0)
        set_rot("Shoulder.R", -0.10, 0.0, 0.0)
        set_rot("UpperArm.L", -1.05 + 0.08 * s, 0.0, -0.32 - 0.10 * c)
        set_rot("LowerArm.L", 0.0, 0.0, -0.78 - 0.16 * c)
        set_rot("UpperArm.R", -1.12 - 0.08 * s, 0.0, 0.26 + 0.08 * c)
        set_rot("LowerArm.R", 0.0, 0.0, 0.68 + 0.14 * s)

    def _pose_guitar_hands(strum: float, fret_shift: float) -> None:
        # Left fretting arm: reaches neck ~fret 5; Hand.L twisted palm-up toward neck back; ax=0 curls fingers down!
        set_rot("Shoulder.L", -0.08, 0.0, 0.0)
        set_rot("UpperArm.L", -0.69 + fret_shift * 0.03, -0.24, 0.30)
        set_rot("LowerArm.L", 0.0, 0.0, -1.21)
        set_rot("Hand.L", 0.25, 1.35, -0.22)
        for fn in ("Index", "Middle", "Ring", "Pinky"):
            set_rot(f"{fn}2.L", -0.62, 0.0, 0.0)
            set_rot(f"{fn}3.L", -0.78, 0.0, 0.0)
            set_rot(f"{fn}4.L", -0.45, 0.0, 0.0)
        set_rot("Thumb2.L", -0.30, 0.25, 0.15)
        set_rot("Thumb3.L", -0.25, 0.0, 0.0)

        # Right picking arm: elbow angled over Strat forearm contour, Hand.R positioned right over strings/pickups
        set_rot("Shoulder.R", -0.08, 0.0, -0.05)
        set_rot("UpperArm.R", -1.48, 0.42, 0.26)
        set_rot("LowerArm.R", -0.46 + strum * 0.06, -0.78, 0.80 + strum * 0.16)
        set_rot("Hand.R", -0.22 + strum * 0.16, 0.18, -0.16)
        for fn in ("Index", "Middle", "Ring", "Pinky"):
            set_rot(f"{fn}2.R", -0.58, 0.0, 0.0)
            set_rot(f"{fn}3.R", -0.68, 0.0, 0.0)
        set_rot("Thumb2.R", -0.28, -0.18, 0.0)

    def guitar_hold_keys(u: float) -> None:
        s = math.sin(u * math.tau)
        set_rot("Chest", 0.02 * s, 0.015 * s, 0.0)
        set_rot("Head", -0.03 + 0.02 * s, -0.08, 0.0)
        _pose_guitar_hands(strum=0.04 * s, fret_shift=0.0)

    def guitar_play_keys(u: float) -> None:
        s = math.sin(u * math.tau)
        s2 = math.sin(u * math.tau * 2.0)
        set_rot("Torso", 0.02, 0.04 * s, 0.0)
        set_rot("Chest", 0.035 * s2, 0.05 * s, 0.02 * s)
        set_rot("Head", 0.08 + 0.045 * s2, 0.06 * s, 0.03 * s)
        _pose_guitar_hands(strum=s2, fret_shift=s)

    make_cycle("Idle", 48, idle_keys)
    make_cycle("Walk", 32, walk_keys)
    make_cycle("Talk", 48, talk_keys)
    make_cycle("Guitar_Hold", 48, guitar_hold_keys)
    make_cycle("Guitar_Play", 40, guitar_play_keys)
    bpy.ops.object.mode_set(mode="OBJECT")

    for act in list(bpy.data.actions):
        if act.name not in ("Idle", "Walk", "Talk", "Guitar_Hold", "Guitar_Play"):
            bpy.data.actions.remove(act)


def build_fp_guitar_arms() -> None:
    """Extract clean sculpted sleeved forearms & articulated 5-finger hands for First-Person POV."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(VENDOR_DIR / "man_suit.glb"))
    arm_obj = next((o for o in bpy.data.objects if o.type == "ARMATURE"), None)
    if arm_obj is None:
        return
    standardize_materials(arm_obj, "man_suit")

    keep_groups = {
        "LowerArm.L", "Hand.L", "Index2.L", "Index3.L", "Index4.L",
        "Middle2.L", "Middle3.L", "Middle4.L", "Ring2.L", "Ring3.L", "Ring4.L",
        "Pinky2.L", "Pinky3.L", "Pinky4.L", "Thumb2.L", "Thumb3.L",
        "LowerArm.R", "Hand.R", "Index2.R", "Index3.R", "Index4.R",
        "Middle2.R", "Middle3.R", "Middle4.R", "Ring2.R", "Ring3.R", "Ring4.R",
        "Pinky2.R", "Pinky3.R", "Pinky4.R", "Thumb2.R", "Thumb3.R",
    }

    body_obj = None
    for obj in list(bpy.data.objects):
        if obj.type != "MESH":
            continue
        if "body" not in obj.name.lower():
            bpy.data.objects.remove(obj, do_unlink=True)
        else:
            body_obj = obj
    if body_obj is None:
        return

    # Keep only forearm & articulated hand vertices; delete torso/shoulder caps cleanly
    vg_idx_keep = {g.index for g in body_obj.vertex_groups if g.name in keep_groups}
    upper_idx = {g.index for g in body_obj.vertex_groups if g.name in ("UpperArm.L", "UpperArm.R")}
    bm = bmesh.new()
    bm.from_mesh(body_obj.data)
    bm.verts.ensure_lookup_table()
    mesh_verts = body_obj.data.vertices
    del_verts = []
    for i, mv in enumerate(mesh_verts):
        w_keep = sum(g.weight for g in mv.groups if g.group in vg_idx_keep)
        w_up = sum(g.weight for g in mv.groups if g.group in upper_idx)
        if w_keep < 0.45 or w_up > 0.35:
            del_verts.append(bm.verts[i])
    if del_verts:
        bmesh.ops.delete(bm, geom=del_verts, context="VERTS")
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.00012)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(body_obj.data)
    bm.free()
    for p in body_obj.data.polygons:
        p.use_smooth = True

    bake_retargeted_animations(arm_obj)

    bpy.ops.object.select_all(action="SELECT")
    out_path = OUT_DIR / "fp_guitar_arms.glb"
    bpy.ops.export_scene.gltf(
        filepath=str(out_path),
        export_format="GLB",
        use_selection=True,
        export_animations=True,
        export_nla_strips=True,
        export_materials="EXPORT",
    )
    print(f"Exported {out_path}")


def build_variant(src_file: str, out_file: str, profile: str, with_glasses: bool = False) -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(VENDOR_DIR / src_file))

    arm_obj = None
    for obj in bpy.data.objects:
        if obj.type == "ARMATURE":
            arm_obj = obj
            break
    if arm_obj is None:
        raise RuntimeError(f"No armature in {src_file}")

    standardize_materials(arm_obj, profile)
    if with_glasses:
        add_glasses_to_head(arm_obj)
    bake_retargeted_animations(arm_obj)

    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(
        filepath=str(OUT_DIR / out_file),
        export_format="GLB",
        use_selection=True,
        export_animations=True,
        export_nla_strips=True,
        export_materials="EXPORT",
    )
    print(f"Exported {OUT_DIR / out_file}")


def main() -> None:
    build_variant("woman_suit.glb", "character_female_suit.glb", "woman_suit", with_glasses=True)
    build_variant("woman_casual.glb", "character_female_casual.glb", "woman_casual", with_glasses=False)
    build_variant("man_casual.glb", "character_male_casual.glb", "man_casual", with_glasses=False)
    build_variant("man_suit.glb", "character_male_suit.glb", "man_suit", with_glasses=False)
    # Keep character_human.glb synced as man_casual alias for compatibility
    build_variant("man_casual.glb", "character_human.glb", "man_casual", with_glasses=False)
    build_fp_guitar_arms()


if __name__ == "__main__":
    main()
