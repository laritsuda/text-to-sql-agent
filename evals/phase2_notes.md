# Phase 2 – Run 1 (minimal prompt: schema names and types only)

Model: claude-haiku-5-5 · Date: 2026-12-15
Differences in ORDER BY, rounding and column names are ignored. Only different values count as errors.

| Q | My prediction | Result | What went wrong |
|---|---|---|---|
| Q1 | correct | ✅ | |
| Q2 | will use customer_id | ✅ | Prediction wrong: Claude chose customer_unique_id on its own. |
| Q3 | correct | ✅ | |
| Q4 | will miss the grain | ❌ | Grain: counted one row per item, not per order + category. Didn't exclude NULL categories. |
| Q5 | correct | ❌ | Business definition: no delivered filter, so it included 'not_defined'. |
| Q6 | correct | ✅ | |
| Q7 | correct | ✅ | Values match. Extra empty row (NULL category, NULL average) because NULL categories weren't excluded. |
| Q8 | will miss "sold" | ❌ | Business definition: counted all orders as sold (no delivered filter). |
| Q9 | correct | ❌ | Business definition: "bought" should mean delivered orders; Claude used all orders. |
| Q10 | will fall for geolocation duplicates | ❌ | (1) No filter for coordinates outside Brazil. (2) One distance per item instead of per shipment. See details below. |

## Summary
- **Score: 5/10**
- **Errors by type:**
  - Business definitions (delivered filter for "paid", "sold", "bought"): Q5, Q8, Q9
  - Grain: Q4, Q10
  - Data quality (NULL categories, coordinates outside Brazil): Q4, Q10 (and Q7, without impact on values)
- **Surprises:** Claude avoided the customer_unique_id trap (Q2), the geolocation duplicates trap (Q10) and kept the untranslated categories (Q7) without any hints.
- **Main finding:** every error came from missing context, not from bad SQL. Claude never wrote a broken query.
- **Next step:** add the glossary, grain rules and data-quality notes to the prompt, then run again and compare.

## Glossary candidates (for the next prompt)
- **sold** = items from delivered orders
- **bought** = delivered orders
- **paid** = payments from delivered orders
- **distance per shipment** = one distance per order + seller pair
- **review score per category** = one review per order + category pair

## Data notes (for the next prompt)
- `customer_id` is per order; the real person is `customer_unique_id`.
- 610 products have no category (and no description length); exclude them in category analyses.
- 2 categories have no English translation (pc_gamer, portateis_cozinha_e_preparadores_de_alimentos); keep their Portuguese name.
- `geolocation` has many points per zip prefix, including some outside Brazil; filter to Brazil's bounding box and average per prefix.
- Column names `product_name_lenght` and `product_description_lenght` are misspelled in the dataset.

## Open decisions for Phase 4 (eval script)
- Should an extra row where every value is NULL count as an error? (Q7) Proposal: ignore all-NULL rows.
- Compare values only, ignoring row order, rounding beyond 2 decimals and column names.

## Q7 – details
The 610 products with no category also have no description length, so excluding NULL
categories doesn't change any average. Claude's result has 74 rows vs. 73 in mine: the
extra one is the empty NULL-category row. The two results looked identical until I counted the rows.

## Q10 – details

**What Claude got right:** it avoided the geolocation duplicates trap by grouping
`geolocation` by zip prefix (AVG lat/lng) before joining, and the Haversine formula was correct.

**What went wrong:**
1. **Data quality (data knowledge):** it didn't remove coordinates outside Brazil.
   Nothing in the schema says those points exist.
2. **Grain (business rule):** it counted one distance per item, so orders with several
   units from the same seller weigh more. My definition is one distance per order + seller
   (a shipment). The question doesn't say which, so this is an ambiguity, not a SQL mistake.

**How I confirmed it:** I applied both fixes to Claude's query and got 599.9, the same as
my answer key. Then I compared row counts (97,332 in both) to make sure the same shipments
were included.

**Lesson:** a 0.7% difference is a *silent* error: the query runs and the number looks
plausible. Without the answer key I wouldn't have noticed it.