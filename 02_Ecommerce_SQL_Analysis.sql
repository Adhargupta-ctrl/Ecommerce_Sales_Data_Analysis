CREATE DATABASE IF NOT EXISTS ecommerce_db;

USE ecommerce_db;

SHOW DATABASES;

-- Verify imported dataset

SHOW TABLES;

DESCRIBE orders;

SELECT COUNT(*) AS total_orders
FROM orders;

SELECT * FROM orders
LIMIT 5;

-- Missing Values Analysis

SELECT
    SUM(NULLIF(order_approved_at, '') IS NULL)
        AS missing_approval_dates,

    SUM(NULLIF(order_delivered_carrier_date, '') IS NULL)
        AS missing_carrier_dates,

    SUM(NULLIF(order_delivered_customer_date, '') IS NULL)
        AS missing_delivery_dates

FROM orders;

-- Duplicate Orders Analysis

SELECT
    COUNT(*) - COUNT(DISTINCT order_id)
    AS duplicate_orders
FROM orders;

-- Convert empty dates into NULL

SET SQL_SAFE_UPDATES = 0;

UPDATE orders
SET
    order_approved_at =
        NULLIF(order_approved_at, ''),

    order_delivered_carrier_date =
        NULLIF(order_delivered_carrier_date, ''),

    order_delivered_customer_date =
        NULLIF(order_delivered_customer_date, '');

SET SQL_SAFE_UPDATES = 1;

-- Convert TEXT into DATETIME

ALTER TABLE orders
MODIFY order_purchase_timestamp DATETIME,
MODIFY order_approved_at DATETIME,
MODIFY order_delivered_carrier_date DATETIME,
MODIFY order_delivered_customer_date DATETIME,
MODIFY order_estimated_delivery_date DATETIME;

DESCRIBE orders;

-- Order Status Analysis

SELECT
    order_status,
    COUNT(*) AS total_orders
FROM orders
GROUP BY order_status
ORDER BY total_orders DESC;

-- Delivery Success Rate

SELECT
    COUNT(*) AS total_orders,
    SUM(order_status = 'delivered') AS delivered_orders,
    ROUND(
        SUM(order_status = 'delivered')
        * 100.0 / COUNT(*), 2
    ) AS delivery_success_rate
FROM orders;

-- Average Delivery Time

SELECT
    ROUND(AVG(TIMESTAMPDIFF(
        DAY,
        order_purchase_timestamp,
        order_delivered_customer_date
    )), 2) AS average_delivery_days
FROM orders
WHERE order_status = 'delivered'
AND order_delivered_customer_date IS NOT NULL;

-- Order Cancellation Rate

SELECT
    SUM(order_status = 'canceled') AS canceled_orders,
    ROUND(
        SUM(order_status = 'canceled')
        * 100.0 / COUNT(*), 2
    ) AS cancellation_rate
FROM orders;

-- Monthly Order Analysis

SELECT
    DATE_FORMAT(order_purchase_timestamp, '%Y-%m')
        AS order_month,
    COUNT(*) AS total_orders
FROM orders
GROUP BY order_month
ORDER BY order_month;

-- Top 5 Months by Orders

SELECT
    DATE_FORMAT(order_purchase_timestamp, '%Y-%m')
        AS order_month,
    COUNT(*) AS total_orders
FROM orders
GROUP BY order_month
ORDER BY total_orders DESC
LIMIT 5;

-- Late Delivery Analysis

SELECT
    COUNT(*) AS late_deliveries
FROM orders
WHERE order_status = 'delivered'
AND order_delivered_customer_date >
    order_estimated_delivery_date;

-- Average Delivery Delay

SELECT
    ROUND(AVG(TIMESTAMPDIFF(
        DAY,
        order_estimated_delivery_date,
        order_delivered_customer_date
    )), 2) AS average_delay_days
FROM orders
WHERE order_status = 'delivered'
AND order_delivered_customer_date >
    order_estimated_delivery_date;
    
    -- Delivery Performance
SELECT
    CASE
        WHEN order_delivered_customer_date <=
             order_estimated_delivery_date
        THEN 'On Time'
        ELSE 'Late'
    END AS delivery_performance,
    COUNT(*) AS total_orders
FROM orders
WHERE order_status = 'delivered'
AND order_delivered_customer_date IS NOT NULL
AND order_estimated_delivery_date IS NOT NULL
GROUP BY delivery_performance;

-- Total Revenue Analysis

SELECT
    ROUND(SUM(payment_value), 2)
    AS total_revenue
FROM payments;

-- Average Payment Value

SELECT
    ROUND(AVG(payment_value), 2)
    AS average_payment
FROM payments;

-- Payment Method Analysis

SELECT
    payment_type,
    COUNT(*) AS total_payments
FROM payments
GROUP BY payment_type
ORDER BY total_payments DESC;

-- Revenue by Payment Method

SELECT
    payment_type,
    ROUND(SUM(payment_value), 2)
        AS total_revenue
FROM payments
GROUP BY payment_type
ORDER BY total_revenue DESC;

-- Average Order Value

SELECT
    ROUND(
        SUM(payment_value) /
        COUNT(DISTINCT order_id), 2
    ) AS average_order_value
FROM payments;

-- Join Orders and Payments

SELECT
    o.order_id,
    o.order_status,
    o.order_purchase_timestamp,
    p.payment_type,
    p.payment_value
FROM orders AS o
INNER JOIN payments AS p
ON o.order_id = p.order_id
LIMIT 10;

-- Monthly Revenue Analysis

SELECT
    DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m')
        AS order_month,
    ROUND(SUM(p.payment_value), 2)
        AS monthly_revenue
FROM orders AS o
INNER JOIN payments AS p
ON o.order_id = p.order_id
GROUP BY order_month
ORDER BY order_month;

-- Top 5 Revenue Generating Months

SELECT
    DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m')
        AS order_month,
    ROUND(SUM(p.payment_value), 2)
        AS total_revenue
FROM orders AS o
INNER JOIN payments AS p
ON o.order_id = p.order_id
GROUP BY order_month
ORDER BY total_revenue DESC
LIMIT 5;

-- Yearly Sales Analysis

SELECT
    YEAR(o.order_purchase_timestamp) AS order_year,
    COUNT(DISTINCT o.order_id) AS total_orders,
    ROUND(SUM(p.payment_value), 2) AS total_revenue
FROM orders AS o
INNER JOIN payments AS p
ON o.order_id = p.order_id
GROUP BY order_year
ORDER BY order_year;

-- Top 10 Highest Value Orders

SELECT
    o.order_id,
    ROUND(SUM(p.payment_value), 2)
        AS order_value
FROM orders AS o
INNER JOIN payments AS p
ON o.order_id = p.order_id
GROUP BY o.order_id
ORDER BY order_value DESC
LIMIT 10;

-- Total Unique Customers

SELECT
    COUNT(DISTINCT customer_unique_id)
    AS total_customers
FROM customers

-- Top 10 Customer Cities

SELECT
    customer_city,
    COUNT(DISTINCT customer_unique_id)
        AS total_customers
FROM customers
GROUP BY customer_city
ORDER BY total_customers DESC
LIMIT 10;

-- State-wise Customer Analysis

SELECT
    customer_state,
    COUNT(DISTINCT customer_unique_id)
        AS total_customers
FROM customers
GROUP BY customer_state
ORDER BY total_customers DESC;

-- Repeat Customer Analysis

SELECT
    c.customer_unique_id,
    COUNT(DISTINCT o.order_id) AS total_orders
FROM customers AS c
INNER JOIN orders AS o
ON c.customer_id = o.customer_id
GROUP BY c.customer_unique_id
HAVING COUNT(DISTINCT o.order_id) > 1
ORDER BY total_orders DESC;

-- Repeat Customer Rate

SELECT
    COUNT(*) AS total_customers,
    SUM(total_orders > 1) AS repeat_customers,
    ROUND(
        SUM(total_orders > 1) * 100.0 / COUNT(*),
        2
    ) AS repeat_customer_rate
FROM (
    SELECT
        c.customer_unique_id,
        COUNT(DISTINCT o.order_id) AS total_orders
    FROM customers AS c
    INNER JOIN orders AS o
    ON c.customer_id = o.customer_id
    GROUP BY c.customer_unique_id
) AS customer_orders;

-- Highest Spending Customers

SELECT
    c.customer_unique_id,
    COUNT(DISTINCT o.order_id) AS total_orders,
    ROUND(SUM(p.payment_value), 2)
        AS total_spending
FROM customers AS c
INNER JOIN orders AS o
ON c.customer_id = o.customer_id
INNER JOIN payments AS p
ON o.order_id = p.order_id
GROUP BY c.customer_unique_id
ORDER BY total_spending DESC
LIMIT 10;

-- Average Customer Spending

SELECT
    ROUND(
        SUM(p.payment_value) /
        COUNT(DISTINCT c.customer_unique_id), 2
    ) AS average_customer_spending
FROM customers AS c
INNER JOIN orders AS o
ON c.customer_id = o.customer_id
INNER JOIN payments AS p
ON o.order_id = p.order_id;

-- Total Products and Categories

SELECT
    COUNT(DISTINCT product_id) AS total_products,
    COUNT(DISTINCT product_category_name)
        AS total_categories
FROM products;

-- Best-Selling Products

SELECT
    product_id,
    COUNT(*) AS units_sold
FROM order_items
GROUP BY product_id
ORDER BY units_sold DESC
LIMIT 10;

-- Most Popular Categories

SELECT
    COALESCE(
        ct.product_category_name_english,
        p.product_category_name,
        'Unknown'
    ) AS category,
    COUNT(*) AS units_sold
FROM order_items AS oi
INNER JOIN products AS p
ON oi.product_id = p.product_id
LEFT JOIN category_translation AS ct
ON p.product_category_name =
   ct.product_category_name
GROUP BY category
ORDER BY units_sold DESC
LIMIT 10;

-- Category-wise Sales Analysis

SELECT
    COALESCE(
        ct.product_category_name_english,
        p.product_category_name,
        'Unknown'
    ) AS category,
    ROUND(SUM(oi.price), 2) AS total_sales
FROM order_items AS oi
INNER JOIN products AS p
ON oi.product_id = p.product_id
LEFT JOIN category_translation AS ct
ON p.product_category_name =
   ct.product_category_name
GROUP BY category
ORDER BY total_sales DESC
LIMIT 10;

-- Average Product Selling Price

SELECT
    ROUND(AVG(price), 2)
        AS average_selling_price
FROM order_items;

-- Freight Charges Analysis

SELECT
    ROUND(SUM(freight_value), 2)
        AS total_freight_charges,
    ROUND(AVG(freight_value), 2)
        AS average_freight_charge,
    MAX(freight_value)
        AS highest_freight_charge,
    MIN(freight_value)
        AS lowest_freight_charge
FROM order_items;

-- Total Sales Value Summary

SELECT
    COUNT(*) AS total_units_ordered,
    ROUND(SUM(price), 2) AS product_sales,
    ROUND(SUM(freight_value), 2)
        AS freight_charges,
    ROUND(SUM(price + freight_value), 2)
        AS total_order_item_value
FROM order_items;

USE ecommerce_db;

-- Average Customer Rating

SELECT
    ROUND(AVG(review_score), 2)
        AS average_rating
FROM reviews;

-- Rating Distribution

SELECT
    review_score,
    COUNT(*) AS total_reviews
FROM reviews
GROUP BY review_score
ORDER BY review_score DESC;

-- Customer Satisfaction Rate

SELECT
    COUNT(*) AS total_reviews,
    SUM(review_score >= 4) AS positive_reviews,
    ROUND(
        SUM(review_score >= 4)
        * 100.0 / COUNT(*), 2
    ) AS satisfaction_rate
FROM reviews;

-- Rating-Based Sentiment Analysis

SELECT
    CASE
        WHEN review_score >= 4 THEN 'Positive'
        WHEN review_score = 3 THEN 'Neutral'
        ELSE 'Negative'
    END AS sentiment,
    COUNT(*) AS total_reviews
FROM reviews
GROUP BY sentiment;

-- Delivery Performance vs Customer Rating

SELECT
    CASE
        WHEN o.order_delivered_customer_date <=
             o.order_estimated_delivery_date
        THEN 'On Time'
        ELSE 'Late'
    END AS delivery_performance,

    COUNT(*) AS total_reviews,
    ROUND(AVG(r.review_score), 2)
        AS average_rating

FROM orders AS o
INNER JOIN reviews AS r
ON o.order_id = r.order_id

WHERE o.order_status = 'delivered'
AND o.order_delivered_customer_date IS NOT NULL
AND o.order_estimated_delivery_date IS NOT NULL

GROUP BY delivery_performance;

-- Monthly Revenue using CTE

WITH monthly_sales AS (
    SELECT
        DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m')
            AS order_month,
        SUM(p.payment_value) AS revenue
    FROM orders AS o
    INNER JOIN payments AS p
    ON o.order_id = p.order_id
    GROUP BY order_month
)
SELECT
    order_month,
    ROUND(revenue, 2) AS monthly_revenue
FROM monthly_sales
ORDER BY order_month;

-- Rank Products by Sales Value

SELECT
    product_id,
    ROUND(SUM(price), 2) AS total_sales,
    RANK() OVER (
        ORDER BY SUM(price) DESC
    ) AS sales_rank
FROM order_items
GROUP BY product_id
LIMIT 10;

-- Category Ranking

SELECT
    COALESCE(
        ct.product_category_name_english,
        p.product_category_name,
        'Unknown'
    ) AS category,
    COUNT(*) AS units_sold,
    DENSE_RANK() OVER (
        ORDER BY COUNT(*) DESC
    ) AS category_rank
FROM order_items AS oi
INNER JOIN products AS p
ON oi.product_id = p.product_id
LEFT JOIN category_translation AS ct
ON p.product_category_name =
   ct.product_category_name
GROUP BY category
ORDER BY category_rank
LIMIT 10;

-- Monthly Revenue Growth

WITH monthly_sales AS (
    SELECT
        DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m')
            AS order_month,
        SUM(p.payment_value) AS revenue
    FROM orders AS o
    INNER JOIN payments AS p
    ON o.order_id = p.order_id
    GROUP BY order_month
),
growth_data AS (
    SELECT
        order_month,
        revenue,
        LAG(revenue) OVER (
            ORDER BY order_month
        ) AS previous_revenue
    FROM monthly_sales
)
SELECT
    order_month,
    ROUND(revenue, 2) AS current_revenue,
    ROUND(previous_revenue, 2) AS previous_revenue,
    ROUND(
        (revenue - previous_revenue) * 100.0 /
        NULLIF(previous_revenue, 0), 2
    ) AS growth_percentage
FROM growth_data
ORDER BY order_month;

-- Running Total Revenue

WITH monthly_sales AS (
    SELECT
        DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m')
            AS order_month,
        SUM(p.payment_value) AS revenue
    FROM orders AS o
    INNER JOIN payments AS p
    ON o.order_id = p.order_id
    GROUP BY order_month
)
SELECT
    order_month,
    ROUND(revenue, 2) AS monthly_revenue,
    ROUND(
        SUM(revenue) OVER (
            ORDER BY order_month
            ROWS BETWEEN UNBOUNDED PRECEDING
            AND CURRENT ROW
        ), 2
    ) AS running_total
FROM monthly_sales
ORDER BY order_month;

-- =====================================
-- FINAL E-COMMERCE KPI SUMMARY
-- =====================================

SELECT

    (SELECT COUNT(*) FROM orders)
        AS total_orders,

    (SELECT COUNT(DISTINCT customer_unique_id)
     FROM customers)
        AS total_customers,

    (SELECT COUNT(DISTINCT product_id)
     FROM products)
        AS total_products,

    (SELECT ROUND(SUM(payment_value), 2)
     FROM payments)
        AS total_revenue,

    (SELECT ROUND(
        SUM(payment_value) /
        COUNT(DISTINCT order_id), 2)
     FROM payments)
        AS average_order_value,

    (SELECT ROUND(
        SUM(order_status = 'delivered')
        * 100.0 / COUNT(*), 2)
     FROM orders)
        AS delivery_success_rate,

    (SELECT ROUND(AVG(TIMESTAMPDIFF(
        DAY,
        order_purchase_timestamp,
        order_delivered_customer_date
     )), 2)
     FROM orders
     WHERE order_status = 'delivered'
     AND order_delivered_customer_date IS NOT NULL)
        AS average_delivery_days,

    (SELECT ROUND(AVG(review_score), 2)
     FROM reviews)
        AS average_rating,

    (SELECT ROUND(
        SUM(review_score >= 4)
        * 100.0 / COUNT(*), 2)
     FROM reviews)
        AS satisfaction_rate,

    (SELECT ROUND(
        SUM(order_status = 'canceled')
        * 100.0 / COUNT(*), 2)
     FROM orders)
        AS cancellation_rate;
        
        -- Final Database Verification

SHOW TABLES;

-- Final Record Count Verification

SELECT 'orders' AS table_name,
COUNT(*) AS total_records FROM orders

UNION ALL
SELECT 'payments', COUNT(*) FROM payments

UNION ALL
SELECT 'customers', COUNT(*) FROM customers

UNION ALL
SELECT 'products', COUNT(*) FROM products

UNION ALL
SELECT 'order_items', COUNT(*) FROM order_items

UNION ALL
SELECT 'category_translation',
COUNT(*) FROM category_translation

UNION ALL
SELECT 'reviews', COUNT(*) FROM reviews;
