-- Q1 (easy): How many orders were delivered?
-- Expected answer: 96478
SELECT COUNT(*) AS delivered_orders
FROM orders
WHERE order_status = 'delivered';

-- Q2 (easy, trap: customer_unique_id): How many customers does Olist have?
-- Expected answer: 96096
-- Note: customer_id is per order (99441); customer_unique_id is the real person.
SELECT COUNT(DISTINCT customer_unique_id) AS distinct_customers
FROM customers;

-- Q3 (easy): How many sellers are there in each state?
-- Expected answer: AC:1,AM:1,BA:19,CE:13,DF:30,ES:23,GO:40,MA:1,MG:244,MS:5,MT:4,PA:1,PB:6,PE:9,PI:1,PR:349,RJ:171,RN:5,RO:2,RS:129,SC:190,SE:2,SP:1849,

SELECT seller_state,
count(distinct seller_id) as distinct_sellers
FROM sellers 
GROUP BY 1
ORDER BY 1;

-- Q4 (hard, traps: duplicated reviews + Portuguese/untranslated categories): What's the average review score by product category?
-- Expected answer: see evals/expected/q4.csv
-- Note: reviews are per order; orders with 2+ categories (727, <1%) count once in each category.
-- Note: 2 categories have no English translation (pc_gamer, portateis_cozinha_e_preparadores_de_alimentos) and keep their Portuguese name; products with no category are excluded.
WITH order_categories AS (
    -- one row per order + category, so each review counts only once
    SELECT DISTINCT oi.order_id,
           COALESCE(t.product_category_name_english, p.product_category_name) AS category
    FROM order_items oi
    JOIN products p ON oi.product_id = p.product_id
    LEFT JOIN product_category_name_translation t
      ON p.product_category_name = t.product_category_name
    WHERE p.product_category_name IS NOT NULL
)
SELECT oc.category,
       ROUND(AVG(r.review_score), 2) AS average_review
FROM order_categories oc
JOIN order_reviews r ON r.order_id = oc.order_id
GROUP BY oc.category
ORDER BY average_review DESC, category;

-- Q5 (medium): What's the total amount paid by payment type?
-- Expected answer: see evals/expected/q5.csv
SELECT op.payment_type,
       ROUND(SUM(op.payment_value), 2) AS total_amount
FROM order_payments op
JOIN orders o ON op.order_id = o.order_id
WHERE o.order_status = 'delivered'
GROUP BY 1
ORDER BY 1;

-- Q6 (medium): How many delivered orders came from each customer state?
-- Expected answer: see evals/expected/q6.csv
SELECT
c.customer_state,
count(DISTINCT o.order_id) as orders
FROM orders o
INNER JOIN customers c 
  ON o.customer_id = c.customer_id
WHERE o.order_status = 'delivered'
GROUP BY 1
ORDER BY 1;

-- Q7 (medium, trap: misspelled 'lenght' column): What's the average product description length by product category?
-- Note: product_description_lenght = number of characters in the description.
-- Expected answer: see evals/expected/q7.csv
SELECT COALESCE(t.product_category_name_english, p.product_category_name) AS product_category, 
ROUND(AVG(p.product_description_lenght), 2) AS average_product_description_length
FROM products p
LEFT JOIN product_category_name_translation t
ON p.product_category_name = t.product_category_name
WHERE p.product_category_name IS NOT NULL
GROUP BY 1
ORDER BY 1;

-- Q8 (hard, trap: business definition of "sold"): How many items were sold by sellers in each state?
-- Expected answer: see evals/expected/q8.csv
-- Note: "sold" = items from delivered orders (completed transactions). Canceled and other non-delivered orders are excluded.
-- Note: the dataset has no refund information, so refunds can't be excluded.
-- Note: state = seller's state (where the seller is located), not the customer's.
SELECT 
s.seller_state,
COUNT(*) AS items
FROM orders o 
INNER JOIN order_items oi 
  ON o.order_id = oi.order_id
INNER JOIN sellers s 
  ON oi.seller_id = s.seller_id
WHERE o.order_status = 'delivered'
GROUP BY 1
ORDER BY 1;

-- Q9 (medium, traps: customer_unique_id + business definition of "bought"): How many unique customers bought more than once?
-- Expected answer: 2801
-- Note: customer_id is per order, so counting by customer_id returns 0 repeat buyers. The real person is customer_unique_id.
-- Note: "bought" = delivered orders only (same definition as "sold" in Q8).

WITH recurrent_customers as (
    SELECT c.customer_unique_id
    FROM orders o
    JOIN customers c 
      ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
    HAVING COUNT(*) > 1
)
SELECT COUNT(*) as repeat_customers
FROM recurrent_customers;

-- Q10 (hard, traps: geolocation duplicates + coordinates outside Brazil + grain): What's the average distance in km between customer and seller for delivered orders?
-- Expected answer: (fill in after running)
-- Note: one distance per order + seller pair (a shipment); multiple items from the same seller in one order count once.
-- Note: geolocation reduced to one point per zip prefix (average lat/lng), excluding points outside Brazil.
-- Note: 487 shipments (0.5%) have no coordinates and are excluded.
-- Note: straight-line (Haversine) distance, Earth radius 6,371 km; not road distance.
WITH geo AS (
    SELECT geolocation_zip_code_prefix AS zip_prefix,
           AVG(geolocation_lat) AS lat,
           AVG(geolocation_lng) AS lng
    FROM geolocation
    WHERE geolocation_lat BETWEEN -33.8 AND 5.3
      AND geolocation_lng BETWEEN -74.0 AND -34.8
    GROUP BY 1
),
shipments AS (
    SELECT DISTINCT oi.order_id, oi.seller_id, o.customer_id
    FROM order_items oi
    JOIN orders o ON oi.order_id = o.order_id
    WHERE o.order_status = 'delivered'
),
distances AS (
    SELECT 2 * 6371 * ASIN(SQRT(
               POWER(SIN(RADIANS(sg.lat - cg.lat) / 2), 2) +
               COS(RADIANS(cg.lat)) * COS(RADIANS(sg.lat)) *
               POWER(SIN(RADIANS(sg.lng - cg.lng) / 2), 2)
           )) AS distance_km
    FROM shipments sh
    JOIN customers c ON sh.customer_id = c.customer_id
    JOIN sellers s   ON sh.seller_id   = s.seller_id
    JOIN geo cg      ON c.customer_zip_code_prefix = cg.zip_prefix
    JOIN geo sg      ON s.seller_zip_code_prefix   = sg.zip_prefix
)
SELECT ROUND(AVG(distance_km), 1) AS avg_distance_km
FROM distances;