class Collection < ApplicationRecord
  has_many :works, dependent: :restrict_with_error

  validates :slug, :name, presence: true
  validates :slug, uniqueness: true

  def self.for_name(name)
    return nil if name.blank?
    slug = name.parameterize
    find_or_create_by!(slug: slug) { |c| c.name = name.squish }
  end
end
