-- Cleanup: attach 2 orphaned Pass 1 unofficial stops cleanly onto their highway routes
-- Local Docker DB draft ONLY. Do NOT push to live Supabase without explicit user sign-off.
BEGIN;

-- Helper: shift sequence_order by +1 only when the target stop is not yet active on the route.

-- 1. Masterbari (9a266003-0000-4000-8000-000000000013) on A-219 after Porabari (seq 48 -> 49)
DO $$
DECLARE
  v_rid uuid := '84fbe0df-7cd7-5f35-8461-abe86dfd50b3';
  v_sid uuid := '9a266003-0000-4000-8000-000000000013';
  v_rev uuid;
  v_seq int;
  v_ckm numeric;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.route_stops WHERE route_id = v_rid AND stop_id = v_sid AND is_active = true) THEN
    SELECT revision_id, sequence_order, cumulative_distance_km INTO v_rev, v_seq, v_ckm
    FROM public.route_stops rs JOIN public.stops s ON s.id = rs.stop_id
    WHERE rs.route_id = v_rid AND rs.is_active = true AND s.name_en = 'Porabari' LIMIT 1;
    IF v_seq IS NOT NULL THEN
      UPDATE public.route_stops SET sequence_order = sequence_order + 1 WHERE route_id = v_rid AND is_active = true AND sequence_order > v_seq;
      INSERT INTO public.route_stops (route_id, stop_id, sequence_order, cumulative_distance_km, revision_id, is_active)
      VALUES (v_rid, v_sid, v_seq + 1, COALESCE(v_ckm, 0) + 1.3, v_rev, true);
    END IF;
  END IF;
END $$;

-- 2. Masterbari on A-220 after Porabari
DO $$
DECLARE
  v_rid uuid := '20093ae7-b697-5ce3-a065-20383fc7992d';
  v_sid uuid := '9a266003-0000-4000-8000-000000000013';
  v_rev uuid;
  v_seq int;
  v_ckm numeric;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.route_stops WHERE route_id = v_rid AND stop_id = v_sid AND is_active = true) THEN
    SELECT revision_id, sequence_order, cumulative_distance_km INTO v_rev, v_seq, v_ckm
    FROM public.route_stops rs JOIN public.stops s ON s.id = rs.stop_id
    WHERE rs.route_id = v_rid AND rs.is_active = true AND s.name_en = 'Porabari' LIMIT 1;
    IF v_seq IS NOT NULL THEN
      UPDATE public.route_stops SET sequence_order = sequence_order + 1 WHERE route_id = v_rid AND is_active = true AND sequence_order > v_seq;
      INSERT INTO public.route_stops (route_id, stop_id, sequence_order, cumulative_distance_km, revision_id, is_active)
      VALUES (v_rid, v_sid, v_seq + 1, COALESCE(v_ckm, 0) + 1.3, v_rev, true);
    END IF;
  END IF;
END $$;

-- 3. Mograpara (9a266003-0000-4000-8000-000000000037) on A-255, A-256, A-259 right before Meghna Ghat
DO $$
DECLARE
  v_rid uuid;
  v_sid uuid := '9a266003-0000-4000-8000-000000000037';
  v_rev uuid;
  v_seq int;
  v_ckm numeric;
BEGIN
  FOREACH v_rid IN ARRAY ARRAY[
    'bd9a8e7a-57c5-5ad5-8ac7-b07a66fa8cd7'::uuid, -- A-255
    'bc852e60-2eb8-59fb-9d17-ed13f85af86e'::uuid, -- A-256
    'cdd506a2-d558-5696-a843-c668599e247e'::uuid  -- A-259
  ] LOOP
    IF NOT EXISTS (SELECT 1 FROM public.route_stops WHERE route_id = v_rid AND stop_id = v_sid AND is_active = true) THEN
      SELECT revision_id, sequence_order, cumulative_distance_km INTO v_rev, v_seq, v_ckm
      FROM public.route_stops rs JOIN public.stops s ON s.id = rs.stop_id
      WHERE rs.route_id = v_rid AND rs.is_active = true AND s.name_en = 'Meghna Ghat' LIMIT 1;
      IF v_seq IS NOT NULL THEN
        UPDATE public.route_stops SET sequence_order = sequence_order + 1 WHERE route_id = v_rid AND is_active = true AND sequence_order >= v_seq;
        INSERT INTO public.route_stops (route_id, stop_id, sequence_order, cumulative_distance_km, revision_id, is_active)
        VALUES (v_rid, v_sid, v_seq, GREATEST(0, COALESCE(v_ckm, 0) - 4.5), v_rev, true);
      END IF;
    END IF;
  END LOOP;
END $$;

-- Sync stops.route_codes for all active stops
UPDATE public.stops s
SET route_codes = COALESCE((
  SELECT ARRAY_AGG(DISTINCT r.route_code ORDER BY r.route_code)
  FROM public.route_stops rs
  JOIN public.routes r ON r.id = rs.route_id AND r.is_active = true
  WHERE rs.stop_id = s.id AND rs.is_active = true
), ARRAY[]::text[])
WHERE s.is_active = true;

-- Bump watermark so local apps pick up the updated links
UPDATE public.revisions SET data_updated_at = NOW() + interval '11 days' WHERE is_active = true;

COMMIT;
