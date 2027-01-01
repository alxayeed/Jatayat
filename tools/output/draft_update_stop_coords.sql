-- REVIEW-ONLY DRAFT: Do NOT run against live Supabase without human sign-off.
-- All 334 stops located and OSRM road-snapped.
-- Generated from stops_geocoded.csv

BEGIN;

UPDATE public.stops SET lat = 23.774754, lng = 90.365249, coord_confidence = 'needs_review', coord_source = 'manual_verified: Shyamoli Square, Mirpur Rd' WHERE id = '0031847d-7360-525a-8352-393e83bcce4e'; -- Shyamoli Ring Road
UPDATE public.stops SET lat = 23.733625, lng = 90.410270, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '029276fd-dee4-5fa6-bdc9-0c95029220ec'; -- Bijoy Nagar
UPDATE public.stops SET lat = 23.769627, lng = 90.400972, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '0332448c-a5bc-5621-9d8d-c2470e26d309'; -- Nabisco
UPDATE public.stops SET lat = 23.623795, lng = 90.499758, coord_confidence = 'needs_review', coord_source = 'manual_verified: Chashara Mor, Narayanganj' WHERE id = '04147dff-db69-5b11-b7e7-549d971ce763'; -- Narayanganj Chashara
UPDATE public.stops SET lat = 23.825466, lng = 90.368637, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '04a55980-6c37-5c84-afaa-eb08ed3c9712'; -- Mirpur-11 1/2
UPDATE public.stops SET lat = 23.669520, lng = 90.402252, coord_confidence = 'needs_review', coord_source = 'manual_verified: Bhawar Viti, South Keraniganj' WHERE id = '0504ea1e-6271-5b1a-8261-8f0ae7dea60d'; -- Bhawar Viti (South Keraniganj)
UPDATE public.stops SET lat = 23.751741, lng = 90.393854, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '05cf4adc-3dc6-57a5-b30b-166ce2c49074'; -- Kawran Bazar
UPDATE public.stops SET lat = 23.692998, lng = 90.473977, coord_confidence = 'needs_review', coord_source = 'photon_consensus' WHERE id = '06889dae-e567-59f5-bd32-e95c214ac9ee'; -- Signboard
UPDATE public.stops SET lat = 23.730299, lng = 90.409772, coord_confidence = 'needs_review', coord_source = 'photon_consensus' WHERE id = '068abc32-14c0-51ac-9a91-210330f7c5be'; -- Paltan
UPDATE public.stops SET lat = 23.733765, lng = 90.402928, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '069eecf1-ec69-5c83-bd0c-75cc8dcc6dee'; -- Matsya Bhaban
UPDATE public.stops SET lat = 23.743781, lng = 90.347468, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '096ad768-8d39-5f5d-9847-e92ac04ffd3c'; -- Washpur
UPDATE public.stops SET lat = 23.720193, lng = 90.492943, coord_confidence = 'needs_review', coord_source = 'manual_verified: Demra/Sultana Kamal Bridge' WHERE id = '09aadcef-7caa-5c09-892a-771fe53fe03d'; -- Demra Bridge
UPDATE public.stops SET lat = 23.708931, lng = 90.410982, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '09ce1e17-4f1c-56b7-95b7-85e84b519585'; -- Jagannath University
UPDATE public.stops SET lat = 23.827254, lng = 90.367097, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = '09e6e473-684d-54ad-bb72-d39cdbb87e0c'; -- Mirpur-12
UPDATE public.stops SET lat = 23.733730, lng = 90.423358, coord_confidence = 'verified', coord_source = 'manual_verified: Pirjangi Mazar, Kamalapur' WHERE id = '0a3deb4e-de29-59b2-88b4-0da7793e9081'; -- Pirjangi Mazar
UPDATE public.stops SET lat = 23.821296, lng = 90.391005, coord_confidence = 'verified', coord_source = 'manual_verified: ECB Chattar, Manikdi' WHERE id = '0ad79f82-32ce-5344-a4b7-01726fb1084a'; -- Manikdi (ECB Mor)
UPDATE public.stops SET lat = 23.798732, lng = 90.343557, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '0b21b2bb-37a6-54a2-9cff-52a2c12454f1'; -- Diabari Mor
UPDATE public.stops SET lat = 23.708788, lng = 90.411519, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '0e7199e9-fc76-56b5-a7de-ef80638d8239'; -- Tati Bazar
UPDATE public.stops SET lat = 23.868069, lng = 90.382872, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '0ed9e210-0ee6-54cf-9217-58f29d75d5e1'; -- Uttara Diabari
UPDATE public.stops SET lat = 23.758238, lng = 90.365891, coord_confidence = 'needs_review', coord_source = 'interpolated' WHERE id = '0eecfeb6-649b-5180-a891-a37aae175239'; -- Shurganj
UPDATE public.stops SET lat = 23.820236, lng = 90.420376, coord_confidence = 'needs_review', coord_source = 'photon_consensus' WHERE id = '0f26bd2f-7db3-543c-86cb-4b25fdb47226'; -- Kuril Bishwa Road
UPDATE public.stops SET lat = 23.727679, lng = 90.386210, coord_confidence = 'needs_review', coord_source = 'manual_verified: Azimpur Bus Stand' WHERE id = '0f35fc64-fd9a-5129-aff6-8e40f7369a97'; -- Azimpur
UPDATE public.stops SET lat = 23.893901, lng = 90.401359, coord_confidence = 'needs_review', coord_source = 'manual_verified: Tongi Bastuhara, Dhaka-Mymensingh Hwy' WHERE id = '0f40d17d-a779-534f-b96c-6dd5036a1326'; -- Tongi (Bastuhara)
UPDATE public.stops SET lat = 23.800323, lng = 90.355125, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '10f77fef-c0ce-5a69-8b5a-adf1a4de65fa'; -- Sony Cinema Hall
UPDATE public.stops SET lat = 23.738308, lng = 90.429953, coord_confidence = 'needs_review', coord_source = 'osm' WHERE id = '121a485d-5833-51c2-b9fe-ef58c94049da'; -- Basabo
UPDATE public.stops SET lat = 23.748400, lng = 90.412596, coord_confidence = 'needs_review', coord_source = 'manual_verified: Malibagh Railgate/Mor, DIT Rd' WHERE id = '13635129-d903-543b-8230-2ffad4187257'; -- Malibagh
UPDATE public.stops SET lat = 23.740246, lng = 90.372049, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '13f99a51-ebe4-5efb-a8b1-8a019576b9bd'; -- Jigatola
UPDATE public.stops SET lat = 23.729544, lng = 90.401610, coord_confidence = 'verified', coord_source = 'manual_verified: High Court Mazar Gate' WHERE id = '14548d6f-5606-4b03-ab8e-2c3a3e072889'; -- হাইকোট
UPDATE public.stops SET lat = 23.758334, lng = 90.374562, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '147d9856-d0ea-5943-88f2-056e931bad57'; -- Manik Mia Avenue
UPDATE public.stops SET lat = 23.828787, lng = 90.390338, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '15e9d92d-d576-5cc8-9862-875d0296e44a'; -- Balughat
UPDATE public.stops SET lat = 23.757446, lng = 90.392425, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '166016c7-c788-52aa-94db-8a81ebe4502b'; -- Satrasta
UPDATE public.stops SET lat = 23.868012, lng = 90.400472, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '174469ec-79f3-5cc0-bda6-e258cec1d00c'; -- Azampur
UPDATE public.stops SET lat = 24.097759, lng = 90.422181, coord_confidence = 'verified', coord_source = 'manual_verified: Rajendrapur Chowrasta' WHERE id = '176b640c-15f1-5e80-bcf6-fa06701bb3b4'; -- Rajendrapur Chowrasta
UPDATE public.stops SET lat = 23.879630, lng = 90.401131, coord_confidence = 'needs_review', coord_source = 'photon_consensus' WHERE id = '198da164-6065-5273-8513-f001d9f5578d'; -- Abdullahpur
UPDATE public.stops SET lat = 23.799269, lng = 90.372065, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '1abc5a75-ad6d-5282-99d8-ee4d23590021'; -- Kazipara
UPDATE public.stops SET lat = 23.755834, lng = 90.356739, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = '1b1ad466-35df-52e2-93e9-5bd4435fb51f'; -- Khashiyakhali Beribadh
UPDATE public.stops SET lat = 23.778447, lng = 90.360470, coord_confidence = 'needs_review', coord_source = 'manual_verified: Kalyanpur Bus Stand, Mirpur Rd' WHERE id = '1b327af6-1506-50ff-aaa7-fd9b9ed7bacd'; -- Kalyanpur
UPDATE public.stops SET lat = 23.931603, lng = 90.308011, coord_confidence = 'needs_review', coord_source = 'osm' WHERE id = '1c48b80f-bcf3-50c0-a981-5158ae33f4e5'; -- Narsinghapur
UPDATE public.stops SET lat = 23.733730, lng = 90.423358, coord_confidence = 'verified', coord_source = 'manual_verified: Kamalapur Pirjangi Mazar' WHERE id = '1d939cfe-91ce-5577-93be-86dc17431880'; -- Kamalapur (Pirjangi Mazar)
UPDATE public.stops SET lat = 23.678092, lng = 90.443209, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = '1dcd54bb-cff6-584a-85f4-48e41435ffdd'; -- Narayanganj Link Road
UPDATE public.stops SET lat = 23.711041, lng = 90.424297, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '1e7f9a84-0755-53cf-8ef5-a28140944b75'; -- Dayaganj Road
UPDATE public.stops SET lat = 23.788431, lng = 90.391161, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = '1eb23bd6-148d-5849-b7d0-0547228ecef6'; -- Workshop
UPDATE public.stops SET lat = 23.762086, lng = 90.443840, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '1f0f2942-b704-547e-aaed-f247feac476d'; -- Meradia Bazar
UPDATE public.stops SET lat = 23.755481, lng = 90.455800, coord_confidence = 'needs_review', coord_source = 'osm' WHERE id = '20cc6c23-f80f-4fd4-8488-208382c56817'; -- Trimohoni
UPDATE public.stops SET lat = 23.712729, lng = 90.427932, coord_confidence = 'needs_review', coord_source = 'photon_consensus' WHERE id = '2482c842-baac-5570-ba30-f64b163fe22e'; -- Hanif Flyover
UPDATE public.stops SET lat = 23.903625, lng = 90.299906, coord_confidence = 'verified', coord_source = 'manual_verified: Fantasy Kingdom, Ashulia' WHERE id = '253bf5da-5cf2-505b-86f8-2218d04a3b68'; -- Ashulia (Fantasy Kingdom)
UPDATE public.stops SET lat = 23.778626, lng = 90.562091, coord_confidence = 'verified', coord_source = 'manual_verified: Bhulta Gauchia, Dhaka-Sylhet Hwy' WHERE id = '2579eb68-86bd-5407-94bc-8176a49ec462'; -- Bhulta (Gauchia)
UPDATE public.stops SET lat = 23.891885, lng = 90.401799, coord_confidence = 'needs_review', coord_source = 'manual_verified: Tongi Station Rd, Dhaka-Mymensingh Hwy' WHERE id = '2736db3f-762b-5917-a834-449e5642107e'; -- Tongi
UPDATE public.stops SET lat = 23.805412, lng = 90.352230, coord_confidence = 'verified_road', coord_source = 'interpolated' WHERE id = '27a1e129-aa39-527e-b921-3fd66c59955c'; -- Priyangon Gate
UPDATE public.stops SET lat = 23.713964, lng = 90.406076, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = '2800a51a-3be8-5ad5-9af7-2bbbc3f47ae4'; -- Nayabazar
UPDATE public.stops SET lat = 23.760793, lng = 90.371812, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '28ecb92e-fa71-5c65-9995-fc68330fafd0'; -- Asad Avenue
UPDATE public.stops SET lat = 23.854247, lng = 89.914406, coord_confidence = 'needs_review', coord_source = 'manual_verified: Borongail Bus Stand, Dhaka-Aricha Hwy' WHERE id = '2a246f41-b4af-59ae-a6b4-f8aa81ece847'; -- Borongail
UPDATE public.stops SET lat = 23.953599, lng = 90.273462, coord_confidence = 'needs_review', coord_source = 'manual_verified: Dhaka EPZ (DEPZ), Nabinagar-Chandra Hwy' WHERE id = '2a644220-e413-50c0-863a-810d25259b57'; -- EPZ
UPDATE public.stops SET lat = 23.998764, lng = 90.258210, coord_confidence = 'verified', coord_source = 'manual_verified: Zirani Bazar, Nabinagar-Chandra Hwy' WHERE id = '2a8f61e8-d20d-5605-a9aa-4d7e9bf698ea'; -- Jirani Bazar
UPDATE public.stops SET lat = 23.718596, lng = 90.505356, coord_confidence = 'needs_review', coord_source = 'manual_verified: Tarabo Chowrasta, Dhaka-Sylhet Hwy' WHERE id = '2ad55bd3-b008-5030-84ff-6c8cec528c67'; -- Tarabo Bishwa Road
UPDATE public.stops SET lat = 23.783621, lng = 90.344322, coord_confidence = 'needs_review', coord_source = 'manual_verified: Gabtoli Bus Terminal, Dhaka-Aricha Hwy' WHERE id = '2ad81ccf-b68e-5963-a8dc-ffe7c3e9f318'; -- Gabtoli
UPDATE public.stops SET lat = 23.751201, lng = 90.394740, coord_confidence = 'needs_review', coord_source = 'manual_verified: Rainbow Crossing, Karwan Bazar/Tejgaon' WHERE id = '2ada8052-83d8-5863-8257-1c126e563131'; -- Rainbow
UPDATE public.stops SET lat = 23.944166, lng = 90.382917, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = '2b07a900-25a2-5538-8598-a39a0ae94862'; -- Board Bazar
UPDATE public.stops SET lat = 23.822689, lng = 90.393441, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '2ba2f2f6-4ef3-5a1a-9426-061e0a54d08d'; -- ECB Chattar
UPDATE public.stops SET lat = 23.798190, lng = 90.353191, coord_confidence = 'needs_review', coord_source = 'photon_consensus' WHERE id = '2beb47df-ae6b-59e3-ae10-700a1a9aa41e'; -- Mazar Road
UPDATE public.stops SET lat = 23.755882, lng = 90.377524, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '2e78fec3-8329-5bf7-a77d-ad545bcfc36c'; -- Sobhanbag
UPDATE public.stops SET lat = 23.917889, lng = 90.154635, coord_confidence = 'needs_review', coord_source = 'photon_consensus' WHERE id = '2f213706-7878-5ea2-adbd-6d9ec3c3edfe'; -- Kalampur
UPDATE public.stops SET lat = 23.719334, lng = 90.418009, coord_confidence = 'verified', coord_source = 'manual_verified: Baldha Garden / Wari' WHERE id = '2f336523-1a5f-5ace-a8a8-8849ebe8b003'; -- Wari (Baldha Garden)
UPDATE public.stops SET lat = 23.719704, lng = 90.490536, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '30f4047e-abf3-5d30-bcf0-ea7ab81e48b0'; -- Demra Staff Quarter
UPDATE public.stops SET lat = 23.851081, lng = 90.407871, coord_confidence = 'verified', coord_source = 'manual_verified: Hazrat Shahjalal Airport Bus Stand, Airport Rd' WHERE id = '3249fe58-a103-4c3a-b889-9e1456c16fcf'; -- Airport
UPDATE public.stops SET lat = 23.817977, lng = 90.427757, coord_confidence = 'needs_review', coord_source = 'interpolated' WHERE id = '326a9b7f-78a6-44e2-9a87-c8125c2b4009'; -- Nordapara Bridge
UPDATE public.stops SET lat = 24.199738, lng = 90.476056, coord_confidence = 'verified', coord_source = 'manual_verified: Sreepur, Dhaka-Mymensingh Hwy' WHERE id = '333b844f-4bcc-51cf-ba66-b99fba098550'; -- Sreepur
UPDATE public.stops SET lat = 23.799448, lng = 90.352217, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '3352a096-14a9-51e5-9427-76ba0a97de08'; -- Mirpur Mazar Road
UPDATE public.stops SET lat = 23.868997, lng = 90.369219, coord_confidence = 'verified', coord_source = 'manual_verified: Diabari Chowrasta' WHERE id = '335bc2fb-7575-5122-bb21-e1401ec97f0f'; -- Diabari Chowrasta
UPDATE public.stops SET lat = 23.810314, lng = 90.367628, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '347a0803-64dd-5412-8c8c-eef7ebe2b235'; -- Original-10
UPDATE public.stops SET lat = 23.806375, lng = 90.356997, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '3576cfc8-840d-5097-9a5f-6b4525240297'; -- Mirpur-2
UPDATE public.stops SET lat = 23.794524, lng = 90.400890, coord_confidence = 'verified', coord_source = 'manual_verified: Kakoli Mor, Airport Rd / Banani' WHERE id = '37829c0f-7378-5e07-8f97-6f3d475f44b0'; -- Kakoli
UPDATE public.stops SET lat = 23.730209, lng = 90.421524, coord_confidence = 'verified', coord_source = 'manual_verified: Notre Dame College, Motijheel' WHERE id = '3ab7044a-12c1-5979-ac92-67ea42e36520'; -- Motijheel (Notre Dame College)
UPDATE public.stops SET lat = 23.758050, lng = 90.427613, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '3b42ba77-c850-5ad8-bc1b-2a75c940b3f5'; -- Banasree (Meradia)
UPDATE public.stops SET lat = 23.733218, lng = 90.384267, coord_confidence = 'verified', coord_source = 'manual_verified: New Market Bus Stand, Mirpur Rd' WHERE id = '3b758a03-cd32-5b2a-b13a-a99623f0f0a3'; -- New Market
UPDATE public.stops SET lat = 23.772317, lng = 90.418709, coord_confidence = 'needs_review', coord_source = 'interpolated' WHERE id = '3b76d3c2-cffb-5d5f-92bf-84dc42d66037'; -- TV Center
UPDATE public.stops SET lat = 23.750716, lng = 90.368243, coord_confidence = 'needs_review', coord_source = 'photon_consensus' WHERE id = '3bc4dd7e-c77c-50b4-b0a4-6cc7974419a8'; -- Shankar
UPDATE public.stops SET lat = 23.722416, lng = 90.395580, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '3bf071a6-a4f3-56e5-87ae-f326157efeff'; -- Bakshibazar
UPDATE public.stops SET lat = 23.764672, lng = 90.357643, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '3c462319-3cb6-5f25-a27e-8a5da34f094d'; -- Japan Garden City
UPDATE public.stops SET lat = 23.723435, lng = 90.405486, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = '3c53b039-6403-540a-bdc4-f4bcc3c82032'; -- Fulbaria
UPDATE public.stops SET lat = 23.728908, lng = 90.411620, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '3cffe4a6-a912-50a3-a3a3-d4ad16970d63'; -- GPO
UPDATE public.stops SET lat = 23.660944, lng = 90.155083, coord_confidence = 'needs_review', coord_source = 'manual_verified: Majhir Kanda, Nawabganj' WHERE id = '3d6ce2e6-18ca-5e87-be8f-efd231961edd'; -- Majhir Kanda
UPDATE public.stops SET lat = 23.721466, lng = 90.421203, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = '3df4293c-9a81-514d-abde-5e9ca6661a0b'; -- Ittefaq
UPDATE public.stops SET lat = 23.864330, lng = 90.399902, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '3f09d84e-89fa-535e-96a9-273c8ab54fe2'; -- Rajlakshmi
UPDATE public.stops SET lat = 23.851081, lng = 90.407871, coord_confidence = 'needs_review', coord_source = 'manual_verified: Hazrat Shahjalal Airport Bus Stand, Airport Rd' WHERE id = '410cdba4-6cdc-57f2-8555-443661987cd5'; -- Airport
UPDATE public.stops SET lat = 23.639068, lng = 90.473567, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '417b0ade-61a8-4300-9820-7ab3c986b45d'; -- Fatulla
UPDATE public.stops SET lat = 23.665682, lng = 90.355200, coord_confidence = 'needs_review', coord_source = 'manual_verified: Dhaka Central Jail, Keraniganj' WHERE id = '41a9dc4f-5b1a-5393-a4f2-6c3c0ac9118f'; -- Keraniganj (New Jail)
UPDATE public.stops SET lat = 23.723141, lng = 90.399623, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = '440a46d9-3667-59d8-a78a-ea122693725c'; -- Chankharpul
UPDATE public.stops SET lat = 23.726655, lng = 90.421841, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '440b81c8-9296-5656-8a20-12e01265e11c'; -- Shapla Chattar
UPDATE public.stops SET lat = 23.602989, lng = 90.618973, coord_confidence = 'needs_review', coord_source = 'manual_verified: Meghna Ghat, Dhaka-Chattogram Hwy' WHERE id = '443149d6-911f-512e-99f0-237bce7a1653'; -- Meghna Ghat
UPDATE public.stops SET lat = 23.882433, lng = 90.417891, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '44523d31-ab2a-5784-909f-2227d6876342'; -- Rajabari
UPDATE public.stops SET lat = 23.785704, lng = 90.425611, coord_confidence = 'needs_review', coord_source = 'osm' WHERE id = '44971d7d-c990-58ea-a518-9284e9dabce1'; -- Uttar Badda
UPDATE public.stops SET lat = 23.761873, lng = 90.338601, coord_confidence = 'needs_review', coord_source = 'photon_consensus' WHERE id = '45b69ce5-c442-5cb7-bd4f-040a3a8fd8f3'; -- Tikarpur
UPDATE public.stops SET lat = 23.827268, lng = 90.356935, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '46ae7161-3cae-5e3f-a826-986820b1f74a'; -- Duaripara
UPDATE public.stops SET lat = 23.829599, lng = 90.373138, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '49153d9c-4a38-5edf-af8d-75d6160a0840'; -- Pallabi (Ceramic)
UPDATE public.stops SET lat = 23.694017, lng = 90.368983, coord_confidence = 'verified', coord_source = 'manual_verified: Konakhola Bazar, Keraniganj' WHERE id = '492321bf-ed3a-5e69-9e02-81e92523e6bf'; -- Konakhola Bazar
UPDATE public.stops SET lat = 23.790342, lng = 90.407699, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '4952df79-810a-51df-8b8b-5b4cbdae75f3'; -- Banani
UPDATE public.stops SET lat = 23.685644, lng = 90.481783, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = '49aece13-91e8-58c1-9f44-b6369616fc39'; -- Link Road
UPDATE public.stops SET lat = 23.743936, lng = 90.367468, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = '4a034a8d-f135-56f0-b2cc-618a0b93c0fc'; -- Dhanmondi-15
UPDATE public.stops SET lat = 23.891193, lng = 90.372062, coord_confidence = 'needs_review', coord_source = 'osm' WHERE id = '4b610fd2-1787-51c9-9840-195edccc7051'; -- Dhaur
UPDATE public.stops SET lat = 23.804545, lng = 90.363351, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '4b7cae6e-15ae-57ee-9d84-e3ba752ac639'; -- Mirpur Thana
UPDATE public.stops SET lat = 23.796803, lng = 90.413420, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '4be80624-d667-5e2b-bbde-124b18d2b9eb'; -- Gulshan-2
UPDATE public.stops SET lat = 23.999867, lng = 90.420298, coord_confidence = 'needs_review', coord_source = 'manual_verified: Gazipur Chowrasta (Joydebpur)' WHERE id = '4c2942d2-4553-525e-bda1-6159dd1e6d07'; -- Gazipur
UPDATE public.stops SET lat = 23.989144, lng = 90.381677, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = '4d19973a-db11-4371-8d5a-ce5e5de66eca'; -- Joydevpur Chowrasta
UPDATE public.stops SET lat = 23.830741, lng = 89.844264, coord_confidence = 'needs_review', coord_source = 'manual_verified: Uthuli Mor, Dhaka-Aricha Hwy' WHERE id = '4d6c2bb9-0170-5c1a-886a-eb0486d9669b'; -- Uthuli
UPDATE public.stops SET lat = 24.074226, lng = 90.220090, coord_confidence = 'verified', coord_source = 'manual_verified: Kaliakair Bypass, Dhaka-Tangail Hwy' WHERE id = '4dada501-8281-4451-9d83-f6b363619c6a'; -- Kaliakair
UPDATE public.stops SET lat = 23.778425, lng = 90.380043, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '5069246a-9064-51bd-ae63-b3683de45a60'; -- Agargaon
UPDATE public.stops SET lat = 23.730134, lng = 90.415228, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '50aa9008-49e9-59aa-a775-43eb6730d510'; -- Dainik Bangla
UPDATE public.stops SET lat = 23.784456, lng = 90.336793, coord_confidence = 'verified', coord_source = 'manual_verified: Gabtoli Bridge West (Aminbazar side)' WHERE id = '515a81f1-a6b6-5f1b-8d23-ddf9eb182ccb'; -- Gabtoli Bridge Par
UPDATE public.stops SET lat = 23.765885, lng = 90.423034, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '522311b6-c405-526e-b00b-bff207ddd8b6'; -- Rampura (Banasree)
UPDATE public.stops SET lat = 23.651092, lng = 90.530046, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '52c8d005-e031-56d1-abbb-f7d857d31e35'; -- Madanganj
UPDATE public.stops SET lat = 23.760900, lng = 90.436810, coord_confidence = 'verified', coord_source = 'manual_verified: Meradia Bazar, Banasree' WHERE id = '5508bbee-879f-55b3-80f2-adedcd9078dd'; -- Meradia (New Road)
UPDATE public.stops SET lat = 23.781570, lng = 90.352429, coord_confidence = 'needs_review', coord_source = 'manual_verified: Technical Mor, Mirpur Rd' WHERE id = '55403b51-3cb4-566d-9e9d-4e2c7721137f'; -- Technical
UPDATE public.stops SET lat = 23.933903, lng = 90.291514, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '57069e53-d12e-515c-a91c-c7d965e52c9d'; -- Fantasy Kingdom
UPDATE public.stops SET lat = 23.747719, lng = 90.400918, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '57a32620-f3ab-5861-a87a-45aa54a6f494'; -- Mouchak
UPDATE public.stops SET lat = 23.684979, lng = 90.344995, coord_confidence = 'needs_review', coord_source = 'manual_verified: Ramer Kanda, Keraniganj' WHERE id = '59357cbe-20ed-5476-afae-bfeabea827ae'; -- Ramer Kanda
UPDATE public.stops SET lat = 23.713154, lng = 90.430806, coord_confidence = 'verified', coord_source = 'manual_verified: Janapath Mor, Sayedabad' WHERE id = '5a642ce0-a6cc-5dbe-a1a3-470cdb59be82'; -- Janapath
UPDATE public.stops SET lat = 23.730367, lng = 90.420981, coord_confidence = 'needs_review', coord_source = 'photon_consensus' WHERE id = '5b9adb8d-a719-57df-a414-7264a18fedaa'; -- Notre Dame College
UPDATE public.stops SET lat = 23.780826, lng = 90.426129, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '5c1a4ceb-a162-568b-b83c-bfa57f9294e0'; -- Middle Badda
UPDATE public.stops SET lat = 23.759639, lng = 90.366294, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '5c4a2cef-fb65-5d5a-b95c-d13592ef6bde'; -- Town Hall
UPDATE public.stops SET lat = 23.758649, lng = 90.380397, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = '5d5b128d-122a-41d9-83cc-5cfde22db5b6'; -- Manik Mia Avenue
UPDATE public.stops SET lat = 23.779430, lng = 90.404648, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '5fa54272-655f-53c8-b06c-57437ee2a35e'; -- Mohakhali
UPDATE public.stops SET lat = 23.655836, lng = 90.360697, coord_confidence = 'verified_road', coord_source = 'interpolated' WHERE id = '5fac8fcd-300e-5d72-95dd-8366ab367bcb'; -- Bejgaon Chowrasta
UPDATE public.stops SET lat = 23.709225, lng = 90.412058, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '5fc5d7d6-fb0c-59f2-a9a8-696bc5a835f5'; -- Victoria Park
UPDATE public.stops SET lat = 23.721278, lng = 90.432277, coord_confidence = 'needs_review', coord_source = 'photon_consensus' WHERE id = '607f2253-c81e-5e1b-b7af-885ede15a6fa'; -- Staff Quarter
UPDATE public.stops SET lat = 23.729544, lng = 90.401610, coord_confidence = 'verified', coord_source = 'manual_verified: High Court Mazar Gate, Kazi Nazrul Islam Ave' WHERE id = '6148ac20-6df8-52b0-ad77-931ff7ae440d'; -- High Court
UPDATE public.stops SET lat = 23.706749, lng = 90.399087, coord_confidence = 'verified', coord_source = 'manual_verified: Jinjira, Keraniganj' WHERE id = '6160f614-c9be-5db5-a7c3-ef8063e34c40'; -- Jinjira
UPDATE public.stops SET lat = 23.735028, lng = 90.335405, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '62b0f723-989d-5391-816a-e0d631450b93'; -- Ghatarchar
UPDATE public.stops SET lat = 23.890517, lng = 90.383926, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '64a81fa2-dd9f-5e4b-b9d3-0f731ec609fe'; -- Kamarpara
UPDATE public.stops SET lat = 23.848207, lng = 90.256470, coord_confidence = 'verified', coord_source = 'manual_verified: Savar Bus Stand, Dhaka-Aricha Hwy' WHERE id = '64f74e1f-d318-5f06-92c0-f4b6f6444efc'; -- Savar
UPDATE public.stops SET lat = 23.734717, lng = 90.384378, coord_confidence = 'verified', coord_source = 'manual_verified: Gausia / Chandni Chowk, Mirpur Rd' WHERE id = '65211b7e-cefc-5e3d-bc05-1525aa44b0a5'; -- Gausia/Chandni Chowk
UPDATE public.stops SET lat = 23.760327, lng = 90.372857, coord_confidence = 'needs_review', coord_source = 'manual_verified: Asad Gate, Mirpur Rd' WHERE id = '65a57d27-6672-52cd-a88e-34a91b2921db'; -- Asad Gate
UPDATE public.stops SET lat = 23.739502, lng = 90.382630, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '65b32b15-7483-5333-983d-f31266a400be'; -- Dhaka City College
UPDATE public.stops SET lat = 23.911975, lng = 90.232053, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = '66eb00c3-893c-5f72-97de-b07c89932f0f'; -- Islampur
UPDATE public.stops SET lat = 23.697872, lng = 90.457124, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '680d3044-4d25-597c-ad34-e6afac79a184'; -- Rayerbag
UPDATE public.stops SET lat = 23.780304, lng = 90.424406, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '69052c61-8649-5443-8dad-8973771deb73'; -- Badda Link Road/Middle Badda
UPDATE public.stops SET lat = 23.769100, lng = 89.780326, coord_confidence = 'verified', coord_source = 'manual_verified: Paturia Ferry Ghat Approach Rd' WHERE id = '6938f1fa-e8fb-4592-be0e-854502045637'; -- Paturia
UPDATE public.stops SET lat = 23.724985, lng = 90.410844, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '6a903f21-5bef-5c8d-a064-479ca3f0eab0'; -- Golap Shah Mazar
UPDATE public.stops SET lat = 23.814452, lng = 90.423857, coord_confidence = 'auto_matched', coord_source = 'osm' WHERE id = '6cafa723-ecc7-57bb-899b-4aba0c244a51'; -- Jamuna Future Park
UPDATE public.stops SET lat = 23.713867, lng = 90.411540, coord_confidence = 'needs_review', coord_source = 'photon_consensus' WHERE id = '6e4524db-a5f2-5e2c-8e04-d3eaaa360e93'; -- Ray Saheb Bazar
UPDATE public.stops SET lat = 23.799250, lng = 90.440764, coord_confidence = 'needs_review', coord_source = 'interpolated' WHERE id = '6efc3eb0-0080-48a2-9bee-9b8c7a1030d3'; -- Mantha Hazir Mor
UPDATE public.stops SET lat = 23.845475, lng = 89.994842, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = '6f6f7fd9-d136-5cc8-8e9e-1d9bf7f530fd'; -- Manikganj
UPDATE public.stops SET lat = 23.732625, lng = 90.417104, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '6faf71fc-c2a3-52bc-9673-a0a68cfdb4a2'; -- Fakirapool
UPDATE public.stops SET lat = 23.743298, lng = 90.532918, coord_confidence = 'verified_road', coord_source = 'interpolated' WHERE id = '6fbf28a8-5638-5db9-b7d5-dee1f7862181'; -- Rupsi
UPDATE public.stops SET lat = 23.732357, lng = 90.362780, coord_confidence = 'needs_review', coord_source = 'photon_consensus' WHERE id = '70159000-aca1-5775-aef5-8e847066f0cc'; -- Nawabganj
UPDATE public.stops SET lat = 23.990262, lng = 90.381844, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = '70a803bb-b1b9-43f5-adef-f29326d5228d'; -- Gazipur Chowrasta
UPDATE public.stops SET lat = 23.785704, lng = 90.425611, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = '723b2177-3aae-5d8f-9912-a098b949cf00'; -- Badda
UPDATE public.stops SET lat = 23.790352, lng = 90.353350, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = '7342d138-261f-5c77-b2ce-8794c1b4cf15'; -- Ansar Camp
UPDATE public.stops SET lat = 23.747114, lng = 90.369167, coord_confidence = 'needs_review', coord_source = 'interpolated' WHERE id = '74436481-f764-5b87-a629-161c231b0a97'; -- Bagmara
UPDATE public.stops SET lat = 23.998764, lng = 90.258210, coord_confidence = 'verified', coord_source = 'manual_verified: Zirani Bazar, Nabinagar-Chandra Hwy' WHERE id = '74eb0ede-9edf-533d-a6c3-8f8b99c3d532'; -- Jirani
UPDATE public.stops SET lat = 23.722955, lng = 90.389997, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '750fb94f-a328-5100-a696-e27dd55306a8'; -- Dhakeshwari Temple
UPDATE public.stops SET lat = 23.769100, lng = 89.780326, coord_confidence = 'needs_review', coord_source = 'manual_verified: Paturia Ferry Ghat Approach Rd' WHERE id = '757fa0ad-097c-58c4-8c67-0049eaceacdc'; -- Paturia
UPDATE public.stops SET lat = 23.759991, lng = 90.383934, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = '76026a4d-eadb-4b8c-8e2c-4c09a549aab3'; -- Khejur Bagan
UPDATE public.stops SET lat = 23.790983, lng = 90.375566, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '78773444-1ed6-5b9d-94cf-6abd599cbc5c'; -- Shewrapara
UPDATE public.stops SET lat = 23.739502, lng = 90.382630, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '78a281dd-cf16-5988-8d4b-519cc4c8701a'; -- City College
UPDATE public.stops SET lat = 24.245830, lng = 90.517674, coord_confidence = 'verified', coord_source = 'manual_verified: Bormi Bazar' WHERE id = '792e2684-7efb-501f-b7ba-572d70719e60'; -- Bormi
UPDATE public.stops SET lat = 23.732490, lng = 90.385141, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = '7eb6eb9c-0112-589d-993a-89e12951123d'; -- Nilkhet
UPDATE public.stops SET lat = 24.074226, lng = 90.220090, coord_confidence = 'verified', coord_source = 'manual_verified: Kaliakair Bypass, Dhaka-Tangail Hwy' WHERE id = '7f1e7a72-0790-4c69-aaae-ee55603c228a'; -- Kaliakair
UPDATE public.stops SET lat = 23.798732, lng = 90.343557, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '7fe2b6e5-65cb-517f-9f38-f7187472cb47'; -- Diabari (Beribadh)
UPDATE public.stops SET lat = 24.040612, lng = 90.236897, coord_confidence = 'needs_review', coord_source = 'manual_verified: Chandra Trimohoni, Dhaka-Tangail Hwy' WHERE id = '7ff129a8-793d-5de7-9070-74090260b9eb'; -- Chandra
UPDATE public.stops SET lat = 23.730079, lng = 90.407343, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = '81805053-c94d-5ab2-8d0e-43754ba3d5de'; -- Press Club
UPDATE public.stops SET lat = 23.745071, lng = 90.347500, coord_confidence = 'needs_review', coord_source = 'photon_consensus' WHERE id = '819f624d-e2e5-596b-a268-ac9d8f178057'; -- Komarganj
UPDATE public.stops SET lat = 23.762042, lng = 90.358903, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '8361826d-d713-58ac-b3d1-6ad8defa7694'; -- Shia Mosque
UPDATE public.stops SET lat = 23.820211, lng = 90.399438, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = '83a8f577-8c4a-56c5-8390-6644c30965c4'; -- Cantonment Signal Gate
UPDATE public.stops SET lat = 24.097759, lng = 90.422181, coord_confidence = 'needs_review', coord_source = 'manual_verified: Rajendrapur Chowrasta, Dhaka-Mymensingh Hwy' WHERE id = '85f394aa-50ed-43ca-bbe3-debea15052ff'; -- Rajendrapur
UPDATE public.stops SET lat = 23.821240, lng = 90.419494, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '869d02d4-2d3b-56d3-a99f-97bd0b138ad2'; -- Bishwa Road
UPDATE public.stops SET lat = 23.718851, lng = 90.424310, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '8717aa9d-3d15-548d-8a8e-e72a1c64a3d8'; -- Tikatuli
UPDATE public.stops SET lat = 23.706054, lng = 90.396663, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = '87364a19-600a-5359-b745-8b5ec4eacbaf'; -- Keraniganj
UPDATE public.stops SET lat = 24.002198, lng = 90.317781, coord_confidence = 'needs_review', coord_source = 'manual_verified: Konabari, Dhaka-Tangail Hwy, Gazipur' WHERE id = '8913c76e-a20a-58a7-ad4e-39267cffc7db'; -- Konabari
UPDATE public.stops SET lat = 23.729261, lng = 90.387857, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '89ba3c6e-8ec4-5a40-9bbe-38f359740fa8'; -- Eden College
UPDATE public.stops SET lat = 23.772971, lng = 90.367427, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '89e46eb9-0c47-5293-b1fb-051be1f3f2f0'; -- Shishu Mela
UPDATE public.stops SET lat = 23.734703, lng = 90.408208, coord_confidence = 'needs_review', coord_source = 'manual_verified: Kakrail Mor' WHERE id = '8a13af3f-081a-5109-a577-084ba8bd2e51'; -- Kakrail
UPDATE public.stops SET lat = 23.722142, lng = 90.325488, coord_confidence = 'verified_road', coord_source = 'interpolated' WHERE id = '8abba780-0612-5666-8d24-4345af829353'; -- Kharshur
UPDATE public.stops SET lat = 23.763181, lng = 90.378955, coord_confidence = 'verified_road', coord_source = 'interpolated' WHERE id = '8b198e2e-1879-59d9-98e2-cd6f828784ee'; -- Urojahaj Crossing
UPDATE public.stops SET lat = 23.811954, lng = 90.421294, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = '8ba390b7-e770-523e-85c9-ce04231f3c54'; -- Bashundhara
UPDATE public.stops SET lat = 23.860857, lng = 90.400375, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '8cf01d16-1771-59a9-91c3-eff892855d7a'; -- Jashimuddin
UPDATE public.stops SET lat = 23.656032, lng = 90.305082, coord_confidence = 'needs_review', coord_source = 'osm' WHERE id = '8e213919-9a70-56a1-8f7e-cfa831330baa'; -- Syedpur
UPDATE public.stops SET lat = 23.810322, lng = 90.363512, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '8e582a79-54a0-5d74-98d9-9ce9dc38e3a6'; -- Mirpur-6
UPDATE public.stops SET lat = 23.831643, lng = 90.424991, coord_confidence = 'needs_review', coord_source = 'osm' WHERE id = '8ffdd13a-31db-5f5e-877a-926c2ab03f14'; -- Khilkhet
UPDATE public.stops SET lat = 23.827268, lng = 90.356935, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '91245c1f-a2b3-5350-8bf3-706e2383d0aa'; -- Duaripara
UPDATE public.stops SET lat = 23.726699, lng = 90.412011, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '91bc10a7-cf8e-573e-b897-d45146d9b277'; -- Bangabandhu Avenue
UPDATE public.stops SET lat = 23.819130, lng = 90.415448, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '920703eb-5389-555d-ab04-cea68279cc4c'; -- Shewra
UPDATE public.stops SET lat = 23.734899, lng = 90.381440, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '9214094a-c772-5611-a76d-15d663b68560'; -- Dhaka College
UPDATE public.stops SET lat = 23.713925, lng = 90.405871, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = '9253e760-0ae6-58f8-8308-ab3d4ee033a2'; -- Nayabazar (2nd Buriganga Bridge)
UPDATE public.stops SET lat = 23.809649, lng = 90.361112, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '927e5119-2dd5-54e9-8194-8b4d10a43355'; -- Proshika
UPDATE public.stops SET lat = 23.819277, lng = 90.410154, coord_confidence = 'needs_review', coord_source = 'osm' WHERE id = '95b6bc2a-538a-576f-8786-b9c088481300'; -- Kurmitola General Hospital
UPDATE public.stops SET lat = 23.757260, lng = 90.361962, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = '97520910-aa56-5d13-99da-a13ab73c7ff4'; -- Mohammadpur
UPDATE public.stops SET lat = 23.780057, lng = 90.415357, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '989b6035-2967-5ecc-a18f-54fa119c5c4f'; -- Gulshan-1
UPDATE public.stops SET lat = 23.738953, lng = 90.389367, coord_confidence = 'needs_review', coord_source = 'photon_consensus' WHERE id = '99319f66-b351-587b-9de1-d419af54b322'; -- Rajmoni
UPDATE public.stops SET lat = 23.808368, lng = 90.368274, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '9a48e586-0e3c-5dca-8872-1fbdf506e885'; -- Mirpur-10
UPDATE public.stops SET lat = 23.732754, lng = 90.335525, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = '9af253f0-1b43-5172-a7ef-87b00fcd4678'; -- Ati Bazar
UPDATE public.stops SET lat = 23.868484, lng = 90.400510, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = '9afc5110-e110-5bd5-af3c-44140ea904f5'; -- Uttara
UPDATE public.stops SET lat = 23.682961, lng = 90.419588, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '9b7e526b-94de-51a3-8a5b-45ad55b52b51'; -- Ikuria
UPDATE public.stops SET lat = 23.819555, lng = 90.399190, coord_confidence = 'needs_review', coord_source = 'manual_verified: Zillur Rahman Flyover' WHERE id = '9bcbe97c-548d-5263-85a8-51910a523389'; -- Md. Zillur Rahman Flyover
UPDATE public.stops SET lat = 23.745071, lng = 90.347500, coord_confidence = 'needs_review', coord_source = 'photon_consensus' WHERE id = '9e0e0f19-671d-5798-b363-7db5f98566e1'; -- Bandura
UPDATE public.stops SET lat = 23.795833, lng = 90.388798, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '9e1a5dbb-929f-5699-875e-b3b3a97010cd'; -- Kochukhet
UPDATE public.stops SET lat = 23.751015, lng = 90.354102, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = '9e7c54bc-79e3-5f06-b7ff-42998841fefd'; -- Basila Bridge
UPDATE public.stops SET lat = 23.742234, lng = 90.426769, coord_confidence = 'needs_review', coord_source = 'photon_consensus' WHERE id = '9edb3a0b-aa74-59ed-88ab-5b0e7c835918'; -- Khilgaon
UPDATE public.stops SET lat = 23.710712, lng = 90.402934, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = '9fd9740d-87d5-5558-a9bd-f4f2d7088767'; -- Babubazar
UPDATE public.stops SET lat = 23.927326, lng = 90.548445, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'a0002160-c0bb-5b4b-8d2b-6fac92a4e716'; -- Kapasia
UPDATE public.stops SET lat = 23.781637, lng = 90.404175, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'a21b816b-003c-5151-a224-028583d4f498'; -- Titumir College
UPDATE public.stops SET lat = 23.780159, lng = 90.354283, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = 'a3955ebe-596b-50cc-8e75-0e578e83976d'; -- Darussalam
UPDATE public.stops SET lat = 23.830586, lng = 90.350891, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'a397ca4b-db94-59cd-b9ca-9bbad40fb72d'; -- Eastern Housing
UPDATE public.stops SET lat = 23.727834, lng = 90.419255, coord_confidence = 'verified', coord_source = 'manual_verified: Hirajheel / Shapla Chattar, Motijheel' WHERE id = 'a3a37ea9-4fa3-5f3c-a5aa-f07c90edaa0b'; -- Motijheel (Hirajheel)
UPDATE public.stops SET lat = 23.635710, lng = 90.345044, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'a4f947cf-bcaa-5c54-a262-e4d75d23af22'; -- Mawa Ferry Ghat
UPDATE public.stops SET lat = 23.812189, lng = 90.346899, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'a522c1e5-f9db-56ab-8ff6-3199c5d32bd5'; -- Mirpur (Zoo)
UPDATE public.stops SET lat = 24.156098, lng = 90.125407, coord_confidence = 'auto_matched', coord_source = 'photon_orphan' WHERE id = 'a69a7dde-0509-5ef1-8cf4-64079833d8e8'; -- Takarpur
UPDATE public.stops SET lat = 23.868505, lng = 90.366469, coord_confidence = 'needs_review', coord_source = 'manual_verified: Diabari Metro/Terminal' WHERE id = 'a6c4e71a-1986-56a6-9b31-31e8ce95e99b'; -- Diabari
UPDATE public.stops SET lat = 23.905762, lng = 90.399032, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'a7c1f173-634c-5568-a597-3c8e7a792c39'; -- Cherag Ali
UPDATE public.stops SET lat = 23.903152, lng = 90.214901, coord_confidence = 'needs_review', coord_source = 'manual_verified: Dhamrai Bus Stand, Dhaka-Aricha Hwy' WHERE id = 'a7ce9d1b-aff0-5e05-98ac-0330cfbca667'; -- Dhamrai
UPDATE public.stops SET lat = 24.212954, lng = 90.415397, coord_confidence = 'needs_review', coord_source = 'manual_verified: Mawna Chowrasta, Dhaka-Mymensingh Hwy' WHERE id = 'a8094ebc-856c-56f2-8e62-d1dbae7bc504'; -- Maona Chowrasta
UPDATE public.stops SET lat = 23.774171, lng = 90.340120, coord_confidence = 'interpolated', coord_source = 'interpolated' WHERE id = 'a83fdf0c-21e2-530b-886d-442a4d99d2d1'; -- Agla Bazar
UPDATE public.stops SET lat = 23.809623, lng = 90.358021, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'a8643f86-773f-556e-9ab1-f2e2b9dac6d0'; -- Shialbari
UPDATE public.stops SET lat = 23.699360, lng = 90.401828, coord_confidence = 'needs_review', coord_source = 'manual_verified: Kadamtali Mor, Keraniganj' WHERE id = 'a9752d4b-5ef8-5d5b-814e-ba04aaf30be5'; -- Kadamtali
UPDATE public.stops SET lat = 23.871878, lng = 90.400358, coord_confidence = 'needs_review', coord_source = 'photon_consensus' WHERE id = 'a9972fc5-3d8d-5820-8156-2331eaba4fa8'; -- House Building
UPDATE public.stops SET lat = 23.789778, lng = 90.324786, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'a9d04aa1-f14b-56fa-8087-b7e24635e32f'; -- Amin Bazar
UPDATE public.stops SET lat = 23.797491, lng = 90.423644, coord_confidence = 'needs_review', coord_source = 'manual_verified: Natun Bazar, Progati Sarani' WHERE id = 'aa1c931d-135a-5c40-b3f6-684210c7ee69'; -- Natun Bazar
UPDATE public.stops SET lat = 23.724595, lng = 90.411918, coord_confidence = 'needs_review', coord_source = 'photon_consensus' WHERE id = 'aa6213bc-5ae9-5145-9c8e-e23c4d94a57a'; -- Gulistan
UPDATE public.stops SET lat = 23.724903, lng = 90.428708, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = 'aa87fe55-f063-5b16-b29b-9b3892153b61'; -- TT Para
UPDATE public.stops SET lat = 23.913166, lng = 90.264222, coord_confidence = 'verified', coord_source = 'manual_verified: Nabinagar National Memorial Mor' WHERE id = 'aa8e5f3b-6828-564d-8872-4ea8ee0e1400'; -- Nabinagar (Savar)
UPDATE public.stops SET lat = 23.874257, lng = 90.400353, coord_confidence = 'needs_review', coord_source = 'osm' WHERE id = 'aa9e7278-3510-5598-9468-966ced8043fc'; -- Mascot Plaza
UPDATE public.stops SET lat = 23.754698, lng = 90.415544, coord_confidence = 'needs_review', coord_source = 'osm' WHERE id = 'aab08c2f-eafd-5aeb-9238-95ef1eac6e36'; -- Abul Hotel
UPDATE public.stops SET lat = 23.798508, lng = 90.423916, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'aad78931-d03c-502f-951b-3cfaceb8575f'; -- Notun Bazar
UPDATE public.stops SET lat = 23.817705, lng = 90.370676, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'aae76793-1060-5610-89e6-16feaf180027'; -- Mirpur-11/2
UPDATE public.stops SET lat = 23.726344, lng = 90.422813, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = 'ab53d85f-209e-557b-88d0-cc1a9c775f03'; -- Bangladesh Bank
UPDATE public.stops SET lat = 23.692019, lng = 90.547535, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'ab70a355-b4b0-5e3a-a1b7-00cb89e20186'; -- Madanpur
UPDATE public.stops SET lat = 23.760587, lng = 90.362653, coord_confidence = 'verified', coord_source = 'manual_verified: Shia Mosque Mor, Mohammadpur' WHERE id = 'af8ed44a-cc5b-5da3-8c63-b0cc13c9e772'; -- Mohammadpur Shia Mosque
UPDATE public.stops SET lat = 23.706221, lng = 90.521071, coord_confidence = 'needs_review', coord_source = 'osm' WHERE id = 'b0887fdc-761a-5a7f-b811-07668451b66b'; -- Kanchpur
UPDATE public.stops SET lat = 23.812571, lng = 90.349026, coord_confidence = 'verified', coord_source = 'manual_verified: Mirpur National Zoo Main Gate' WHERE id = 'b11aeb69-a94e-5940-93ed-5c7c429cacce'; -- Zoo
UPDATE public.stops SET lat = 23.730794, lng = 90.419751, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'b2336a96-d875-51b7-a288-e97a68c926fb'; -- Arambagh
UPDATE public.stops SET lat = 23.791200, lng = 90.399772, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'b34f5c32-9fca-50b6-b0b8-9298ef599b8d'; -- Sainik Club
UPDATE public.stops SET lat = 23.876288, lng = 90.394658, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = 'b3b297ab-e71f-5b04-b244-532ff40644fa'; -- Uttara (Raniganj)
UPDATE public.stops SET lat = 23.732681, lng = 90.428550, coord_confidence = 'needs_review', coord_source = 'photon_consensus' WHERE id = 'b4004dce-abbf-557b-80b7-cb6f412266f6'; -- Sultana Kamal Bridge
UPDATE public.stops SET lat = 23.731961, lng = 90.429918, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = 'b4756cf2-a8bb-56ff-bcf7-0b1e53aaa868'; -- Mugda
UPDATE public.stops SET lat = 23.913180, lng = 90.319529, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'b538ead8-1702-5ffe-a388-024d16829901'; -- Jirabo
UPDATE public.stops SET lat = 23.894447, lng = 90.348857, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = 'ba7ffdae-6c8f-5019-a7e5-52f2ba0310a7'; -- Ashulia
UPDATE public.stops SET lat = 23.836098, lng = 90.359723, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'baf44a1b-5ae1-5e84-a743-b61ad227c39b'; -- Mirpur DOHS
UPDATE public.stops SET lat = 23.813873, lng = 90.390325, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'bb785096-f9fd-5a80-98bf-0e1fd0b0b615'; -- Bhashantek
UPDATE public.stops SET lat = 23.989184, lng = 90.317435, coord_confidence = 'needs_review', coord_source = 'photon_consensus' WHERE id = 'bbf958a9-dad2-5e1e-a809-4a43b6285c74'; -- Kashimpur
UPDATE public.stops SET lat = 23.745071, lng = 90.347500, coord_confidence = 'needs_review', coord_source = 'photon_consensus' WHERE id = 'bd51848b-1818-515a-8b42-58f1ead6a3f1'; -- Baruakhali
UPDATE public.stops SET lat = 23.815669, lng = 90.366127, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = 'bd58216e-570f-535e-90bd-6344cd1e7e0a'; -- Mirpur-11
UPDATE public.stops SET lat = 23.697505, lng = 90.345485, coord_confidence = 'needs_review', coord_source = 'photon_consensus' WHERE id = 'bde8460f-f932-580c-ab53-909cc0260bec'; -- Konakhola
UPDATE public.stops SET lat = 23.625164, lng = 90.498464, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'be7c631d-9d84-5bff-a64c-5ee5b9ee1164'; -- Chashara Bus Stand
UPDATE public.stops SET lat = 23.816618, lng = 90.366833, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'bf3cd318-bbc8-52d6-8c68-419d0c90ba31'; -- Mirpur 11.5
UPDATE public.stops SET lat = 23.803503, lng = 90.422474, coord_confidence = 'needs_review', coord_source = 'photon_consensus' WHERE id = 'bf61f62f-79ac-5c77-9541-f929d2d56817'; -- Pragati Sarani
UPDATE public.stops SET lat = 23.775656, lng = 90.409400, coord_confidence = 'needs_review', coord_source = 'photon_consensus' WHERE id = 'bf937efe-f2fc-547c-8192-8f6c6a00bd16'; -- Amulia Staff Quarter
UPDATE public.stops SET lat = 23.739767, lng = 90.420036, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'bfd35f24-4b81-5e16-bed5-aec7d81ea9a3'; -- Rajarbagh
UPDATE public.stops SET lat = 23.727321, lng = 90.421077, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'c0550e08-7f48-5273-b83c-4ab32d727104'; -- Motijheel (Shapla Chattar)
UPDATE public.stops SET lat = 24.132806, lng = 90.427993, coord_confidence = 'verified', coord_source = 'manual_verified: Hotapara, Dhaka-Mymensingh Hwy' WHERE id = 'c36673e1-7e62-58df-a2b5-7f9f5e549c8d'; -- Hotapara
UPDATE public.stops SET lat = 23.702478, lng = 90.453639, coord_confidence = 'needs_review', coord_source = 'manual_verified: Shanir Akhra, Dhaka-Chattogram Hwy' WHERE id = 'c376147f-afb8-5014-96ba-15253653d7d8'; -- Shanir Akhra
UPDATE public.stops SET lat = 23.745071, lng = 90.347500, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = 'c3c23cc6-6f07-54c9-810b-f9416f29a9df'; -- Boxnagar
UPDATE public.stops SET lat = 24.159691, lng = 90.421502, coord_confidence = 'needs_review', coord_source = 'manual_verified: Bagher Bazar, Dhaka-Mymensingh Hwy' WHERE id = 'c4334e87-6395-5ccb-85db-379a46f21ae1'; -- Bagher Bazar
UPDATE public.stops SET lat = 23.715545, lng = 90.429210, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = 'c5f39adf-fccf-500b-a938-4e6ce4f3f6c3'; -- Sayedabad
UPDATE public.stops SET lat = 23.749519, lng = 90.359304, coord_confidence = 'verified', coord_source = 'manual_verified: Basila Rd Mor, Mohammadpur' WHERE id = 'c62beb5c-b1ef-5ae0-9645-6bc900375043'; -- Mohammadpur (Basila Road)
UPDATE public.stops SET lat = 23.716118, lng = 90.421732, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'c6c3c547-3dcd-5053-9f26-354f1afbfdc4'; -- Mayor Mohammad Hanif Flyover
UPDATE public.stops SET lat = 23.819555, lng = 90.399190, coord_confidence = 'verified', coord_source = 'manual_verified: Zillur Rahman Flyover' WHERE id = 'c77e30f4-c0f6-5b1c-ab38-7e73873977aa'; -- Zillur Rahman Flyover
UPDATE public.stops SET lat = 23.660602, lng = 90.358598, coord_confidence = 'verified_road', coord_source = 'photon_orphan' WHERE id = 'c7acac62-486b-5cb0-9d07-baf058b33ab2'; -- Abdullahpur Jail
UPDATE public.stops SET lat = 23.823161, lng = 90.378447, coord_confidence = 'needs_review', coord_source = 'photon_consensus' WHERE id = 'c876b8ad-92e1-5749-b7ca-9d45d2fd04e2'; -- Kalshi
UPDATE public.stops SET lat = 23.794918, lng = 90.271215, coord_confidence = 'needs_review', coord_source = 'manual_verified: Hemayetpur Bus Stand, Dhaka-Aricha Hwy' WHERE id = 'ca6415af-2d03-59db-8184-8da3cc4b0d0f'; -- Hemayetpur
UPDATE public.stops SET lat = 23.836951, lng = 90.377218, coord_confidence = 'needs_review', coord_source = 'photon_consensus' WHERE id = 'cabec7c2-8fc5-5d90-a4f2-89463cc34b92'; -- Kalapani
UPDATE public.stops SET lat = 23.778626, lng = 90.562091, coord_confidence = 'verified', coord_source = 'manual_verified: Bhulta Gauchia, Dhaka-Sylhet Hwy' WHERE id = 'cb11b008-4a84-59a3-835d-b4f52fed8f47'; -- Bhulta
UPDATE public.stops SET lat = 23.819061, lng = 90.365232, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'cbeb72ee-21d8-5ac9-a5c5-3ec89d136217'; -- Purobi
UPDATE public.stops SET lat = 23.723420, lng = 90.432789, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'cce57e20-8b30-5d5c-9539-814650438dbd'; -- Maniknagar
UPDATE public.stops SET lat = 23.760080, lng = 90.370397, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'cdc27187-0dbf-5e90-9947-f6556f5ce0d3'; -- Mohammadpur (Asad Avenue)
UPDATE public.stops SET lat = 23.799803, lng = 90.475884, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'ceb0475f-e5ee-5f95-81cf-9d5b89fdb456'; -- Beraid
UPDATE public.stops SET lat = 23.696141, lng = 90.434305, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'cf3ab1ea-24af-5000-8139-30174197614c'; -- Jurain
UPDATE public.stops SET lat = 23.649922, lng = 90.605995, coord_confidence = 'needs_review', coord_source = 'manual_verified: Sonargaon (Mograpara) — note: A-432 homonym Hotel Sonargaon' WHERE id = 'd02c3ac8-cdcb-5e59-a7a5-4239ed7b7b88'; -- Sonargaon
UPDATE public.stops SET lat = 23.848133, lng = 90.405575, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = 'd22ba72e-588e-59a6-a306-4fab161e4b3a'; -- New Airport
UPDATE public.stops SET lat = 23.727959, lng = 90.414630, coord_confidence = 'needs_review', coord_source = 'photon_consensus' WHERE id = 'd28b08d2-41ce-5d87-b65e-08a41e06e233'; -- Stadium
UPDATE public.stops SET lat = 23.739317, lng = 90.383280, coord_confidence = 'verified', coord_source = 'manual_verified: Science Lab Mor, Mirpur Rd' WHERE id = 'd2da8c57-89ca-5373-ab3e-f66b8ed62c65'; -- Science Lab
UPDATE public.stops SET lat = 23.752762, lng = 90.378991, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'd4e11ecd-9e63-59fa-88d4-0fec4dd15f47'; -- Sukrabad
UPDATE public.stops SET lat = 23.685910, lng = 90.307712, coord_confidence = 'needs_review', coord_source = 'osm' WHERE id = 'd683f872-e4a6-529d-af62-ebdb9a72a991'; -- Ruhitpur
UPDATE public.stops SET lat = 23.725113, lng = 90.428603, coord_confidence = 'needs_review', coord_source = 'photon_consensus' WHERE id = 'd6c820d5-4ab4-58c9-bef5-d3c3f145c4c9'; -- T&T
UPDATE public.stops SET lat = 23.750621, lng = 90.380876, coord_confidence = 'needs_review', coord_source = 'interpolated' WHERE id = 'da1c662f-4112-558c-a632-b2e073c15a39'; -- Russel Square
UPDATE public.stops SET lat = 23.715746, lng = 90.467301, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'da354377-df75-5bb0-af02-cbe5db1d5660'; -- Konapara
UPDATE public.stops SET lat = 23.818460, lng = 90.367954, coord_confidence = 'verified_road', coord_source = 'interpolated' WHERE id = 'da5b9935-eb15-5048-9c55-11f32ec281d8'; -- Boikali Hotel
UPDATE public.stops SET lat = 23.798802, lng = 90.384964, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'da690dbe-a671-5eb3-8b4a-06516750ff80'; -- Mirpur-14
UPDATE public.stops SET lat = 23.717297, lng = 90.433685, coord_confidence = 'verified_road', coord_source = 'interpolated' WHERE id = 'db65431d-25c8-4f12-aaa1-b38ff548311a'; -- সায়েদাবাদ
UPDATE public.stops SET lat = 23.972345, lng = 90.264005, coord_confidence = 'needs_review', coord_source = 'manual_verified: Nandan Park, Nabinagar-Chandra Hwy' WHERE id = 'dc144740-a197-5818-8f5a-388db5338789'; -- Nandan Park
UPDATE public.stops SET lat = 23.752460, lng = 90.426683, coord_confidence = 'verified_road', coord_source = 'interpolated' WHERE id = 'dc20334c-2957-5891-9289-0b9a899c9e64'; -- Malibagh Chowdhury Para
UPDATE public.stops SET lat = 23.661606, lng = 90.456467, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'dc654182-8d19-53a3-8738-4a2b612b3242'; -- Pagla Bazar
UPDATE public.stops SET lat = 23.938184, lng = 90.271252, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = 'dcff5666-2688-5c66-b4c8-cb15d319ef72'; -- Baipail
UPDATE public.stops SET lat = 23.731478, lng = 90.426743, coord_confidence = 'auto_matched', coord_source = 'osm' WHERE id = 'de29490b-89f3-5add-82a0-fc277966c8fd'; -- Kamalapur Station
UPDATE public.stops SET lat = 23.761600, lng = 90.431239, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'deaddf97-cf4c-5100-a36b-dbd0c6ee4cf7'; -- Banasree
UPDATE public.stops SET lat = 24.116571, lng = 90.487592, coord_confidence = 'needs_review', coord_source = 'photon_consensus' WHERE id = 'e132b312-2414-4fbf-b5eb-692becf3d5c6'; -- Rajabari
UPDATE public.stops SET lat = 23.746810, lng = 90.398115, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'e46050f8-7ddb-5370-a366-a6a8d84be270'; -- Moghbazar
UPDATE public.stops SET lat = 23.739461, lng = 90.396048, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'e4c448d6-613f-58a6-92c6-3f0706220c76'; -- Shahbagh
UPDATE public.stops SET lat = 23.738699, lng = 90.391261, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'e60d5699-c8ba-5dad-95bc-f9e12a3a5e47'; -- Katabon
UPDATE public.stops SET lat = 23.980337, lng = 90.380800, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = 'e61fa382-9411-59cf-a147-d3bb4545a9e0'; -- Gazipur Chowrasta
UPDATE public.stops SET lat = 23.747466, lng = 90.545099, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'e6f28fec-1ec7-52ec-898d-f2e994b56cfa'; -- Borpa
UPDATE public.stops SET lat = 23.758547, lng = 90.383258, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'e781da71-b4fa-56e2-9afb-336f96571609'; -- Khamarbari
UPDATE public.stops SET lat = 23.725534, lng = 90.389113, coord_confidence = 'needs_review', coord_source = 'photon_consensus' WHERE id = 'e87a44c7-9d5c-5347-ad09-ef98661df4d1'; -- Palashi
UPDATE public.stops SET lat = 23.635710, lng = 90.345044, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'e9569193-e65b-5fe5-991b-f123bd184933'; -- Mawa Ghat
UPDATE public.stops SET lat = 23.740246, lng = 90.372049, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'eab7ea9d-f4b1-5e0f-8ff5-4159b166f8ca'; -- Jigatola
UPDATE public.stops SET lat = 23.728361, lng = 90.412474, coord_confidence = 'verified_road', coord_source = 'interpolated' WHERE id = 'eaf2c5cd-b2ce-5469-8103-95aed74c3f69'; -- UBL
UPDATE public.stops SET lat = 23.755970, lng = 90.375599, coord_confidence = 'needs_review', coord_source = 'photon_consensus' WHERE id = 'ec73700e-43c2-51c2-ab04-d00a8d7441a9'; -- Dhanmondi
UPDATE public.stops SET lat = 23.768330, lng = 90.391558, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'ec9f2a25-eb70-5647-84b1-ee559512e228'; -- Bijoy Sarani
UPDATE public.stops SET lat = 23.851081, lng = 90.407871, coord_confidence = 'verified', coord_source = 'manual_verified: Airport Bus Stand, Airport Rd' WHERE id = 'ed54e773-1233-5d20-b2d1-1dbabbd28f64'; -- Biman Bandar (Airport)
UPDATE public.stops SET lat = 23.701407, lng = 90.397633, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = 'edfa6173-deaa-5e09-935b-19d76b46db74'; -- Dhaleshwari
UPDATE public.stops SET lat = 23.784193, lng = 90.352670, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'eeae679e-6960-5ace-9c77-ca5bd790528d'; -- Bangla College
UPDATE public.stops SET lat = 23.710391, lng = 90.435204, coord_confidence = 'needs_review', coord_source = 'manual_verified: Jatrabari Chowrasta' WHERE id = 'eef34ab8-3efa-54c7-9b46-05ba31cca04f'; -- Jatrabari
UPDATE public.stops SET lat = 23.989198, lng = 90.381941, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = 'f04d7cdb-292f-562e-b121-fe19ae261c2f'; -- Chowrasta
UPDATE public.stops SET lat = 23.827164, lng = 90.357211, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = 'f084da31-3d07-58bf-ac90-22b242f68542'; -- Mirpur Rupnagar
UPDATE public.stops SET lat = 23.811897, lng = 90.421179, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = 'f2f7c283-0e80-5645-a771-a922cf9fdb47'; -- Nadda
UPDATE public.stops SET lat = 23.706027, lng = 90.409375, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'f3c97ac2-df5d-5685-83a3-9ced46f49a8a'; -- Sadarghat
UPDATE public.stops SET lat = 23.746887, lng = 90.383272, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'f4a16db3-7d60-529c-b174-1e65fb01b70f'; -- Kalabagan
UPDATE public.stops SET lat = 23.806746, lng = 90.360856, coord_confidence = 'verified_road', coord_source = 'interpolated' WHERE id = 'f534dd69-960e-52b2-a53a-a2f51e79c2e7'; -- Proshika Mor
UPDATE public.stops SET lat = 23.825981, lng = 90.419873, coord_confidence = 'verified', coord_source = 'manual_verified: Shewra Bazar, Airport Rd' WHERE id = 'f55da70c-2ba3-52d3-9044-0160ab1f12db'; -- Shewra Bazar
UPDATE public.stops SET lat = 23.800866, lng = 90.356759, coord_confidence = 'needs_review', coord_source = 'photon_consensus' WHERE id = 'f6bac5b1-c9ab-5940-9a1a-8500c6b181ba'; -- Shah Ali Mazar
UPDATE public.stops SET lat = 24.026325, lng = 90.275333, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = 'f73fa9af-22da-5609-b458-766d1a1f84fc'; -- Shafipur
UPDATE public.stops SET lat = 23.722955, lng = 90.389997, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'f798a1dd-94b3-593e-96a2-c4d6640127f8'; -- Azimpur (Dhakeshwari)
UPDATE public.stops SET lat = 23.882104, lng = 89.971420, coord_confidence = 'verified', coord_source = 'manual_verified: Baniajuri, Dhaka-Aricha Hwy' WHERE id = 'f7aef605-e301-5be3-8494-aa2de3be494d'; -- Baniajuri
UPDATE public.stops SET lat = 23.710437, lng = 90.443572, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'f80f1345-23a0-5e2c-b870-652af2bd491f'; -- Kazla
UPDATE public.stops SET lat = 23.753361, lng = 90.414891, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = 'f8381118-407c-59e8-99f9-e273455e384b'; -- Mouchak (Flyover)
UPDATE public.stops SET lat = 23.728463, lng = 90.497056, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'f8524442-c016-5e08-bae3-e30076a5afc7'; -- Demra
UPDATE public.stops SET lat = 23.758440, lng = 90.389448, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = 'f8759092-4bb5-5092-bbe9-c43d902d4d4d'; -- Farmgate
UPDATE public.stops SET lat = 23.745877, lng = 90.394920, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'f9435807-ac88-5eee-b686-3b270fcd190f'; -- Bangla Motor
UPDATE public.stops SET lat = 23.827134, lng = 90.363592, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'fa35af9d-5869-53e3-8310-afc57853413d'; -- Pallabi (Mirpur-12)
UPDATE public.stops SET lat = 23.714494, lng = 90.381338, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'fa7a750a-d7b1-5fdc-947b-6a7271ae77b0'; -- Kamrangirchar (Beribadh)
UPDATE public.stops SET lat = 23.691629, lng = 90.428919, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'fb033e7a-7524-5ffb-9a67-792c354a4cbf'; -- Postogola
UPDATE public.stops SET lat = 23.803461, lng = 90.377801, coord_confidence = 'needs_review', coord_source = 'photon_consensus' WHERE id = 'fb18e824-2f26-5ca9-9862-dbba6ae4c998'; -- Bangabandhu College
UPDATE public.stops SET lat = 23.768774, lng = 90.369476, coord_confidence = 'verified', coord_source = 'manual_verified: College Gate, Mirpur Rd' WHERE id = 'fb745b98-7b1b-52dc-9c56-e2b482229469'; -- College Gate
UPDATE public.stops SET lat = 23.798459, lng = 90.353577, coord_confidence = 'needs_review', coord_source = 'manual_verified: Mirpur-1 Sony/Mazar Rd' WHERE id = 'fb8445cc-2981-57a6-95b5-e4207686f28d'; -- Mirpur-1
UPDATE public.stops SET lat = 24.111925, lng = 90.566336, coord_confidence = 'needs_review', coord_source = 'photon_consensus' WHERE id = 'fb96b287-b577-4545-af77-61cba41ec534'; -- Kapasia
UPDATE public.stops SET lat = 23.712612, lng = 90.428167, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'fc0ce28d-2ad7-5a9e-98c2-ebe9044b2dcb'; -- Janapath Mor
UPDATE public.stops SET lat = 24.002198, lng = 90.317781, coord_confidence = 'verified', coord_source = 'manual_verified: Konabari, Dhaka-Tangail Hwy, Gazipur' WHERE id = 'fc23c600-3e7d-484f-b806-52aee30d9176'; -- Konabari
UPDATE public.stops SET lat = 23.794524, lng = 90.400890, coord_confidence = 'verified', coord_source = 'manual_verified: Kakoli Mor, Airport Rd / Banani' WHERE id = 'fcc10a33-0240-4673-a7c9-15468d43c4d7'; -- Kakoli
UPDATE public.stops SET lat = 24.132806, lng = 90.427993, coord_confidence = 'verified', coord_source = 'manual_verified: Hotapara, Dhaka-Mymensingh Hwy' WHERE id = 'fd896d72-399d-467c-9898-f74e49938838'; -- Hotapara
UPDATE public.stops SET lat = 23.704319, lng = 90.421598, coord_confidence = 'verified', coord_source = 'manual_verified: Dhopkhola Mor, Gandaria' WHERE id = 'fe53a6d3-e999-5834-84ac-e81bd5b93340'; -- Dhopkhola
UPDATE public.stops SET lat = 23.696838, lng = 90.398279, coord_confidence = 'needs_review', coord_source = 'photon_consensus' WHERE id = 'fef33e32-a595-5bd1-a7d9-1f262cb34ed2'; -- Chunkutia
UPDATE public.stops SET lat = 23.812751, lng = 90.401702, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'ff03fe3a-79b5-52f8-b40e-c2a991aa52e7'; -- Staff Road
UPDATE public.stops SET lat = 23.722466, lng = 90.389738, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'ff04fe04-fd49-5606-a407-88e169e2b6a5'; -- Dhakeshwari Orphanage
UPDATE public.stops SET lat = 23.723435, lng = 90.405486, coord_confidence = 'verified_road', coord_source = 'photon_consensus' WHERE id = 'ff1ff537-44e9-4c7b-bc1b-9ce95245cd8a'; -- Fulbaria
UPDATE public.stops SET lat = 23.725296, lng = 90.390991, coord_confidence = 'verified_road', coord_source = 'osm' WHERE id = 'ff7f8aaf-fac1-50cc-be49-86709ddb3792'; -- BUET

COMMIT;
