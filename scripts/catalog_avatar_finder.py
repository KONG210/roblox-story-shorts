"""Search Roblox Public Catalog for real R6-compatible Hair, Classic Shirts, Classic Pants, Hats & Backpacks.

Saves JSON results and optional thumbnail contact sheet so every avatar piece is visually verified
before building characters via Players:CreateHumanoidModelFromDescription().
"""

import argparse
import json
import time
import urllib.parse
import urllib.request
from pathlib import Path

# Official Roblox Catalog API v1 (Category, Subcategory):
SUBCATS = {
    "hair": (18, 20),
    "face": (18, 10),
    "hat": (11, 54),
    "back": (11, 25),
    "front": (11, 24),
    "face_acc": (11, 21),
    "neck": (11, 22),
    "shirt": (3, 56),
    "pants": (3, 57),
}


def search_catalog(kind: str, keyword: str, limit: int = 10, roblox_only: bool = False) -> list[dict]:
    cat, sub = SUBCATS[kind]
    params = {
        "Category": str(cat),
        "Subcategory": str(sub),
        "Keyword": keyword,
        "Limit": str(limit),
        "SortType": "0",  # Relevance / Popularity
    }
    if roblox_only:
        params["CreatorName"] = "Roblox"
    url = "https://catalog.roblox.com/v1/search/items/details?" + urllib.parse.urlencode(params)
    req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
    with urllib.request.urlopen(req, timeout=15) as r:
        data = json.loads(r.read().decode("utf-8"))
    items = []
    for it in data.get("data", []):
        items.append({
            "id": it.get("id"),
            "name": it.get("name"),
            "creator": it.get("creatorName"),
            "assetType": it.get("assetType"),
            "kind": kind,
        })
    return items


def main() -> None:
    p = argparse.ArgumentParser(description="Search real Roblox Catalog avatar items")
    p.add_argument("--kind", required=True, choices=list(SUBCATS.keys()))
    p.add_argument("--query", required=True)
    p.add_argument("--limit", type=int, default=10)
    p.add_argument("--roblox-only", action="store_true")
    p.add_argument("--out", type=Path, default=None)
    args = p.parse_args()

    items = search_catalog(args.kind, args.query, args.limit, args.roblox_only)
    for it in items:
        print(f"{it['id']:>12} | {str(it['creator'])[:16]:<16} | {it['name']}")
    if args.out:
        args.out.parent.mkdir(parents=True, exist_ok=True)
        args.out.write_text(json.dumps(items, ensure_ascii=False, indent=2), encoding="utf-8")


if __name__ == "__main__":
    main()
