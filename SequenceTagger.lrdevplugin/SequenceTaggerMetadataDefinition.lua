local fields = require 'SequenceTaggerFields'

local defs = {}

for _, f in ipairs( fields ) do
  defs[ #defs + 1 ] = {
    id = f.id,
    title = f.title,
    dataType = 'string',
    searchable = true,   -- findable in Library text search
    browsable = true,    -- usable in the Library Filter > Metadata columns
    readOnly = true,     -- the plugin fills these; no hand editing
  }
end

return {
  metadataFieldsForPhotos = defs,
  schemaVersion = 8,  -- bump whenever the field list changes
}
