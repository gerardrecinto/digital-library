require "json"

namespace :legacy do
  desc "Import legacy.items into works. DRY_RUN=1 rolls back. Writes tmp/migration_report.json"
  task import: :environment do
    report = Legacy::Importer.new(dry_run: ENV["DRY_RUN"] == "1").call
    FileUtils.mkdir_p("tmp")
    File.write("tmp/migration_report.json", JSON.pretty_generate(report.to_h))
    puts "source rows: #{report.source_rows}, migrated: #{report.migrated} " \
         "(#{report.created} new, #{report.updated} updated), rejected: #{report.rejected.size}, " \
         "warnings: #{report.warnings.size}#{' [dry run, rolled back]' if report.dry_run}"
    report.rejected.each { |r| puts "  rejected ##{r[:legacy_id]} #{r[:item_no].inspect}: #{r[:reason]}" }
  end

  desc "Verify works against legacy.items. Exits 1 on any mismatch"
  task verify: :environment do
    path = "tmp/migration_report.json"
    abort "Run rake legacy:import first (no #{path})" unless File.exist?(path)
    rejected = JSON.parse(File.read(path)).fetch("rejected").map { |r| r["legacy_id"] }
    result = Legacy::Verifier.new(rejected_ids: rejected).call
    result.checks.each { |c| puts "#{c[:ok] ? 'PASS' : 'FAIL'}  #{c[:name]}#{"  #{c[:detail].inspect}" unless c[:ok]}" }
    exit(result.ok? ? 0 : 1)
  end
end
