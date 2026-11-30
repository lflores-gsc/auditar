class RemoveNombreClienteFromNeodataRecords < ActiveRecord::Migration[8.1]
  def change
    remove_column :neodata_records, :nombre_cliente, :string
  end
end
