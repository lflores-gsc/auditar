class AddFieldsToNeodataRecords < ActiveRecord::Migration[8.1]
  def change
    add_column :neodata_records, :desarrollo, :string
    add_column :neodata_records, :etapa_cliente, :string
    add_column :neodata_records, :estatus_vivienda, :string
  end
end
