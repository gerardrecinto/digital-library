class Work < ApplicationRecord
  belongs_to :collection, optional: true

  validates :identifier, :title, :resource_type, :content_digest, presence: true
  validates :identifier, uniqueness: true
  validates :year, numericality: { only_integer: true, in: 1000..2100 }, allow_nil: true
  validates :file_checksum, format: { with: /\A[0-9a-f]{32}\z/ }, allow_nil: true

  PER_PAGE = 10

  # Websearch syntax: quotes for phrases, minus to exclude, "or" for either.
  scope :matching, lambda { |q|
    next all if q.blank?
    where("works.search_vector @@ websearch_to_tsquery('english', ?)", q)
  }

  scope :ranked, lambda { |q|
    if q.present?
      order(Arel.sql(sanitize_sql_array([ "ts_rank(works.search_vector, websearch_to_tsquery('english', ?)) DESC, works.title ASC", q ])))
    else
      order(:title)
    end
  }

  # What the record looks like to a reader, and what the import checksum covers.
  def canonical
    Legacy::Canonical.fields(
      title: title, creators: creators, subjects: subjects, year: year,
      resource_type: resource_type, rights: rights,
      collection: collection&.name, file_checksum: file_checksum
    )
  end

  def digest_matches?
    Legacy::Canonical.digest(canonical) == content_digest
  end
end
