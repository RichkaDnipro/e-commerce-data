SELECT customer_id, rn
  FROM (SELECT customer_id, ROW_NUMBER() OVER (PARTITION BY customer_id) AS rn FROM {schema}.customers) t
 WHERE rn > 1;
