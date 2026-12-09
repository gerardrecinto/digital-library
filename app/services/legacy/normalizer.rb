module Legacy
  # Turns one raw row from the old system into a clean record, or says why not.
  class Normalizer
    TYPES = {
      "IMG" => "Image", "TXT" => "Text", "MAP" => "Map", "AUD" => "Audio", "VID" => "Video"
    }.freeze

    RIGHTS = {
      "IC" => "http://rightsstatements.org/vocab/InC/1.0/",
      "PD" => "http://rightsstatements.org/vocab/NoC-US/1.0/",
      "CC" => "https://creativecommons.org/licenses/by/4.0/"
    }.freeze

    Result = Struct.new(:attributes, :rejection, :warnings, keyword_init: true) do
      def ok? = rejection.nil?
    end

    def call(row)
      warnings = []
      title = row["title"].to_s.squish
      return reject("title is blank") if title.empty?

      identifier = row["item_no"].to_s.strip
      return reject("item number is blank") if identifier.empty?

      type = TYPES[row["type_code"].to_s.strip.upcase]
      return reject("unknown type code #{row['type_code'].inspect}") unless type

      year = parse_year(row["date_text"])
      warnings << "date #{row['date_text'].inspect} has no usable year" if year.nil? && row["date_text"].present?

      checksum = row["file_md5"].to_s.strip.downcase.presence
      if checksum && checksum !~ /\A[0-9a-f]{32}\z/
        warnings << "file checksum #{row['file_md5'].inspect} is not a valid md5, dropped"
        checksum = nil
      end

      rights = RIGHTS[row["rights_code"].to_s.strip.upcase]
      warnings << "rights code #{row['rights_code'].inspect} not recognised" if rights.nil? && row["rights_code"].present?

      attributes = {
        legacy_id: row["id"].to_s,
        identifier: identifier,
        title: title,
        creators: split(row["creator"], ";"),
        subjects: split(row["subject"], "|"),
        year: year,
        resource_type: type,
        rights: rights,
        file_checksum: checksum,
        collection: row["collection_name"].to_s.squish.presence
      }
      Result.new(attributes: attributes, warnings: warnings)
    end

    private

    def reject(reason) = Result.new(rejection: reason, warnings: [])

    def split(text, sep)
      text.to_s.split(sep).map(&:squish).reject(&:empty?).uniq
    end

    # "1925", "1925-03-04", "c. 1925", "[1930?]", "1920s" -> first four-digit year in range.
    def parse_year(text)
      m = text.to_s[/\b(1[0-9]{3}|20[0-9]{2})\b/]
      m && m.to_i
    end
  end
end
