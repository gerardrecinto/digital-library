require "json"

namespace :docs do
  desc "Export the migrated catalog and the verification result to docs/data.json for the Pages demo"
  task build: :environment do
    report = JSON.parse(File.read("tmp/migration_report.json"))
    verify = Legacy::Verifier.new(rejected_ids: report["rejected"].map { |r| r["legacy_id"] }).call
    works = Work.includes(:collection).order(:identifier).map do |w|
      w.as_json(only: %i[identifier title creators subjects year resource_type rights file_checksum content_digest])
       .merge("collection" => w.collection&.name, "legacy_id" => w.legacy_id)
    end
    data = {
      generated_from: "bin/rails db:seed legacy:import legacy:verify",
      report: report.slice("source_rows", "migrated", "created", "updated", "rejected", "warnings", "accounted_for"),
      checks: verify.checks.map { |c| { name: c[:name], ok: c[:ok] } },
      works: works
    }
    File.write("docs/data.json", JSON.pretty_generate(data))
    puts "wrote docs/data.json (#{works.size} works)"
  end
end
