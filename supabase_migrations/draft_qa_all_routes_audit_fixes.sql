-- ============================================================================
-- DRAFT ONLY — LOCAL REVIEW FIRST, DO NOT PUSH TO LIVE SUPABASE
-- All-Routes QA Audit Fixes (DHAKA METRO 114 routes + CTG METRO 10 routes)
-- Strictly preserves official fares.fare_amount, fares.travel_distance_km,
-- and official route_stops.cumulative_distance_km.
-- ============================================================================
BEGIN;

-- 1. Split Sonargaon (Mograpara) from Pan Pacific Sonargaon
-- NOTE: Uses UUID 9a266004-0000-4000-8000-999999999001 to avoid colliding with Bilamalia (...000000000001).
INSERT INTO public.stops (id, name_en, name_bn, region, lat, lng, is_official, coord_source, coord_confidence, is_active)
VALUES ('9a266004-0000-4000-8000-999999999001', 'Sonargaon (Mograpara)', 'সোনারগাঁও (মোগরাপাড়া)', 'DHAKA METRO', 23.636000, 90.594890, true, 'osm', 'verified', true)
ON CONFLICT (id) DO UPDATE SET
  name_en = EXCLUDED.name_en,
  name_bn = EXCLUDED.name_bn,
  lat = EXCLUDED.lat,
  lng = EXCLUDED.lng,
  coord_source = EXCLUDED.coord_source,
  coord_confidence = EXCLUDED.coord_confidence,
  is_active = true;
UPDATE public.route_stops rs
SET stop_id = '9a266004-0000-4000-8000-999999999001'
FROM public.routes r, public.stops s
WHERE rs.route_id = r.id
  AND rs.stop_id = s.id
  AND r.route_code IN ('A-255', 'A-256', 'A-406')
  AND s.id = 'd02c3ac8-cdcb-5e59-a7a5-4239ed7b7b88';
UPDATE public.fares f
SET from_stop_id = '9a266004-0000-4000-8000-999999999001'
FROM public.routes r
WHERE f.route_id = r.id
  AND r.route_code IN ('A-255', 'A-256', 'A-406')
  AND f.from_stop_id = 'd02c3ac8-cdcb-5e59-a7a5-4239ed7b7b88';
UPDATE public.fares f
SET to_stop_id = '9a266004-0000-4000-8000-999999999001'
FROM public.routes r
WHERE f.route_id = r.id
  AND r.route_code IN ('A-255', 'A-256', 'A-406')
  AND f.to_stop_id = 'd02c3ac8-cdcb-5e59-a7a5-4239ed7b7b88';

-- 2. Dhaka Metro coordinate updates (81 stops)
-- Airport: OSM Biman Bandar Bus Stop (was 79m off)
UPDATE public.stops SET lat = 23.851600, lng = 90.407340, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '410cdba4-6cdc-57f2-8555-443661987cd5';
-- Amin Bazar: OSM Aminbazar Bus Station on Dhaka-Aricha Hwy (was 594m off)
UPDATE public.stops SET lat = 23.786330, lng = 90.329250, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'a9d04aa1-f14b-56fa-8087-b7e24635e32f';
-- Ansar Camp: OSM Ansar Camp Bus stop (was 90m off)
UPDATE public.stops SET lat = 23.791130, lng = 90.353590, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '7342d138-261f-5c77-b2ce-8794c1b4cf15';
-- Azimpur: OSM Azimpur Bus stop
UPDATE public.stops SET lat = 23.727460, lng = 90.386410, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '0f35fc64-fd9a-5129-aff6-8e40f7369a97';
-- BNS Center: OSM BNS Bus Stop on Dhaka-Mymensingh Hwy (was 96m west)
UPDATE public.stops SET lat = 23.870810, lng = 90.400380, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000004';
-- Badda: Middle Badda (was 0.0m duplicate of Uttar Badda)
UPDATE public.stops SET lat = 23.780800, lng = 90.426270, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '723b2177-3aae-5d8f-9912-a098b949cf00';
-- Badda Link Road/Middle Badda: Projected Badda Link Road/Middle Badda onto Gulshan Badda Link Road (was 37m off)
UPDATE public.stops SET lat = 23.780633, lng = 90.424426, coord_source = 'interpolated', coord_confidence = 'verified' WHERE id = '69052c61-8649-5443-8dad-8973771deb73';
-- Baipail: OSM Baipaile bus stop (was 127m off)
UPDATE public.stops SET lat = 23.937840, lng = 90.270060, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'dcff5666-2688-5c66-b4c8-cb15d319ef72';
-- Banani: OSM Banani Police Station Bus stop on New Airport Rd (was 727m east in residential area)
UPDATE public.stops SET lat = 23.791640, lng = 90.400700, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '4952df79-810a-51df-8b8b-5b4cbdae75f3';
-- Bangabandhu College: OSM way 284328283 Pallabi Govt (Bangabandhu) College, Ceramic Ave (was 800m west)
UPDATE public.stops SET lat = 23.830230, lng = 90.375280, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'fb18e824-2f26-5ca9-9862-dbba6ae4c998';
-- Bangabazar: Projected Bangabazar onto S. Kamruzzaman Sharani (was 68m off)
UPDATE public.stops SET lat = 23.723142, lng = 90.405732, coord_source = 'interpolated', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000056';
-- Bangla College: Projected Bangla College onto Darus Salam Rd (was 53m west)
UPDATE public.stops SET lat = 23.783960, lng = 90.353120, coord_source = 'interpolated', coord_confidence = 'verified' WHERE id = 'eeae679e-6960-5ace-9c77-ca5bd790528d';
-- Bank Colony: OSM Majidpur Bazaar (Bank Colony) Bus stop on Dhaka-Aricha Hwy (was 133m west)
UPDATE public.stops SET lat = 23.844980, lng = 90.256740, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000044';
-- Bank Town: OSM Bank Town Bus stop on Dhaka-Aricha Hwy (was 165m east)
UPDATE public.stops SET lat = 23.821400, lng = 90.257990, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000041';
-- Bhawar Viti (South Keraniganj): Bhawar Viti Bus Stand Mosque on Dhaka-Mawa Expressway (was 5.2km east, causing +6.2km spike on A-430)
UPDATE public.stops SET lat = 23.658690, lng = 90.352620, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '0504ea1e-6271-5b1a-8261-8f0ae7dea60d';
-- Boikali Hotel: Begum Rokeya Sharani between Hall Purobi (Mirpur 11.5) & Mirpur-11 (per BRTA A-102 ~0.3km south of 11.5)
UPDATE public.stops SET lat = 23.817360, lng = 90.365680, coord_source = 'interpolated', coord_confidence = 'auto_matched' WHERE id = 'da5b9935-eb15-5048-9c55-11f32ec281d8';
-- Bosila 40 Feet: OSM Bosilla More bus stop (was 0.0m duplicate of Basila Bridge)
UPDATE public.stops SET lat = 23.755820, lng = 90.356670, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000054';
-- Chairman Bari: OSM Chairman Bari Bus on New Airport Rd (was 102m east)
UPDATE public.stops SET lat = 23.788780, lng = 90.400220, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000017';
-- Chashara Bus Stand: OSM Chashara Zia Hall Bus Stop
UPDATE public.stops SET lat = 23.624100, lng = 90.499450, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '04147dff-db69-5b11-b7e7-549d971ce763';
-- College Gate: OSM College Gate Bus stop (was 93m off)
UPDATE public.stops SET lat = 23.769420, lng = 90.368890, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'fb745b98-7b1b-52dc-9c56-e2b482229469';
-- Darussalam: OSM Darussalam Bus stop (south/east of Technical)
UPDATE public.stops SET lat = 23.780050, lng = 90.354210, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'a3955ebe-596b-50cc-8e75-0e578e83976d';
-- Dhanmondi 32: OSM Dhanmondi 32 No. Bus Stopage on Mirpur Rd (was 133m west)
UPDATE public.stops SET lat = 23.751730, lng = 90.377870, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000022';
-- Dhaur: OSM Dhour Bus Stopage (was 602m off)
UPDATE public.stops SET lat = 23.893310, lng = 90.366610, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '4b610fd2-1787-51c9-9840-195edccc7051';
-- EPZ: OSM Dhaka EPZ Bus Stand on southbound Nabinagar-Chandra Hwy (was 355m off; Pass 4 aligned to southbound carriageway to avoid +6.26 km north loop on A-190)
UPDATE public.stops SET lat = 23.950440, lng = 90.274330, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '2a644220-e413-50c0-863a-810d25259b57';
-- Gabtoli: OSM Gabtoli Bus Stand (was 57m off)
UPDATE public.stops SET lat = 23.783420, lng = 90.343810, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '2ad81ccf-b68e-5963-a8dc-ffe7c3e9f318';
-- Gulshan-1: OSM Gulshan Bus stop (was 99m off)
UPDATE public.stops SET lat = 23.780290, lng = 90.416300, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '989b6035-2967-5ecc-a18f-54fa119c5c4f';
-- Haji Para: Projected Haji Para onto DIT Road (was 66m off)
UPDATE public.stops SET lat = 23.752305, lng = 90.414168, coord_source = 'interpolated', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000028';
-- Hemayetpur: OSM Hemayetpur bus stop on Dhaka-Aricha Hwy (was 172m off)
UPDATE public.stops SET lat = 23.793370, lng = 90.271220, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'ca6415af-2d03-59db-8184-8da3cc4b0d0f';
-- IDB: Projected IDB stop onto Begum Rokeya Sharani (was 63m west on alley)
UPDATE public.stops SET lat = 23.778780, lng = 90.379930, coord_source = 'interpolated', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000015';
-- Jahangirnagar: OSM Jahangirnagar Main Gate Bus Stop on Dhaka-Aricha Hwy (was 720m inside campus)
UPDATE public.stops SET lat = 23.879190, lng = 90.273100, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000046';
-- Jamuna Future Park: Projected Jamuna Future Park gate onto road (was 229m inside mall)
UPDATE public.stops SET lat = 23.812460, lng = 90.424460, coord_source = 'interpolated', coord_confidence = 'verified' WHERE id = '6cafa723-ecc7-57bb-899b-4aba0c244a51';
-- Janapath: OSM North Saidabad / Janapath Bus stop (was 137m off)
UPDATE public.stops SET lat = 23.712160, lng = 90.430010, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '5a642ce0-a6cc-5dbe-a1a3-470cdb59be82';
-- Jasimuddin: OSM Jashimuddin Bus Stopage on Dhaka-Mymensingh Hwy (was 283m west)
UPDATE public.stops SET lat = 23.860860, lng = 90.400050, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266002-0000-4000-8000-000000000003';
-- Jatrabari: OSM Jatrabari Bus stop (was 119m off)
UPDATE public.stops SET lat = 23.709770, lng = 90.434250, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'eef34ab8-3efa-54c7-9b46-05ba31cca04f';
-- Kakrail: OSM Kakrail Bus Stop (was 313m south)
UPDATE public.stops SET lat = 23.737490, lng = 90.408680, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '8a13af3f-081a-5109-a577-084ba8bd2e51';
-- Kalabagan: OSM Kalabagan Bus Stop stop_position on Mirpur Rd (was 305m east)
UPDATE public.stops SET lat = 23.747660, lng = 90.380400, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'f4a16db3-7d60-529c-b174-1e65fb01b70f';
-- Kalapani: OSM way 498825656 Kalapani area, Pallabi (minor refinement)
UPDATE public.stops SET lat = 23.835850, lng = 90.377500, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'cabec7c2-8fc5-5d90-a4f2-89463cc34b92';
-- Kalyanpur: OSM Kalyanpur Bus stop (was 57m off)
UPDATE public.stops SET lat = 23.778210, lng = 90.360970, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '1b327af6-1506-50ff-aaa7-fd9b9ed7bacd';
-- Kamarpara: OSM Kamarpara Bus Stopage (was 478m off)
UPDATE public.stops SET lat = 23.891160, lng = 90.388580, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '64a81fa2-dd9f-5e4b-b9d3-0f731ec609fe';
-- Kawla: OSM Kawlar Railgate Bus Station on New Airport Rd (was 463m east)
UPDATE public.stops SET lat = 23.845820, lng = 90.412730, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000003';
-- Kazipara: OSM Kazipara Bus Stand (was 258m off)
UPDATE public.stops SET lat = 23.797110, lng = 90.372990, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '1abc5a75-ad6d-5282-99d8-ee4d23590021';
-- Khamarbari: OSM Khamarbari bus stop on Manik Mia Ave
UPDATE public.stops SET lat = 23.758470, lng = 90.383250, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'e781da71-b4fa-56e2-9afb-336f96571609';
-- Khilkhet: OSM Khilkhet Bus Stop on New Airport Rd (was 554m east inside suburb)
UPDATE public.stops SET lat = 23.829700, lng = 90.419980, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '8ffdd13a-31db-5f5e-877a-926c2ab03f14';
-- Malibagh: OSM Malibag Mor bus stop (was 490m north near Railgate, causing 14 inversions)
UPDATE public.stops SET lat = 23.744260, lng = 90.414240, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '13635129-d903-543b-8230-2ffad4187257';
-- Manik Mia Avenue: OSM Parliament House Bus stop on Manik Mia Ave
UPDATE public.stops SET lat = 23.758770, lng = 90.380390, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '5d5b128d-122a-41d9-83cc-5cfde22db5b6';
-- Merul Badda: Projected Merul Badda onto DIT Road (was 51m off)
UPDATE public.stops SET lat = 23.772296, lng = 90.425587, coord_source = 'interpolated', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000025';
-- Mirpur 11.5: OSM Hall Purobi / Sare 11 on Begum Rokeya Sharani (fixes A-102/A-105/A-111/A-119 inversion)
UPDATE public.stops SET lat = 23.819060, lng = 90.365230, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'bf3cd318-bbc8-52d6-8c68-419d0c90ba31';
-- Mirpur-10: OSM Mirpur 10 Circle Bus stop (was 94m off)
UPDATE public.stops SET lat = 23.807570, lng = 90.368590, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a48e586-0e3c-5dca-8872-1fbdf506e885';
-- Mirpur-2: OSM Mirpur 2 Bus Stop (was 634m west at suburb centroid)
UPDATE public.stops SET lat = 23.805390, lng = 90.363130, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '3576cfc8-840d-5097-9a5f-6b4525240297';
-- Mohakhali: OSM Mohakhali Commercial Area Bus stop on main corridor (was 576m east inside terminal)
UPDATE public.stops SET lat = 23.780860, lng = 90.399210, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '5fa54272-655f-53c8-b06c-57437ee2a35e';
-- Motijheel (Shapla Chattar): Projected Motijheel (Shapla Chattar) onto Motijheel Road (was 35m off)
UPDATE public.stops SET lat = 23.727050, lng = 90.420902, coord_source = 'interpolated', coord_confidence = 'verified' WHERE id = 'c0550e08-7f48-5273-b83c-4ab32d727104';
-- Mouchak: OSM Mouchak Mor Bus stop (was 45m off)
UPDATE public.stops SET lat = 23.745870, lng = 90.412180, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '57a32620-f3ab-5861-a87a-45aa54a6f494';
-- Nabinagar (Savar): OSM Nobinagar Bus Stop (was 406m off)
UPDATE public.stops SET lat = 23.911850, lng = 90.260500, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'aa8e5f3b-6828-564d-8872-4ea8ee0e1400';
-- Nadda: OSM Norda Bus Stop (was 13.3m duplicate of Bashundhara)
UPDATE public.stops SET lat = 23.809400, lng = 90.421280, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'f2f7c283-0e80-5645-a771-a922cf9fdb47';
-- Nandan Park: OSM Nandan Theme Park bus stop (was 183m off)
UPDATE public.stops SET lat = 24.031200, lng = 90.241880, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'dc144740-a197-5818-8f5a-388db5338789';
-- Narayanganj: Narayanganj Launch Terminal / Bus Stand (was north of Chashara, causing 175° inversions on A-228/A-236/A-288)
UPDATE public.stops SET lat = 23.616670, lng = 90.505630, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'a958e132-2414-4fbf-b5eb-692becf3d5c6';
-- National University: Projected National University onto Dhaka-Mymensingh (was 62m off)
UPDATE public.stops SET lat = 23.950359, lng = 90.381183, coord_source = 'interpolated', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000006';
-- New Market: OSM New Market Bus stop on Mirpur Rd (was 53m off)
UPDATE public.stops SET lat = 23.734220, lng = 90.384470, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '3b758a03-cd32-5b2a-b13a-a99623f0f0a3';
-- Nikunja: Projected Nikunja onto New Airport Road (was 217m west inside Nikunja residential area)
UPDATE public.stops SET lat = 23.832591, lng = 90.419278, coord_source = 'interpolated', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000002';
-- Radio Colony: OSM Savar Radio Colony bus stop (was 306m off)
UPDATE public.stops SET lat = 23.858850, lng = 90.262610, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000045';
-- Rajafulbaria: OSM Fulbaria (Rajafulbaria) bus stop on Dhaka-Aricha Hwy (was 816m west)
UPDATE public.stops SET lat = 23.812900, lng = 90.257170, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000042';
-- Rajendrapur: OSM Rajendrapur Chowrasta Bus Stop (west stop before Rajendrapur Bazar on A-219; was 0.0m duplicate)
UPDATE public.stops SET lat = 24.095370, lng = 90.401870, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '85f394aa-50ed-43ca-bbe3-debea15052ff';
-- Rajmoni: Razmoni Cinema Hall, 67/1 VIP Rd, Kakrail (was 2km west at Bata Signal)
UPDATE public.stops SET lat = 23.737050, lng = 90.408890, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '99319f66-b351-587b-9de1-d419af54b322';
-- Rampura (Banasree): OSM Rampura Bus Stop (was 224m off)
UPDATE public.stops SET lat = 23.767900, lng = 90.422990, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '522311b6-c405-526e-b00b-bff207ddd8b6';
-- Sadarghat (Victoria Park): Bahadur Shah (Victoria) Park (was 95m off-road near river terminal)
UPDATE public.stops SET lat = 23.709210, lng = 90.412350, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'f3c97ac2-df5d-5685-83a3-9ced46f49a8a';
-- Sainik Club: OSM Shainik Club Bus stop on New Airport Rd
UPDATE public.stops SET lat = 23.790680, lng = 90.400200, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'b34f5c32-9fca-50b6-b0b8-9298ef599b8d';
-- Salehpur: Projected Salehpur onto Dhaka-Aricha Hwy (was 118m off)
UPDATE public.stops SET lat = 23.789610, lng = 90.324790, coord_source = 'interpolated', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000040';
-- Satrasta: Tejgaon Satrasta roundabout on Shaheed Tajuddin Ahmed Ave (was 660m west at Tejturi Bazar Satrasta Rd)
UPDATE public.stops SET lat = 23.756800, lng = 90.398900, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '166016c7-c788-52aa-94db-8a81ebe4502b';
-- Savar: OSM Savar Bazar Bus Stop on Dhaka-Aricha Hwy (was 136m off)
UPDATE public.stops SET lat = 23.847250, lng = 90.257300, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '64f74e1f-d318-5f06-92c0-f4b6f6444efc';
-- Science Lab: OSM Science Lab / City College Bus stop
UPDATE public.stops SET lat = 23.739100, lng = 90.383320, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'd2da8c57-89ca-5373-ab3e-f66b8ed62c65';
-- Shahjadpur: OSM Shahjadpur Bus Stop on Pragati Sarani (was 252m off)
UPDATE public.stops SET lat = 23.792090, lng = 90.424500, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000026';
-- Shewrapara: OSM Shewrapara Bus Stop (was 55m off)
UPDATE public.stops SET lat = 23.790490, lng = 90.375550, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '78773444-1ed6-5b9d-94cf-6abd599cbc5c';
-- Shyamoli Ring Road: OSM Shyamoli Bus Stop on Mirpur Rd (was 25m off)
UPDATE public.stops SET lat = 23.774970, lng = 90.365320, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '0031847d-7360-525a-8352-393e83bcce4e';
-- Staff Road: OSM Staff Road Bus Station (was 234m off)
UPDATE public.stops SET lat = 23.811700, lng = 90.403690, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'ff03fe3a-79b5-52f8-b40e-c2a991aa52e7';
-- Sukrabad: OSM Shukrabad Bus Stopage on Mirpur Rd (was 97m east)
UPDATE public.stops SET lat = 23.752470, lng = 90.377660, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'd4e11ecd-9e63-59fa-88d4-0fec4dd15f47';
-- T&T: BTCL / Phoenix Rd, Gulistan (was 2.1km east at Motijheel T&T, causing +2.5km spikes on A-102/A-119)
UPDATE public.stops SET lat = 23.724780, lng = 90.407970, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'd6c820d5-4ab4-58c9-bef5-d3c3f145c4c9';
-- TB Gate: Projected TB Gate onto Bir Uttam AK Khandaker Rd (was 102m south)
UPDATE public.stops SET lat = 23.780240, lng = 90.409140, coord_source = 'interpolated', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000019';
-- Tati Bazar: Tantibazar Mor on English Rd (was 590m south past Babubazar, causing +1.2km spike on A-285)
UPDATE public.stops SET lat = 23.714120, lng = 90.409960, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '0e7199e9-fc76-56b5-a7de-ef80638d8239';
-- Technical: OSM Technical Bus Stop (north/west of Darussalam)
UPDATE public.stops SET lat = 23.781490, lng = 90.352150, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '55403b51-3cb4-566d-9e9d-4e2c7721137f';
-- Titumir College: Projected Titumir College front gate onto Bir Uttam AK Khandaker Rd (was inside campus)
UPDATE public.stops SET lat = 23.780420, lng = 90.403960, coord_source = 'interpolated', coord_confidence = 'verified' WHERE id = 'a21b816b-003c-5151-a224-028583d4f498';
-- Wireless Gate (Mohakhali): OSM Wireless Mor Bus stop on Bir Uttam AK Khandaker Rd (was 148m off)
UPDATE public.stops SET lat = 23.780790, lng = 90.405430, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000018';

-- 2b. Dhaka Nawabganj corridor stops (A-249, A-431)
-- Kharshur: Mapcarta/OSM Kharshur High School (Chitrakot, Sirajdikhan)
UPDATE public.stops SET lat = 23.638320, lng = 90.250270, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '8abba780-0612-5666-8d24-4345af829353';
-- Tikarpur: OSM Tikorpur Marketplace (Agla Union, Nawabganj)
UPDATE public.stops SET lat = 23.642070, lng = 90.209420, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '45b69ce5-c442-5cb7-bd4f-040a3a8fd8f3';
-- Komarganj: GeoNames Komarganj (Bakshnagar Union, Nawabganj)
UPDATE public.stops SET lat = 23.653210, lng = 90.187650, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = '819f624d-e2e5-596b-a268-ac9d8f178057';
-- Khashiyakhali Beribadh: clear wrong Mohammadpur Beribadh match (no standalone pin indexed)
UPDATE public.stops SET lat = NULL, lng = NULL, coord_confidence = 'missing' WHERE id = '1b1ad466-35df-52e2-93e9-5bd4435fb51f';

-- 3. Dhaka Metro bogus/duplicate unofficial route_stops deactivations (14)
-- A-101 / Shimrail: Duplicate of official Chittagong Road (same Shimrail Mor junction, 9.8m apart, 0 fares)
UPDATE public.route_stops SET is_active = false WHERE id = '1699fb05-281b-4c1b-b1e6-590bbffbcefc';
-- A-255 / Shimrail: Duplicate of official Chittagong Road (same Shimrail Mor junction, 9.8m apart, 0 fares)
UPDATE public.route_stops SET is_active = false WHERE id = 'b7a67772-007f-4d84-ae12-d3ddcdbc310a';
-- A-255 / Shantinagar: Falsely injected central Dhaka stop caused by Pan Pacific Sonargaon vs Sonargaon (Narayanganj) mismatch (0 fares)
UPDATE public.route_stops SET is_active = false WHERE id = '3466e09e-8456-4d50-84da-ae80330e9def';
-- A-255 / Bailey Road: Falsely injected central Dhaka stop caused by Pan Pacific Sonargaon vs Sonargaon (Narayanganj) mismatch (0 fares)
UPDATE public.route_stops SET is_active = false WHERE id = 'fb259034-8174-4196-878a-30481ec8dd5d';
-- A-255 / Naya Paltan: Falsely injected central Dhaka stop caused by Pan Pacific Sonargaon vs Sonargaon (Narayanganj) mismatch (0 fares)
UPDATE public.route_stops SET is_active = false WHERE id = '4da48105-54c0-4b1b-8570-c973b5ace638';
-- A-256 / Shimrail: Duplicate of official Chittagong Road (same Shimrail Mor junction, 9.8m apart, 0 fares)
UPDATE public.route_stops SET is_active = false WHERE id = 'a73c1aea-51da-488c-8702-e486402fc999';
-- A-256 / Shantinagar: Falsely injected central Dhaka stop caused by Pan Pacific Sonargaon vs Sonargaon (Narayanganj) mismatch (0 fares)
UPDATE public.route_stops SET is_active = false WHERE id = '01e0c72c-2d20-4531-ba44-bfcaf0efc0f7';
-- A-256 / Bailey Road: Falsely injected central Dhaka stop caused by Pan Pacific Sonargaon vs Sonargaon (Narayanganj) mismatch (0 fares)
UPDATE public.route_stops SET is_active = false WHERE id = 'e9b57168-a714-4dfa-a3be-4ef9e802551b';
-- A-256 / Naya Paltan: Falsely injected central Dhaka stop caused by Pan Pacific Sonargaon vs Sonargaon (Narayanganj) mismatch (0 fares)
UPDATE public.route_stops SET is_active = false WHERE id = '8f20d169-9e49-4769-bc06-e8e33bd820ac';
-- A-319 / Shimrail: Duplicate of official Chittagong Road (same Shimrail Mor junction, 9.8m apart, 0 fares)
UPDATE public.route_stops SET is_active = false WHERE id = '02aa10e8-c741-47aa-9ec3-d32847d0c810';
-- A-406 / Shantinagar: Falsely injected central Dhaka stop caused by Pan Pacific Sonargaon vs Sonargaon (Narayanganj) mismatch (0 fares)
UPDATE public.route_stops SET is_active = false WHERE id = 'd66998a1-b600-4934-a60e-42ed63eeb58c';
-- A-406 / Bailey Road: Falsely injected central Dhaka stop caused by Pan Pacific Sonargaon vs Sonargaon (Narayanganj) mismatch (0 fares)
UPDATE public.route_stops SET is_active = false WHERE id = '5a1eee52-e52f-4f21-92c6-3817c07183e6';
-- A-408 / Shimrail: Duplicate of official Chittagong Road (same Shimrail Mor junction, 9.8m apart, 0 fares)
UPDATE public.route_stops SET is_active = false WHERE id = '188a279d-7915-4882-88be-5e9eb98928e2';
-- A-431 / ULAB Campus: Falsely injected Mohammadpur stop caused by Khashiyakhali Beribadh mismatch (0 fares)
UPDATE public.route_stops SET is_active = false WHERE id = '061ffbec-8748-4110-8e10-b3808f7f0301';

-- 4. Dhaka Metro sequence swaps (43)
-- A-114: Khamarbari (90->100) <-> Manik Mia Avenue (100->90)
UPDATE public.route_stops SET sequence_order = 100 WHERE id = '13dbf78f-c8bd-40c5-a87d-4c2c05e2ca32';
UPDATE public.route_stops SET sequence_order = 90 WHERE id = '21091f90-47be-45b8-b067-c9c087d13e49';
-- A-127: Darussalam (50->60) <-> Technical (60->50)
UPDATE public.route_stops SET sequence_order = 60 WHERE id = '1213ff64-e5ee-4ea8-8410-9adb25ace47c';
UPDATE public.route_stops SET sequence_order = 50 WHERE id = '71c9422b-bc73-45d3-a71f-81682082f0ab';
-- A-131: Khamarbari (8->9) <-> Manik Mia Avenue (9->8)
UPDATE public.route_stops SET sequence_order = 9 WHERE id = '539f20ec-75c1-4b6d-bd20-f7dacb9b1e0e';
UPDATE public.route_stops SET sequence_order = 8 WHERE id = '25682a80-ed99-4285-9997-aa656df5f741';
-- A-143: Wireless Gate (Mohakhali) (15->16) <-> Titumir College (16->15)
UPDATE public.route_stops SET sequence_order = 16 WHERE id = '31b3af90-99c5-4d97-b907-3140ca35c6e0';
UPDATE public.route_stops SET sequence_order = 15 WHERE id = '3798f611-1468-4f62-b579-07ff94f21263';
-- A-161: Azimpur (14->15) <-> Nilkhet (15->14)
UPDATE public.route_stops SET sequence_order = 15 WHERE id = 'd0eb83b2-8ae6-43c5-80ca-1518431072a0';
UPDATE public.route_stops SET sequence_order = 14 WHERE id = 'f237938b-917f-4e3a-b7b7-d77e897f5740';
-- A-166: Khamarbari (4->5) <-> Manik Mia Avenue (5->4)
UPDATE public.route_stops SET sequence_order = 5 WHERE id = '6d1735b0-4ecd-4989-a8f8-6c359289cfa3';
UPDATE public.route_stops SET sequence_order = 4 WHERE id = '0b8c1472-e1f7-40de-b04a-78eb346b794f';
-- A-166: Wireless Gate (Mohakhali) (10->11) <-> Titumir College (11->10)
UPDATE public.route_stops SET sequence_order = 11 WHERE id = 'a13c1d05-1a9b-4261-98a1-42e490db99f4';
UPDATE public.route_stops SET sequence_order = 10 WHERE id = '285d1ba6-d6f6-4aff-af01-04fba513e2d8';
-- A-166: Bashundhara (17->18) <-> Nadda (18->17)
UPDATE public.route_stops SET sequence_order = 18 WHERE id = 'ab100073-4b91-4adc-93ea-b10329103167';
UPDATE public.route_stops SET sequence_order = 17 WHERE id = 'd8d11e25-4bca-4fdf-9e18-becbc597c65d';
-- A-173: Malibagh (8->9) <-> Mouchak (9->8)
UPDATE public.route_stops SET sequence_order = 9 WHERE id = '5754f188-0d2f-49e2-a1ad-f3efc9525479';
UPDATE public.route_stops SET sequence_order = 8 WHERE id = 'd9240be9-81d4-4c56-9feb-aef647ceee5b';
-- A-182: Jamgora (14->15) <-> Fantasy Kingdom (15->14)
UPDATE public.route_stops SET sequence_order = 15 WHERE id = '280d46d6-82d6-4d92-9bfa-206cdb071d3c';
UPDATE public.route_stops SET sequence_order = 14 WHERE id = '78574ebc-8829-4bd2-85db-29fe8ebdc9ad';
-- A-192: Bank Colony (12->13) <-> Savar (13->12)
UPDATE public.route_stops SET sequence_order = 13 WHERE id = '3b940fba-1898-42aa-a2a0-53fb953a961f';
UPDATE public.route_stops SET sequence_order = 12 WHERE id = '8d8f7ce3-2aad-462a-963a-57f38e8edcc8';
-- A-270: Technical (8->9) <-> Darussalam (9->8)
UPDATE public.route_stops SET sequence_order = 9 WHERE id = '18bac643-19d2-42ee-ba03-e3b9949e0866';
UPDATE public.route_stops SET sequence_order = 8 WHERE id = 'f54d7601-4ca7-4afe-9f03-8ead9c638bf3';
-- A-278: Sainik Club (40->50) <-> Banani (50->40)
UPDATE public.route_stops SET sequence_order = 50 WHERE id = '163fb08d-fad2-4275-95b4-16cdd0f70572';
UPDATE public.route_stops SET sequence_order = 40 WHERE id = '41a80568-7aa3-4ad5-8e6a-b2e4b8428ec9';
-- A-285: Darussalam (50->60) <-> Technical (60->50)
UPDATE public.route_stops SET sequence_order = 60 WHERE id = '75f70c76-df1e-45ce-ac43-e02528f9c441';
UPDATE public.route_stops SET sequence_order = 50 WHERE id = '535f5553-0c95-4469-8b4e-729dc50e09d1';
-- A-285: Khamarbari (110->120) <-> Manik Mia Avenue (120->110)
UPDATE public.route_stops SET sequence_order = 120 WHERE id = '53c30546-af3c-4663-997e-8101c3b0b2f9';
UPDATE public.route_stops SET sequence_order = 110 WHERE id = '6101309d-f689-4251-8349-15ca03e6e77c';
-- A-304: Technical (8->9) <-> Darussalam (9->8)
UPDATE public.route_stops SET sequence_order = 9 WHERE id = '5e0bb823-75e5-442d-b18b-b34155afe849';
UPDATE public.route_stops SET sequence_order = 8 WHERE id = 'b01990c6-91ae-49c8-a8a0-ca704ab03d62';
-- A-307: Savar (21->22) <-> Bank Colony (22->21)
UPDATE public.route_stops SET sequence_order = 22 WHERE id = '0040f5bd-15e5-4587-a7ba-94590f1ce57d';
UPDATE public.route_stops SET sequence_order = 21 WHERE id = 'f1c2750a-62ee-46bc-9b8a-6e82401deb74';
-- A-309: Savar (37->38) <-> Bank Colony (38->37)
UPDATE public.route_stops SET sequence_order = 38 WHERE id = '8609e0d9-67cb-4fea-8b70-32ed94b596e1';
UPDATE public.route_stops SET sequence_order = 37 WHERE id = 'c51a3748-a289-4cfa-bcc6-0c4f9a878a8a';
-- A-331: Bank Colony (15->16) <-> Savar (16->15)
UPDATE public.route_stops SET sequence_order = 16 WHERE id = '33166cb4-47c4-4b90-b3d5-844acc7b44eb';
UPDATE public.route_stops SET sequence_order = 15 WHERE id = '1bf1e54a-6184-45a8-bedb-57d4611cb1c0';
-- A-331: Khamarbari (32->33) <-> Manik Mia Avenue (33->32)
UPDATE public.route_stops SET sequence_order = 33 WHERE id = 'ef43ae88-13e2-4ca7-946e-afe327a8ca6e';
UPDATE public.route_stops SET sequence_order = 32 WHERE id = '4b8e1baa-b46a-43bc-b507-d37491018610';
-- A-341: Jamgora (46->47) <-> Fantasy Kingdom (47->46)
UPDATE public.route_stops SET sequence_order = 47 WHERE id = 'c115d3c8-07c0-4fa9-b4f3-a2f3bbba653a';
UPDATE public.route_stops SET sequence_order = 46 WHERE id = '77b87a6f-0d1e-4b5a-bd73-43b406b47299';
-- A-356: Technical (13->14) <-> Darussalam (14->13)
UPDATE public.route_stops SET sequence_order = 14 WHERE id = '75bf4224-1286-4d15-bfc7-b36b9dd7ef3d';
UPDATE public.route_stops SET sequence_order = 13 WHERE id = 'df42f76f-14ae-455a-9530-a32af55f9075';
-- A-365: Bank Colony (6->7) <-> Savar (7->6)
UPDATE public.route_stops SET sequence_order = 7 WHERE id = '0edb0724-1719-4a15-8b21-bc93ad8c3d4d';
UPDATE public.route_stops SET sequence_order = 6 WHERE id = '679887f4-2e93-44d2-a9e5-4533788d3e7e';
-- A-366: Technical (80->90) <-> Darussalam (90->80)
UPDATE public.route_stops SET sequence_order = 90 WHERE id = '1caaa7fd-edb6-48c0-bc82-887a5dd0b5cc';
UPDATE public.route_stops SET sequence_order = 80 WHERE id = 'c36f2c14-ac71-4f41-ad35-6a1c4662678c';
-- A-367: Savar (23->24) <-> Bank Colony (24->23)
UPDATE public.route_stops SET sequence_order = 24 WHERE id = '8a80913d-1847-4b60-bf3b-017fdda559c7';
UPDATE public.route_stops SET sequence_order = 23 WHERE id = '5029e3b5-2366-4368-b1c0-bae4d2a977bd';
-- A-377: Savar (39->40) <-> Bank Colony (40->39)
UPDATE public.route_stops SET sequence_order = 40 WHERE id = '5875fc16-d5ce-4e67-a026-47723361e66c';
UPDATE public.route_stops SET sequence_order = 39 WHERE id = 'eb6ed37f-a6df-4144-8ba2-e7b4b5731f7a';
-- A-378: Manik Mia Avenue (15->16) <-> Khamarbari (16->15)
UPDATE public.route_stops SET sequence_order = 16 WHERE id = '85974bfa-0247-48e9-9a55-9c171fff4578';
UPDATE public.route_stops SET sequence_order = 15 WHERE id = '8ea78c29-b86d-4f9e-b4ba-8a68ce5f957f';
-- A-384: Savar (25->26) <-> Bank Colony (26->25)
UPDATE public.route_stops SET sequence_order = 26 WHERE id = '65223342-415e-425f-ac98-2fe4c2b84c46';
UPDATE public.route_stops SET sequence_order = 25 WHERE id = '65c18b8d-f3fb-431e-89a0-fa638cc653aa';
-- A-386: Savar (33->34) <-> Bank Colony (34->33)
UPDATE public.route_stops SET sequence_order = 34 WHERE id = 'ba86ae0b-7b35-4a3b-95dc-1cab9f1e0890';
UPDATE public.route_stops SET sequence_order = 33 WHERE id = '295d8eb0-d9df-4e4c-b802-61fe2934dc7b';
-- A-387: Bank Colony (8->9) <-> Savar (9->8)
UPDATE public.route_stops SET sequence_order = 9 WHERE id = 'fbabe272-7665-46ff-8c98-8ff3092a6409';
UPDATE public.route_stops SET sequence_order = 8 WHERE id = 'e48727a5-4cde-43cb-8478-f73d5db986bd';
-- A-387: Khamarbari (27->28) <-> Manik Mia Avenue (28->27)
UPDATE public.route_stops SET sequence_order = 28 WHERE id = '3592c8fe-69d4-47bd-a47a-1eefd0f7702e';
UPDATE public.route_stops SET sequence_order = 27 WHERE id = '69ae3ff0-0a3b-49fd-b777-c9c0e9071503';
-- A-408: Bank Colony (15->16) <-> Savar (16->15)
UPDATE public.route_stops SET sequence_order = 16 WHERE id = '7852af4b-5600-4258-97ae-49181766a214';
UPDATE public.route_stops SET sequence_order = 15 WHERE id = 'eef0b55c-37e8-44d9-8215-7b8dfa5e48db';
-- A-414: Darussalam (14->15) <-> Technical (15->14)
UPDATE public.route_stops SET sequence_order = 15 WHERE id = 'a9678adb-70f8-4f58-ad38-4f103daedb16';
UPDATE public.route_stops SET sequence_order = 14 WHERE id = '6c446de3-d169-4ee2-9bd5-8108da12209c';
-- A-421: Manik Mia Avenue (18->19) <-> Khamarbari (19->18)
UPDATE public.route_stops SET sequence_order = 19 WHERE id = '4093c2a4-d4a8-4bdd-b1d1-88b68d94b2ee';
UPDATE public.route_stops SET sequence_order = 18 WHERE id = 'd857e469-19ae-476b-be60-3d282c4ad74e';
-- A-421: Savar (37->38) <-> Bank Colony (38->37)
UPDATE public.route_stops SET sequence_order = 38 WHERE id = '5391e40b-7297-4e99-91d9-7e26468af6b8';
UPDATE public.route_stops SET sequence_order = 37 WHERE id = '15b7f5c4-61e3-493f-a591-61cc8cfff1bb';
-- A-422: Technical (7->8) <-> Darussalam (8->7)
UPDATE public.route_stops SET sequence_order = 8 WHERE id = '3865c5dc-5130-4e69-aed8-ddf271f5cf13';
UPDATE public.route_stops SET sequence_order = 7 WHERE id = '643fbfcc-9d17-4a22-b83b-823df525ba83';
-- A-426: Savar (19->20) <-> Bank Colony (20->19)
UPDATE public.route_stops SET sequence_order = 20 WHERE id = 'de80a0cb-7097-44e4-bbc7-e1ff95d05d2c';
UPDATE public.route_stops SET sequence_order = 19 WHERE id = '146b57cb-dafe-4d45-9cf0-16a6100720c3';
-- A-429: Khamarbari (17->18) <-> Manik Mia Avenue (18->17)
UPDATE public.route_stops SET sequence_order = 18 WHERE id = '9b4fa2bb-921a-422f-9fc5-346ea1b89f07';
UPDATE public.route_stops SET sequence_order = 17 WHERE id = '9316e532-727c-4468-9b98-597d41a919f2';
-- A-431: Darussalam (5->6) <-> Technical (6->5)
UPDATE public.route_stops SET sequence_order = 6 WHERE id = '240a61b3-a8a4-4446-9440-92b096cc7898';
UPDATE public.route_stops SET sequence_order = 5 WHERE id = '74e748e0-120c-48b3-b5fb-aed09d7f0323';
-- A-436: Jamgora (38->39) <-> Fantasy Kingdom (39->38)
UPDATE public.route_stops SET sequence_order = 39 WHERE id = '69f10ca4-1d53-40e6-9758-5dac591d5ee1';
UPDATE public.route_stops SET sequence_order = 38 WHERE id = 'a3a35101-37ec-4ffe-97cf-248a183ba29e';
-- A-441: Bank Colony (15->16) <-> Savar (16->15)
UPDATE public.route_stops SET sequence_order = 16 WHERE id = '581bc4e8-2f8b-401b-96b3-b166f75ce8ce';
UPDATE public.route_stops SET sequence_order = 15 WHERE id = '5dafd624-5213-41b7-b4bc-59a00520a2d4';
-- A-453: Bank Colony (6->7) <-> Savar (7->6)
UPDATE public.route_stops SET sequence_order = 7 WHERE id = '82cedff1-608a-456a-b56c-5a3a8081087a';
UPDATE public.route_stops SET sequence_order = 6 WHERE id = '1c5e5c1d-203e-43cf-b7cf-ce366bce32b7';
-- A-453: Khamarbari (25->26) <-> Manik Mia Avenue (26->25)
UPDATE public.route_stops SET sequence_order = 26 WHERE id = 'd2efeb8e-b29e-4ccc-9c45-96c56cd4eecf';
UPDATE public.route_stops SET sequence_order = 25 WHERE id = 'c3bc4752-4b57-4971-b981-b7f2c4fe1d43';

-- 5. Dhaka Metro unofficial cumulative_distance_km interpolations (48)
-- A-101 / Taltola (Agargaon): 8.72 -> 7.85 (bounds [6.8, 8.54])
UPDATE public.route_stops SET cumulative_distance_km = 7.85 WHERE id = '0de4238d-cabb-4046-a566-794116f7f550';
-- A-101 / IDB: 8.63 -> 8.45 (bounds [6.8, 8.54])
UPDATE public.route_stops SET cumulative_distance_km = 8.45 WHERE id = '92f9a1bf-16ec-415a-9bd9-0d6d870a0b42';
-- A-102 / Taltola (Agargaon): 6.58 -> 5.73 (bounds [4.77, 6.37])
UPDATE public.route_stops SET cumulative_distance_km = 5.73 WHERE id = '27163553-74d5-402e-af33-b8d307c015ff';
-- A-102 / IDB: 6.48 -> 6.29 (bounds [4.77, 6.37])
UPDATE public.route_stops SET cumulative_distance_km = 6.29 WHERE id = '8d743d5a-ba7f-46de-88af-944537da452d';
-- A-111 / Taltola (Agargaon): 6.58 -> 5.73 (bounds [4.77, 6.37])
UPDATE public.route_stops SET cumulative_distance_km = 5.73 WHERE id = '7210074d-50e1-4dc3-817d-e6e5d66569a3';
-- A-111 / IDB: 6.48 -> 6.29 (bounds [4.77, 6.37])
UPDATE public.route_stops SET cumulative_distance_km = 6.29 WHERE id = '9cc99d1c-2a55-4b82-adbf-289e04264593';
-- A-119 / Taltola (Agargaon): 7.98 -> 7.13 (bounds [6.17, 7.77])
UPDATE public.route_stops SET cumulative_distance_km = 7.13 WHERE id = '2632f4e1-5b4f-497b-9740-0bd0444be664';
-- A-119 / IDB: 7.88 -> 7.69 (bounds [6.17, 7.77])
UPDATE public.route_stops SET cumulative_distance_km = 7.69 WHERE id = 'f5834db7-94e7-4262-a3c6-59d0d8cac1a9';
-- A-143 / Wireless Gate (Mohakhali): 10.71 -> 11.24 (bounds [11.1, 12.2])
UPDATE public.route_stops SET cumulative_distance_km = 11.24 WHERE id = '31b3af90-99c5-4d97-b907-3140ca35c6e0';
-- A-166 / Wireless Gate (Mohakhali): 7.41 -> 7.92 (bounds [7.8, 8.8])
UPDATE public.route_stops SET cumulative_distance_km = 7.92 WHERE id = 'a13c1d05-1a9b-4261-98a1-42e490db99f4';
-- A-182 / Unique: 25.6 -> 24.16 (bounds [23, 25.51])
UPDATE public.route_stops SET cumulative_distance_km = 24.16 WHERE id = 'a6f8571b-9d9d-4a8d-9601-4be15102ceaf';
-- A-182 / Nishchintapur: 25.56 -> 24.81 (bounds [23, 25.51])
UPDATE public.route_stops SET cumulative_distance_km = 24.81 WHERE id = '21ded039-446a-40f4-b300-71fb6b40d29b';
-- A-182 / Jamgora: 27.07 -> 27.6 (bounds [27.2, 29.5])
UPDATE public.route_stops SET cumulative_distance_km = 27.6 WHERE id = '280d46d6-82d6-4d92-9bfa-206cdb071d3c';
-- A-192 / Bank Colony: 12.42 -> 13.08 (bounds [12.8, 18.35])
UPDATE public.route_stops SET cumulative_distance_km = 13.08 WHERE id = '3b940fba-1898-42aa-a2a0-53fb953a961f';
-- A-255 / Mograpara: 21.4 -> 25.23 (bounds [21.7, 25.9])
UPDATE public.route_stops SET cumulative_distance_km = 25.23 WHERE id = '2c6c4852-0238-4465-a025-67a14e506167';
-- A-256 / Mograpara: 24.8 -> 28.74 (bounds [25.8, 29.3])
UPDATE public.route_stops SET cumulative_distance_km = 28.74 WHERE id = '99131ae4-1e71-4214-bebc-bef5e54e0901';
-- A-288 / Taltola (Agargaon): 6.67 -> 5.91 (bounds [5, 6.51])
UPDATE public.route_stops SET cumulative_distance_km = 5.91 WHERE id = 'e88d1e13-eacd-469f-b057-a268124770d8';
-- A-288 / IDB: 6.59 -> 6.43 (bounds [5, 6.51])
UPDATE public.route_stops SET cumulative_distance_km = 6.43 WHERE id = '0d531238-06d0-43f0-9af1-09b6c7f43b99';
-- A-288 / Jalkuri: 29.32 -> 32.0 (bounds [31.08, 33.2])
UPDATE public.route_stops SET cumulative_distance_km = 32.0 WHERE id = '1e37196c-d31f-4256-a8c1-4a824da6d5aa';
-- A-288 / Shibu Market: 30.92 -> 32.51 (bounds [31.08, 33.2])
UPDATE public.route_stops SET cumulative_distance_km = 32.51 WHERE id = '9ddd83ce-6cbf-4a64-a81e-f4459a858d91';
-- A-307 / Bank Colony: 20.34 -> 19.81 (bounds [14.38, 20.1])
UPDATE public.route_stops SET cumulative_distance_km = 19.81 WHERE id = 'f1c2750a-62ee-46bc-9b8a-6e82401deb74';
-- A-309 / Bank Colony: 28.75 -> 28.21 (bounds [22.78, 28.5])
UPDATE public.route_stops SET cumulative_distance_km = 28.21 WHERE id = 'c51a3748-a289-4cfa-bcc6-0c4f9a878a8a';
-- A-310 / Taltola (Agargaon): 7.46 -> 6.57 (bounds [5.5, 7.27])
UPDATE public.route_stops SET cumulative_distance_km = 6.57 WHERE id = '544de1bb-9135-4d51-8796-97d01d8410d9';
-- A-310 / IDB: 7.37 -> 7.18 (bounds [5.5, 7.27])
UPDATE public.route_stops SET cumulative_distance_km = 7.18 WHERE id = '5bb0ecf4-81ec-4786-b1e7-dad8546ac4af';
-- A-319 / Taltola (Agargaon): 9.98 -> 9.13 (bounds [8.17, 9.77])
UPDATE public.route_stops SET cumulative_distance_km = 9.13 WHERE id = 'be645bc6-c24f-4c7a-8a92-de53ed63a64c';
-- A-319 / IDB: 9.88 -> 9.69 (bounds [8.17, 9.77])
UPDATE public.route_stops SET cumulative_distance_km = 9.69 WHERE id = '1f280c49-4f4d-4b0e-bf0e-0862c7c36f03';
-- A-331 / Bank Colony: 21.96 -> 22.5 (bounds [22.2, 28.3])
UPDATE public.route_stops SET cumulative_distance_km = 22.5 WHERE id = '33166cb4-47c4-4b90-b3d5-844acc7b44eb';
-- A-341 / Unique: 45.03 -> 43.78 (bounds [42.85, 44.85])
UPDATE public.route_stops SET cumulative_distance_km = 43.78 WHERE id = '3c2b85ae-694c-4a1c-9a0c-0bda1d5b9b3d';
-- A-341 / Nishchintapur: 44.94 -> 44.29 (bounds [42.85, 44.85])
UPDATE public.route_stops SET cumulative_distance_km = 44.29 WHERE id = '86775ca2-0043-490f-8df0-351c8bee2e48';
-- A-341 / Jamgora: 46.12 -> 46.8 (bounds [46.4, 48.7])
UPDATE public.route_stops SET cumulative_distance_km = 46.8 WHERE id = 'c115d3c8-07c0-4fa9-b4f3-a2f3bbba653a';
-- A-365 / Bank Colony: 7.76 -> 8.29 (bounds [8, 13.72])
UPDATE public.route_stops SET cumulative_distance_km = 8.29 WHERE id = '0edb0724-1719-4a15-8b21-bc93ad8c3d4d';
-- A-367 / Bank Colony: 22.94 -> 22.37 (bounds [16.1, 22.7])
UPDATE public.route_stops SET cumulative_distance_km = 22.37 WHERE id = '5029e3b5-2366-4368-b1c0-bae4d2a977bd';
-- A-377 / Bank Colony: 39.14 -> 38.61 (bounds [33.18, 38.9])
UPDATE public.route_stops SET cumulative_distance_km = 38.61 WHERE id = 'eb6ed37f-a6df-4144-8ba2-e7b4b5731f7a';
-- A-384 / Bank Colony: 34.35 -> 33.8 (bounds [28, 34.1])
UPDATE public.route_stops SET cumulative_distance_km = 33.8 WHERE id = '65c18b8d-f3fb-431e-89a0-fa638cc653aa';
-- A-386 / Bank Colony: 55.2 -> 54.46 (bounds [48.1, 54.8])
UPDATE public.route_stops SET cumulative_distance_km = 54.46 WHERE id = '295d8eb0-d9df-4e4c-b802-61fe2934dc7b';
-- A-387 / Bank Colony: 19.26 -> 19.9 (bounds [19.5, 27.5])
UPDATE public.route_stops SET cumulative_distance_km = 19.9 WHERE id = 'fbabe272-7665-46ff-8c98-8ff3092a6409';
-- A-408 / Bank Colony: 22.14 -> 23.41 (bounds [22.4, 42.6])
UPDATE public.route_stops SET cumulative_distance_km = 23.41 WHERE id = '7852af4b-5600-4258-97ae-49181766a214';
-- A-421 / Bank Colony: 37.06 -> 36.49 (bounds [30.62, 36.8])
UPDATE public.route_stops SET cumulative_distance_km = 36.49 WHERE id = '15b7f5c4-61e3-493f-a591-61cc8cfff1bb';
-- A-426 / Bank Colony: 40.46 -> 39.9 (bounds [34.27, 40.2])
UPDATE public.route_stops SET cumulative_distance_km = 39.9 WHERE id = '146b57cb-dafe-4d45-9cf0-16a6100720c3';
-- A-436 / Unique: 35.66 -> 34.19 (bounds [33, 35.57])
UPDATE public.route_stops SET cumulative_distance_km = 34.19 WHERE id = '2acd7793-2db7-4499-b4c1-b47a780b825a';
-- A-436 / Nishchintapur: 35.62 -> 34.85 (bounds [33, 35.57])
UPDATE public.route_stops SET cumulative_distance_km = 34.85 WHERE id = '765a8bc0-dd9c-4d32-8e59-f043f4bcc425';
-- A-436 / Jamgora: 37.17 -> 37.74 (bounds [37.3, 39.8])
UPDATE public.route_stops SET cumulative_distance_km = 37.74 WHERE id = '69f10ca4-1d53-40e6-9758-5dac591d5ee1';
-- A-441 / Bank Colony: 22.25 -> 22.8 (bounds [22.5, 28.6])
UPDATE public.route_stops SET cumulative_distance_km = 22.8 WHERE id = '581bc4e8-2f8b-401b-96b3-b166f75ce8ce';
-- A-441 / Jalkuri: 61.12 -> 64.08 (bounds [63.07, 65.4])
UPDATE public.route_stops SET cumulative_distance_km = 64.08 WHERE id = '20cc6518-1db4-4d7b-828d-ddbb07623c24';
-- A-441 / Shibu Market: 62.89 -> 64.64 (bounds [63.07, 65.4])
UPDATE public.route_stops SET cumulative_distance_km = 64.64 WHERE id = '17bd4ed2-acf3-48ee-b21c-a352e35432bd';
-- A-453 / Bank Colony: 7.95 -> 8.53 (bounds [8.2, 14.8])
UPDATE public.route_stops SET cumulative_distance_km = 8.53 WHERE id = '82cedff1-608a-456a-b56c-5a3a8081087a';
-- A-458 / Taltola (Agargaon): 6.29 -> 5.49 (bounds [4.5, 6.15])
UPDATE public.route_stops SET cumulative_distance_km = 5.49 WHERE id = '3e3c9502-084d-41e7-87c5-c10c25a4c54b';
-- A-458 / IDB: 6.22 -> 6.07 (bounds [4.5, 6.15])
UPDATE public.route_stops SET cumulative_distance_km = 6.07 WHERE id = 'c05fb99f-ec6b-4574-a037-daac407e1c93';

-- 6. Split Nayabazar (CTG) from Dhaka Nayabazar
INSERT INTO public.stops (id, name_en, name_bn, region, lat, lng, is_official, coord_source, coord_confidence, is_active)
VALUES ('9a266004-0000-4000-8100-999999999001', 'Nayabazar (CTG)', 'নয়াবাজার (চট্টগ্রাম)', 'CTG METRO', 22.344170, 91.787480, true, 'osm', 'verified', true)
ON CONFLICT (id) DO UPDATE SET
  name_en = EXCLUDED.name_en,
  name_bn = EXCLUDED.name_bn,
  region = 'CTG METRO',
  lat = EXCLUDED.lat,
  lng = EXCLUDED.lng,
  coord_source = EXCLUDED.coord_source,
  coord_confidence = EXCLUDED.coord_confidence,
  is_active = true;
UPDATE public.route_stops rs
SET stop_id = '9a266004-0000-4000-8100-999999999001'
FROM public.routes r
WHERE rs.route_id = r.id
  AND r.route_code IN ('Route 07', 'Route 11')
  AND rs.stop_id = '2800a51a-3be8-5ad5-9af7-2bbbc3f47ae4';
UPDATE public.fares f
SET from_stop_id = '9a266004-0000-4000-8100-999999999001'
FROM public.routes r
WHERE f.route_id = r.id
  AND r.route_code IN ('Route 07', 'Route 11')
  AND f.from_stop_id = '2800a51a-3be8-5ad5-9af7-2bbbc3f47ae4';
UPDATE public.fares f
SET to_stop_id = '9a266004-0000-4000-8100-999999999001'
FROM public.routes r
WHERE f.route_id = r.id
  AND r.route_code IN ('Route 07', 'Route 11')
  AND f.to_stop_id = '2800a51a-3be8-5ad5-9af7-2bbbc3f47ae4';

-- 7. CTG Metro Bengali typo fixes
-- Buddhist Temple: 'بৌদ্ধ মন্দির' -> 'বৌদ্ধ মন্দির'
UPDATE public.stops SET name_bn = 'বৌদ্ধ মন্দির' WHERE id = '999ed6a8-dddb-4112-9bae-873ce5c6fe10';

-- 8. CTG Metro coordinate updates (111 stops)
-- Karnaphuli Bridge: wikipedia/mapcarta:Shah Amanat Bridge
UPDATE public.stops SET lat = 22.325260, lng = 91.852830, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '871956b5-ca6f-4239-8724-635b9fee7c49';
-- Rajakhali: nominatim:shop/yes:Hazi Hadyet Mansion, Rajakhali road, Chattogram, চট্টগ্রাম-কক্সবাজার মহাসড়ক, বকশ
UPDATE public.stops SET lat = 22.338429, lng = 91.854928, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = '96a135f8-2aea-457d-9cdf-ba19f6e9c5c8';
-- Bakolia: osm_overpass:neighbourhood:Bakolia
UPDATE public.stops SET lat = 22.342146, lng = 91.846001, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = '9a266004-0000-4000-8100-000000000001';
-- Kalamia Bazar: osm_overpass:bus_stop:Kalamia Bazar Bus Stop
UPDATE public.stops SET lat = 22.347540, lng = 91.852070, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'b4c74308-d54b-49e3-ac2c-3f5e68594d42';
-- Ek Kilometer: osm_overpass:bus_stop:1 kilometer
UPDATE public.stops SET lat = 22.362650, lng = 91.851550, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'b20d6d1a-b309-4862-81ac-fe476ba4dd8e';
-- Bahaddarhat: osm_overpass:bus_stop:Bahaddarhat Bus Stop
UPDATE public.stops SET lat = 22.368560, lng = 91.843850, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'e6fbc7db-dad4-48b9-8cc0-31c394c87f4f';
-- Badurtala: nominatim:office/educational_institution:M/s. Safa-Marwa Sanitary, Badurtala Road, Bahaddarhat, Chattogram, Arakan Road,
UPDATE public.stops SET lat = 22.367145, lng = 91.842859, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = '9a266004-0000-4000-8100-000000000003';
-- Kapasgola: nominatim:amenity/pharmacy:Mojumdar Drug House Pharmacy, Idris Villa, Kapasgola Rd, Chattogram, Arakan Road
UPDATE public.stops SET lat = 22.359593, lng = 91.840368, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = '9bfd647d-0a5a-483d-b9f9-b8101878d879';
-- Chawkbazar: osm_overpass:bus_stop:Chawkbazar
UPDATE public.stops SET lat = 22.357180, lng = 91.837350, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '90c7257b-c24d-48ae-a22d-4abb6b4dec8e';
-- Didar Market: nominatim:shop/supermarket:Didar Market, Sirajuddowla Road, চক বাজার, লালখান বাজার, চট্টগ্রাম, চট্টগ্রাম শহ
UPDATE public.stops SET lat = 22.348120, lng = 91.838396, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = '9a266004-0000-4000-8100-000000000004';
-- Sirajuddoula Road: nominatim:amenity/place_of_worship:Chandanpura Mosjid, Sirajuddowla Road, চক বাজার, লালখান বাজার, চট্টগ্র
UPDATE public.stops SET lat = 22.349777, lng = 91.838205, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = '1eedf4de-8692-4ae0-8497-c9da11015bdd';
-- Andurkilla: nominatim:building/yes:Anderkilla Shahi Jame Masjid, Nazir Ahmed Chowdhury Road, জামালখান, লা
UPDATE public.stops SET lat = 22.341005, lng = 91.836707, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = '9c182393-5ae0-4611-aeaa-e579283b580c';
-- Teribazar: nominatim:shop/fabric:Terry Bazar, Khatunganj, বাকলিয়া, লালখান বাজার, চট্টগ্রাম, চট্টগ্রাম 
UPDATE public.stops SET lat = 22.340111, lng = 91.838720, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = '9a266004-0000-4000-8100-000000000005';
-- Laldighi: nominatim:leisure/water_park:Laldighi, Jail Road, লালখান বাজার, চট্টগ্রাম, চট্টগ্রাম শহর, চট্টগ্রাম জেলা, চট্
UPDATE public.stops SET lat = 22.337763, lng = 91.837941, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = '0dcc8eee-ba40-48ea-9eba-9a79a54d9590';
-- New Market(CTG): osm_overpass:bus_stop:New Market Bus Stand
UPDATE public.stops SET lat = 22.334070, lng = 91.832360, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'a8c5fac1-c1e1-4fec-9bab-5542bab267be';
-- Kalurghat Bridge: osm_overpass:bus_stop:Kalurghat Bus Station
UPDATE public.stops SET lat = 22.397180, lng = 91.885860, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '02110164-68c2-4a06-8db7-d4af80c28313';
-- Ispahani Masjid: geoview:Ispahani Jetty Rd Mohora Kalurghat
UPDATE public.stops SET lat = 22.395070, lng = 91.880710, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = 'd4708555-a1e0-4fb0-b70e-d508caff0afc';
-- Kaptai Rastar Matha: osm_overpass:bus_stop:Kaptai Rastar Matha Bus Stop
UPDATE public.stops SET lat = 22.394530, lng = 91.868620, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '26e7bc77-79a0-4c85-8f46-b41788c8d65a';
-- C&B Rastar Matha: osm_overpass:bus_stop:CNB Bus Stop
UPDATE public.stops SET lat = 22.387470, lng = 91.860750, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'a38be9c3-499e-4318-994d-17eecdd3d40c';
-- Chandgaon: nominatim:place/locality:Chandgaon Residential Area, চট্টগ্রাম, চট্টগ্রাম শহর, চট্টগ্রাম জেলা, চট্টগ্রাম 
UPDATE public.stops SET lat = 22.378659, lng = 91.846789, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266004-0000-4000-8100-000000000006';
-- Bus Terminal: osm_overpass:bus_stop:Bahaddarhat Bus Terminal
UPDATE public.stops SET lat = 22.375290, lng = 91.850800, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '6f10ec74-52e7-4571-90fa-468804390664';
-- Bahaddarhat Police Box: nominatim:amenity/police:Bahaddarhat Police Box, Arakan Road, চট্টগ্রাম, চট্টগ্রাম শহর, চট্টগ্রাম জেলা, চ
UPDATE public.stops SET lat = 22.367802, lng = 91.843169, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = 'c686ccda-fefd-4514-baeb-7c7c943b9d78';
-- Muradpur: osm_overpass:bus_stop:Muradpur Bus Stop
UPDATE public.stops SET lat = 22.368920, lng = 91.833200, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'aaaca357-2b83-4636-9f47-a56783570895';
-- Sholashahar 2 No Gate: osm_overpass:bus_stop:2 No Gate Bus stop
UPDATE public.stops SET lat = 22.366190, lng = 91.823060, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'b531044e-8b4c-4485-bab5-e817e87483d3';
-- Probortok Mor: nominatim:highway/primary:Prabartak Circle, Nasirabad, চট্টগ্রাম, চট্টগ্রাম শহর, চট্টগ্রাম জেলা,
UPDATE public.stops SET lat = 22.360836, lng = 91.828553, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = '9a266004-0000-4000-8100-000000000007';
-- Medical College: nominatim:highway/residential:West Road of Chittagong Medical College, আমিরবাগ আবাসিক এলাকা, লালখান বাজার, চট্
UPDATE public.stops SET lat = 22.359076, lng = 91.829174, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = 'e0f16495-3639-4e97-ab2d-f44742bd942a';
-- Panchlaish: osm_overpass:locality:Panchlaish
UPDATE public.stops SET lat = 22.362535, lng = 91.834356, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = '9a266004-0000-4000-8100-000000000008';
-- Chittagong College: osm/mapcarta:Chittagong College
UPDATE public.stops SET lat = 22.353240, lng = 91.837190, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266004-0000-4000-8100-000000000009';
-- Jamalkhan Road: osm_overpass:neighbourhood:Jamalkhan
UPDATE public.stops SET lat = 22.345630, lng = 91.832828, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = '61733781-20f8-4772-824d-2812b2b308f6';
-- Laldighi Jail Gate: nominatim:highway/secondary:Jail Road, লালখান বাজার, চট্টগ্রাম, চট্টগ্রাম শহর, চট্টগ্রাম জেলা, চট্
UPDATE public.stops SET lat = 22.337721, lng = 91.838329, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = '6bb9b0cd-2e70-47ef-a004-e8c222c601d1';
-- Riazuddin Bazar: nominatim:shop/supermarket:Reazuddin Bazar, Jubilee Road, লালখান বাজার, চট্টগ্রাম, চট্টগ্রাম শহর,
UPDATE public.stops SET lat = 22.335804, lng = 91.832335, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = '9a266004-0000-4000-8100-000000000010';
-- Tin Goler Matha: osm_overpass:bus_stop:Tin Puler Matha Bus Stop
UPDATE public.stops SET lat = 22.337810, lng = 91.830430, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'ba18eebf-4178-4ed2-98ef-b54683b03bc3';
-- Enayet Bazar: nominatim:shop/yes:Dalia Shalkar & Watch Service, Mohila College Road, Enyet Bazar, Chattogram, Ena
UPDATE public.stops SET lat = 22.340741, lng = 91.829433, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = 'ac0330ac-8c10-4f31-8fb2-f6ee72635ba2';
-- Kotowali Mor: osm_overpass:bus_stop:Kotwali Bus Stop
UPDATE public.stops SET lat = 22.333270, lng = 91.836620, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '1880fe12-ad5c-4408-88f7-f9abd479b134';
-- Buddhist Temple: nominatim:amenity/place_of_worship:Buddhist Temple, Nandan Kanon Road, জামালখান, লালখান বাজার, চট্টগ্রাম, চট্টগ্রাম
UPDATE public.stops SET lat = 22.341896, lng = 91.830546, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = '999ed6a8-dddb-4112-9bae-873ce5c6fe10';
-- Kazir Dewri: osm_overpass:bus_stop:Kazir Dewri Bus Stop
UPDATE public.stops SET lat = 22.347250, lng = 91.825650, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'b15e7ff1-ab15-4dfd-8aa1-1b045069a20e';
-- Lalkhan Bazar: osm_overpass:suburb:Lalkhan Bazar
UPDATE public.stops SET lat = 22.349160, lng = 91.818800, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266004-0000-4000-8100-000000000011';
-- Wasa More: osm_overpass:bus_stop:WASA Square Bus Stop
UPDATE public.stops SET lat = 22.351810, lng = 91.822170, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'fbb2d6a8-e9f5-4100-a778-bcc974d091de';
-- 2 No Gate: osm_overpass:bus_stop:2 No Gate Bus stop
UPDATE public.stops SET lat = 22.366190, lng = 91.823060, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266004-0000-4000-8100-000000000012';
-- Sholashahar: nominatim:shop/travel_agency:Biman Bangladesh Airlines, CDA Ave, Sholashahar, Chattogram, সিডিএ অ্যাভিনিউ, Na
UPDATE public.stops SET lat = 22.366869, lng = 91.824289, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = 'f4a298ec-53ed-42fa-ac58-00c50e1e97d6';
-- Hamzarbagh: nominatim:building/yes:Hamzarbagh Mosque, Hathazari Road, আতুরার ডিপোট, চট্টগ্রাম, চট্টগ্রাম শহর, চট্টগ
UPDATE public.stops SET lat = 22.376109, lng = 91.830995, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = 'd92b5cf9-d067-4eef-9507-f111cd94d847';
-- Oxygen: osm_overpass:roundabout:Oxygen
UPDATE public.stops SET lat = 22.393610, lng = 91.821690, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '29f4aa37-bff2-46d0-8789-469eb797f85c';
-- Baluchora: nominatim:amenity/school:Baluchora Talimul Quran Nurani Academy, Hathazari Road, Rangamati-Khagrachhari R
UPDATE public.stops SET lat = 22.407287, lng = 91.818653, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = '56888f40-3c14-4c07-ae21-c8854d8ab023';
-- Aman Bazar: osm_overpass:suburb:Aman Bajar
UPDATE public.stops SET lat = 22.421038, lng = 91.819892, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = '9a266003-0000-4000-8000-000000000060';
-- Chikondandi: nominatim:office/government:Chikandandi Land Office, Chittagong - Rangamati Road, Chattogram, Chit
UPDATE public.stops SET lat = 22.430322, lng = 91.819813, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = '9a266003-0000-4000-8000-000000000061';
-- Nandir Hat: osm_overpass:bus_stop:Nandir Hat Bus Station
UPDATE public.stops SET lat = 22.461080, lng = 91.816520, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '745cc3c9-33f7-4dad-bc9c-9082e756b95b';
-- Chowdhury Hat: osm_overpass:bus_stop:Chowdhury Haat
UPDATE public.stops SET lat = 22.436310, lng = 91.820320, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000062';
-- Fateyabad: osm_overpass:bus_stop:Fatehabad Bus Station
UPDATE public.stops SET lat = 22.448110, lng = 91.818350, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'e0049ec1-0ebc-4287-9027-f2d0bb103e5c';
-- Old Station: mapcarta:Chattogram Old Railway Station
UPDATE public.stops SET lat = 22.334020, lng = 91.829560, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'd73a736c-db78-4c65-a10a-2e2de822c7bc';
-- Tigerpass: osm_overpass:bus_stop:Tigerpass Bus Stop
UPDATE public.stops SET lat = 22.342190, lng = 91.815780, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '594d8aa6-554b-44f6-919b-68fcc4c98238';
-- Garibullah Shah Mazar: osm_overpass:bus_stop:Garibullah Shah Bus Stop
UPDATE public.stops SET lat = 22.356060, lng = 91.821620, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'e7c3d4fa-3044-4c7b-835e-61569e62d939';
-- Wireless Colony: osm_overpass:bus_stop:Wireless Bus Stop
UPDATE public.stops SET lat = 22.361810, lng = 91.803570, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'a0f42b7a-7a37-4957-aee3-b852b4c35f70';
-- Pahartali: mapcarta:Pahartali Girls School Zakir Hossain Rd
UPDATE public.stops SET lat = 22.359660, lng = 91.791860, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = '9a266004-0000-4000-8100-000000000013';
-- USTC: nominatim:amenity/place_of_worship:Foys Lake Jame Mosque, USTC, Zakir Hossain Rd, Chattogram, ঢাকা-চট্টগ্রাম মহাসড়ক
UPDATE public.stops SET lat = 22.362162, lng = 91.798098, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = '0ca66dea-c96e-4698-982e-254c3358fbe4';
-- Foy's Lake: osm_overpass:bus_stop:Foy's Lake Bus Stop
UPDATE public.stops SET lat = 22.361949, lng = 91.797988, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000065';
-- AK Khan: osm_overpass:bus_stop:AK Khan Bus Stop
UPDATE public.stops SET lat = 22.362810, lng = 91.782040, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'd0915259-7a8e-46e5-b350-1a8941097713';
-- Colonel Hat: osm_overpass:bus_stop:Colonel Hat Bus Stop
UPDATE public.stops SET lat = 22.368710, lng = 91.778010, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '38b4a964-5b81-4ff3-abe7-80fcdbe8b4c9';
-- City Gate: osm_overpass:bus_stop:City Gate
UPDATE public.stops SET lat = 22.374340, lng = 91.772780, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '8b2ce669-fdd6-447b-b685-d8b7ec6211b9';
-- Fakir Hat Over Bridge: nominatim:amenity/marketplace:Fakirhat Namar Bazar, Dhaka - Chittagong Hwy, Salimpur, Chattogram, ঢা
UPDATE public.stops SET lat = 22.385434, lng = 91.762474, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = 'e002f75d-5222-4926-adc9-e213852ccb3a';
-- Foujdarhat: nominatim:highway/bus_stop:Foujdarhat bus stop School center, Dhaka - Chittagong Hwy, Salimpur, Chattogram,
UPDATE public.stops SET lat = 22.403137, lng = 91.756592, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '5684d13d-8fbe-4e4d-aabb-a9e976e3d25f';
-- Banur Bazar: osm_overpass:bus_stop:Banur Bazar
UPDATE public.stops SET lat = 22.412030, lng = 91.754120, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '7d9353c2-2d0c-4a1e-b4e6-1f26f28db87c';
-- BM Gate: osm_overpass:bus_stop:BMA Gate
UPDATE public.stops SET lat = 22.420480, lng = 91.749460, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'b19b3196-906f-4009-ad96-a52ea22b20e1';
-- Bhatiari: osm_overpass:bus_stop:BMA Bus stop
UPDATE public.stops SET lat = 22.424510, lng = 91.745910, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '244855d5-84ed-4af6-9fec-dec7f15ba2f6';
-- Madarbari: nominatim:shop/yes:HOSSAIN SANITARY, Darogahat Road, Madarbari Railgate, East Madar Bari, Chattogra
UPDATE public.stops SET lat = 22.329982, lng = 91.824074, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = 'd3f1f664-8224-4a3b-b056-4730366cf13c';
-- Choumuhani: geoview:Choumuhani Bus Stop Sk Mujib Rd
UPDATE public.stops SET lat = 22.333300, lng = 91.812640, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '7641b266-7ff9-4b87-8236-064bce9124f5';
-- Badamtali: nominatim:shop/yes:M/s. Kawsar & Brothers, Near Mazar Gate, Sk Mujib Road 96- Azu Sha Mazer Lane, B
UPDATE public.stops SET lat = 22.328777, lng = 91.813232, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = '02125479-892d-49a0-b389-43b5f6c401f5';
-- Agrabad: osm_overpass:bus_stop:Agrabad
UPDATE public.stops SET lat = 22.326130, lng = 91.812180, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266004-0000-4000-8100-000000000014';
-- Barik Building: osm_overpass:bus_stop:Barik Building Bus Stop
UPDATE public.stops SET lat = 22.319350, lng = 91.812190, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'e0e40d88-eeb7-46b4-8b84-229218a35995';
-- Fakir Hat: osm_overpass:bus_stop:Fakir Hat
UPDATE public.stops SET lat = 22.314970, lng = 91.805220, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '1a69192a-5eba-41fb-b6e0-3d5f842e34e4';
-- Nimtala Bridge: nominatim:office/yes:Chemical Laboratory, Custom House Chittagong, Behind Custom House, Cus
UPDATE public.stops SET lat = 22.311334, lng = 91.798155, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = 'ac6656b9-5190-4aad-bd0d-0fce26f273ff';
-- Port Stadium: nominatim:leisure/playground:Shahid Prokousholi Shamsuzzaman Stadium, Chittatgong Port Stadium, Port Colony R
UPDATE public.stops SET lat = 22.318626, lng = 91.791399, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = '9a266004-0000-4000-8100-000000000023';
-- Saltgola Crossing: osm_overpass:bus_stop:Saltgola Crossing
UPDATE public.stops SET lat = 22.302640, lng = 91.791570, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'f0f956b3-0724-4fba-bd6e-6dbbcf5609a1';
-- Customs Bridge: osm_overpass:bus_stop:Customs
UPDATE public.stops SET lat = 22.312200, lng = 91.799260, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'ae2eb07c-faf0-42d3-bcf3-b583d6d9fd32';
-- Free Port: nominatim:amenity/restaurant:Hotel Ayat & Birani House, CEPZ Circle, South Halishahor, Free Port, Bandar, Cha
UPDATE public.stops SET lat = 22.293610, lng = 91.782000, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = '9a266003-0000-4000-8000-000000000066';
-- CEPZ: osm_overpass:bus_stop:CEPZ Bus Stop
UPDATE public.stops SET lat = 22.293330, lng = 91.781920, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '92ea70ff-9b42-4c99-a7db-1b598782bf93';
-- Bondortila: osm_overpass:bus_stop:Bandartila Bus Stop
UPDATE public.stops SET lat = 22.286620, lng = 91.784150, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '54ec8dce-7cf7-4ee0-b261-1302bdd93f38';
-- Akmal Ali Road: nominatim:amenity/place_of_worship:Alhaj S Alam Contractor Jame Masjid, Akmal Ali Road, Chattogram, Chittagong City
UPDATE public.stops SET lat = 22.276116, lng = 91.777856, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = '9a266004-0000-4000-8100-000000000021';
-- Cement Crossing: osm_overpass:bus_stop:Cement Crossing Bus Stop
UPDATE public.stops SET lat = 22.278730, lng = 91.785350, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '80a097dd-5037-4da7-9659-dfc99890eae9';
-- Standard Asiatic Oil: nominatim:amenity/fuel:Standard Asiatic Oil Company L, সমুদ্র সৈকত সড়ক, ইস্টার্ণ রিফাইনারী, বন্দর, চট্ট
UPDATE public.stops SET lat = 22.271641, lng = 91.806643, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = '26211163-6376-45e8-9445-ddab1e9246c8';
-- Drydock: nominatim:leisure/playground:Drydock Colony Primary School Playground, Wasser Street, Chattogram, কলোনী লেন-০
UPDATE public.stops SET lat = 22.270637, lng = 91.779765, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = '5e63386b-cac0-4ac5-8ad9-57926eafa882';
-- Katgarh: nominatim:shop/furniture:Katgarh Electronics & Furniture, Muslimabad Rd, Chattogram, এম এ আজিজ সড়ক, বন্দর
UPDATE public.stops SET lat = 22.259127, lng = 91.789209, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = '0189fa3c-bfe4-4612-b9f4-e74923444009';
-- Airport Mor: nominatim:aeroway/aerodrome:শাহ আমানত আন্তর্জাতিক বিমানবন্দর, সমুদ্র সৈকত সড়ক, চট্টগ্রাম, চট্টগ্র
UPDATE public.stops SET lat = 22.253678, lng = 91.819682, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = '9a266003-0000-4000-8000-000000000069';
-- Airport(CTG): nominatim:aeroway/aerodrome:শাহ আমানত আন্তর্জাতিক বিমানবন্দর, সমুদ্র সৈকত সড়ক, চট্টগ্রাম, চট্টগ্রাম শহর, চট্
UPDATE public.stops SET lat = 22.253678, lng = 91.819682, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = '838fc47a-5c1c-471f-bb95-b11a60d65288';
-- Laldighir Par: osm_overpass:bus_stop:Laldighir Par Bus Stop
UPDATE public.stops SET lat = 22.338900, lng = 91.838020, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'fb095854-5432-49bb-aac5-356529b51c7c';
-- Steel Mill: osm_overpass:bus_stop:Steel Mill Bazar Bus Stop
UPDATE public.stops SET lat = 22.270630, lng = 91.787550, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'bd6abe35-ef29-4173-a7a5-6c5b9ba296fe';
-- Patenga: Cleared back to NULL (Patenga 15 No. Bus Stop caused 3.2km east-west backtrack between Katgarh and Sea Beach)
UPDATE public.stops SET lat = NULL, lng = NULL, coord_confidence = 'missing' WHERE id = '9a266003-0000-4000-8000-000000000067';
-- Sea Beach: OSM Chattogram Marine Drive / Outer Ring Rd (3.5m snap; was 427.7m off-road on beach/water)
UPDATE public.stops SET lat = 22.239360, lng = 91.789430, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'e9d0c81e-8927-4852-896c-68b4bd998e66';
-- Police Lines: nominatim:amenity/police:Reserve Range Force (RRF) Police Lines Chattogram, Agrabad Access Rd, Chattogram
UPDATE public.stops SET lat = 22.329819, lng = 91.794880, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = '741a0162-07af-4985-ac52-b9f3e89b73e1';
-- Halishahar: osm_overpass:suburb:HaliShohor
UPDATE public.stops SET lat = 22.337635, lng = 91.782474, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = '9a266004-0000-4000-8100-000000000015';
-- Rajmukut: geoview/osm:near Rajmukut Community Center
UPDATE public.stops SET lat = 22.330430, lng = 91.789800, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = '59d460b7-76a2-429c-b35b-63bad8f4790c';
-- Wapda Gate: osm_overpass:bus_stop:Wapda More
UPDATE public.stops SET lat = 22.335940, lng = 91.788740, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9078d8cb-cf18-4235-a982-796bd3988697';
-- Saraipara: nominatim:amenity/school:Saraipara Ideal School & College, Loharpool Road, masjid er pashe, Chattogram, K
UPDATE public.stops SET lat = 22.352899, lng = 91.782597, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = '9a266004-0000-4000-8100-000000000016';
-- Alankar: nominatim:building/mosque:Alankar Mosquem, Alangkar bus station, Chattogram, বন্দর সংযোগ সড়ক, চট্টগ্রাম, চ
UPDATE public.stops SET lat = 22.358697, lng = 91.781013, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = '77e76408-6c74-4fa1-b8fd-dcc966d5e60d';
-- Kadamtali: osm_overpass:bus_stop:Kadamtali Inter District Bus Terminal
UPDATE public.stops SET lat = 22.335160, lng = 91.821260, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'ea5e4c3d-0d43-45bd-9a73-7535cd4a534d';
-- Ruby Gate: osm_overpass:bus_stop:Ruby Gate
UPDATE public.stops SET lat = 22.375256, lng = 91.813880, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'ea059c2c-04c4-4c36-9a00-d4dbdb458f3a';
-- Bangla Bazar (CTG): osm_overpass:locality:Sher Shah More
UPDATE public.stops SET lat = 22.382780, lng = 91.810950, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = '9a266004-0000-4000-8100-000000000017';
-- Shershah Colony: nominatim:leisure/playground:Shershah Colony Playground, বায়েজীদ বোস্তামী সড়ক, বায়েজীদ বোস্তামী, বায়েজিদ ব
UPDATE public.stops SET lat = 22.383324, lng = 91.814252, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = '05d63c1f-abd0-4d4f-a5d2-479f37d96a43';
-- Baizid: nominatim:highway/primary:বায়েজীদ বোস্তামী সড়ক, Baizid Steel Industries Ltd, খুলশী, চট্টগ্রাম, চট্টগ্রাম 
UPDATE public.stops SET lat = 22.371234, lng = 91.816261, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = '825c24d0-94d8-4cea-9737-0c5f82dd7a07';
-- Kalurghat: osm_overpass:bus_stop:Kalurghat Bus Station
UPDATE public.stops SET lat = 22.397180, lng = 91.885860, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'e0753707-4ff6-43cc-bf21-54d7f084e84f';
-- Chandgaon Abashik: nominatim:place/locality:Chandgaon Residential Area, চট্টগ্রাম, চট্টগ্রাম শহর, চট্টগ্রাম জেলা, 
UPDATE public.stops SET lat = 22.378659, lng = 91.846789, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = '9a266003-0000-4000-8000-000000000063';
-- Katalganj: nominatim:place/locality:Katalganj Residential Area, লালখান বাজার, চট্টগ্রাম, চট্টগ্রাম শহর, চট্টগ্রাম জে
UPDATE public.stops SET lat = 22.361814, lng = 91.837411, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266004-0000-4000-8100-000000000019';
-- Sholashahar Rail Station: osm_overpass:bus_stop:Sholoshahar Rail Gate
UPDATE public.stops SET lat = 22.367850, lng = 91.826500, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9cb2112d-4387-49aa-a495-24142ef8e099';
-- Nasirabad: nominatim:place/suburb:Nasirabad, চট্টগ্রাম, চট্টগ্রাম শহর, চট্টগ্রাম জেলা, চট্টগ্রাম বিভাগ, 4001, বাংল
UPDATE public.stops SET lat = 22.362404, lng = 91.824168, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000064';
-- GEC More: osm_overpass:bus_stop:GEC circle
UPDATE public.stops SET lat = 22.359300, lng = 91.821860, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '51016a02-1e43-4918-9f6e-f8936ddc9938';
-- Mehedibag: nominatim:amenity/school:Imperial School & College, Mehedibag Rd, Chattogram, Mehedibagh Road, আমিরবাগ আব
UPDATE public.stops SET lat = 22.354141, lng = 91.824890, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = '9a266004-0000-4000-8100-000000000020';
-- Ispahani Mor: osm_overpass:bus_stop:Ispahani Circle Bus Stop
UPDATE public.stops SET lat = 22.347200, lng = 91.819390, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9bb7a820-a051-40e0-a6ed-ddfe68adac78';
-- Dewan Hat: osm_overpass:bus_stop:Dewanhat Bus Stop
UPDATE public.stops SET lat = 22.338550, lng = 91.813580, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '18e37901-8d3f-4406-a13b-098041764be1';
-- Port Post Office: geoview:Port Post Office Mooring Rd
UPDATE public.stops SET lat = 22.314410, lng = 91.804450, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'f665d62d-9431-41de-b073-870d7261e7fb';
-- Boro Pol: osm_overpass:bus_stop:Boropole Bus Stop
UPDATE public.stops SET lat = 22.328040, lng = 91.789410, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '0b2b0776-a683-44a3-955a-78785570bc47';
-- Nimtala: nominatim:office/yes:Chemical Laboratory, Custom House Chittagong, Behind Custom House, Custom Circle
UPDATE public.stops SET lat = 22.311334, lng = 91.798155, coord_source = 'osm', coord_confidence = 'auto_matched' WHERE id = 'f594a2bf-f03a-428d-bfa6-2532b41e9b18';
-- Custom Mor: osm_overpass:bus_stop:Custom
UPDATE public.stops SET lat = 22.312230, lng = 91.799640, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '5e67a81f-49f3-43a3-b25d-62f02dc11d6c';

-- 9. CTG Metro duplicate/off-highway unofficial route_stops deactivations (11)
-- Route 05 / Free Port: Unofficial 28m duplicate of CEPZ (fare_refs=0)
UPDATE public.route_stops rs
SET is_active = false
FROM public.routes r, public.stops s
WHERE rs.route_id = r.id AND rs.stop_id = s.id
  AND r.route_code = 'Route 05' AND s.name_en = 'Free Port';
-- Route 06 / Free Port: Unofficial 28m duplicate of CEPZ (fare_refs=0)
UPDATE public.route_stops rs
SET is_active = false
FROM public.routes r, public.stops s
WHERE rs.route_id = r.id AND rs.stop_id = s.id
  AND r.route_code = 'Route 06' AND s.name_en = 'Free Port';
-- Route 10 / Free Port: Unofficial 28m duplicate of CEPZ (fare_refs=0)
UPDATE public.route_stops rs
SET is_active = false
FROM public.routes r, public.stops s
WHERE rs.route_id = r.id AND rs.stop_id = s.id
  AND r.route_code = 'Route 10' AND s.name_en = 'Free Port';
-- Route 11 / Free Port: Unofficial 28m duplicate of CEPZ (fare_refs=0)
UPDATE public.route_stops rs
SET is_active = false
FROM public.routes r, public.stops s
WHERE rs.route_id = r.id AND rs.stop_id = s.id
  AND r.route_code = 'Route 11' AND s.name_en = 'Free Port';
-- Route 05 / Airport Mor: Unofficial 0m duplicate of Airport(CTG) (fare_refs=0)
UPDATE public.route_stops rs
SET is_active = false
FROM public.routes r, public.stops s
WHERE rs.route_id = r.id AND rs.stop_id = s.id
  AND r.route_code = 'Route 05' AND s.name_en = 'Airport Mor';
-- Route 11 / Customs Bridge: Duplicate of Custom Mor at seq 15 (fare_refs=0)
UPDATE public.route_stops rs
SET is_active = false
FROM public.routes r, public.stops s
WHERE rs.route_id = r.id AND rs.stop_id = s.id
  AND r.route_code = 'Route 11' AND s.name_en = 'Customs Bridge';
-- Route 05 / Port Stadium: Unofficial off-highway Port Colony detour (fare_refs=0)
UPDATE public.route_stops rs
SET is_active = false
FROM public.routes r, public.stops s
WHERE rs.route_id = r.id AND rs.stop_id = s.id
  AND r.route_code = 'Route 05' AND s.name_en = 'Port Stadium';
-- Route 06 / Port Stadium: Unofficial off-highway Port Colony detour (fare_refs=0)
UPDATE public.route_stops rs
SET is_active = false
FROM public.routes r, public.stops s
WHERE rs.route_id = r.id AND rs.stop_id = s.id
  AND r.route_code = 'Route 06' AND s.name_en = 'Port Stadium';
-- Route 11 / Port Stadium: Unofficial off-highway Port Colony detour (fare_refs=0)
UPDATE public.route_stops rs
SET is_active = false
FROM public.routes r, public.stops s
WHERE rs.route_id = r.id AND rs.stop_id = s.id
  AND r.route_code = 'Route 11' AND s.name_en = 'Port Stadium';
-- Route 07 / Halishahar: Unofficial vague suburb centroid 900m off Agrabad Access Rd (fare_refs=0)
UPDATE public.route_stops rs
SET is_active = false
FROM public.routes r, public.stops s
WHERE rs.route_id = r.id AND rs.stop_id = s.id
  AND r.route_code = 'Route 07' AND s.name_en = 'Halishahar';
-- Route 11 / Halishahar: Unofficial vague suburb centroid 650m off Port Connecting Rd (fare_refs=0)
UPDATE public.route_stops rs
SET is_active = false
FROM public.routes r, public.stops s
WHERE rs.route_id = r.id AND rs.stop_id = s.id
  AND r.route_code = 'Route 11' AND s.name_en = 'Halishahar';

-- 10. CTG Metro sequence swaps (2)
-- Route 05: Saltgola Crossing <-> Customs Bridge (Customs Bridge (22.3122) is north of Saltgola Crossing (22.3026), matching Route 10)
WITH pair AS (
  SELECT rs.id, s.name_en, rs.sequence_order
  FROM public.route_stops rs
  JOIN public.routes r ON r.id = rs.route_id
  JOIN public.stops s ON s.id = rs.stop_id
  WHERE r.route_code = 'Route 05'
    AND s.name_en IN ('Saltgola Crossing', 'Customs Bridge')
    AND rs.is_active = true
),
a AS (SELECT id, sequence_order FROM pair WHERE name_en = 'Saltgola Crossing'),
b AS (SELECT id, sequence_order FROM pair WHERE name_en = 'Customs Bridge')
UPDATE public.route_stops rs
SET sequence_order = CASE
  WHEN rs.id = (SELECT id FROM a) THEN (SELECT sequence_order FROM b)
  WHEN rs.id = (SELECT id FROM b) THEN (SELECT sequence_order FROM a)
END
WHERE rs.id IN ((SELECT id FROM a), (SELECT id FROM b));
-- Route 06: Saltgola Crossing <-> Customs Bridge (Customs Bridge (22.3122) is north of Saltgola Crossing (22.3026), matching Route 10)
WITH pair AS (
  SELECT rs.id, s.name_en, rs.sequence_order
  FROM public.route_stops rs
  JOIN public.routes r ON r.id = rs.route_id
  JOIN public.stops s ON s.id = rs.stop_id
  WHERE r.route_code = 'Route 06'
    AND s.name_en IN ('Saltgola Crossing', 'Customs Bridge')
    AND rs.is_active = true
),
a AS (SELECT id, sequence_order FROM pair WHERE name_en = 'Saltgola Crossing'),
b AS (SELECT id, sequence_order FROM pair WHERE name_en = 'Customs Bridge')
UPDATE public.route_stops rs
SET sequence_order = CASE
  WHEN rs.id = (SELECT id FROM a) THEN (SELECT sequence_order FROM b)
  WHEN rs.id = (SELECT id FROM b) THEN (SELECT sequence_order FROM a)
END
WHERE rs.id IN ((SELECT id FROM a), (SELECT id FROM b));

-- 11. CTG Metro sequence reorders (1)
-- Route 04: Pahartali Girls School (91.7919) is west of USTC/Foy's Lake (91.7980) toward AK Khan (91.7820)
UPDATE public.route_stops rs
SET sequence_order = 8
FROM public.routes r, public.stops s
WHERE rs.route_id = r.id AND rs.stop_id = s.id
  AND r.route_code = 'Route 04' AND s.name_en = 'USTC' AND rs.is_active = true;
UPDATE public.route_stops rs
SET sequence_order = 9
FROM public.routes r, public.stops s
WHERE rs.route_id = r.id AND rs.stop_id = s.id
  AND r.route_code = 'Route 04' AND s.name_en = 'Foy''s Lake' AND rs.is_active = true;
UPDATE public.route_stops rs
SET sequence_order = 10
FROM public.routes r, public.stops s
WHERE rs.route_id = r.id AND rs.stop_id = s.id
  AND r.route_code = 'Route 04' AND s.name_en = 'Pahartali' AND rs.is_active = true;

-- 12. Pass 2, Pass 3 & Pass 4 refinements (consolidated from live local DB patches)
-- 12a. Road-projected / OSM-aligned stop coordinates
-- Mograpara: OSM Mugrapara Bus Stop on N1 Dhaka-Chittagong Hwy (0.8m snap; was 72.2m off-road)
UPDATE public.stops SET lat = 23.636000, lng = 90.594890, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000037';
-- Diabari (Beribadh): Projected onto Beribadh Rd (0.0m snap; was 156.6m off-road)
UPDATE public.stops SET lat = 23.882550, lng = 90.361210, coord_source = 'interpolated', coord_confidence = 'verified' WHERE id = '05c4e71a-1986-56a6-9b31-31e8ce95e99b';

-- 12b. Deactivate duplicate Mograpara (0 fares) on A-255 & A-256 (retained on A-259)
UPDATE public.route_stops SET is_active = false WHERE id = '2c6c4852-0238-4465-a025-67a14e506167'; -- A-255 / Mograpara
UPDATE public.route_stops SET is_active = false WHERE id = '99131ae4-1e71-4214-bebc-bef5e54e0901'; -- A-256 / Mograpara

-- 12c. Khilkhet <-> Nikunja sequence swaps & unofficial Nikunja cum_km (all 24 routes)
UPDATE public.route_stops SET sequence_order = 20 WHERE id = '2dd2bf0c-640b-4c98-aaf5-24dde5c08854'; -- A-166 Khilkhet
UPDATE public.route_stops SET sequence_order = 21, cumulative_distance_km = 15.41 WHERE id = 'd2cca04d-7c15-45aa-b724-7b3a35c17e8e'; -- A-166 Nikunja
UPDATE public.route_stops SET sequence_order = 19 WHERE id = '44e35d7f-0155-4efc-93d5-c82c826e0051'; -- A-173 Khilkhet
UPDATE public.route_stops SET sequence_order = 20, cumulative_distance_km = 17.14 WHERE id = '7a1da416-1d6f-4aca-a191-8c72aa471d4b'; -- A-173 Nikunja
UPDATE public.route_stops SET sequence_order = 20 WHERE id = '7ca8f004-795b-447d-ac91-a9c16f331f59'; -- A-219 Khilkhet
UPDATE public.route_stops SET sequence_order = 21, cumulative_distance_km = 18.18 WHERE id = '8827985e-ddc1-4a78-a54c-fe5f32537e74'; -- A-219 Nikunja
UPDATE public.route_stops SET sequence_order = 20 WHERE id = 'aaafde68-5e2b-40be-ae9d-72194c2be4ca'; -- A-220 Khilkhet
UPDATE public.route_stops SET sequence_order = 21, cumulative_distance_km = 18.18 WHERE id = '17673b48-bc30-4b8a-b887-8d7697d1a91b'; -- A-220 Nikunja
UPDATE public.route_stops SET sequence_order = 20 WHERE id = '2f39793c-9248-4ceb-9b5d-3789e1dfece2'; -- A-221 Khilkhet
UPDATE public.route_stops SET sequence_order = 21, cumulative_distance_km = 18.18 WHERE id = '53a74c3a-2d7b-43bb-9cb5-ef86baa2eccc'; -- A-221 Nikunja
UPDATE public.route_stops SET sequence_order = 15 WHERE id = '320c66ab-368a-493a-956d-67364969751d'; -- A-222 Khilkhet
UPDATE public.route_stops SET sequence_order = 16, cumulative_distance_km = 18.15 WHERE id = '22b87124-d1ff-4d44-a45d-c6241f1460d4'; -- A-222 Nikunja
UPDATE public.route_stops SET sequence_order = 20 WHERE id = '914238b6-9427-4bd4-8461-6d7e1e2e9517'; -- A-225 Khilkhet
UPDATE public.route_stops SET sequence_order = 21, cumulative_distance_km = 18.79 WHERE id = '3e1cf2bc-ceac-42da-831f-c9de54d788d7'; -- A-225 Nikunja
UPDATE public.route_stops SET sequence_order = 19 WHERE id = '1771cc2f-9d8c-423f-a65e-103d692fa412'; -- A-265 Khilkhet
UPDATE public.route_stops SET sequence_order = 20, cumulative_distance_km = 18.64 WHERE id = 'e95ab0a7-b1d0-40a7-91c7-01a4f2b9a868'; -- A-265 Nikunja
UPDATE public.route_stops SET sequence_order = 19 WHERE id = '218f422d-7971-4819-a275-bd1f9ddef391'; -- A-266 Khilkhet
UPDATE public.route_stops SET sequence_order = 20, cumulative_distance_km = 18.64 WHERE id = 'acc567a8-071a-4aea-bb2c-9b533386767f'; -- A-266 Nikunja
UPDATE public.route_stops SET sequence_order = 22 WHERE id = 'e718bf86-73de-4f68-afa5-b31c9399ddbd'; -- A-270 Khilkhet
UPDATE public.route_stops SET sequence_order = 23, cumulative_distance_km = 21.79 WHERE id = 'efbcb95f-ddb5-43c8-96b0-ba5dfd2a114e'; -- A-270 Nikunja
UPDATE public.route_stops SET sequence_order = 9 WHERE id = '3fef06e8-7017-4d4b-99a6-a354598e1ae6'; -- A-271 Khilkhet
UPDATE public.route_stops SET sequence_order = 10, cumulative_distance_km = 15.94 WHERE id = 'ea8083d3-a034-4a41-8562-8713f95beaee'; -- A-271 Nikunja
UPDATE public.route_stops SET sequence_order = 14 WHERE id = 'b9f7132c-65cd-4f22-aef8-97a17b8b605f'; -- A-292 Khilkhet
UPDATE public.route_stops SET sequence_order = 15, cumulative_distance_km = 15.90 WHERE id = '8fb3849e-cafc-4568-a29c-7480e629c192'; -- A-292 Nikunja
UPDATE public.route_stops SET sequence_order = 13 WHERE id = 'd5f18d54-35fa-458b-b7be-eafe3d2b8461'; -- A-294 Khilkhet
UPDATE public.route_stops SET sequence_order = 14, cumulative_distance_km = 15.88 WHERE id = '0ca6cb92-86e4-4094-83d7-c179b571db5f'; -- A-294 Nikunja
UPDATE public.route_stops SET sequence_order = 14 WHERE id = '62797ca7-be4b-4136-894c-15c3aeb80831'; -- A-299 Khilkhet
UPDATE public.route_stops SET sequence_order = 15, cumulative_distance_km = 18.67 WHERE id = '98a0e5d5-47a7-4356-8cbf-f56fb0e999fb'; -- A-299 Nikunja
UPDATE public.route_stops SET sequence_order = 22 WHERE id = '85e9f044-8ac3-4290-8e02-7f397a07c891'; -- A-304 Khilkhet
UPDATE public.route_stops SET sequence_order = 23, cumulative_distance_km = 21.79 WHERE id = '2d1f7315-9cc6-4589-8a30-178fbb91c0d9'; -- A-304 Nikunja
UPDATE public.route_stops SET sequence_order = 8, cumulative_distance_km = 6.42 WHERE id = '6276b694-b923-4890-8f5e-3ba435ab89e3'; -- A-317 Nikunja
UPDATE public.route_stops SET sequence_order = 9 WHERE id = 'a07074a8-f5bb-4bfe-85f8-cf6c933b20cf'; -- A-317 Khilkhet
UPDATE public.route_stops SET sequence_order = 29 WHERE id = 'a14c38db-8012-44a3-9fa8-093bd7963b72'; -- A-341 Khilkhet
UPDATE public.route_stops SET sequence_order = 30, cumulative_distance_km = 26.70 WHERE id = '55889b0b-05cf-4bbf-861d-a7c7af67e22b'; -- A-341 Nikunja
UPDATE public.route_stops SET sequence_order = 11, cumulative_distance_km = 6.94 WHERE id = '202bb06b-8952-4aa0-abf1-9c04560f7de2'; -- A-346 Nikunja
UPDATE public.route_stops SET sequence_order = 12 WHERE id = 'b37427d2-2ca9-4c5c-bfbc-593d70796037'; -- A-346 Khilkhet
UPDATE public.route_stops SET sequence_order = 10, cumulative_distance_km = 10.42 WHERE id = '3d10bdc1-9893-4805-baa0-2a0d14300a56'; -- A-362 Nikunja
UPDATE public.route_stops SET sequence_order = 11 WHERE id = '02e983a9-dfbf-4fbd-bf21-52cd1893def4'; -- A-362 Khilkhet
UPDATE public.route_stops SET sequence_order = 29 WHERE id = 'edbbb1f1-065d-4d9f-8b42-d36bfb7cdddb'; -- A-365 Khilkhet
UPDATE public.route_stops SET sequence_order = 30, cumulative_distance_km = 35.03 WHERE id = 'ef72ac47-c6da-45f3-9678-b2c219137a6a'; -- A-365 Nikunja
UPDATE public.route_stops SET sequence_order = 220 WHERE id = 'e1e4eb05-f94b-4c9c-a21a-ac1a5a2265a2'; -- A-366 Khilkhet
UPDATE public.route_stops SET sequence_order = 230, cumulative_distance_km = 21.79 WHERE id = '00eee3a2-fd6f-41da-baf4-8af49ce297b6'; -- A-366 Nikunja
UPDATE public.route_stops SET sequence_order = 27 WHERE id = '45c6855a-4423-401f-9c4a-ab8e7e96d569'; -- A-424 Khilkhet
UPDATE public.route_stops SET sequence_order = 28, cumulative_distance_km = 21.87 WHERE id = 'e64fcccd-0659-41c7-9dc9-73cb517b4704'; -- A-424 Nikunja
UPDATE public.route_stops SET sequence_order = 25 WHERE id = 'c494d132-dafb-40ee-a1d5-6972cfc347a4'; -- A-430 Khilkhet
UPDATE public.route_stops SET sequence_order = 26, cumulative_distance_km = 26.74 WHERE id = 'bab314d1-0c88-448b-b1c9-4fea2d007938'; -- A-430 Nikunja
UPDATE public.route_stops SET sequence_order = 22 WHERE id = '5dc1bdd7-0c57-41d1-b10d-2d05d0853a44'; -- A-436 Khilkhet
UPDATE public.route_stops SET sequence_order = 23, cumulative_distance_km = 16.67 WHERE id = 'ea9091d7-bffe-448f-8571-5373ec583c0e'; -- A-436 Nikunja

-- 12d. Unofficial cumulative_distance_km fixes & Route 01 Didar Market <-> Sirajuddoula Road swap
UPDATE public.route_stops SET cumulative_distance_km = 32.74 WHERE id = '263aea8d-48c1-417d-8bd8-cf98515d66c5'; -- A-288 District Jail (Narayanganj)
UPDATE public.route_stops SET cumulative_distance_km = 32.97 WHERE id = '58334b61-c8f9-458a-bac6-71ab767d0e0e'; -- A-288 DC Office (Narayanganj)
UPDATE public.route_stops SET sequence_order = 12 WHERE id = '6caa65e0-6e30-419b-b6c9-7fc6508ab35e'; -- Route 01 Sirajuddoula Road
UPDATE public.route_stops SET sequence_order = 13, cumulative_distance_km = 7.75 WHERE id = 'de6843d2-32f0-484b-81b8-b537df2a36f1'; -- Route 01 Didar Market
UPDATE public.route_stops SET cumulative_distance_km = 7.5 WHERE id = 'a3176c58-566a-438f-85f3-cc394cf5a41c'; -- Route 04 Pahartali

COMMIT;
