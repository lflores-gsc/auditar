module ExtractLocation
    def extract_data(val)
        return nil unless val.is_a?(String) || val.respond_to?(:to_str)

        line = val.to_str.strip.upcase
        separacion = line.match(/\A(.{3})(.{3})(.{3})(.{3})/)
        return nil unless separacion
 
      {
        vivienda: separacion[0],
        desarrollo: separacion[1],
        frente: separacion[2],
        manzana: separacion[3],
        lote: separacion[4]
      }
    end 
end 