# Project Overview

Nexus Commerce Solutions has experienced exponential growth, but our legacy billing infrastructure is failing under the load. Currently, all subscriber data, plan configurations, and invoicing records are stored in a single, flat table. This lack of normalization is actively harming our business operations and financial reporting.

The primary business problem is data redundancy leading to severe anomalies. Updating a plan's price requires modifying thousands of redundant rows, leading to critical data inconsistencies. We need to decompose this flat structure into atomic, normalized tables—moving from our current state into at least 2NF, keeping an eye toward BCNF for future scalability.

Success for this engagement entails a complete redesign of our data model. We require a normalized ERD, the DDL scripts to create the new database objects, and simulated ALTER TABLE migrations to prepare for deployment. Additionally, the Product Management team requires a robust set of DML queries to extract business intelligence from the new structure. Due to timeline constraints, you will use pgAdmin 4 to test your scripts locally before handing over the final deliverables.

## Proposed Technology Stack

- PostgreSQL
- pgAdmin 4
- psql CLI
- Lucidchart

## Scope of Work

| Header 1 | Header 2 |
| --- | --- |
| PostgreSQL | Analyze and Document Anomalies: Review the provided legacy legacy_subscriptions.csv table structure. Deliver a report (01_normalization_report.md) that explicitly identifies one update anomaly, one insert anomaly, and one delete anomaly present in the legacy design. Detail the step-by-step strategy to decompose the table from 1NF (ensuring all data is atomic) to 2NF. |
| Lucidchart | Design the ERD: Create a visual ERD (Entity Relationship Diagram) showing three distinct tables: Users, Plans, and Invoices. Each table must define a serial primary key and display foreign key relationships mapping Users to Plans, and Invoices to Users. |
| PostgreSQL | DDL Schema Creation: Write a DDL script (03_schema_ddl.sql) to create the three new tables. Provide explicit CREATE TABLE syntax for Plans, Users, and Invoices. Use serial for all ID columns to ensure auto-incrementing integers, and include basic constraints (NOT NULL for names, UNIQUE for emails). |
| PostgreSQL | Schema Migration via ALTER TABLE: In the 03_schema_ddl.sql script, write ALTER TABLE statements that simulate migrating a legacy schema. Specifically, add a new column 'discount_code' to the Invoices table, modify the Users table to increase the character length of a 'username' column, and drop a deprecated 'legacy_notes' column. |
| PostgreSQL | DML Reporting - Three-Table Join: In 04_reports.sql, write a DML SELECT query that uses an INNER JOIN across Users, Plans, and Invoices. Retrieve the User's name, the Plan's name, and the Invoice amount. Use a table alias for each table (e.g., U, P, I) to keep the query readable. |
| PostgreSQL | DML Reporting - Orphaned Records: In 04_reports.sql, write a SELECT query using a LEFT JOIN between Users and Invoices to find inactive users (users who have never been invoiced). The query must return users where the Invoice ID is NULL. |
| PostgreSQL | DML Reporting - Aggregation: In 04_reports.sql, calculate total revenue per plan. Use GROUP BY on the Plan name and the SUM() function on the invoice amount. Use a HAVING clause to only show plans that have generated more than $1,000 in total revenue. |
| PostgreSQL | DML Reporting - Top Customers: In 04_reports.sql, identify the top 5 highest-paying users. Use ORDER BY on the total invoice amount in DESC order, and apply LIMIT 5 to restrict the result set. Do not implement complex keyset pagination logic; a standard LIMIT is required for this phase. |
| PostgreSQL | DML Reporting - Data Cleanup: In 04_reports.sql, write one UPDATE statement to correct a spelling error in a plan name, and one DELETE statement to remove an invalid test invoice. Both statements MUST include a strict WHERE condition (WHERE clause) matching a specific ID to prevent accidental data loss. Do not use the truncate command, as we need targeted removals. |

## Acceptance Criteria

- Database scripts (DDL and DML) must execute without syntax errors in PostgreSQL 14+ via pgAdmin 4 or the psql CLI.
- The ERD document must be exported as a clear, readable PDF and conform to standard entity-relationship modeling notation.
- SQL code must use consistent indentation and capitalized keywords (e.g., SELECT, FROM, INNER JOIN).
- The normalization report must be written in clear, professional English markdown, suitable for executive stakeholder review.

## Expected Deliverables

- 01_normalization_report.md
- 02_normalized_erd.pdf
- 03_schema_ddl.sql
- 04_reports.sql

## Expected Submission Tree

```text
deliverables/
├── docs/
│   ├── 01_normalization_report.md
│   └── 02_normalized_erd.pdf
├── scripts/
│   ├── 03_schema_ddl.sql
│   └── 04_reports.sql
└── README.md
```
