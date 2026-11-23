SELECT product_id, product_category_name, product_weight_g
  FROM {schema}.products
 WHERE product_weight_g IS NULL OR product_weight_g = 0;
