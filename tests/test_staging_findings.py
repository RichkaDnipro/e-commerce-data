import pytest

from dq.checks import load_checks, run_check

CHECKS = {c.name: c for c in load_checks()}

EXPECTED_RAW_ISSUES = {
    "delivered_orders_without_delivery_date": 8,
    "duplicate_review_ids": 814,
    "duplicate_geolocation_rows": 261_831,
    "coordinates_outside_brazil": 42,
    "products_with_untranslated_category": 13,
    "invalid_payment_type": 3,
    "invalid_installments": 2,
    "carrier_pickup_before_purchase": 166,
    "delivered_before_carrier_pickup": 23,
    "delivery_date_on_undelivered_order": 6,
    "orders_without_payments": 1,
    "fulfilled_orders_without_items": 3,
}


@pytest.mark.parametrize("name,expected", EXPECTED_RAW_ISSUES.items())
def test_checks_detect_known_raw_issues(conn, name, expected):
    assert run_check(conn, CHECKS[name], "staging").violations == expected


def test_constraints_block_bad_rows(conn):
    bad_rows = [
        "INSERT INTO core.order_reviews VALUES (repeat('a', 32), (SELECT order_id FROM core.orders LIMIT 1), 6, NULL, NULL, now(), now())",
        "INSERT INTO core.order_items SELECT order_id, 999, product_id, seller_id, now(), -1, 0 FROM core.order_items LIMIT 1",
        "INSERT INTO core.order_items SELECT repeat('f', 32), 1, product_id, seller_id, now(), 10, 0 FROM core.order_items LIMIT 1",
        "UPDATE core.orders SET order_delivered_customer_date = NULL WHERE order_id = (SELECT order_id FROM core.orders WHERE order_status = 'delivered' LIMIT 1)",
    ]
    for statement in bad_rows:
        with pytest.raises(Exception), conn.transaction():
            conn.execute(statement)
