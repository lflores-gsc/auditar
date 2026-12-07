require "csv"

class NeodataCsvImporter
  include DesarrolloNormalizer
  include ExtractLocation
  # Se elimino NombreCliente CodigoCliente NombreProyecto EtapaCliente StatusVivienda
  REQUIRED_HEADERS = %w[Vivienda Desarrollo Manzana NumLote].freeze

  Result = Struct.new(:success?, :imported, :duplicates, :invalid, :possible_buildings, :error_message, keyword_init: true)

  def initialize(file: nil, file_path: nil, replace_existing: false)
    @file = file
    @file_path = file_path.to_s.strip
    @replace_existing = replace_existing
  end

  def call
    resolved_path = resolve_source_path
    unless resolved_path && File.exist?(resolved_path) && File.file?(resolved_path)
      return Result.new(
        success?: false,
        imported: 0,
        duplicates: 0,
        invalid: 0,
        possible_buildings: 0,
        error_message: "No se encontró un archivo CSV válido. Selecciona un archivo o verifica la ruta local."
      )
    end

    unless File.extname(original_filename(resolved_path)).casecmp(".csv").zero?
      return Result.new(
        success?: false,
        imported: 0,
        duplicates: 0,
        invalid: 0,
        possible_buildings: 0,
        error_message: "El archivo seleccionado debe tener extensión .csv"
      )
    end

    csv_content = read_utf8_content(resolved_path)
    csv_table = CSV.parse(csv_content, headers: true, liberal_parsing: true)

    present_headers = csv_table.headers.compact.map { |h| h.to_s.strip }
    missing_headers = REQUIRED_HEADERS.reject do |req|
      present_headers.any? { |h| h.casecmp(req).zero? || (req == "CódigoCliente" && h.casecmp("CodigoCliente").zero?) }
    end

    if missing_headers.any?
      return Result.new(
        success?: false,
        imported: 0,
        duplicates: 0,
        invalid: 0,
        possible_buildings: 0,
        error_message: "El CSV de Neodata no contiene las columnas requeridas: #{missing_headers.join(', ')}"
      )
    end

    if @replace_existing
      NeodataRecord.delete_all
      RepeatedExemption.delete_all
    end

    imported = 0
    duplicates = 0
    invalid = 0
    possible_buildings = 0

    csv_table.each.with_index(2) do |row, line_number|
      next if row.to_h.values.all? { |v| v.to_s.strip.empty? }

      vivienda = row["Vivienda"]&.strip
      desarrollo = row["Desarrollo"]&.strip
      manzana = row["Manzana"]&.strip
      num_lote = row["NumLote"]&.strip&.rjust(3, "0")

      extracted_d = extract_data(vivienda)
      next unless extracted_d

      index_val = "#{desarrollo}#{extracted_d[:frente]}#{manzana}#{num_lote}"
      front = extracted_d[:frente]
      desa = "#{desarrollo}"

      attributes = {
        vivienda: vivienda,
        desarrollo: desa,
        frente: front,
        manzana: manzana,
        num_lote: num_lote,
        index: index_val,
        etapa_cliente: nil,
        estatus_vivienda: nil,
        nombre_proyecto: nil,
        codigo_cliente: nil
      }

      record = NeodataRecord.new(attributes)
      index_val = record.index.to_s.strip
      vivienda_clean = vivienda.to_s.strip

      begin
        # 1. Duplicados primero
        if NeodataRecord.exists?(index: index_val)
          RepeatedExemption.create!(
            index: index_val,
            m: manzana,
            l: num_lote,
            reason: "Duplicate Neodata index: #{index_val}"
          )
          duplicates += 1
          next
        end

        # 2. Validación de longitud de vivienda (> 12 caracteres)
        if vivienda_clean.length > 12
          RepeatedExemption.create!(
            index: index_val,
            m: manzana,
            l: num_lote,
            reason: "Possible Building. -- Vivienda: #{vivienda_clean}"
          )
          possible_buildings += 1
          next
        end

        # 3. Validación final: index distinto de vivienda
        if index_val != vivienda_clean
          RepeatedExemption.create!(
            index: index_val,
            m: manzana,
            l: num_lote,
            reason: "Malformed: #{index_val} -- #{vivienda_clean}"
          )
          possible_buildings += 1
          next
        end

        if record.save
          imported += 1
        else
          RepeatedExemption.create!(
            index: index_val,
            m: manzana,
            l: num_lote,
            reason: "Neodata inválido (línea #{line_number}): #{record.errors.full_messages.join(', ')}"
          )
          invalid += 1
        end
      rescue ActiveRecord::RecordNotUnique
        RepeatedExemption.create!(
          index: index_val,
          m: manzana,
          l: num_lote,
          reason: "Duplicate Neodata index: #{index_val}"
        )
        duplicates += 1
      end
    end

    Result.new(
      success?: true,
      imported: imported,
      duplicates: duplicates,
      invalid: invalid,
      possible_buildings: possible_buildings,
      error_message: nil
    )
  rescue CSV::MalformedCSVError => e
    Result.new(
      success?: false,
      imported: 0,
      duplicates: 0,
      invalid: 0,
      possible_buildings: 0,
      error_message: "Error de formato en el archivo CSV: #{e.message}"
    )
  end

  private

  def resolve_source_path
    if @file.respond_to?(:tempfile)
      @file.tempfile.path
    elsif @file_path.present?
      expanded = File.expand_path(@file_path, Rails.root)
      File.exist?(@file_path) ? @file_path : expanded
    end
  end

  def original_filename(resolved_path)
    if @file.respond_to?(:original_filename)
      @file.original_filename.to_s
    else
      resolved_path.to_s
    end
  end

  def read_utf8_content(path)
    raw = File.binread(path)
    raw.delete_prefix!("\xEF\xBB\xBF".b)
    content = raw.force_encoding("UTF-8")
    unless content.valid_encoding?
      content = raw.force_encoding("Windows-1252").encode("UTF-8", invalid: :replace, undef: :replace)
    end
    content
  end
end
