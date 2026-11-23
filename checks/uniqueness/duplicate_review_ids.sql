SELECT review_id, order_id, rn
  FROM (SELECT review_id, order_id,
               ROW_NUMBER() OVER (PARTITION BY review_id ORDER BY review_answer_timestamp DESC) AS rn
          FROM {schema}.order_reviews) t
 WHERE rn > 1;
