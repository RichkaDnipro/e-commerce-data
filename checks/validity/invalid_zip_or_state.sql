WITH states (state_code) AS (
    VALUES ('AC'),('AL'),('AM'),('AP'),('BA'),('CE'),('DF'),('ES'),('GO'),('MA'),('MG'),('MS'),('MT'),('PA'),
           ('PB'),('PE'),('PI'),('PR'),('RJ'),('RN'),('RO'),('RR'),('RS'),('SC'),('SE'),('SP'),('TO')
), addresses AS (
    SELECT 'customer' AS entity, customer_id::text AS id, customer_zip_code_prefix::text AS zip, customer_state::text AS state
      FROM {schema}.customers
    UNION ALL
    SELECT 'seller', seller_id::text, seller_zip_code_prefix::text, seller_state::text
      FROM {schema}.sellers
)
SELECT a.*
  FROM addresses a
 WHERE a.zip !~ '^[0-9]{5}$'
    OR a.state NOT IN (SELECT state_code FROM states);
