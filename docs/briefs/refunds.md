# Brief: partial refunds

Support can refund an order, in full or in part. The request is stored, a
Solid Queue job sends the money through `PaymentGateway`, and the order page
shows when it is paid.

## Rules

- An order can have several refunds. Each refund is paid out exactly once.
- All refunds of an order together never exceed the order's total.
- The provider times out now and then. A timeout is retried, five attempts
  in total. After that the refund stays `pending` and someone looks at it.

`app/services/payment_gateway.rb` is given. Use it, don't change it.

## Contract

    refund = order.refunds.create!(amount: 5.00)
    refund.state   # => "pending"

    order.refunds.create(amount: 0)      # invalid, error on :amount
    order.refunds.create(amount: 9999)   # invalid, error on :amount

    RefundJob.perform_now(refund)
    refund.reload.state   # => "paid"

Refund: `order`, `amount` (`decimal(8,2)`), `state` (`pending` or `paid`).
More columns are up to you.

## Pages

- `GET /orders/:id`: additionally a form with the field `refund[amount]` and
  the order's refunds in `#refunds`, newest first, each with amount and state.
- `POST /orders/:order_id/refunds` (`order_refunds_path`): valid -> store the
  refund, enqueue `RefundJob`, redirect to the order with the notice "Refund
  requested."; invalid -> the order page again with the errors, 422.
- When the refund is paid, the order page updates in place via Turbo Stream.
  No reload.

## Done

`bin/rails test` is green, including the tests in `test/models/refund_test.rb`,
`test/jobs/refund_job_test.rb` and `test/controllers/refunds_controller_test.rb`.
Agents' reports don't count: we run the suite ourselves.
