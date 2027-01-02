-- Draft deep-audit fixes across CTG METRO (10 active routes) and DHAKA METRO (114 active routes)
-- Local Postgres ONLY (do NOT apply to live without explicit user sign-off).
-- Sources: OpenStreetMap / Overpass API, OSRM road snapping & carriageway evaluation, official BRTA route lists.

BEGIN;

-- ============================================================
-- 1. ROUTE METADATA FIXES
-- ============================================================
-- CTG Route 03 was misnamed 'New Market - Sea Beach'; official BRTA name is 'New Market - Fateyabad'.
UPDATE public.routes
SET name_en = 'New Market - Fateyabad',
    name_bn = 'নিউ মার্কেট - ফতেয়াবাদ'
WHERE region = 'CTG METRO' AND route_code = 'Route 03' AND is_active = true;

-- ============================================================
-- 2. CTG METRO SEQUENCE & MEMBERSHIP FIXES
-- ============================================================
-- Route 03: fix inverted tail order (true S->N: Chowdhury Hat -> Fateyabad -> Nandir Hat)
UPDATE public.route_stops SET sequence_order = 17, cumulative_distance_km = 11.5 WHERE id = 'b01cd465-8abd-49c1-be1c-0d0974ed2191';
UPDATE public.route_stops SET sequence_order = 18, cumulative_distance_km = 13.0 WHERE id = '42a33ea6-cea2-46d1-85f9-f426ad1f3002';
UPDATE public.route_stops SET sequence_order = 19, cumulative_distance_km = 14.5 WHERE id = '013f0539-fed0-47f2-bd7d-a735aedb4860';

-- Route 05: deactivate erroneous stray stop 'Katgarh' (3.8 km west of Koylar Depo; not on official BRTA Route 5)
UPDATE public.route_stops SET is_active = false WHERE id = 'a2154957-8fc4-4e23-8bb6-c1d164bc0fd4';

-- Route 05, 06, 11: swap Customs Bridge/Custom Mor (north) before Nimtala/Nimtala Bridge (south)
UPDATE public.route_stops SET sequence_order = -10 WHERE id = '4ad58ef9-b5bf-4807-a1fb-0ce3096c4d03';
UPDATE public.route_stops SET sequence_order = 10 WHERE id = 'a0068f7f-4198-4eb3-ab28-6d57eede8ada';
UPDATE public.route_stops SET sequence_order = 12 WHERE id = '4ad58ef9-b5bf-4807-a1fb-0ce3096c4d03';

UPDATE public.route_stops SET sequence_order = -10 WHERE id = '30364b7e-0fde-42c6-b61c-91be85a4d2ea';
UPDATE public.route_stops SET sequence_order = 10 WHERE id = 'a4351022-d102-481f-8b44-2b4b0cc6483d';
UPDATE public.route_stops SET sequence_order = 12 WHERE id = '30364b7e-0fde-42c6-b61c-91be85a4d2ea';

UPDATE public.route_stops SET sequence_order = -13 WHERE id = '67def158-6efd-4529-a2ed-9d52662eaa5f';
UPDATE public.route_stops SET sequence_order = 13 WHERE id = '963c6ff8-d060-4bb7-8327-95ff3b62a3c8';
UPDATE public.route_stops SET sequence_order = 15 WHERE id = '67def158-6efd-4529-a2ed-9d52662eaa5f';

-- Route 07: swap Badamtali (north) before Agrabad (south)
UPDATE public.route_stops SET sequence_order = -6 WHERE id = '253d7144-00ae-48dd-acef-94ab69e311df';
UPDATE public.route_stops SET sequence_order = 6 WHERE id = '52ff355c-808b-47f6-a48e-41c7d7a2b879';
UPDATE public.route_stops SET sequence_order = 7 WHERE id = '253d7144-00ae-48dd-acef-94ab69e311df';

-- ============================================================
-- 3. DHAKA METRO SEQUENCE & MEMBERSHIP FIXES
-- ============================================================
-- A-431: deactivate erroneous Mohammadpur 'Beribadh' appended after Khashiyakhali Beribadh (26.8 km bug)
UPDATE public.route_stops SET is_active = false WHERE id = 'b9c38b8c-bfa3-4b15-b529-20ed5b215e07';

-- A-249: swap Agla Bazar (east) before Tikarpur (west), and move Shurganj after Majhir Kanda
UPDATE public.route_stops SET sequence_order = -8 WHERE id = '974bfccf-d714-480d-bdd5-9a8b03489c17';
UPDATE public.route_stops SET sequence_order = 8 WHERE id = 'a5b5ef60-a616-4a96-ae14-ad47db522eb9';
UPDATE public.route_stops SET sequence_order = 9 WHERE id = '974bfccf-d714-480d-bdd5-9a8b03489c17';
UPDATE public.route_stops SET sequence_order = 11 WHERE id = 'ce29b89d-c750-41c1-aabc-7eead07c64c2';
UPDATE public.route_stops SET sequence_order = 12 WHERE id = 'dda8dc37-d4d3-4e93-ac1d-438241b3a86f';
UPDATE public.route_stops SET sequence_order = 13 WHERE id = 'a691356b-f18b-491c-b1f7-28f05887225c';
UPDATE public.route_stops SET sequence_order = 14 WHERE id = '392ba12e-cba2-4d67-9206-380b49f462bc';

-- A-393: replace wrong homonym 'Nordapara Bridge' (Demra) with Dhaka 'Nadda' (between Kuril Flyover & Beraid)
UPDATE public.route_stops SET stop_id = 'f2f7c283-0e80-5645-a771-a922cf9fdb47' WHERE id = '9a80fce2-6962-477c-8edb-3f807352cfe0';

-- ============================================================
-- 4. STOP COORDINATE FIXES (228 stops)
-- ============================================================
-- CTG 2 No Gate (ctg_opt, move 8.0m)
UPDATE public.stops SET lat = 22.366221, lng = 91.823130, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266004-0000-4000-8100-000000000012';
-- CTG Agrabad (ctg_opt, move 19.5m)
UPDATE public.stops SET lat = 22.326123, lng = 91.812369, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266004-0000-4000-8100-000000000014';
-- CTG Airport(CTG) terminal entrance road
UPDATE public.stops SET lat = 22.251987, lng = 91.820013, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '838fc47a-5c1c-471f-bb95-b11a60d65288';
-- CTG Akmal Ali Road @ M A Aziz Rd junction
UPDATE public.stops SET lat = 22.279623, lng = 91.785445, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266004-0000-4000-8100-000000000021';
-- CTG Alankar (ctg_opt, move 105.9m)
UPDATE public.stops SET lat = 22.358914, lng = 91.782015, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '77e76408-6c74-4fa1-b8fd-dcc966d5e60d';
-- CTG Aman Bazar (ctg_opt, move 12.8m)
UPDATE public.stops SET lat = 22.421027, lng = 91.820016, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000060';
-- CTG Andurkilla (ctg_opt, move 42.8m)
UPDATE public.stops SET lat = 22.341236, lng = 91.836374, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9c182393-5ae0-4611-aeaa-e579283b580c';
-- CTG BM Gate (ctg_opt, move 10.2m)
UPDATE public.stops SET lat = 22.420558, lng = 91.749408, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'b19b3196-906f-4009-ad96-a52ea22b20e1';
-- CTG Badamtali OSM bus stop on Sk.Mujib Rd
UPDATE public.stops SET lat = 22.327650, lng = 91.812391, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '02125479-892d-49a0-b389-43b5f6c401f5';
-- CTG Badurtala (ctg_opt, move 12.1m)
UPDATE public.stops SET lat = 22.367120, lng = 91.842974, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266004-0000-4000-8100-000000000003';
-- CTG Bahaddarhat (ctg_opt, move 36.7m)
UPDATE public.stops SET lat = 22.368243, lng = 91.843948, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'e6fbc7db-dad4-48b9-8cc0-31c394c87f4f';
-- CTG Bahaddarhat Police Box (ctg_opt, move 9.4m)
UPDATE public.stops SET lat = 22.367758, lng = 91.843247, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'c686ccda-fefd-4514-baeb-7c7c943b9d78';
-- CTG Baizid on Bayazid Bostami Rd
UPDATE public.stops SET lat = 22.392657, lng = 91.812030, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '825c24d0-94d8-4cea-9737-0c5f82dd7a07';
-- CTG Bakolia on Ctg-Cox Hwy
UPDATE public.stops SET lat = 22.342742, lng = 91.853121, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266004-0000-4000-8100-000000000001';
-- CTG Baluchora (ctg_opt, move 35.2m)
UPDATE public.stops SET lat = 22.407196, lng = 91.818326, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '56888f40-3c14-4c07-ae21-c8854d8ab023';
-- CTG Banur Bazar (ctg_opt, move 21.0m)
UPDATE public.stops SET lat = 22.412039, lng = 91.754324, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '7d9353c2-2d0c-4a1e-b4e6-1f26f28db87c';
-- CTG Bhatiari (ctg_opt, move 41.6m)
UPDATE public.stops SET lat = 22.424601, lng = 91.746302, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '244855d5-84ed-4af6-9fec-dec7f15ba2f6';
-- CTG Bondortila ground M A Aziz Rd
UPDATE public.stops SET lat = 22.286604, lng = 91.784095, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '54ec8dce-7cf7-4ee0-b261-1302bdd93f38';
-- CTG Boro Pol (ctg_opt, move 11.6m)
UPDATE public.stops SET lat = 22.328103, lng = 91.789500, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '0b2b0776-a683-44a3-955a-78785570bc47';
-- CTG Buddhist Temple (ctg_opt, move 17.3m)
UPDATE public.stops SET lat = 22.341988, lng = 91.830682, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '999ed6a8-dddb-4112-9bae-873ce5c6fe10';
-- CTG Bus Terminal (ctg_opt, move 8.7m)
UPDATE public.stops SET lat = 22.375345, lng = 91.850739, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '6f10ec74-52e7-4571-90fa-468804390664';
-- CTG C&B Rastar Matha (ctg_opt, move 15.2m)
UPDATE public.stops SET lat = 22.387373, lng = 91.860854, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'a38be9c3-499e-4318-994d-17eecdd3d40c';
-- CTG CEPZ (ctg_opt, move 9.4m)
UPDATE public.stops SET lat = 22.293245, lng = 91.781925, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '92ea70ff-9b42-4c99-a7db-1b598782bf93';
-- CTG Cement Crossing (ctg_opt, move 12.5m)
UPDATE public.stops SET lat = 22.278764, lng = 91.785466, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '80a097dd-5037-4da7-9659-dfc99890eae9';
-- CTG Chandgaon Abashik on Ctg-Cox Hwy
UPDATE public.stops SET lat = 22.376750, lng = 91.852100, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000063';
-- CTG Chandgaon on Ctg-Cox Hwy
UPDATE public.stops SET lat = 22.376750, lng = 91.852100, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266004-0000-4000-8100-000000000006';
-- CTG Chawkbazar (ctg_opt, move 7.7m)
UPDATE public.stops SET lat = 22.357241, lng = 91.837315, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '90c7257b-c24d-48ae-a22d-4abb6b4dec8e';
-- CTG Chikondandi (ctg_opt, move 9.3m)
UPDATE public.stops SET lat = 22.430312, lng = 91.819903, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000061';
-- CTG Chittagong College (ctg_opt, move 48.3m)
UPDATE public.stops SET lat = 22.353351, lng = 91.836736, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266004-0000-4000-8100-000000000009';
-- CTG Chowdhury Hat (ctg_opt, move 10.5m)
UPDATE public.stops SET lat = 22.436319, lng = 91.820219, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000062';
-- CTG Custom Mor (ctg_opt, move 14.8m)
UPDATE public.stops SET lat = 22.312130, lng = 91.799545, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '5e67a81f-49f3-43a3-b25d-62f02dc11d6c';
-- CTG Customs Bridge (ctg_opt, move 34.5m)
UPDATE public.stops SET lat = 22.312103, lng = 91.799579, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'ae2eb07c-faf0-42d3-bcf3-b583d6d9fd32';
-- CTG Dewan Hat ground Sk.Mujib Rd
UPDATE public.stops SET lat = 22.338535, lng = 91.813605, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '18e37901-8d3f-4406-a13b-098041764be1';
-- CTG Didar Market (ctg_opt, move 15.6m)
UPDATE public.stops SET lat = 22.348121, lng = 91.838245, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266004-0000-4000-8100-000000000004';
-- CTG Drydock on Airport Rd
UPDATE public.stops SET lat = 22.267428, lng = 91.815510, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '5e63386b-cac0-4ac5-8ad9-57926eafa882';
-- CTG Enayet Bazar (ctg_opt, move 11.8m)
UPDATE public.stops SET lat = 22.340810, lng = 91.829346, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'ac0330ac-8c10-4f31-8fb2-f6ee72635ba2';
-- CTG Fakir Hat Over Bridge (ctg_opt, move 25.6m)
UPDATE public.stops SET lat = 22.385314, lng = 91.762261, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'e002f75d-5222-4926-adc9-e213852ccb3a';
-- CTG Fakir Hat ground Mooring Rd
UPDATE public.stops SET lat = 22.314931, lng = 91.805237, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '1a69192a-5eba-41fb-b6e0-3d5f842e34e4';
-- CTG Foujdarhat (ctg_opt, move 21.2m)
UPDATE public.stops SET lat = 22.403097, lng = 91.756390, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '5684d13d-8fbe-4e4d-aabb-a9e976e3d25f';
-- CTG GEC More (ctg_opt, move 8.8m)
UPDATE public.stops SET lat = 22.359336, lng = 91.821936, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '51016a02-1e43-4918-9f6e-f8936ddc9938';
-- CTG Hamzarbagh (ctg_opt, move 16.6m)
UPDATE public.stops SET lat = 22.376258, lng = 91.830985, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'd92b5cf9-d067-4eef-9507-f111cd94d847';
-- CTG Ispahani Masjid on Hwy
UPDATE public.stops SET lat = 22.397386, lng = 91.879907, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'd4708555-a1e0-4fb0-b70e-d508caff0afc';
-- CTG Ispahani Mor (ctg_opt, move 13.7m)
UPDATE public.stops SET lat = 22.347285, lng = 91.819293, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9bb7a820-a051-40e0-a6ed-ddfe68adac78';
-- CTG Jamalkhan Road (ctg_opt, move 129.8m)
UPDATE public.stops SET lat = 22.345453, lng = 91.834076, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '61733781-20f8-4772-824d-2812b2b308f6';
-- CTG Kadamtali (ctg_opt, move 48.5m)
UPDATE public.stops SET lat = 22.335444, lng = 91.820902, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'ea5e4c3d-0d43-45bd-9a73-7535cd4a534d';
-- CTG Kalurghat (ctg_opt, move 34.4m)
UPDATE public.stops SET lat = 22.397474, lng = 91.885963, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'e0753707-4ff6-43cc-bf21-54d7f084e84f';
-- CTG Kalurghat Bridge (ctg_opt, move 34.4m)
UPDATE public.stops SET lat = 22.397474, lng = 91.885963, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '02110164-68c2-4a06-8db7-d4af80c28313';
-- CTG Kapasgola (ctg_opt, move 12.8m)
UPDATE public.stops SET lat = 22.359530, lng = 91.840472, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9bfd647d-0a5a-483d-b9f9-b8101878d879';
-- CTG Kaptai Rastar Matha (ctg_opt, move 12.9m)
UPDATE public.stops SET lat = 22.394539, lng = 91.868494, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '26e7bc77-79a0-4c85-8f46-b41788c8d65a';
-- CTG Karnaphuli Bridge (ctg_opt, move 28.0m)
UPDATE public.stops SET lat = 22.325295, lng = 91.853100, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '871956b5-ca6f-4239-8724-635b9fee7c49';
-- CTG Katalganj (ctg_opt, move 101.5m)
UPDATE public.stops SET lat = 22.361443, lng = 91.836509, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266004-0000-4000-8100-000000000019';
-- CTG Katgarh OSM bus stop on M A Aziz Rd
UPDATE public.stops SET lat = 22.260407, lng = 91.791174, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '0189fa3c-bfe4-4612-b9f4-e74923444009';
-- CTG Kazir Dewri (ctg_opt, move 8.7m)
UPDATE public.stops SET lat = 22.347285, lng = 91.825725, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'b15e7ff1-ab15-4dfd-8aa1-1b045069a20e';
-- CTG Kotowali Mor (ctg_opt, move 6.6m)
UPDATE public.stops SET lat = 22.333309, lng = 91.836668, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '1880fe12-ad5c-4408-88f7-f9abd479b134';
-- CTG Koylar Depo on Sea Beach Rd
UPDATE public.stops SET lat = 22.266242, lng = 91.824995, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '81e278ad-1bc9-44a1-b3b7-b01c6980d215';
-- CTG Laldighi (ctg_opt, move 40.1m)
UPDATE public.stops SET lat = 22.337740, lng = 91.838330, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '0dcc8eee-ba40-48ea-9eba-9a79a54d9590';
-- CTG Laldighir Par (ctg_opt, move 6.8m)
UPDATE public.stops SET lat = 22.338888, lng = 91.837956, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'fb095854-5432-49bb-aac5-356529b51c7c';
-- CTG Lalkhan Bazar Circle on CDA Ave
UPDATE public.stops SET lat = 22.348066, lng = 91.819751, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266004-0000-4000-8100-000000000011';
-- CTG Madarbari (ctg_opt, move 23.6m)
UPDATE public.stops SET lat = 22.329949, lng = 91.823848, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'd3f1f664-8224-4a3b-b056-4730366cf13c';
-- CTG Medical College (ctg_opt, move 165.6m)
UPDATE public.stops SET lat = 22.360112, lng = 91.828018, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'e0f16495-3639-4e97-ab2d-f44742bd942a';
-- CTG Mehedibag (ctg_opt, move 40.8m)
UPDATE public.stops SET lat = 22.354179, lng = 91.825285, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266004-0000-4000-8100-000000000020';
-- CTG Nasirabad (ctg_opt, move 236.0m)
UPDATE public.stops SET lat = 22.364046, lng = 91.825622, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000064';
-- CTG Nayabazar (CTG) (ctg_opt, move 16.8m)
UPDATE public.stops SET lat = 22.344019, lng = 91.787497, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266004-0000-4000-8100-999999999001';
-- CTG New Market(CTG) (ctg_opt, move 33.2m)
UPDATE public.stops SET lat = 22.333842, lng = 91.832569, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'a8c5fac1-c1e1-4fec-9bab-5542bab267be';
-- CTG Nimtala Bridge ground M A Aziz Rd
UPDATE public.stops SET lat = 22.311083, lng = 91.798454, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'ac6656b9-5190-4aad-bd0d-0fce26f273ff';
-- CTG Nimtala ground M A Aziz Rd
UPDATE public.stops SET lat = 22.311083, lng = 91.798454, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'f594a2bf-f03a-428d-bfa6-2532b41e9b18';
-- CTG Old Station on Station Rd
UPDATE public.stops SET lat = 22.334707, lng = 91.830350, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'd73a736c-db78-4c65-a10a-2e2de822c7bc';
-- CTG Oxygen (ctg_opt, move 18.6m)
UPDATE public.stops SET lat = 22.393579, lng = 91.821512, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '29f4aa37-bff2-46d0-8789-469eb797f85c';
-- CTG Pahartali (ctg_opt, move 18.0m)
UPDATE public.stops SET lat = 22.359644, lng = 91.791686, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266004-0000-4000-8100-000000000013';
-- CTG Panchlaish (ctg_opt, move 60.5m)
UPDATE public.stops SET lat = 22.363039, lng = 91.834579, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266004-0000-4000-8100-000000000008';
-- CTG Patenga ground Sea Beach Rd
UPDATE public.stops SET lat = 22.251579, lng = 91.790991, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000067';
-- CTG Police Lines ground Agrabad Access Rd
UPDATE public.stops SET lat = 22.329703, lng = 91.794990, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '741a0162-07af-4985-ac52-b9f3e89b73e1';
-- CTG Port Post Office (ctg_opt, move 27.5m)
UPDATE public.stops SET lat = 22.314646, lng = 91.804372, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'f665d62d-9431-41de-b073-870d7261e7fb';
-- CTG Probortok Mor (ctg_opt, move 13.5m)
UPDATE public.stops SET lat = 22.360751, lng = 91.828646, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266004-0000-4000-8100-000000000007';
-- CTG Rajakhali (ctg_opt, move 119.6m)
UPDATE public.stops SET lat = 22.337866, lng = 91.853938, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '96a135f8-2aea-457d-9cdf-ba19f6e9c5c8';
-- CTG Rajmukut (ctg_opt, move 76.9m)
UPDATE public.stops SET lat = 22.330389, lng = 91.789054, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '59d460b7-76a2-429c-b35b-63bad8f4790c';
-- CTG Ruby Gate (ctg_opt, move 18.1m)
UPDATE public.stops SET lat = 22.375172, lng = 91.813729, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'ea059c2c-04c4-4c36-9a00-d4dbdb458f3a';
-- CTG Saraipara (ctg_opt, move 233.4m)
UPDATE public.stops SET lat = 22.353601, lng = 91.784735, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266004-0000-4000-8100-000000000016';
-- CTG Sea Beach Outer Ring Rd best carriageway
UPDATE public.stops SET lat = 22.239220, lng = 91.789609, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'e9d0c81e-8927-4852-896c-68b4bd998e66';
-- CTG Shershah Colony (ctg_opt, move 59.4m)
UPDATE public.stops SET lat = 22.383832, lng = 91.814072, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '05d63c1f-abd0-4d4f-a5d2-479f37d96a43';
-- CTG Sholashahar (ctg_opt, move 22.6m)
UPDATE public.stops SET lat = 22.367053, lng = 91.824196, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'f4a298ec-53ed-42fa-ac58-00c50e1e97d6';
-- CTG Sholashahar Rail Station (ctg_opt, move 15.4m)
UPDATE public.stops SET lat = 22.367714, lng = 91.826532, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9cb2112d-4387-49aa-a495-24142ef8e099';
-- CTG Sirajuddoula Road (ctg_opt, move 22.3m)
UPDATE public.stops SET lat = 22.349731, lng = 91.838416, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '1eedf4de-8692-4ae0-8497-c9da11015bdd';
-- CTG Standard Asiatic Oil on Sea Beach Rd
UPDATE public.stops SET lat = 22.272156, lng = 91.806931, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '26211163-6376-45e8-9445-ddab1e9246c8';
-- CTG Steel Mill (ctg_opt, move 23.5m)
UPDATE public.stops SET lat = 22.270682, lng = 91.787772, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'bd6abe35-ef29-4173-a7a5-6c5b9ba296fe';
-- CTG Teribazar (ctg_opt, move 94.1m)
UPDATE public.stops SET lat = 22.339968, lng = 91.837818, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266004-0000-4000-8100-000000000005';
-- CTG Tigerpass ground OSM bus stop
UPDATE public.stops SET lat = 22.341895, lng = 91.816401, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '594d8aa6-554b-44f6-919b-68fcc4c98238';
-- CTG Tulatoli (ctg_opt, move 52.4m)
UPDATE public.stops SET lat = 22.338702, lng = 91.853465, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266004-0000-4000-8100-000000000002';
-- CTG USTC (ctg_opt, move 17.9m)
UPDATE public.stops SET lat = 22.362003, lng = 91.798126, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '0ca66dea-c96e-4698-982e-254c3358fbe4';
-- CTG Wasa More (ctg_opt, move 25.4m)
UPDATE public.stops SET lat = 22.351804, lng = 91.821923, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'fbb2d6a8-e9f5-4100-a778-bcc974d091de';
-- CTG Wireless Colony (ctg_opt, move 8.8m)
UPDATE public.stops SET lat = 22.361731, lng = 91.803561, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'a0f42b7a-7a37-4957-aee3-b852b4c35f70';
-- Dhaka Bejgaon Chowrasta (Bejgaon Bus Stop on N8; matches BRTA 25.9km within 0.1km)
UPDATE public.stops SET lat = 23.535810, lng = 90.291200, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '5fac8fcd-300e-5d72-95dd-8366ab367bcb';
-- Dhaka Jamuna Future Park (Pragati Sarani frontage; was on back street)
UPDATE public.stops SET lat = 23.813245, lng = 90.421743, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '6cafa723-ecc7-57bb-899b-4aba0c244a51';
-- Dhaka Khashiyakhali Beribadh (was NULL; Sonabaju-Kashiakhali Beribadh road snap)
UPDATE public.stops SET lat = 23.709367, lng = 90.057398, coord_source = 'interpolated', coord_confidence = 'verified' WHERE id = '1b1ad466-35df-52e2-93e9-5bd4435fb51f';
-- Dhaka Konabari (OSM 'Konabari Main Bus stop' on Dhaka-Tangail Hwy)
UPDATE public.stops SET lat = 24.011132, lng = 90.319768, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'fc23c600-3e7d-484f-b806-52aee30d9176';
-- Dhaka Kuril Bishwa Road (Pragati Sarani ground lane, away from Elevated Expressway)
UPDATE public.stops SET lat = 23.819839, lng = 90.420384, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '0f26bd2f-7db3-543c-86cb-4b25fdb47226';
-- Dhaka Mantha Hazir Mor (A-324 OSRM road-interpolated at 20.8km; was 10km north)
UPDATE public.stops SET lat = 23.741535, lng = 90.478063, coord_source = 'interpolated', coord_confidence = 'verified' WHERE id = '6efc3eb0-0080-48a2-9bee-9b8c7a1030d3';
-- Dhaka Mawa Ferry Ghat (real terminal on N8; was 20km north at Kuchiamora)
UPDATE public.stops SET lat = 23.474528, lng = 90.253808, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'a4f947cf-bcaa-5c54-a262-e4d75d23af22';
-- Dhaka Mawa Ghat (real terminal on N8; was 20km north at Kuchiamora)
UPDATE public.stops SET lat = 23.474528, lng = 90.253808, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'e9569193-e65b-5fe5-991b-f123bd184933';
-- Dhaka Nordapara Bridge (A-324 OSRM road-interpolated at 20.0km)
UPDATE public.stops SET lat = 23.747156, lng = 90.471386, coord_source = 'interpolated', coord_confidence = 'verified' WHERE id = '326a9b7f-78a6-44e2-9a87-c8125c2b4009';
-- Dhaka carriageway Bank Town (save 0.97km, move 26.8m)
UPDATE public.stops SET lat = 23.821325, lng = 90.257740, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000041';
-- Dhaka carriageway Dhanmondi 27 (save 4.22km, move 52.2m)
UPDATE public.stops SET lat = 23.754541, lng = 90.371208, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000021';
-- Dhaka carriageway Joydevpur Chowrasta (save 10.73km, move 27.9m)
UPDATE public.stops SET lat = 23.988896, lng = 90.381721, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '4d19973a-db11-4371-8d5a-ce5e5de66eca';
-- Dhaka carriageway Kamalapur Station (save 3.01km, move 76.6m)
UPDATE public.stops SET lat = 23.731577, lng = 90.425998, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'de29490b-89f3-5add-82a0-fc277966c8fd';
-- Dhaka carriageway Madanpur (save 0.88km, move 98.1m)
UPDATE public.stops SET lat = 23.691231, lng = 90.547101, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'ab70a355-b4b0-5e3a-a1b7-00cb89e20186';
-- Dhaka carriageway Malibagh (save 5.73km, move 20.0m)
UPDATE public.stops SET lat = 23.744162, lng = 90.414405, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '13635129-d903-543b-8230-2ffad4187257';
-- Dhaka carriageway Mirpur-1 (save 4.23km, move 44.8m)
UPDATE public.stops SET lat = 23.798354, lng = 90.354002, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'fb8445cc-2981-57a6-95b5-e4207686f28d';
-- Dhaka carriageway Moghbazar (save 12.81km, move 25.9m)
UPDATE public.stops SET lat = 23.746821, lng = 90.397861, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'e46050f8-7ddb-5370-a366-a6a8d84be270';
-- Dhaka carriageway Moghbazar Wireless Gate (save 8.34km, move 23.8m)
UPDATE public.stops SET lat = 23.748695, lng = 90.408343, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266004-0000-4000-8000-000000000029';
-- Dhaka carriageway Mouchak (save 5.7km, move 26.8m)
UPDATE public.stops SET lat = 23.745629, lng = 90.412178, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '57a32620-f3ab-5861-a87a-45aa54a6f494';
-- Dhaka carriageway Nandan Park (save 29.57km, move 28.8m)
UPDATE public.stops SET lat = 24.031285, lng = 90.241612, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'dc144740-a197-5818-8f5a-388db5338789';
-- Dhaka carriageway Purobi (save 4.75km, move 24.9m)
UPDATE public.stops SET lat = 23.819081, lng = 90.365476, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'cbeb72ee-21d8-5ac9-a5c5-3ec89d136217';
-- Dhaka carriageway Sayedabad (save 7.47km, move 27.0m)
UPDATE public.stops SET lat = 23.715308, lng = 90.429153, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'c5f39adf-fccf-500b-a938-4e6ce4f3f6c3';
-- Dhaka carriageway Shyamoli Ring Road (save 3.36km, move 30.5m)
UPDATE public.stops SET lat = 23.775018, lng = 90.365615, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '0031847d-7360-525a-8352-393e83bcce4e';
-- Dhaka ground snap Ashulia (off Ashulia Highway -> Ashulia Highway)
UPDATE public.stops SET lat = 23.894491, lng = 90.348606, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'ba7ffdae-6c8f-5019-a7e5-52f2ba0310a7';
-- Dhaka ground snap Bangabazar (off S. Kamruzzaman Sharani -> Nazimuddin Road)
UPDATE public.stops SET lat = 23.723271, lng = 90.405739, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000056';
-- Dhaka ground snap Chairman Bari (off motorway_link -> New Airport Road)
UPDATE public.stops SET lat = 23.788798, lng = 90.400100, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000017';
-- Dhaka ground snap Dholaipar (off Dhaka-Mawa Expressway -> trunk)
UPDATE public.stops SET lat = 23.702787, lng = 90.435141, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266004-0000-4000-8000-000000000017';
-- Dhaka ground snap Haji Para (off DIT Road -> DIT Road)
UPDATE public.stops SET lat = 23.752249, lng = 90.414281, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000028';
-- Dhaka ground snap Hossain Market (off Dhaka-Mymensingh Highway -> Dhaka-Mymensingh Highway)
UPDATE public.stops SET lat = 23.913315, lng = 90.396019, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266001-0000-4000-8000-000000000003';
-- Dhaka ground snap Jatrabari (off Dhaka-Mawa Expressway -> Shahid Faruk Road)
UPDATE public.stops SET lat = 23.709989, lng = 90.434261, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'eef34ab8-3efa-54c7-9b46-05ba31cca04f';
-- Dhaka ground snap Kanchpur (off Dhaka–Cumilla Highway -> Dhaka-Sylhet Highway)
UPDATE public.stops SET lat = 23.705866, lng = 90.521578, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'b0887fdc-761a-5a7f-b811-07668451b66b';
-- Dhaka ground snap Khilgaon Flyover (off Khilgaon Flyover -> Atish Depankar Road)
UPDATE public.stops SET lat = 23.742237, lng = 90.426826, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9edb3a0b-aa74-59ed-88ab-5b0e7c835918';
-- Dhaka ground snap Khilgaon Railgate (off Khilgaon Flyover -> primary)
UPDATE public.stops SET lat = 23.743796, lng = 90.426562, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'f88a118d-be22-4025-a8e1-ddc24e8f0c24';
-- Dhaka ground snap Konapara (off Dhaka - Demra Highway -> primary_link)
UPDATE public.stops SET lat = 23.716887, lng = 90.469502, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266004-0000-4000-8000-000000000044';
-- Dhaka ground snap Malibagh Railgate (off Moghbazar-Mouchak Flyover -> DIT Road)
UPDATE public.stops SET lat = 23.749723, lng = 90.412568, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000027';
-- Dhaka ground snap Mayor Mohammad Hanif Flyover (off Jatrabari-Gulistan Flyover -> primary)
UPDATE public.stops SET lat = 23.716153, lng = 90.421737, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'c6c3c547-3dcd-5053-9f26-354f1afbfdc4';
-- Dhaka ground snap Mill Gate (off Dhaka-Mymensingh Highway -> Dhaka-Mymensingh Highway)
UPDATE public.stops SET lat = 23.896119, lng = 90.399586, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000005';
-- Dhaka ground snap Mouchak (Flyover) (off Moghbazar-Mouchak Flyover -> DIT Road)
UPDATE public.stops SET lat = 23.753348, lng = 90.414920, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'f8381118-407c-59e8-99f9-e273455e384b';
-- Dhaka ground snap Rampura (Banasree) (off Banasree-Hatirjheel U Loop -> Banasree-Hatirjheel U Loop)
UPDATE public.stops SET lat = 23.767789, lng = 90.423028, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '522311b6-c405-526e-b00b-bff207ddd8b6';
-- Dhaka ground snap Rayerbag (off তিতাস গ্যাস রোড -> Dhaka–Cumilla Highway)
UPDATE public.stops SET lat = 23.699432, lng = 90.457021, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '680d3044-4d25-597c-ad34-e6afac79a184';
-- Dhaka ground snap Staff Road (off trunk_link -> secondary)
UPDATE public.stops SET lat = 23.811691, lng = 90.403753, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'ff03fe3a-79b5-52f8-b40e-c2a991aa52e7';
-- Dhaka ground snap Tongi (off Dhaka-Mymensingh Highway -> Dhaka-Mymensingh Highway)
UPDATE public.stops SET lat = 23.891833, lng = 90.402062, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '2736db3f-762b-5917-a834-449e5642107e';
-- Dhaka off-road Abdullahpur (South Keraniganj) (51.1m -> tertiary '')
UPDATE public.stops SET lat = 23.660947, lng = 90.362166, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266002-0000-4000-8000-000000000001';
-- Dhaka off-road Ahadbox (20.5m -> primary 'Shaheed Abrar Fahad Avenue')
UPDATE public.stops SET lat = 23.723427, lng = 90.411971, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'b3238255-2c7d-501d-aeda-6b8274b2a98e';
-- Dhaka off-road Arambagh (137.8m -> primary 'Inner Circular Road')
UPDATE public.stops SET lat = 23.731381, lng = 90.420942, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'b2336a96-d875-51b7-a288-e97a68c926fb';
-- Dhaka off-road Asad Avenue (69.0m -> trunk 'Mirpur Road')
UPDATE public.stops SET lat = 23.761074, lng = 90.372416, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '28ecb92e-fa71-5c65-9995-fc68330fafd0';
-- Dhaka off-road BUET (90.7m -> secondary 'Zahir Raihan Road')
UPDATE public.stops SET lat = 23.725971, lng = 90.391489, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'ff7f8aaf-fac1-50cc-be49-86709ddb3792';
-- Dhaka off-road BUP (66.1m -> tertiary 'Begum Rokeya Sharani')
UPDATE public.stops SET lat = 23.840523, lng = 90.358116, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266004-0000-4000-8000-000000000020';
-- Dhaka off-road Badda (59.6m -> primary 'Bir Uttam Rafiqul Islam Ave')
UPDATE public.stops SET lat = 23.780835, lng = 90.425687, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '723b2177-3aae-5d8f-9912-a098b949cf00';
-- Dhaka off-road Bailey Road (51.3m -> primary 'Sahid Capten Munsur Ali Avenue')
UPDATE public.stops SET lat = 23.743259, lng = 90.405762, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266004-0000-4000-8000-000000000047';
-- Dhaka off-road Balughat (122.5m -> tertiary '')
UPDATE public.stops SET lat = 23.829633, lng = 90.391167, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '15e9d92d-d576-5cc8-9862-875d0296e44a';
-- Dhaka off-road Banasree (72.6m -> tertiary 'Avenue 03')
UPDATE public.stops SET lat = 23.761820, lng = 90.430568, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'deaddf97-cf4c-5100-a36b-dbd0c6ee4cf7';
-- Dhaka off-road Banasree (Meradia) (115.3m -> tertiary 'Avenue 03')
UPDATE public.stops SET lat = 23.758495, lng = 90.428634, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '3b42ba77-c850-5ad8-bc1b-2a75c940b3f5';
-- Dhaka off-road Bangabandhu College (23.3m -> secondary 'Ceramic Avenue')
UPDATE public.stops SET lat = 23.830025, lng = 90.375327, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'fb18e824-2f26-5ca9-9862-dbba6ae4c998';
-- Dhaka off-road Bangladesh Bank (89.2m -> tertiary 'Kamalapur Box Culvert Road')
UPDATE public.stops SET lat = 23.726158, lng = 90.423664, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'ab53d85f-209e-557b-88d0-cc1a9c775f03';
-- Dhaka off-road Basabo (150.3m -> primary 'Autish Dipankar Road')
UPDATE public.stops SET lat = 23.738253, lng = 90.428479, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '121a485d-5833-51c2-b9fe-ef58c94049da';
-- Dhaka off-road Basan (39.8m -> trunk 'Dhaka - Tangail Highway')
UPDATE public.stops SET lat = 23.989247, lng = 90.365381, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266004-0000-4000-8000-000000000041';
-- Dhaka off-road Bhashantek (46.2m -> tertiary 'Dewanpara Road')
UPDATE public.stops SET lat = 23.813542, lng = 90.390599, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'bb785096-f9fd-5a80-98bf-0e1fd0b0b615';
-- Dhaka off-road Borpa (97.1m -> tertiary '')
UPDATE public.stops SET lat = 23.746615, lng = 90.545310, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'e6f28fec-1ec7-52ec-898d-f2e994b56cfa';
-- Dhaka off-road Cantonment Signal Gate (46.8m -> tertiary '')
UPDATE public.stops SET lat = 23.820446, lng = 90.399819, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '83a8f577-8c4a-56c5-8390-6644c30965c4';
-- Dhaka off-road Chankharpul (39.4m -> tertiary 'Hussaini Dalan Road')
UPDATE public.stops SET lat = 23.723494, lng = 90.399609, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '440a46d9-3667-59d8-a78a-ea122693725c';
-- Dhaka off-road Chiriakhana (Mirpur) (126.3m -> secondary 'Zoo Road')
UPDATE public.stops SET lat = 23.811747, lng = 90.348174, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'b11aeb69-a94e-5940-93ed-5c7c429cacce';
-- Dhaka off-road Dayaganj Road (60.1m -> primary 'Doyagonj Road')
UPDATE public.stops SET lat = 23.710767, lng = 90.423789, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '1e7f9a84-0755-53cf-8ef5-a28140944b75';
-- Dhaka off-road Dhaka College (286.4m -> trunk 'Mirpur Road')
UPDATE public.stops SET lat = 23.735485, lng = 90.384176, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9214094a-c772-5611-a76d-15d663b68560';
-- Dhaka off-road Dhakeshwari Temple (67.7m -> secondary 'Polashi Road')
UPDATE public.stops SET lat = 23.722704, lng = 90.388735, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '750fb94f-a328-5100-a696-e27dd55306a8';
-- Dhaka off-road Dhanmondi-15 (119.1m -> tertiary 'Sher-E-Bangla Main Road')
UPDATE public.stops SET lat = 23.743468, lng = 90.366417, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '4a034a8d-f135-56f0-b2cc-618a0b93c0fc';
-- Dhaka off-road Dhopkhola (249.1m -> secondary 'K. B. Road')
UPDATE public.stops SET lat = 23.704208, lng = 90.419157, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'fe53a6d3-e999-5834-84ac-e81bd5b93340';
-- Dhaka off-road Diabari (Beribadh) (80.1m -> trunk '')
UPDATE public.stops SET lat = 23.882714, lng = 90.360444, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '05c4e71a-1986-56a6-9b31-31e8ce95e99b';
-- Dhaka off-road Diabari (Uttara) (45.3m -> tertiary 'Avenue 9')
UPDATE public.stops SET lat = 23.868102, lng = 90.366405, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'a6c4e71a-1986-56a6-9b31-31e8ce95e99b';
-- Dhaka off-road Eastern Housing (246.2m -> tertiary '')
UPDATE public.stops SET lat = 23.829891, lng = 90.353186, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'a397ca4b-db94-59cd-b9ca-9bbad40fb72d';
-- Dhaka off-road Fakirapool (159.0m -> primary 'Fakirapool Road')
UPDATE public.stops SET lat = 23.733225, lng = 90.415688, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '6faf71fc-c2a3-52bc-9673-a0a68cfdb4a2';
-- Dhaka off-road Fantasy Kingdom (335.3m -> trunk 'Ashulia Highway')
UPDATE public.stops SET lat = 23.936915, lng = 90.291496, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '57069e53-d12e-515c-a91c-c7d965e52c9d';
-- Dhaka off-road GPO (123.2m -> trunk 'Sayed Nazrul Islam Sharani')
UPDATE public.stops SET lat = 23.728752, lng = 90.410423, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '3cffe4a6-a912-50a3-a3a3-d4ad16970d63';
-- Dhaka off-road Ghatarchar (150.2m -> tertiary 'Shaheed Buddhijibi Bridge Aproach Road')
UPDATE public.stops SET lat = 23.733845, lng = 90.336114, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '62b0f723-989d-5391-816a-e0d631450b93';
-- Dhaka off-road Jagannath University (91.3m -> secondary 'Chitta Ranjan Avenue')
UPDATE public.stops SET lat = 23.708523, lng = 90.411759, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '09ce1e17-4f1c-56b7-95b7-85e84b519585';
-- Dhaka off-road Jalkuri (25.5m -> tertiary '')
UPDATE public.stops SET lat = 23.661384, lng = 90.498901, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000038';
-- Dhaka off-road Jamgora (130.8m -> trunk 'Ashulia Highway')
UPDATE public.stops SET lat = 23.937134, lng = 90.288484, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000052';
-- Dhaka off-road Japan Garden City (103.3m -> secondary 'Ring Road')
UPDATE public.stops SET lat = 23.764726, lng = 90.358655, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '3c462319-3cb6-5f25-a27e-8a5da34f094d';
-- Dhaka off-road Jigatola (268.0m -> secondary 'Satmasjid Road')
UPDATE public.stops SET lat = 23.741249, lng = 90.374439, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '13f99a51-ebe4-5efb-a8b1-8a019576b9bd';
-- Dhaka off-road Jinjira (98.2m -> trunk 'Babu Bazar Bridge(Buriganga 2nd Bridge)')
UPDATE public.stops SET lat = 23.706257, lng = 90.399887, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '6160f614-c9be-5db5-a7c3-ef8063e34c40';
-- Dhaka off-road Jirabo (49.5m -> trunk 'Ashulia Highway')
UPDATE public.stops SET lat = 23.912934, lng = 90.319124, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'b538ead8-1702-5ffe-a388-024d16829901';
-- Dhaka off-road Jurain (137.4m -> trunk '')
UPDATE public.stops SET lat = 23.695715, lng = 90.435570, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'cf3ab1ea-24af-5000-8139-30174197614c';
-- Dhaka off-road Kadamtali (392.1m -> trunk 'Babu Bazar Bridge(Buriganga 2nd Bridge)')
UPDATE public.stops SET lat = 23.698749, lng = 90.398040, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'a9752d4b-5ef8-5d5b-814e-ba04aaf30be5';
-- Dhaka off-road Kadda (97.6m -> trunk_link '')
UPDATE public.stops SET lat = 23.995991, lng = 90.348095, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000008';
-- Dhaka off-road Kalapani (97.0m -> primary 'Link Road 9')
UPDATE public.stops SET lat = 23.835794, lng = 90.376550, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'cabec7c2-8fc5-5d90-a4f2-89463cc34b92';
-- Dhaka off-road Kamalapur (Pirjangi Mazar) (124.4m -> tertiary 'Colony Bazar Road')
UPDATE public.stops SET lat = 23.733187, lng = 90.422291, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '1d939cfe-91ce-5577-93be-86dc17431880';
-- Dhaka off-road Kashimpur (296.0m -> tertiary '')
UPDATE public.stops SET lat = 23.986612, lng = 90.316694, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'bbf958a9-dad2-5e1e-a809-4a43b6285c74';
-- Dhaka off-road Keraniganj (267.6m -> trunk '')
UPDATE public.stops SET lat = 23.702937, lng = 90.397818, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '87364a19-600a-5359-b745-8b5ec4eacbaf';
-- Dhaka off-road Kharshur (34.9m -> primary '')
UPDATE public.stops SET lat = 23.638010, lng = 90.250323, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '8abba780-0612-5666-8d24-4345af829353';
-- Dhaka off-road Khejur Bagan (23.0m -> primary 'Begum Rokeya Sharani')
UPDATE public.stops SET lat = 23.759979, lng = 90.383708, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '76026a4d-eadb-4b8c-8e2c-4c09a549aab3';
-- Dhaka off-road Khilgaon Khidmah Hospital (25.5m -> tertiary 'Shahid Baki Sarak')
UPDATE public.stops SET lat = 23.752183, lng = 90.421073, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '4ed5d6dd-50d1-4b49-adc6-dbfc04f18ff7';
-- Dhaka off-road Khilgaon Taltola (28.6m -> tertiary 'Shahid Baki Sarak')
UPDATE public.stops SET lat = 23.750735, lng = 90.424733, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'fa5a9adb-1d30-452c-80f1-369d1a0fc0da';
-- Dhaka off-road Kochukhet (109.1m -> primary 'Mirpur Road No.14')
UPDATE public.stops SET lat = 23.795679, lng = 90.387740, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9e1a5dbb-929f-5699-875e-b3b3a97010cd';
-- Dhaka off-road Konakhola (59.1m -> primary 'Zinzira - Ramerkanda Road')
UPDATE public.stops SET lat = 23.698030, lng = 90.345396, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'bde8460f-f932-580c-ab53-909cc0260bec';
-- Dhaka off-road Kurmitola General Hospital (264.1m -> trunk 'New Airport Road')
UPDATE public.stops SET lat = 23.816909, lng = 90.409982, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '95b6bc2a-538a-576f-8786-b9c088481300';
-- Dhaka off-road Malibagh Chowdhury Para (266.1m -> tertiary 'Shahid Baki Sarak')
UPDATE public.stops SET lat = 23.750637, lng = 90.424994, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'dc20334c-2957-5891-9289-0b9a899c9e64';
-- Dhaka off-road Manik Nagar (270.8m -> primary 'Atish Dipankar Road')
UPDATE public.stops SET lat = 23.722852, lng = 90.428825, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'e6539674-7f26-5f47-b36a-f0cd7809781b';
-- Dhaka off-road Md. Zillur Rahman Flyover (98.3m -> secondary 'Kurmitola Road')
UPDATE public.stops SET lat = 23.819821, lng = 90.400110, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9bcbe97c-548d-5263-85a8-51910a523389';
-- Dhaka off-road Meghna Ghat (317.3m -> trunk 'Dhaka–Cumilla Highway')
UPDATE public.stops SET lat = 23.601658, lng = 90.616222, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '443149d6-911f-512e-99f0-237bce7a1653';
-- Dhaka off-road Middle Badda (45.0m -> primary 'Bir Uttam Rafiqul Islam Ave')
UPDATE public.stops SET lat = 23.780852, lng = 90.425688, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '5c1a4ceb-a162-568b-b83c-bfa57f9294e0';
-- Dhaka off-road Mirpur DOHS (96.1m -> tertiary '')
UPDATE public.stops SET lat = 23.836954, lng = 90.359603, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'baf44a1b-5ae1-5e84-a743-b61ad227c39b';
-- Dhaka off-road Mirpur Mazar Road (90.5m -> tertiary 'Gudaraghat Road')
UPDATE public.stops SET lat = 23.799015, lng = 90.351465, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '3352a096-14a9-51e5-9427-76ba0a97de08';
-- Dhaka off-road Mirpur Rupnagar (28.1m -> tertiary 'Rupnagar Road')
UPDATE public.stops SET lat = 23.827163, lng = 90.356935, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'f084da31-3d07-58bf-ac90-22b242f68542';
-- Dhaka off-road Mirpur-13 (201.6m -> primary 'Mirpur Road-13')
UPDATE public.stops SET lat = 23.804998, lng = 90.376397, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000016';
-- Dhaka off-road Mirpur-14 (43.6m -> primary 'Mirpur 14 Rd')
UPDATE public.stops SET lat = 23.799159, lng = 90.385139, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'da690dbe-a671-5eb3-8b4a-06516750ff80';
-- Dhaka off-road Mohammadpur Shia Mosque (259.2m -> secondary 'Asad Avenue')
UPDATE public.stops SET lat = 23.758594, lng = 90.363969, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'af8ed44a-cc5b-5da3-8c63-b0cc13c9e772';
-- Dhaka off-road Mouchak (Kaliakoir) (51.7m -> trunk 'Dhaka - Tangail Highway')
UPDATE public.stops SET lat = 24.019468, lng = 90.299648, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000010';
-- Dhaka off-road Mugda (140.3m -> primary 'Autish Dipankar Road')
UPDATE public.stops SET lat = 23.731914, lng = 90.428543, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'b4756cf2-a8bb-56ff-bcf7-0b1e53aaa868';
-- Dhaka off-road Narayanganj (122.8m -> tertiary 'Isha Kha Road')
UPDATE public.stops SET lat = 23.616678, lng = 90.504426, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'a958e132-2414-4fbf-b5eb-692becf3d5c6';
-- Dhaka off-road Narsinghapur (20.1m -> trunk 'Ashulia Highway')
UPDATE public.stops SET lat = 23.931484, lng = 90.307863, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '1c48b80f-bcf3-50c0-a981-5158ae33f4e5';
-- Dhaka off-road Notre Dame College (45.1m -> primary 'Inner Circular Road')
UPDATE public.stops SET lat = 23.730515, lng = 90.421393, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '5b9adb8d-a719-57df-a414-7264a18fedaa';
-- Dhaka off-road Notun Bazar (48.2m -> primary 'Pragati Sarani')
UPDATE public.stops SET lat = 23.798429, lng = 90.423450, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'aad78931-d03c-502f-951b-3cfaceb8575f';
-- Dhaka off-road Pagla (298.3m -> tertiary '')
UPDATE public.stops SET lat = 23.670582, lng = 90.455680, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000059';
-- Dhaka off-road Panthapath (44.1m -> secondary 'Green Road')
UPDATE public.stops SET lat = 23.750590, lng = 90.386888, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266002-0000-4000-8000-000000000005';
-- Dhaka off-road Pirjangi Mazar (124.4m -> tertiary 'Colony Bazar Road')
UPDATE public.stops SET lat = 23.733187, lng = 90.422291, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '0a3deb4e-de29-59b2-88b4-0da7793e9081';
-- Dhaka off-road Postogola (72.3m -> secondary 'Haricharan Ray Road')
UPDATE public.stops SET lat = 23.692066, lng = 90.429443, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'fb033e7a-7524-5ffb-9a67-792c354a4cbf';
-- Dhaka off-road Priyangon Gate (47.0m -> secondary 'Zoo Road')
UPDATE public.stops SET lat = 23.805337, lng = 90.351776, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '27a1e129-aa39-527e-b921-3fd66c59955c';
-- Dhaka off-road Proshika Mor (117.7m -> tertiary 'Milk Vita Road')
UPDATE public.stops SET lat = 23.807308, lng = 90.361835, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'f534dd69-960e-52b2-a53a-a2f51e79c2e7';
-- Dhaka off-road Rainbow (89.5m -> primary 'Kawran Bazar FDC Road')
UPDATE public.stops SET lat = 23.750434, lng = 90.395003, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '2ada8052-83d8-5863-8257-1c126e563131';
-- Dhaka off-road Rampura Bazar (88.2m -> primary 'DIT Road, Rampura')
UPDATE public.stops SET lat = 23.766086, lng = 90.422167, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000029';
-- Dhaka off-road Ruhitpur (29.7m -> primary 'Zinzira - Ramerkanda Road')
UPDATE public.stops SET lat = 23.685772, lng = 90.307961, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'd683f872-e4a6-529d-af62-ebdb9a72a991';
-- Dhaka off-road Russel Square (184.3m -> secondary 'Panthapath')
UPDATE public.stops SET lat = 23.752189, lng = 90.380295, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'da1c662f-4112-558c-a632-b2e073c15a39';
-- Dhaka off-road Salna (60.5m -> trunk 'Dhaka-Mymensingh Hwy')
UPDATE public.stops SET lat = 24.025918, lng = 90.385259, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000011';
-- Dhaka off-road Shialbari (58.8m -> tertiary 'Rupnagar Road')
UPDATE public.stops SET lat = 23.809484, lng = 90.357464, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'a8643f86-773f-556e-9ab1-f2e2b9dac6d0';
-- Dhaka off-road Shyampur (187.7m -> secondary 'Gendaria Notun Rasta')
UPDATE public.stops SET lat = 23.687246, lng = 90.440528, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000058';
-- Dhaka off-road Sonargaon (72.8m -> primary_link '')
UPDATE public.stops SET lat = 23.750203, lng = 90.394679, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'd02c3ac8-cdcb-5e59-a7a5-4239ed7b7b88';
-- Dhaka off-road Stadium (46.7m -> primary 'DIT Avenue')
UPDATE public.stops SET lat = 23.727965, lng = 90.415088, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'd28b08d2-41ce-5d87-b65e-08a41e06e233';
-- Dhaka off-road Sultana Kamal Bridge (249.2m -> primary '')
UPDATE public.stops SET lat = 23.721800, lng = 90.498628, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'b4004dce-abbf-557b-80b7-cb6f412266f6';
-- Dhaka off-road Tarabo Bishwa Road (379.7m -> primary '')
UPDATE public.stops SET lat = 23.722005, lng = 90.505239, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '2ad55bd3-b008-5030-84ff-6c8cec528c67';
-- Dhaka off-road Teknagpara (203.2m -> trunk 'Dhaka-Mymensingh Hwy')
UPDATE public.stops SET lat = 24.008140, lng = 90.383667, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266004-0000-4000-8000-000000000042';
-- Dhaka off-road Titumir College (35.5m -> primary 'Bir Uttam A. K. Khandakar Road')
UPDATE public.stops SET lat = 23.780738, lng = 90.403980, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'a21b816b-003c-5151-a224-028583d4f498';
-- Dhaka off-road UBL (92.0m -> primary 'Shaheed Abrar Fahad Avenue')
UPDATE public.stops SET lat = 23.727656, lng = 90.412004, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'eaf2c5cd-b2ce-5469-8103-95aed74c3f69';
-- Dhaka off-road Unique (24.7m -> trunk 'Ashulia Highway')
UPDATE public.stops SET lat = 23.920203, lng = 90.311372, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000053';
-- Dhaka off-road Urojahaj Crossing (169.2m -> primary '')
UPDATE public.stops SET lat = 23.764696, lng = 90.378818, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '8b198e2e-1879-59d9-98e2-cd6f828784ee';
-- Dhaka off-road Uttara (Raniganj) (203.9m -> secondary 'Sonargaon Janapath')
UPDATE public.stops SET lat = 23.874459, lng = 90.394755, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'b3b297ab-e71f-5b04-b244-532ff40644fa';
-- Dhaka off-road Uttara Sector 12 (195.7m -> tertiary 'Road 6C')
UPDATE public.stops SET lat = 23.871626, lng = 90.379671, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266004-0000-4000-8000-000000000040';
-- Dhaka off-road Washpur (159.8m -> tertiary '')
UPDATE public.stops SET lat = 23.738719, lng = 90.344600, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266004-0000-4000-8000-000000000043';

-- ============================================================
-- 4b. ROUND 2 SURGICAL CARRIAGEWAY POLISH (11 CTG + 3 DHAKA)
-- Verified against Overpass terminal ways & OSRM multi-route carriageways
-- ============================================================
-- CTG Badamtali (Sk. Mujib Rd carriageway; eliminates 23.7km Badamtali->Agrabad spike on Routes 05/06/07/10)
UPDATE public.stops SET lat = 22.327200, lng = 91.812414, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '02125479-892d-49a0-b389-43b5f6c401f5';
-- CTG Airport(CTG) (Chittagong International Airport Terminal entrance road, OSM way 48244097; eliminates 244m terminal gap)
UPDATE public.stops SET lat = 22.246504, lng = 91.815301, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '838fc47a-5c1c-471f-bb95-b11a60d65288';
-- CTG Drydock (Sea Beach Rd ground snap; eliminates 30.2m off-road gap)
UPDATE public.stops SET lat = 22.267600, lng = 91.815738, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '5e63386b-cac0-4ac5-8ad9-57926eafa882';
-- CTG Bhatiari (Dhaka-Ctg Hwy carriageway; eliminates 24.7-30.0m terminal gap on Routes 04/07/11)
UPDATE public.stops SET lat = 22.424209, lng = 91.746122, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '244855d5-84ed-4af6-9fec-dec7f15ba2f6';
-- CTG Tigerpass (opposite carriageway; -15.80 km across 5 routes)
UPDATE public.stops SET lat = 22.341873, lng = 91.815948, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '594d8aa6-554b-44f6-919b-68fcc4c98238';
-- CTG Patenga (opposite carriageway; -14.90 km across 3 routes)
UPDATE public.stops SET lat = 22.251547, lng = 91.790763, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000067';
-- CTG Katgarh (opposite carriageway; -6.04 km across 3 routes)
UPDATE public.stops SET lat = 22.260337, lng = 91.791537, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '0189fa3c-bfe4-4612-b9f4-e74923444009';
-- CTG Bondortila (opposite carriageway; -5.17 km across 4 routes)
UPDATE public.stops SET lat = 22.286580, lng = 91.784251, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '54ec8dce-7cf7-4ee0-b261-1302bdd93f38';
-- CTG Nimtala Bridge (opposite carriageway; -3.36 km across 2 routes)
UPDATE public.stops SET lat = 22.311151, lng = 91.798614, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'ac6656b9-5190-4aad-bd0d-0fce26f273ff';
-- CTG Nimtala (opposite carriageway; -1.68 km)
UPDATE public.stops SET lat = 22.311151, lng = 91.798614, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'f594a2bf-f03a-428d-bfa6-2532b41e9b18';
-- CTG Choumuhani (opposite carriageway; -2.29 km across 3 routes)
UPDATE public.stops SET lat = 22.333303, lng = 91.813083, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '7641b266-7ff9-4b87-8236-064bce9124f5';
-- Dhaka Hossain Market (Dhaka-Mymensingh Hwy west carriageway; -24.42 km across 9 routes)
UPDATE public.stops SET lat = 23.913237, lng = 90.395811, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266001-0000-4000-8000-000000000003';
-- Dhaka Tongi (Dhaka-Mymensingh Hwy west carriageway; -10.42 km across 11 routes)
UPDATE public.stops SET lat = 23.891873, lng = 90.401797, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '2736db3f-762b-5917-a834-449e5642107e';
-- Dhaka Mill Gate (Dhaka-Mymensingh Hwy west carriageway; -9.25 km across 9 routes)
UPDATE public.stops SET lat = 23.896036, lng = 90.399428, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9a266003-0000-4000-8000-000000000005';

-- ============================================================
-- 5. PRE-PUSH INTEGRITY, MONOTONICITY & RURAL SNAP FIXES
-- ============================================================
-- 5a. A-431 total_distance_km after deactivating erroneous Mohammadpur 'Beribadh' (53.8 -> 53.2)
UPDATE public.routes SET total_distance_km = 53.2 WHERE id = 'bf96a9e8-f37e-5706-ab73-7b426717cf84';

-- 5b. Snap 7 rural Nawabganj/Dohar stops (A-249, A-431) cleanly onto mapped OSM road centerlines
-- Agla Bazar (765.4m -> 0.0m; identical 7.03 + 2.91 km Kharshur->Agla->Tikarpur road distance)
UPDATE public.stops SET lat = 23.654634, lng = 90.225758, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'a83fdf0c-21e2-530b-886d-442a4d99d2d1';
-- Komarganj (124.1m -> 0.0m)
UPDATE public.stops SET lat = 23.652284, lng = 90.186965, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '819f624d-e2e5-596b-a268-ac9d8f178057';
-- Boxnagar (55.3m -> 0.0m)
UPDATE public.stops SET lat = 23.643812, lng = 90.176199, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'c3c23cc6-6f07-54c9-810b-f9416f29a9df';
-- Bagmara (50.9m -> 0.0m)
UPDATE public.stops SET lat = 23.652885, lng = 90.164844, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '74436481-f764-5b87-a629-161c231b0a97';
-- Shurganj (48.8m -> 0.0m)
UPDATE public.stops SET lat = 23.661179, lng = 90.143505, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '0eecfeb6-649b-5180-a891-a37aae175239';
-- Baruakhali (43.4m -> 0.0m)
UPDATE public.stops SET lat = 23.671650, lng = 90.076291, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'bd51848b-1818-515a-8b42-58f1ead6a3f1';
-- Bandura (42.6m -> 0.0m)
UPDATE public.stops SET lat = 23.659264, lng = 90.110497, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '9e0e0f19-671d-5798-b363-7db5f98566e1';

-- 5c. Fix swapped/non-monotonic cumulative_distance_km on CTG METRO (zero official fares touched)
-- Route 03: keep Enayet Bazar (0.75) -> Kotowali Mor (0.85) -> Buddhist Temple (1.0) monotonic
UPDATE public.route_stops SET cumulative_distance_km = 0.85 WHERE id = '59a288f1-78ef-4907-b186-6fee6e26a2e7';
-- Route 05: Fakir Hat (5.6) -> Customs Bridge (6.45) -> Nimtala Bridge (6.6) -> Saltgola (7.6)
UPDATE public.route_stops SET cumulative_distance_km = 6.45 WHERE id = 'a0068f7f-4198-4eb3-ab28-6d57eede8ada';
-- Route 06: Fakir Hat (6.6) -> Customs Bridge (7.45) -> Nimtala Bridge (7.6) -> Saltgola (8.6)
UPDATE public.route_stops SET cumulative_distance_km = 7.45 WHERE id = 'a4351022-d102-481f-8b44-2b4b0cc6483d';
-- Route 07: swap Badamtali (3.85) & Agrabad (4.1)
UPDATE public.route_stops SET cumulative_distance_km = 3.85 WHERE id = '52ff355c-808b-47f6-a48e-41c7d7a2b879';
UPDATE public.route_stops SET cumulative_distance_km = 4.10 WHERE id = '253d7144-00ae-48dd-acef-94ab69e311df';
-- Route 11: Boro Pol (10.0) -> Custom Mor (12.0) -> Nimtala (12.15) -> Saltgola (14.0)
UPDATE public.route_stops SET cumulative_distance_km = 12.00 WHERE id = '963c6ff8-d060-4bb7-8327-95ff3b62a3c8';
UPDATE public.route_stops SET cumulative_distance_km = 12.15 WHERE id = '67def158-6efd-4529-a2ed-9d52662eaa5f';

-- 5d. Fix swapped/non-monotonic cumulative_distance_km on DHAKA METRO (zero official fares touched)
-- A-249: Agla Bazar (28.0) -> Tikarpur (29.2); Majhir Kanda (36.8) -> Shurganj (38.6) proportional between Nawabganj (36.1) & Bandura (42.0)
UPDATE public.route_stops SET cumulative_distance_km = 28.00 WHERE id = 'a5b5ef60-a616-4a96-ae14-ad47db522eb9';
UPDATE public.route_stops SET cumulative_distance_km = 29.20 WHERE id = '974bfccf-d714-480d-bdd5-9a8b03489c17';
UPDATE public.route_stops SET cumulative_distance_km = 36.80 WHERE id = 'a691356b-f18b-491c-b1f7-28f05887225c';
UPDATE public.route_stops SET cumulative_distance_km = 38.60 WHERE id = '392ba12e-cba2-4d67-9206-380b49f462bc';
-- A-161: Nilkhet (10.9) -> Azimpur (11.9)
UPDATE public.route_stops SET cumulative_distance_km = 10.90 WHERE id = 'f237938b-917f-4e3a-b7b7-d77e897f5740';
UPDATE public.route_stops SET cumulative_distance_km = 11.90 WHERE id = 'd0eb83b2-8ae6-43c5-80ca-1518431072a0';
-- A-166: Nadda (13.0) -> Bashundhara (13.6)
UPDATE public.route_stops SET cumulative_distance_km = 13.00 WHERE id = 'd8d11e25-4bca-4fdf-9e18-becbc597c65d';
UPDATE public.route_stops SET cumulative_distance_km = 13.60 WHERE id = 'ab100073-4b91-4adc-93ea-b10329103167';
-- A-173: Mouchak (6.2) -> Malibagh (6.6)
UPDATE public.route_stops SET cumulative_distance_km = 6.20 WHERE id = 'd9240be9-81d4-4c56-9feb-aef647ceee5b';
UPDATE public.route_stops SET cumulative_distance_km = 6.60 WHERE id = '5754f188-0d2f-49e2-a1ad-f3efc9525479';
-- A-278: Banani (7.2) -> Sainik Club (8.0)
UPDATE public.route_stops SET cumulative_distance_km = 7.20 WHERE id = '41a80568-7aa3-4ad5-8e6a-b2e4b8428ec9';
UPDATE public.route_stops SET cumulative_distance_km = 8.00 WHERE id = '163fb08d-fad2-4275-95b4-16cdd0f70572';
-- A-441: unofficial tail stops proportional by OSRM road distance between official Link Road (63.07) & Chashara (65.40)
UPDATE public.route_stops SET cumulative_distance_km = 64.19 WHERE id = '20cc6518-1db4-4d7b-828d-ddbb07623c24';
UPDATE public.route_stops SET cumulative_distance_km = 64.92 WHERE id = '17bd4ed2-acf3-48ee-b21c-a352e35432bd';
UPDATE public.route_stops SET cumulative_distance_km = 65.07 WHERE id = 'f44310e3-5ff3-43ca-8d0e-3a403bbee503';
UPDATE public.route_stops SET cumulative_distance_km = 65.18 WHERE id = '2432644b-b45f-465a-be1b-3c3cf9e053ed';
-- Small 0.03-0.07 km swapped pairs (Manik Mia Avenue <-> Khamarbari, Technical <-> Darussalam)
-- A-114
UPDATE public.route_stops SET cumulative_distance_km = 8.34 WHERE id = '21091f90-47be-45b8-b067-c9c087d13e49';
UPDATE public.route_stops SET cumulative_distance_km = 8.37 WHERE id = '13dbf78f-c8bd-40c5-a87d-4c2c05e2ca32';
-- A-127
UPDATE public.route_stops SET cumulative_distance_km = 3.34 WHERE id = '71c9422b-bc73-45d3-a71f-81682082f0ab';
UPDATE public.route_stops SET cumulative_distance_km = 3.41 WHERE id = '1213ff64-e5ee-4ea8-8410-9adb25ace47c';
-- A-131
UPDATE public.route_stops SET cumulative_distance_km = 8.34 WHERE id = '25682a80-ed99-4285-9997-aa656df5f741';
UPDATE public.route_stops SET cumulative_distance_km = 8.37 WHERE id = '539f20ec-75c1-4b6d-bd20-f7dacb9b1e0e';
-- A-166
UPDATE public.route_stops SET cumulative_distance_km = 3.35 WHERE id = '0b8c1472-e1f7-40de-b04a-78eb346b794f';
UPDATE public.route_stops SET cumulative_distance_km = 3.38 WHERE id = '6d1735b0-4ecd-4989-a8f8-6c359289cfa3';
-- A-270
UPDATE public.route_stops SET cumulative_distance_km = 6.05 WHERE id = 'f54d7601-4ca7-4afe-9f03-8ead9c638bf3';
UPDATE public.route_stops SET cumulative_distance_km = 6.12 WHERE id = '18bac643-19d2-42ee-ba03-e3b9949e0866';
-- A-285
UPDATE public.route_stops SET cumulative_distance_km = 2.67 WHERE id = '535f5553-0c95-4469-8b4e-729dc50e09d1';
UPDATE public.route_stops SET cumulative_distance_km = 2.70 WHERE id = '75f70c76-df1e-45ce-ac43-e02528f9c441';
UPDATE public.route_stops SET cumulative_distance_km = 8.34 WHERE id = '6101309d-f689-4251-8349-15ca03e6e77c';
UPDATE public.route_stops SET cumulative_distance_km = 8.37 WHERE id = '53c30546-af3c-4663-997e-8101c3b0b2f9';
-- A-304
UPDATE public.route_stops SET cumulative_distance_km = 6.05 WHERE id = 'b01990c6-91ae-49c8-a8a0-ca704ab03d62';
UPDATE public.route_stops SET cumulative_distance_km = 6.12 WHERE id = '5e0bb823-75e5-442d-b18b-b34155afe849';
-- A-331
UPDATE public.route_stops SET cumulative_distance_km = 41.96 WHERE id = '4b8e1baa-b46a-43bc-b507-d37491018610';
UPDATE public.route_stops SET cumulative_distance_km = 42.00 WHERE id = 'ef43ae88-13e2-4ca7-946e-afe327a8ca6e';
-- A-356
UPDATE public.route_stops SET cumulative_distance_km = 7.40 WHERE id = 'df42f76f-14ae-455a-9530-a32af55f9075';
UPDATE public.route_stops SET cumulative_distance_km = 7.46 WHERE id = '75bf4224-1286-4d15-bfc7-b36b9dd7ef3d';
-- A-366
UPDATE public.route_stops SET cumulative_distance_km = 6.05 WHERE id = 'c36f2c14-ac71-4f41-ad35-6a1c4662678c';
UPDATE public.route_stops SET cumulative_distance_km = 6.12 WHERE id = '1caaa7fd-edb6-48c0-bc82-887a5dd0b5cc';
-- A-378
UPDATE public.route_stops SET cumulative_distance_km = 18.42 WHERE id = '8ea78c29-b86d-4f9e-b4ba-8a68ce5f957f';
UPDATE public.route_stops SET cumulative_distance_km = 18.45 WHERE id = '85974bfa-0247-48e9-9a55-9c171fff4578';
-- A-387
UPDATE public.route_stops SET cumulative_distance_km = 39.26 WHERE id = '69ae3ff0-0a3b-49fd-b777-c9c0e9071503';
UPDATE public.route_stops SET cumulative_distance_km = 39.30 WHERE id = '3592c8fe-69d4-47bd-a47a-1eefd0f7702e';
-- A-414
UPDATE public.route_stops SET cumulative_distance_km = 24.44 WHERE id = '6c446de3-d169-4ee2-9bd5-8108da12209c';
UPDATE public.route_stops SET cumulative_distance_km = 24.50 WHERE id = 'a9678adb-70f8-4f58-ad38-4f103daedb16';
-- A-421
UPDATE public.route_stops SET cumulative_distance_km = 17.04 WHERE id = 'd857e469-19ae-476b-be60-3d282c4ad74e';
UPDATE public.route_stops SET cumulative_distance_km = 17.09 WHERE id = '4093c2a4-d4a8-4bdd-b1d1-88b68d94b2ee';
-- A-422
UPDATE public.route_stops SET cumulative_distance_km = 14.30 WHERE id = '643fbfcc-9d17-4a22-b83b-823df525ba83';
UPDATE public.route_stops SET cumulative_distance_km = 14.35 WHERE id = '3865c5dc-5130-4e69-aed8-ddf271f5cf13';
-- A-429
UPDATE public.route_stops SET cumulative_distance_km = 19.86 WHERE id = '9316e532-727c-4468-9b98-597d41a919f2';
UPDATE public.route_stops SET cumulative_distance_km = 19.90 WHERE id = '9b4fa2bb-921a-422f-9fc5-346ea1b89f07';
-- A-431
UPDATE public.route_stops SET cumulative_distance_km = 3.74 WHERE id = '74e748e0-120c-48b3-b5fb-aed09d7f0323';
UPDATE public.route_stops SET cumulative_distance_km = 3.80 WHERE id = '240a61b3-a8a4-4446-9440-92b096cc7898';
-- A-453
UPDATE public.route_stops SET cumulative_distance_km = 28.25 WHERE id = 'c3bc4752-4b57-4971-b981-b7f2c4fe1d43';
UPDATE public.route_stops SET cumulative_distance_km = 28.28 WHERE id = 'd2efeb8e-b29e-4ccc-9c45-96c56cd4eecf';

-- ============================================================
-- 5b. USER-APPROVED FARE & STOP COORDINATE FIXES (A-341, Diabari Beribadh)
-- ============================================================
-- A-341 (PDF p. 81): New Market -> Manik Mia Avenue (2.9 km) had 8 instead of
-- the Dhaka Metro city minimum fare of 10.
UPDATE public.fares
SET fare_amount = 10
WHERE id = '821694b7-08ff-4a33-b341-76a9bda5bc49'
  AND fare_amount = 8;

-- Diabari (Beribadh) used by A-330, A-414, A-422 is Chhoto Diabari / Bot Tola
-- Mor on Mirpur Beribadh Road (0.8-1.5 km from Mazar Rd / Mirpur-1), NOT
-- Uttara Diabari (23.882714, 90.360444).
UPDATE public.stops
SET lat = 23.7987187,
    lng = 90.3436027,
    coord_confidence = 'verified',
    coord_source = 'osm'
WHERE id = '05c4e71a-1986-56a6-9b31-31e8ce95e99b';

-- ============================================================
-- 5c. DEACTIVATE ORPHAN ACTIVE CHILD ROWS ON RETIRED ROUTES
-- ============================================================
-- Aligns the 6 leftover active route_stops and 63 leftover active fares on
-- superseded April 2026 routes (A-138, A-173, A-181, A-288) with the other
-- 1,278 already-inactive route_stops. Revision history via revision_id is
-- preserved intact.
UPDATE public.route_stops rs
SET is_active = false
FROM public.routes r
WHERE rs.route_id = r.id
  AND r.is_active = false
  AND rs.is_active = true;

UPDATE public.fares f
SET is_active = false
FROM public.routes r
WHERE f.route_id = r.id
  AND r.is_active = false
  AND f.is_active = true;

-- ============================================================
-- 5d. REMOVE MISPLACED UNOFFICIAL BUP ROUTE_STOPS (A-330, A-414, A-422)
-- ============================================================
-- BUP (23.840523, 90.358116, Mirpur Cantonment) was auto-inserted between
-- Mirpur-1 / Mazar Rd / Shah Ali Mazar and Diabari (Beribadh) before Diabari
-- was fixed to Chhoto Diabari (23.7987187, 90.3436027). Keeps stops.is_active
-- = true so BUP remains searchable for estimated road fares.
UPDATE public.route_stops
SET is_active = false
WHERE id IN (
  '3779ee7b-b740-435e-8d3f-4a774eb1ec30', -- A-330 seq 27
  '8aa1ac01-376d-43be-8a59-0292b9955fc5', -- A-414 seq 9
  '32ebc3b3-5a82-4fd3-a532-29f216475d46'  -- A-422 seq 13
);

-- ============================================================
-- 5e. OSM-VERIFIED HIGHWAY STOP PINS (N5, N540, N3)
-- ============================================================
-- Caught by community feedback bcc78156 (A-426 Uthuli/Baniajuri) + full
-- 124-route automated detour/spike scan cross-checked via OSM Overpass/Nominatim.

-- N5 Dhaka-Aricha Highway corridor (A-426, A-224, A-260, A-387)
UPDATE public.stops SET lat = 23.870669, lng = 89.998134, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '6f6f7fd9-d136-5cc8-8e9e-1d9bf7f530fd'; -- Manikganj (was 23.845475, 89.994842; 2.84km off N5)
UPDATE public.stops SET lat = 23.850527, lng = 89.940787, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'f7aef605-e301-5be3-8494-aa2de3be494d'; -- Baniajuri (was 23.882104, 89.971420; 4.69km off N5)
UPDATE public.stops SET lat = 23.851512, lng = 89.872229, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '2a246f41-b4af-59ae-a6b4-f8aa81ece847'; -- Borongail (was 23.854247, 89.914406; 4.30km east of Barangail N5)
UPDATE public.stops SET lat = 23.845463, lng = 89.818253, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '4d6c2bb9-0170-5c1a-886a-eb0486d9669b'; -- Uthuli (was 23.830741, 89.844264; 3.09km SE of Uthali N5)
UPDATE public.stops SET lat = 23.907830, lng = 90.212141, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'a7ce9d1b-aff0-5e05-98ac-0330cfbca667'; -- Dhamrai (was 23.903152, 90.214901; Dhulivita Bus Stop on N5)

-- N540 Nabinagar-Chandra corridor (7 active routes)
UPDATE public.stops SET lat = 23.993543, lng = 90.255636, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '74eb0ede-9edf-533d-a6c3-8f8b99c3d532'; -- Jirani (was 23.998764, 90.258210; 637m NE of Zirani Bazar N540)

-- N3 Dhaka-Mymensingh corridor (A-219, A-220)
UPDATE public.stops SET lat = 24.097260, lng = 90.402065, coord_source = 'osm', coord_confidence = 'verified' WHERE id = '176b640c-15f1-5e80-bcf6-fa06701bb3b4'; -- Rajendrapur Chowrasta (Bazar) (was 24.097759, 90.422181; 2.04km east)
UPDATE public.stops SET lat = 24.123620, lng = 90.409832, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'fd896d72-399d-467c-9898-f74e49938838'; -- Hotapara (was 24.132806, 90.427993; 1.32km off N3)
UPDATE public.stops SET lat = 24.164518, lng = 90.428550, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'c4334e87-6395-5ccb-85db-379a46f21ae1'; -- Bagher Bazar (was 24.159691, 90.421502; 463m off N3)
UPDATE public.stops SET lat = 24.220524, lng = 90.412521, coord_source = 'osm', coord_confidence = 'verified' WHERE id = 'a8094ebc-856c-56f2-8e62-d1dbae7bc504'; -- Maona Chowrasta (was 24.212954, 90.415397; 890m south of junction)

-- ============================================================
-- 6. BUMP ACTIVE REVISION WATERMARK
-- ============================================================
UPDATE public.revisions
SET data_updated_at = GREATEST(data_updated_at + interval '1 minute', NOW())
WHERE is_active = true;

COMMIT;
