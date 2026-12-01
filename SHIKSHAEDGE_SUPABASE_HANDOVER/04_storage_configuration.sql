-- ==============================================================================
-- ShikshaEdge — 04: Storage Bucket & Content Bundle Policies
-- ==============================================================================

INSERT INTO storage.buckets (id, name, public)
VALUES ('curriculum-bundles', 'curriculum-bundles', false)
ON CONFLICT (id) DO NOTHING;

DROP POLICY IF EXISTS "Authenticated users read curriculum bundles" ON storage.objects;
CREATE POLICY "Authenticated users read curriculum bundles"
  ON storage.objects
  FOR SELECT
  TO authenticated
  USING (bucket_id = 'curriculum-bundles');

-- Uploads, updates, and deletions remain restricted to service_role (admins).
-- Storage path convention:
--   class_03/v1.0.0/class_03.zip  (legacy)
--   class_03/v1.1.0/class_03.zip  (trilingual quizzes: en/kn/hi)
--   class_03/v1.2.0/class_03.zip  (trilingual + offline ElevenLabs revision MP3s)
