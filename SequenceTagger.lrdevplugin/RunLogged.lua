local LrFunctionContext = import 'LrFunctionContext'
local log = require 'Logger'

local function runLogged(name, work)
  local function onFinish(success, message)
    if success then
      log:info(name .. ' finished')
    else
      log:error(name .. ' failed: ' .. tostring(message))
    end
  end

  local function main(context)
    context:addCleanupHandler(onFinish)
    log:info(name .. ' started')
    work(context)
  end

  LrFunctionContext.postAsyncTaskWithContext(name, main)
end

return runLogged
