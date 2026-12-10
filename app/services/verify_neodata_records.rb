require "wicked_pdf"

class VerifyNeodataRecords
  Result = Struct.new(
    :total_checked,
    :verified_count,
    :unverified_count,
    :skipped_existing,
    :unmatched_verified_count,
    :pdf_data,
    keyword_init: true
  )

  def initialize(scope: NeodataRecord.all, replace_existing: false, generate_pdf: true)
    @scope = scope
    @replace_existing = replace_existing
    @generate_pdf = generate_pdf
  end

  def call
    NoVerificada.delete_all if @replace_existing

    verified_keys = ViviendaVerificada
      .where.not(clave_concatenada: [nil, ""])
      .pluck(:clave_concatenada)
      .each_with_object({}) { |k, acc| acc[k.to_s.strip] = true }

    existing_unverified = NoVerificada
      .where.not(index: [nil, ""])
      .pluck(:index)
      .each_with_object({}) { |idx, acc| acc[idx.to_s.strip] = true }

    total_checked = 0
    verified_count = 0
    unverified_count = 0
    skipped_existing = 0

    verified_records = []
    unverified_records = []
    matched_verified_keys = {}

    @scope.find_each do |record|
      total_checked += 1
      index_clean = record.index.to_s.strip

      if index_clean.present? && verified_keys.key?(index_clean)
        verified_count += 1
        matched_verified_keys[index_clean] = true
        verified_records << extract_neodata_row(record)
        next
      end

      if index_clean.present? && existing_unverified.key?(index_clean)
        skipped_existing += 1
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

    unmatched_verified_records = collect_unmatched_verified(matched_verified_keys)

    pdf_data = if @generate_pdf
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
      pdf_data: pdf_data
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
    generated_at = Time.current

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

    WickedPdf.new.pdf_from_string(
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
  end
end