SELECT geolocation_zip_code_prefix, geolocation_lat, geolocation_lng, geolocation_city, geolocation_state
  FROM {schema}.geolocation
 WHERE geolocation_lat NOT BETWEEN -34 AND 6
    OR geolocation_lng NOT BETWEEN -74 AND -34;
