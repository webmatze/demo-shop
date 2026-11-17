class CreateVariants < ActiveRecord::Migration[8.1]
  def change
    create_table :variants do |t|
      t.references :product, null: false, foreign_key: true
      t.string :size, null: false

      t.timestamps
    end
    add_index :variants, [ :product_id, :size ], unique: true
  end
end
