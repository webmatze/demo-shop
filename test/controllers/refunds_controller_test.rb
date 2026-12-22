require "test_helper"

class RefundsControllerTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper
  include ActionCable::TestHelper

  setup { @order = Order.create!(product: products(:one), quantity: 2) }

  test "the order page has the form and the refunds, newest first" do
    @order.refunds.create!(amount: 3, created_at: 2.hours.ago)
    @order.refunds.create!(amount: 4, created_at: 1.hour.ago)
    get order_path(@order)

    assert_response :success
    assert_select "form[action=?] [name=?]", order_refunds_path(@order), "refund[amount]"
    assert_select "#refunds", /\$4\.00.*pending.*\$3\.00.*pending/mi
  end

  test "requests a refund" do
    assert_enqueued_with(job: RefundJob) do
      assert_difference("@order.refunds.count") { request_refund("5.00") }
    end
    assert_redirected_to order_path(@order)
    follow_redirect!
    assert_select ".notice", "Refund requested."
  end

  test "an invalid amount shows the page again with the errors" do
    assert_no_enqueued_jobs(only: RefundJob) do
      assert_no_difference("Refund.count") { request_refund("25.01") }
    end
    assert_response :unprocessable_entity
    assert_select ".errors li", /Amount/
  end

  test "the open page learns that the refund is paid" do
    get order_path(@order)
    streams = css_select("turbo-cable-stream-source").filter_map { Turbo.signed_stream_verifier.verified(_1["signed-stream-name"]) }
    assert streams.any?, "the order page subscribes to no stream"

    perform_enqueued_jobs { request_refund("5.00") }

    assert_equal "paid", @order.refunds.sole.state
    assert streams.any? { |stream| broadcasts(stream).any? { _1.match?(/paid/i) } }, "no broadcast with the new state"
  end

  private
    def request_refund(amount) = post(order_refunds_path(@order), params: { refund: { amount: amount } })
end
