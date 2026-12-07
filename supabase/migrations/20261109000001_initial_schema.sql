-- ========================================================
-- JASTIP ADMIN - INITIAL DATABASE MIGRATION
-- Database: PostgreSQL (Supabase)
-- ========================================================

-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ========================================================
-- 1. TABLE: customers
-- ========================================================
CREATE TABLE IF NOT EXISTS public.customers (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name TEXT NOT NULL,
    phone_number TEXT UNIQUE NOT NULL,
    address TEXT,
    shipping_preference TEXT DEFAULT 'JNE Regular',
    created_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now()),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now())
);

-- Indexes for customers
CREATE INDEX IF NOT EXISTS idx_customers_phone ON public.customers(phone_number);
CREATE INDEX IF NOT EXISTS idx_customers_name ON public.customers(name);

-- ========================================================
-- 2. TABLE: trips
-- ========================================================
CREATE TABLE IF NOT EXISTS public.trips (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    trip_name TEXT NOT NULL,
    destination TEXT NOT NULL,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    status TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'packing', 'completed')),
    created_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now()),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now())
);

-- Indexes for trips
CREATE INDEX IF NOT EXISTS idx_trips_status ON public.trips(status);
CREATE INDEX IF NOT EXISTS idx_trips_start_date ON public.trips(start_date);

-- ========================================================
-- 3. TABLE: orders
-- ========================================================
CREATE TABLE IF NOT EXISTS public.orders (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    trip_id UUID NOT NULL REFERENCES public.trips(id) ON DELETE CASCADE,
    customer_id UUID NOT NULL REFERENCES public.customers(id) ON DELETE CASCADE,
    item_name TEXT NOT NULL,
    screenshot_url TEXT,
    base_price NUMERIC(15,2) NOT NULL DEFAULT 0 CHECK (base_price >= 0),
    service_fee NUMERIC(15,2) NOT NULL DEFAULT 0 CHECK (service_fee >= 0),
    risk_level TEXT NOT NULL DEFAULT 'Normal' CHECK (risk_level IN ('Normal', 'Fragile', 'High Risk', 'Hard to Find')),
    notes TEXT,
    live_date DATE NOT NULL DEFAULT CURRENT_DATE,
    status TEXT NOT NULL DEFAULT 'Pending' CHECK (status IN ('Pending', 'Bought', 'Out of Stock', 'Packed')),
    created_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now()),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now())
);

-- Indexes for orders
CREATE INDEX IF NOT EXISTS idx_orders_trip_id ON public.orders(trip_id);
CREATE INDEX IF NOT EXISTS idx_orders_customer_id ON public.orders(customer_id);
CREATE INDEX IF NOT EXISTS idx_orders_live_date ON public.orders(live_date);
CREATE INDEX IF NOT EXISTS idx_orders_status ON public.orders(status);

-- ========================================================
-- 4. TABLE: packing_details
-- ========================================================
CREATE TABLE IF NOT EXISTS public.packing_details (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    trip_id UUID NOT NULL REFERENCES public.trips(id) ON DELETE CASCADE,
    customer_id UUID NOT NULL REFERENCES public.customers(id) ON DELETE CASCADE,
    final_weight NUMERIC(10,2) DEFAULT 0.0 CHECK (final_weight >= 0),
    packing_status TEXT NOT NULL DEFAULT 'Pending' CHECK (packing_status IN ('Pending', 'In Progress', 'Completed')),
    packed_at TIMESTAMPTZ,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now()),
    CONSTRAINT uq_packing_trip_customer UNIQUE (trip_id, customer_id)
);

-- Indexes for packing_details
CREATE INDEX IF NOT EXISTS idx_packing_trip_id ON public.packing_details(trip_id);
CREATE INDEX IF NOT EXISTS idx_packing_customer_id ON public.packing_details(customer_id);

-- ========================================================
-- 5. TABLE: order_packing
-- ========================================================
CREATE TABLE IF NOT EXISTS public.order_packing (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    order_id UUID NOT NULL REFERENCES public.orders(id) ON DELETE CASCADE,
    packing_detail_id UUID NOT NULL REFERENCES public.packing_details(id) ON DELETE CASCADE,
    is_packed BOOLEAN NOT NULL DEFAULT FALSE,
    packed_at TIMESTAMPTZ,
    CONSTRAINT uq_order_packing UNIQUE (order_id, packing_detail_id)
);

-- Indexes for order_packing
CREATE INDEX IF NOT EXISTS idx_order_packing_order ON public.order_packing(order_id);
CREATE INDEX IF NOT EXISTS idx_order_packing_detail ON public.order_packing(packing_detail_id);

-- ========================================================
-- AUTOMATIC updated_at TRIGGER FUNCTION
-- ========================================================
CREATE OR REPLACE FUNCTION public.handle_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = timezone('utc'::text, now());
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Apply updated_at trigger to relevant tables
DROP TRIGGER IF EXISTS trg_customers_updated_at ON public.customers;
CREATE TRIGGER trg_customers_updated_at
    BEFORE UPDATE ON public.customers
    FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

DROP TRIGGER IF EXISTS trg_trips_updated_at ON public.trips;
CREATE TRIGGER trg_trips_updated_at
    BEFORE UPDATE ON public.trips
    FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

DROP TRIGGER IF EXISTS trg_orders_updated_at ON public.orders;
CREATE TRIGGER trg_orders_updated_at
    BEFORE UPDATE ON public.orders
    FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

DROP TRIGGER IF EXISTS trg_packing_details_updated_at ON public.packing_details;
CREATE TRIGGER trg_packing_details_updated_at
    BEFORE UPDATE ON public.packing_details
    FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

-- ========================================================
-- ROW LEVEL SECURITY (RLS) POLICIES
-- ========================================================
ALTER TABLE public.customers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.trips ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.packing_details ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.order_packing ENABLE ROW LEVEL SECURITY;

-- Allow authenticated users (internal admin team) full access
CREATE POLICY "Admins have full access to customers"
    ON public.customers FOR ALL
    TO authenticated
    USING (true)
    WITH CHECK (true);

CREATE POLICY "Admins have full access to trips"
    ON public.trips FOR ALL
    TO authenticated
    USING (true)
    WITH CHECK (true);

CREATE POLICY "Admins have full access to orders"
    ON public.orders FOR ALL
    TO authenticated
    USING (true)
    WITH CHECK (true);

CREATE POLICY "Admins have full access to packing_details"
    ON public.packing_details FOR ALL
    TO authenticated
    USING (true)
    WITH CHECK (true);

CREATE POLICY "Admins have full access to order_packing"
    ON public.order_packing FOR ALL
    TO authenticated
    USING (true)
    WITH CHECK (true);

-- ========================================================
-- STORAGE BUCKET CONFIGURATION
-- ========================================================
INSERT INTO storage.buckets (id, name, public)
VALUES ('order-screenshots', 'order-screenshots', true)
ON CONFLICT (id) DO NOTHING;

-- Storage policies: Anyone can read, Authenticated users can upload/update/delete
CREATE POLICY "Public read access for order screenshots"
    ON storage.objects FOR SELECT
    USING (bucket_id = 'order-screenshots');

CREATE POLICY "Authenticated admins can upload screenshots"
    ON storage.objects FOR INSERT
    TO authenticated
    WITH CHECK (bucket_id = 'order-screenshots');

CREATE POLICY "Authenticated admins can update screenshots"
    ON storage.objects FOR UPDATE
    TO authenticated
    USING (bucket_id = 'order-screenshots');

CREATE POLICY "Authenticated admins can delete screenshots"
    ON storage.objects FOR DELETE
    TO authenticated
    USING (bucket_id = 'order-screenshots');
