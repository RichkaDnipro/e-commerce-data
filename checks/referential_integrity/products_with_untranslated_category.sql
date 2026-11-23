SELECT p.product_id, p.product_category_name
  FROM {schema}.products p
  LEFT JOIN {schema}.product_categories c ON c.product_category_name = p.product_category_name
 WHERE p.product_category_name IS NOT NULL
   AND c.product_category_name IS NULL;
