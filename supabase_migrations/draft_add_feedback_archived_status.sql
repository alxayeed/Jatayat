-- DRAFT ONLY — DO NOT RUN AGAINST LIVE SUPABASE WITHOUT EXPLICIT REVIEW & APPROVAL.
-- Adds the `archived` status to `public.feedback` so freshly fixed items (`fixed`)
-- stay distinct from previously fixed & released/communicated items (`archived`).

ALTER TABLE public.feedback
  DROP CONSTRAINT IF EXISTS feedback_status_check;

ALTER TABLE public.feedback
  ADD CONSTRAINT feedback_status_check CHECK (
    status IN ('open', 'in_review', 'fixed', 'archived', 'wont_fix', 'duplicate')
  );
