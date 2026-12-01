# == Schema Information
#
# Table name: vivienda_verificadas
#
#  id                :bigint           not null, primary key
#  clave_concatenada :string(12)       not null
#  desarrollo        :string(3)        not null
#  frente            :string(3)        not null
#  lote              :string(3)        not null
#  manzana           :string(3)        not null
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#
# Indexes
#
#  index_vivienda_verificadas_on_clave_concatenada  (clave_concatenada) UNIQUE
#
class ViviendaVerificada < ApplicationRecord
  before_validation :build_clave_concatenada

  validates :desarrollo, presence: true, format: { with: /\A[A-Z0-9]{3}\z/ }
  validates :frente, :manzana, :lote, presence: true, format: { with: /\A\d{3}\z/ }
  validates :clave_concatenada,
            presence: true,
            length: { is: 12 },
            format: { with: /\A[A-Z0-9]{3}\d{9}\z/ },
            uniqueness: true

  private

  def build_clave_concatenada
    self.clave_concatenada = "#{desarrollo}#{frente}#{manzana}#{lote}"
  end
end
