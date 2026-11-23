BEGIN;

CREATE PROCEDURE quarantine.publish(entity text)
LANGUAGE plpgsql AS $$
DECLARE
    cols text;
BEGIN
    SELECT string_agg(quote_ident(column_name), ', ' ORDER BY ordinal_position)
      INTO cols
      FROM information_schema.columns
     WHERE table_schema = 'staging' AND table_name = entity;

    EXECUTE format(
        'INSERT INTO quarantine.rejects (source_table, reason, record)
         SELECT %L, reject_reason, to_jsonb(f) - ''reject_reason'' FROM %I f WHERE reject_reason IS NOT NULL',
        entity, 'f_' || entity);

    EXECUTE format(
        'INSERT INTO core.%I (%s) SELECT %s FROM %I WHERE reject_reason IS NULL',
        entity, cols, cols, 'f_' || entity);
END $$;


CREATE TEMP TABLE f_geolocation ON COMMIT DROP AS
SELECT g.*,
       CASE
           WHEN geolocation_zip_code_prefix !~ '^[0-9]{5}$' THEN 'invalid zip prefix'
           WHEN geolocation_state NOT IN (SELECT state_code FROM core.states) THEN 'invalid state'
           WHEN geolocation_lat NOT BETWEEN -34 AND 6
             OR geolocation_lng NOT BETWEEN -74 AND -34 THEN 'coordinates outside Brazil'
           WHEN row_number() OVER (
                    PARTITION BY geolocation_zip_code_prefix, geolocation_lat, geolocation_lng,
                                 geolocation_city, geolocation_state) > 1 THEN 'duplicate row'
       END AS reject_reason
  FROM staging.geolocation g;
CALL quarantine.publish('geolocation');


CREATE TEMP TABLE f_customers ON COMMIT DROP AS
SELECT c.*,
       CASE
           WHEN customer_id !~ '^[0-9a-f]{32}$' OR customer_unique_id !~ '^[0-9a-f]{32}$' THEN 'invalid id'
           WHEN customer_zip_code_prefix !~ '^[0-9]{5}$' THEN 'invalid zip prefix'
           WHEN customer_state NOT IN (SELECT state_code FROM core.states) THEN 'invalid state'
           WHEN customer_city IS NULL THEN 'missing city'
           WHEN row_number() OVER (PARTITION BY customer_id) > 1 THEN 'duplicate customer_id'
       END AS reject_reason
  FROM staging.customers c;
CALL quarantine.publish('customers');


CREATE TEMP TABLE f_sellers ON COMMIT DROP AS
SELECT s.*,
       CASE
           WHEN seller_id !~ '^[0-9a-f]{32}$' THEN 'invalid id'
           WHEN seller_zip_code_prefix !~ '^[0-9]{5}$' THEN 'invalid zip prefix'
           WHEN seller_state NOT IN (SELECT state_code FROM core.states) THEN 'invalid state'
           WHEN seller_city IS NULL THEN 'missing city'
           WHEN row_number() OVER (PARTITION BY seller_id) > 1 THEN 'duplicate seller_id'
       END AS reject_reason
  FROM staging.sellers s;
CALL quarantine.publish('sellers');


CREATE TEMP TABLE f_product_categories ON COMMIT DROP AS
SELECT pc.*,
       CASE
           WHEN product_category_name IS NULL OR product_category_name_english IS NULL THEN 'missing name'
           WHEN row_number() OVER (PARTITION BY product_category_name) > 1 THEN 'duplicate category'
       END AS reject_reason
  FROM staging.product_categories pc;
CALL quarantine.publish('product_categories');

INSERT INTO core.product_categories (product_category_name, product_category_name_english, is_manual_patch)
SELECT DISTINCT p.product_category_name,
       COALESCE(m.english, p.product_category_name),
       true
  FROM staging.products p
  LEFT JOIN (VALUES
        ('pc_gamer', 'pc_gamer'),
        ('portateis_cozinha_e_preparadores_de_alimentos', 'portable_kitchen_and_food_preparers')
       ) AS m (name, english) ON m.name = p.product_category_name
 WHERE p.product_category_name IS NOT NULL
   AND p.product_category_name NOT IN (SELECT product_category_name FROM core.product_categories);


CREATE TEMP TABLE f_products ON COMMIT DROP AS
SELECT p.*,
       CASE
           WHEN product_id !~ '^[0-9a-f]{32}$' THEN 'invalid id'
           WHEN product_weight_g < 0
             OR product_length_cm <= 0 OR product_height_cm <= 0 OR product_width_cm <= 0 THEN 'invalid dimensions'
           WHEN row_number() OVER (PARTITION BY product_id) > 1 THEN 'duplicate product_id'
       END AS reject_reason
  FROM staging.products p;
CALL quarantine.publish('products');


CREATE TEMP TABLE f_orders ON COMMIT DROP AS
SELECT o.*,
       CASE
           WHEN order_id !~ '^[0-9a-f]{32}$' THEN 'invalid id'
           WHEN NOT EXISTS (SELECT 1 FROM core.customers c WHERE c.customer_id = o.customer_id) THEN 'unknown customer'
           WHEN order_status NOT IN ('created','approved','invoiced','processing','shipped',
                                     'delivered','canceled','unavailable') THEN 'invalid status'
           WHEN order_purchase_timestamp IS NULL OR order_estimated_delivery_date IS NULL THEN 'missing mandatory date'
           WHEN order_status = 'delivered' AND order_delivered_customer_date IS NULL THEN 'delivered without delivery date'
           WHEN order_status <> 'delivered' AND order_delivered_customer_date IS NOT NULL THEN 'delivery date on undelivered order'
           WHEN order_approved_at < order_purchase_timestamp THEN 'approved before purchase'
           WHEN order_delivered_carrier_date < order_purchase_timestamp THEN 'carrier pickup before purchase'
           WHEN order_delivered_customer_date < order_delivered_carrier_date THEN 'delivered before carrier pickup'
           WHEN order_estimated_delivery_date < order_purchase_timestamp THEN 'estimated delivery before purchase'
           WHEN order_status IN ('invoiced','shipped','delivered')
            AND order_id NOT IN (SELECT order_id FROM staging.order_items) THEN 'fulfilled order without items'
           WHEN order_id NOT IN (SELECT order_id FROM staging.order_payments
                                  WHERE payment_type IN ('credit_card','boleto','voucher','debit_card')
                                    AND payment_installments >= 1
                                    AND payment_value >= 0) THEN 'order without valid payments'
           WHEN row_number() OVER (PARTITION BY order_id) > 1 THEN 'duplicate order_id'
       END AS reject_reason
  FROM staging.orders o;
CALL quarantine.publish('orders');


CREATE TEMP TABLE f_order_items ON COMMIT DROP AS
SELECT i.*,
       CASE
           WHEN NOT EXISTS (SELECT 1 FROM core.orders o WHERE o.order_id = i.order_id)
               THEN CASE WHEN order_id IN (SELECT order_id FROM staging.orders)
                         THEN 'parent order rejected' ELSE 'unknown order' END
           WHEN NOT EXISTS (SELECT 1 FROM core.products p WHERE p.product_id = i.product_id) THEN 'unknown product'
           WHEN NOT EXISTS (SELECT 1 FROM core.sellers s WHERE s.seller_id = i.seller_id) THEN 'unknown seller'
           WHEN price IS NULL OR price <= 0 THEN 'non-positive price'
           WHEN freight_value IS NULL OR freight_value < 0 THEN 'negative freight'
           WHEN row_number() OVER (PARTITION BY order_id, order_item_id) > 1 THEN 'duplicate item key'
       END AS reject_reason
  FROM staging.order_items i;
CALL quarantine.publish('order_items');


CREATE TEMP TABLE f_order_payments ON COMMIT DROP AS
SELECT p.*,
       CASE
           WHEN NOT EXISTS (SELECT 1 FROM core.orders o WHERE o.order_id = p.order_id)
               THEN CASE WHEN order_id IN (SELECT order_id FROM staging.orders)
                         THEN 'parent order rejected' ELSE 'unknown order' END
           WHEN payment_type NOT IN ('credit_card','boleto','voucher','debit_card') THEN 'invalid payment type'
           WHEN payment_installments IS NULL OR payment_installments < 1 THEN 'invalid installments'
           WHEN payment_value IS NULL OR payment_value < 0 THEN 'negative payment value'
           WHEN row_number() OVER (PARTITION BY order_id, payment_sequential) > 1 THEN 'duplicate payment key'
       END AS reject_reason
  FROM staging.order_payments p;
CALL quarantine.publish('order_payments');


CREATE TEMP TABLE f_order_reviews ON COMMIT DROP AS
SELECT r.*,
       CASE
           WHEN NOT EXISTS (SELECT 1 FROM core.orders o WHERE o.order_id = r.order_id)
               THEN CASE WHEN order_id IN (SELECT order_id FROM staging.orders)
                         THEN 'parent order rejected' ELSE 'unknown order' END
           WHEN review_score IS NULL OR review_score NOT BETWEEN 1 AND 5 THEN 'score out of range'
           WHEN review_answer_timestamp < review_creation_date THEN 'answered before creation'
           WHEN row_number() OVER (PARTITION BY review_id ORDER BY review_answer_timestamp DESC, order_id) > 1
               THEN 'duplicate review_id'
       END AS reject_reason
  FROM staging.order_reviews r;
CALL quarantine.publish('order_reviews');

DROP PROCEDURE quarantine.publish(text);

COMMIT;

ANALYZE;
