# SaaS Anomaly Resolution & Schema Migration Project

## Overview

As **Nexus Commerce Solutions** grew, its original billing system began breaking down. All customer profiles, subscription plans, and billing history were stored together in one large flat spreadsheet-style table. While simple at first, this setup created duplicate information, data entry mistakes, and unreliable financial reporting.

This project redesigns that legacy billing setup into a clean, well-organized **PostgreSQL** database. It documents the root causes of the legacy data problems, delivers a visual database blueprint, builds and migrates the redesigned structure, imports the historical billing data, and provides ready-to-use business reports for Product Management and Finance.

---

## The Business Problem

Storing customers, subscription plans, and invoices in a single flat table caused three major day-to-day operational issues:

1. **Error-Prone Updates (Update Anomalies):** Customer details and plan prices were repeated on every single invoice row. Changing a plan price or fixing a customer email meant updating dozens—or eventually thousands—of rows. Missing even one row created conflicting records.
   - *Real example found in the data:* The **Growth** plan was misspelled as **Growht** on two rows, splitting one plan into two different names.
2. **Unable to Add New Plans or Customers Early (Insert Anomalies):** Because every row represented an invoice, the business could not add a brand-new subscription tier or register a new customer until that customer was billed.
3. **Accidental Data Loss (Delete Anomalies):** Deleting an invoice risked erasing the only record of a customer or a subscription plan.

### Additional Data-Quality Findings
During the review of the 50 historical billing records (covering January–June 2023), several non-structural data issues were also flagged for operations:
- **Test data mixed into billing records:** A `Test User` account appeared twice under the misspelled `Growht` plan, including a `$0.00` invoice (`INV-9999`) billed against a `$99.00` plan and a second test invoice (`INV-9998`).
- **Missing monthly bills:** Four customers (*Isabella Lee, James White, Olivia Baker,* and *Sophia Martinez*) had missing invoices for May 2023.

---

## The Solution: A Clean Three-Table Design

To eliminate duplication and protect data accuracy, the flat legacy file is split into **three dedicated tables**, where every piece of information is stored in one clear home (normalized through to BCNF):

| Table | Purpose | What It Stores |
| --- | --- | --- |
| **Plans** | Subscription catalog | Each plan's unique ID, name (*Starter*, *Growth*, *Enterprise*), and monthly price. Updating a price now requires editing just one record. |
| **Users** | Customer directory | Each customer's unique ID, name, unique email address, and the plan they subscribe to. Customers can now be registered before their first invoice. |
| **Invoices** | Financial billing history | Each invoice's unique ID, original legacy invoice code (e.g., `INV-1001`), billing date, billed amount, and the customer it belongs to. |

### How the Tables Connect
- **Plans → Users (One-to-Many):** One subscription plan can have many customers; each customer is linked to one plan.
- **Users → Invoices (One-to-Many):** One customer can have many invoices over time; each invoice belongs to one customer.

> **Why invoice amounts are stored separately from plan prices:** Recording the exact billed amount on each invoice preserves an accurate financial history. If a plan's price increases next year—or if a customer receives a discount—past invoices remain untouched.

You can view the full reasoning in the [Normalization Report](docs/01_normalization_report.md) and the visual blueprint in the [Normalized ERD (PDF)](docs/02_normalized_erd.pdf).

---

## Schema Migration (Preparing for Future Growth)

To demonstrate how the redesigned database can evolve safely without rebuilding from scratch, the setup script also runs a simulated migration that updates the live tables in one safe, all-or-nothing transaction:

- **Supports promotional discounts:** Adds a new `discount_code` field to **Invoices**.
- **Accommodates longer customer names:** Expands the allowed length of customer names in **Users** (from 100 to 150 characters).
- **Retires outdated fields:** Removes the deprecated `legacy_notes` field from **Users**.

---

## Business Intelligence Reports & Data Cleanup

Once the data is migrated, the reporting script (`scripts/04_reports.sql`) delivers four business insights along with two safe, targeted cleanup actions:

### Reports
1. **Customer & Billing Overview:** Brings customer names, their subscription plans, and each invoice amount together into one easy-to-read summary.
2. **Inactive Customers (Unbilled Accounts):** Finds registered customers who have never been invoiced, helping teams spot onboarding issues or missed billing.
3. **High-Performing Plans:** Calculates total revenue per subscription plan and filters for plans that have generated more than `$1,000` in total revenue.
4. **Top 5 Customers:** Ranks the five highest-spending customers by total invoiced amount.

### Targeted Data Cleanup
1. **Fix Plan Typo:** Corrects the misspelled `Growht` plan by renaming it to `Growth-Lite` (keeping it distinct from the existing `Growth` plan so no duplicate plan names occur).
2. **Remove Invalid Test Invoices:** Deletes only the specific test invoices (`INV-9998` and `INV-9999`) rather than clearing broader billing records.

---

## Project Structure

```text
.
├── docs/
│   ├── 01_normalization_report.md   # Executive analysis of anomalies and redesign plan
│   └── 02_normalized_erd.pdf        # Visual database blueprint (Lucidchart export)
├── scripts/
│   ├── 03_schema_ddl.sql            # Builds the 3 tables and runs the schema migration
│   ├── 04_reports.sql               # Business intelligence reports and targeted data cleanup
│   ├── 05_load_legacy_csv.sql       # Imports and splits the legacy CSV into the new tables
│   └── 06_seed_test_data.sql        # Optional test records for verifying edge-case reports
├── data/                            # Local dataset folder
│   ├── legacy_subscriptions.csv     # Original flat billing dataset (50 rows)
│   └── table-creation-successful.png # Verification screenshot from pgAdmin 4
├── Requirements.md                  # Original project brief and acceptance criteria
└── README.md                        # Project documentation (this file)
```

### Core Deliverables vs. Supporting Scripts
- **Core Deliverables:** `docs/01_normalization_report.md`, `docs/02_normalized_erd.pdf`, `scripts/03_schema_ddl.sql`, and `scripts/04_reports.sql`.
- **Data Migration & Testing Helpers:** `scripts/05_load_legacy_csv.sql` (loads the flat CSV cleanly into the new tables) and `scripts/06_seed_test_data.sql` (optionally adds sample edge cases—such as an unbilled customer—so every report can be verified locally).

---

## Tools Used

- **PostgreSQL (14+)** — Database system hosting the redesigned tables and running the reports.
- **pgAdmin 4 / psql** — Tools used to run and verify all database scripts locally.
- **Lucidchart** — Used to design and export the visual Entity Relationship Diagram (ERD).

---

## How to Run Locally

### Prerequisites
- PostgreSQL 14 or newer installed locally.
- Either **pgAdmin 4** (graphical interface) or the **psql** command-line tool.
- A local copy of `legacy_subscriptions.csv` (the `data/` folder is excluded from version control).

### Step-by-Step Setup

1. **Create or select a PostgreSQL database** (for example, `ecommerce`) in pgAdmin 4 or `psql`.
2. **Create the tables and apply the migration:**
   Run [`scripts/03_schema_ddl.sql`](scripts/03_schema_ddl.sql). This creates `Plans`, `Users`, and `Invoices`, then applies the simulated migration updates.
3. **Load the legacy billing data:**
   Open [`scripts/05_load_legacy_csv.sql`](scripts/05_load_legacy_csv.sql) and update the file path in the `COPY` step to point to your local `legacy_subscriptions.csv` file, then run the script. It imports the flat file into a temporary staging table, removes duplicates, distributes records into the three clean tables, and removes the temporary table.
   - *Tip:* If running from `psql`, you can use `\copy` instead of `COPY` so PostgreSQL reads directly from your local folder without server permission issues.
4. *(Optional)* **Add sample test scenarios:**
   Run [`scripts/06_seed_test_data.sql`](scripts/06_seed_test_data.sql) if you want extra non-production test data (including an unbilled "Orphan Test User" so the Inactive Customers report is guaranteed to show a result).
5. **Run business reports and cleanup:**
   Run [`scripts/04_reports.sql`](scripts/04_reports.sql) to view the four business intelligence reports and execute the targeted data cleanup statements.
