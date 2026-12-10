-- ============================================================
-- PART 1: PRE-MIGRATION (LEGACY) STATE
-- ============================================================

CREATE TABLE IF NOT EXISTS Plans (
    plan_id SERIAL PRIMARY KEY,
    plan_name VARCHAR(100) UNIQUE NOT NULL,
	plan_price NUMERIC(6,2) NOT NULL CHECK (plan_price >= 0)
);

CREATE TABLE IF NOT EXISTS Users (
	user_id SERIAL PRIMARY KEY,
	user_name VARCHAR(100) NOT NULL,
	user_email VARCHAR(254) UNIQUE NOT NULL,
	plan_id INTEGER NOT NULL REFERENCES Plans(plan_id),
	legacy_notes TEXT
);

CREATE TABLE IF NOT EXISTS Invoices (
	invoice_id SERIAL PRIMARY KEY,
	invoice_code VARCHAR(30) UNIQUE,
	invoice_date TIMESTAMPTZ NOT NULL DEFAULT now(),
	invoice_amount NUMERIC(6,2) NOT NULL CHECK (invoice_amount >= 0),
	user_id INTEGER NOT NULL REFERENCES  Users(user_id)
);

-- ============================================================
-- PART 2: MIGRATION VIA ALTER TABLE
-- ============================================================

BEGIN;

ALTER TABLE Invoices
    ADD COLUMN IF NOT EXISTS discount_code VARCHAR(20);

ALTER TABLE Users
    ALTER COLUMN user_name TYPE VARCHAR(150);

ALTER TABLE Users
    DROP COLUMN IF EXISTS legacy_notes;

COMMIT;

