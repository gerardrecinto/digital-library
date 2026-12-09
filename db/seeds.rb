# Loads the synthetic legacy export into legacy.items. Re-runnable.
require_relative "legacy_rows"

conn = ActiveRecord::Base.connection
conn.execute("TRUNCATE legacy.items RESTART IDENTITY")
LEGACY_ROWS.each do |r|
  cols = r.keys.map(&:to_s)
  vals = r.values.map { |v| conn.quote(v) }
  conn.execute("INSERT INTO legacy.items (#{cols.join(',')}) VALUES (#{vals.join(',')})")
end
puts "Loaded #{LEGACY_ROWS.size} synthetic legacy rows. Next: bin/rails legacy:import legacy:verify"
