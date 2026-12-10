-- ============================================================
-- 05_load_legacy_csv.sql
-- Load legacy_subscriptions.csv into the normalized schema.
--
-- Prerequisite: 03_schema_ddl.sql has been run.
--
-- Pattern: COPY -> staging -> dedupe/distribute.
-- The DISTINCT ON clauses resolve the redundancy in the
-- flat file (one plan price per plan, one name per email,
-- one row per invoice) exactly as the normalization report
-- argues must happen.
-- ============================================================
-- ---------- Step 1: staging table ----------
DROP TABLE IF EXISTS legacy_staging;
CREATE TABLE legacy_staging (
    record_id INTEGER,
    user_name VARCHAR(150),
    user_email VARCHAR(254),
    plan_name VARCHAR(100),
    plan_price NUMERIC(6, 2),
    invoice_id VARCHAR(30),
    invoice_date TIMESTAMPTZ,
    invoice_amount NUMERIC(6, 2)
);
-- ---------- Step 2: COPY the CSV ----------
--
-- psql CLI (client-side, works with any path you can read):
--   \copy legacy_staging FROM '/absolute/path/to/legacy_subscriptions.csv' WITH (FORMAT csv, HEADER true)
--
-- pgAdmin 4 Query Tool (server-side, path must be readable by the DB server):
--   COPY legacy_staging FROM '/absolute/path/to/legacy_subscriptions.csv' WITH (FORMAT csv, HEADER true);
--
-- If you see "could not open file", the path is server-side — put the
-- CSV where the postgres user can read it, or use \copy via psql.
COPY legacy_staging
FROM 'D:/Sprints/Intermediate_Level_AI_and_ML/Sprint-1/Mid-Sprint/data/legacy_subscriptions.csv' WITH (FORMAT csv, HEADER true);
-- ---------- Step 3: Plans ----------
-- One row per plan_name. If the CSV has conflicting prices,
-- DISTINCT ON picks the highest; the anomaly report already
-- documents that such conflicts exist.
INSERT INTO Plans (plan_name, plan_price)
SELECT DISTINCT ON (plan_name) plan_name,
    plan_price
FROM legacy_staging
WHERE plan_name IS NOT NULL
    AND plan_price IS NOT NULL
ORDER BY plan_name,
    plan_price DESC ON CONFLICT (plan_name) DO NOTHING;
-- ---------- Step 4: Users ----------
-- One row per email; resolve plan_id by joining on plan_name.
INSERT INTO Users (user_name, user_email, plan_id)
SELECT DISTINCT ON (s.user_email) s.user_name,
    s.user_email,
    p.plan_id
FROM legacy_staging s
    INNER JOIN Plans p ON p.plan_name = s.plan_name
WHERE s.user_email IS NOT NULL
    AND s.user_name IS NOT NULL
ORDER BY s.user_email,
    s.user_name ON CONFLICT (user_email) DO NOTHING;
-- ---------- Step 5: Invoices ----------
-- Resolve user_id by email; preserve legacy invoice_id as invoice_code.
INSERT INTO Invoices (
        invoice_code,
        invoice_date,
        invoice_amount,
        user_id
    )
SELECT DISTINCT ON (s.invoice_id) s.invoice_id,
    s.invoice_date,
    s.invoice_amount,
    u.user_id
FROM legacy_staging s
    INNER JOIN Users u ON u.user_email = s.user_email
WHERE s.invoice_id IS NOT NULL
    AND s.invoice_date IS NOT NULL
    AND s.invoice_amount IS NOT NULL
ORDER BY s.invoice_id,
    s.invoice_date DESC ON CONFLICT (invoice_code) DO NOTHING;
-- ---------- Step 6: cleanup ----------
-- Comment the DROP out if you want to inspect the staging data.
DROP TABLE legacy_staging;