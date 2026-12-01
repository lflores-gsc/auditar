# == Schema Information
#
# Table name: neodata_records
#
#  id               :bigint           not null, primary key
#  codigo_cliente   :string
#  desarrollo       :string
#  estatus_vivienda :string
#  etapa_cliente    :string
#  frente           :string(3)
#  index            :string(12)
#  manzana          :string
#  nombre_proyecto  :string
#  num_lote         :string
#  vivienda         :string
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#
# Indexes
#
#  index_neodata_records_on_index  (index) UNIQUE
#
class NeodataRecord < ApplicationRecord
  validates :desarrollo, :frente, :manzana, :num_lote, presence: true
  validates :vivienda, presence: true
end
