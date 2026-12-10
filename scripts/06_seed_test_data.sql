-- ============================================================
-- 06_seed_test_data.sql
-- Supplementary test fixtures. Run AFTER 05_load_legacy_csv.sql.
--
-- These are NOT production seed data. They exist so:
--   * 04_reports.sql cleanup statements (UPDATE/DELETE) have
--     a valid, unambiguous target,
--   * the orphan-user LEFT JOIN report is guaranteed to
--     return at least one row regardless of CSV contents.
--
-- All FK lookups are by name/email — no hard-coded IDs.
-- ============================================================
BEGIN;
-- ---------- 1. Misspelled plan (target of 04_reports UPDATE) ----------
INSERT INTO Plans (plan_name, plan_price)
VALUES ('Enterprize', 249.99) -- deliberate misspelling of 'Enterprise'
    ON CONFLICT (plan_name) DO NOTHING;
-- ---------- 2. Disposable invoice (target of 04_reports DELETE) ----------
-- Anchored to a real user if one exists, so the FK holds.
INSERT INTO Invoices (
        invoice_code,
        invoice_date,
        invoice_amount,
        user_id
    )
SELECT 'INV-TEST-9999',
    '2025-01-01',
    0.00,
    u.user_id
FROM Users u
WHERE u.user_email = (
        SELECT MIN(user_email)
        FROM Users
    ) ON CONFLICT (invoice_code) DO NOTHING;
-- ---------- 3. Guaranteed orphan user (for LEFT JOIN IS NULL report) ----------
-- Distinctive email so it can never collide with real CSV data.
INSERT INTO Users (user_name, user_email, plan_id)
SELECT 'Orphan Test User',
    'orphan_test_user@example.com',
    (
        SELECT plan_id
        FROM Plans
        ORDER BY plan_id
        LIMIT 1
    )
WHERE EXISTS (
        SELECT 1
        FROM Plans
    ) ON CONFLICT (user_email) DO NOTHING;
-- ---------- 4. (Optional) extra invoices to guarantee HAVING > 1000 ----------
-- Only needed if the CSV doesn't already push any single plan past $1,000.
-- Adds 6 × $199.99 = $1,199.94 to whichever user is first on 'Enterprise'.
-- INSERT INTO Invoices (invoice_code, invoice_date, invoice_amount, user_id)
-- SELECT
--     'INV-BOOST-' || LPAD(g::text, 4, '0'),
--     DATE '2025-01-01' + (g * INTERVAL '1 month'),
--     199.99,
--     u.user_id
-- FROM generate_series(1, 6) AS g
-- CROSS JOIN (
--     SELECT u.user_id
--     FROM Users u
--     INNER JOIN Plans p ON p.plan_id = u.plan_id
--     WHERE p.plan_name = 'Enterprise'
--     ORDER BY u.user_id
--     LIMIT 1
-- ) u
-- ON CONFLICT (invoice_code) DO NOTHING;
COMMIT;