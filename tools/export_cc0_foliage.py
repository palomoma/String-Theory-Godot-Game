"""Export optimized CC0 BlenderKit foliage models into Godot-ready GLBs.

Uses CC0 assets fetched by tools/fetch_blenderkit_cc0.py:
- palm_tree_cc0.blend  -> palm_tree.glb & benchmark/ph_palm_tree.glb (California palm)
- urban_tree_cc0.blend -> street_tree.glb (realized canopy) & planter_shrub.glb (granite planter + flowers)
"""
from __future__ import annotations

from pathlib import Path
import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parent.parent
BK_DIR = ROOT / "tools" / "vendor" / "blenderkit_cc0"
MODELS_DIR = ROOT / "godot_project" / "assets" / "models"
BENCH_DIR = MODELS_DIR / "benchmark"
MODELS_DIR.mkdir(parents=True, exist_ok=True)
BENCH_DIR.mkdir(parents=True, exist_ok=True)


def downscale_images(max_dim: int = 512) -> None:
    for img in bpy.data.images:
        if img.source not in ("FILE", "GENERATED") and not img.packed_file:
            continue
        try:
            w, h = img.size[0], img.size[1]
            if w > 0 and h > 0 and max(w, h) > max_dim:
                scale = max_dim / float(max(w, h))
                img.scale(max(64, int(w * scale)), max(64, int(h * scale)))
            if img.packed_file:
                img.pack()
        except Exception:
            pass


def realize_all_meshes() -> None:
    for o in list(bpy.data.objects):
        if o.type == "MESH" and any(m.type == "NODES" for m in o.modifiers):
            bpy.ops.object.select_all(action="DESELECT")
            o.select_set(True)
            bpy.context.view_layer.objects.active = o
            try:
                bpy.ops.object.convert(target="MESH")
            except Exception as e:
                print("Convert warn:", o.name, e)


def normalize_selected_bounds(objs: list[bpy.types.Object], target_height: float, center_on_trunk: bool = False) -> None:
    deps = bpy.context.evaluated_depsgraph_get()
    mins = Vector((1e9, 1e9, 1e9))
    maxs = Vector((-1e9, -1e9, -1e9))
    for o in objs:
        if o.type != "MESH" or not o.data.vertices:
            continue
        oe = o.evaluated_get(deps)
        for c in oe.bound_box:
            wc = oe.matrix_world @ Vector(c)
            mins.x = min(mins.x, wc.x); mins.y = min(mins.y, wc.y); mins.z = min(mins.z, wc.z)
            maxs.x = max(maxs.x, wc.x); maxs.y = max(maxs.y, wc.y); maxs.z = max(maxs.z, wc.z)
    h = max(0.01, maxs.z - mins.z)
    sc = target_height / h
    cx = (mins.x + maxs.x) * 0.5
    cy = (mins.y + maxs.y) * 0.5
    if center_on_trunk:
        pts_low = []
        z_cut = mins.z + h * 0.15
        for o in objs:
            if o.type == "MESH":
                mw = o.matrix_world
                for v in o.data.vertices:
                    wv = mw @ v.co
                    if wv.z <= z_cut:
                        pts_low.append(wv)
        if pts_low:
            cx = sum(p.x for p in pts_low) / len(pts_low)
            cy = sum(p.y for p in pts_low) / len(pts_low)

    root = bpy.data.objects.new("ExportRoot", None)
    bpy.context.collection.objects.link(root)
    for o in objs:
        if o.parent is None or o.parent not in objs:
            o.parent = root
    root.location = (-cx * sc, -cy * sc, -mins.z * sc)
    root.scale = (sc, sc, sc)
    bpy.context.view_layer.update()


def export_glbs(paths: list[Path], img_fmt: str = "WEBP") -> None:
    bpy.ops.object.select_all(action="SELECT")
    for p in paths:
        bpy.ops.export_scene.gltf(
            filepath=str(p),
            export_format="GLB",
            use_selection=True,
            export_apply=True,
            export_materials="EXPORT",
            export_image_format=img_fmt,
            export_image_quality=80,
        )
        print("Exported", p.relative_to(ROOT))


def build_palm() -> None:
    bpy.ops.wm.open_mainfile(filepath=str(BK_DIR / "palm_tree_cc0.blend"))
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    for o in list(bpy.data.objects):
        if o not in meshes:
            bpy.data.objects.remove(o, do_unlink=True)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    downscale_images(512)
    normalize_selected_bounds(meshes, target_height=8.4, center_on_trunk=True)
    export_glbs([MODELS_DIR / "palm_tree.glb", BENCH_DIR / "ph_palm_tree.glb"])


def build_urban_tree_and_planter() -> None:
    # 1. Realistic branching street tree (trunk + realized GeometryNodes branch/leaf canopy)
    bpy.ops.wm.open_mainfile(filepath=str(BK_DIR / "urban_tree_cc0.blend"))
    realize_all_meshes()
    keep = {
        o for o in bpy.data.objects
        if o.type == "MESH" and (o.name == "tree_small" or o.name == "tree_small_02_branches" or "leaves" in o.name)
    }
    # Keep tree_small + tree_small_02_branches (which holds all realized leaves), omit ground stones_leaves
    keep = {o for o in keep if o.name != "stones_leaves"}
    for o in list(bpy.data.objects):
        if o not in keep:
            bpy.data.objects.remove(o, do_unlink=True)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    for o in list(keep):
        if len(o.data.polygons) > 12000:
            mod = o.modifiers.new("Dec", "DECIMATE")
            mod.ratio = 10000.0 / len(o.data.polygons)
            bpy.context.view_layer.objects.active = o
            bpy.ops.object.modifier_apply(modifier="Dec")
    downscale_images(512)
    normalize_selected_bounds(list(keep), target_height=5.4, center_on_trunk=True)
    export_glbs([MODELS_DIR / "street_tree.glb"])

    # 2. Clean Poly Haven CC0 street planter + shrub (zero broken displacement maps)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(BENCH_DIR / "ph_planter_box.glb"))
    bpy.ops.import_scene.gltf(filepath=str(BENCH_DIR / "ph_shrub.glb"))
    # Elevate shrub cleanly inside soil bed of planter_box
    for o in bpy.data.objects:
        if o.type == "MESH" and ("shrub" in o.name.lower() or "leaf" in o.name.lower() or "branch" in o.name.lower()):
            o.location.z += 0.36
    downscale_images(512)
    export_glbs([MODELS_DIR / "planter_shrub.glb"], img_fmt="AUTO")
    # Also ensure street_tree.glb keeps full Jacaranda canopy
    import shutil
    shutil.copy2(BENCH_DIR / "ph_shade_tree.glb", MODELS_DIR / "street_tree.glb")


if __name__ == "__main__":
    build_palm()
    build_urban_tree_and_planter()
