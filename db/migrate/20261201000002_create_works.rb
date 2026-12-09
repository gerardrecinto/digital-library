class CreateWorks < ActiveRecord::Migration[8.1]
  def up
    create_table :works do |t|
      t.string :legacy_id
      t.string :identifier, null: false
      t.text :title, null: false
      t.text :creators, array: true, null: false, default: []
      t.text :subjects, array: true, null: false, default: []
      t.string :resource_type, null: false
      t.string :rights
      t.integer :year
      t.string :file_checksum
      t.string :content_digest, null: false
      t.references :collection, foreign_key: true
      t.column :search_vector, :tsvector
      t.timestamps
    end
    add_index :works, :legacy_id, unique: true
    add_index :works, :identifier, unique: true
    add_index :works, :resource_type
    add_index :works, :year
    add_index :works, :search_vector, using: :gin
    add_check_constraint :works, "year IS NULL OR year BETWEEN 1000 AND 2100", name: "works_year_range"
    add_check_constraint :works, "file_checksum IS NULL OR file_checksum ~ '^[0-9a-f]{32}$'", name: "works_checksum_format"

    # Keeps the search index in step with the row, whoever writes it.
    execute <<~SQL
      CREATE FUNCTION works_search_vector_update() RETURNS trigger AS $$
      BEGIN
        NEW.search_vector :=
          setweight(to_tsvector('english', coalesce(NEW.title, '')), 'A') ||
          setweight(to_tsvector('english', coalesce(array_to_string(NEW.creators, ' '), '')), 'B') ||
          setweight(to_tsvector('english', coalesce(array_to_string(NEW.subjects, ' '), '')), 'C');
        RETURN NEW;
      END
      $$ LANGUAGE plpgsql;

      CREATE TRIGGER works_search_vector_trigger
        BEFORE INSERT OR UPDATE OF title, creators, subjects ON works
        FOR EACH ROW EXECUTE FUNCTION works_search_vector_update();
    SQL
  end

  def down
    execute "DROP TRIGGER IF EXISTS works_search_vector_trigger ON works"
    execute "DROP FUNCTION IF EXISTS works_search_vector_update()"
    drop_table :works
  end
end
