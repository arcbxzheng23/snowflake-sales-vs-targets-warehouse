# Staging and ELT notes (assignment 5.12)

Database share: `IMT577_DW_BEN_CHENG_STAGING`, published to the Internal Marketplace and shared with TRAINING_ROLE. Includes all 12 staging tables in the `BULLFROG_DB.STAGING` schema.

## Pattern

- One Azure stage per table, with `DIRECTORY=(ENABLE=true)` on each stage, which makes `LIST` and querying individual files reliable.
- Inspect before building: quick `SELECT $1, $2, ... $N FROM @stage` queries against each blob to reveal the actual column counts and headers before writing `CREATE TABLE`.
- One named file format (`csv_with_header`) referenced by every `COPY INTO`, keeping loads consistent across all 12 tables.
- Verify with `COPY_HISTORY` (`SELECT * FROM TABLE(INFORMATION_SCHEMA.COPY_HISTORY(...))`) to confirm exactly how many rows loaded vs were rejected.

## What went wrong and the fixes

- First `COPY INTO` into `STAGING_CUSTOMER` failed: `CustomerID` looked like an integer but the source uses UUIDs. Altered `STAGING_CUSTOMER`, `STAGING_SALESHEADER`, and `STAGING_STORE` to use `VARCHAR(50)` for `CustomerID`, `ResellerID`, and `SubSegmentID`. Lesson: default ID columns to VARCHAR in staging and cast during transforms.
- The classic `CREATE SHARE` command requires ACCOUNTADMIN, which BULLFROG_ROLE does not have; used the modern Listings UI (Marketplace, Create Listing) to grant TRAINING_ROLE access instead.
- `STAGING_CUSTOMER` has only 3 rows in the source CSV, which looked wrong next to 187,320 sales records; `COPY_HISTORY` confirmed the load was clean and complete. The sample dataset is just that small.

## Tips

- Keep date columns as VARCHAR in staging; source formats are inconsistent, parse during the transform step.
- Use `CREATE OR REPLACE TABLE` liberally while iterating on staging schemas.
