-- Single source of truth: one entry per custom metadata field.
--   id    = LrC field id (letters/digits only, must be unique)
--   tag   = ExifTool tag name to read (no group prefix; see note below)
--   title = label shown in LrC
--
-- To add a field: add a line here, then bump schemaVersion in
-- ExifMetadataDefinition.lua and reload the plugin.
--
-- Find real tag names for your files with:
--   exiftool -a -G1 -s /path/to/file.CR3
-- Without -G, ExifTool JSON keys have no group, so if two groups share a
-- tag name the later one wins. Use a unique tag or add -G handling.

return {
  { id = 'exifMake',         tag = 'Make',                 title = 'Make' },
  { id = 'exifModel',        tag = 'Model',                title = 'Model' },
  { id = 'exifLensModel',    tag = 'LensModel',            title = 'Lens Model' },
  { id = 'exifISO',          tag = 'ISO',                  title = 'ISO' },
  { id = 'exifExposureTime', tag = 'ExposureTime',         title = 'Exposure Time' },
  { id = 'exifFNumber',      tag = 'FNumber',              title = 'F-Number' },
  { id = 'exifFocalLength',  tag = 'FocalLength',          title = 'Focal Length' },
  { id = 'exifExpComp',      tag = 'ExposureCompensation', title = 'Exposure Comp' },
  { id = 'exifAEBValue',     tag = 'AEBBracketValue',      title = 'AEB Bracket Value' },
  { id = 'exifBracketMode',  tag = 'BracketMode',          title = 'Bracket Mode' },
  { id = 'exifDrive',        tag = 'ContinuousDrive',      title = 'Drive Mode' },
}
