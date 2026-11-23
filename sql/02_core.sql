DROP SCHEMA IF EXISTS core CASCADE;
DROP SCHEMA IF EXISTS quarantine CASCADE;
CREATE SCHEMA core;
CREATE SCHEMA quarantine;

CREATE TABLE quarantine.rejects (
    reject_id    bigserial PRIMARY KEY,
    source_table text        NOT NULL,
    reason       text        NOT NULL,
    record       jsonb       NOT NULL,
    rejected_at  timestamptz NOT NULL DEFAULT now()
);

CREATE DOMAIN core.zip_prefix AS char(5) CHECK (VALUE ~ '^[0-9]{5}$');
CREATE DOMAIN core.hex_id AS char(32) CHECK (VALUE ~ '^[0-9a-f]{32}$');

CREATE TABLE core.states (
    state_code char(2) PRIMARY KEY
);
INSERT INTO core.states VALUES
    ('AC'),('AL'),('AM'),('AP'),('BA'),('CE'),('DF'),('ES'),('GO'),('MA'),('MG'),('MS'),('MT'),('PA'),
    ('PB'),('PE'),('PI'),('PR'),('RJ'),('RN'),('RO'),('RR'),('RS'),('SC'),('SE'),('SP'),('TO');

CREATE TABLE core.geolocation (
    geolocation_id              integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    geolocation_zip_code_prefix core.zip_prefix  NOT NULL,
    geolocation_lat             double precision NOT NULL CHECK (geolocation_lat BETWEEN -34 AND 6),
    geolocation_lng             double precision NOT NULL CHECK (geolocation_lng BETWEEN -74 AND -34),
    geolocation_city            text             NOT NULL,
    geolocation_state           char(2)          NOT NULL REFERENCES core.states,
    UNIQUE (geolocation_zip_code_prefix, geolocation_lat, geolocation_lng, geolocation_city, geolocation_state)
);
CREATE INDEX ON core.geolocation (geolocation_zip_code_prefix);

CREATE TABLE core.customers (
    customer_id              core.hex_id     PRIMARY KEY,
    customer_unique_id       core.hex_id     NOT NULL,
    customer_zip_code_prefix core.zip_prefix NOT NULL,
    customer_city            text            NOT NULL,
    customer_state           char(2)         NOT NULL REFERENCES core.states
);

CREATE TABLE core.sellers (
    seller_id              core.hex_id     PRIMARY KEY,
    seller_zip_code_prefix core.zip_prefix NOT NULL,
    seller_city            text            NOT NULL,
    seller_state           char(2)         NOT NULL REFERENCES core.states
);

CREATE TABLE core.product_categories (
    product_category_name         text    PRIMARY KEY,
    product_category_name_english text    NOT NULL,
    is_manual_patch               boolean NOT NULL DEFAULT false
);

CREATE TABLE core.products (
    product_id                 core.hex_id PRIMARY KEY,
    product_category_name      text REFERENCES core.product_categories,
    product_name_length        integer CHECK (product_name_length > 0),
    product_description_length integer CHECK (product_description_length > 0),
    product_photos_qty         integer CHECK (product_photos_qty >= 0),
    product_weight_g           integer CHECK (product_weight_g >= 0),
    product_length_cm          integer CHECK (product_length_cm > 0),
    product_height_cm          integer CHECK (product_height_cm > 0),
    product_width_cm           integer CHECK (product_width_cm > 0)
);

CREATE TABLE core.orders (
    order_id                      core.hex_id PRIMARY KEY,
    customer_id                   core.hex_id NOT NULL UNIQUE REFERENCES core.customers,
    order_status                  text        NOT NULL CHECK (order_status IN (
        'created','approved','invoiced','processing','shipped','delivered','canceled','unavailable'
    )),
    order_purchase_timestamp      timestamp NOT NULL,
    order_approved_at             timestamp CHECK (order_approved_at >= order_purchase_timestamp),
    order_delivered_carrier_date  timestamp CHECK (order_delivered_carrier_date >= order_purchase_timestamp),
    order_delivered_customer_date timestamp CHECK (order_delivered_customer_date >= order_delivered_carrier_date),
    order_estimated_delivery_date timestamp NOT NULL CHECK (order_estimated_delivery_date >= order_purchase_timestamp),
    CHECK (order_status <> 'delivered' OR order_delivered_customer_date IS NOT NULL),
    CHECK (order_status = 'delivered' OR order_delivered_customer_date IS NULL)
);

CREATE TABLE core.order_items (
    order_id            core.hex_id   NOT NULL REFERENCES core.orders,
    order_item_id       integer       NOT NULL CHECK (order_item_id > 0),
    product_id          core.hex_id   NOT NULL REFERENCES core.products,
    seller_id           core.hex_id   NOT NULL REFERENCES core.sellers,
    shipping_limit_date timestamp     NOT NULL,
    price               numeric(10,2) NOT NULL CHECK (price > 0),
    freight_value       numeric(10,2) NOT NULL CHECK (freight_value >= 0),
    PRIMARY KEY (order_id, order_item_id)
);
CREATE INDEX ON core.order_items (product_id);
CREATE INDEX ON core.order_items (seller_id);

CREATE TABLE core.order_payments (
    order_id             core.hex_id   NOT NULL REFERENCES core.orders,
    payment_sequential   integer       NOT NULL CHECK (payment_sequential > 0),
    payment_type         text          NOT NULL CHECK (payment_type IN ('credit_card','boleto','voucher','debit_card')),
    payment_installments integer       NOT NULL CHECK (payment_installments >= 1),
    payment_value        numeric(10,2) NOT NULL CHECK (payment_value >= 0),
    PRIMARY KEY (order_id, payment_sequential)
);

CREATE TABLE core.order_reviews (
    review_id               core.hex_id PRIMARY KEY,
    order_id                core.hex_id NOT NULL REFERENCES core.orders,
    review_score            smallint    NOT NULL CHECK (review_score BETWEEN 1 AND 5),
    review_comment_title    text,
    review_comment_message  text,
    review_creation_date    timestamp   NOT NULL,
    review_answer_timestamp timestamp   NOT NULL CHECK (review_answer_timestamp >= review_creation_date)
);
CREATE INDEX ON core.order_reviews (order_id);
