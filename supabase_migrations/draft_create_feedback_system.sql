-- DRAFT ONLY — DO NOT RUN AGAINST LIVE SUPABASE WITHOUT EXPLICIT REVIEW & APPROVAL.
-- Creates the community feedback pipeline:
--   1. public.feedback            — structured commuter reports (INSERT-only for anon/authenticated)
--   2. public.feedback_contacts   — isolated optional email table (privacy boundary)
--   3. storage bucket             — private `feedback-screenshots` bucket (INSERT-only, 2 MB cap)
--
-- Security design:
-- - Client generates a UUID v4 `id` so PostgREST can use `Prefer: return=minimal`
--   without needing a SELECT policy on `feedback` or `feedback_contacts`.
-- - Zero SELECT / UPDATE / DELETE privileges or policies for anon/authenticated.
-- - Never use `auth.role()`; target roles explicitly via `TO anon, authenticated`.
-- - Bangladesh lat/lng bounding box prevents garbage coordinates.
-- - Do not store `is_official = false` stops in `fares` when resolving reports.

CREATE TABLE IF NOT EXISTS public.feedback (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  type text NOT NULL CHECK (
    type IN (
      'missing_stop',
      'wrong_stop_location',
      'wrong_route_path',
      'wrong_fare_or_proof',
      'other'
    )
  ),
  status text NOT NULL DEFAULT 'open' CHECK (
    status IN ('open', 'in_review', 'fixed', 'archived', 'wont_fix', 'duplicate')
  ),
  source_screen text NOT NULL DEFAULT 'unknown' CHECK (char_length(source_screen) <= 64),
  region text NOT NULL CHECK (char_length(region) <= 32),
  route_id uuid REFERENCES public.routes(id) ON DELETE SET NULL,
  route_code text CHECK (route_code IS NULL OR char_length(route_code) <= 40),
  stop_id uuid REFERENCES public.stops(id) ON DELETE SET NULL,
  after_stop_id uuid REFERENCES public.stops(id) ON DELETE SET NULL,
  origin_stop_id uuid REFERENCES public.stops(id) ON DELETE SET NULL,
  dest_stop_id uuid REFERENCES public.stops(id) ON DELETE SET NULL,
  suggested_name_bn text CHECK (suggested_name_bn IS NULL OR char_length(suggested_name_bn) <= 120),
  suggested_name_en text CHECK (suggested_name_en IS NULL OR char_length(suggested_name_en) <= 120),
  current_lat double precision CHECK (current_lat IS NULL OR (current_lat BETWEEN 20.0 AND 27.0)),
  current_lng double precision CHECK (current_lng IS NULL OR (current_lng BETWEEN 88.0 AND 93.0)),
  suggested_lat double precision CHECK (suggested_lat IS NULL OR (suggested_lat BETWEEN 20.0 AND 27.0)),
  suggested_lng double precision CHECK (suggested_lng IS NULL OR (suggested_lng BETWEEN 88.0 AND 93.0)),
  drawn_path_geojson jsonb,
  screenshot_path text CHECK (
    screenshot_path IS NULL
    OR (
      char_length(screenshot_path) <= 260
      AND screenshot_path ~ '^[A-Za-z0-9_/-]+\.(jpg|jpeg|png|webp)$'
    )
  ),
  bus_operator text CHECK (bus_operator IS NULL OR char_length(bus_operator) <= 100),
  note text CHECK (note IS NULL OR char_length(note) <= 1000),
  device_hash text NOT NULL CHECK (char_length(device_hash) BETWEEN 8 AND 80),
  app_version text CHECK (app_version IS NULL OR char_length(app_version) <= 40),
  db_revision_watermark text CHECK (db_revision_watermark IS NULL OR char_length(db_revision_watermark) <= 80),
  resolved_at timestamptz,
  resolution_note text CHECK (resolution_note IS NULL OR char_length(resolution_note) <= 500),
  created_at timestamptz NOT NULL DEFAULT timezone('utc', now()),
  CONSTRAINT feedback_coords_pair_check CHECK (
    (suggested_lat IS NULL) = (suggested_lng IS NULL)
    AND (current_lat IS NULL) = (current_lng IS NULL)
  )
);

CREATE INDEX IF NOT EXISTS idx_feedback_status_created
  ON public.feedback (status, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_feedback_route_stop
  ON public.feedback (route_id, stop_id)
  WHERE status = 'open';

CREATE INDEX IF NOT EXISTS idx_feedback_device_created
  ON public.feedback (device_hash, created_at DESC);

CREATE TABLE IF NOT EXISTS public.feedback_contacts (
  feedback_id uuid PRIMARY KEY REFERENCES public.feedback(id) ON DELETE CASCADE,
  email text NOT NULL CHECK (
    char_length(email) BETWEEN 5 AND 254
    AND email ~* '^[^@\s]+@[^@\s]+\.[^@\s]+$'
  ),
  created_at timestamptz NOT NULL DEFAULT timezone('utc', now())
);

-- Strict privileges: anon & authenticated may ONLY INSERT new open reports.
REVOKE ALL ON TABLE public.feedback FROM anon, authenticated;
REVOKE ALL ON TABLE public.feedback_contacts FROM anon, authenticated;
GRANT INSERT ON TABLE public.feedback TO anon, authenticated;
GRANT INSERT ON TABLE public.feedback_contacts TO anon, authenticated;

ALTER TABLE public.feedback ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.feedback_contacts ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Allow insert open feedback" ON public.feedback;
CREATE POLICY "Allow insert open feedback"
  ON public.feedback
  FOR INSERT
  TO anon, authenticated
  WITH CHECK (
    status = 'open'
    AND resolved_at IS NULL
    AND resolution_note IS NULL
  );

DROP POLICY IF EXISTS "Allow insert feedback contact" ON public.feedback_contacts;
CREATE POLICY "Allow insert feedback contact"
  ON public.feedback_contacts
  FOR INSERT
  TO anon, authenticated
  WITH CHECK (true);

-- Private Storage bucket for compressed screenshots (upsert stays disabled).
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'feedback-screenshots',
  'feedback-screenshots',
  false,
  2097152,
  ARRAY['image/jpeg', 'image/png', 'image/webp']
)
ON CONFLICT (id) DO UPDATE
  SET public = EXCLUDED.public,
      file_size_limit = EXCLUDED.file_size_limit,
      allowed_mime_types = EXCLUDED.allowed_mime_types;

DROP POLICY IF EXISTS "Allow insert feedback screenshots" ON storage.objects;
CREATE POLICY "Allow insert feedback screenshots"
  ON storage.objects
  FOR INSERT
  TO anon, authenticated
  WITH CHECK (
    bucket_id = 'feedback-screenshots'
    AND name ~ '^[A-Za-z0-9_/-]+\.(jpg|jpeg|png|webp)$'
  );
