SELECT i.order_id, i.order_item_id
  FROM {schema}.order_items i
  LEFT JOIN {schema}.orders o ON o.order_id = i.order_id
 WHERE o.order_id IS NULL;
