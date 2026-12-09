--[[

Single source of truth: one entry per custom metadata field.
  id    = LrC field id (letters/digits only, must be unique)
  tag   = ExifTool tag name to read (no group prefix; see note below)
  title = label shown in LrC
  derived = Does not come from exiftool but is computed.

To add a field: add a group here, then bump schemaVersion in
ExifMetadataDefinition.lua and reload the plugin.

Find real tag names for your files with:

  exiftool -a -G1 -s /path/to/file.CR3

Without -G, ExifTool JSON keys have no group, so if two groups share a
tag name the later one wins. Use a unique tag or add -G handling.

Make
Model
  fields are pulled in for non-burst mode reasons.  LrC does not
  import Camera for video files and if Make and Model are modified,
  they are not pulled in with the Synchronize folder.  Pulling the
  fields in here gives at least some way to get the true Make and
  Model of the device into LrC for sorting and filtering purposes.

CanonExposureMode
  This field is included so that Bulb exposures can be found.  The
  other possible values are Easy, Program AE, Shutter speed priority
  AE, Aperture-priority AE, Manual, Depth-of-field AE, M-Dep, and
  Flexible-priority AE,

ImageUniqueID
  Needed maybe for sorting

SubSecDateTimeOriginal
  Also needed for sorting.  Note that this field includes the TZ on
  the R5m2 at least!

BracketMode
  values are Off, AEB, and WB for the R5m2.  ISO and FEB (flash
  exposure bracketing) are not supported so additional fields for
  these may be needed.  Notice that for focus bracketing, this value
  is Off (which is lame).

BurstShotNumber
  starts at 1 and counts up.  This field also increments during L, H,
  and H+ continuous shooting.

AEBBracketValue
  EV compensation value in stops

AEBSequence
  Values such as 0,-,+ or -,0,+

AEBShotCount
  How many shots should be in an AEB sequence

FocusBracketing
  Can be Enable, On, Disable, or Off depending upon which field
  exiftool reports.  It appears to consistently report On and Off.

FocusBracketingImageCount
  How many shots should be in the sequence.  Note that the user can do
  various things to stop the sequence prematurely.  This is true for
  all burst modes as far as I know.

WBBracketMode
WBBracketValueAB
WBBracketValueGM
  I have not used White Balance bracketing so these fields are pulled
  in but not processed at the current time.

ContinuousDrive
  This is filled in with "Single", "Continuous, Low", "Continuous,
  High", and "Continuous High+".

SelfTimer
  ContinuousDrive is set to Single and the value of SelfTimer can be
  "2 s", "10 s", or "10 s, Custom".  "10 s, Custom" is when the timer
  delay with C is used.  This field is not used for anything but it
  along with the ContinuousDrive field completes all the ways that the
  drive can be set.

]]

return {
    {
        id = 'exifMake',
        tag = 'Make',
        title = 'Make'
    },
    {
        id = 'exifModel',
        tag = 'Model',
        title = 'Model'
    },
    {
        id = 'exifCanonExposureMode',
        tag = 'CanonExposureMode',
        title = 'Canon Exposure Mode'
    },
    {
        id = 'exifImageUniqueID',
        tag = 'ImageUniqueID',
        title = 'Image Unique ID'
    },
    {
        id = 'exifSubSecDateTimeOriginal',
        tag = 'SubSecDateTimeOriginal',
        title = 'Sub-second Date Time Original'
    },
    {
        id = 'exifBracketMode',
        tag = 'BracketMode',
        title = 'Bracket Mode'
    },
    {
        id = 'exifBurstShotNumber',
        tag = 'BurstShotNumber',
        title = 'Burst Shot Number'
    },
    {
        id = 'exifAEBBracketValue',
        tag = 'AEBBracketValue',
        title = 'AEB Bracket Value'
    },
    {
        id = 'exifAEBSequence',
        tag = 'AEBSequence',
        title = 'AEB Sequence'
    },
    {
        id = 'exifAEBShotCount',
        tag = 'AEBShotCount',
        title = 'AEB Shot Count'
    },
    {
        id = 'exifFocusBracketing',
        tag = 'FocusBracketing',
        title = 'Focus Bracketing'
    },
    {
        id = 'exifFocusBracketingImageCount',
        tag = 'FocusBracketingImageCount',
        title = 'Focus Bracketing Image Count'
    },
    {
        id = 'exifWBBracketMode',
        tag = 'WBBracketMode',
        title = 'WB Bracket Mode'
    },
    {
        id = 'exifWBBracketValueAB',
        tag = 'WBBracketValueAB',
        title = 'WB Bracket Value AB'
    },
    {
        id = 'exifWBBracketValueGM',
        tag = 'WBBracketValueGM',
        title = 'WB Bracket Value GM'
    },
    {
        id = 'exifContinuousDrive',
        tag = 'ContinuousDrive',
        title = 'Continuous Drive'
    },
    {
        id = 'exifSelfTimer',
        tag = 'SelfTimer',
        title = 'Self Timer'
    },
}
