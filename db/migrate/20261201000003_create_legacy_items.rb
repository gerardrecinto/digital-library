# The old system's flat export, kept in its own schema so the import reads it
# in place and the two shapes never mix.
class CreateLegacyItems < ActiveRecord::Migration[8.1]
  def up
    execute "CREATE SCHEMA IF NOT EXISTS legacy"
    execute <<~SQL
      CREATE TABLE legacy.items (
        id serial PRIMARY KEY,
        item_no text,
        title text,
        creator text,
        subject text,
        date_text text,
        type_code text,
        rights_code text,
        file_md5 text,
        collection_name text
      )
    SQL
  end

  def down
    execute "DROP SCHEMA legacy CASCADE"
  end
end
