local LrApplication     = import 'LrApplication'
local LrDialogs         = import 'LrDialogs'
local LrFileUtils       = import 'LrFileUtils'
local LrFunctionContext = import 'LrFunctionContext'
local LrPathUtils       = import 'LrPathUtils'
local LrProgressScope   = import 'LrProgressScope'
local LrTasks           = import 'LrTasks'

local JSON      = require 'JSON'
local fields    = require 'SequenceTaggerFields'
local log       = require 'Logger'
local runLogged = require 'RunLogged'

local CHUNK = 200  -- photos per ExifTool run / catalog write

local EXIFTOOL_CANDIDATES = {
  '/opt/homebrew/bin/exiftool',
  '/usr/local/bin/exiftool',
  '/usr/bin/exiftool',
}

local function findExiftool()
  for _, p in ipairs( EXIFTOOL_CANDIDATES ) do
    if LrFileUtils.exists( p ) == 'file' then return p end
  end
  return nil
end

-- POSIX single-quote a string for the shell.
local function q( s )
  return "'" .. ( s:gsub( "'", "'\\''" ) ) .. "'"
end

local function valueToString( v )
  local t = type( v )
  if t == 'string' then return v end
  if t == 'number' or t == 'boolean' then return tostring( v ) end
  if t == 'table' then
    local ok, s = pcall( function() return JSON:encode( v ) end )
    if ok then return s end
  end
  return nil
end

-- Runs ExifTool on one chunk of photos; returns table: path -> record.
local function readChunk( exiftool, photos, tmpDir, stamp )
  local argFile = LrPathUtils.child( tmpDir, 'seq_tag_args_' .. stamp .. '.txt' )
  local outFile = LrPathUtils.child( tmpDir, 'seq_tag_out_' .. stamp .. '.json' )
  local errFile = LrPathUtils.child( tmpDir, 'seq_tag_err_' .. stamp .. '.txt' )

  local lines = {}
  for _, photo in ipairs( photos ) do
    lines[ #lines + 1 ] = photo:getRawMetadata( 'path' )
  end
  LrFileUtils.delete( argFile )
  local fh = io.open( argFile, 'wb' )
  if not fh then return nil, 'Could not write temp file ' .. argFile end
  fh:write( table.concat( lines, '\n' ), '\n' )
  fh:close()

  local tagArgs = {}
  for _, f in ipairs( fields ) do
    if f.tag then
      tagArgs[ #tagArgs + 1 ] = '-' .. f.tag
    end
  end

  local cmd = table.concat( {
    q( exiftool ), '-charset', 'filename=utf8', '-j',
    table.concat( tagArgs, ' ' ),
    '-@', q( argFile ),
    '>', q( outFile ), '2>', q( errFile ),
  }, ' ' )
  log:info( 'Running: ' .. cmd )

  local rc = LrTasks.execute( cmd )
  local json = LrFileUtils.readFile( outFile )
  local err  = LrFileUtils.readFile( errFile )
  LrFileUtils.delete( argFile )
  LrFileUtils.delete( outFile )
  LrFileUtils.delete( errFile )

  if err and #err > 0 then log:warn( 'ExifTool stderr: ' .. err ) end
  if not json or #json == 0 then
    return nil, 'ExifTool returned no output (exit ' .. tostring( rc ) .. ').'
  end

  local ok, decoded = pcall( function() return JSON:decode( json ) end )
  if not ok or type( decoded ) ~= 'table' then
    return nil, 'Could not parse ExifTool JSON: ' .. tostring( decoded )
  end

  local byPath = {}
  for _, rec in ipairs( decoded ) do
    if rec.SourceFile then byPath[ rec.SourceFile ] = rec end
  end
  return byPath
end

local function readExif( context )
  local catalog = LrApplication.activeCatalog()
  local photos = catalog:getTargetPhotos()
  if #photos == 0 then
    LrDialogs.message( 'SequenceTagger', 'No photos selected.', 'info' )
    return
  end

  local exiftool = findExiftool()
  if not exiftool then
    LrDialogs.message( 'SequenceTagger',
      'ExifTool was not found in ' .. table.concat( EXIFTOOL_CANDIDATES, ', ' ) ..
      '. Edit EXIFTOOL_CANDIDATES in ReadExif.lua.', 'critical' )
    return
  end

  local progress = LrProgressScope{
    title = 'Reading EXIF with ExifTool',
    functionContext = context,
  }
  local tmpDir = LrPathUtils.getStandardFilePath( 'temp' )
  local total, done, updated, failed = #photos, 0, 0, 0
  local firstError

  for start = 1, total, CHUNK do
    if progress:isCanceled() then break end

    local chunk = {}
    for i = start, math.min( start + CHUNK - 1, total ) do
      chunk[ #chunk + 1 ] = photos[ i ]
    end

    local byPath, err = readChunk( exiftool, chunk, tmpDir, tostring( os.time() ) .. '_' .. start )
    if not byPath then
      failed = failed + #chunk
      firstError = firstError or err
      log:error( err )
    else
      catalog:withWriteAccessDo( 'Write ExifTool metadata', function()
        for _, photo in ipairs( chunk ) do
          local rec = byPath[ photo:getRawMetadata( 'path' ) ]
          if rec then
            for _, f in ipairs( fields ) do
              if f.tag then
                local key = f.tag:gsub( '#', '' )
                local v = rec[ key ]
                if v ~= nil and f.cvt then
                  v = f.cvt( v )
                end
                photo:setPropertyForPlugin( _PLUGIN, f.id, v ~= nil and valueToString( v ) or nil )
              end
            end
            updated = updated + 1
          else
            failed = failed + 1
          end
        end
                                                            end )
    end

    done = done + #chunk
    progress:setPortionComplete( done, total )
  end

  progress:done()

  local msg = string.format( 'Updated %d of %d photos.', updated, total )
  if failed > 0 then
    msg = msg .. string.format( '\n%d had no ExifTool result (missing file?).', failed )
  end
  if firstError then msg = msg .. '\n' .. firstError end
  LrDialogs.message( 'SequenceTagger', msg, failed > 0 and 'warning' or 'info' )
end

runLogged('ReadExif', readExif)
