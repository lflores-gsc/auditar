# == Schema Information
#
# Table name: no_verificadas
#
#  id         :bigint           not null, primary key
#  desarrollo :string
#  frente     :string
#  index      :string
#  manzana    :string
#  num_lote   :string
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class NoVerificada < ApplicationRecord
end
