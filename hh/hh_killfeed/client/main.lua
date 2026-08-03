local maxEntries = Config.MaxEntries or 8

CreateThread(function()
  Wait(150)
  SendNUIMessage({ action = 'setMax', data = { max = maxEntries } })
end)

RegisterNetEvent('hh_killfeed:add', function(payload)
  SendNUIMessage({ action = 'add', data = payload or {} })
end)