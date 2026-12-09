module LegacyHelpers
  def legacy_row(attrs = {})
    {
      item_no: "T-#{SecureRandom.hex(3)}", title: "Fishing boats at Mission Bay", creator: "Alvarez, Rosa",
      subject: "ships|docks", date_text: "1931", type_code: "IMG", rights_code: "PD",
      file_md5: "d41d8cd98f00b204e9800998ecf8427e", collection_name: "Harbor Photographs"
    }.merge(attrs)
  end

  def insert_legacy(*rows)
    conn = ActiveRecord::Base.connection
    rows.flatten.each do |r|
      conn.execute("INSERT INTO legacy.items (#{r.keys.join(',')}) VALUES (#{r.values.map { |v| conn.quote(v) }.join(',')})")
    end
  end
end

RSpec.configure { |c| c.include LegacyHelpers }
