SELECT order_id, order_approved_at, order_delivered_customer_date
  FROM {schema}.orders
 WHERE order_delivered_customer_date < order_approved_at;
