require "rails_helper"

RSpec.describe "Catalog", type: :request do
  let!(:maps) { Collection.create!(slug: "maps", name: "Sunbelt Maps") }
  let!(:photos) { Collection.create!(slug: "photos", name: "Harbor Photographs") }

  before do
    Work.create!(identifier: "M-1", title: "Chart of Point Loma", resource_type: "Map", year: 1921, collection: maps, content_digest: "x", subjects: [ "coastlines" ])
    Work.create!(identifier: "P-1", title: "Fishing boats at Coronado", resource_type: "Image", year: 1934, collection: photos, content_digest: "x", subjects: [ "fishing" ])
    Work.create!(identifier: "P-2", title: "Ferry landing at Coronado", resource_type: "Image", year: 1938, collection: photos, content_digest: "x")
  end

  it "lists everything with no query" do
    get catalog_path, as: :json
    body = response.parsed_body
    expect(body["total"]).to eq(3)
    expect(body["facets"]["resource_type"]).to include({ "value" => "Image", "count" => 2 })
  end

  it "searches and narrows facets to the result set" do
    get catalog_path(q: "coronado"), as: :json
    body = response.parsed_body
    expect(body["total"]).to eq(2)
    expect(body["facets"]["resource_type"]).to eq([ { "value" => "Image", "count" => 2 } ])
  end

  it "filters by a facet and keeps other values of that facet available" do
    get catalog_path(f: { resource_type: [ "Map" ] }), as: :json
    body = response.parsed_body
    expect(body["works"].map { |w| w["identifier"] }).to eq([ "M-1" ])
    expect(body["facets"]["resource_type"].map { |v| v["value"] }).to match_array(%w[Image Map])
  end

  it "filters by decade" do
    get catalog_path(f: { decade: [ "1930" ] }), as: :json
    expect(response.parsed_body["total"]).to eq(2)
  end

  it "ignores unknown facet names instead of building SQL from them" do
    get catalog_path(f: { "1=1; --" => [ "x" ] }), as: :json
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body["total"]).to eq(3)
  end

  it "survives a hostile query string" do
    get catalog_path(q: "'\"; DROP TABLE works;--"), as: :json
    expect(response).to have_http_status(:ok)
  end

  it "paginates and clamps a bad page number" do
    12.times { |i| Work.create!(identifier: "X-#{i}", title: "Extra #{i}", resource_type: "Text", content_digest: "x") }
    get catalog_path(page: 2), as: :json
    expect(response.parsed_body["works"].size).to eq(5)
    get catalog_path(page: -4), as: :json
    expect(response.parsed_body["page"]).to eq(1)
  end

  it "renders the HTML page with a labelled search form and results" do
    get catalog_path(q: "ferry")
    expect(response.body).to include('role="search"')
    expect(response.body).to include("Ferry landing at Coronado")
    expect(response.body).not_to include("Chart of Point Loma")
  end

  it "shows a work and 404s on a missing one" do
    get work_path(Work.first)
    expect(response).to have_http_status(:ok)
    get work_path(0)
    expect(response).to have_http_status(:not_found)
  end

  it "serves the health check" do
    get rails_health_check_path
    expect(response).to have_http_status(:ok)
  end
end
