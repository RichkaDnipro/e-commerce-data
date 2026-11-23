SELECT i.order_id, i.order_item_id, i.seller_id
  FROM {schema}.order_items i
  LEFT JOIN {schema}.sellers s ON s.seller_id = i.seller_id
 WHERE s.seller_id IS NULL;
