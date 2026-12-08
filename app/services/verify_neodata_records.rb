require "fileutils"
require "wicked_pdf"

class VerifyNeodataRecords
  Result = Struct.new(
    :total_checked,
    :verified_count,
    :unverified_count,
    :skipped_existing,
    :unmatched_verified_count,
    :pdf_path,
    keyword_init: true
  )

  def initialize(scope: NeodataRecord.all, replace_existing: false, generate_pdf: true)
    @scope = scope
    @replace_existing = replace_existing
    @generate_pdf = generate_pdf
  end

  def call
    NoVerificada.delete_all if @replace_existing #Borrara todos los datos de NoVerifica si es true

    verified_keys = ViviendaVerificada
      .where.not(clave_concatenada: [nil, ""]) #filtro para no almacenar clave_concatenada vacias
      .pluck(:clave_concatenada) #Hace un SELECT de cada columna y hace un Array
      .each_with_object({}) { |k, acc| acc[k.to_s.strip] = true } #Trasforma el Array a un Hash con valor true

    existing_unverified = NoVerificada #Filtro para evitar duplicados en NoVerificados 
      .where.not(index: [nil, ""])
      .pluck(:index)
      .each_with_object({}) { |idx, acc| acc[idx.to_s.strip] = true }

    total_checked = 0 #inializamos los contadores en ceros
    verified_count = 0
    unverified_count = 0
    skipped_existing = 0

    verified_records = [] #Se guarda los hash que si concidieron/match con una clave en un tipo arreglo para llenar la tabla PDF: 136
    unverified_records = [] #Se guardan los que no estan verificados: 1226
    matched_verified_keys = {} #Se guardan las filas de Verificadas que si hicieron match

    @scope.find_each do |record| #Lee todos los registros de 1000 por 1000 para no cargar toda la memoria
      total_checked += 1 #Aumenta el contador por cada registro que se lee
      index_clean = record.index.to_s.strip #Se toma el index de record, lo limpia y almacena en index_clear

      if index_clean.present? && verified_keys.key?(index_clean) #Si el index contiene algo y esta en ViviendaVerificada
        verified_count += 1#Aumenta el contador 
        matched_verified_keys[index_clean] = true #Guardamos que index_clear si hizo match
        verified_records << extract_neodata_row(record)#Extraemos los campos que se nesecitan y los pasamos a verifien_records
        next
      end

      if index_clean.present? && existing_unverified.key?(index_clean)#Si el index contiene olago y esta en NoVerificadas
        skipped_existing += 1 #Aumenta el contador
        unverified_records << extract_neodata_row(record).merge(estado: "Ya existía en NoVerificada")
        next
      end

      NoVerificada.create!(
        index: record.index,
        desarrollo: record.desarrollo,
        frente: record.frente,
        manzana: record.manzana,
        num_lote: record.num_lote
      )

      existing_unverified[index_clean] = true if index_clean.present?
      unverified_count += 1
      unverified_records << extract_neodata_row(record).merge(estado: "Agregada a NoVerificada")
    end

    unmatched_verified_records = collect_unmatched_verified(matched_verified_keys)#Verificara cuales filas de VieviendaVerificadas no hicieron match

    pdf_path = if @generate_pdf #Evaluamos @generate_pdf si es true llamamos a generate_pdf_report y entregamos valores
      generate_pdf_report(
        total_checked: total_checked,
        verified_records: verified_records,
        unverified_records: unverified_records,
        skipped_existing: skipped_existing,
        unmatched_verified_records: unmatched_verified_records
      )
    end

    Result.new(
      total_checked: total_checked,
      verified_count: verified_count,
      unverified_count: unverified_count,
      skipped_existing: skipped_existing,
      unmatched_verified_count: unmatched_verified_records.size,
      pdf_path: pdf_path
    )
  end

  private

  def extract_neodata_row(record)
    {
      index: record.index,
      desarrollo: record.desarrollo,
      frente: record.frente,
      manzana: record.manzana,
      num_lote: record.num_lote
    }
  end

  def collect_unmatched_verified(matched_verified_keys)
    unmatched = []

    ViviendaVerificada.find_each do |vv|
      key_clean = vv.clave_concatenada.to_s.strip
      next if key_clean.present? && matched_verified_keys.key?(key_clean)

      attrs = vv.attributes
      cuenta_catastral = attrs["cuenta_catastral"] || attrs["cuentas_catastrales"] || attrs["clave_concatenada"]

      unmatched << {
        id: vv.id,
        cuenta_catastral: cuenta_catastral,
        clave_concatenada: vv.clave_concatenada,
        desarrollo: attrs["desarrollo"],
        manzana: attrs["manzana"],
        lote: attrs["lote"] || attrs["num_lote"]
      }
    end

    unmatched
  end

  def generate_pdf_report(total_checked:, verified_records:, unverified_records:, skipped_existing:, unmatched_verified_records:)
    storage_dir = Rails.root.join("storage")
    FileUtils.mkdir_p(storage_dir)

    generated_at = Time.current
    filename = "verificacion_neodata_#{generated_at.strftime('%Y%m%d_%H%M%S')}.pdf"
    file_path = storage_dir.join(filename)

    html = ApplicationController.render(
      template: "reports/verify_neodata_records",
      layout: false,
      locals: {
        generated_at: generated_at,
        total_checked: total_checked,
        verified_records: verified_records,
        unverified_records: unverified_records,
        skipped_existing: skipped_existing,
        unmatched_verified_records: unmatched_verified_records
      }
    )

    pdf_binary = WickedPdf.new.pdf_from_string(
      html,
      encoding: "UTF-8",
      page_size: "Letter",
      orientation: "Landscape",
      margin: { top: 14, bottom: 14, left: 10, right: 10 },
      footer: {
        left: "Generado: #{generated_at.strftime('%d/%m/%Y %H:%M:%S')}",
        right: "Página [page] de [topage]",
        font_size: 8
      }
    )

    File.binwrite(file_path, pdf_binary)
    file_path.to_s
  end
end