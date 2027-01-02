#!/usr/bin/env python3
"""Pulls open community feedback + optional contact emails + screenshots
into a gitignored local review directory (`tools/output/feedback_review/`)
and generates a ranked HTML visual review dashboard.

Usage (local Docker Supabase):
  python3 tools/sync_feedback.py --source local

Usage (remote Supabase via service-role key env var — NEVER commit keys):
  SUPABASE_URL=https://xxx.supabase.co SUPABASE_SERVICE_KEY=... \
    python3 tools/sync_feedback.py --source remote
"""

import argparse
import html
import json
import os
import subprocess
import urllib.request
from collections import Counter
from pathlib import Path

OUT_DIR = Path("tools/output/feedback_review")
IMG_DIR = OUT_DIR / "screenshots"


def fetch_local() -> list[dict]:
    sql = """
    SELECT json_agg(row_to_json(t)) FROM (
      SELECT
        f.*,
        c.email AS contact_email,
        r.name_en AS route_name_en,
        r.name_bn AS route_name_bn,
        s.name_en AS stop_name_en,
        s.name_bn AS stop_name_bn,
        (
          SELECT count(DISTINCT rs.route_id)
          FROM public.route_stops rs
          WHERE rs.stop_id = f.stop_id AND rs.is_active = true
        ) AS affected_routes
      FROM public.feedback f
      LEFT JOIN public.feedback_contacts c ON c.feedback_id = f.id
      LEFT JOIN public.routes r ON r.id = f.route_id
      LEFT JOIN public.stops s ON s.id = f.stop_id
      WHERE f.status IN ('open', 'in_review')
      ORDER BY f.created_at DESC
    ) t;
    """
    raw = subprocess.check_output(
        [
            "docker", "exec", "supabase_db_jatayat_local_db",
            "psql", "-U", "postgres", "-d", "postgres", "-t", "-A", "-c", sql,
        ],
        text=True,
    ).strip()
    if not raw:
        return []
    return json.loads(raw) or []


def fetch_remote(url: str, service_key: str) -> list[dict]:
    endpoint = (
        f"{url.rstrip('/')}/rest/v1/feedback"
        "?status=in.(open,in_review)&select=*,feedback_contacts(email)"
        "&order=created_at.desc"
    )
    req = urllib.request.Request(
        endpoint,
        headers={
            "apikey": service_key,
            "Authorization": f"Bearer {service_key}",
        },
    )
    with urllib.request.urlopen(req, timeout=20) as resp:
        rows = json.loads(resp.read())

    IMG_DIR.mkdir(parents=True, exist_ok=True)
    for row in rows:
        contacts = row.pop("feedback_contacts", None)
        if isinstance(contacts, list) and contacts:
            row["contact_email"] = contacts[0].get("email")
        elif isinstance(contacts, dict):
            row["contact_email"] = contacts.get("email")
        else:
            row["contact_email"] = None

        spath = row.get("screenshot_path")
        if spath:
            dest = IMG_DIR / Path(spath).name
            if not dest.exists():
                dl = f"{url.rstrip('/')}/storage/v1/object/authenticated/feedback-screenshots/{spath}"
                dreq = urllib.request.Request(
                    dl,
                    headers={
                        "apikey": service_key,
                        "Authorization": f"Bearer {service_key}",
                    },
                )
                try:
                    with urllib.request.urlopen(dreq, timeout=20) as dresp:
                        dest.write_bytes(dresp.read())
                except Exception as exc:
                    print(f"WARN: failed to download {spath}: {exc}")
            row["local_screenshot"] = f"screenshots/{dest.name}" if dest.exists() else None
    return rows


def rank_rows(rows: list[dict]) -> list[dict]:
    cluster_counts = Counter(
        (r.get("type"), r.get("route_id"), r.get("stop_id")) for r in rows
    )
    for r in rows:
        key = (r.get("type"), r.get("route_id"), r.get("stop_id"))
        reporters = cluster_counts[key]
        impact = int(r.get("affected_routes") or 1)
        r["priority_score"] = reporters * 10 + impact
    return sorted(rows, key=lambda x: (-x["priority_score"], x.get("created_at", "")))


def render_html(rows: list[dict]) -> str:
    cards = []
    for r in rows:
        img_tag = ""
        if r.get("local_screenshot"):
            img_tag = f'<img src="{html.escape(r["local_screenshot"])}" style="max-width:340px;border-radius:10px;border:1px solid #ddd" />'
        coords = ""
        if r.get("suggested_lat") is not None:
            coords = f'{r["suggested_lat"]:.5f}, {r["suggested_lng"]:.5f}'
        email = html.escape(r["contact_email"]) if r.get("contact_email") else "—"
        note = html.escape(r.get("note") or "—")
        cards.append(
            f"""
            <article style="border:1px solid #d7dce0;border-radius:14px;padding:16px;margin-bottom:14px;background:#fff">
              <div style="display:flex;justify-content:space-between;align-items:center">
                <strong>[{html.escape(r.get("type",""))}] {html.escape(r.get("route_code") or "no-route")}</strong>
                <span style="background:#eef5ee;color:#0f7b2d;padding:3px 10px;border-radius:99px;font-size:12px">score {r["priority_score"]}</span>
              </div>
              <p style="margin:6px 0;color:#444"><b>Stop:</b> {html.escape(r.get("stop_name_en") or r.get("suggested_name_en") or r.get("suggested_name_bn") or "—")} &nbsp;|&nbsp; <b>Pin:</b> {coords or "—"} &nbsp;|&nbsp; <b>Bus:</b> {html.escape(r.get("bus_operator") or "—")}</p>
              <p style="margin:6px 0"><b>Note:</b> {note}</p>
              <p style="margin:6px 0;font-size:12px;color:#666"><b>Email:</b> {email} &nbsp;|&nbsp; <b>Screen:</b> {html.escape(r.get("source_screen") or "")} &nbsp;|&nbsp; <b>GeoJSON pts:</b> {len((r.get("drawn_path_geojson") or {}).get("coordinates", []))}</p>
              {img_tag}
            </article>
            """
        )
    body = "\n".join(cards) or "<p>No open feedback items right now.</p>"
    return f"""<!doctype html>
<html><head><meta charset="utf-8"><title>Jatayat Feedback Review</title></head>
<body style="font-family:system-ui,sans-serif;max-width:920px;margin:24px auto;background:#f5f7f6;padding:0 16px">
  <h1>Jatayat Community Feedback ({len(rows)} open)</h1>
  {body}
</body></html>"""


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--source", choices=["local", "remote"], default="local")
    args = parser.parse_args()

    OUT_DIR.mkdir(parents=True, exist_ok=True)
    if args.source == "local":
        rows = fetch_local()
    else:
        url = os.environ["SUPABASE_URL"]
        key = os.environ["SUPABASE_SERVICE_KEY"]
        rows = fetch_remote(url, key)

    ranked = rank_rows(rows)
    (OUT_DIR / "feedback.json").write_text(json.dumps(ranked, indent=2, ensure_ascii=False))
    (OUT_DIR / "index.html").write_text(render_html(ranked))
    print(f"Synced {len(ranked)} open feedback item(s) -> {OUT_DIR / 'index.html'}")


if __name__ == "__main__":
    main()
