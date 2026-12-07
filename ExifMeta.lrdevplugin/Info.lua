return {
  LrSdkVersion = 10.0,
  LrSdkMinimumVersion = 6.0,

  LrToolkitIdentifier = 'com.perry.exifmeta',
  LrPluginName = 'ExifMeta',

  LrMetadataProvider = 'ExifMetadataDefinition.lua',
  LrMetadataTagsetFactory = 'ExifTagset.lua',

  LrLibraryMenuItems = {
    {
      title = 'Read EXIF with ExifTool (selected photos)',
      file = 'ReadExif.lua',
    },
  },

  VERSION = { major = 0, minor = 1, revision = 0 },
}
