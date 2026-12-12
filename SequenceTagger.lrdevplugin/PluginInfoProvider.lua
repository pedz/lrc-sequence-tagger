local LrView = import 'LrView'
local prefs = import 'LrPrefs'.prefsForPlugin()

if prefs.debug == nil then
  prefs.debug = false
end

return {
  sectionsForTopOfDialog = function(f, _)
    return {
      {
        title = 'Debugging',
        f:checkbox {
          title = 'Enable debug logging',
          bind_to_object = prefs,
          value = LrView.bind 'debug',
        },
      },
    }
  end,
}
