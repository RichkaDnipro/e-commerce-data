SELECT geolocation_zip_code_prefix, geolocation_lat, geolocation_lng, rn
  FROM (SELECT geolocation_zip_code_prefix, geolocation_lat, geolocation_lng,
               ROW_NUMBER() OVER (PARTITION BY geolocation_zip_code_prefix, geolocation_lat, geolocation_lng,
                                               geolocation_city, geolocation_state) AS rn
          FROM {schema}.geolocation) t
 WHERE rn > 1;
