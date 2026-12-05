# Snowflake Data Warehouse: Sales vs Targets

A Snowflake star-schema warehouse that answers one question reliably: how do sales compare with targets across stores? Built as the final project for Business Intelligence Systems (IMT 577, UW Information School, Spring 2026).

Full writeup with the analysis walkthrough: [Snowflake Data Warehouse: Sales vs Targets](https://arcbxzheng23.github.io/2026/06/01/imt577-snowflake-warehouse.html)
Interactive Tableau story (Stores 5 and 8 analysis): [Tableau Public](https://public.tableau.com/app/profile/ben.cheng1174/viz/IMT577_DW_Ben_Cheng_Dashboard_Story/Stores5and8AnalysisStory)

## What is in here

- **Staging to star schema.** 12 staging tables loaded from CSV stages (one stage per table, a named `csv_with_header` file format, `COPY INTO` per load, verified with `COPY_HISTORY`), modeled into a star schema: 7 dimension tables and 3 fact tables (`Fact_SalesActual`, `Fact_ProductSalesTarget`, `Fact_SRCSalesTarget`). Dimension PKs are IDENTITY surrogate keys with a `-1` "Unknown" member, and fact loads `COALESCE` every foreign key to `-1` instead of dropping rows.
- **Data quality fixes.** Two problems would have made any sales-vs-target comparison wrong: a wrong date key on about 187K sales rows, and an inflated sales-target table. Both were corrected and verified with queries.
- **Secure-view access layer.** 14 `CREATE SECURE VIEW` objects shared through a Snowflake Internal Listing: 10 pass-through views (exact, column-for-column copies, no `SELECT *`) and 4 custom views, one per business question.

## SQL files

| File | Contents |
| --- | --- |
| `sql/01_passthrough_views.sql` | The 10 pass-through secure views over every dimension and fact table |
| `sql/02_business_question_views.sql` | The 4 custom secure views, with inline comments on the question, the logic, and the Tableau use |
| `sql/03_fact_load_excerpt.sql` | Excerpt from the fact-load submission: loading `Fact_SalesActual` with Unknown-member fallback, plus the per-dimension fallback check |
| `sql/04_verification.sql` | Verification: confirm all 14 views exist and each custom view returns rows |
| `docs/staging-notes.md` | Staging/ELT approach and lessons learned (stage setup, file format, UUID gotcha, verification) |

## The four business questions

1. **Stores 5 and 8 vs target** - per store per year: actual sales, target, attainment %, variance, profit, and YoY growth (`vw_Q1_StoreSalesVsTarget`).
2. **Casual-wear bonus allocation** - split the 2013 ($500K) and 2014 ($400K) bonus pools by each store's share of Men's + Women's Casual sales (`vw_Q2_CasualBonusAllocation`).
3. **Day-of-week sales at Stores 5 and 8** - sales, units, profit and transaction count per store / weekday / product category (`vw_Q3_DayOfWeekSales`).
4. **Multi-store vs single-store states** - compare per-store performance in states with more than one store against states with only one (`vw_Q4_MultiStoreStateComparison`).

## Headline findings

- Store 5 beat its 2013 target ($76.4M vs $72.8M); Store 8 missed ($30.7M vs $40.3M) but was recovering. 2014 figures cover January to October only.
- Weekend and Thursday peaks come from formal-wear sales.
- Stores in multi-store states average higher sales than single-store states ($119.8M vs $84.6M).

Tools: Snowflake (staging, star schema, secure views, Internal Listing) and Tableau.
