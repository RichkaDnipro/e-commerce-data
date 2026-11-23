SELECT r.review_id, r.order_id
  FROM {schema}.order_reviews r
  LEFT JOIN {schema}.orders o ON o.order_id = r.order_id
 WHERE o.order_id IS NULL;
