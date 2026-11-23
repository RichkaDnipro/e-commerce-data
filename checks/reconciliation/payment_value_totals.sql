WITH totals AS (
    SELECT (SELECT COALESCE(SUM(payment_value), 0) FROM staging.order_payments) AS staging_total,
           (SELECT COALESCE(SUM(payment_value), 0) FROM core.order_payments) AS core_total,
           (SELECT COALESCE(SUM((record ->> 'payment_value')::numeric), 0)
              FROM quarantine.rejects
             WHERE source_table = 'order_payments') AS rejected_total
)
SELECT *
  FROM totals
 WHERE staging_total <> core_total + rejected_total;
