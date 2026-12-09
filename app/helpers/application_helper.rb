module ApplicationHelper
  def facet_label(name)
    { "resource_type" => "Type", "collection" => "Collection", "decade" => "Decade" }.fetch(name, name.humanize)
  end

  def facet_value_label(name, value)
    name == "decade" ? "#{value}s" : value
  end

  def selected?(filters, name, value)
    Array(filters[name]).include?(value)
  end

  # Query params with one facet value toggled; page resets so nobody lands past the end.
  def toggled_params(q, filters, name, value)
    f = filters.transform_values(&:dup)
    f[name] = Array(f[name])
    f[name].include?(value) ? f[name].delete(value) : f[name] << value
    f.delete(name) if f[name].empty?
    { q: q.presence, f: f.presence }.compact
  end

  def rights_label(uri)
    {
      "http://rightsstatements.org/vocab/InC/1.0/" => "In copyright",
      "http://rightsstatements.org/vocab/NoC-US/1.0/" => "No copyright, United States",
      "https://creativecommons.org/licenses/by/4.0/" => "CC BY 4.0"
    }.fetch(uri, uri)
  end
end
