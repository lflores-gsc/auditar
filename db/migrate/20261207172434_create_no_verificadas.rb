class CreateNoVerificadas < ActiveRecord::Migration[8.1]
  def change
    create_table :no_verificadas do |t|
      t.string :index
      t.string :desarrollo
      t.string :frente
      t.string :manzana
      t.string :num_lote

      t.timestamps
    end
  end
end
