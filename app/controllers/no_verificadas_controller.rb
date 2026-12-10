class NoVerificadasController < ApplicationController
  PER_PAGE_OPTIONS = [10, 25, 50, 100].freeze

  def index
    @per_page = params[:per_page].to_i
    @per_page = 25 unless PER_PAGE_OPTIONS.include?(@per_page)

    @page = [params[:page].to_i, 1].max
    @total_count = NoVerificada.count
    @total_pages = [(@total_count.to_f / @per_page).ceil, 1].max
    @page = [@page, @total_pages].min

    @from_record = @total_count.zero? ? 0 : ((@page - 1) * @per_page) + 1
    @to_record = [@page * @per_page, @total_count].min

    @no_verificadas = NoVerificada.order(:id).limit(@per_page).offset((@page - 1) * @per_page)
  end

  def show
    @no_verificada = NoVerificada.find(params[:id])
  end

  def compare
    replace_existing = params[:replace_existing] == "1"

    result = VerifyNeodataRecords.new(
      replace_existing: replace_existing,
      generate_pdf: false
    ).call

    mensaje = "Comparación completada: #{result.total_checked} revisados, #{result.verified_count} verificados y #{result.unverified_count} nuevos no verificados."

    redirect_to no_verificadas_path, notice: mensaje
  end

  def generate_pdf
  result = VerifyNeodataRecords.new(
    replace_existing: false,
    generate_pdf: true
  ).call

  if result.pdf_data.present?
    filename = "verificacion_neodata_#{Time.current.strftime('%Y%m%d_%H%M%S')}.pdf"
    send_data(
      result.pdf_data,
      filename: filename,
      type: "application/pdf",
      disposition: "inline"
    )
  else
    redirect_to no_verificadas_path, alert: "No se pudo generar el archivo PDF."
  end
 end
end