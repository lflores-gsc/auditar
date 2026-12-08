# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_07_172434) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "neodata_records", force: :cascade do |t|
    t.string "codigo_cliente"
    t.datetime "created_at", null: false
    t.string "desarrollo"
    t.string "estatus_vivienda"
    t.string "etapa_cliente"
    t.string "frente", limit: 3
    t.virtual "index", type: :string, limit: 12, as: "(((\"left\"((COALESCE(desarrollo, ''::character varying))::text, 3) || \"left\"((COALESCE(frente, ''::character varying))::text, 3)) || \"left\"((COALESCE(manzana, ''::character varying))::text, 3)) || \"left\"((COALESCE(num_lote, ''::character varying))::text, 3))", stored: true
    t.string "manzana"
    t.string "nombre_proyecto"
    t.string "num_lote"
    t.datetime "updated_at", null: false
    t.string "vivienda"
    t.index ["index"], name: "index_neodata_records_on_index", unique: true
  end

  create_table "no_verificadas", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "desarrollo"
    t.string "frente"
    t.string "index"
    t.string "manzana"
    t.string "num_lote"
    t.datetime "updated_at", null: false
  end

  create_table "predial_ags_jms", force: :cascade do |t|
    t.string "catastral"
    t.datetime "created_at", null: false
    t.string "cuenta"
    t.string "desarrollo"
    t.string "index"
    t.string "l"
    t.string "m"
    t.string "nombre"
    t.string "ubicacion"
    t.datetime "updated_at", null: false
    t.index ["index"], name: "index_predial_ags_jms_on_index", unique: true
  end

  create_table "repeated_exemptions", force: :cascade do |t|
    t.string "catastral"
    t.datetime "created_at", null: false
    t.string "cuenta"
    t.string "desarrollo"
    t.string "index"
    t.string "l"
    t.string "m"
    t.string "nombre"
    t.string "reason"
    t.string "ubicacion"
    t.datetime "updated_at", null: false
  end

  create_table "vivienda_verificadas", force: :cascade do |t|
    t.string "clave_concatenada", limit: 12, null: false
    t.datetime "created_at", null: false
    t.string "desarrollo", limit: 3, null: false
    t.string "frente", limit: 3, null: false
    t.string "lote", limit: 3, null: false
    t.string "manzana", limit: 3, null: false
    t.datetime "updated_at", null: false
    t.index ["clave_concatenada"], name: "index_vivienda_verificadas_on_clave_concatenada", unique: true
  end
end
