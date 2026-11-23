WITH item_lines AS (
    SELECT order_id,
           SUM(price + freight_value) OVER (PARTITION BY order_id) AS items_total,
           ROW_NUMBER() OVER (PARTITION BY order_id) AS rn
      FROM {schema}.order_items
), payment_lines AS (
    SELECT order_id,
           SUM(payment_value) OVER (PARTITION BY order_id ORDER BY payment_sequential) AS running_paid,
           ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY payment_sequential DESC) AS rn_desc
      FROM {schema}.order_payments
)
SELECT i.order_id,
       i.items_total,
       p.running_paid AS paid_total,
       p.running_paid - i.items_total AS difference
  FROM item_lines i
  JOIN payment_lines p ON p.order_id = i.order_id AND p.rn_desc = 1
 WHERE i.rn = 1
   AND ABS(p.running_paid - i.items_total) > 0.01;
