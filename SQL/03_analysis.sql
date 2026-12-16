--Monthly revenue
SELECT FORMAT(invoice_date, 'yyyy-MM')   AS month,
       COUNT(DISTINCT invoice)           AS orders,
       COUNT(DISTINCT customer_id)       AS customers,
       SUM(line_total)                   AS revenue
FROM clean_sales
GROUP BY FORMAT(invoice_date, 'yyyy-MM')
ORDER BY month;

--Repeat purchase rate
WITH c AS (
    SELECT customer_id, COUNT(DISTINCT invoice) AS orders
    FROM clean_sales
    WHERE customer_id IS NOT NULL
    GROUP BY customer_id
)
SELECT COUNT(*) AS customers,
       SUM(CASE WHEN orders > 1 THEN 1 ELSE 0 END) AS repeat_customers,
       ROUND(100.0 * SUM(CASE WHEN orders > 1 THEN 1 ELSE 0 END) / COUNT(*), 2) AS repeat_rate_pct
FROM c;

--Top 10 customers by revenue
SELECT TOP 10 customer_id,
       COUNT(DISTINCT invoice) AS orders,
       SUM(line_total)         AS revenue
FROM clean_sales
WHERE customer_id IS NOT NULL
GROUP BY customer_id
ORDER BY revenue DESC;

--RFM customer segments (Recency, Frequency, Monetary)
DROP TABLE IF EXISTS customer_rfm;
WITH rfm AS (
    SELECT customer_id,
           DATEDIFF(day, MAX(invoice_date),
                    (SELECT DATEADD(day, 1, MAX(invoice_date)) FROM clean_sales)) AS recency_days,
           COUNT(DISTINCT invoice) AS frequency,
           SUM(line_total)         AS monetary
    FROM clean_sales
    WHERE customer_id IS NOT NULL
    GROUP BY customer_id
),
scored AS (
    SELECT *,
           NTILE(5) OVER (ORDER BY recency_days DESC) AS r_score,   -- 5 = bought most recently
           NTILE(5) OVER (ORDER BY frequency)         AS f_score,   -- 5 = buys most often
           NTILE(5) OVER (ORDER BY monetary)          AS m_score    -- 5 = spends most
    FROM rfm
)
SELECT *,
       CASE
           WHEN r_score >= 4 AND f_score >= 4 AND m_score >= 4 THEN 'Champions'
           WHEN r_score >= 3 AND f_score >= 3                  THEN 'Loyal'
           WHEN r_score >= 4 AND f_score <= 2                  THEN 'New / Recent'
           WHEN r_score <= 2 AND f_score >= 3                  THEN 'At Risk (high value)'
           WHEN r_score <= 2                                   THEN 'Lapsed'
           ELSE 'Needs Attention'
       END AS segment
INTO customer_rfm
FROM scored;

-- Segment summary
SELECT segment,
       COUNT(*)                                                         AS customers,
       ROUND(SUM(monetary), 0)                                          AS revenue,
       ROUND(100.0 * SUM(monetary) / SUM(SUM(monetary)) OVER (), 1)     AS pct_of_revenue
FROM customer_rfm
GROUP BY segment
ORDER BY revenue DESC;