#!/usr/bin/env python3
"""
Local-only Stage A/B stop geocoding & gazette-distance sanity-check pipeline.

NEVER writes to live Supabase. Reads local CSV backups and emits:
  1. stops_geocoded.csv          - full table with confidence/source tags
  2. needs_review_checklist.md   - concise Stage C human-review list
  3. draft_update_stop_coords.sql - review-only SQL draft (not auto-executed)

Usage example:
  python3 tools/geocode_stops.py \
    --stops "../../Docs/v2 data/DB Backups/CSV/stops_rows.csv" \
    --route-stops "../../Docs/v2 data/DB Backups/CSV/route_stops_rows.csv" \
    --routes "../../Docs/v2 data/DB Backups/CSV/routes_rows.csv" \
    --out tools/output \
    --limit 25
"""

from __future__ import annotations

import argparse
import csv
import json
import math
import time
import urllib.parse
import urllib.request
from pathlib import Path
from typing import Any

# Strict viewboxes (west, north, east, south) so OSM matches stay inside the metro.
REGION_VIEWBOXES: dict[str, tuple[float, float, float, float]] = {
    "DHAKA_METRO": (90.28, 23.95, 90.56, 23.62),
    "DHAKA METRO": (90.28, 23.95, 90.56, 23.62),
    "CTG_METRO": (91.70, 22.48, 91.92, 22.24),
    "CTG METRO": (91.70, 22.48, 91.92, 22.24),
}

NOMINATIM_URL = "https://nominatim.openstreetmap.org/search"
USER_AGENT = "JatayatGeocoder/1.0 (local offline data pipeline)"


def haversine_km(lat1: float, lng1: float, lat2: float, lng2: float) -> float:
    r = 6371.0088
    dlat = math.radians(lat2 - lat1)
    dlng = math.radians(lng2 - lng1)
    a = (
        math.sin(dlat / 2) ** 2
        + math.cos(math.radians(lat1))
        * math.cos(math.radians(lat2))
        * math.sin(dlng / 2) ** 2
    )
    return 2 * r * math.asin(math.sqrt(min(1.0, max(0.0, a))))


def parse_json_list(raw: str | None) -> list[str]:
    if not raw:
        return []
    try:
        parsed = json.loads(raw)
        if isinstance(parsed, list):
            return [str(x).strip() for x in parsed if str(x).strip()]
    except json.JSONDecodeError:
        pass
    return []


def in_viewbox(lat: float, lng: float, region: str) -> bool:
    vb = REGION_VIEWBOXES.get(region.upper())
    if not vb:
        return True
    west, north, east, south = vb
    return south <= lat <= north and west <= lng <= east


def load_cache(cache_path: Path) -> dict[str, Any]:
    if cache_path.exists():
        try:
            return json.loads(cache_path.read_text(encoding="utf-8"))
        except json.JSONDecodeError:
            return {}
    return {}


def save_cache(cache_path: Path, cache: dict[str, Any]) -> None:
    cache_path.parent.mkdir(parents=True, exist_ok=True)
    cache_path.write_text(
        json.dumps(cache, ensure_ascii=False, indent=2),
        encoding="utf-8",
    )


def query_nominatim(
    query: str,
    region: str,
    cache: dict[str, Any],
    dry_run: bool,
) -> dict[str, Any] | None:
    cache_key = f"{region.upper()}::{query.strip().lower()}"
    if cache_key in cache:
        return cache[cache_key]
    if dry_run:
        return None

    params: dict[str, str] = {
        "q": f"{query}, Bangladesh",
        "format": "jsonv2",
        "limit": "3",
        "countrycodes": "bd",
    }
    vb = REGION_VIEWBOXES.get(region.upper())
    if vb:
        params["viewbox"] = f"{vb[0]},{vb[1]},{vb[2]},{vb[3]}"
        params["bounded"] = "1"

    url = f"{NOMINATIM_URL}?{urllib.parse.urlencode(params)}"
    req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})

    try:
        with urllib.request.urlopen(req, timeout=12) as resp:
            results = json.loads(resp.read().decode("utf-8"))
    except Exception:
        return None
    finally:
        # Respect Nominatim public usage policy (max 1 req/sec).
        time.sleep(1.1)

    chosen = None
    if results:
        # Prefer transit stops / places before generic roads or shops.
        def rank(item: dict[str, Any]) -> tuple[int, float]:
            cls = str(item.get("class", ""))
            typ = str(item.get("type", ""))
            if typ in {"bus_stop", "platform", "bus_station"}:
                priority = 0
            elif cls in {"place", "highway"}:
                priority = 1
            else:
                priority = 2
            return (priority, -float(item.get("importance", 0.0)))

        results.sort(key=rank)
        top = results[0]
        lat = float(top["lat"])
        lng = float(top["lon"])
        if in_viewbox(lat, lng, region):
            chosen = {
                "lat": lat,
                "lng": lng,
                "display_name": top.get("display_name", ""),
                "type": top.get("type", ""),
            }

    cache[cache_key] = chosen
    return chosen


def interpolate_missing_stops(
    stops_by_id: dict[str, dict[str, Any]],
    route_stops_by_route: dict[str, list[dict[str, Any]]],
) -> None:
    """Stage B1: linearly interpolate stops missing coords between known neighbors."""
    for _route_id, seq_rows in route_stops_by_route.items():
        seq_rows.sort(key=lambda r: int(r["sequence_order"]))
        n = len(seq_rows)
        for i, row in enumerate(seq_rows):
            stop = stops_by_id.get(row["stop_id"])
            if not stop or stop["lat"] is not None:
                continue

            prev_known = None
            for j in range(i - 1, -1, -1):
                cand = stops_by_id.get(seq_rows[j]["stop_id"])
                if cand and cand["lat"] is not None:
                    prev_known = (seq_rows[j], cand)
                    break

            next_known = None
            for j in range(i + 1, n):
                cand = stops_by_id.get(seq_rows[j]["stop_id"])
                if cand and cand["lat"] is not None:
                    next_known = (seq_rows[j], cand)
                    break

            if not prev_known or not next_known:
                continue

            p_row, p_stop = prev_known
            n_row, n_stop = next_known
            d_start = float(p_row["cumulative_distance_km"] or 0.0)
            d_end = float(n_row["cumulative_distance_km"] or 0.0)
            d_cur = float(row["cumulative_distance_km"] or 0.0)
            span = d_end - d_start
            if span <= 0.0 or not (d_start <= d_cur <= d_end):
                continue

            ratio = (d_cur - d_start) / span
            stop["lat"] = round(p_stop["lat"] + ratio * (n_stop["lat"] - p_stop["lat"]), 6)
            stop["lng"] = round(p_stop["lng"] + ratio * (n_stop["lng"] - p_stop["lng"]), 6)
            stop["coord_confidence"] = "interpolated"
            stop["coord_source"] = "interpolated"
            stop["flag_reason"] = (
                f"Interpolated between {p_stop['name_en'] or p_stop['name_bn']} "
                f"and {n_stop['name_en'] or n_stop['name_bn']} ({ratio:.0%})"
            )


def flag_distance_outliers(
    stops_by_id: dict[str, dict[str, Any]],
    route_stops_by_route: dict[str, list[dict[str, Any]]],
    route_codes: dict[str, str],
) -> None:
    """
    Stage B2: physical impossibility check.
    Straight-line distance between two stops can NEVER exceed road distance
    from the gazette (allowing a generous 25% + 0.5 km tolerance for rounding).
    """
    for route_id, seq_rows in route_stops_by_route.items():
        seq_rows.sort(key=lambda r: int(r["sequence_order"]))
        code = route_codes.get(route_id, route_id)
        for i in range(len(seq_rows) - 1):
            r1, r2 = seq_rows[i], seq_rows[i + 1]
            s1 = stops_by_id.get(r1["stop_id"])
            s2 = stops_by_id.get(r2["stop_id"])
            if not s1 or not s2 or s1["lat"] is None or s2["lat"] is None:
                continue

            gazette_km = abs(
                float(r2["cumulative_distance_km"] or 0.0)
                - float(r1["cumulative_distance_km"] or 0.0)
            )
            crow_km = haversine_km(s1["lat"], s1["lng"], s2["lat"], s2["lng"])
            max_plausible = gazette_km * 1.25 + 0.5

            if crow_km > max_plausible:
                reason = (
                    f"{code}: {crow_km:.2f} km straight-line vs {gazette_km:.2f} km gazette "
                    f"(neighbor: {s1['name_en'] or s1['name_bn']} <-> {s2['name_en'] or s2['name_bn']})"
                )
                for stop in (s1, s2):
                    if stop["coord_confidence"] == "auto_matched":
                        stop["coord_confidence"] = "needs_review"
                    existing = stop["flag_reason"]
                    stop["flag_reason"] = f"{existing}; {reason}" if existing else reason


def sql_escape(val: str) -> str:
    return val.replace("'", "''")


def write_outputs(out_dir: Path, stops: list[dict[str, Any]]) -> None:
    out_dir.mkdir(parents=True, exist_ok=True)

    csv_path = out_dir / "stops_geocoded.csv"
    fieldnames = [
        "id",
        "name_bn",
        "name_en",
        "region",
        "lat",
        "lng",
        "coord_confidence",
        "coord_source",
        "flag_reason",
    ]
    with csv_path.open("w", encoding="utf-8", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=fieldnames)
        writer.writeheader()
        for s in stops:
            writer.writerow({k: s.get(k, "") for k in fieldnames})

    review_items = [
        s for s in stops if s["coord_confidence"] in {"needs_review", "interpolated", "missing"}
    ]
    md_path = out_dir / "needs_review_checklist.md"
    lines = [
        "# Stage C Stop Coordinate Review Checklist",
        "",
        f"- Total stops processed: **{len(stops)}**",
        f"- Auto-matched (ready): **{sum(1 for s in stops if s['coord_confidence'] == 'auto_matched')}**",
        f"- Verified (existing): **{sum(1 for s in stops if s['coord_confidence'] == 'verified')}**",
        f"- Interpolated (verify pin): **{sum(1 for s in stops if s['coord_confidence'] == 'interpolated')}**",
        f"- Needs review (outlier): **{sum(1 for s in stops if s['coord_confidence'] == 'needs_review')}**",
        f"- Missing (place manually): **{sum(1 for s in stops if s['coord_confidence'] == 'missing')}**",
        "",
        "| Done | Stop (EN) | Stop (BN) | Region | Status | Current Lat/Lng | Reason |",
        "| :---: | :--- | :--- | :--- | :--- | :--- | :--- |",
    ]
    for s in review_items:
        coords = f"{s['lat']}, {s['lng']}" if s["lat"] is not None else "—"
        lines.append(
            f"| [ ] | {s['name_en'] or '—'} | {s['name_bn']} | {s['region']} | "
            f"`{s['coord_confidence']}` | {coords} | {s['flag_reason'] or 'No OSM match'} |"
        )
    md_path.write_text("\n".join(lines) + "\n", encoding="utf-8")

    sql_path = out_dir / "draft_update_stop_coords.sql"
    sql_lines = [
        "-- DRAFT ONLY — REVIEW BEFORE EXECUTING AGAINST ANY DATABASE.",
        "-- Generated locally by tools/geocode_stops.py",
        "",
    ]
    for s in stops:
        if s["lat"] is None or s["lng"] is None:
            continue
        conf = sql_escape(str(s["coord_confidence"]))
        src = sql_escape(str(s["coord_source"]))
        sid = sql_escape(str(s["id"]))
        sql_lines.append(
            f"UPDATE public.stops SET lat = {s['lat']}, lng = {s['lng']}, "
            f"coord_confidence = '{conf}', coord_source = '{src}' WHERE id = '{sid}';"
        )
    sql_path.write_text("\n".join(sql_lines) + "\n", encoding="utf-8")


def main() -> None:
    parser = argparse.ArgumentParser(description="Stage A/B local stop geocoder")
    parser.add_argument("--stops", required=True, type=Path)
    parser.add_argument("--route-stops", required=True, type=Path)
    parser.add_argument("--routes", required=True, type=Path)
    parser.add_argument("--out", default=Path("tools/output"), type=Path)
    parser.add_argument("--cache", default=Path("tools/output/nominatim_cache.json"), type=Path)
    parser.add_argument("--limit", type=int, default=0, help="Max stops to query (0 = all)")
    parser.add_argument("--dry-run", action="store_true", help="Skip live Nominatim requests")
    args = parser.parse_args()

    cache = load_cache(args.cache)

    route_codes: dict[str, str] = {}
    with args.routes.open(encoding="utf-8") as f:
        for row in csv.DictReader(f):
            route_codes[row["id"]] = row.get("route_code") or row["id"]

    route_stops_by_route: dict[str, list[dict[str, Any]]] = {}
    with args.route_stops.open(encoding="utf-8") as f:
        for row in csv.DictReader(f):
            route_stops_by_route.setdefault(row["route_id"], []).append(row)

    stops: list[dict[str, Any]] = []
    stops_by_id: dict[str, dict[str, Any]] = {}
    queried = 0

    with args.stops.open(encoding="utf-8") as f:
        for row in csv.DictReader(f):
            existing_lat = float(row["lat"]) if row.get("lat") else None
            existing_lng = float(row["lng"]) if row.get("lng") else None
            record: dict[str, Any] = {
                "id": row["id"],
                "name_bn": row.get("name_bn", ""),
                "name_en": row.get("name_en", ""),
                "region": row.get("region", "DHAKA_METRO"),
                "lat": existing_lat,
                "lng": existing_lng,
                "coord_confidence": "verified" if existing_lat is not None else "missing",
                "coord_source": "manual" if existing_lat is not None else "",
                "flag_reason": "",
            }

            if existing_lat is None and (args.limit == 0 or queried < args.limit):
                candidates = [
                    record["name_en"],
                    record["name_bn"],
                    *parse_json_list(row.get("aliases_bn")),
                ]
                for candidate in candidates:
                    if not candidate:
                        continue
                    match = query_nominatim(candidate, record["region"], cache, args.dry_run)
                    queried += 1
                    if match:
                        record["lat"] = round(match["lat"], 6)
                        record["lng"] = round(match["lng"], 6)
                        record["coord_confidence"] = "auto_matched"
                        record["coord_source"] = "osm"
                        break

            stops.append(record)
            stops_by_id[record["id"]] = record

    interpolate_missing_stops(stops_by_id, route_stops_by_route)
    flag_distance_outliers(stops_by_id, route_stops_by_route, route_codes)

    save_cache(args.cache, cache)
    write_outputs(args.out, stops)
    print(f"Wrote local geocoding outputs to {args.out}")


if __name__ == "__main__":
    main()
