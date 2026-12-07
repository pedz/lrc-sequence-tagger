-- Shows the fields as a "ExifTool" view in the Library Metadata panel.
local fields = require 'ExifFields'

local items = { 'com.adobe.filename', 'com.adobe.separator' }
for _, f in ipairs( fields ) do
  items[ #items + 1 ] = 'com.perry.exifmeta.' .. f.id
end

return {
  title = 'ExifTool',
  id = 'exifmetaTagset',
  items = items,
}
