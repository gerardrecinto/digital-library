class CatalogController < ApplicationController
  FACETS = {
    "resource_type" => "works.resource_type",
    "collection" => "collections.name",
    "decade" => "(works.year / 10 * 10)"
  }.freeze

  def index
    @q = params[:q].to_s.strip.first(200)
    @filters = selected_filters
    @page = [ params[:page].to_i, 1 ].max

    scope = filtered(@filters)
    @total = scope.count
    @works = scope.ranked(@q).includes(:collection).limit(Work::PER_PAGE).offset((@page - 1) * Work::PER_PAGE)
    @facets = FACETS.keys.index_with { |name| facet_counts(name) }
    @pages = (@total / Work::PER_PAGE.to_f).ceil

    respond_to do |format|
      format.html
      format.json do
        render json: {
          total: @total, page: @page, pages: @pages,
          works: @works.map { |w| work_json(w) },
          facets: @facets
        }
      end
    end
  end

  private

  def selected_filters
    raw = params[:f]
    return {} unless raw.respond_to?(:to_unsafe_h)
    raw.to_unsafe_h.slice(*FACETS.keys).transform_values { |v| Array(v).map(&:to_s).reject(&:blank?).first(10) }.reject { |_, v| v.empty? }
  end

  def filtered(filters, except: nil)
    scope = Work.left_joins(:collection).matching(@q)
    filters.each do |name, values|
      next if name == except
      scope = scope.where("#{FACETS.fetch(name)} IN (?)", name == "decade" ? values.map(&:to_i) : values)
    end
    scope
  end

  # A facet counts against everything the reader selected except itself, so
  # picking "Image" still shows how many Maps there are to switch to.
  def facet_counts(name)
    expr = FACETS.fetch(name)
    filtered(@filters, except: name).where("#{expr} IS NOT NULL").group(Arel.sql(expr)).order(Arel.sql("count(*) DESC"), Arel.sql(expr)).count.map { |value, n| { value: value.to_s, count: n } }
  end

  def work_json(work)
    work.as_json(only: %i[id identifier title creators subjects year resource_type rights file_checksum]).merge("collection" => work.collection&.name)
  end
end
