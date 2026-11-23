SELECT order_id, order_status
  FROM {schema}.orders
 WHERE order_status NOT IN ('created', 'approved', 'invoiced', 'processing',
                            'shipped', 'delivered', 'canceled', 'unavailable');
