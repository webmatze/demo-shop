require "test_helper"

class RefundJobTest < ActiveJob::TestCase
  setup do
    @order = Order.create!(product: products(:one), quantity: 2)
    @refund = @order.refunds.create!(amount: 7.50)
  end

  test "pays the refund" do
    RefundJob.perform_now(@refund)

    assert_equal "paid", @refund.reload.state
    assert_equal [ 7.5 ], PaymentGateway.payments.map(&:amount)
  end

  test "tries again after a timeout" do
    provider_down(times: 2) { perform_enqueued_jobs { RefundJob.perform_later(@refund) } }

    assert_equal "paid", @refund.reload.state
    assert_equal [ 7.5 ], PaymentGateway.payments.map(&:amount)
  end

  test "gives up after five attempts and leaves the refund pending" do
    attempts = provider_down(times: 99) do
      perform_enqueued_jobs { RefundJob.perform_later(@refund) }
    rescue PaymentGateway::Timeout, Minitest::UnexpectedError => e
      # Giving up may raise, that is how a failed job shows up in Solid Queue.
      # perform_enqueued_jobs wraps the error.
      cause = e.is_a?(Minitest::UnexpectedError) ? e.error : e
      raise unless cause.is_a?(PaymentGateway::Timeout)
    end

    assert_equal 5, attempts
    assert_equal "pending", @refund.reload.state
    assert_empty PaymentGateway.payments
  end

  private
    # The provider does not answer the first `times` calls. Returns the calls.
    def provider_down(times:)
      calls = 0
      original = PaymentGateway.method(:refund)
      PaymentGateway.define_singleton_method(:refund) do |**args|
        calls += 1
        raise PaymentGateway::Timeout, "no answer" if calls <= times

        original.call(**args)
      end
      yield
      calls
    ensure
      PaymentGateway.define_singleton_method(:refund, original)
    end
end
