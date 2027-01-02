#!/usr/bin/env python3
"""Local interactive web admin dashboard server for Jatayat community feedback.

Binds strictly to 127.0.0.1 and reads/updates local Docker Supabase Postgres
(`supabase_db_jatayat_local_db`). Never touches live Supabase.

Usage:
  python3 tools/feedback_dashboard/server.py
  python3 tools/feedback_dashboard/server.py --port 8787
"""

from __future__ import annotations

import argparse
import json
import mimetypes
import re
import subprocess
import sys
import urllib.error
import urllib.request
from http import HTTPStatus
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import parse_qs, quote, urlparse

HERE = Path(__file__).resolve().parent
INDEX_HTML = HERE / "index.html"
SCREENSHOTS_DIR = HERE.parent / "output" / "feedback_review" / "screenshots"

DB_CONTAINER = "supabase_db_jatayat_local_db"
STORAGE_CONTAINER = "supabase_storage_jatayat_local_db"
STORAGE_URL = "http://127.0.0.1:54321/storage/v1/object/feedback-screenshots"
ALLOWED_STATUSES = {"open", "in_review", "fixed", "archived", "wont_fix", "duplicate"}
UUID_RE = re.compile(
    r"^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$",
    re.IGNORECASE,
)
SAFE_SHOT_RE = re.compile(r"^[A-Za-z0-9_/-]+\.(jpg|jpeg|png|webp)$")
_CACHED_SERVICE_KEY: str | None = None


def _get_local_service_key() -> str | None:
    global _CACHED_SERVICE_KEY
    if _CACHED_SERVICE_KEY:
        return _CACHED_SERVICE_KEY
    try:
        out = subprocess.check_output(
            ["docker", "inspect", STORAGE_CONTAINER, "--format", "{{json .Config.Env}}"],
            text=True,
        )
        env = dict(item.split("=", 1) for item in json.loads(out) if "=" in item)
        _CACHED_SERVICE_KEY = env.get("SERVICE_KEY")
        return _CACHED_SERVICE_KEY
    except Exception:
        return None


def _fetch_local_storage_object(rel: str) -> tuple[bytes, str] | None:
    if not SAFE_SHOT_RE.fullmatch(rel) or ".." in rel:
        return None
    service_key = _get_local_service_key()
    if not service_key:
        return None
    encoded = "/".join(quote(part, safe="") for part in rel.split("/"))
    req = urllib.request.Request(
        f"{STORAGE_URL}/{encoded}",
        headers={
            "apikey": service_key,
            "Authorization": f"Bearer {service_key}",
        },
        method="GET",
    )
    try:
        with urllib.request.urlopen(req, timeout=8) as resp:
            ctype = resp.headers.get("Content-Type") or "image/jpeg"
            return resp.read(), ctype
    except urllib.error.HTTPError:
        return None
    except Exception:
        return None


def _sql_literal(value: str | None) -> str:
    if value is None:
        return "NULL"
    return "'" + value.replace("'", "''") + "'"


def _psql_json(sql: str) -> object:
    proc = subprocess.run(
        [
            "docker",
            "exec",
            "-i",
            DB_CONTAINER,
            "psql",
            "-U",
            "postgres",
            "-d",
            "postgres",
            "-t",
            "-A",
            "-v",
            "ON_ERROR_STOP=1",
        ],
        input=sql,
        capture_output=True,
        text=True,
        check=True,
    )
    raw = proc.stdout.strip()
    if not raw:
        return []
    return json.loads(raw)


def fetch_feedback_items(status: str | None = None) -> list[dict]:
    where_clause = ""
    if status and status in ALLOWED_STATUSES:
        where_clause = f"WHERE f.status = {_sql_literal(status)}"

    sql = f"""
    SELECT COALESCE(json_agg(row_to_json(t)), '[]'::json) FROM (
      SELECT
        f.id,
        f.type,
        f.status,
        f.source_screen,
        f.region,
        f.route_id,
        f.route_code,
        f.stop_id,
        f.after_stop_id,
        f.origin_stop_id,
        f.dest_stop_id,
        f.suggested_name_bn,
        f.suggested_name_en,
        f.current_lat,
        f.current_lng,
        f.suggested_lat,
        f.suggested_lng,
        f.drawn_path_geojson,
        f.screenshot_path,
        f.bus_operator,
        f.note,
        f.app_version,
        f.db_revision_watermark,
        f.resolved_at,
        f.resolution_note,
        f.created_at,
        c.email AS contact_email,
        r.name_en AS route_name_en,
        r.name_bn AS route_name_bn,
        s.name_en AS stop_name_en,
        s.name_bn AS stop_name_bn,
        s.is_official AS stop_is_official,
        a.name_en AS after_stop_name_en,
        a.name_bn AS after_stop_name_bn,
        (
          SELECT count(DISTINCT rs.route_id)
          FROM public.route_stops rs
          WHERE rs.stop_id = f.stop_id AND rs.is_active = true
        ) AS affected_routes,
        CASE
          WHEN f.drawn_path_geojson IS NULL THEN 0
          ELSE jsonb_array_length(f.drawn_path_geojson->'coordinates')
        END AS stroke_count,
        CASE
          WHEN f.drawn_path_geojson IS NULL THEN 0
          ELSE (
            SELECT COALESCE(sum(jsonb_array_length(seg)), 0)
            FROM jsonb_array_elements(f.drawn_path_geojson->'coordinates') AS seg
          )
        END AS point_count
      FROM public.feedback f
      LEFT JOIN public.feedback_contacts c ON c.feedback_id = f.id
      LEFT JOIN public.routes r ON r.id = f.route_id
      LEFT JOIN public.stops s ON s.id = f.stop_id
      LEFT JOIN public.stops a ON a.id = f.after_stop_id
      {where_clause}
      ORDER BY f.created_at DESC
    ) t;
    """
    data = _psql_json(sql)
    return data if isinstance(data, list) else []


def fetch_routes_summary() -> list[dict]:
    sql = """
    SELECT COALESCE(json_agg(row_to_json(t)), '[]'::json) FROM (
      SELECT
        r.id,
        r.route_code,
        r.name_en,
        r.name_bn,
        r.region,
        r.is_active,
        count(rs.stop_id) FILTER (WHERE rs.is_active = true) AS stop_count
      FROM public.routes r
      LEFT JOIN public.route_stops rs ON rs.route_id = r.id
      WHERE r.is_active = true
      GROUP BY r.id
      ORDER BY r.region, r.route_code
    ) t;
    """
    data = _psql_json(sql)
    return data if isinstance(data, list) else []


def fetch_route_stops(route_id: str) -> dict:
    sql = f"""
    SELECT COALESCE(row_to_json(t), '{{}}'::json) FROM (
      SELECT
        r.id,
        r.route_code,
        r.name_en,
        r.name_bn,
        r.region,
        r.is_active,
        COALESCE((
          SELECT json_agg(row_to_json(st) ORDER BY st.sequence_order)
          FROM (
            SELECT
              rs.sequence_order,
              s.id,
              s.name_en,
              s.name_bn,
              s.lat::double precision AS lat,
              s.lng::double precision AS lng,
              s.is_official,
              s.coord_confidence,
              s.coord_source
            FROM public.route_stops rs
            JOIN public.stops s ON s.id = rs.stop_id
            WHERE rs.route_id = r.id
              AND rs.is_active = true
              AND s.is_active = true
            ORDER BY rs.sequence_order
          ) st
        ), '[]'::json) AS stops
      FROM public.routes r
      WHERE r.id = {_sql_literal(route_id)}
    ) t;
    """
    data = _psql_json(sql)
    return data if isinstance(data, dict) else {}


def update_feedback_status(
    feedback_id: str,
    status: str,
    resolution_note: str | None = None,
) -> dict:
    clean_note = (resolution_note or "").strip()[:500] or None
    if status == "archived":
        resolved_expr = "COALESCE(resolved_at, timezone('utc'::text, now()))"
    elif status in {"fixed", "wont_fix", "duplicate"}:
        resolved_expr = "timezone('utc'::text, now())"
    else:
        resolved_expr = "NULL"
    sql = f"""
    WITH updated AS (
      UPDATE public.feedback
      SET
        status = {_sql_literal(status)},
        resolution_note = {_sql_literal(clean_note)},
        resolved_at = {resolved_expr}
      WHERE id = {_sql_literal(feedback_id)}
      RETURNING id, status, resolution_note, resolved_at
    )
    SELECT COALESCE(row_to_json(updated), '{{}}'::json) FROM updated;
    """
    data = _psql_json(sql)
    return data if isinstance(data, dict) else {}


class DashboardHandler(BaseHTTPRequestHandler):
    def log_message(self, fmt: str, *args: object) -> None:
        sys.stderr.write(f"[feedback-dashboard] {fmt % args}\n")

    def _send_cors_headers(self) -> None:
        origin = self.headers.get("Origin", "")
        if origin.startswith(("http://127.0.0.1", "http://localhost")):
            self.send_header("Access-Control-Allow-Origin", origin)
            self.send_header("Vary", "Origin")
        else:
            self.send_header("Access-Control-Allow-Origin", "http://127.0.0.1")
        self.send_header("Access-Control-Allow-Methods", "GET, POST, OPTIONS")
        self.send_header("Access-Control-Allow-Headers", "Content-Type, Authorization")

    def do_OPTIONS(self) -> None:
        self.send_response(HTTPStatus.NO_CONTENT)
        self._send_cors_headers()
        self.end_headers()

    def _send_json(self, payload: object, code: int = HTTPStatus.OK) -> None:
        body = json.dumps(payload, ensure_ascii=False).encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self._send_cors_headers()
        self.end_headers()
        self.wfile.write(body)

    def _send_error_json(self, message: str, code: int) -> None:
        self._send_json({"error": message}, code=code)

    def do_GET(self) -> None:
        parsed = urlparse(self.path)
        path = parsed.path
        qs = parse_qs(parsed.query)

        try:
            if path in {"/", "/index.html"}:
                content = INDEX_HTML.read_bytes()
                self.send_response(HTTPStatus.OK)
                self.send_header("Content-Type", "text/html; charset=utf-8")
                self.send_header("Content-Length", str(len(content)))
                self.send_header("Cache-Control", "no-store")
                self.end_headers()
                self.wfile.write(content)
                return

            if path == "/api/feedback":
                status = qs.get("status", [None])[0]
                items = fetch_feedback_items(status=status)
                self._send_json(
                    {
                        "items": items,
                        "counts": {
                            "total": len(items),
                            "with_screenshot": sum(
                                1 for i in items if i.get("screenshot_path")
                            ),
                            "with_email": sum(
                                1 for i in items if i.get("contact_email")
                            ),
                        },
                    }
                )
                return

            if path == "/api/routes":
                self._send_json({"routes": fetch_routes_summary()})
                return

            if path.startswith("/api/route/"):
                route_id = path.removeprefix("/api/route/").strip("/")
                if not UUID_RE.match(route_id):
                    self._send_error_json("Invalid route UUID", HTTPStatus.BAD_REQUEST)
                    return
                data = fetch_route_stops(route_id)
                if not data:
                    self._send_error_json("Route not found", HTTPStatus.NOT_FOUND)
                    return
                self._send_json(data)
                return

            if path.startswith("/screenshots/"):
                rel = path.removeprefix("/screenshots/").lstrip("/")
                if not SAFE_SHOT_RE.fullmatch(rel) or ".." in rel:
                    self._send_error_json("Invalid screenshot path", HTTPStatus.BAD_REQUEST)
                    return
                base = SCREENSHOTS_DIR.resolve()
                target = (base / rel).resolve()
                if str(target).startswith(str(base)) and target.is_file():
                    mime, _ = mimetypes.guess_type(target.name)
                    raw = target.read_bytes()
                    ctype = mime or "application/octet-stream"
                else:
                    fetched = _fetch_local_storage_object(rel)
                    if not fetched:
                        self._send_error_json("Screenshot not found", HTTPStatus.NOT_FOUND)
                        return
                    raw, ctype = fetched
                self.send_response(HTTPStatus.OK)
                self.send_header("Content-Type", ctype)
                self.send_header("Content-Length", str(len(raw)))
                self.send_header("Cache-Control", "no-store")
                self._send_cors_headers()
                self.end_headers()
                self.wfile.write(raw)
                return

            self._send_error_json("Not found", HTTPStatus.NOT_FOUND)
        except subprocess.CalledProcessError as exc:
            self._send_error_json(
                f"Local Postgres query failed: {exc.stderr.strip() or exc}",
                HTTPStatus.INTERNAL_SERVER_ERROR,
            )
        except Exception as exc:
            self._send_error_json(str(exc), HTTPStatus.INTERNAL_SERVER_ERROR)

    def do_POST(self) -> None:
        parsed = urlparse(self.path)
        path = parsed.path

        match = re.fullmatch(r"/api/feedback/([0-9a-fA-F-]{36})/status", path)
        if not match:
            self._send_error_json("Not found", HTTPStatus.NOT_FOUND)
            return

        feedback_id = match.group(1)
        if not UUID_RE.match(feedback_id):
            self._send_error_json("Invalid feedback UUID", HTTPStatus.BAD_REQUEST)
            return

        try:
            length = int(self.headers.get("Content-Length", "0"))
            raw = self.rfile.read(min(length, 16384)) if length > 0 else b"{}"
            body = json.loads(raw.decode("utf-8"))
            status = str(body.get("status", "")).strip()
            if status not in ALLOWED_STATUSES:
                self._send_error_json(
                    f"status must be one of {sorted(ALLOWED_STATUSES)}",
                    HTTPStatus.BAD_REQUEST,
                )
                return
            resolution_note = body.get("resolution_note")
            if resolution_note is not None and not isinstance(resolution_note, str):
                self._send_error_json(
                    "resolution_note must be a string",
                    HTTPStatus.BAD_REQUEST,
                )
                return
            updated = update_feedback_status(feedback_id, status, resolution_note)
            if not updated:
                self._send_error_json("Feedback not found", HTTPStatus.NOT_FOUND)
                return
            self._send_json(updated)
        except subprocess.CalledProcessError as exc:
            self._send_error_json(
                f"Local Postgres update failed: {exc.stderr.strip() or exc}",
                HTTPStatus.INTERNAL_SERVER_ERROR,
            )
        except Exception as exc:
            self._send_error_json(str(exc), HTTPStatus.BAD_REQUEST)


def main() -> None:
    parser = argparse.ArgumentParser(description="Jatayat local feedback admin dashboard")
    parser.add_argument("--host", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=8787)
    args = parser.parse_args()

    server = ThreadingHTTPServer((args.host, args.port), DashboardHandler)
    print(f"Jatayat Feedback Dashboard running at http://{args.host}:{args.port}")
    print(f"Connected to local Docker Postgres container: {DB_CONTAINER}")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\nStopped.")
        server.server_close()


if __name__ == "__main__":
    main()
