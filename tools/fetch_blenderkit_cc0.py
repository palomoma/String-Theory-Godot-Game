import json
import uuid
import urllib.parse
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
VENDOR_BK = ROOT / "tools" / "vendor" / "blenderkit_cc0"
VENDOR_BK.mkdir(parents=True, exist_ok=True)

TARGETS = {
    "a0afd1bf-1b58-4123-b197-b5f90d239097": ("palm_tree_cc0", "palm"),
    "8775e08b-6ac7-4af3-86ad-9f3d56d65afd": ("urban_tree_cc0", "tree"),
    "73aaeeda-0e93-41de-8145-dccb68ee919f": ("hh_guitar_stand_cc0", "guitar"),
    "f29d35dc-78af-46db-b9b9-50064ea02dcc": ("classic_guitar_cc0", "guitar"),
    "b4d7afa9-d166-46ae-8ac5-eece3927e477": ("mayones_superstrat_cc0", "guitar"),
    "362941a2-a3cd-41e1-9960-6b179e433348": ("guitar_kitbash_cc0", "guitar"),
}


def get_json(url: str) -> dict:
    req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
    with urllib.request.urlopen(req, timeout=20) as r:
        return json.loads(r.read().decode())


found = {}
for kw in ("guitar", "palm", "tree"):
    u = "https://www.blenderkit.com/api/v1/search/?" + urllib.parse.urlencode(
        {"query": f"{kw} asset_type:model license:cc_zero is_free:true", "page_size": 25}
    )
    for r in get_json(u).get("results", []):
        if r.get("id") in TARGETS:
            found[r["id"]] = r

manifest = []
for asset_id, (slug, _kw) in TARGETS.items():
    info = found.get(asset_id)
    if not info:
        print("NOT FOUND:", slug, asset_id)
        continue
    out_blend = VENDOR_BK / f"{slug}.blend"
    lic = info.get("license")
    name = info.get("name")
    author = (info.get("author") or {}).get("fullName", "")
    if lic != "cc_zero":
        print("SKIP NON-CC0:", slug, lic)
        continue
    dl_entries = [f for f in info.get("files", []) if f.get("downloadUrl")]
    if not dl_entries:
        print("NO DOWNLOAD URL:", slug)
        continue
    dl_api = dl_entries[0]["downloadUrl"]
    dl_meta = get_json(f"{dl_api}?scene_uuid={uuid.uuid4()}")
    file_url = dl_meta.get("filePath")
    print(f"Downloading {slug} ({name} by {author}, CC0)...")
    if not out_blend.exists():
        req = urllib.request.Request(file_url, headers={"User-Agent": "Mozilla/5.0"})
        with urllib.request.urlopen(req, timeout=120) as resp, open(out_blend, "wb") as fh:
            fh.write(resp.read())
    size_mb = out_blend.stat().st_size / (1024 * 1024)
    print(f"  -> {out_blend.name}: {size_mb:.2f} MB")
    manifest.append({
        "slug": slug,
        "id": asset_id,
        "asset_base_id": info.get("assetBaseId"),
        "name": name,
        "author": author,
        "license": "CC0 1.0 Universal",
        "source_url": f"https://www.blenderkit.com/asset-gallery-detail/{info.get('assetBaseId', asset_id)}/",
        "local_file": str(out_blend.relative_to(ROOT)),
        "size_mb": round(size_mb, 2),
    })

(VENDOR_BK / "manifest.json").write_text(json.dumps(manifest, indent=2), encoding="utf-8")
print("Done. Manifest entries:", len(manifest))
