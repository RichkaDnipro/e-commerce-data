SELECT order_id, payment_sequential, payment_type, payment_value
  FROM {schema}.order_payments
 WHERE payment_type NOT IN ('credit_card', 'boleto', 'voucher', 'debit_card');
