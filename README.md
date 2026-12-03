# ЇжаПоруч — food delivery analytics

🇺🇦 [Українська версія](README_uk.md)

Final data-analytics project for a fictional food delivery service (5 Ukrainian cities, 2024–2025). SQL (BigQuery), Tableau Public, Python (statistical tests, delivery-time model).

## Answers to the key questions

| # | Question | Answer | Where |
|---|---|---|---|
| 1 | How did orders, revenue and average order change? Seasonality? | Delivered orders and GMV grew by ~61% (20,172 → 32,483 orders; GMV 12.1 → 19.5 M UAH) while the average order stayed ≈600 UAH. Summer dip (June–July), December peak. | `sql/03_key_questions.sql` (КП1), Tableau |
| 2 | Which cities, cuisines, restaurants bring the most money? | Kyiv gives 40.9% of platform revenue (37.6% of restaurants); pizza and sushi together ≈45%; 103 of 186 restaurants give 80% of GMV. | КП2 |
| 3 | What drives delivery time and late share? | 28.9% of orders are late. Worst: bike couriers in snow (71.8% late vs 34.9% in clear weather), peak hours 12–13 and 18–20 (≈39% vs ≈20%), couriers with <60 days of experience (45.7% vs 25.3% after 180 days). Delivery time grows with distance (31 → 54 min). | КП3, `notebooks/01_eda_tests.ipynb` |
| 4 | How do delays and weather relate to ratings and cancellations? | Rating 4.51 on time vs 3.35 when late (2.56 for >20 min); snow raises cancellations to 6.5% (3.96% in clear weather). Both differences are significant (p < 0.001), correlation not proven causation. | КП4, notebook 4.10–4.12 |
| 5 | Which channels bring the most valuable customers and what does a customer cost? | Referral pays back 15.5× (CAC 100 UAH vs 1,551 UAH platform revenue per customer); TikTok does not (CAC 414 vs 365 UAH, 0.88×). | КП5 |
| 6 | Do promo codes work? | Promo orders are 19.9% of orders but ≈11.5% of platform revenue (41–118 UAH per order vs 140 UAH without a promo). FRIDAY15 orders have a +5.6% higher subtotal on Fridays (p = 0.0002), loyalty members order more often (10.3 vs 7.9) — both are correlations, not causal effects. | КП6, notebook 4.14–4.16 |
| 7 | Should the new checkout be launched for everyone? | Yes, starting with iOS: conversion 11.20% → 12.42% (+1.22 pp, p = 0.0008), median checkout time 83 → 70 s, average order unchanged (p = 0.40); iOS +2.02 pp significant after Bonferroni correction (p = 0.0005). Robust at customer level (p = 0.0014). | КП7, notebook 4.5–4.9 |
| 8 | Can delivery time be predicted more accurately? | XGBoost predicts delivery time with MAE 4.17 min vs 8.53 min for the current app promise (4.36 min / 51% more accurate). Linear regression alone already reaches MAE 4.58 min. | `notebooks/02_model.ipynb` |

## Data
9 tables (orders, customers, restaurants, couriers, cities, weather_daily, marketing_spend, ab_test_sessions, new_orders), period 2024–2025. Data dictionary: [`docs/data_dictionary.md`](docs/data_dictionary.md), ER diagram: [`docs/er_diagram.png`](docs/er_diagram.png) (source: `docs/er_diagram.dbml`).

### Data quality (full table: [`docs/data_quality_issues.md`](docs/data_quality_issues.md))
| Problem | Rows | Decision |
|---|---|---|
| Full duplicates in `orders` / `customers` | 140 / 25 | keep one row per ID |
| `payment_method` spelling (16 variants instead of 4) | 600 | `LOWER(TRIM())` |
| `customers.city` spelling (18 variants instead of 5) | 212 | normalised with a mapping |
| Impossible values (distance 0 or >50 km, delivery time <0 or >300 min) | 39 | rows removed |
| Negative discount | 6 | `ABS()`; totals then match the formula |
| Customer age <16 or >90 | 6 | set to NULL |
| Missing weather for 12 city-days | 163 orders | kept, `LEFT JOIN` |
| Missing values that are normal (cancel reason, promo code, rating, prep/delivery time for cancelled orders) | — | kept as NULL |

Result: `orders` 55,078 → 54,899 rows, `customers` 7,025 → 7,000.

## Repository structure

README.md, README_uk.md
data/ source CSV files and cleaned views exported for Tableau
docs/ data dictionary, data-quality table, ER diagram
sql/ 01_load.sql, 02_quality_checks.sql, 03_key_questions.sql, 04_views_for_tableau.sql
tableau/ screenshots, workbook
notebooks/ 01_eda_tests.ipynb, 02_model.ipynb, requirements.txt
presentation/ slides + PDF

## Tools
SQL (BigQuery), Tableau Public, Python (pandas, scipy, scikit-learn, xgboost, matplotlib, seaborn), Google Colab, GitHub. [Google Sheets: cleaning log — remove if not done.]

## Links
- Tableau Public (dashboards + story): (https://public.tableau.com/views/tableaufinal_project/Story1?:language=en-US&:sid=&:redirect=auth&:display_count=n&:origin=viz_share_link)
Google Sheet: https://docs.google.com/spreadsheets/d/1f7mkGmlfuZ49B4lBJPMGHMGICJD7wwqhQnC80nP6TMw/edit?usp=sharing
- Presentation: `presentation/`

## Recommendations
1. Scale referral (CAC 100 UAH, 1,551 UAH revenue per customer); review the TikTok budget.
2. Re-check payback of WELCOME20 and FRIDAY15 (revenue per order 41 and 53 UAH vs 140 UAH without a promo).
3. Review bike-courier assignment in snow and promise more cautious delivery times at peak hours and for new couriers.
4. Launch the new checkout for all users, starting with iOS.
5. Show clients the model's delivery-time forecast instead of the distance-based promise.

## Limitations and next steps
- Synthetic data; all findings are observational (correlation, not causation) except the A/B test.
- A/B test: 5,293 of 6,176 customers saw both variants (randomisation by session); confirmed on customer level and on the subset of customers who saw one variant.
- "New vs returning" is overstated in early 2024, because order data starts on 1 Jan 2024.
- Ratings are given by 44.7% of customers only.
- Model: assumes the courier is assigned before the forecast and uses actual weather instead of a forecast; `prep_time_min`, `tip_uah` and `customer_rating` are excluded as data leakage.
- Next: test WELCOME20 repeat-order uplift formally; add forecasted weather and real-time courier load to the model.
