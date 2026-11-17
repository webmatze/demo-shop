class VariantsController < ApplicationController
  before_action :set_product

  def create
    @variant = @product.variants.new(variant_params)

    respond_to do |format|
      if @variant.save
        format.turbo_stream
        format.html { redirect_to @product, status: :see_other }
      else
        format.html { redirect_to @product, alert: @variant.errors.full_messages.to_sentence }
      end
    end
  end

  private
    def set_product
      @product = Product.find(params.expect(:product_id))
    end

    def variant_params
      params.expect(variant: [ :size ])
    end
end
