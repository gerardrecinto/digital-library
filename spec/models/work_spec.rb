require "rails_helper"

RSpec.describe Work do
  def make(attrs = {})
    base = { identifier: "W-#{SecureRandom.hex(3)}", title: "Harbor at dawn", resource_type: "Image", content_digest: "x" }
    described_class.create!(base.merge(attrs))
  end

  it "ranks a title match above a subject match" do
    subject_hit = make(title: "Quiet street", subjects: [ "harbor" ])
    title_hit = make(title: "Harbor at night")
    expect(described_class.matching("harbor").ranked("harbor").to_a).to eq([ title_hit, subject_hit ])
  end

  it "supports phrases and exclusion in websearch syntax" do
    a = make(title: "Fishing boats at Mission Bay")
    make(title: "Fishing ferry at Mission Bay")
    expect(described_class.matching('"fishing boats"').to_a).to eq([ a ])
    expect(described_class.matching("fishing -ferry").to_a).to eq([ a ])
  end

  it "stems words so boat finds boats" do
    w = make(title: "Fishing boats")
    expect(described_class.matching("boat")).to include(w)
  end

  it "reindexes when the title changes" do
    w = make(title: "Cannery")
    w.update!(title: "Lighthouse")
    expect(described_class.matching("cannery")).to be_empty
    expect(described_class.matching("lighthouse")).to include(w)
  end

  it "refuses a malformed checksum at the database as well as the model" do
    w = make
    expect { w.update_columns(file_checksum: "zzz") }.to raise_error(ActiveRecord::StatementInvalid, /works_checksum_format/)
  end

  it "does not blow up on odd search input" do
    expect { described_class.matching("'; DROP TABLE works; --").to_a }.not_to raise_error
    expect { described_class.matching('"unbalanced').to_a }.not_to raise_error
  end
end
