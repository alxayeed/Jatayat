-- DRAFT ONLY — DO NOT RUN AGAINST LIVE SUPABASE WITHOUT EXPLICIT REVIEW & APPROVAL.
-- Marks whether a stop appears in the official BRTA gazette PDF (`true`, default)
-- or is an everyday commuter stop added for route search & approximate fares (`false`).
--
-- Design rules:
-- 1. All existing stops default to `is_official = true`.
-- 2. Never insert `fares` rows referencing `is_official = false` stops.
--    The `fares` table remains 100% pure official BRTA gazette data.
-- 3. Route membership and stop ordering reuse the existing `route_stops` table.
--    Space official `sequence_order` values by x10 (10, 20, 30...) so intermediate
--    stops slot cleanly at 81, 82, ... without changing column types.

ALTER TABLE public.stops
  ADD COLUMN IF NOT EXISTS is_official boolean NOT NULL DEFAULT true;

CREATE INDEX IF NOT EXISTS idx_stops_active_official
  ON public.stops (region, is_active, is_official);

-- After populating stops / route_stops, bump revisions.data_updated_at on active
-- revisions so app installs detect the change via RevisionWatermark and re-sync:
--
-- UPDATE public.revisions
-- SET data_updated_at = timezone('utc', now())
-- WHERE is_active = true;
