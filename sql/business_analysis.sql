-- AI Customer Support Analytics

-- Business Analysis Queries
--
-- 1. LOGISTICS
-- Is one carrier or warehouse responsible for more delivery delays and damage than the others?
--
-- Delivery delay and damage rate by carrier
SELECT
carrier,
ROUND(AVG(delay_days), 2) AS avg_delay,
ROUND(
AVG(CASE WHEN damaged THEN 1.0 ELSE 0 END) * 100,
2
) AS damage_rate
FROM shipments
GROUP BY carrier
ORDER BY avg_delay DESC;

-- Delivery delay and damage rate by warehouse
SELECT
warehouse,
ROUND(AVG(delay_days), 2) AS avg_delay,
ROUND(
AVG(CASE WHEN damaged THEN 1.0 ELSE 0 END) * 100,
2
) AS damage_rate
FROM shipments
GROUP BY warehouse
ORDER BY avg_delay DESC;
--
-- 2. PROFITABILITY
-- Only delivered and completed orders are counted.

-- Cancelled, returned, pending and processing orders never produced any profit, so counting them would make the profit look higher than it really is. They are 21.9% of all orders.

-- Profit uses final_amount, which is what the customer actually paid after the discount. The list price in the products table is not used.
-- Order volume and profit by category
SELECT
    p.category,
    SUM(o.quantity) AS total_quantity,
    SUM(o.final_amount) AS total_revenue,
    SUM(o.final_amount - o.quantity * p.cost) AS profit
FROM orders o
JOIN products p ON o.product_id = p.product_id
WHERE o.order_status IN ('delivered', 'completed')
GROUP BY p.category
ORDER BY total_quantity DESC;


-- Profit margin by category
-- Total profit favours big categories, so the margin shows which category is the most efficient one.
SELECT
    p.category,
    SUM(o.final_amount - o.quantity * p.cost) / SUM(o.final_amount) * 100 AS profit_margin
FROM orders o
JOIN products p ON o.product_id = p.product_id
WHERE o.order_status IN ('delivered', 'completed')
GROUP BY p.category
ORDER BY profit_margin DESC;
--
--
-- 3. CUSTOMER CHURN

-- Do customers who had a refund, a damaged shipment, or a bad chatbot experience churn more than customers who did not?
--
-- Important: churn is counted per customer, not per row.

-- A customer with 3 refunds must be counted once, not 3 times.

-- That is why I use IN (...) instead of a JOIN here.

-- Every query also shows the opposite group, so the two can be compared.


-- Overall churn rate
SELECT
    COUNT(*) AS n_customers,
    SUM(CASE WHEN churned THEN 1 ELSE 0 END) AS n_churned,
    ROUND(AVG(CASE WHEN churned THEN 1.0 ELSE 0 END) * 100, 2) AS churn_rate
FROM customers;


-- Churn: customers with a refund vs customers without a refund
SELECT
    CASE WHEN customer_id IN (
            SELECT o.customer_id
            FROM orders o
            JOIN refunds r ON o.order_id = r.order_id
         )
         THEN 'has_refund'
         ELSE 'no_refund'
    END AS segment,
    COUNT(*) AS n_customers,
    SUM(CASE WHEN churned THEN 1 ELSE 0 END) AS n_churned,
    ROUND(AVG(CASE WHEN churned THEN 1.0 ELSE 0 END) * 100, 2) AS churn_rate
FROM customers
GROUP BY segment;


-- Churn: customers with a damaged shipment vs customers without one
SELECT
    CASE WHEN customer_id IN (
            SELECT o.customer_id
            FROM orders o
            JOIN shipments s ON o.order_id = s.order_id
            WHERE s.damaged = TRUE
         )
         THEN 'has_damaged'
         ELSE 'no_damaged'
    END AS segment,
    COUNT(*) AS n_customers,
    SUM(CASE WHEN churned THEN 1 ELSE 0 END) AS n_churned,
    ROUND(AVG(CASE WHEN churned THEN 1.0 ELSE 0 END) * 100, 2) AS churn_rate
FROM customers
GROUP BY segment;


-- Churn: negative chatbot experience
-- 89% of all customers have at least one negative chat, so that is not
-- really a segment. I use two stricter definitions instead.

-- Definition 1: more than half of the customer's chats are negative
SELECT
    CASE WHEN customer_id IN (
            SELECT customer_id
            FROM chatbot
            GROUP BY customer_id
            HAVING SUM(CASE WHEN sentiment = 'Negative' THEN 1 ELSE 0 END) * 1.0
                   / COUNT(*) > 0.5
         )
         THEN 'mostly_negative'
         ELSE 'not_mostly_negative'
    END AS segment,
    COUNT(*) AS n_customers,
    SUM(CASE WHEN churned THEN 1 ELSE 0 END) AS n_churned,
    ROUND(AVG(CASE WHEN churned THEN 1.0 ELSE 0 END) * 100, 2) AS churn_rate
FROM customers
GROUP BY segment;


-- Definition 2: at least one negative chat that was not resolved
SELECT
    CASE WHEN customer_id IN (
            SELECT customer_id
            FROM chatbot
            WHERE sentiment = 'Negative' AND resolved = FALSE
         )
         THEN 'negative_unresolved'
         ELSE 'other'
    END AS segment,
    COUNT(*) AS n_customers,
    SUM(CASE WHEN churned THEN 1 ELSE 0 END) AS n_churned,
    ROUND(AVG(CASE WHEN churned THEN 1.0 ELSE 0 END) * 100, 2) AS churn_rate
FROM customers
GROUP BY segment;