SELECT order_id, rn
  FROM (SELECT order_id, ROW_NUMBER() OVER (PARTITION BY order_id) AS rn FROM {schema}.orders) t
 WHERE rn > 1;
