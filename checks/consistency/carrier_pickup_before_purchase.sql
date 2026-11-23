SELECT order_id, order_purchase_timestamp, order_delivered_carrier_date
  FROM {schema}.orders
 WHERE order_delivered_carrier_date < order_purchase_timestamp;
