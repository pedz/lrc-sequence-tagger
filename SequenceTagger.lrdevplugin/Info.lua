return {
  LrSdkVersion = 10.0,
  LrSdkMinimumVersion = 6.0,

  LrToolkitIdentifier = 'com.why-not-photography.sequencetagger',
  LrPluginName = 'Sequence Tagger',

  LrMetadataProvider = 'SequenceTaggerMetadataDefinition.lua',
  LrMetadataTagsetFactory = 'SequenceTaggerTagset.lua',

  LrPluginInfoProvider = 'PluginInfoProvider.lua',

  LrLibraryMenuItems = {
    {
      title = 'Read EXIF with ExifTool (selected photos)',
      file = 'ReadExif.lua',
    },
    {
      title = 'Build Sequence Fields',
      file = 'BuildFields.lua',
    },
  },

  VERSION = { major = 1, minor = 0, revision = 0 },
}
