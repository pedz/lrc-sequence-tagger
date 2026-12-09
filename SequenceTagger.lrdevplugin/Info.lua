return {
  LrSdkVersion = 10.0,
  LrSdkMinimumVersion = 6.0,

  LrToolkitIdentifier = 'com.why-not-photography.sequencetagger',
  LrPluginName = 'Sequence Tagger',

  LrMetadataProvider = 'SequenceTaggerMetadataDefinition.lua',
  LrMetadataTagsetFactory = 'SequenceTaggerTagset.lua',

  LrLibraryMenuItems = {
    {
      title = 'Read EXIF with ExifTool (selected photos)',
      file = 'ReadExif.lua',
    },
  },

  VERSION = { major = 0, minor = 1, revision = 0 },
}
