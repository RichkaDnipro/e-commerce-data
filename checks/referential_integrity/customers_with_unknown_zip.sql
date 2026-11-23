SELECT c.customer_id, c.customer_zip_code_prefix, c.customer_city
  FROM {schema}.customers c
 WHERE NOT EXISTS (SELECT 1 FROM {schema}.geolocation g
                    WHERE g.geolocation_zip_code_prefix = c.customer_zip_code_prefix);
