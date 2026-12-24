-- Project 1: 8 queries. All use direct insurance only.
-- Ratio rule: total claims / total revenue, and only rows where both numbers are known.
USE insurance_db;

-- Q1. Main numbers: revenue, loss ratio, combined ratio (JOIN + CASE)
SELECT ROUND(SUM(f.revenue) / 1e9, 1) AS revenue_bn,
       ROUND(100 * SUM(f.claims) / SUM(CASE WHEN f.claims IS NOT NULL THEN f.revenue END), 1) AS loss_ratio_pct,
       ROUND(100 * SUM(f.expense) / SUM(CASE WHEN f.expense IS NOT NULL THEN f.revenue END), 1) AS combined_ratio_pct,
       ROUND((SUM(CASE WHEN f.expense IS NOT NULL THEN f.revenue END) - SUM(f.expense)) / 1e9, 1) AS service_result_bn
FROM fact_national f
JOIN dim_class c ON c.class_id = f.class_id
WHERE c.class_group = 'Direct insurance';

-- Q2. Loss ratio each quarter and the change from the quarter before (CTE + LAG)
WITH quarterly AS (
    SELECT q.quarter_id, q.quarter_label, q.season,
           100 * SUM(f.claims) / SUM(CASE WHEN f.claims IS NOT NULL THEN f.revenue END) AS loss_ratio
    FROM fact_national f
    JOIN dim_quarter q ON q.quarter_id = f.quarter_id
    JOIN dim_class c ON c.class_id = f.class_id
    WHERE c.class_group = 'Direct insurance'
    GROUP BY q.quarter_id, q.quarter_label, q.season
)
SELECT quarter_label, season,
       ROUND(loss_ratio, 1) AS loss_ratio_pct,
       ROUND(loss_ratio - LAG(loss_ratio) OVER (ORDER BY quarter_id), 1) AS change_in_points
FROM quarterly
ORDER BY quarter_id;

-- Q3. Rank classes by combined ratio (RANK)
WITH class_total AS (
    SELECT c.class_name,
           100 * SUM(f.expense) / SUM(CASE WHEN f.expense IS NOT NULL THEN f.revenue END) AS combined_ratio
    FROM fact_national f
    JOIN dim_class c ON c.class_id = f.class_id
    WHERE c.class_group = 'Direct insurance'
    GROUP BY c.class_name
)
SELECT RANK() OVER (ORDER BY combined_ratio DESC) AS position,
       class_name, ROUND(combined_ratio, 1) AS combined_ratio_pct
FROM class_total
ORDER BY position;

-- Q4. Householders: storm season against cool season in each state (JOIN + CASE)
SELECT s.state_name,
       ROUND(100 * SUM(CASE WHEN q.season = 'Storm' THEN f.claims END)
                 / SUM(CASE WHEN q.season = 'Storm' THEN f.revenue END), 1) AS storm_loss_ratio_pct,
       ROUND(100 * SUM(CASE WHEN q.season = 'Cool' THEN f.claims END)
                 / SUM(CASE WHEN q.season = 'Cool' THEN f.revenue END), 1) AS cool_loss_ratio_pct
FROM fact_state f
JOIN dim_state s ON s.state_id = f.state_id
JOIN dim_class c ON c.class_id = f.class_id
JOIN dim_quarter q ON q.quarter_id = f.quarter_id
WHERE c.class_name = 'Householders'
  AND f.revenue IS NOT NULL
  AND f.claims IS NOT NULL
GROUP BY s.state_name
ORDER BY storm_loss_ratio_pct DESC;

-- Q5. Underwriting watchlist (two CTEs + CASE)
WITH class_quarter AS (
    SELECT c.class_name, f.revenue, f.expense, 100 * f.expense / f.revenue AS combined_ratio
    FROM fact_national f
    JOIN dim_class c ON c.class_id = f.class_id
    WHERE c.class_group = 'Direct insurance' AND f.expense IS NOT NULL
),
class_total AS (
    SELECT class_name,
           100 * SUM(expense) / SUM(revenue) AS combined_ratio,
           SUM(CASE WHEN combined_ratio > 100 THEN 1 ELSE 0 END) AS quarters_over_100
    FROM class_quarter
    GROUP BY class_name
)
SELECT class_name, ROUND(combined_ratio, 1) AS combined_ratio_pct, quarters_over_100,
       CASE WHEN combined_ratio >= 90 OR quarters_over_100 >= 2 THEN 'High'
            WHEN combined_ratio >= 85 OR quarters_over_100 = 1 THEN 'Medium'
            ELSE 'Low' END AS watch_level
FROM class_total
ORDER BY FIELD(watch_level, 'High', 'Medium', 'Low'), combined_ratio DESC;

-- Q6. Which classes move the most? (standard deviation of the quarterly loss ratio)
WITH class_quarter AS (
    SELECT c.class_name, 100 * f.claims / f.revenue AS loss_ratio
    FROM fact_national f
    JOIN dim_class c ON c.class_id = f.class_id
    WHERE c.class_group = 'Direct insurance' AND f.claims IS NOT NULL
)
SELECT RANK() OVER (ORDER BY STDDEV_SAMP(loss_ratio) DESC) AS position,
       class_name,
       ROUND(MIN(loss_ratio), 1) AS lowest_pct,
       ROUND(MAX(loss_ratio), 1) AS highest_pct,
       ROUND(STDDEV_SAMP(loss_ratio), 1) AS movement_points
FROM class_quarter
GROUP BY class_name
ORDER BY position;

-- Q7. What if claims rise by 10%? Change @rise to test another number.
SET @rise = 0.10;
SELECT ROUND(100 * SUM(f.expense) / SUM(f.revenue), 1) AS combined_now_pct,
       ROUND(100 * (SUM(f.expense) + @rise * SUM(f.claims)) / SUM(f.revenue), 1) AS combined_after_pct,
       ROUND(100 * (SUM(f.revenue) - SUM(f.expense)) / SUM(f.claims), 1) AS claims_rise_that_gives_100_pct
FROM fact_national f
JOIN dim_class c ON c.class_id = f.class_id
WHERE c.class_group = 'Direct insurance'
  AND f.claims IS NOT NULL
  AND f.expense IS NOT NULL;

-- Q8. Data quality: share of masked values in each measure
SELECT measure, COUNT(*) AS total_values, SUM(is_masked) AS masked_values,
       ROUND(100 * SUM(is_masked) / COUNT(*), 1) AS masked_pct
FROM (
    SELECT class_id, 'National revenue' AS measure, revenue IS NULL AS is_masked FROM fact_national
    UNION ALL SELECT class_id, 'National claims', claims IS NULL FROM fact_national
    UNION ALL SELECT class_id, 'National expense', expense IS NULL FROM fact_national
    UNION ALL SELECT class_id, 'National service result', service_result IS NULL FROM fact_national
    UNION ALL SELECT class_id, 'State revenue', revenue IS NULL FROM fact_state
    UNION ALL SELECT class_id, 'State claims', claims IS NULL FROM fact_state
) v
JOIN dim_class c ON c.class_id = v.class_id
WHERE c.class_group = 'Direct insurance'
GROUP BY measure
ORDER BY masked_pct DESC;
