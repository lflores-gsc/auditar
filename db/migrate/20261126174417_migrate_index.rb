class MigrateIndex < ActiveRecord::Migration[8.1]
  def change
    remove_index :neodata_records, :index, unique: true
    remove_column :neodata_records, :index, :string
  end
end
