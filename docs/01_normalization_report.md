# Database Analysis, Anomalies, and Normalization Plan

## 1. Executive Summary

A review of the legacy subscription data shows that user, plan, and invoice information is stored together in a single flat table. This denormalized design produces update, insert, and delete anomalies. This report documents one or more examples of each, flags related data-quality issues, and sets out the plan to decompose the table into three normalized tables: `Users`, `Plans`, and `Invoices`. The target design satisfies Third Normal Form (3NF) and Boyce–Codd Normal Form (BCNF).

## 2. Anomalies in the Legacy Design

### 2.1 Insert Anomalies

- A new subscription plan cannot be recorded on its own. Every row in the legacy table represents a user-invoice pair, so a plan can only be added alongside an invoice, or with the user and invoice columns left as `NULL`.
- The same applies to a new user who has not yet been invoiced.

### 2.2 Update Anomalies

- User details (name, email) are repeated on every invoice row for that user.
- Plan details (name, price) are repeated on every invoice row for that plan.
- A single business change, such as a new plan price or a corrected email address, therefore requires modifying many rows. If any row is missed, the data becomes inconsistent. The redundancy also wastes storage.

**Evidence in the legacy data:** rows 15 and 40 record the plan name as `Growht` instead of `Growth`. The same plan is therefore stored under two spellings, which is the inconsistency this anomaly produces.

### 2.3 Delete Anomalies

- Deleting an invoice can erase the only record of a user.
- Deleting an invoice can erase the only record of a plan.

### 2.4 Additional Data-Quality Observations

The following issues are not normalization anomalies. They would persist after decomposition, but operations should be aware of them:

- Row 15 records `invoice_amount = 0` against a Growth plan whose `plan_price` is 99.
- The same test user appears twice, at rows 15 and 40.
- Month 5 invoicing is missing for Isabella Lee, James White, Olivia Baker, and Sophia Martinez (a data-completeness issue).

## 3. Normalization Plan

The legacy table will be decomposed into three tables, `Users`, `Plans`, and `Invoices`, and normalized through to BCNF.

## Normalized Database Structure

All table structures aim to remove all partial, transitive, and functional dependencies and maintain the appropriate table relations.

### 3.1 Entity Relationships

Entity relationships affect how tables are structured and linked. The following entity relationships have been identified:

- One user can have *one* subscription plan. But a subscription plan can have *many* users. Therefore, `Plans` has a one-to-many relationship with `Users`, and `Users` will have the `plan_id` as a foreign key reference.
- One user can have *many* subscription invoices. Therefore, `Users` has a one-to-many relationship with `Invoices`, and `Invoices` will have the `user_id` as a foreign key reference.

### 3.2 Step-by-Step Decomposition

| Step | Action | Result |
| --- | --- | --- |
| **1. First Normal Form (1NF)** | Confirm that every column holds a single atomic value, with no repeating groups or multi-valued fields. | The legacy table is in 1NF and is the starting point for decomposition. |
| **2. Identify entities** | Group columns by the real-world object they describe: `user_name`, `user_email` (user); `plan_name`, `plan_price` (plan); `invoice_id`, `invoice_date`, `invoice_amount` (invoice). | Three entities: `Users`, `Plans`, `Invoices`. |
| **3. Create a table per entity** | Give each table a serial surrogate primary key: `user_id`, `plan_id`, `invoice_id`. | Stable, non-null identifiers that are independent of business data. |
| **4. Assign attributes** | Place each legacy column in exactly one table. `Plans`: `plan_name`, `plan_price`. `Users`: `user_name`, `user_email`. `Invoices`: `invoice_date`, `invoice_amount`, and `invoice_name` (the legacy text ID, e.g. `INV-1003`, kept for traceability). | Each fact is stored once, so a plan price change touches one row instead of every subscription row. |
| **5. Add foreign keys** | `Users.plan_id` references `Plans.plan_id`; `Invoices.user_id` references `Users.user_id`. | Legacy relationships are preserved, and users and plans can now exist without an invoice. |
| **6. Verify Second Normal Form (2NF)** | Check each new table for partial dependencies. These can only occur when a primary key is composite. Every new table uses a single-column serial primary key, so no attribute can depend on only part of a key. | **All three tables are in 2NF.** |
| **7. Verify Third Normal Form (3NF)** | Check each new table for transitive dependencies, where a non-key attribute depends on another non-key attribute. `Users` holds only `plan_id`, so plan name and price cannot be determined by anything inside `Users`. Likewise, `Invoices` holds only `user_id`, so no user or plan details are repeated there. | **All three tables are in 3NF.** |
| **8. Boyce–Codd Normal Form (BCNF)** | For every functional dependency X determining Y, X must be a superkey. Each table's dependencies are checked in Section 3.3. | Every determinant is a candidate key. **All three tables are in BCNF.** |

### 3.3 BCNF Verification

| Table | Functional dependencies | Determinant is a candidate key? |
| --- | --- | --- |
| `Plans` | `plan_id` determines `plan_name` and `plan_price`. `plan_name` determines `plan_id` and `plan_price`. | Yes: `plan_id` is the primary key and `plan_name` is enforced as `UNIQUE`. |
| `Users` | `user_id` determines `user_name`, `user_email`, and `plan_id`. `user_email` determines `user_id`, `user_name`, and `plan_id`. | Yes: `user_id` is the primary key and `user_email` is enforced as `UNIQUE`. |
| `Invoices` | `invoice_id` determines `invoice_name`, `invoice_date`, `invoice_amount`, and `user_id`. `invoice_name` determines `invoice_id`, `invoice_date`, `invoice_amount`, and `user_id`. | Yes: `invoice_id` is the primary key and `invoice_name` is enforced as `UNIQUE`. |

The `UNIQUE` constraints are what make the alternate keys real. If the business treats `plan_name` or `user_email` as an identifier but the database does not enforce uniqueness, the corresponding dependency would have a non-key determinant, which violates BCNF.

## 4. Normalized Table Definitions

### 4.1 Plans

Holds subscription plan information only.

- `plan_id`: primary key; serial integer
- `plan_name`: `NOT NULL`, `UNIQUE`
- `plan_price`: `NOT NULL`

### 4.2 Users

Holds user information only.

- `user_id`: primary key; serial integer
- `user_name`: `NOT NULL`
- `user_email`: `NOT NULL`, `UNIQUE`
- `plan_id`: foreign key to `Plans.plan_id`

### 4.3 Invoices

Holds invoice information only. Legacy text invoice IDs (e.g. `INV-1003`) are stored in `invoice_name` to avoid data loss and preserve traceability. `invoice_id` is the true primary key.

`invoice_amount` is a snapshot taken at the time of invoicing. It is intentionally independent of `plan_price`, so no relationship between the two is modeled. This keeps invoices as historical financial records that are unaffected by later price changes and allows for adjustments such as discounts.

- `invoice_id`: primary key; serial integer
- `invoice_name`: `NOT NULL`, `UNIQUE`; legacy text identifier
- `invoice_date`: `NOT NULL`
- `invoice_amount`: `NOT NULL`
- `user_id`: foreign key to `Users.user_id`
