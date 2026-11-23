SELECT order_id, order_delivered_carrier_date, order_delivered_customer_date
  FROM {schema}.orders
 WHERE order_delivered_customer_date < order_delivered_carrier_date;
