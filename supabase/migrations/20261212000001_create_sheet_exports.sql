-- ========================================================
-- JASTIP ADMIN - GOOGLE SHEETS EXPORT TRACKING TABLE
-- ========================================================

CREATE TABLE IF NOT EXISTS public.sheet_exports (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    trip_id UUID NOT NULL REFERENCES public.trips(id) ON DELETE CASCADE,
    google_email TEXT NOT NULL,
    spreadsheet_id TEXT NOT NULL,
    last_exported_at TIMESTAMPTZ,
    data_hash TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now()),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now()),
    CONSTRAINT uq_sheet_exports_trip_email UNIQUE (trip_id, google_email)
);

-- Indexes for sheet_exports
CREATE INDEX IF NOT EXISTS idx_sheet_exports_trip_id ON public.sheet_exports(trip_id);
CREATE INDEX IF NOT EXISTS idx_sheet_exports_google_email ON public.sheet_exports(google_email);

-- Apply updated_at trigger
DROP TRIGGER IF EXISTS trg_sheet_exports_updated_at ON public.sheet_exports;
CREATE TRIGGER trg_sheet_exports_updated_at
    BEFORE UPDATE ON public.sheet_exports
    FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

-- Enable Row Level Security (RLS)
ALTER TABLE public.sheet_exports ENABLE ROW LEVEL SECURITY;

-- Allow authenticated users (internal admin team) full access
CREATE POLICY "Admins have full access to sheet_exports"
    ON public.sheet_exports FOR ALL
    TO authenticated
    USING (true)
    WITH CHECK (true);
