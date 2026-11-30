class MigrateIndex < ActiveRecord::Migration[8.1]
  def change
    remove_index :neodata_records, :index, unique: true
    remove_column :neodata_records, :index, :string

    add_column :neodata_records, :index, :virtual,
      type: :string,
      limit: 12,
      as: "LEFT(COALESCE(desarrollo, ''), 3) || LEFT(COALESCE(frente, ''), 3) || LEFT(COALESCE(manzana, ''), 3) || LEFT(COALESCE(num_lote, ''), 3)",
      stored: true

    add_index :neodata_records, :index, unique: true
  end
end
