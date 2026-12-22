require "test_helper"

class PaymentGatewayTest < ActiveSupport::TestCase
  test "every call is a payment" do
    2.times { PaymentGateway.refund(amount: 5, reference: "a") }
    PaymentGateway.refund(amount: "2.50", reference: "b")

    assert_equal [ 5, 5, 2.5 ], PaymentGateway.payments.map(&:amount)
    assert_equal 2, PaymentGateway.refunds(reference: "a").size
  end

  test "the same idempotency key returns the first payment" do
    first = PaymentGateway.refund(amount: 5, reference: "a", idempotency_key: "k")
    assert_equal first, PaymentGateway.refund(amount: 5, reference: "a", idempotency_key: "k")
    assert_equal 1, PaymentGateway.payments.size
    assert_raises(PaymentGateway::Error) { PaymentGateway.refund(amount: 6, reference: "a", idempotency_key: "k") }
  end

  test "refuses amounts that are not positive" do
    assert_raises(PaymentGateway::Error) { PaymentGateway.refund(amount: 0, reference: "a") }
  end
end
