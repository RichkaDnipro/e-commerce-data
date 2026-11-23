SELECT review_id, review_creation_date, review_answer_timestamp
  FROM {schema}.order_reviews
 WHERE review_answer_timestamp < review_creation_date;
