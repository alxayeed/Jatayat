-- Draft migration: Fix A-102 / A-105 feedback stop pins and bump revision watermark
-- Status: LOCAL ONLY — NOT yet applied to live Supabase.
--
-- Addresses open feedbacks on A-102 and A-105:
--   - 31dde3c9 (A-102, "missing line"): Sadarghat (Victoria Park) terminal pin sat inside park (33m from road curb)
--   - 2b0e6b07 (A-102, "wrong turns or paths"): Pallabi (Mirpur-12) pin sat on residential Road 14, causing side-street loop + U-turn
--   - 20258e51 (A-102, "is the yellow dot a stop? if so, off the road"): IDB unofficial stop sat 18m west on northbound carriageway
--   - 0ffd83e8 (A-105, "Missing line"): Duaripara terminal pin snapped 24.5m south of Rupnagar Rd pin under eastbound bearing
--   - Also forces client auto-resync by bumping public.revisions.data_updated_at past the stale
--     2027-01-12T16:04:05Z watermark left behind by draft_cleanup_orphaned_stops.sql. That causes
--     clients stuck on pre-audit data (19f9e670 Sukrabad, e10130a1 & 2b0e6b07 Mirpur 11.5, plus
--     draft_fix_a101_stop_coords_and_order.sql and draft_complete_ctg_mapping.sql) to pick up all fixes.

BEGIN;

-- 1. Pallabi (Mirpur-12): move from residential Road 14 (23.827134, 90.363592)
--    to Pallabi Metro stop position on Begum Rokeya Sharani southbound carriageway.
UPDATE public.stops
SET lat = 23.826158,
    lng = 90.364352,
    coord_source = 'osm',
    coord_confidence = 'verified'
WHERE id = 'fa35af9d-5869-53e3-8310-afc57853413d';

-- 2. Duaripara: move to the Rupnagar Rd / east-west junction so eastbound departure
--    snaps cleanly at 0m with no visual terminal gap on A-105, A-110, and A-119.
UPDATE public.stops
SET lat = 23.827049,
    lng = 90.356969,
    coord_source = 'interpolated',
    coord_confidence = 'verified'
WHERE id = '46ae7161-3cae-5e3f-a826-986820b1f74a';

-- 3. IDB (unofficial): center on Begum Rokeya Sharani median between northbound
--    (23.778780, 90.379931) and southbound (23.778824, 90.380100) carriageways (~9m each side).
UPDATE public.stops
SET lat = 23.778802,
    lng = 90.380015,
    coord_source = 'interpolated',
    coord_confidence = 'verified'
WHERE id = '9a266003-0000-4000-8000-000000000015';

-- 4. Sadarghat (Victoria Park): move from park interior (33m off-road) to east road
--    perimeter where A-102 and A-119 terminate (0m snap on arrival).
UPDATE public.stops
SET lat = 23.709131,
    lng = 90.412662,
    coord_source = 'osm',
    coord_confidence = 'verified'
WHERE id = 'f3c97ac2-df5d-5685-83a3-9ced46f49a8a';

-- 5. Bump revisions.data_updated_at strictly past current max so every synced client
--    (including Web browsers stuck at 2027-01-12T16:04:05Z) automatically pulls all
--    draft_qa_all_routes_audit_fixes.sql, draft_complete_ctg_mapping.sql, and these fixes.
UPDATE public.revisions
SET data_updated_at = GREATEST(data_updated_at + interval '1 minute', NOW())
WHERE is_active = true;

COMMIT;
