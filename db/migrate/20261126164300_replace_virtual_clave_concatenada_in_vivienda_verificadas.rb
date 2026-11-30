class ReplaceVirtualClaveConcatenadaInViviendaVerificadas < ActiveRecord::Migration[8.1]
  def up
    execute "TRUNCATE TABLE vivienda_verificadas RESTART IDENTITY"
    remove_column :vivienda_verificadas, :clave_concatenada
    add_column :vivienda_verificadas, :clave_concatenada, :string, limit: 12, null: false
    add_index :vivienda_verificadas, :clave_concatenada, unique: true
  end

  def down
    remove_column :vivienda_verificadas, :clave_concatenada
    add_column :vivienda_verificadas, :clave_concatenada, :virtual,
               type: :string, limit: 12,
               as: "desarrollo || frente || manzana || lote", stored: true
    add_index :vivienda_verificadas, :clave_concatenada, unique: true
  end
end

