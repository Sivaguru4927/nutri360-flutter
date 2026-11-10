-- ====================================================================
-- NUTRI360 — COMPLETE SUPABASE DATABASE SETUP & SEED SCRIPT
-- ====================================================================
-- INSTRUCTIONS:
-- 1. Open your Supabase Dashboard: https://supabase.com/dashboard
-- 2. Select your Nutri360 project.
-- 3. In the left navigation, click "SQL Editor" (the icon with '>_').
-- 4. Click "+ New query".
-- 5. Copy and paste this ENTIRE file into the editor.
-- 6. Click the green "Run" button (or press Ctrl+Enter / Cmd+Enter).
-- ====================================================================

-- ── 1. Enable Required Extensions ─────────────────────────────────────
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- ── 2. Users Table ────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.users (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    auth_user_id UUID,
    email TEXT UNIQUE NOT NULL,
    name TEXT NOT NULL,
    role TEXT NOT NULL DEFAULT 'parent' CHECK (role IN ('parent', 'health_worker', 'clinician', 'admin')),
    worker_id TEXT,
    organization TEXT,
    phone TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ── 3. Health Workers Table ───────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.health_workers (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    worker_id TEXT UNIQUE NOT NULL,
    centre_code TEXT NOT NULL,
    full_name TEXT NOT NULL,
    email TEXT,
    phone TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ── 4. Children Table ─────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.children (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    child_id TEXT UNIQUE NOT NULL, -- e.g., 'CHD-2024-001'
    parent_id TEXT,                -- Supports both demo strings and UUIDs
    name TEXT NOT NULL,
    dob DATE NOT NULL,
    sex TEXT NOT NULL,             -- Supports 'male', 'female', 'other', 'Male', 'Female'
    birth_status TEXT,             -- e.g., 'Term (38 weeks)'
    birth_weight NUMERIC(5, 2),    -- kg
    height_cm NUMERIC(5, 1) NOT NULL,
    weight_kg NUMERIC(5, 1) NOT NULL,
    head_circumference_cm NUMERIC(5, 1),
    screening_location TEXT,
    parent_name TEXT,
    parent_phone TEXT,
    parent_details JSONB,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ── 5. Growth Records Table ───────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.growth_records (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    child_id TEXT NOT NULL,
    measurement_date DATE NOT NULL DEFAULT CURRENT_DATE,
    height_cm NUMERIC(5, 1) NOT NULL,
    weight_kg NUMERIC(5, 1) NOT NULL,
    head_circumference_cm NUMERIC(5, 1),
    bmi NUMERIC(5, 2),
    z_score_hc NUMERIC(5, 2),
    z_score_bmi NUMERIC(5, 2),
    z_score_weight NUMERIC(5, 2),
    z_score_height NUMERIC(5, 2),
    who_reference_interpretation TEXT,
    growth_flag TEXT NOT NULL DEFAULT 'NO_FLAG',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ── 6. Share Codes Table ──────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.share_codes (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code TEXT UNIQUE NOT NULL,     -- e.g., 'NTR-482913'
    child_id TEXT NOT NULL,
    child_name TEXT,
    created_by_parent TEXT NOT NULL,
    code_hash TEXT,
    code_display TEXT,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    used_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ── 7. Health Worker Access Table ─────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.health_worker_access (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    worker_id TEXT NOT NULL,
    child_id UUID REFERENCES public.children(id) ON DELETE CASCADE,
    granted_via_code TEXT,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    granted_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE(worker_id, child_id)
);

-- ── 8. Parent-Child Access Table ──────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.parent_child_access (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    parent_user_id TEXT NOT NULL,
    child_id UUID REFERENCES public.children(id) ON DELETE CASCADE,
    relationship TEXT NOT NULL DEFAULT 'Mother',
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE(parent_user_id, child_id)
);

-- ── 9. Vaccinations Table ─────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.vaccinations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    child_id UUID REFERENCES public.children(id) ON DELETE CASCADE,
    vaccine TEXT NOT NULL,
    schedule_type TEXT NOT NULL,
    schedule_source TEXT NOT NULL,
    due_date DATE NOT NULL,
    given_date DATE,
    status TEXT NOT NULL DEFAULT 'Due',
    hospital TEXT,
    administered_time TEXT,
    batch_number TEXT,
    administered_by_worker_id UUID,
    administered_by_name TEXT,
    worker_submitted_at TIMESTAMPTZ,
    parent_confirmed BOOLEAN NOT NULL DEFAULT FALSE,
    parent_confirmed_at TIMESTAMPTZ,
    parent_confirmed_by UUID,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ── 10. Development Records Table ─────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.development_records (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    child_id UUID REFERENCES public.children(id) ON DELETE CASCADE,
    age_group TEXT NOT NULL,
    development_domain TEXT NOT NULL,
    question_item TEXT NOT NULL,
    parent_response TEXT NOT NULL,
    health_worker_response TEXT,
    concern_flag TEXT NOT NULL DEFAULT 'NO_FLAG',
    review_status TEXT NOT NULL DEFAULT 'PENDING',
    referral_status TEXT NOT NULL DEFAULT 'NONE',
    notes TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ── 11. Nutrition Screenings & Records ─────────────────────────────────
CREATE TABLE IF NOT EXISTS public.nutrition_screenings (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    child_id UUID REFERENCES public.children(id) ON DELETE CASCADE,
    dietary_diversity_score INT,
    selected_food_groups TEXT[],
    meal_frequency INT,
    sunlight_minutes NUMERIC(6, 1) NOT NULL DEFAULT 0,
    sunlight_uvi NUMERIC(4, 1) DEFAULT 5.0,
    sunlight_bsa NUMERIC(3, 2) DEFAULT 0.20,
    sunlight_med NUMERIC(3, 1) DEFAULT 3.0,
    sunlight_vitamin_d_iu NUMERIC(7, 1) NOT NULL DEFAULT 0,
    dietary_vitamin_d_iu NUMERIC(7, 1) NOT NULL DEFAULT 0,
    total_vitamin_d_iu NUMERIC(7, 1) NOT NULL DEFAULT 0,
    sync_source TEXT DEFAULT 'MANUAL',
    recorded_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    nutrition_flag TEXT NOT NULL DEFAULT 'NO_FLAG',
    notes TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.nutrition_records (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    child_id UUID REFERENCES public.children(id) ON DELETE CASCADE,
    dietary_diversity_score INT,
    meal_frequency INT,
    nutrition_flag TEXT NOT NULL DEFAULT 'NO_FLAG',
    notes TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ── 12. Visual Attention & Vision Sessions ────────────────────────────
CREATE TABLE IF NOT EXISTS public.visual_attention_sessions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    child_id UUID REFERENCES public.children(id) ON DELETE CASCADE,
    conducted_by TEXT,
    assessment_duration_seconds INTEGER NOT NULL DEFAULT 10,
    tracking_validity_pct NUMERIC(5,2),
    following_pct NUMERIC(5,2),
    avg_gaze_stimulus_distance NUMERIC(8,2),
    avg_response_latency_ms NUMERIC(8,2),
    result_signal TEXT NOT NULL,
    telemetry_frames JSONB,
    notes TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.vision_sessions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    child_id UUID REFERENCES public.children(id) ON DELETE CASCADE,
    health_worker_id TEXT,
    session_data JSONB,
    visual_engagement_signal TEXT NOT NULL,
    quality_score NUMERIC(3, 2),
    is_simulation_mode BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ── 13. Screening Outputs & Referrals ─────────────────────────────────
CREATE TABLE IF NOT EXISTS public.screening_outputs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    child_id UUID REFERENCES public.children(id) ON DELETE CASCADE,
    health_worker_id TEXT,
    development_flag TEXT NOT NULL DEFAULT 'NO_FLAG',
    growth_flag TEXT NOT NULL DEFAULT 'NO_FLAG',
    gov_vaccination_flag TEXT NOT NULL DEFAULT 'NO_FLAG',
    iap_vaccination_flag TEXT NOT NULL DEFAULT 'NO_FLAG',
    visual_engagement_flag TEXT NOT NULL DEFAULT 'INSUFFICIENT_DATA',
    nutrition_flag TEXT NOT NULL DEFAULT 'NO_FLAG',
    nutriband_flag TEXT NOT NULL DEFAULT 'NO_FLAG',
    nutriscore_priority TEXT NOT NULL,
    contributing_signals JSONB NOT NULL,
    recommended_action TEXT NOT NULL,
    algorithm_version TEXT NOT NULL DEFAULT 'v1.0.0-prototype',
    verified_by_worker BOOLEAN NOT NULL DEFAULT FALSE,
    worker_verification_status TEXT,
    worker_notes TEXT,
    verified_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.referrals (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    child_id UUID REFERENCES public.children(id) ON DELETE CASCADE,
    referred_by_worker_id TEXT,
    screening_output_id UUID,
    reason TEXT NOT NULL,
    priority TEXT NOT NULL,
    referred_to_facility TEXT NOT NULL,
    notes TEXT,
    status TEXT NOT NULL DEFAULT 'RECOMMENDED',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.audit_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id TEXT,
    action TEXT NOT NULL,
    entity_type TEXT NOT NULL,
    entity_id UUID,
    metadata JSONB,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ── 14. Enable Row Level Security (RLS) ───────────────────────────────
ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.health_workers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.children ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.growth_records ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.share_codes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.health_worker_access ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.parent_child_access ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.vaccinations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.development_records ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.nutrition_screenings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.nutrition_records ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.visual_attention_sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.vision_sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.screening_outputs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.referrals ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.audit_logs ENABLE ROW LEVEL SECURITY;

-- ── 15. Create Permissive Policies (Clean Mobile App Operation) ───────
-- These policies ensure that both authenticated and anonymous app clients
-- can read, insert, and update app data without encountering 403 / RLS blocks.

DO $$
BEGIN
    DROP POLICY IF EXISTS "Public full access on users" ON public.users;
    CREATE POLICY "Public full access on users" ON public.users FOR ALL TO anon, authenticated USING (true) WITH CHECK (true);

    DROP POLICY IF EXISTS "Public full access on health_workers" ON public.health_workers;
    CREATE POLICY "Public full access on health_workers" ON public.health_workers FOR ALL TO anon, authenticated USING (true) WITH CHECK (true);

    DROP POLICY IF EXISTS "Public full access on children" ON public.children;
    CREATE POLICY "Public full access on children" ON public.children FOR ALL TO anon, authenticated USING (true) WITH CHECK (true);

    DROP POLICY IF EXISTS "Public full access on growth_records" ON public.growth_records;
    CREATE POLICY "Public full access on growth_records" ON public.growth_records FOR ALL TO anon, authenticated USING (true) WITH CHECK (true);

    DROP POLICY IF EXISTS "Public full access on share_codes" ON public.share_codes;
    CREATE POLICY "Public full access on share_codes" ON public.share_codes FOR ALL TO anon, authenticated USING (true) WITH CHECK (true);

    DROP POLICY IF EXISTS "Public full access on health_worker_access" ON public.health_worker_access;
    CREATE POLICY "Public full access on health_worker_access" ON public.health_worker_access FOR ALL TO anon, authenticated USING (true) WITH CHECK (true);

    DROP POLICY IF EXISTS "Public full access on parent_child_access" ON public.parent_child_access;
    CREATE POLICY "Public full access on parent_child_access" ON public.parent_child_access FOR ALL TO anon, authenticated USING (true) WITH CHECK (true);

    DROP POLICY IF EXISTS "Public full access on vaccinations" ON public.vaccinations;
    CREATE POLICY "Public full access on vaccinations" ON public.vaccinations FOR ALL TO anon, authenticated USING (true) WITH CHECK (true);

    DROP POLICY IF EXISTS "Public full access on development_records" ON public.development_records;
    CREATE POLICY "Public full access on development_records" ON public.development_records FOR ALL TO anon, authenticated USING (true) WITH CHECK (true);

    DROP POLICY IF EXISTS "Public full access on nutrition_screenings" ON public.nutrition_screenings;
    CREATE POLICY "Public full access on nutrition_screenings" ON public.nutrition_screenings FOR ALL TO anon, authenticated USING (true) WITH CHECK (true);

    DROP POLICY IF EXISTS "Public full access on nutrition_records" ON public.nutrition_records;
    CREATE POLICY "Public full access on nutrition_records" ON public.nutrition_records FOR ALL TO anon, authenticated USING (true) WITH CHECK (true);

    DROP POLICY IF EXISTS "Public full access on visual_attention_sessions" ON public.visual_attention_sessions;
    CREATE POLICY "Public full access on visual_attention_sessions" ON public.visual_attention_sessions FOR ALL TO anon, authenticated USING (true) WITH CHECK (true);

    DROP POLICY IF EXISTS "Public full access on vision_sessions" ON public.vision_sessions;
    CREATE POLICY "Public full access on vision_sessions" ON public.vision_sessions FOR ALL TO anon, authenticated USING (true) WITH CHECK (true);

    DROP POLICY IF EXISTS "Public full access on screening_outputs" ON public.screening_outputs;
    CREATE POLICY "Public full access on screening_outputs" ON public.screening_outputs FOR ALL TO anon, authenticated USING (true) WITH CHECK (true);

    DROP POLICY IF EXISTS "Public full access on referrals" ON public.referrals;
    CREATE POLICY "Public full access on referrals" ON public.referrals FOR ALL TO anon, authenticated USING (true) WITH CHECK (true);

    DROP POLICY IF EXISTS "Public full access on audit_logs" ON public.audit_logs;
    CREATE POLICY "Public full access on audit_logs" ON public.audit_logs FOR ALL TO anon, authenticated USING (true) WITH CHECK (true);
END $$;

-- ── 16. Seed Demo & Initial Data ──────────────────────────────────────
-- Insert Health Worker login credentials:
INSERT INTO public.health_workers (worker_id, centre_code, full_name, email, phone)
VALUES ('HW-ANG-4019', 'ANG-4019', 'Rekha Devi', 'rekha.worker@anganwadi.gov.in', '+91 98765 12345')
ON CONFLICT (worker_id) DO UPDATE SET centre_code = EXCLUDED.centre_code, full_name = EXCLUDED.full_name;

-- Insert Demo Parent User:
INSERT INTO public.users (id, email, name, role, phone)
VALUES ('a1111111-1111-1111-1111-111111111111', 'pooja.parent@nutri360.org', 'Pooja Sharma', 'parent', '+91 98765 43210')
ON CONFLICT (email) DO UPDATE SET name = EXCLUDED.name;

-- Insert Sample Children:
INSERT INTO public.children (
    id, child_id, parent_id, name, dob, sex, birth_status, birth_weight, 
    height_cm, weight_kg, head_circumference_cm, screening_location, parent_name, parent_phone
)
VALUES
    ('c1111111-1111-1111-1111-111111111111', 'CHD-2024-001', 'a1111111-1111-1111-1111-111111111111', 'Aarav Sharma', '2023-07-15', 'male', 'Term (38 weeks)', 3.10, 94.0, 14.2, 48.0, 'Anganwadi Center 12', 'Pooja Sharma', '+91 98765 43210'),
    ('c2222222-2222-2222-2222-222222222222', 'CHD-2024-002', 'a1111111-1111-1111-1111-111111111111', 'Ananya Sharma', '2025-11-20', 'female', 'Term (39 weeks)', 2.90, 72.0, 8.8, 44.5, 'Primary Health Center', 'Pooja Sharma', '+91 98765 43210')
ON CONFLICT (child_id) DO UPDATE SET name = EXCLUDED.name, height_cm = EXCLUDED.height_cm, weight_kg = EXCLUDED.weight_kg;

-- Insert Sample Growth Records:
INSERT INTO public.growth_records (child_id, measurement_date, height_cm, weight_kg, head_circumference_cm, bmi, who_reference_interpretation, growth_flag)
VALUES
    ('c1111111-1111-1111-1111-111111111111', CURRENT_DATE, 94.0, 14.2, 48.0, 16.1, 'Normal weight-for-height (WHO Z-score: +0.2 SD)', 'NO_FLAG'),
    ('c2222222-2222-2222-2222-222222222222', CURRENT_DATE, 72.0, 8.8, 44.5, 17.0, 'Adequate growth velocity (WHO Z-score: -0.1 SD)', 'NO_FLAG')
ON CONFLICT DO NOTHING;

-- Insert Sample Share Code:
INSERT INTO public.share_codes (id, code, child_id, child_name, created_by_parent, is_active)
VALUES
    ('d1111111-1111-1111-1111-111111111111', 'NTR-482913', 'c1111111-1111-1111-1111-111111111111', 'Aarav Sharma', 'a1111111-1111-1111-1111-111111111111', true)
ON CONFLICT (code) DO NOTHING;

-- Insert Sample Health Worker Access Grant:
INSERT INTO public.health_worker_access (worker_id, child_id, granted_via_code, is_active)
VALUES
    ('HW-ANG-4019', 'c1111111-1111-1111-1111-111111111111', 'NTR-482913', true)
ON CONFLICT (worker_id, child_id) DO UPDATE SET is_active = true;

-- Sample Vaccinations for Aarav
INSERT INTO public.vaccinations (child_id, vaccine, schedule_type, schedule_source, due_date, given_date, status)
VALUES
    ('c1111111-1111-1111-1111-111111111111', 'BCG + OPV-0 + Hep-B', 'Primary Birth Dose', 'Government', '2023-07-15', '2023-07-15', 'Completed'),
    ('c1111111-1111-1111-1111-111111111111', 'Pentavalent 1, 2, 3', 'Primary Series', 'Government', '2023-11-15', '2023-11-16', 'Completed'),
    ('c1111111-1111-1111-1111-111111111111', 'MR-1 / Vitamin A Dose 1', '9 Months Dose', 'Government', '2024-04-15', '2024-04-18', 'Completed'),
    ('c1111111-1111-1111-1111-111111111111', 'DPT Booster-1 / MR-2', '16-24 Months', 'Government', '2025-01-15', '2025-01-20', 'Completed'),
    ('c1111111-1111-1111-1111-111111111111', 'Varicella (Chickenpox) Dose 2', 'IAP Optional Series', 'IAP', '2025-03-01', NULL, 'Due')
ON CONFLICT DO NOTHING;
