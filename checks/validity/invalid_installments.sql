SELECT order_id, payment_sequential, payment_type, payment_installments
  FROM {schema}.order_payments
 WHERE payment_installments < 1;
