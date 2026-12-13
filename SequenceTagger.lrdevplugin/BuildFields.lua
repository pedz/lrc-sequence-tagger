local LrFunctionContext = import 'LrFunctionContext'
local LrDialogs         = import 'LrDialogs'
local LrApplication     = import 'LrApplication'

local fields    = require 'SequenceTaggerFields'
local log       = require 'Logger'
local runLogged = require 'RunLogged'

local function getAllPhotos(catalog)
  local photos = {}

  for _, source in ipairs( catalog:getActiveSources() ) do

    local kind
    if type( source ) == 'table' and type( source.type ) == 'function' then
      kind = source:type()
    else
      LrDialogs.message( 'SequenceTagger',
                         'Please select folders or collections as the sources.',
                         'info' )
      return nil
    end
    
    if kind == 'LrFolder' then
      for _, p in ipairs( source:getPhotos( false ) ) do photos[ #photos + 1 ] = p end
    elseif kind == 'LrCollection' or kind == 'LrPublishedCollection' then
      for _, p in ipairs( source:getPhotos() ) do photos[ #photos + 1 ] = p end
    else
      LrDialogs.message( 'SequenceTagger', 'Unknow source: ' .. kind, 'info' )
      return nil
    end
  end
  if #photos == 0 then
    LrDialogs.message( 'SequenceTagger', 'No photos selected.', 'info' )
    return nil
  else
    LrDialogs.message( 'SequenceTagger', tostring( #photos ) .. ' photos selected', 'info' )
    return photos
  end
end

-- An photo's "ID" is created here taking the camera's serial number
-- and the SubSecDateTimeOriginal timestamp.  On my R5m2, that
-- timestamp looks like this "2026/12/10 12:14:15.12-06:00.  The
-- timezone is stripped off and the '/', ':', and ' ' characters are
-- removed and the last four digits of the serial number prepended
-- separated by a _.  Thus something like "1234_2026121012141512".
-- The beauty of this is that this one field can now be used to sort
-- the photos to cleanly separate sequences shot by multiple different
-- cameras at the same time.
local function makeID( serial, timestamp )
  local no_tz = timestamp:gsub("[%+%-Z].*$", "")
  local digits = no_tz:gsub("%D", "")
  local id = serial:sub(-4) .. '_' .. digits

  return id
end

local function addGroup( groups, id, pos )

  groups[id] = {
    max = pos,
    cnt = 1
  }

  return groups
end

local function incGroup( groups, id, pos )
  if groups[id] then
    groups[id].cnt = groups[id].cnt + 1
    if groups[id].max < pos then
      groups[id].max = pos
    end
  else
    log:error('BuildFields group ' .. id .. ' not found!')
  end

  return groups
end

local function updateSequenceType( sortedPhotos, recs )
  local updated = 0
  local lastPos = 1
  local currentID = -1
  local groups = { }

  -- Fields to process:
  --   stID - done
  --   stType - done
  --   stPosition - done
  --   stSize - done except for Continuous
  --   stStatus
  
  log:info('BuildFields pass1 start')
  for _, photo in ipairs( sortedPhotos ) do
    local rec = recs[photo]
    local pos = rec.stBurstShotNumber
    local message = "Pass 1 " .. rec.photoID .. " pos=" .. tostring(pos)

    if currentID == -1 then
      currentID = rec.photoID
    end

    -- New group?
    if pos == 1 or pos < lastPos then
      groups = addGroup( groups, rec.photoID, pos )
      currentID = rec.photoID
      message = message .. ' add group'
    else
      groups = incGroup( groups, currentID, pos )
      message = message .. ' inc group'
    end

    rec.stPosition = pos
    if rec.stBracketMode == 'AEB' then
      rec.stType = 'Auto Exp Brk'
      rec.stSize = rec.stAEBShotCount
      rec.stID = currentID
    elseif rec.stFocusBracketing == 'On' or  rec.stFocusBracketing == 'Enable' then
      rec.stType = 'Focus Bracket'
      rec.stSize = rec.stFocusBracketingImageCount
      rec.stID = currentID
    elseif rec.stContinuousDrive == 'Single' then
      -- no SequenceID for Single Photos
      rec.stType = rec.stContinuousDrive
      -- special case for bug in R5m2. 10 s, Custom files have
      -- Continyous Drive set to Single. pos is correct.  I'm going to
      -- set stType to the value of Self Timer (10 s, Custom) in my
      -- case and set stID.
      if rec.stSelfTimer == '10 s, Custom' then
        rec.stType = rec.stSelfTimer
        rec.stID = currentID
      end
    else                        -- Continuous, (L, H, ...)
      rec.stType = rec.stContinuousDrive
      rec.stID = currentID
    end

    message = message .. ' "' .. rec.stType .. '"'
    log:info(message)

    lastPos = pos
    updated = updated + 1
  end
  log:info('BuildFields pass1 done.')

  log:info('BuildFields pass2 start.')
  for _, photo in ipairs( sortedPhotos ) do
    local rec = recs[photo]
    local message = "Pass 2 " .. rec.photoID

    if rec.stID then
      -- Each photo should be in a valid group by now based upon its stID.
      local group = groups[rec.stID]

      message = message .. ' "' .. rec.stType .. '"'
      if (rec.stType:sub(1, 4) == 'Cont') or (rec.stType:sub(1, 7) == '10 s, C') then
        message = message .. ' Cont'
        -- For continous bursts, the size is the max that we found.
        rec.stSize = group.max
        -- For continuous bursts, mark status as complete if there are
        -- no holes.
        if group.max == group.cnt then
          rec.stStatus = 'Complete'
        else
          rec.stStatus = 'Short'
        end
        message = message .. ' Cont size=' .. tostring( rec.stSize ) .. ' "' .. rec.stStatus .. '"'
      else
        -- For focus brackets and AEB, mark status as complete if the
        -- number of shots matches what is expected.
        if rec.stSize == group.cnt then
          rec.stStatus = 'Complete'
        else
          rec.stStatus = 'Short'
        end
        message = message .. ' non-cont "' .. rec.stStatus .. '"'
      end
    elseif rec.stType == 'Single' then
      rec.stSize = 1
      rec.stStatus = 'Complete'
      message = message .. ' Single"'
    else
      message = message .. ' ERROR!"'
    end
    log:info(message)
  end
  log:info('BuildFields pass2 done.')
  
  return updated, recs
end

-- Takes a table with 1, 2, 3, ... as keys and an LrPhoto as the value
-- and returns a table with the LrPhoto as the key and a rec as the
-- value.  See below for contents of rec.
local function getPluginProperties( catalog, photos )
  local fieldIds = {}
  for _, f in ipairs( fields ) do
    fieldIds[ #fieldIds + 1 ] = f.id
  end

  -- recs is a table with an LrPhoto as the key and a rec as the
  -- value.  The rec itself is a table with a field id from
  -- SequenceTaggeFields as the key and the value those retrieved via
  -- ReadExif or those already computed by this routine.
  local recs = catalog:batchGetPropertyForPlugin( photos, _PLUGIN, fieldIds )

  -- meta is a table with an LrPhoto as the key and the camera's
  -- serial number as the value.
  local meta = catalog:batchGetFormattedMetadata(photos, { 'cameraSerialNumber' })

  -- We compute and add the photo's ID to the matching rec and at the
  -- same time we convert the fields which are suppose to be numeric
  -- to numbers.
  for photo, rec in pairs( recs ) do

    -- Compute the photo's unique id.  This will possibly become the
    -- sequence's ID (stID)
    local serial = meta[photo].cameraSerialNumber or ''
    local t = rec.stSubSecDateTimeOriginal
    if t and t ~= "" then
      rec.photoID = makeID( serial, t )
    end

    -- Find the fields which are numeric and convert them from strings
    -- to numbers
    for _, field in ipairs( fields ) do
      local id = field.id
      if field.numeric then
        rec[id] = tonumber( rec[id] )
      end
    end
  end
  return recs
end

-- a and b are recs from catalog:batchGetPropertyForPlugin with the
-- photoID already computed.
local function sortTwoPhotos( a, b )
  if a.photoID ~= b.photoID then
    return a.photoID < b.photoID
  end
end

-- Takes a table as described by getPluginProperties and returns a
-- table with sequencial numeric keys and an LrPhoto as the value with
-- the photos sorted via sortTwoPhotos
local function sortPhotos(recs)
  local photos = {}

  for photo, rec in pairs(recs) do
    if rec.photoID and rec.stBurstShotNumber then
      photos[#photos + 1] = photo
    end
  end

  table.sort(photos, function(a, b) return sortTwoPhotos(recs[a], recs[b]) end)
  return photos
end

-- Takes the table of recs as input and writes the new derived fields
-- out to the DB converting the numeric fields to strings as required.
local function writeDerivedProperties( recs )
  for photo, rec in pairs( recs ) do
    for _, field in ipairs( fields ) do
      local id = field.id
      if field.derived then
        local v = rec[id]
        if field.numeric then
          v = v ~= nil and tostring( v ) or nil
        end
        if v == 'nil' then      -- to fix a previous bug
          v = nil
        end
        if v ~= nil and field.cvt then
          v = field.cvt( v )
        end
        photo:setPropertyForPlugin( _PLUGIN, id, v )
      end
    end
  end
end

local function buildFields( context )
  local catalog = LrApplication.activeCatalog()

  -- Find the photos that need to be processed
  local photos = getAllPhotos( catalog )

  if not photos then
    return
  end

  local recs = getPluginProperties( catalog, photos )
  local sortedPhotos = sortPhotos( recs )

  local updated, recs = updateSequenceType( sortedPhotos, recs )
  LrDialogs.message( 'SequenceTagger', tostring( updated ) .. ' photos updated', 'info' )

  local function writeAll()
    writeDerivedProperties( recs )
  end

  -- Write the derived properties back out to the DB
  catalog:withWriteAccessDo( 'Write ExifTool metadata', writeAll )
end

runLogged('BuildFields', buildFields)
