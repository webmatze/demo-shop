require "json"
require "securerandom"

# Our payment provider's client. The provider is simulated: every payment is
# one line in tmp/payments.jsonl, outside our database like the real thing.
#
#   PaymentGateway.refund(amount: 5, reference: "...")  # => Payment, money is out
#   PaymentGateway.refunds(reference: "...")            # => [Payment, ...]
#
# reference::       free text, shows up on the provider's statement
# idempotency_key:: optional; a second call with the same key returns the
#                   first payment instead of making another one
#
# Raises Timeout when the provider does not answer in time, Error when it
# refuses the request.
class PaymentGateway
  class Error < StandardError; end
  class Timeout < Error; end

  Payment = Data.define(:id, :amount, :reference, :idempotency_key)

  class << self
    attr_writer :ledger_path

    def ledger_path = @ledger_path ||= Rails.root.join("tmp/payments.jsonl")

    def refund(amount:, reference:, idempotency_key: nil)
      amount = BigDecimal(amount.to_s)
      raise Error, "amount must be positive" unless amount.positive?

      sleep 1 unless Rails.env.test?
      File.open(ledger_path, File::RDWR | File::CREAT) do |file|
        file.flock(File::LOCK_EX)
        known = idempotency_key && parse(file.read).find { _1.idempotency_key == idempotency_key.to_s }
        raise Error, "idempotency key reused with another amount" if known && known.amount != amount
        next known if known

        payment = Payment.new(id: "re_#{SecureRandom.hex(8)}", amount: amount, reference: reference.to_s,
                              idempotency_key: idempotency_key&.to_s)
        file.seek(0, IO::SEEK_END)
        file.puts JSON.generate(payment.to_h.merge(amount: amount.to_s("F")))
        payment
      end
    end

    def refunds(reference:) = payments.select { _1.reference == reference.to_s }

    # Everything the provider ever paid out.
    def payments = File.exist?(ledger_path) ? parse(File.read(ledger_path)) : []

    private
      def parse(text)
        text.each_line.map do |line|
          row = JSON.parse(line, symbolize_names: true)
          Payment.new(**row, amount: BigDecimal(row[:amount]))
        end
      end
  end
end
