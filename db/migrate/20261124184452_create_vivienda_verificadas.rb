class CreateViviendaVerificadas < ActiveRecord::Migration[8.1]
  def change
    create_table :vivienda_verificadas do |t|
      t.string :desarrollo, limit: 3, null: false
      t.string :frente, limit: 3, null: false
      t.string :manzana, limit: 3, null: false
      t.string :lote, limit: 3, null: false
      t.string :clave_concatenada, limit: 12, null: false

      t.timestamps
    end

    add_index :vivienda_verificadas, :clave_concatenada, unique: true
  end
end
