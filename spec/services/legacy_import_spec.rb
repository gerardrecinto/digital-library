require "rails_helper"

RSpec.describe "Legacy import and verification" do
  let(:good) { legacy_row(item_no: "A-1", title: "Dock workers near Coronado") }
  let(:blank) { legacy_row(item_no: "A-2", title: "") }
  let(:twin) { legacy_row(item_no: "A-1", title: "Same item number, second record") }

  before { insert_legacy(good, blank, twin) }

  it "migrates what it can and accounts for every source row" do
    report = Legacy::Importer.new.call
    expect(report.source_rows).to eq(3)
    expect(report.migrated).to eq(1)
    expect(report.rejected.map { |r| r[:reason] }).to include("title is blank", match(/Identifier has already been taken/))
    expect(report.to_h[:accounted_for]).to be(true)
  end

  it "is idempotent: a second run updates instead of duplicating" do
    Legacy::Importer.new.call
    second = Legacy::Importer.new.call
    expect(second.created).to eq(0)
    expect(second.updated).to eq(1)
    expect(Work.count).to eq(1)
  end

  it "writes nothing on a dry run" do
    report = Legacy::Importer.new(dry_run: true).call
    expect(report.migrated).to eq(1)
    expect(Work.count).to eq(0)
    expect(Collection.count).to eq(0)
  end

  describe Legacy::Verifier do
    let(:report) { Legacy::Importer.new.call }
    let(:rejected_ids) { report.rejected.map { |r| r[:legacy_id] } }

    it "passes on a clean import" do
      result = described_class.new(rejected_ids: rejected_ids).call
      expect(result).to be_ok
    end

    it "catches a row changed after import" do
      report
      Work.update_all(title: "Quietly edited")
      result = described_class.new(rejected_ids: rejected_ids).call
      expect(result).not_to be_ok
      expect(result.failures.map { |f| f[:name] }).to include("every work matches its import digest")
    end

    it "catches a source row that never arrived" do
      report
      insert_legacy(legacy_row(item_no: "A-9"))
      result = described_class.new(rejected_ids: rejected_ids).call
      expect(result.failures.map { |f| f[:name] }).to include("every source row is migrated or listed as rejected")
    end

    it "catches a work with no source row" do
      report
      ActiveRecord::Base.connection.execute("DELETE FROM legacy.items")
      result = described_class.new(rejected_ids: []).call
      expect(result.failures.map { |f| f[:name] }).to include("no migrated work without a source row")
    end
  end
end
