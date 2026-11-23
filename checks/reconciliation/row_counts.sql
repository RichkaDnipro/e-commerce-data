WITH staging_counts (table_name, rows) AS (
    SELECT 'customers', count(*) FROM staging.customers UNION ALL
    SELECT 'geolocation', count(*) FROM staging.geolocation UNION ALL
    SELECT 'sellers', count(*) FROM staging.sellers UNION ALL
    SELECT 'product_categories', count(*) FROM staging.product_categories UNION ALL
    SELECT 'products', count(*) FROM staging.products UNION ALL
    SELECT 'orders', count(*) FROM staging.orders UNION ALL
    SELECT 'order_items', count(*) FROM staging.order_items UNION ALL
    SELECT 'order_payments', count(*) FROM staging.order_payments UNION ALL
    SELECT 'order_reviews', count(*) FROM staging.order_reviews
), core_counts (table_name, rows) AS (
    SELECT 'customers', count(*) FROM core.customers UNION ALL
    SELECT 'geolocation', count(*) FROM core.geolocation UNION ALL
    SELECT 'sellers', count(*) FROM core.sellers UNION ALL
    SELECT 'product_categories', count(*) FROM core.product_categories WHERE NOT is_manual_patch UNION ALL
    SELECT 'products', count(*) FROM core.products UNION ALL
    SELECT 'orders', count(*) FROM core.orders UNION ALL
    SELECT 'order_items', count(*) FROM core.order_items UNION ALL
    SELECT 'order_payments', count(*) FROM core.order_payments UNION ALL
    SELECT 'order_reviews', count(*) FROM core.order_reviews
), rejected_counts AS (
    SELECT source_table AS table_name, count(*) AS rows
      FROM quarantine.rejects
     GROUP BY source_table
)
SELECT s.table_name,
       s.rows AS staging_rows,
       c.rows AS core_rows,
       COALESCE(r.rows, 0) AS rejected_rows
  FROM staging_counts s
  JOIN core_counts c USING (table_name)
  LEFT JOIN rejected_counts r USING (table_name)
 WHERE s.rows <> c.rows + COALESCE(r.rows, 0);
