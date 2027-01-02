-- DRAFT MIGRATION (LOCAL ONLY — review before promoting to live Supabase)
-- Fixes A-101 stop coordinates verified against OpenStreetMap bus stops and
-- resolves the Saddam Market <-> Signboard order inversion on N1 outbound routes.
-- Note: Never modifies official `fares` rows or official `cumulative_distance_km`.

BEGIN;

-- 1. Move misplaced / side-street / suburb-centroid / duplicate stops onto
--    verified OpenStreetMap bus stop / bus station nodes on the actual corridor.
UPDATE public.stops
SET lat = 23.82832, lng = 90.36410, coord_confidence = 'verified', coord_source = 'osm'
WHERE id = '09e6e473-684d-54ad-bb72-d39cdbb87e0c'; -- Mirpur-12 (was Road 5 side street)

UPDATE public.stops
SET lat = 23.78330, lng = 90.37853, coord_confidence = 'verified', coord_source = 'osm'
WHERE id = '9a266003-0000-4000-8000-000000000014'; -- Taltola (Agargaon) (was 352m west in alley)

UPDATE public.stops
SET lat = 23.76494, lng = 90.38917, coord_confidence = 'verified', coord_source = 'osm'
WHERE id = 'ec9f2a25-eb70-5647-84b1-ee559512e228'; -- Bijoy Sarani (was 448m NE)

UPDATE public.stops
SET lat = 23.75731, lng = 90.39007, coord_confidence = 'verified', coord_source = 'osm'
WHERE id = 'f8759092-4bb5-5092-bbe9-c43d902d4d4d'; -- Farmgate (was Indira Road side street)

UPDATE public.stops
SET lat = 23.75031, lng = 90.39303, coord_confidence = 'verified', coord_source = 'osm'
WHERE id = '05cf4adc-3dc6-57a5-b30b-166ce2c49074'; -- Kawran Bazar (was KawranBazar Lane)

UPDATE public.stops
SET lat = 23.74535, lng = 90.39501, coord_confidence = 'verified', coord_source = 'osm'
WHERE id = 'f9435807-ac88-5eee-b686-3b270fcd190f'; -- Bangla Motor (on Kazi Nazrul Islam Ave)

UPDATE public.stops
SET lat = 23.73831, lng = 90.39541, coord_confidence = 'verified', coord_source = 'osm'
WHERE id = 'e4c448d6-613f-58a6-92c6-3f0706220c76'; -- Shahbagh (PG Hospital bus stop)

UPDATE public.stops
SET lat = 23.73168, lng = 90.40489, coord_confidence = 'verified', coord_source = 'osm'
WHERE id = '6148ac20-6df8-52b0-ad77-931ff7ae440d'; -- High Court (was 410m SW near Doel Chattar)

UPDATE public.stops
SET lat = 23.71763, lng = 90.41967, coord_confidence = 'verified', coord_source = 'osm'
WHERE id = '8717aa9d-3d15-548d-8a8e-e72a1c64a3d8'; -- Tikatuli (was inside K.M. Das Lane)

UPDATE public.stops
SET lat = 23.70287, lng = 90.45041, coord_confidence = 'verified', coord_source = 'osm'
WHERE id = 'c376147f-afb8-5014-96ba-15253653d7d8'; -- Shanir Akhra (Sonir-Akhra Bus Stop)

UPDATE public.stops
SET lat = 23.69943, lng = 90.45702, coord_confidence = 'verified', coord_source = 'osm'
WHERE id = '680d3044-4d25-597c-ad34-e6afac79a184'; -- Rayerbag (Rayerbag bus stop)

UPDATE public.stops
SET lat = 23.69490, lng = 90.46693, coord_confidence = 'verified', coord_source = 'osm'
WHERE id = '9a266003-0000-4000-8000-000000000032'; -- Matuail (was 716m north village centroid)

UPDATE public.stops
SET lat = 23.69358, lng = 90.48044, coord_confidence = 'verified', coord_source = 'osm'
WHERE id = '06889dae-e567-59f5-bd32-e95c214ac9ee'; -- Signboard (was duplicate of Saddam Market!)

UPDATE public.stops
SET lat = 23.69300, lng = 90.47398, coord_confidence = 'verified', coord_source = 'osm'
WHERE id = '9a266003-0000-4000-8000-000000000033'; -- Saddam Market (verified west of Signboard)

UPDATE public.stops
SET lat = 23.69491, lng = 90.49025, coord_confidence = 'verified', coord_source = 'osm'
WHERE id = '9a266003-0000-4000-8000-000000000034'; -- Sanarpar (was 223m north suburb centroid)

UPDATE public.stops
SET lat = 23.69783, lng = 90.50921, coord_confidence = 'verified', coord_source = 'osm'
WHERE id = '9a266003-0000-4000-8000-000000000036'; -- Shimrail (was 535m north suburb centroid)

UPDATE public.stops
SET lat = 23.69775, lng = 90.50925, coord_confidence = 'verified', coord_source = 'osm'
WHERE id = '5853e025-2a47-5505-9c85-825e5f51f57a'; -- Chittagong Road Bus station (N1 east node)

UPDATE public.stops
SET lat = 23.70584, lng = 90.52174, coord_confidence = 'verified', coord_source = 'osm'
WHERE id = 'b0887fdc-761a-5a7f-b811-07668451b66b'; -- Kanchpur Bus Stop

-- 2. Fix outbound sequence inversion on N1 routes:
--    Saddam Market (unofficial, 90.47398) lies WEST of Signboard (official, 90.48044).
--    Keep Signboard's official cumulative_distance_km untouched; place Saddam Market before it.

-- A-101: 290 Matuail (22.91), 295 Saddam Market (~23.95), 300 Signboard (24.80)
UPDATE public.route_stops rs
SET sequence_order = 295, cumulative_distance_km = 23.95
FROM public.routes r
WHERE rs.route_id = r.id
  AND r.route_code = 'A-101' AND r.is_active = true
  AND rs.stop_id = '9a266003-0000-4000-8000-000000000033'
  AND rs.is_active = true;

-- A-255: 7 Matuail (3.85), 8 Saddam Market (~4.68), 9 Signboard (5.35)
UPDATE public.route_stops rs
SET sequence_order = CASE
      WHEN rs.stop_id = '9a266003-0000-4000-8000-000000000033' THEN 8
      WHEN rs.stop_id = '06889dae-e567-59f5-bd32-e95c214ac9ee' THEN 9
    END,
    cumulative_distance_km = CASE
      WHEN rs.stop_id = '9a266003-0000-4000-8000-000000000033' THEN 4.68
      ELSE rs.cumulative_distance_km
    END
FROM public.routes r
WHERE rs.route_id = r.id
  AND r.route_code = 'A-255' AND r.is_active = true
  AND rs.stop_id IN ('9a266003-0000-4000-8000-000000000033', '06889dae-e567-59f5-bd32-e95c214ac9ee')
  AND rs.is_active = true;

-- A-256: 11 Matuail (8.21), 12 Saddam Market (~9.05), 13 Signboard (9.74)
UPDATE public.route_stops rs
SET sequence_order = CASE
      WHEN rs.stop_id = '9a266003-0000-4000-8000-000000000033' THEN 12
      WHEN rs.stop_id = '06889dae-e567-59f5-bd32-e95c214ac9ee' THEN 13
    END,
    cumulative_distance_km = CASE
      WHEN rs.stop_id = '9a266003-0000-4000-8000-000000000033' THEN 9.05
      ELSE rs.cumulative_distance_km
    END
FROM public.routes r
WHERE rs.route_id = r.id
  AND r.route_code = 'A-256' AND r.is_active = true
  AND rs.stop_id IN ('9a266003-0000-4000-8000-000000000033', '06889dae-e567-59f5-bd32-e95c214ac9ee')
  AND rs.is_active = true;

-- A-319: 210 Matuail (24.11), 215 Saddam Market (~24.95), 220 Signboard (25.64)
UPDATE public.route_stops rs
SET sequence_order = 215, cumulative_distance_km = 24.95
FROM public.routes r
WHERE rs.route_id = r.id
  AND r.route_code = 'A-319' AND r.is_active = true
  AND rs.stop_id = '9a266003-0000-4000-8000-000000000033'
  AND rs.is_active = true;

-- A-408: 32 Matuail (54.07), 33 Saddam Market (~55.46), 34 Signboard (56.60)
UPDATE public.route_stops rs
SET sequence_order = CASE
      WHEN rs.stop_id = '9a266003-0000-4000-8000-000000000033' THEN 33
      WHEN rs.stop_id = '06889dae-e567-59f5-bd32-e95c214ac9ee' THEN 34
    END,
    cumulative_distance_km = CASE
      WHEN rs.stop_id = '9a266003-0000-4000-8000-000000000033' THEN 55.46
      ELSE rs.cumulative_distance_km
    END
FROM public.routes r
WHERE rs.route_id = r.id
  AND r.route_code = 'A-408' AND r.is_active = true
  AND rs.stop_id IN ('9a266003-0000-4000-8000-000000000033', '06889dae-e567-59f5-bd32-e95c214ac9ee')
  AND rs.is_active = true;

-- 3. Mark the 11 resolved A-101 feedback rows as fixed in local review DB.
--    Note: Requires client rebuild/reinstall for OsrmRouteEngine fix and
--    promotion of this draft migration before marking fixed in live Supabase.
UPDATE public.feedback
SET status = 'fixed',
    resolved_at = timezone('utc'::text, now()),
    resolution_note = 'Fixed via two-pass corridor-aware OsrmRouteEngine (bearings + continue_straight + wrong-side snap pruning) and OSM-verified A-101 stop coordinates + Saddam Market/Signboard order fix (draft_fix_a101_stop_coords_and_order.sql).'
WHERE type = 'wrong_route_path'
  AND route_code = 'A-101'
  AND status = 'open';

COMMIT;
