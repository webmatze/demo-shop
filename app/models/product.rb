class Product < ApplicationRecord
  belongs_to :category, optional: true
  has_many :variants, -> { order(created_at: :desc) }, dependent: :destroy

  normalizes :name, with: ->(name) { name.strip.squeeze(" ") }

  validates :name, presence: true, uniqueness: { case_sensitive: false }
  validates :price, presence: true, numericality: { greater_than: 0 }

  after_create_commit { CatalogSyncJob.perform_later(self) }

  broadcasts_to ->(_product) { "products" }, inserts_by: :prepend
end
