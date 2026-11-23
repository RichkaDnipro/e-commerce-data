SELECT review_id, review_score
  FROM {schema}.order_reviews
 WHERE review_score NOT BETWEEN 1 AND 5 OR review_score IS NULL;
