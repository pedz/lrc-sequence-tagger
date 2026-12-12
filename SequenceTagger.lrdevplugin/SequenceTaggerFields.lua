--[[

Single source of truth: one entry per custom metadata field.
  id      = LrC field id (letters/digits only, must be unique)
  tag     = ExifTool tag name to read (no group prefix; see note below)
  title   = label shown in LrC
  derived = Does not come from ExifTool but is computed.
  numeric = True on the Exif fields that need to be converted.

To add a field: add a group here, then bump schemaVersion in
SequenceTaggerMetadataDefinition.lua and reload the plugin.

Note on terminology: The terms "field", "rec", and "recs" are
overloaded.  It can be an entry from this table or it can be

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
  ExifTool reports.  These are merged into On or Off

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

Sequence ID
  A unique id per sequence.  Currently a copy of SubSecDateTimeOriginal.

Sequence Type
  One of "Single", "Focus Bracket", "Auto Exp Brk", "Continuous,
  High", "Continuous, High+", or "Continuous, Low".  Note that the
  "Continuous, ..." fields are copied from the ContinuousDrive Exif
  attribute and so they may change with the camera model.

Sequence Position
  A 1 based sequence taken from such fields as BurstShotNumber.

Sequence Size
  The expected number of shots in the sequence.  Taken from such
  fields as FocusBracketingImageCount.

Sequence Status
  Values of either "Complete" when the sequence contains all of the
  expected shots or "Short" when it does not.

]]

local fields =  {
  {
    id    = 'stMake',
    tag   = 'Make',
    title = 'Make'
  },
  {
    id    = 'stModel',
    tag   = 'Model',
    title = 'Model'
  },
  {
    id    = 'stCanonExposureMode',
    tag   = 'CanonExposureMode',
    title = 'Canon Exposure Mode'
  },
  {
    id    = 'stImageUniqueID',
    tag   = 'ImageUniqueID',
    title = 'Image Unique ID'
  },
  {
    id    = 'stSubSecDateTimeOriginal',
    tag   = 'SubSecDateTimeOriginal',
    title = 'Sub-second Date Time Original'
  },
  {
    id    = 'stBracketMode',
    tag   = 'BracketMode',
    title = 'Bracket Mode'
  },
  {
    id      = 'stBurstShotNumber',
    tag     = 'BurstShotNumber',
    title   = 'Burst Shot Number',
    numeric = true
  },
  {
    id    = 'stAEBBracketValue',
    tag   = 'AEBBracketValue',
    title = 'AEB Bracket Value'
  },
  {
    id    = 'stAEBSequence',
    tag   = 'AEBSequence',
    title = 'AEB Sequence'
  },
  {
    -- See https://github.com/exiftool/exiftool/discussions/545
    -- We get the raw value from ExifTool by adding the # suffix.
    -- Then convert the value in the cvt routine.  The result is
    -- numeric so we set the numeric flag so that it is handled
    -- properly writing and reading from the DB.
    id    = 'stAEBShotCount',
    tag   = 'AEBShotCount#',
    title = 'AEB Shot Count',
    numeric = true,
    cvt = function (s) return tonumber(tostring(s):match('^%s*(%d+)')) end
  },
  {
    id    = 'stFocusBracketing',
    tag   = 'FocusBracketing',
    title = 'Focus Bracketing',
    cvt = function ( s )
      if s == 'Disable' then
        return 'Off'
      elseif s == 'Enable' then
        return 'On'
      else
        return s
      end
    end
    
  },
  {
    id      = 'stFocusBracketingImageCount',
    tag     = 'FocusBracketingImageCount',
    title   = 'Focus Bracketing Image Count',
    numeric = true
  },
  {
    id    = 'stWBBracketMode',
    tag   = 'WBBracketMode',
    title = 'WB Bracket Mode'
  },
  {
    id    = 'stWBBracketValueAB',
    tag   = 'WBBracketValueAB',
    title = 'WB Bracket Value AB'
  },
  {
    id    = 'stWBBracketValueGM',
    tag   = 'WBBracketValueGM',
    title = 'WB Bracket Value GM'
  },
  {
    id    = 'stContinuousDrive',
    tag   = 'ContinuousDrive',
    title = 'Continuous Drive'
  },
  {
    id    = 'stSelfTimer',
    tag   = 'SelfTimer',
    title = 'Self Timer'
  },
  {
    id      = 'stID',
    title   = 'Sequence ID',
    derived = true
  },
  {
    id      = 'stType',
    title   = 'Sequence Type',
    derived = true
  },
  {
    id      = 'stPosition',
    title   = 'Sequence Position',
    derived = true,
    numeric = true
  },
  {
    id      = 'stSize',
    title   = 'Sequence Size',
    derived = true,
    numeric = true
  },
  {
    id      = 'stStatus',
    title   = 'Sequence Status',
    derived = true
  },
}

local function byTitle( a, b )
  return ( a.title or a.id ) < ( b.title or b.id )
end

table.sort( fields, byTitle )

return fields
