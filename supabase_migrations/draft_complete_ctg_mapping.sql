-- Draft migration: Complete CTG Metro stop geocoding & fix misplaced stops (feedback 59e00e56)
-- Target: LOCAL Supabase ONLY until explicitly reviewed & promoted to live.
-- Notes:
--   * Zero fabricated coordinates; all pins are anchored to OSM nodes, ADB PCT safeguards coordinates,
--     or exact BRTA corridor road snaps verified with OSRM.
--   * Official BRTA fares and cumulative_distance_km on official stops are untouched.

BEGIN;

-- 1. Fix Drydock (ড্রাইডক) on Route 05: was pinned to Drydock Colony Primary School Playground
--    (22.270637, 91.779765) ~3.8 km west of Airport Rd. Move to Chittagong Dry Dock Ltd. (CDDL),
--    Airport Rd (OSM node/5676815689, 1.277 km from Standard Asiatic Oil).
UPDATE public.stops
SET lat = 22.268803,
    lng = 91.816380,
    coord_source = 'osm',
    coord_confidence = 'verified'
WHERE id = '5e63386b-cac0-4ac5-8ad9-57926eafa882';

-- 2. Followtila (ফলোটিলা) on Route 05 — official BRTA transliteration of Flotilla Gate (ফ্লোটিলা গেট).
--    Snapped to নৌ সদর দপ্তর সড়ক (44.8m from Bangladesh Navy Motor Transport Workshop;
--    1.066 km east of Cement Crossing, matching official 10.6 -> 11.6 km spacing).
UPDATE public.stops
SET lat = 22.279678,
    lng = 91.790402,
    coord_source = 'osm',
    coord_confidence = 'needs_review',
    search_terms = CASE
      WHEN COALESCE(search_terms, '') ILIKE '%flotilla%' THEN search_terms
      ELSE concat_ws(', ', NULLIF(search_terms, ''), 'flotilla, flotilla gate, navy flotilla, ফ্লোটিলা')
    END,
    aliases_bn = CASE
      WHEN 'ফ্লোটিলা' = ANY(COALESCE(aliases_bn, ARRAY[]::text[])) THEN aliases_bn
      ELSE array_append(COALESCE(aliases_bn, ARRAY[]::text[]), 'ফ্লোটিলা')
    END
WHERE id = '3612b2db-11d9-4f4c-a53d-783f95a15964';

-- 3. Koylar Depo (কয়লার ডিপু) on Route 05 — former Coal Depot site on Airport Rd, now
--    Patenga Container Terminal (PCT) per ADB Jan 2026 Safeguards DDR (22.267080, 91.825300),
--    snapped 19.1m onto Airport Rd beside Ctg Boat Club (1.315 km east of CDDL Drydock).
UPDATE public.stops
SET lat = 22.266911,
    lng = 91.825261,
    coord_source = 'manual',
    coord_confidence = 'needs_review'
WHERE id = '81e278ad-1bc9-44a1-b3b7-b01c6980d215';

-- 4. Nahar CNG (নাহার সিএনজি) on Route 01 — 2590 Shah Amanat Setu Sarak (A G Rd), East Bakalia,
--    between Kalamia Bazar (2.0 km) and Ek Kilometer (4.0 km). Snapped directly on
--    চট্টগ্রাম-কক্সবাজার মহাসড়ক midpoint (0m snap), 38m from Fulkoli Food Factory (Ward 17).
UPDATE public.stops
SET lat = 22.354990,
    lng = 91.852912,
    coord_source = 'interpolated',
    coord_confidence = 'needs_review'
WHERE id = 'da8623a9-bfc8-4e16-9002-32bf1a616d14';

-- 5. Shorafat Petrol Pump (শরাফত পেট্রোল পাম্প) on Routes 02 & 10 — Sharafat Ullah Petrol Pump,
--    Arakan Rd, Old Chandgaon near Hazera-Taju University College (22.3781, 91.8540).
--    Snapped 38.2m onto চট্টগ্রাম-কক্সবাজার মহাসড়ক (0m road offset).
UPDATE public.stops
SET lat = 22.378335,
    lng = 91.853728,
    coord_source = 'osm',
    coord_confidence = 'needs_review'
WHERE id = '2dce6d5a-1e7e-4d8a-b7be-ea689bcb9783';

-- 6. Patenga (পতেঙ্গা, unofficial) on Routes 06, 10, 11 — anchored to Chor Para Bus Stand
--    (OSM node/12169804593) squarely on the Katgarh -> Sea Beach road (0.00 km detour; replaces
--    Patenga 15 No. Bus Stop which caused a 3.2 km east-west backtrack).
UPDATE public.stops
SET lat = 22.251570,
    lng = 91.790840,
    coord_source = 'osm',
    coord_confidence = 'needs_review'
WHERE id = '9a266003-0000-4000-8000-000000000067';

-- 7. Tulatoli (তুলাতলী, unofficial) on Route 01 — Bakalia Tulatoli on Shah Amanat Bridge
--    Connecting Rd (22.3385, 91.8530, snapped 8.6m onto road). Geographically sits between
--    Rajakhali and Bakolia/Kalamia Bazar (not north of Kalamia Bazar).
UPDATE public.stops
SET lat = 22.338574,
    lng = 91.852975,
    coord_source = 'manual',
    coord_confidence = 'needs_review'
WHERE id = '9a266004-0000-4000-8100-000000000002';

-- Reorder Route 01 unofficial stops so Rajakhali -> Tulatoli -> Bakolia -> Kalamia Bazar
-- progresses monotonically north (official stop sequence/distances unchanged).
UPDATE public.route_stops
SET sequence_order = CASE stop_id
      WHEN '9a266004-0000-4000-8100-000000000002'::uuid THEN 3  -- Tulatoli (Bakalia)
      WHEN '9a266004-0000-4000-8100-000000000001'::uuid THEN 4  -- Bakolia
      WHEN 'b4c74308-d54b-49e3-ac2c-3f5e68594d42'::uuid THEN 5  -- Kalamia Bazar (official 2.0 km)
      ELSE sequence_order
    END,
    cumulative_distance_km = CASE stop_id
      WHEN '9a266004-0000-4000-8100-000000000002'::uuid THEN 1.25
      WHEN '9a266004-0000-4000-8100-000000000001'::uuid THEN 1.50
      ELSE cumulative_distance_km
    END
WHERE route_id = '5b050d4e-2f79-490c-8bc3-6aa3ccdfff2b'
  AND stop_id IN (
    '9a266004-0000-4000-8100-000000000002'::uuid,
    '9a266004-0000-4000-8100-000000000001'::uuid,
    'b4c74308-d54b-49e3-ac2c-3f5e68594d42'::uuid
  )
  AND is_active = true;

-- 8. Khatiber Hat (খতিবের হাট, unofficial, 0 fares) — real location is in Panchlaish-Chandgaon
--    near Bahaddarhat/Muradpur (OSM node/2813018130: 22.373235, 91.839909), ~3.8 km east of
--    Route 08 (Shershah Colony -> Baizid). Geocode to its true location and remove the erroneous
--    unofficial Route 08 link to prevent an ~8 km detour.
UPDATE public.stops
SET lat = 22.373235,
    lng = 91.839909,
    coord_source = 'osm',
    coord_confidence = 'verified'
WHERE id = '9a266004-0000-4000-8100-000000000018';

UPDATE public.route_stops
SET is_active = false
WHERE route_id = 'b37a13e3-8c83-41de-8249-c5d9008da6fa'
  AND stop_id = '9a266004-0000-4000-8100-000000000018'
  AND is_active = true;

-- 9. Navy Mor (নেভি মোড়, unofficial, 0 fares) — no "Navy Mor" exists between Katgarh and
--    Airport(CTG) on Route 05 (added without coordinates in draft_expand_unofficial_stops_all_routes.sql).
--    Deactivate the unverified unofficial stop and its Route 05 link instead of fabricating coords.
UPDATE public.route_stops
SET is_active = false
WHERE route_id = '84026e23-610a-4201-b3b5-e98e920291c4'
  AND stop_id = '9a266003-0000-4000-8000-000000000068'
  AND is_active = true;

UPDATE public.stops
SET is_active = false,
    coord_confidence = 'missing'
WHERE id = '9a266003-0000-4000-8000-000000000068';

-- 10. Mil Bazar (মিল বাজার, unused orphan: 0 route_stops, 0 fares, 0 feedback) — matches OSM
--     ষ্টীল মিল বাজার (Steel Mill Bazar) beside Steel Mill.
UPDATE public.stops
SET lat = 22.270431,
    lng = 91.788372,
    coord_source = 'osm',
    coord_confidence = 'auto_matched'
WHERE id = '8bd2510a-c5db-4fd7-84f3-76446f0f6436';

-- 11. Sync stops.route_codes for affected CTG stops from active route_stops.
UPDATE public.stops s
SET route_codes = COALESCE(
  (SELECT array_agg(DISTINCT r.route_code ORDER BY r.route_code)
   FROM public.route_stops rs
   JOIN public.routes r ON r.id = rs.route_id
   WHERE rs.stop_id = s.id AND rs.is_active = true AND r.is_active = true),
  ARRAY[]::text[]
)
WHERE s.region = 'CTG METRO'
  AND s.id IN (
    '9a266004-0000-4000-8100-000000000018',
    '9a266003-0000-4000-8000-000000000068'
  );

COMMIT;
