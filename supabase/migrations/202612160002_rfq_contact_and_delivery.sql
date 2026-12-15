-- FindIt Gambia: preserve RFQ delivery preferences and keep buyer contact details private.
-- Review against the live schema before applying. Safe to run more than once.

ALTER TABLE public.rfqs
  ADD COLUMN IF NOT EXISTS delivery_preference text;

CREATE TABLE IF NOT EXISTS public.rfq_private_contacts (
  rfq_id uuid PRIMARY KEY REFERENCES public.rfqs(id) ON DELETE CASCADE,
  buyer_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  contact_name text NOT NULL,
  contact_details text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.rfq_private_contacts ENABLE ROW LEVEL SECURITY;

DO $$ BEGIN
  CREATE POLICY "Buyer manages own RFQ contact details"
    ON public.rfq_private_contacts
    FOR ALL TO authenticated
    USING (buyer_id = auth.uid())
    WITH CHECK (buyer_id = auth.uid());
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

GRANT SELECT, INSERT, UPDATE, DELETE ON public.rfq_private_contacts TO authenticated;
GRANT UPDATE ON public.rfqs TO authenticated;
