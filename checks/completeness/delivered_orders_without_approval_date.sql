SELECT order_id, order_purchase_timestamp, order_delivered_customer_date
  FROM {schema}.orders
 WHERE order_status = 'delivered'
   AND order_approved_at IS NULL;
