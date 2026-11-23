SELECT order_id, order_item_id, rn
  FROM (SELECT order_id, order_item_id,
               ROW_NUMBER() OVER (PARTITION BY order_id, order_item_id) AS rn
          FROM {schema}.order_items) t
 WHERE rn > 1;
