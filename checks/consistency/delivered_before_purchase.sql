SELECT order_id, order_purchase_timestamp, order_approved_at, order_delivered_customer_date
  FROM {schema}.orders
 WHERE order_delivered_customer_date < order_purchase_timestamp
    OR order_approved_at < order_purchase_timestamp;
