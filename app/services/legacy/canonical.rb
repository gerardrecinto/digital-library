require "digest"
require "json"

module Legacy
  # One agreed shape for "the same record", so the source side and the
  # database side can each be reduced to a digest and compared.
  module Canonical
    FIELDS = %i[title creators subjects year resource_type rights collection file_checksum].freeze

    module_function

    def fields(attrs)
      FIELDS.to_h { |k| [ k, normalize(attrs[k]) ] }
    end

    def normalize(value)
      case value
      when Array then value.map { |v| v.to_s.unicode_normalize(:nfc) }
      when nil then nil
      when Integer then value
      else value.to_s.unicode_normalize(:nfc)
      end
    end

    def digest(fields)
      Digest::SHA256.hexdigest(JSON.generate(FIELDS.map { |k| [ k, fields[k] ] }))
    end
  end
end
