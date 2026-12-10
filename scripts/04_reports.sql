-- ============================================================
-- 04_reports.sql
-- Business intelligence reports + targeted data cleanup.
--
-- Requires (run in order first):
--   03_schema_ddl.sql
--   05_load_legacy_csv.sql
-- ============================================================


-- ============================================================
-- REPORT 1: Three-Table INNER JOIN
-- One row per invoice, showing which user and plan it belongs to.
-- ============================================================

SELECT
    U.user_name        AS "Name",
    P.plan_name        AS "Subscription Plan",
    I.invoice_amount   AS "Invoice Amount"
FROM Users    U
INNER JOIN Plans    P ON P.plan_id = U.plan_id
INNER JOIN Invoices I ON I.user_id = U.user_id
ORDER BY U.user_name, I.invoice_date;


-- ============================================================
-- REPORT 2: Orphaned Records (LEFT JOIN, IS NULL)
-- Users with no invoices at all (inactive customers).
-- ============================================================

SELECT
    U.user_id AS "ID",
    U.user_name AS "Name",
    U.user_email AS "Email",
    I.invoice_id AS "Invoice Id"
FROM Users    U
LEFT JOIN Invoices I ON I.user_id = U.user_id
WHERE I.invoice_id IS NULL
ORDER BY U.user_name;


-- ============================================================
-- REPORT 3: Total Revenue per Plan (HAVING > $1,000)
-- Only plans that cleared the $1,000 threshold are shown.
-- ============================================================

SELECT
    P.plan_name AS "Subscription Plan",
    SUM(I.invoice_amount) AS "Total Revenue"
FROM Plans    P
INNER JOIN Users    U ON U.plan_id = P.plan_id
INNER JOIN Invoices I ON I.user_id = U.user_id
GROUP BY P.plan_name
HAVING SUM(I.invoice_amount) > 1000
ORDER BY "Total Revenue" DESC;


-- ============================================================
-- REPORT 4: Top 5 Customers by Total Spend
-- Standard LIMIT 5 — no keyset pagination for this phase.
-- ============================================================

SELECT
    U.user_id AS "ID",
    U.user_name AS "Name",
    SUM(I.invoice_amount) AS "Total Spend"
FROM Users    U
INNER JOIN Invoices I ON I.user_id = U.user_id
GROUP BY U.user_id, U.user_name
ORDER BY "Total Spend" DESC
LIMIT 5;


-- ============================================================
-- CLEANUP 1: Resolve the 'Growht' typo in Plans
-- ============================================================
-- 'Growth' already exists as the canonical plan, so a spelling
-- correction to 'Growth' would violate plans_plan_name_key (UNIQUE).
-- Instead, relabel the typo row to 'Growth-Lite' — a distinct,
-- valid plan name.

UPDATE Plans
SET    plan_name = 'Growth-Lite'
WHERE  plan_id = (
           SELECT plan_id FROM Plans WHERE plan_name = 'Growht'
       )
RETURNING plan_id, plan_name;

-- ============================================================
-- CLEANUP 2: Remove invalid test invoice
-- ============================================================

DELETE FROM Invoices
WHERE invoice_id IN (
    SELECT invoice_id
    FROM Invoices
    WHERE invoice_code IN ('INV-9998', 'INV-9999')
)
RETURNING invoice_id, invoice_code, invoice_amount;