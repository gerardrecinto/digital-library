require "rails_helper"

RSpec.describe Legacy::Normalizer do
  subject(:normalizer) { described_class.new }

  def call(attrs = {}) = normalizer.call(legacy_row(attrs).transform_keys(&:to_s).merge("id" => "1"))

  it "cleans a normal row" do
    r = call(creator: " Brooks, Ellis ; Kim, Jae-won ;", subject: "ships| docks |", date_text: "c. 1925")
    expect(r).to be_ok
    expect(r.attributes).to include(creators: [ "Brooks, Ellis", "Kim, Jae-won" ], subjects: %w[ships docks], year: 1925, resource_type: "Image")
  end

  it "rejects a blank title" do
    expect(call(title: "  ").rejection).to eq("title is blank")
  end

  it "rejects an unknown type code instead of guessing" do
    expect(call(type_code: "XYZ").rejection).to match(/unknown type code/)
  end

  it "rejects a missing item number" do
    expect(call(item_no: "").rejection).to match(/item number/)
  end

  it "keeps the row but warns when the date has no year" do
    r = call(date_text: "undated")
    expect(r).to be_ok
    expect(r.attributes[:year]).to be_nil
    expect(r.warnings.join).to match(/no usable year/)
  end

  it "lowercases a valid md5 and drops an invalid one with a warning" do
    expect(call(file_md5: "D41D8CD98F00B204E9800998ECF8427E").attributes[:file_checksum]).to eq("d41d8cd98f00b204e9800998ecf8427e")
    r = call(file_md5: "nope")
    expect(r.attributes[:file_checksum]).to be_nil
    expect(r.warnings.join).to match(/not a valid md5/)
  end

  it "warns on an unknown rights code" do
    r = call(rights_code: "??")
    expect(r.attributes[:rights]).to be_nil
    expect(r.warnings.join).to match(/not recognised/)
  end
end
