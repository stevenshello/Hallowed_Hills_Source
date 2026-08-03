local function openStandaloneQuestMenu()
    TriggerEvent('hh_quests:client:open')
    TriggerServerEvent('hh_quests:server:requestSnapshot')
end

RegisterCommand('+hh_openquests_menu', function()
    openStandaloneQuestMenu()
end, false)

RegisterCommand('-hh_openquests_menu', function()
end, false)

RegisterKeyMapping('+hh_openquests_menu', 'Open Quests Menu', 'keyboard', 'F7')
