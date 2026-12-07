ALTER TABLE public.orders
ADD COLUMN IF NOT EXISTS item_weight_kg NUMERIC(10,3)
CHECK (item_weight_kg IS NULL OR item_weight_kg >= 0);
