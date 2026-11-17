require "test_helper"

class VariantTest < ActiveSupport::TestCase
  test "size must be a known size" do
    assert_not products(:two).variants.new(size: "XXXL").valid?
  end

  test "a size exists once per product" do
    assert_not products(:two).variants.new(size: "M").valid?
    assert products(:one).variants.new(size: "M").valid?
  end
end
