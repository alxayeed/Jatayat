-- DRAFT ONLY — LOCAL DOCKER DB PILOT (`supabase_db_jatayat_local_db`).
-- DO NOT RUN AGAINST LIVE SUPABASE WITHOUT EXPLICIT REVIEW & APPROVAL.
--
-- Adds everyday commuter stops along the Tongi -> Joydevpur Chowrasta -> Konabari
-- stretch of active routes A-265 and A-266 (Jagannath University to Chandra):
--   - Inserts 7 new `stops` rows with `is_official = false` and OSM coordinates.
--   - Reuses existing `Cherag Ali` and `Board Bazar` rows (kept `is_official = true`
--     because they are official BRTA gazette checkpoints on route A-225).
--   - Spaces A-265/A-266 active `route_stops.sequence_order` by x10 (10..120) so
--     intermediate stops slot cleanly at 81..88 and 91.
--   - Stores Haversine-scaled `cumulative_distance_km` pinned to the exact BRTA
--     checkpoints (Tongi 27.0 km -> Joydevpur Chowrasta 38.0 km -> Konabari 45.0 km).
--   - NEVER modifies `fares` or `routes.total_stops`.

BEGIN;

-- 1. Upsert the 7 new everyday (non-gazette) stops with deterministic UUIDs.
INSERT INTO public.stops (
  id, name_bn, name_en, lat, lng, search_terms, region, route_codes,
  aliases_bn, is_active, is_official, coord_confidence, coord_source
) VALUES
  (
    '9a266001-0000-4000-8000-000000000001',
    'স্টেশন রোড',
    'Station Road',
    23.893056, 90.402030,
    'station road tongi স্টেশন রোড টঙ্গী gazipur',
    'DHAKA METRO',
    ARRAY['A-265', 'A-266'],
    ARRAY['টঙ্গী স্টেশন রোড', 'স্টেশন রোড টঙ্গী'],
    true, false, 'auto_matched', 'osm'
  ),
  (
    '9a266001-0000-4000-8000-000000000002',
    'টঙ্গী কলেজ গেট',
    'Tongi College Gate',
    23.908765, 90.398144,
    'tongi college gate college gate tongi টঙ্গী কলেজ গেট কলেজগেট gazipur',
    'DHAKA METRO',
    ARRAY['A-265', 'A-266'],
    ARRAY['কলেজ গেট (টঙ্গী)', 'টঙ্গী কলেজগেট'],
    true, false, 'auto_matched', 'osm'
  ),
  (
    '9a266001-0000-4000-8000-000000000003',
    'হোসেন মার্কেট',
    'Hossain Market',
    23.913221, 90.395778,
    'hossain market hossein market tongi হোসেন মার্কেট gazipur',
    'DHAKA METRO',
    ARRAY['A-265', 'A-266'],
    ARRAY['হোসেন মার্কেট টঙ্গী'],
    true, false, 'auto_matched', 'osm'
  ),
  (
    '9a266001-0000-4000-8000-000000000004',
    'গাজীপুরা',
    'Gazipura',
    23.921332, 90.391979,
    'gazipura gaji pura tongi গাজীপুরা gazipur',
    'DHAKA METRO',
    ARRAY['A-265', 'A-266'],
    ARRAY['গাজীপুরা টঙ্গী'],
    true, false, 'auto_matched', 'osm'
  ),
  (
    '9a266001-0000-4000-8000-000000000005',
    'বড়বাড়ি',
    'Borobari',
    23.935028, 90.386442,
    'borobari boro bari barabari বড়বাড়ি বড়বাড়ি gazipur',
    'DHAKA METRO',
    ARRAY['A-265', 'A-266'],
    ARRAY['বড়বাড়ি', 'বড় বাড়ী'],
    true, false, 'auto_matched', 'osm'
  ),
  (
    '9a266001-0000-4000-8000-000000000006',
    'মালেকের বাড়ি',
    'Maleker Bari',
    23.966191, 90.379957,
    'maleker bari malek bari মালেকের বাড়ি মালেকের বাড়ি gazipur board bazar',
    'DHAKA METRO',
    ARRAY['A-265', 'A-266'],
    ARRAY['মালেকের বাড়ি', 'মালেক বাড়ি'],
    true, false, 'auto_matched', 'osm'
  ),
  (
    '9a266001-0000-4000-8000-000000000007',
    'নাওজোড়',
    'Naojor',
    23.988609, 90.359698,
    'naojor nawjor naorjor নাওজোড় নাওজোড় নাওজোর gazipur bypass konabari',
    'DHAKA METRO',
    ARRAY['A-265', 'A-266'],
    ARRAY['নাওজোড়', 'নাওজোর'],
    true, false, 'auto_matched', 'osm'
  )
ON CONFLICT (id) DO UPDATE SET
  name_bn = EXCLUDED.name_bn,
  name_en = EXCLUDED.name_en,
  lat = EXCLUDED.lat,
  lng = EXCLUDED.lng,
  search_terms = EXCLUDED.search_terms,
  aliases_bn = EXCLUDED.aliases_bn,
  is_official = false,
  coord_confidence = EXCLUDED.coord_confidence,
  coord_source = EXCLUDED.coord_source,
  is_active = true;

-- 2. Tag reused existing stops (Cherag Ali & Board Bazar) with A-265/A-266 while keeping is_official = true.
UPDATE public.stops
SET route_codes = (
  SELECT ARRAY_AGG(code ORDER BY code)
  FROM (
    SELECT DISTINCT unnest(COALESCE(route_codes, ARRAY[]::text[]) || ARRAY['A-265', 'A-266']) AS code
  ) t
)
WHERE id IN (
  'a7c1f173-634c-5568-a597-3c8e7a792c39', -- Cherag Ali
  '2b07a900-25a2-5538-8598-a39a0ae94862'  -- Board Bazar
);

-- 3. Space active A-265 & A-266 sequence_order values by x10 (idempotent: only if max <= 20).
UPDATE public.route_stops rs
SET sequence_order = rs.sequence_order * 10
FROM public.routes r
WHERE rs.route_id = r.id
  AND r.route_code IN ('A-265', 'A-266')
  AND r.is_active = true
  AND rs.is_active = true
  AND NOT EXISTS (
    SELECT 1 FROM public.route_stops rs2
    WHERE rs2.route_id = r.id AND rs2.is_active = true AND rs2.sequence_order > 20
  );

-- 4. Insert the 9 intermediate stops into active A-265 & A-266 route_stops (idempotent).
WITH target_routes AS (
  SELECT id, revision_id FROM public.routes
  WHERE route_code IN ('A-265', 'A-266') AND is_active = true
),
pilot_stops (stop_id, sequence_order, cumulative_distance_km) AS (
  VALUES
    ('9a266001-0000-4000-8000-000000000001'::uuid, 81, 27.1), -- Station Road
    ('a7c1f173-634c-5568-a597-3c8e7a792c39'::uuid, 82, 28.6), -- Cherag Ali (existing, official on A-225)
    ('9a266001-0000-4000-8000-000000000002'::uuid, 83, 28.9), -- Tongi College Gate
    ('9a266001-0000-4000-8000-000000000003'::uuid, 84, 29.4), -- Hossain Market
    ('9a266001-0000-4000-8000-000000000004'::uuid, 85, 30.4), -- Gazipura
    ('9a266001-0000-4000-8000-000000000005'::uuid, 86, 32.0), -- Borobari
    ('2b07a900-25a2-5538-8598-a39a0ae94862'::uuid, 87, 33.1), -- Board Bazar (existing, official on A-225)
    ('9a266001-0000-4000-8000-000000000006'::uuid, 88, 35.5), -- Maleker Bari
    ('9a266001-0000-4000-8000-000000000007'::uuid, 91, 40.3)  -- Naojor
)
INSERT INTO public.route_stops (
  route_id, stop_id, sequence_order, cumulative_distance_km, revision_id, is_active
)
SELECT tr.id, ps.stop_id, ps.sequence_order, ps.cumulative_distance_km, tr.revision_id, true
FROM target_routes tr
CROSS JOIN pilot_stops ps
WHERE NOT EXISTS (
  SELECT 1 FROM public.route_stops existing
  WHERE existing.route_id = tr.id
    AND existing.stop_id = ps.stop_id
    AND existing.is_active = true
);

-- 5. Bump active revision watermark so connected dev builds re-sync immediately.
UPDATE public.revisions
SET data_updated_at = NOW() + interval '2 days'
WHERE is_active = true;

COMMIT;
