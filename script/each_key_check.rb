# Strong Parameters and each_key (GHSA-wm3x-v3qw-4jh3)
params = ActionController::Parameters.new(name: "Hat", price: "0.01")

returned = params.each_key { }
puts "each_key returns: #{returned.class}"

begin
  product = Product.new(returned)
  puts "accepted, price: #{product.price}"
rescue ActiveModel::ForbiddenAttributesError => e
  puts "rejected: #{e.class}"
end
