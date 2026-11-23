# Data quality report

| Dimension | Check | Severity | Staging (raw) | Core (clean) | Core status |
|---|---|---|---:|---:|:---:|
| completeness | `delivered_orders_without_delivery_date` | error | 8 (0.008%) | 0 | ✅ |
| completeness | `delivered_orders_without_approval_date` | warn | 14 (0.014%) | 14 (0.014%) | ✅ |
| completeness | `products_without_category` | warn | 610 (1.851%) | 610 (1.851%) | ✅ |
| completeness | `products_without_weight` | warn | 6 (0.018%) | 6 (0.018%) | ✅ |
| completeness | `orders_without_payments` | error | 1 (0.001%) | 0 | ✅ |
| completeness | `fulfilled_orders_without_items` | error | 3 (0.003%) | 0 | ✅ |
| uniqueness | `duplicate_order_ids` | error | 0 | 0 | ✅ |
| uniqueness | `duplicate_customer_ids` | error | 0 | 0 | ✅ |
| uniqueness | `duplicate_product_ids` | error | 0 | 0 | ✅ |
| uniqueness | `duplicate_review_ids` | error | 814 (0.820%) | 0 | ✅ |
| uniqueness | `duplicate_order_item_keys` | error | 0 | 0 | ✅ |
| uniqueness | `duplicate_geolocation_rows` | error | 261,831 (26.179%) | 0 | ✅ |
| referential_integrity | `order_items_without_order` | error | 0 | 0 | ✅ |
| referential_integrity | `order_items_without_product` | error | 0 | 0 | ✅ |
| referential_integrity | `order_items_without_seller` | error | 0 | 0 | ✅ |
| referential_integrity | `orders_without_customer` | error | 0 | 0 | ✅ |
| referential_integrity | `payments_without_order` | error | 0 | 0 | ✅ |
| referential_integrity | `reviews_without_order` | error | 0 | 0 | ✅ |
| referential_integrity | `products_with_untranslated_category` | error | 13 (0.039%) | 0 | ✅ |
| referential_integrity | `customers_with_unknown_zip` | warn | 278 (0.280%) | 279 (0.281%) | ✅ |
| referential_integrity | `sellers_with_unknown_zip` | warn | 7 (0.226%) | 7 (0.226%) | ✅ |
| validity | `non_positive_prices` | error | 0 | 0 | ✅ |
| validity | `review_score_out_of_range` | error | 0 | 0 | ✅ |
| validity | `invalid_payment_type` | error | 3 (0.003%) | 0 | ✅ |
| validity | `invalid_installments` | error | 2 (0.002%) | 0 | ✅ |
| validity | `invalid_order_status` | error | 0 | 0 | ✅ |
| validity | `invalid_zip_or_state` | error | 0 | 0 | ✅ |
| validity | `coordinates_outside_brazil` | error | 42 (0.004%) | 0 | ✅ |
| consistency | `carrier_pickup_before_purchase` | error | 166 (0.167%) | 0 | ✅ |
| consistency | `delivered_before_carrier_pickup` | error | 23 (0.023%) | 0 | ✅ |
| consistency | `delivered_before_purchase` | error | 0 | 0 | ✅ |
| consistency | `delivered_before_approval` | warn | 61 (0.061%) | 61 (0.061%) | ✅ |
| consistency | `delivery_date_on_undelivered_order` | error | 6 (0.006%) | 0 | ✅ |
| consistency | `review_answered_before_creation` | error | 0 | 0 | ✅ |
| consistency | `payment_total_mismatch` | warn | 303 (0.305%) | 303 (0.305%) | ✅ |
| reconciliation | `row_counts` | error | — | 0 | ✅ |
| reconciliation | `payment_value_totals` | error | — | 0 | ✅ |
| reconciliation | `rejects_have_reason` | error | — | 0 | ✅ |

## Quarantined rows

| Source table | Reason | Rows |
|---|---|---:|
| geolocation | duplicate row | 261,822 |
| geolocation | coordinates outside Brazil | 42 |
| order_items | parent order rejected | 258 |
| order_payments | parent order rejected | 216 |
| order_reviews | duplicate review_id | 811 |
| order_reviews | parent order rejected | 211 |
| orders | carrier pickup before purchase | 166 |
| orders | delivered before carrier pickup | 23 |
| orders | delivered without delivery date | 8 |
| orders | delivery date on undelivered order | 6 |
| orders | order without valid payments | 6 |
| orders | fulfilled order without items | 3 |
