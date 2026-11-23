SELECT p.order_id, p.payment_sequential
  FROM {schema}.order_payments p
  LEFT JOIN {schema}.orders o ON o.order_id = p.order_id
 WHERE o.order_id IS NULL;
