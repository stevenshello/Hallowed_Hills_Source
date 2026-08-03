local QBCore = exports['qb-core']:GetCoreObject()
local firstAlarm = false
local smashing = false
local safeRobbing = false
local safeLooted = false
local safeObject = nil

-- Functions

local function loadParticle()
    if not HasNamedPtfxAssetLoaded('scr_jewelheist') then
        RequestNamedPtfxAsset('scr_jewelheist')
    end
    while not HasNamedPtfxAssetLoaded('scr_jewelheist') do
        Wait(0)
    end
    SetPtfxAssetNextCall('scr_jewelheist')
end

local function loadAnimDict(dict)
    while (not HasAnimDictLoaded(dict)) do
        RequestAnimDict(dict)
        Wait(3)
    end
end

local function validWeapon()
    local ped = PlayerPedId()
    local pedWeapon = GetSelectedPedWeapon(ped)

    for k, _ in pairs(Config.WhitelistedWeapons) do
        if pedWeapon == k then
            return true
        end
    end
    return false
end

local function smashVitrine(k)
    if not firstAlarm then
        TriggerServerEvent('police:server:policeAlert', 'Suspicious Activity')
        firstAlarm = true
    end

    QBCore.Functions.TriggerCallback('qb-jewellery:server:getCops', function(cops)
        if cops >= Config.RequiredCops then
            local animDict = 'missheist_jewel'
            local animName = 'smash_case'
            local ped = PlayerPedId()
            local plyCoords = GetOffsetFromEntityInWorldCoords(ped, 0, 0.6, 0)
            local pedWeapon = GetSelectedPedWeapon(ped)
            if math.random(1, 100) <= 80 and not QBCore.Functions.IsWearingGloves() then
                TriggerServerEvent('evidence:server:CreateFingerDrop', plyCoords)
            elseif math.random(1, 100) <= 5 and QBCore.Functions.IsWearingGloves() then
                TriggerServerEvent('evidence:server:CreateFingerDrop', plyCoords)
                QBCore.Functions.Notify(Lang:t('error.fingerprints'), 'error')
            end
            smashing = true
            QBCore.Functions.Progressbar('smash_vitrine', Lang:t('info.progressbar'), Config.WhitelistedWeapons[pedWeapon]['timeOut'], false, true, {
                disableMovement = true,
                disableCarMovement = true,
                disableMouse = false,
                disableCombat = true,
            }, {}, {}, {}, function() -- Done
                TriggerServerEvent('qb-jewellery:server:vitrineReward', k)
                TriggerServerEvent('qb-jewellery:server:setTimeout')
                TriggerServerEvent('police:server:policeAlert', 'Robbery in progress')
                smashing = false
                TaskPlayAnim(ped, animDict, 'exit', 3.0, 3.0, -1, 2, 0, 0, 0, 0)
            end, function() -- Cancel
                TriggerServerEvent('qb-jewellery:server:setVitrineState', 'isBusy', false, k)
                smashing = false
                TaskPlayAnim(ped, animDict, 'exit', 3.0, 3.0, -1, 2, 0, 0, 0, 0)
            end)
            TriggerServerEvent('qb-jewellery:server:setVitrineState', 'isBusy', true, k)

            CreateThread(function()
                while smashing do
                    loadAnimDict(animDict)
                    TaskPlayAnim(ped, animDict, animName, 3.0, 3.0, -1, 2, 0, 0, 0, 0)
                    Wait(500)
                    TriggerServerEvent('InteractSound_SV:PlayOnSource', 'breaking_vitrine_glass', 0.25)
                    loadParticle()
                    StartParticleFxLoopedAtCoord('scr_jewel_cab_smash', plyCoords.x, plyCoords.y, plyCoords.z, 0.0, 0.0, 0.0, 1.0, false, false, false, false)
                    Wait(2500)
                end
            end)
        else
            QBCore.Functions.Notify(Lang:t('error.minimum_police', { value = Config.RequiredCops }), 'error')
        end
    end)
end

local function robSafe()
    if safeRobbing or safeLooted then
        return
    end

    QBCore.Functions.TriggerCallback('qb-jewellery:server:getCops', function(cops)
        if cops < Config.RequiredCops then
            QBCore.Functions.Notify(Lang:t('error.minimum_police', { value = Config.RequiredCops }), 'error')
            return
        end

        QBCore.Functions.TriggerCallback('qb-jewellery:server:startSafeDrill', function(canStart, reason)
            if not canStart then
                if reason and reason ~= '' then
                    QBCore.Functions.Notify(reason, 'error')
                end
                return
            end

            safeRobbing = true
            QBCore.Functions.Progressbar('crack_jewel_safe', 'Drilling safe (5 minutes)...', Config.Safe.drillTimeMs or 300000, false, true, {
                disableMovement = true,
                disableCarMovement = true,
                disableMouse = false,
                disableCombat = true,
            }, {
                animDict = 'anim@heists@fleeca_bank@drilling',
                anim = 'drill_straight_idle',
                flags = 49,
            }, {
                model = 'hei_prop_heist_drill',
                bone = 57005,
                coords = vector3(0.14, 0.02, -0.02),
                rotation = vector3(-90.0, 0.0, 0.0),
            }, {}, function()
                TriggerServerEvent('qb-jewellery:server:claimSafeReward')
                safeRobbing = false
                ClearPedTasks(PlayerPedId())
            end, function()
                TriggerServerEvent('qb-jewellery:server:cancelSafeDrill')
                safeRobbing = false
                ClearPedTasks(PlayerPedId())
                QBCore.Functions.Notify('Safe drilling cancelled', 'error')
            end)
        end)
    end)
end

local function spawnSafeObject()
    if safeObject and DoesEntityExist(safeObject) then
        return
    end

    local modelName = (Config.Safe and Config.Safe.model) or 'prop_ld_int_safe_01'
    local model = joaat(modelName)
    RequestModel(model)
    local timeout = 0
    while not HasModelLoaded(model) and timeout < 200 do
        Wait(50)
        timeout = timeout + 1
    end

    if not HasModelLoaded(model) then
        print(('[qb-jewellery] Failed to load safe model: %s'):format(modelName))
        return
    end

    local coords = Config.Safe.coords
    local zOffset = (Config.Safe and Config.Safe.zOffset) or 0.0
    safeObject = CreateObject(model, coords.x, coords.y, coords.z + zOffset, false, false, false)
    SetEntityHeading(safeObject, Config.Safe.heading or 0.0)
    FreezeEntityPosition(safeObject, true)
    SetEntityInvincible(safeObject, true)
    SetEntityAsMissionEntity(safeObject, true, true)
    SetModelAsNoLongerNeeded(model)
end

local function getSafeInteractionCoords()
    if safeObject and DoesEntityExist(safeObject) then
        return GetEntityCoords(safeObject)
    end
    return Config.Safe.coords
end

local function DrawText3D(x, y, z, text)
    local onScreen, _x, _y = World3dToScreen2d(x, y, z)
    if not onScreen then return end
    SetTextScale(0.35, 0.35)
    SetTextFont(4)
    SetTextProportional(1)
    SetTextColour(255, 255, 255, 215)
    SetTextCentre(true)
    SetTextDropshadow(0, 0, 0, 0, 55)
    SetTextOutline()
    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(text)
    EndTextCommandDisplayText(_x, _y)
end

-- Events

RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
    QBCore.Functions.TriggerCallback('qb-jewellery:server:getVitrineState', function(result)
        Config.Locations = result
    end)
end)

RegisterNetEvent('qb-jewellery:client:setVitrineState', function(stateType, state, k)
    Config.Locations[k][stateType] = state
end)

RegisterNetEvent('qb-jewellery:client:setSafeLootedState', function(state)
    safeLooted = state and true or false
end)

-- Threads

CreateThread(function()
    local Dealer = AddBlipForCoord(Config.JewelleryLocation['coords']['x'], Config.JewelleryLocation['coords']['y'], Config.JewelleryLocation['coords']['z'])
    SetBlipSprite(Dealer, 617)
    SetBlipDisplay(Dealer, 4)
    SetBlipScale(Dealer, 0.7)
    SetBlipAsShortRange(Dealer, true)
    SetBlipColour(Dealer, 3)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName('Vangelico Jewelry')
    EndTextCommandSetBlipName(Dealer)
end)

CreateThread(function()
    Wait(500)
    spawnSafeObject()
end)

CreateThread(function()
    while true do
        local waitMs = 500
        local playerPed = PlayerPedId()
        local playerCoords = GetEntityCoords(playerPed)
        local safeCoords = getSafeInteractionCoords()
        local distance = #(playerCoords - safeCoords)

        if distance <= 2.0 then
            waitMs = 0
            local promptText = '[E] Drill Safe'
            if safeRobbing then
                promptText = 'Drilling safe...'
            elseif safeLooted then
                promptText = 'Safe is empty'
            end

            DrawText3D(safeCoords.x, safeCoords.y, safeCoords.z + 0.45, promptText)

            if not safeRobbing and not safeLooted and IsControlJustPressed(0, 38) then
                robSafe()
            end
        end

        Wait(waitMs)
    end
end)

local listen = false
local function Listen4Control(case)
    listen = true
    CreateThread(function()
        while listen do
            if IsControlJustPressed(0, 38) then
                listen = false
                if not Config.Locations[case]['isBusy'] and not Config.Locations[case]['isOpened'] then
                    exports['qb-core']:KeyPressed()
                    if validWeapon() then
                        smashVitrine(case)
                    else
                        QBCore.Functions.Notify(Lang:t('error.wrong_weapon'), 'error')
                    end
                else
                    exports['qb-core']:DrawText(Lang:t('general.drawtextui_broken'), 'left')
                end
            end
            Wait(1)
        end
    end)
end

CreateThread(function()
    if Config.UseTarget then
        for k, v in pairs(Config.Locations) do
            exports['qb-target']:AddBoxZone('jewelstore' .. k, v.coords, 1, 1, {
                name = 'jewelstore' .. k,
                heading = 40,
                minZ = v.coords.z - 1,
                maxZ = v.coords.z + 1,
                debugPoly = false
            }, {
                options = {
                    {
                        type = 'client',
                        icon = 'fa fa-hand',
                        label = Lang:t('general.target_label'),
                        action = function()
                            if validWeapon() then
                                smashVitrine(k)
                            else
                                QBCore.Functions.Notify(Lang:t('error.wrong_weapon'), 'error')
                            end
                        end,
                        canInteract = function()
                            if v['isOpened'] or v['isBusy'] then
                                return false
                            end
                            return true
                        end,
                    }
                },
                distance = 1.5
            })
        end

    else
        for k, v in pairs(Config.Locations) do
            local boxZone = BoxZone:Create(v.coords, 1, 1, {
                name = 'jewelstore' .. k,
                heading = 40,
                minZ = v.coords.z - 1,
                maxZ = v.coords.z + 1,
                debugPoly = false
            })
            boxZone:onPlayerInOut(function(isPointInside)
                if isPointInside then
                    Listen4Control(k)
                    exports['qb-core']:DrawText(Lang:t('general.drawtextui_grab'), 'left')
                else
                    listen = false
                    exports['qb-core']:HideText()
                end
            end)
        end

    end
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end
    if safeObject and DoesEntityExist(safeObject) then
        DeleteObject(safeObject)
        safeObject = nil
    end
end)
