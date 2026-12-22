ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    # The payment provider's ledger lives in a file: one per test process, empty
    # for every test.
    setup do
      PaymentGateway.ledger_path = Rails.root.join("tmp/payments-test-#{Process.pid}.jsonl")
      FileUtils.rm_f(PaymentGateway.ledger_path)
    end
    teardown { FileUtils.rm_f(PaymentGateway.ledger_path) }

    # Add more helper methods to be used by all tests here...
  end
end
