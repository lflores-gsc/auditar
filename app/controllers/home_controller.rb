class HomeController < ApplicationController
  def index
    response.headers["Cache-Control"] = "no-cache, no-store"
    @predial_count = PredialAgsJM.count
    @neodata_count = NeodataRecord.count
    @verificadas_count = ViviendaVerificada.count
    @duplicates_count = RepeatedExemption.count
    @no_verificadas_count = NoVerificada.count
  end
end
