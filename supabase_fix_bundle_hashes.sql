-- ==============================================================================
-- ShikshaEdge 2.0 — Corrective SQL for content_bundles SHA-256 Hashes
-- Verified against actual uploaded ZIPs in Supabase Storage (curriculum-bundles)
-- ==============================================================================

UPDATE public.content_bundles
SET sha256_hash = '848363293f53fe5245b173bdcabaf907d2b1b97b8efb10808b11625adc2bc333'
WHERE bundle_id = 'bundle_class_03_v1' AND class_id = 'class_3';

UPDATE public.content_bundles
SET sha256_hash = '9f159459234e26dcde5a6caff3d30533868cf8e09c97834606f1e9ae94bee419'
WHERE bundle_id = 'bundle_class_04_v1' AND class_id = 'class_4';

UPDATE public.content_bundles
SET sha256_hash = '822241a8d53c861e9ceda577d356993e0b01300e12e294e003fc07719ecdc628'
WHERE bundle_id = 'bundle_class_05_v1' AND class_id = 'class_5';

UPDATE public.content_bundles
SET sha256_hash = 'ac27119c5bc4131a1980901d27a529f9d943d7096d414bb1a6594117bfee2511'
WHERE bundle_id = 'bundle_class_06_v1' AND class_id = 'class_6';

UPDATE public.content_bundles
SET sha256_hash = '7c2854d6e273074dc7f6f6dded19fc8a69128588f4c694df6e2d543269c920d3'
WHERE bundle_id = 'bundle_class_07_v1' AND class_id = 'class_7';

SELECT bundle_id, class_id, file_size_bytes, sha256_hash, status
FROM public.content_bundles
ORDER BY class_id;
