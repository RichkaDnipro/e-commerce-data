SELECT o.order_id, o.order_status
  FROM {schema}.orders o
  LEFT JOIN {schema}.order_payments p ON p.order_id = o.order_id
 WHERE p.order_id IS NULL;
