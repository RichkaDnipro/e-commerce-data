SELECT order_id, order_status, order_delivered_customer_date
  FROM {schema}.orders
 WHERE order_status <> 'delivered'
   AND order_delivered_customer_date IS NOT NULL;
