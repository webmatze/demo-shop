class Variant < ApplicationRecord
  SIZES = %w[ XS S M L XL XXL ].freeze

  belongs_to :product

  validates :size, inclusion: { in: SIZES }, uniqueness: { scope: :product_id }
end
