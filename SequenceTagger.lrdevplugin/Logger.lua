local LrLogger = import 'LrLogger'
local prefs = import 'LrPrefs'.prefsForPlugin()

local log = LrLogger( 'SequenceTagger' )
log:enable( 'logfile' )  -- ~/Library/Logs/Adobe/Lightroom/LrClassicLogs/SequenceTagger

local gated = { trace = true, debug = true, info = true,
                warn = false, error = false, fatal = false }
local M = {}

for level, needsDebug in pairs( gated ) do
  for _, name in ipairs{ level, level .. 'f' } do
    M[name] = function( _, ... )
      if prefs.debug or not needsDebug then
        log[name]( log, ... )
      end
    end
  end
end

return M
