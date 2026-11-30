require "csv"

class ViviendaVerificadaCsvImporter
  DEFAULT_CSV_PATH = Rails.root.join("storage", "verificadas.csv")

  Result = Struct.new(:success?, :imported, :skipped, :error_message, keyword_init: true)

  def initialize(file: nil, file_path: DEFAULT_CSV_PATH, replace_existing: false)
    @file = file
    @file_path = file_path.presence || DEFAULT_CSV_PATH
    @replace_existing = replace_existing
  end

  def call
    source_path = resolve_source_path
    unless source_path && File.exist?(source_path) && File.file?(source_path)
      return Result.new(
        success?: false,
        imported: 0,
        skipped: 0,
        error_message: "No se encontró un archivo CSV válido en la ruta especificada."
      )
    end

    ViviendaVerificada.delete_all if @replace_existing

    imported = 0
    skipped = 0

    CSV.foreach(source_path, headers: true, liberal_parsing: true, encoding: "bom|utf-8") do |row|
      desarrollo = format_desarrollo(row["DESARROLLO"])
      unless desarrollo
        skipped += 1
        next
      end

      frente = format_numeric_3(row["FRENTE"])
      manzana = format_numeric_3(row["MZ"])
      lote = format_numeric_3(row["LT"])

      attributes = {
        desarrollo: desarrollo,
        frente: frente,
        manzana: manzana,
        lote: lote,
        clave_concatenada: "#{desarrollo}#{frente}#{manzana}#{lote}"
      }

      begin
        ViviendaVerificada.create!(attributes)
        imported += 1
      rescue ActiveRecord::RecordNotUnique, ActiveRecord::ValueTooLong, ActiveRecord::RecordInvalid
        skipped += 1
      end
    end

    Result.new(success?: true, imported: imported, skipped: skipped)
  rescue CSV::MalformedCSVError => e
    Result.new(success?: false, imported: 0, skipped: 0, error_message: "Error de formato CSV: #{e.message}")
  end

  private

  # Estrictamente 3 caracteres alfanuméricos en mayúsculas para DESARROLLO
  def format_desarrollo(value)
    code = value.to_s.strip.upcase
    code if code.match?(/\A[A-Z0-9]{3}\z/)
  end

  # Estrictamente 3 caracteres numéricos con ceros a la izquierda (ej. "8" -> "008", "" -> "000")
  def format_numeric_3(value)
    digits = value.to_s.strip[/\d+/].to_i
    format("%03d", digits)[0, 3]
  end

  def resolve_source_path
    return @file.tempfile.path if @file.respond_to?(:tempfile)

    expanded = File.expand_path(@file_path.to_s.strip, Rails.root)
    File.exist?(@file_path.to_s.strip) ? @file_path.to_s.strip : expanded
  end
end
