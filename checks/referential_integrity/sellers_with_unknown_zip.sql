SELECT s.seller_id, s.seller_zip_code_prefix, s.seller_city
  FROM {schema}.sellers s
 WHERE NOT EXISTS (SELECT 1 FROM {schema}.geolocation g
                    WHERE g.geolocation_zip_code_prefix = s.seller_zip_code_prefix);
