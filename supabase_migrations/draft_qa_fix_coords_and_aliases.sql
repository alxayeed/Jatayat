-- Draft local-only QA repair migration (do NOT push to live Supabase without sign-off).
-- Fixes:
--   1. Clears fake (0.0, 0.0) CTG METRO coords so UI treats them honestly as missing.
--   2. Populates the 10 NULL-coord Dhaka stops with OSM-verified coordinates.
--   3. Fixes wrong-location Dhaka stops (Sonargaon hotel, Demra Staff Quarter,
--      Sultana Kamal Bridge, Nandan Park, Nordapara Bridge, Amulia Staff Quarter,
--      Bangabandhu College, Gazipura snapped to N3, Mouchak, A-249 Nawabganj cluster).
--   4. Splits South Keraniganj's Abdullahpur from Uttara's Abdullahpur on route A-430.
--   5. Adds 4 high-frequency unofficial stops (is_official = false) on verified route
--      segments: Shantinagar (A-430), Jasimuddin (A-430), Jahangir Gate (A-324),
--      Panthapath (A-432). Never touches public.fares or routes.total_stops.
--   6. Adds search_terms aliases for common commuter spellings/hyphens.

BEGIN;

-- 1. CTG METRO: clear Null Island (0.0, 0.0) coordinates & mark missing
UPDATE public.stops
SET lat = NULL,
    lng = NULL,
    coord_confidence = 'missing',
    coord_source = NULL
WHERE region = 'CTG METRO'
  AND lat = 0
  AND lng = 0;

-- 2. Fill the 10 NULL-coord Dhaka stops (verified via OSM Nominatim)
UPDATE public.stops SET lat = 23.697260, lng = 90.509467, coord_confidence = 'auto_matched', coord_source = 'osm'
WHERE is_active AND region = 'DHAKA METRO' AND name_en = 'Chittagong Road' AND lat IS NULL;

UPDATE public.stops SET lat = 23.625128, lng = 90.498404, coord_confidence = 'auto_matched', coord_source = 'osm'
WHERE is_active AND region = 'DHAKA METRO' AND name_en = 'Narayanganj' AND lat IS NULL;

UPDATE public.stops SET lat = 23.881169, lng = 90.361525, coord_confidence = 'auto_matched', coord_source = 'osm'
WHERE is_active AND region = 'DHAKA METRO' AND name_en = 'Diabari (Beribadh)' AND lat IS NULL;

UPDATE public.stops SET lat = 23.778754, lng = 90.339677, coord_confidence = 'auto_matched', coord_source = 'osm'
WHERE is_active AND region = 'DHAKA METRO' AND name_en = 'Beribadh' AND lat IS NULL;

UPDATE public.stops SET lat = 23.722824, lng = 90.431482, coord_confidence = 'auto_matched', coord_source = 'osm'
WHERE is_active AND region = 'DHAKA METRO' AND name_en = 'Manik Nagar' AND lat IS NULL;

UPDATE public.stops SET lat = 23.723422, lng = 90.412172, coord_confidence = 'auto_matched', coord_source = 'osm'
WHERE is_active AND region = 'DHAKA METRO' AND name_en = 'Ahadbox' AND lat IS NULL;

UPDATE public.stops SET lat = 23.664586, lng = 90.392798, coord_confidence = 'auto_matched', coord_source = 'osm'
WHERE is_active AND region = 'DHAKA METRO' AND name_en = 'Rajendrapur Bazar (Keraniganj)' AND lat IS NULL;

UPDATE public.stops SET lat = 23.743799, lng = 90.426607, coord_confidence = 'auto_matched', coord_source = 'osm'
WHERE is_active AND region = 'DHAKA METRO' AND name_en = 'Khilgaon Railgate' AND lat IS NULL;

UPDATE public.stops SET lat = 23.750536, lng = 90.424555, coord_confidence = 'auto_matched', coord_source = 'osm'
WHERE is_active AND region = 'DHAKA METRO' AND name_en = 'Khilgaon Taltola' AND lat IS NULL;

UPDATE public.stops SET lat = 23.749138, lng = 90.420170, coord_confidence = 'auto_matched', coord_source = 'osm'
WHERE is_active AND region = 'DHAKA METRO' AND name_en = 'Khilgaon Khidmah Hospital' AND lat IS NULL;

-- 3. Fix clearly wrong-location Dhaka stops
UPDATE public.stops SET lat = 23.749573, lng = 90.394873, coord_confidence = 'verified', coord_source = 'osm'
WHERE is_active AND region = 'DHAKA METRO' AND name_en = 'Sonargaon';

UPDATE public.stops SET lat = 23.719832, lng = 90.490457, coord_confidence = 'auto_matched', coord_source = 'osm'
WHERE is_active AND region = 'DHAKA METRO' AND name_en = 'Staff Quarter';

UPDATE public.stops SET lat = 23.719832, lng = 90.490457, coord_confidence = 'auto_matched', coord_source = 'osm'
WHERE is_active AND region = 'DHAKA METRO' AND name_en = 'Amulia Staff Quarter';

UPDATE public.stops SET lat = 23.719600, lng = 90.499800, coord_confidence = 'interpolated', coord_source = 'interpolated'
WHERE is_active AND region = 'DHAKA METRO' AND name_en = 'Sultana Kamal Bridge';

UPDATE public.stops SET lat = 24.030466, lng = 90.240272, coord_confidence = 'auto_matched', coord_source = 'osm'
WHERE is_active AND region = 'DHAKA METRO' AND name_en = 'Nandan Park';

UPDATE public.stops SET lat = 23.747633, lng = 90.448133, coord_confidence = 'auto_matched', coord_source = 'osm'
WHERE is_active AND region = 'DHAKA METRO' AND name_en = 'Nordapara Bridge';

UPDATE public.stops SET lat = 23.829400, lng = 90.367600, coord_confidence = 'interpolated', coord_source = 'interpolated'
WHERE is_active AND region = 'DHAKA METRO' AND name_en = 'Bangabandhu College';

UPDATE public.stops SET lat = 23.922097, lng = 90.392008, coord_confidence = 'auto_matched', coord_source = 'osm'
WHERE is_active AND region = 'DHAKA METRO' AND name_en = 'Gazipura' AND is_official = false;

UPDATE public.stops SET lat = 23.746000, lng = 90.412600, coord_confidence = 'interpolated', coord_source = 'interpolated'
WHERE is_active AND region = 'DHAKA METRO' AND name_en = 'Mouchak';

-- A-249 Nawabganj/Dohar cluster (previously misplaced in Bosila, Mohammadpur)
UPDATE public.stops SET lat = 23.649006, lng = 90.230112, coord_confidence = 'auto_matched', coord_source = 'osm'
WHERE is_active AND region = 'DHAKA METRO' AND name_en = 'Agla Bazar';

UPDATE public.stops SET lat = 23.644304, lng = 90.176104, coord_confidence = 'auto_matched', coord_source = 'osm'
WHERE is_active AND region = 'DHAKA METRO' AND name_en = 'Boxnagar';

UPDATE public.stops SET lat = 23.660798, lng = 90.143745, coord_confidence = 'auto_matched', coord_source = 'osm'
WHERE is_active AND region = 'DHAKA METRO' AND name_en = 'Shurganj';

UPDATE public.stops SET lat = 23.652995, lng = 90.165328, coord_confidence = 'auto_matched', coord_source = 'osm'
WHERE is_active AND region = 'DHAKA METRO' AND name_en = 'Bagmara';

UPDATE public.stops SET lat = 23.661007, lng = 90.161721, coord_confidence = 'auto_matched', coord_source = 'osm'
WHERE is_active AND region = 'DHAKA METRO' AND name_en = 'Nawabganj';

UPDATE public.stops SET lat = 23.659637, lng = 90.110597, coord_confidence = 'auto_matched', coord_source = 'osm'
WHERE is_active AND region = 'DHAKA METRO' AND name_en = 'Bandura';

UPDATE public.stops SET lat = 23.671692, lng = 90.076714, coord_confidence = 'auto_matched', coord_source = 'osm'
WHERE is_active AND region = 'DHAKA METRO' AND name_en = 'Baruakhali';

-- Remove fake Bosila dummy coordinate from Komarganj until verified
UPDATE public.stops SET lat = NULL, lng = NULL, coord_confidence = 'missing', coord_source = NULL
WHERE is_active AND region = 'DHAKA METRO' AND name_en = 'Komarganj' AND lat = 23.745071 AND lng = 90.347500;

-- 4. Split Abdullahpur (South Keraniganj) from Abdullahpur (Uttara) on route A-430
INSERT INTO public.stops (
  id, name_en, name_bn, region, lat, lng, coord_confidence, coord_source,
  search_terms, aliases_bn, route_codes, is_active, is_official
) VALUES (
  '9a266002-0000-4000-8000-000000000001',
  'Abdullahpur (South Keraniganj)',
  'আব্দুল্লাহপুর (দক্ষিণ কেরাণীগঞ্জ)',
  'DHAKA METRO',
  23.661404, 90.362114,
  'auto_matched', 'osm',
  'abdullahpur, keraniganj, south keraniganj, আব্দুল্লাহপুর, কেরাণীগঞ্জ',
  ARRAY['আব্দুল্লাহপুর কেরাণীগঞ্জ', 'দক্ষিণ কেরাণীগঞ্জ'],
  ARRAY['A-430'],
  true, true
)
ON CONFLICT (id) DO UPDATE SET
  lat = EXCLUDED.lat,
  lng = EXCLUDED.lng,
  coord_confidence = EXCLUDED.coord_confidence,
  coord_source = EXCLUDED.coord_source,
  search_terms = EXCLUDED.search_terms,
  aliases_bn = EXCLUDED.aliases_bn,
  route_codes = EXCLUDED.route_codes,
  is_active = true,
  is_official = true;

-- Re-point A-430 route_stops and fares from Uttara Abdullahpur to South Keraniganj Abdullahpur
WITH a430 AS (
  SELECT id FROM public.routes WHERE route_code = 'A-430' AND is_active LIMIT 1
),
uttara_abd AS (
  SELECT id FROM public.stops WHERE name_en = 'Abdullahpur' AND region = 'DHAKA METRO' AND is_active LIMIT 1
)
UPDATE public.route_stops rs
SET stop_id = '9a266002-0000-4000-8000-000000000001'
FROM a430, uttara_abd
WHERE rs.route_id = a430.id AND rs.stop_id = uttara_abd.id;

WITH a430 AS (
  SELECT id FROM public.routes WHERE route_code = 'A-430' AND is_active LIMIT 1
),
uttara_abd AS (
  SELECT id FROM public.stops WHERE name_en = 'Abdullahpur' AND region = 'DHAKA METRO' AND is_active LIMIT 1
)
UPDATE public.fares f
SET from_stop_id = '9a266002-0000-4000-8000-000000000001'
FROM a430, uttara_abd
WHERE f.route_id = a430.id AND f.from_stop_id = uttara_abd.id;

WITH a430 AS (
  SELECT id FROM public.routes WHERE route_code = 'A-430' AND is_active LIMIT 1
),
uttara_abd AS (
  SELECT id FROM public.stops WHERE name_en = 'Abdullahpur' AND region = 'DHAKA METRO' AND is_active LIMIT 1
)
UPDATE public.fares f
SET to_stop_id = '9a266002-0000-4000-8000-000000000001'
FROM a430, uttara_abd
WHERE f.route_id = a430.id AND f.to_stop_id = uttara_abd.id;

-- 5. Add 4 high-frequency unofficial stops (is_official = false) on verified routes
INSERT INTO public.stops (
  id, name_en, name_bn, region, lat, lng, coord_confidence, coord_source,
  search_terms, aliases_bn, route_codes, is_active, is_official
) VALUES
  (
    '9a266002-0000-4000-8000-000000000002',
    'Shantinagar', 'শান্তিনগর', 'DHAKA METRO',
    23.741716, 90.411789, 'auto_matched', 'osm',
    'shantinagar, shanti nagar, শান্তিনগর',
    ARRAY['শান্তিনগর মোড়'], ARRAY['A-430'], true, false
  ),
  (
    '9a266002-0000-4000-8000-000000000003',
    'Jasimuddin', 'জসীমউদ্দীন', 'DHAKA METRO',
    23.861220, 90.397293, 'auto_matched', 'osm',
    'jasimuddin, jashimuddin, uttara sector 3, uttara sector 1, জসিমউদ্দিন, জসীমউদ্দীন',
    ARRAY['জসিমউদ্দিন', 'জসিমউদ্দিন মোড়'], ARRAY['A-430'], true, false
  ),
  (
    '9a266002-0000-4000-8000-000000000004',
    'Jahangir Gate', 'জাহাঙ্গীর গেট', 'DHAKA METRO',
    23.775247, 90.390317, 'auto_matched', 'osm',
    'jahangir gate, jahangirgate, জাহাঙ্গীর গেট, জাহাঙ্গীরগেট',
    ARRAY['জাহাঙ্গীরগেট'], ARRAY['A-324'], true, false
  ),
  (
    '9a266002-0000-4000-8000-000000000005',
    'Panthapath', 'পান্থপথ', 'DHAKA METRO',
    23.750704, 90.386473, 'auto_matched', 'osm',
    'panthapath, pantha path, square hospital, পান্থপথ',
    ARRAY['পান্থপথ সিগন্যাল', 'স্কয়ার হাসপাতাল'], ARRAY['A-432'], true, false
  )
ON CONFLICT (id) DO UPDATE SET
  lat = EXCLUDED.lat,
  lng = EXCLUDED.lng,
  coord_confidence = EXCLUDED.coord_confidence,
  coord_source = EXCLUDED.coord_source,
  search_terms = EXCLUDED.search_terms,
  aliases_bn = EXCLUDED.aliases_bn,
  route_codes = EXCLUDED.route_codes,
  is_active = true,
  is_official = false;

-- Space sequence_order by x10 idempotently for A-430, A-324, A-432
UPDATE public.route_stops rs
SET sequence_order = rs.sequence_order * 10
FROM public.routes r
WHERE rs.route_id = r.id
  AND r.is_active
  AND r.route_code IN ('A-430', 'A-324', 'A-432')
  AND (
    SELECT MAX(rs2.sequence_order)
    FROM public.route_stops rs2
    WHERE rs2.route_id = r.id AND rs2.is_active
  ) < 50;

-- Insert the 4 unofficial stops into their exact intermediate sequence slots
INSERT INTO public.route_stops (route_id, stop_id, sequence_order, cumulative_distance_km, revision_id, is_active)
SELECT r.id, '9a266002-0000-4000-8000-000000000002', 95, 14.6, r.revision_id, true
FROM public.routes r
WHERE r.route_code = 'A-430' AND r.is_active
  AND NOT EXISTS (
    SELECT 1 FROM public.route_stops rs
    WHERE rs.route_id = r.id AND rs.stop_id = '9a266002-0000-4000-8000-000000000002'
  );

INSERT INTO public.route_stops (route_id, stop_id, sequence_order, cumulative_distance_km, revision_id, is_active)
SELECT r.id, '9a266002-0000-4000-8000-000000000003', 175, 30.0, r.revision_id, true
FROM public.routes r
WHERE r.route_code = 'A-430' AND r.is_active
  AND NOT EXISTS (
    SELECT 1 FROM public.route_stops rs
    WHERE rs.route_id = r.id AND rs.stop_id = '9a266002-0000-4000-8000-000000000003'
  );

INSERT INTO public.route_stops (route_id, stop_id, sequence_order, cumulative_distance_km, revision_id, is_active)
SELECT r.id, '9a266002-0000-4000-8000-000000000004', 55, 6.7, r.revision_id, true
FROM public.routes r
WHERE r.route_code = 'A-324' AND r.is_active
  AND NOT EXISTS (
    SELECT 1 FROM public.route_stops rs
    WHERE rs.route_id = r.id AND rs.stop_id = '9a266002-0000-4000-8000-000000000004'
  );

INSERT INTO public.route_stops (route_id, stop_id, sequence_order, cumulative_distance_km, revision_id, is_active)
SELECT r.id, '9a266002-0000-4000-8000-000000000005', 75, 13.1, r.revision_id, true
FROM public.routes r
WHERE r.route_code = 'A-432' AND r.is_active
  AND NOT EXISTS (
    SELECT 1 FROM public.route_stops rs
    WHERE rs.route_id = r.id AND rs.stop_id = '9a266002-0000-4000-8000-000000000005'
  );

-- 6. Populate search_terms aliases for common commuter spellings/hyphens/disambiguation
UPDATE public.stops SET search_terms = 'kawran bazar, karwan bazar, karwan, kawran, carwan bazar, কারওয়ান বাজার, কাওরান বাজার'
WHERE is_active AND region = 'DHAKA METRO' AND name_en = 'Kawran Bazar';

UPDATE public.stops SET search_terms = 'kalyanpur, kallyanpur, kallayanpur, কল্যাণপুর'
WHERE is_active AND region = 'DHAKA METRO' AND name_en = 'Kalyanpur';

UPDATE public.stops SET search_terms = 'bangla motor, banglamotor, bangla motar, বাংলামোটর, বাংলা মটর'
WHERE is_active AND region = 'DHAKA METRO' AND name_en = 'Bangla Motor';

UPDATE public.stops SET search_terms = 'rajlakshmi, rajlokkhi, rajlaxmi, uttara sector 4, রাজলক্ষ্মী, রাজলক্ষী'
WHERE is_active AND region = 'DHAKA METRO' AND name_en = 'Rajlakshmi';

UPDATE public.stops SET search_terms = 'basila, bosila, basila bridge, bosila bridge, বসিলা, বছিলা'
WHERE is_active AND region = 'DHAKA METRO' AND name_en = 'Basila Bridge';

UPDATE public.stops SET search_terms = 'sonargaon, hotel sonargaon, pan pacific sonargaon, kawran bazar, karwan bazar, সোনারগাঁও'
WHERE is_active AND region = 'DHAKA METRO' AND name_en = 'Sonargaon';

UPDATE public.stops SET search_terms = 'college gate, mirpur road college gate, shaheed suhrawardy, কলেজ গেট'
WHERE is_active AND region = 'DHAKA METRO' AND name_en = 'College Gate';

UPDATE public.stops SET search_terms = 'mirpur 1, mirpur-1, sony, মিরপুর ১, মিরপুর-১'
WHERE is_active AND region = 'DHAKA METRO' AND name_en = 'Mirpur-1';

UPDATE public.stops SET search_terms = 'mirpur 2, mirpur-2, stadium, মিরপুর ২, মিরপুর-২'
WHERE is_active AND region = 'DHAKA METRO' AND name_en = 'Mirpur-2';

UPDATE public.stops SET search_terms = 'mirpur 6, mirpur-6, মিরপুর ৬, মিরপুর-৬'
WHERE is_active AND region = 'DHAKA METRO' AND name_en = 'Mirpur-6';

UPDATE public.stops SET search_terms = 'mirpur 10, mirpur-10, মিরপুর ১০, মিরপুর-১০'
WHERE is_active AND region = 'DHAKA METRO' AND name_en = 'Mirpur-10';

UPDATE public.stops SET search_terms = 'mirpur 11, mirpur-11, মিরপুর ১১, মিরপুর-১১'
WHERE is_active AND region = 'DHAKA METRO' AND name_en = 'Mirpur-11';

UPDATE public.stops SET search_terms = 'mirpur 12, mirpur-12, pallabi, মিরপুর ১২, মিরপুর-১২'
WHERE is_active AND region = 'DHAKA METRO' AND name_en = 'Mirpur-12';

UPDATE public.stops SET search_terms = 'mirpur 14, mirpur-14, মিরপুর ১৪, মিরপুর-১৪'
WHERE is_active AND region = 'DHAKA METRO' AND name_en = 'Mirpur-14';

UPDATE public.stops SET search_terms = 'gazipur chowrasta, joydebpur chowrasta, chandana chowrasta, গাজীপুর চৌরাস্তা'
WHERE is_active AND region = 'DHAKA METRO' AND name_en = 'Gazipur Chowrasta';

UPDATE public.stops SET search_terms = 'joydevpur chowrasta, chandana chowrasta, gazipur chowrasta, জয়দেবপুর চৌরাস্তা'
WHERE is_active AND region = 'DHAKA METRO' AND name_en = 'Joydevpur Chowrasta';

UPDATE public.stops SET search_terms = 'green road, panthapath, farmgate, গ্রীন রোড'
WHERE is_active AND region = 'DHAKA METRO' AND name_en = 'Farmgate';

-- Bump active revision timestamp so clients re-sync cleanly
UPDATE public.revisions
SET data_updated_at = NOW() + interval '3 days'
WHERE is_active = true;

COMMIT;

NOTIFY pgrst, 'reload schema';
