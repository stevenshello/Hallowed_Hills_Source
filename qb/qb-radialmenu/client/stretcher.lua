local isAttached = false
local stretcherObject = nil
local stretcherNetId = nil
local isLayingOnBed = false
local detachKeys = { 157, 158, 160, 164, 165, 73, 36 }

-- Functions

local function getStretcherModel()
    return (Config.Stretcher and Config.Stretcher.Model) or 'hh_stretcher'
end

local function getStretcherModelHash()
    return GetHashKey(getStretcherModel())
end

local function getStretcherVehicles()
    return (Config.Stretcher and Config.Stretcher.AllowedVehicles) or { 'ambulance' }
end

local function getStretcherVehicleSearchDistance()
    return (Config.Stretcher and Config.Stretcher.VehicleSearchDistance) or 7.5
end

local function getStretcherSearchDistance()
    return (Config.Stretcher and Config.Stretcher.StretcherSearchDistance) or 10.0
end

local function entityNetId(entity)
    if entity and entity ~= 0 and DoesEntityExist(entity) then
        local netId = NetworkGetNetworkIdFromEntity(entity)
        if netId and netId ~= 0 then return netId end
    end
    return nil
end

local function objectFromNetId(netId)
    if type(netId) ~= 'number' then return 0 end
    if NetworkDoesNetworkIdExist(netId) then
        local obj = NetToObj(netId)
        if DoesEntityExist(obj) then return obj end
    end
    return 0
end

local function setCurrentStretcher(object)
    if object and object ~= 0 and DoesEntityExist(object) then
        stretcherObject = object
        stretcherNetId = entityNetId(object)
    end
end

local function clearCurrentStretcher()
    stretcherObject = nil
    stretcherNetId = nil
end

local function requestControl(entity)
    if not entity or entity == 0 or not DoesEntityExist(entity) then return false end
    NetworkRequestControlOfEntity(entity)
    local timeout = GetGameTimer() + 1000
    while not NetworkHasControlOfEntity(entity) and GetGameTimer() < timeout do
        NetworkRequestControlOfEntity(entity)
        Wait(0)
    end
    return NetworkHasControlOfEntity(entity)
end

local function DrawText3Ds(x, y, z, text)
    SetTextScale(0.35, 0.35)
    SetTextFont(4)
    SetTextProportional(1)
    SetTextColour(255, 255, 255, 215)
    BeginTextCommandDisplayText('STRING')
    SetTextCentre(true)
    AddTextComponentSubstringPlayerName(text)
    SetDrawOrigin(x, y, z, 0)
    EndTextCommandDisplayText(0.0, 0.0)
    local factor = (string.len(text)) / 370
    DrawRect(0.0, 0.0 + 0.0125, 0.017 + factor, 0.03, 0, 0, 0, 75)
    ClearDrawOrigin()
end

local function checkForVehicles()
    local PlayerPed = PlayerPedId()
    local PlayerPos = GetEntityCoords(PlayerPed)
    local veh = 0
    for _, v in pairs(getStretcherVehicles()) do
        veh = GetClosestVehicle(PlayerPos.x, PlayerPos.y, PlayerPos.z, getStretcherVehicleSearchDistance(), GetHashKey(v), 70)
        if veh ~= 0 then
            break
        end
    end
    return veh
end

local function setClosestStretcher()
    local ped = PlayerPedId()
    local coords = GetEntityCoords(ped)
    local object = GetClosestObjectOfType(coords.x, coords.y, coords.z, getStretcherSearchDistance(), getStretcherModelHash(), false, false, false)
    if object ~= 0 then
        setCurrentStretcher(object)
    end
end

local function loadAnim(dict)
    RequestAnimDict(dict)
    while not HasAnimDictLoaded(dict) do
        Wait(0)
    end
end

local function GetClosestPlayer()
    local closestPlayers = QBCore.Functions.GetPlayersFromCoords()
    local closestDistance = -1
    local closestPlayer = -1
    local coords = GetEntityCoords(PlayerPedId())
    local player = PlayerId()
    for i = 1, #closestPlayers, 1 do
        if closestPlayers[i] ~= player then
            local pos = GetEntityCoords(GetPlayerPed(closestPlayers[i]))
            local distance = #(pos - coords)
            if closestDistance == -1 or closestDistance > distance then
                closestPlayer = closestPlayers[i]
                closestDistance = distance
            end
        end
    end
    return closestPlayer, closestDistance
end

local function LayOnStretcher()
    local inBedDicts = 'anim@gangops@morgue@table@'
    local inBedAnims = 'ko_front'
    local ped = PlayerPedId()
    local coords = GetEntityCoords(ped)
    local player, distance = GetClosestPlayer()
    if player == -1 then
        loadAnim(inBedDicts)
        if stretcherObject and #(coords - GetEntityCoords(stretcherObject)) <= 3.0 then
            TaskPlayAnim(PlayerPedId(), inBedDicts, inBedAnims, 8.0, 8.0, -1, 69, 1, false, false, false)
            AttachEntityToEntity(ped, stretcherObject, 0, 0, 0.0, 1.0, 0.0, 0.0, 180.0, 0.0, false, false, false, false, 2)
            isLayingOnBed = true
        end
    else
        if distance < 2.0 then
            TriggerServerEvent('qb-radialmenu:Stretcher:BusyCheck', GetPlayerServerId(player), 'lay')
        else
            loadAnim(inBedDicts)
            if stretcherObject and #(coords - GetEntityCoords(stretcherObject)) <= 3.0 then
                TaskPlayAnim(PlayerPedId(), inBedDicts, inBedAnims, 8.0, 8.0, -1, 69, 1, false, false, false)
                AttachEntityToEntity(ped, stretcherObject, 0, 0, 0.0, 1.6, 0.0, 0.0, 360.0, 0.0, false, false, false, false, 2)
                isLayingOnBed = true
            end
        end
    end
end

local function getOffStretcher()
    if not stretcherObject then return end
    local ped = PlayerPedId()
    local coords = GetOffsetFromEntityInWorldCoords(stretcherObject, 0.85, 0.0, 0)
    ClearPedTasks(ped)
    DetachEntity(ped, false, true)
    SetEntityCoords(ped, coords.x, coords.y, coords.z)
    isLayingOnBed = false
end

local function attachToStretcher()
    local ped = PlayerPedId()
    local closestPlayer, distance = GetClosestPlayer()
    if stretcherObject then
        if closestPlayer == -1 then
            requestControl(stretcherObject)
            loadAnim('anim@heists@box_carry@')
            TaskPlayAnim(ped, 'anim@heists@box_carry@', 'idle', 8.0, 8.0, -1, 50, 0, false, false, false)
            SetTimeout(150, function()
                AttachEntityToEntity(stretcherObject, ped, GetPedBoneIndex(ped, 28422), 0.0, -1.0, -0.50, 195.0, 180.0, 180.0, 90.0, false, false, true, false, 2)
            end)
            FreezeEntityPosition(stretcherObject, false)
        else
            if distance < 2.0 then
                TriggerServerEvent('qb-radialmenu:Stretcher:BusyCheck', GetPlayerServerId(closestPlayer), 'attach')
            else
                requestControl(stretcherObject)
                loadAnim('anim@heists@box_carry@')
                TaskPlayAnim(ped, 'anim@heists@box_carry@', 'idle', 8.0, 8.0, -1, 50, 0, false, false, false)
                SetTimeout(150, function()
                    AttachEntityToEntity(stretcherObject, ped, GetPedBoneIndex(ped, 28422), 0.0, -1.0, -1.0, 195.0, 180.0, 180.0, 90.0, false, false, true, false, 2)
                end)
                FreezeEntityPosition(stretcherObject, false)
            end
        end
    end
end

local function detachStretcher()
    if stretcherObject then
        DetachEntity(stretcherObject, false, true)
    end
    ClearPedTasksImmediately(PlayerPedId())
    isAttached = false
end

-- Events

RegisterNetEvent('qb-radialmenu:client:TakeStretcher', function()
    local vehicle = checkForVehicles()
    if vehicle ~= 0 then
        local modelHash = getStretcherModelHash()
        RequestModel(modelHash)
        local timeout = GetGameTimer() + 5000
        while not HasModelLoaded(modelHash) and GetGameTimer() < timeout do
            Wait(0)
        end
        if not HasModelLoaded(modelHash) then
            QBCore.Functions.Notify(('Stretcher model %s could not be loaded'):format(getStretcherModel()), 'error')
            return
        end
        local pedCoords = GetEntityCoords(PlayerPedId())
        local obj = CreateObject(modelHash, pedCoords.x, pedCoords.y, pedCoords.z, true, true, false)
        if obj ~= 0 then
            NetworkRegisterEntityAsNetworked(obj)
            local netId = entityNetId(obj)
            if netId then
                SetNetworkIdCanMigrate(netId, true)
                SetNetworkIdExistsOnAllMachines(netId, true)
            end
            SetEntityRotation(obj, 0.0, 0.0, GetEntityHeading(vehicle), false, false)
            FreezeEntityPosition(obj, true)
            PlaceObjectOnGroundProperly(obj)
            setCurrentStretcher(obj)
            SetTimeout(200, function()
                attachToStretcher()
                isAttached = true
            end)
        else
            QBCore.Functions.Notify(Lang:t('error.obj_not_found'), 'error')
        end
        SetModelAsNoLongerNeeded(modelHash)
    else
        QBCore.Functions.Notify(Lang:t('error.not_near_ambulance'), 'error')
    end
end)

RegisterNetEvent('qb-radialmenu:client:RemoveStretcher', function()
    local ped = PlayerPedId()
    local coords = GetOffsetFromEntityInWorldCoords(ped, 0, 1.5, 0)
    if stretcherObject then
        local bCoords = GetEntityCoords(stretcherObject)
        if #(coords - bCoords) < 3.0 then
            if DoesEntityExist(stretcherObject) then
                local netId = stretcherNetId or entityNetId(stretcherObject)
                requestControl(stretcherObject)
                DeleteEntity(stretcherObject)
                ClearPedTasks(ped)
                DetachEntity(ped, false, true)
                TriggerServerEvent('qb-radialmenu:server:RemoveStretcher', coords, netId)
                isAttached = false
                clearCurrentStretcher()
                isLayingOnBed = false
            end
        else
            QBCore.Functions.Notify(Lang:t('error.far_away'), 'error')
        end
    end
end)

RegisterNetEvent('qb-radialmenu:client:RemoveStretcherFromArea', function(playerPos, removedStretcherNetId)
    local ped = PlayerPedId()
    local pos = GetEntityCoords(ped)
    if pos ~= playerPos then
        if stretcherObject then
            local currentNetId = stretcherNetId or entityNetId(stretcherObject)
            if currentNetId and removedStretcherNetId and currentNetId == removedStretcherNetId then
                if #(pos - playerPos) < 10 then
                    if IsEntityPlayingAnim(ped, 'anim@heists@box_carry@', 'idle', false) then
                        detachStretcher()
                    end
                    if IsEntityPlayingAnim(ped, 'anim@gangops@morgue@table@', 'ko_front', false) then
                        local coords = GetOffsetFromEntityInWorldCoords(ped, 0.85, 0.0, 0)
                        ClearPedTasks(ped)
                        DetachEntity(ped, false, true)
                        SetEntityCoords(ped, coords.x, coords.y, coords.z)
                        isLayingOnBed = false
                    end
                    clearCurrentStretcher()
                end
            end
        else
            local obj = objectFromNetId(removedStretcherNetId)
            if obj ~= 0 and #(pos - playerPos) < 10 then
                if requestControl(obj) then DeleteEntity(obj) end
            end
        end
    end
end)

RegisterNetEvent('qb-radialmenu:Stretcher:client:BusyCheck', function(otherId, type)
    local ped = PlayerPedId()
    if type == 'lay' then
        loadAnim('anim@gangops@morgue@table@')
        if IsEntityPlayingAnim(ped, 'anim@gangops@morgue@table@', 'ko_front', 3) then
            TriggerServerEvent('qb-radialmenu:server:BusyResult', true, otherId, type)
        else
            TriggerServerEvent('qb-radialmenu:server:BusyResult', false, otherId, type)
        end
    else
        loadAnim('anim@heists@box_carry@')
        if IsEntityPlayingAnim(ped, 'anim@heists@box_carry@', 'idle', 3) then
            TriggerServerEvent('qb-radialmenu:server:BusyResult', true, otherId, type)
        else
            TriggerServerEvent('qb-radialmenu:server:BusyResult', false, otherId, type)
        end
    end
end)

RegisterNetEvent('qb-radialmenu:client:Result', function(isBusy, type)
    local ped = PlayerPedId()
    local inBedDicts = 'anim@gangops@morgue@table@'
    local inBedAnims = 'ko_front'
    if not stretcherObject then return end
    if type == 'lay' then
        if not isBusy then
            requestControl(stretcherObject)
            loadAnim(inBedDicts)
            TaskPlayAnim(ped, inBedDicts, inBedAnims, 8.0, 8.0, -1, 69, 1, false, false, false)
            AttachEntityToEntity(ped, stretcherObject, 0, 0, 0.0, 1.6, 0.0, 0.0, 360.0, 0.0, false, false, false, false, 2)
            isLayingOnBed = true
        else
            QBCore.Functions.Notify(Lang:t('error.stretcher_in_use'), 'error')
            isLayingOnBed = false
        end
    else
        if not isBusy then
            requestControl(stretcherObject)
            loadAnim('anim@heists@box_carry@')
            TaskPlayAnim(ped, 'anim@heists@box_carry@', 'idle', 8.0, 8.0, -1, 50, 0, false, false, false)
            SetTimeout(150, function()
                AttachEntityToEntity(stretcherObject, ped, GetPedBoneIndex(ped, 28422), 0.0, -1.0, -1.0, 195.0, 180.0, 180.0, 90.0, false, false, true, false, 2)
            end)
            FreezeEntityPosition(stretcherObject, false)
            isAttached = true
        else
            QBCore.Functions.Notify(Lang:t('error.stretcher_in_use'), 'error')
            isAttached = false
        end
    end
end)

AddEventHandler('onResourceStop', function(resource)
    if resource == GetCurrentResourceName() then
        if stretcherObject then
            detachStretcher()
            if requestControl(stretcherObject) then
                DeleteObject(stretcherObject)
            end
            ClearPedTasksImmediately(PlayerPedId())
        end
    end
end)

-- Threads

CreateThread(function()
    while true do
        setClosestStretcher()
        Wait(1000)
    end
end)

CreateThread(function()
    while true do
        local sleep = 1000
        local ped = PlayerPedId()
        local pos = GetEntityCoords(ped)
        if stretcherObject then
            local offsetCoords = GetOffsetFromEntityInWorldCoords(stretcherObject, 0, 0.85, 0)
            local distance = #(pos - offsetCoords)
            if distance <= 1.0 then
                if not isAttached then
                    sleep = 0
                    DrawText3Ds(offsetCoords.x, offsetCoords.y, offsetCoords.z, Lang:t('general.push_stretcher_button'))
                    if IsControlJustPressed(0, 51) then
                        attachToStretcher()
                        isAttached = true
                        sleep = 100
                    end
                    if IsControlJustPressed(0, 74) then
                        FreezeEntityPosition(stretcherObject, true)
                        sleep = 100
                    end
                else
                    sleep = 0
                    DrawText3Ds(offsetCoords.x, offsetCoords.y, offsetCoords.z, Lang:t('general.stop_pushing_stretcher_button'))
                    if IsControlJustPressed(0, 51) then
                        detachStretcher()
                        isAttached = false
                        sleep = 100
                    end
                end

                if not isLayingOnBed then
                    if not isAttached then
                        sleep = 0
                        DrawText3Ds(offsetCoords.x, offsetCoords.y, offsetCoords.z + 0.2, Lang:t('general.lay_stretcher_button'))
                        if IsControlJustPressed(0, 47) or IsDisabledControlJustPressed(0, 47) then
                            LayOnStretcher()
                            sleep = 100
                        end
                    end
                end
            elseif distance <= 2 then
                if not isLayingOnBed then
                    sleep = 0
                    DrawText3Ds(offsetCoords.x, offsetCoords.y, offsetCoords.z, Lang:t('general.push_position_drawtext'))
                else
                    if not isAttached then
                        sleep = 0
                        DrawText3Ds(offsetCoords.x, offsetCoords.y, offsetCoords.z + 0.2, Lang:t('general.get_off_stretcher_button'))
                        if IsControlJustPressed(0, 47) or IsDisabledControlJustPressed(0, 47) then
                            getOffStretcher()
                            sleep = 100
                        end
                    end
                end
            end
        end
        Wait(sleep)
    end
end)

CreateThread(function()
    while true do
        local sleep = 1000
        if isAttached then
            sleep = 0
            local ped = PlayerPedId()
            for _, PressedKey in pairs(detachKeys) do
                if IsControlJustPressed(0, PressedKey) or IsDisabledControlJustPressed(0, PressedKey) then
                    detachStretcher()
                    sleep = 100
                end
            end
            if IsPedShooting(ped) or IsPlayerFreeAiming(PlayerId()) or IsPedInMeleeCombat(ped) or IsEntityDead(ped) or IsPedRagdoll(ped) then
                detachStretcher()
            end
        end
        Wait(sleep)
    end
end)

CreateThread(function()
    Wait(1000)
    local ped = PlayerPedId()
    local pos = GetEntityCoords(ped)
    local object = GetClosestObjectOfType(pos.x, pos.y, pos.z, 5.0, getStretcherModelHash(), false, false, false)
    if object ~= 0 then
        if requestControl(object) then
            DeleteObject(object)
        end
        ClearPedTasksImmediately(ped)
    end
end)
