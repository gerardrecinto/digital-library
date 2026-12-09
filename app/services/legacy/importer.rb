module Legacy
  # Reads legacy.items, writes works. Safe to run again: records are matched by
  # legacy id, so a rerun updates instead of duplicating. A dry run does all the
  # work inside a transaction and rolls it back.
  class Importer
    Report = Struct.new(:source_rows, :migrated, :created, :updated, :rejected, :warnings, :dry_run, keyword_init: true) do
      def to_h = super.merge(accounted_for: migrated + rejected.size == source_rows)
    end

    def initialize(dry_run: false, normalizer: Normalizer.new)
      @dry_run = dry_run
      @normalizer = normalizer
    end

    def call
      report = Report.new(source_rows: 0, migrated: 0, created: 0, updated: 0, rejected: [], warnings: [], dry_run: @dry_run)
      Work.transaction do
        rows.each { |row| import_row(row, report) }
        raise ActiveRecord::Rollback if @dry_run
      end
      report
    end

    private

    def rows
      ActiveRecord::Base.connection.select_all("SELECT * FROM legacy.items ORDER BY id").to_a
    end

    def import_row(row, report)
      report.source_rows += 1
      result = @normalizer.call(row)
      unless result.ok?
        report.rejected << { legacy_id: row["id"].to_s, item_no: row["item_no"], reason: result.rejection }
        return
      end
      result.warnings.each { |w| report.warnings << { legacy_id: row["id"].to_s, warning: w } }

      attrs = result.attributes.dup
      collection = Collection.for_name(attrs.delete(:collection))
      digest = Canonical.digest(Canonical.fields(attrs.merge(collection: collection&.name)))

      work = Work.find_or_initialize_by(legacy_id: attrs[:legacy_id])
      was_new = work.new_record?
      work.assign_attributes(attrs.merge(collection: collection, content_digest: digest))
      work.save!
      report.migrated += 1
      was_new ? report.created += 1 : report.updated += 1
    rescue ActiveRecord::RecordInvalid => e
      report.rejected << { legacy_id: row["id"].to_s, item_no: row["item_no"], reason: e.record.errors.full_messages.to_sentence }
    end
  end
end
