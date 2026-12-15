-- FindIt Gambia: company logo support. Review before applying to the existing project.
-- The existing product-images bucket remains private. This policy scope is limited
-- to objects under company-logos/<auth-user-id>/ and does not expose product files.

ALTER TABLE public.companies
  ADD COLUMN IF NOT EXISTS year_established integer;

DO $$ BEGIN
  CREATE POLICY "Public may read company logo objects"
    ON storage.objects FOR SELECT TO anon, authenticated
    USING (bucket_id = 'product-images' AND (storage.foldername(name))[1] = 'company-logos');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
  CREATE POLICY "Suppliers upload own company logos"
    ON storage.objects FOR INSERT TO authenticated
    WITH CHECK (
      bucket_id = 'product-images'
      AND (storage.foldername(name))[1] = 'company-logos'
      AND (storage.foldername(name))[2] = auth.uid()::text
    );
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
  CREATE POLICY "Suppliers update own company logos"
    ON storage.objects FOR UPDATE TO authenticated
    USING (
      bucket_id = 'product-images'
      AND (storage.foldername(name))[1] = 'company-logos'
      AND (storage.foldername(name))[2] = auth.uid()::text
    )
    WITH CHECK (
      bucket_id = 'product-images'
      AND (storage.foldername(name))[1] = 'company-logos'
      AND (storage.foldername(name))[2] = auth.uid()::text
    );
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
  CREATE POLICY "Suppliers delete own company logos"
    ON storage.objects FOR DELETE TO authenticated
    USING (
      bucket_id = 'product-images'
      AND (storage.foldername(name))[1] = 'company-logos'
      AND (storage.foldername(name))[2] = auth.uid()::text
    );
EXCEPTION WHEN duplicate_object THEN NULL; END $$;
