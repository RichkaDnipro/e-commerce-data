SELECT o.order_id, o.order_status
  FROM {schema}.orders o
  LEFT JOIN {schema}.order_items i ON i.order_id = o.order_id
 WHERE o.order_status IN ('invoiced', 'shipped', 'delivered')
   AND i.order_id IS NULL;
