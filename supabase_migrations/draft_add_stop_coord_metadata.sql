-- DRAFT ONLY — DO NOT RUN AGAINST LIVE SUPABASE WITHOUT EXPLICIT REVIEW & APPROVAL.
-- Adds coordinate quality metadata to stops and spatial/join B-Tree indexes.

ALTER TABLE public.stops
  ADD COLUMN IF NOT EXISTS coord_confidence text
    CHECK (coord_confidence IN ('verified', 'auto_matched', 'interpolated', 'needs_review', 'missing')),
  ADD COLUMN IF NOT EXISTS coord_source text
    CHECK (coord_source IN ('manual', 'osm', 'interpolated'));

-- Spatial bounding-box pre-filter index (only active stops with coordinates)
CREATE INDEX IF NOT EXISTS idx_stops_active_coords
  ON public.stops (lat, lng)
  WHERE is_active = true AND lat IS NOT NULL AND lng IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_route_stops_route_seq
  ON public.route_stops (route_id, sequence_order);

CREATE INDEX IF NOT EXISTS idx_fares_from_to
  ON public.fares (from_stop_id, to_stop_id);

-- NOTE: After populating stops.lat / stops.lng in Supabase, bump
-- revisions.data_updated_at on the active revision(s) so existing app
-- installs detect the change via RevisionWatermark and re-sync:
--
-- UPDATE public.revisions
-- SET data_updated_at = timezone('utc', now())
-- WHERE is_active = true;
