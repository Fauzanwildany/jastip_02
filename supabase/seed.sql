-- ========================================================
-- JASTIP ADMIN - DEVELOPMENT SEED DATA
-- ========================================================

-- Insert Sample Customers
INSERT INTO public.customers (id, name, phone_number, address, shipping_preference)
VALUES 
    ('a0000000-0000-0000-0000-000000000001', 'Siti Aisyah', '081234567890', 'Jl. Sudirman No. 45, Jakarta Selatan', 'JNE YES'),
    ('a0000000-0000-0000-0000-000000000002', 'Budi Santoso', '085712345678', 'Jl. Riau No. 12, Bandung', 'SiCepat BEST'),
    ('a0000000-0000-0000-0000-000000000003', 'Zahra Amalia', '087890123456', 'Pakuwon City Laguna Blok B-4, Surabaya', 'J&T Express'),
    ('a0000000-0000-0000-0000-000000000004', 'Dewi Sartika', '081398765432', 'Jl. Kaliurang KM 5, Yogyakarta', 'JNE Regular'),
    ('a0000000-0000-0000-0000-000000000005', 'Kevin Wijaya', '082155667788', 'Komplek Cemara Asri Blok G, Medan', 'SiCepat Cargo')
ON CONFLICT (id) DO NOTHING;

-- Insert Sample Trips
INSERT INTO public.trips (id, trip_name, destination, start_date, end_date, status)
VALUES 
    ('b0000000-0000-0000-0000-000000000001', 'Trip Jepang November 2026', 'Tokyo & Osaka, Jepang', '2026-11-01', '2026-11-07', 'active'),
    ('b0000000-0000-0000-0000-000000000002', 'Trip Korea Autumn 2026', 'Seoul, Korea Selatan', '2026-10-15', '2026-10-22', 'completed'),
    ('b0000000-0000-0000-0000-000000000003', 'Trip Bangkok Flash Sale', 'Bangkok, Thailand', '2026-11-20', '2026-11-25', 'packing')
ON CONFLICT (id) DO NOTHING;

-- Insert Sample Orders for Trip Jepang November 2026
INSERT INTO public.orders (id, trip_id, customer_id, item_name, screenshot_url, base_price, service_fee, risk_level, notes, live_date, status)
VALUES 
    (
        'c0000000-0000-0000-0000-000000000001',
        'b0000000-0000-0000-0000-000000000001',
        'a0000000-0000-0000-0000-000000000001',
        'Tas Coach Signature Canvas',
        'https://images.unsplash.com/photo-1584917865442-de89df76afd3?w=500',
        1500000.00,
        100000.00,
        'High Risk',
        'Warna Khaki Brown, minta struk asli & paper bag',
        '2026-11-01',
        'Bought'
    ),
    (
        'c0000000-0000-0000-0000-000000000002',
        'b0000000-0000-0000-0000-000000000001',
        'a0000000-0000-0000-0000-000000000001',
        'Sepatu New Balance 574 Grey (Size 38)',
        'https://images.unsplash.com/photo-1539185441755-769473a23570?w=500',
        900000.00,
        100000.00,
        'Normal',
        'Kotak sepatu jangan dipenyet, minta bubble wrap',
        '2026-11-02',
        'Bought'
    ),
    (
        'c0000000-0000-0000-0000-000000000003',
        'b0000000-0000-0000-0000-000000000001',
        'a0000000-0000-0000-0000-000000000002',
        'Tokyo Banana KitKat Box of 16',
        'https://images.unsplash.com/photo-1541781774459-bb2af2f05b55?w=500',
        175000.00,
        25000.00,
        'Fragile',
        'Beli di bandara Haneda atau Tokyo Station, exp minimal 3 bulan',
        '2026-11-01',
        'Pending'
    ),
    (
        'c0000000-0000-0000-0000-000000000004',
        'b0000000-0000-0000-0000-000000000001',
        'a0000000-0000-0000-0000-000000000003',
        'Shiseido Anessa Sunscreen Gold 60ml',
        'https://images.unsplash.com/photo-1522337360788-8b13dee7a37e?w=500',
        320000.00,
        40000.00,
        'Normal',
        'Kemasan terbaru 2026, beli di Matsumoto Kiyoshi',
        '2026-11-01',
        'Bought'
    ),
    (
        'c0000000-0000-0000-0000-000000000005',
        'b0000000-0000-0000-0000-000000000001',
        'a0000000-0000-0000-0000-000000000003',
        'Tumbler Starbucks Reserve Roastery Tokyo',
        'https://images.unsplash.com/photo-1514432324607-a09d9b4aefdd?w=500',
        450000.00,
        75000.00,
        'Fragile',
        'Warna Copper Rose Gold, edisi terbatas',
        '2026-11-02',
        'Pending'
    ),
    (
        'c0000000-0000-0000-0000-000000000006',
        'b0000000-0000-0000-0000-000000000001',
        'a0000000-0000-0000-0000-000000000004',
        'Boneka Pokemon Center Pikachu Kimono',
        'https://images.unsplash.com/photo-1607604276583-eef5d076aa5f?w=500',
        280000.00,
        50000.00,
        'Hard to Find',
        'Cari di Pokemon Center Mega Tokyo Ikebukuro',
        '2026-11-03',
        'Pending'
    )
ON CONFLICT (id) DO NOTHING;

-- Insert Sample Packing Details for Trip Jepang
INSERT INTO public.packing_details (id, trip_id, customer_id, final_weight, packing_status, packed_at)
VALUES 
    (
        'd0000000-0000-0000-0000-000000000001',
        'b0000000-0000-0000-0000-000000000001',
        'a0000000-0000-0000-0000-000000000001',
        2.50,
        'In Progress',
        NULL
    )
ON CONFLICT (trip_id, customer_id) DO NOTHING;

-- Insert Sample Order Packing Link
INSERT INTO public.order_packing (id, order_id, packing_detail_id, is_packed, packed_at)
VALUES 
    (
        'e0000000-0000-0000-0000-000000000001',
        'c0000000-0000-0000-0000-000000000001',
        'd0000000-0000-0000-0000-000000000001',
        true,
        timezone('utc'::text, now())
    ),
    (
        'e0000000-0000-0000-0000-000000000002',
        'c0000000-0000-0000-0000-000000000002',
        'd0000000-0000-0000-0000-000000000001',
        false,
        NULL
    )
ON CONFLICT (order_id, packing_detail_id) DO NOTHING;
