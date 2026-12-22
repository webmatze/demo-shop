require "test_helper"

class RefundTest < ActiveSupport::TestCase
  setup { @order = Order.create!(product: products(:one), quantity: 2) } # 25.00

  test "starts as pending" do
    refund = @order.refunds.create!(amount: 5)
    assert_equal "pending", refund.state
    assert_equal 5, refund.amount
  end

  test "amount must be positive" do
    [ nil, 0, -1 ].each do |amount|
      refund = @order.refunds.create(amount: amount)
      assert_not refund.persisted?, "#{amount.inspect} was accepted"
      assert refund.errors[:amount].any?
    end
  end

  test "the whole order can be refunded, but not a cent more" do
    assert @order.refunds.create(amount: 25.01).errors[:amount].any?
    assert @order.refunds.create(amount: 25).persisted?
  end

  test "earlier refunds count" do
    RefundJob.perform_now(@order.refunds.create!(amount: 20))

    assert @order.refunds.create(amount: 5.01).errors[:amount].any?
    assert @order.refunds.create(amount: 5).persisted?
  end
end
