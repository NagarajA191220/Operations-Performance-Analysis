-- ============================================================
-- OPERATIONS ANALYTICS — SQL QUERIES
-- Dataset: Marketing Campaigns (6,000 records, 2009–2011)
-- Compatible with: SQLite (Colab), PostgreSQL, AWS Redshift
-- ============================================================


-- ─────────────────────────────────────────────────────────────
-- 0. DATA CLEANING (run once before analysis)
-- ─────────────────────────────────────────────────────────────

-- Normalise region typos
UPDATE campaigns
SET region = 'North'
WHERE TRIM(LOWER(region)) IN ('nort', 'norht', 'north ');

-- Normalise channel name variants
UPDATE campaigns
SET channel = 'Social Media'
WHERE TRIM(LOWER(channel)) IN ('socialmedia', 'social_media', 'socail media', 'social media');

-- Flag rows missing critical fields
ALTER TABLE campaigns ADD COLUMN data_quality_flag TEXT DEFAULT 'OK';

UPDATE campaigns
SET data_quality_flag = 'MISSING_FIELDS'
WHERE ad_spend IS NULL
   OR click_through_rate IS NULL
   OR customer_lifetime_value IS NULL
   OR campaign_duration_days IS NULL;


-- ─────────────────────────────────────────────────────────────
-- 1. MONTHLY ORDER TRENDS
-- JD: "Prepare daily, weekly and monthly reports on operations"
-- ─────────────────────────────────────────────────────────────

-- 1a. Monthly order count + avg CLV
SELECT
    strftime('%Y', date)        AS year,
    strftime('%m', date)        AS month,
    strftime('%Y-%m', date)     AS year_month,
    COUNT(*)                    AS total_orders,
    ROUND(AVG(customer_lifetime_value), 2)  AS avg_clv,
    ROUND(AVG(ad_spend), 2)                 AS avg_ad_spend,
    ROUND(AVG(discount_rate) * 100, 2)      AS avg_discount_pct
FROM campaigns
WHERE date IS NOT NULL
GROUP BY year, month
ORDER BY year, month;

-- 1b. Week-over-week order trend
SELECT
    strftime('%Y', date)    AS year,
    strftime('%W', date)    AS week_number,
    COUNT(*)                AS weekly_orders,
    ROUND(AVG(customer_lifetime_value), 2) AS avg_clv
FROM campaigns
WHERE date IS NOT NULL
GROUP BY year, week_number
ORDER BY year, week_number;

-- 1c. Month-over-month growth rate (self-join)
SELECT
    curr.year_month,
    curr.total_orders,
    prev.total_orders           AS prev_month_orders,
    ROUND(
        (curr.total_orders - prev.total_orders) * 100.0
        / NULLIF(prev.total_orders, 0), 1
    )                           AS mom_growth_pct
FROM (
    SELECT strftime('%Y-%m', date) AS year_month,
           strftime('%Y', date)    AS yr,
           CAST(strftime('%m', date) AS INTEGER) AS mo,
           COUNT(*) AS total_orders
    FROM campaigns
    GROUP BY year_month
) curr
LEFT JOIN (
    SELECT strftime('%Y-%m', date) AS year_month,
           COUNT(*) AS total_orders
    FROM campaigns
    GROUP BY year_month
) prev
  ON prev.year_month = (
      SELECT strftime('%Y-%m', date(curr.yr || '-' || printf('%02d', curr.mo) || '-01', '-1 month'))
      FROM (SELECT 1)
  )
ORDER BY curr.year_month;


-- ─────────────────────────────────────────────────────────────
-- 2. CHANNEL PERFORMANCE
-- JD: "Identify patterns and any disruptions"
-- ─────────────────────────────────────────────────────────────

-- 2a. Channel summary — volume, CTR, CLV, discount
SELECT
    channel,
    COUNT(*)                                        AS total_campaigns,
    ROUND(AVG(click_through_rate), 4)               AS avg_ctr,
    ROUND(AVG(customer_lifetime_value), 2)          AS avg_clv,
    ROUND(AVG(ad_spend), 2)                         AS avg_ad_spend,
    ROUND(AVG(discount_rate) * 100, 2)              AS avg_discount_pct,
    ROUND(AVG(impressions), 0)                      AS avg_impressions,
    -- ROI proxy: CLV per unit of ad spend
    ROUND(AVG(customer_lifetime_value) / NULLIF(AVG(ad_spend), 0), 2) AS clv_per_ad_dollar
FROM campaigns
WHERE channel IS NOT NULL
GROUP BY channel
ORDER BY avg_clv DESC;

-- 2b. Best channel × product category combination (CTR)
SELECT
    channel,
    product_category,
    COUNT(*)                            AS campaigns,
    ROUND(AVG(click_through_rate), 4)   AS avg_ctr,
    ROUND(AVG(customer_lifetime_value), 2) AS avg_clv
FROM campaigns
WHERE click_through_rate IS NOT NULL
GROUP BY channel, product_category
HAVING COUNT(*) > 10
ORDER BY avg_ctr DESC
LIMIT 15;

-- 2c. Monthly channel breakdown (for heatmap)
SELECT
    strftime('%Y-%m', date) AS year_month,
    channel,
    COUNT(*)                AS orders,
    ROUND(AVG(customer_lifetime_value), 2) AS avg_clv
FROM campaigns
GROUP BY year_month, channel
ORDER BY year_month, channel;


-- ─────────────────────────────────────────────────────────────
-- 3. PRODUCT CATEGORY ANALYSIS
-- JD: "Find products causing most defects / highest issues"
-- ─────────────────────────────────────────────────────────────

-- 3a. Category performance overview
SELECT
    product_category,
    COUNT(*)                                            AS total_campaigns,
    ROUND(AVG(customer_lifetime_value), 2)              AS avg_clv,
    ROUND(AVG(discount_rate) * 100, 2)                  AS avg_discount_pct,
    ROUND(MAX(discount_rate) * 100, 2)                  AS max_discount_pct,
    ROUND(AVG(click_through_rate), 4)                   AS avg_ctr,
    ROUND(AVG(market_reach), 0)                         AS avg_market_reach,
    -- High-discount flag: orders above 40% discount (defect/risk proxy)
    SUM(CASE WHEN discount_rate > 0.40 THEN 1 ELSE 0 END) AS high_discount_count,
    ROUND(
        SUM(CASE WHEN discount_rate > 0.40 THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2
    )                                                   AS high_discount_rate_pct
FROM campaigns
GROUP BY product_category
ORDER BY avg_clv DESC;

-- 3b. Detect months with highest discount anomalies per category
SELECT
    strftime('%Y-%m', date)     AS year_month,
    product_category,
    COUNT(*)                    AS campaigns,
    ROUND(AVG(discount_rate) * 100, 2) AS avg_discount_pct,
    SUM(CASE WHEN discount_rate > 0.50 THEN 1 ELSE 0 END) AS extreme_discount_count
FROM campaigns
GROUP BY year_month, product_category
ORDER BY extreme_discount_count DESC, avg_discount_pct DESC
LIMIT 20;


-- ─────────────────────────────────────────────────────────────
-- 4. CUSTOMER SEGMENT ANALYSIS
-- JD: "Set performance evaluation metrics"
-- ─────────────────────────────────────────────────────────────

-- 4a. Segment CLV distribution
SELECT
    customer_segment,
    COUNT(*)                                        AS total_customers,
    ROUND(AVG(customer_lifetime_value), 2)          AS avg_clv,
    ROUND(MIN(customer_lifetime_value), 2)          AS min_clv,
    ROUND(MAX(customer_lifetime_value), 2)          AS max_clv,
    ROUND(AVG(ad_spend), 2)                         AS avg_ad_spend,
    -- CLV / ad spend efficiency
    ROUND(AVG(customer_lifetime_value) / NULLIF(AVG(ad_spend), 0), 2) AS clv_efficiency
FROM campaigns
WHERE customer_lifetime_value IS NOT NULL
GROUP BY customer_segment
ORDER BY avg_clv DESC;

-- 4b. Segment × channel cross-tab
SELECT
    customer_segment,
    channel,
    COUNT(*)                                    AS campaigns,
    ROUND(AVG(customer_lifetime_value), 2)      AS avg_clv,
    ROUND(AVG(click_through_rate), 4)           AS avg_ctr
FROM campaigns
GROUP BY customer_segment, channel
ORDER BY customer_segment, avg_clv DESC;

-- 4c. High-value customer detection (top 5% CLV)
SELECT
    id,
    date,
    region,
    channel,
    product_category,
    customer_segment,
    customer_lifetime_value,
    ad_spend,
    ROUND(customer_lifetime_value / NULLIF(ad_spend, 0), 2) AS clv_roas
FROM campaigns
WHERE customer_lifetime_value > (
    SELECT customer_lifetime_value
    FROM campaigns
    WHERE customer_lifetime_value IS NOT NULL
    ORDER BY customer_lifetime_value DESC
    LIMIT 1 OFFSET (SELECT CAST(COUNT(*) * 0.05 AS INT) FROM campaigns)
)
ORDER BY customer_lifetime_value DESC;


-- ─────────────────────────────────────────────────────────────
-- 5. DATA QUALITY AUDIT
-- JD: "Data mining and understand the reason for defects"
-- ─────────────────────────────────────────────────────────────

-- 5a. Null / missing field counts per column
SELECT 'ad_spend'               AS field, COUNT(*) - COUNT(ad_spend)               AS missing, ROUND((COUNT(*) - COUNT(ad_spend)) * 100.0 / COUNT(*), 2) AS pct FROM campaigns
UNION ALL
SELECT 'discount_rate',          COUNT(*) - COUNT(discount_rate),          ROUND((COUNT(*) - COUNT(discount_rate))          * 100.0 / COUNT(*), 2) FROM campaigns
UNION ALL
SELECT 'market_reach',           COUNT(*) - COUNT(market_reach),           ROUND((COUNT(*) - COUNT(market_reach))           * 100.0 / COUNT(*), 2) FROM campaigns
UNION ALL
SELECT 'click_through_rate',     COUNT(*) - COUNT(click_through_rate),     ROUND((COUNT(*) - COUNT(click_through_rate))     * 100.0 / COUNT(*), 2) FROM campaigns
UNION ALL
SELECT 'competition_index',      COUNT(*) - COUNT(competition_index),      ROUND((COUNT(*) - COUNT(competition_index))      * 100.0 / COUNT(*), 2) FROM campaigns
UNION ALL
SELECT 'customer_lifetime_value',COUNT(*) - COUNT(customer_lifetime_value),ROUND((COUNT(*) - COUNT(customer_lifetime_value))* 100.0 / COUNT(*), 2) FROM campaigns
UNION ALL
SELECT 'campaign_duration_days', COUNT(*) - COUNT(campaign_duration_days), ROUND((COUNT(*) - COUNT(campaign_duration_days)) * 100.0 / COUNT(*), 2) FROM campaigns
ORDER BY missing DESC;

-- 5b. Outlier detection — CLV above 99th percentile
SELECT *
FROM campaigns
WHERE customer_lifetime_value > (
    SELECT customer_lifetime_value
    FROM campaigns
    WHERE customer_lifetime_value IS NOT NULL
    ORDER BY customer_lifetime_value DESC
    LIMIT 1 OFFSET (SELECT CAST(COUNT(*) * 0.01 AS INT)
                    FROM campaigns
                    WHERE customer_lifetime_value IS NOT NULL)
)
ORDER BY customer_lifetime_value DESC;

-- 5c. Regional data coverage check
SELECT
    TRIM(region)    AS region,
    COUNT(*)        AS records,
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM campaigns), 2) AS pct_of_total
FROM campaigns
GROUP BY TRIM(region)
ORDER BY records DESC;
