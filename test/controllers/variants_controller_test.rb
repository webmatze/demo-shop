require "test_helper"

class VariantsControllerTest < ActionDispatch::IntegrationTest
  test "adds a size and redirects back to the product" do
    product = products(:two)

    assert_difference -> { product.variants.count } do
      post product_variants_url(product), params: { variant: { size: "L" } }
    end
    assert_redirected_to product_url(product)
  end

  test "a duplicate size is refused" do
    product = products(:two)

    assert_no_difference -> { product.variants.count } do
      post product_variants_url(product), params: { variant: { size: "M" } }
    end
    assert_equal "Size has already been taken", flash[:alert]
  end
end
