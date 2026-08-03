local QBCore = exports['qb-core']:GetCoreObject()
local open = false
local mode = 'gate'
local DEBUG = GetConvarInt('hh_charflow_debug', 0) == 1

local function dprint(message, ...)
    if not DEBUG then return end
    local ok, formatted = pcall(string.format, message, ...)
    TriggerServerEvent('hh_charflow_preview:server:debug', ok and formatted or message)
end

local function setPreview(state, nextMode)
    open = state
    mode = nextMode or mode or 'gate'
    dprint('setPreview state=%s mode=%s', tostring(state), tostring(mode))

    SetNuiFocus(state, state)
    SendNUIMessage({
        action = 'toggle',
        show = state,
        mode = mode,
    })
end

local function pushCharacters()
    QBCore.Functions.TriggerCallback('qb-multicharacter:server:setupCharacters', function(result)
        dprint('pushCharacters count=%s', tostring(type(result) == 'table' and #result or 0))
        SendNUIMessage({
            action = 'setupCharacters',
            characters = result or {}
        })
    end)
end

local function openGate()
    dprint('openGate called')
    setPreview(true, 'gate')
    return true
end

local function openCharacterMenu(payload)
    payload = payload or {}
    dprint('openCharacterMenu nChar=%s', tostring(payload.nChar))
    setPreview(true, 'characters')
    SendNUIMessage({
        action = 'ui',
        customNationality = payload.customNationality,
        nChar = payload.nChar,
        enableDeleteButton = payload.enableDeleteButton,
        translations = payload.translations,
        countries = payload.countries,
    })
    pushCharacters()
    return true
end

exports('OpenGate', openGate)
exports('OpenCharacterMenu', openCharacterMenu)

RegisterNetEvent('hh_charflow_preview:client:openGate', function()
    dprint('event openGate received')
    openGate()
end)

RegisterNetEvent('hh_charflow_preview:client:openCharacterMenu', function(payload)
    dprint('event openCharacterMenu received')
    openCharacterMenu(payload)
end)

RegisterNetEvent('hh_charflow_preview:client:closeUi', function()
    dprint('event closeUi received')
    setPreview(false, mode)
end)

RegisterNUICallback('acceptGate', function(_, cb)
    dprint('NUI callback acceptGate received')
    setPreview(false, mode)
    TriggerEvent('hh_charflow_preview:client:acceptedGate')
    cb('ok')
end)

RegisterNUICallback('setupCharacters', function(_, cb)
    dprint('NUI callback setupCharacters received')
    pushCharacters()
    cb('ok')
end)

RegisterNUICallback('selectCharacter', function(data, cb)
    dprint('NUI callback selectCharacter received')
    if data and data.cData then
        setPreview(false, mode)
        TriggerServerEvent('qb-multicharacter:server:loadUserData', data.cData)
    end
    cb('ok')
end)

RegisterNUICallback('createNewCharacter', function(data, cb)
    dprint('NUI callback createNewCharacter received')
    local cData = data or {}

    if type(cData.gender) == 'string' then
        local g = string.lower(cData.gender)
        if g == 'male' then
            cData.gender = 0
        elseif g == 'female' then
            cData.gender = 1
        end
    end

    if cData.nationality == nil or cData.nationality == '' then
        cData.nationality = 'American'
    end

    setPreview(false, mode)
    TriggerServerEvent('qb-multicharacter:server:createCharacter', cData)
    cb('ok')
end)

RegisterNUICallback('removeCharacter', function(data, cb)
    dprint('NUI callback removeCharacter received')
    if data and data.citizenid then
        TriggerServerEvent('qb-multicharacter:server:deleteCharacter', data.citizenid)
    end
    Wait(250)
    pushCharacters()
    cb('ok')
end)

RegisterNUICallback('disconnectButton', function(_, cb)
    dprint('NUI callback disconnectButton received')
    setPreview(false, mode)
    TriggerServerEvent('qb-multicharacter:server:disconnect')
    cb('ok')
end)

RegisterNUICallback('close', function(_, cb)
    dprint('NUI callback close received mode=%s', tostring(mode))
    if mode == 'gate' then
        cb('blocked')
        return
    end
    setPreview(false, mode)
    cb('ok')
end)

RegisterNUICallback('loaded', function(_, cb)
    dprint('NUI callback loaded received')
    cb('ok')
end)

AddEventHandler('onClientResourceStart', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end
    dprint('resource started (debug=%s)', tostring(DEBUG))
end)
