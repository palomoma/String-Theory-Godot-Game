"""Download 1K CC0 PBR texture sets, HDRI, and 1K glTF models from Poly Haven API."""
from __future__ import annotations

import json
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
VENDOR_PH = ROOT / "tools" / "vendor" / "polyhaven"
PBR_DIR = ROOT / "godot_project" / "assets" / "textures" / "pbr"
HDR_DIR = ROOT / "godot_project" / "assets" / "hdri"
VENDOR_PH.mkdir(parents=True, exist_ok=True)
PBR_DIR.mkdir(parents=True, exist_ok=True)
HDR_DIR.mkdir(parents=True, exist_ok=True)

HEADERS = {"User-Agent": "StringTheoryThermalFrontiers/1.0 (USC AME 310 Educational Project)"}

TEXTURES = {
    "asphalt": "asphalt_02",
    "concrete": "brushed_concrete",
    "brick": "brick_wall_005",
    "stucco": "grey_plaster",
    "hardwood": "laminate_floor_02",
    "tile": "checkered_pavement_tiles",
    "fabric": "cotton_jersey",
    "leather": "brown_leather",
    "guitar_wood": "wood_floor",
    "metal_steel": "metal_plate",
    "grass": "grass_ground",
    "tonewood_maple": "white_maple_veneer",
    "tonewood_rosewood": "rosewood_veneer1",
    "tonewood_mahogany": "sapele_veneer",
    "tonewood_flame": "flamed_black_veneer",
    "tonewood_spruce": "fine_grained_wood",
    "tonewood_walnut": "american_walnut_veneer",
    "bark": "palm_tree_bark",
    "bark_shade": "tree_bark_03",
    "painted_wall": "white_stucco_02",
    "soil": "farm_soil",
    "leaves": "forest_leaves_02",
}

MODELS = {
    "ph_palm_tree": "island_tree_01",
    "ph_shade_tree": "jacaranda_tree",
    "ph_street_lamp": "street_lamp_01",
    "ph_street_bench": "modular_street_seating",
    "ph_fire_hydrant": "fire_hydrant",
    "ph_planter_box": "planter_box_01",
    "ph_shrub": "shrub_01",
    "ph_sofa": "sofa_03",
    "ph_coffee_table": "modern_coffee_table_01",
    "ph_desk": "metal_office_desk",
    "ph_desk_lamp": "desk_lamp_arm_01",
    "ph_lounge_chair": "mid_century_lounge_chair",
    "ph_potted_plant": "potted_plant_02",
    "ph_bookshelf": "wooden_bookshelf_worn",
}

HDRIS = {
    "socal_day_1k.hdr": "citrus_orchard_puresky",
}


def fetch_json(url: str) -> dict:
    req = urllib.request.Request(url, headers=HEADERS)
    with urllib.request.urlopen(req, timeout=30) as resp:
        return json.loads(resp.read().decode("utf-8"))


def download_file(url: str, dest: Path) -> None:
    if dest.exists() and dest.stat().st_size > 0:
        return
    dest.parent.mkdir(parents=True, exist_ok=True)
    req = urllib.request.Request(url, headers=HEADERS)
    with urllib.request.urlopen(req, timeout=60) as resp:
        dest.write_bytes(resp.read())


def main() -> None:
    manifest: dict = {"textures": {}, "models": {}, "hdris": {}}
    all_tex = fetch_json("https://api.polyhaven.com/assets?t=textures")
    all_mod = fetch_json("https://api.polyhaven.com/assets?t=models")
    all_hdr = fetch_json("https://api.polyhaven.com/assets?t=hdris")

    # 1. PBR Textures (1K JPG/PNG: Diffuse, Normal GL, Roughness, AO)
    for local_name, ph_id in TEXTURES.items():
        info = all_tex.get(ph_id, {})
        files = fetch_json(f"https://api.polyhaven.com/files/{ph_id}")
        out_sub = PBR_DIR / local_name
        out_sub.mkdir(parents=True, exist_ok=True)
        saved_maps = {}
        for map_key, out_stem in [("Diffuse", "albedo"), ("nor_gl", "normal"), ("Rough", "roughness"), ("AO", "ao")]:
            entry = files.get(map_key, {}).get("1k", {})
            fmt_dict = entry.get("jpg") or entry.get("png")
            if not fmt_dict:
                continue
            ext = "jpg" if "jpg" in entry else "png"
            dest = out_sub / f"{out_stem}.{ext}"
            download_file(fmt_dict["url"], dest)
            saved_maps[out_stem] = str(dest.relative_to(ROOT)).replace("\\", "/")
        manifest["textures"][local_name] = {
            "polyhaven_id": ph_id,
            "url": f"https://polyhaven.com/a/{ph_id}",
            "authors": info.get("authors", {}),
            "license": "CC0 1.0 Universal",
            "maps": saved_maps,
        }
        print(f"Texture {local_name} ({ph_id}): {list(saved_maps.keys())}")

    # 2. 1K glTF Models + linked .bin & textures -> tools/vendor/polyhaven/<local_name>/
    for local_name, ph_id in MODELS.items():
        info = all_mod.get(ph_id, {})
        files = fetch_json(f"https://api.polyhaven.com/files/{ph_id}")
        gltf_1k = files.get("gltf", {}).get("1k", {}).get("gltf")
        if not gltf_1k:
            print(f"WARNING: No 1k glTF for {ph_id}")
            continue
        mod_dir = VENDOR_PH / local_name
        mod_dir.mkdir(parents=True, exist_ok=True)
        gltf_path = mod_dir / f"{ph_id}_1k.gltf"
        download_file(gltf_1k["url"], gltf_path)
        for inc_rel, inc_info in gltf_1k.get("include", {}).items():
            download_file(inc_info["url"], mod_dir / inc_rel)
        manifest["models"][local_name] = {
            "polyhaven_id": ph_id,
            "url": f"https://polyhaven.com/a/{ph_id}",
            "authors": info.get("authors", {}),
            "license": "CC0 1.0 Universal",
            "gltf_path": str(gltf_path.relative_to(ROOT)).replace("\\", "/"),
        }
        print(f"Model {local_name} ({ph_id}) downloaded.")

    # 3. 1K Daylight HDRI
    for fname, ph_id in HDRIS.items():
        info = all_hdr.get(ph_id, {})
        files = fetch_json(f"https://api.polyhaven.com/files/{ph_id}")
        hdr_1k = files.get("hdri", {}).get("1k", {}).get("hdr")
        if hdr_1k:
            dest = HDR_DIR / fname
            download_file(hdr_1k["url"], dest)
            manifest["hdris"][fname] = {
                "polyhaven_id": ph_id,
                "url": f"https://polyhaven.com/a/{ph_id}",
                "authors": info.get("authors", {}),
                "license": "CC0 1.0 Universal",
            }
            print(f"HDRI {fname} ({ph_id}) downloaded.")

    (VENDOR_PH / "manifest_polyhaven.json").write_text(json.dumps(manifest, indent=2), encoding="utf-8")
    print("Poly Haven CC0 fetch complete.")


if __name__ == "__main__":
    main()
