SELECT product_id, rn
  FROM (SELECT product_id, ROW_NUMBER() OVER (PARTITION BY product_id) AS rn FROM {schema}.products) t
 WHERE rn > 1;
