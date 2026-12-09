-- Shows the fields as a "ExifTool" view in the Library Metadata panel.
local fields = require 'SequenceTaggerFields'

local items = { 'com.adobe.filename', 'com.adobe.separator' }
for _, f in ipairs( fields ) do
  items[ #items + 1 ] = 'com.why-not-photography.sequencetagger.' .. f.id
end

return {
  title = 'Sequence Tagger',
  id = 'SequenceTaggerTagset',
  items = items,
}
