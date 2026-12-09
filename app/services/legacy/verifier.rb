module Legacy
  # Checks the result against the source instead of trusting the import log:
  # every source row is a work or a listed rejection, every work still hashes to
  # the digest taken at import, and nothing exists that the source does not know.
  class Verifier
    Result = Struct.new(:checks, keyword_init: true) do
      def ok? = checks.all? { |c| c[:ok] }
      def failures = checks.reject { |c| c[:ok] }
    end

    def initialize(rejected_ids: [])
      @rejected_ids = rejected_ids.map(&:to_s)
    end

    def call
      conn = ActiveRecord::Base.connection
      source_ids = conn.select_values("SELECT id::text FROM legacy.items")
      work_ids = Work.where.not(legacy_id: nil).pluck(:legacy_id)

      missing = source_ids - work_ids - @rejected_ids
      orphans = work_ids - source_ids
      drifted = Work.includes(:collection).reject(&:digest_matches?).map(&:identifier)
      dup_identifiers = conn.select_values("SELECT identifier FROM works GROUP BY identifier HAVING count(*) > 1")

      checks = [
        check("every source row is migrated or listed as rejected", missing.empty?, missing),
        check("no migrated work without a source row", orphans.empty?, orphans),
        check("every work matches its import digest", drifted.empty?, drifted),
        check("no duplicate identifiers", dup_identifiers.empty?, dup_identifiers),
        check("row counts agree (source = works + rejected)", source_ids.size == work_ids.size + @rejected_ids.size,
              { source: source_ids.size, works: work_ids.size, rejected: @rejected_ids.size })
      ]
      Result.new(checks: checks)
    end

    private

    def check(name, ok, detail) = { name: name, ok: ok, detail: ok ? nil : detail }
  end
end
