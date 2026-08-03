local QBCore = exports['qb-core']:GetCoreObject()

local menuOpen = false
local topInfoVisible = true
local mapMode = 'square'
local PlayerLoaded = false
local PlayerData = {}
local needs = {
    hunger = 100,
    thirst = 100,
}

local profile = {
    name = 'Citizen',
    id = 0,
    cash = 0,
    bank = 0,
    job = 'Unemployed',
}

local function collapseRadarBigmap()
    SetRadarBigmapEnabled(false, false)
    SetRadarBigmapEnabled(false, true)
end

local function resetRadarBigmap()
    CreateThread(function()
        for _ = 1, 12 do
            collapseRadarBigmap()
            Wait(150)
        end
    end)
end

local function getDateString()
    local day = GetClockDayOfMonth() or 1
    local month = (GetClockMonth() or 0) + 1
    local year = GetClockYear() or 2026
    return string.format('%02d.%02d.%04d', month, day, year)
end

local function applyMapStyle(refresh)
    local defaultAspectRatio = 1920 / 1080
    local resolutionX, resolutionY = GetActiveScreenResolution()
    local aspectRatio = resolutionX / resolutionY
    local minimapOffset = 0.0
    local xNudge = 0.02
    if aspectRatio > defaultAspectRatio then
        minimapOffset = ((defaultAspectRatio - aspectRatio) / 3.6) - 0.008
    end

    if mapMode == 'circle' then
        SetMinimapClipType(1)
        local scale = 1.22
        local mapLift = -0.09
        SetMinimapComponentPosition('minimap', 'L', 'B', -0.0100 + minimapOffset + xNudge, (-0.030 + mapLift), 0.180 * scale, 0.258 * scale)
        SetMinimapComponentPosition('minimap_mask', 'L', 'B', 0.200 + minimapOffset + xNudge, (0.000 + mapLift), 0.065 * scale, 0.200 * scale)
        SetMinimapComponentPosition('minimap_blur', 'L', 'B', -0.000 + minimapOffset + xNudge, (0.015 + mapLift), 0.252 * scale, 0.338 * scale)
    else
        SetMinimapClipType(0)
        local scale = 1.40
        local mapLift = -0.09
        SetMinimapComponentPosition('minimap', 'L', 'B', 0.000 + minimapOffset + xNudge, (-0.047 + mapLift), 0.1638 * scale, 0.183 * scale)
        SetMinimapComponentPosition('minimap_mask', 'L', 'B', 0.000 + minimapOffset + xNudge, (0.000 + mapLift), 0.128 * scale, 0.200 * scale)
        SetMinimapComponentPosition('minimap_blur', 'L', 'B', -0.010 + minimapOffset + xNudge, (0.025 + mapLift), 0.262 * scale, 0.300 * scale)
    end

    SetBlipAlpha(GetNorthRadarBlip(), 0)
    SetRadarZoom(1000)
    DisplayRadar(true)
    if refresh then
        resetRadarBigmap()
    else
        collapseRadarBigmap()
    end
end

local function readNeeds()
    if not PlayerLoaded then return end
    if PlayerData and PlayerData.metadata then
        needs.hunger = math.floor(tonumber(PlayerData.metadata.hunger) or needs.hunger)
        needs.thirst = math.floor(tonumber(PlayerData.metadata.thirst) or needs.thirst)
    end
end

local function readProfile()
    if not PlayerLoaded or not PlayerData or not PlayerData.money then
        return
    end

    local firstname = PlayerData.charinfo and PlayerData.charinfo.firstname or ''
    local lastname = PlayerData.charinfo and PlayerData.charinfo.lastname or ''
    local fullName = (firstname .. ' ' .. lastname):gsub('^%s*(.-)%s*$', '%1')
    if fullName == '' then
        fullName = PlayerData.name or GetPlayerName(PlayerId()) or profile.name
    end

    local cash = math.floor(tonumber(PlayerData.money.cash or PlayerData.money['cash']) or 0)
    local bank = math.floor(tonumber(PlayerData.money.bank or PlayerData.money['bank']) or 0)

    local jobLabel = 'Unemployed'
    if PlayerData.job then
        jobLabel = PlayerData.job.label or PlayerData.job.name or jobLabel
        local gradeName = PlayerData.job.grade and (PlayerData.job.grade.name or PlayerData.job.grade.level) or nil
        if gradeName and tostring(gradeName) ~= '' and tostring(gradeName) ~= '0' then
            jobLabel = string.format('%s %s', jobLabel, tostring(gradeName))
        end
    end

    profile.name = fullName
    profile.id = GetPlayerServerId(PlayerId())
    profile.cash = cash
    profile.bank = bank
    profile.job = jobLabel
end

local function getSeatbeltStates()
    local seatbeltOn = false
    local harnessOn = false

    if GetResourceState('qb-smallresources') == 'started' then
        local okSeatbelt, sb = pcall(function()
            return exports['qb-smallresources']:HasSeatbeltOn()
        end)
        if okSeatbelt then seatbeltOn = sb == true end

        local okHarness, hs = pcall(function()
            return exports['qb-smallresources']:HasHarness()
        end)
        if okHarness then harnessOn = hs == true end
    end

    return seatbeltOn, harnessOn
end

local function normalizePlayerHealth()
    CreateThread(function()
        -- Retry for a few seconds because some spawn scripts set health after load.
        for _ = 1, 24 do
            local ped = PlayerPedId()
            if ped and ped ~= 0 and DoesEntityExist(ped) and not IsEntityDead(ped) then
                SetEntityMaxHealth(ped, 200)
                SetPedMaxHealth(ped, 200)
                if GetEntityHealth(ped) < 200 then
                    SetEntityHealth(ped, 200)
                end
            end
            Wait(500)
        end
    end)
end

RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
    PlayerData = QBCore.Functions.GetPlayerData() or {}
    PlayerLoaded = true
    readNeeds()
    readProfile()
    normalizePlayerHealth()
end)

RegisterNetEvent('QBCore:Client:OnPlayerUnload', function()
    PlayerLoaded = false
    PlayerData = {}
end)

RegisterNetEvent('QBCore:Player:SetPlayerData', function(val)
    local oldBank = PlayerData and PlayerData.money and PlayerData.money.bank or 0
    local oldCash = PlayerData and PlayerData.money and PlayerData.money.cash or 0
    local valBank = val and val.money and val.money.bank or "NIL"
    local valCash = val and val.money and val.money.cash or "NIL"
    
    print(("[hud-debug][SetPlayerData] Triggered! | Current Client PlayerData Bank: %s, Cash: %s | Received Server PlayerData Bank: %s, Cash: %s"):format(tostring(oldBank), tostring(oldCash), tostring(valBank), tostring(valCash)))
    
    PlayerData = val or PlayerData
    if LocalPlayer and LocalPlayer.state and LocalPlayer.state.isLoggedIn then PlayerLoaded = true end
    readNeeds()
    readProfile()
    
    print(("[hud-debug][SetPlayerData] After readProfile() | HUD Profile Bank: %s, Cash: %s"):format(tostring(profile.bank), tostring(profile.cash)))
end)

RegisterNetEvent('hud:client:OnMoneyChange', function(moneyType, amount, isMinus)
    local moneyKey = tostring(moneyType or ''):lower()
    if moneyKey ~= 'cash' and moneyKey ~= 'bank' then return end

    local delta = math.floor(tonumber(amount) or 0)
    if delta == 0 then return end
    if isMinus then delta = -delta end

    print(("[hud-debug][OnMoneyChange] Bypassed! (QBCore:Player:SetPlayerData handles this correctly to prevent double-adding) | Type: %s | Delta: %s"):format(moneyKey, tostring(delta)))
end)

AddEventHandler('playerSpawned', function()
    if PlayerLoaded then
        normalizePlayerHealth()
    end
end)

RegisterCommand('checkhealth', function()
    local ped = PlayerPedId()
    if not ped or ped == 0 or not DoesEntityExist(ped) then return end

    local currentRaw = GetEntityHealth(ped)
    local maxRaw = GetEntityMaxHealth(ped)
    local current = math.max(0, currentRaw - 100)
    local max = math.max(1, maxRaw - 100)
    local pct = math.floor((current / max) * 100)

    TriggerEvent('QBCore:Notify', ('Health: %d/%d (%d%%)'):format(current, max, pct), 'primary')
    print(('[HH HUD] /checkhealth -> raw=%d/%d display=%d/%d (%d%%)'):format(currentRaw, maxRaw, current, max, pct))
end, false)

RegisterCommand('hud', function()
    topInfoVisible = not topInfoVisible
    SendNUIMessage({ action = 'toggleTopInfo', state = topInfoVisible })
end, false)

RegisterCommand('hudmenu', function()
    menuOpen = not menuOpen
    SetNuiFocus(menuOpen, menuOpen)
    SendNUIMessage({ action = 'toggleMenu', state = menuOpen })
end, false)

RegisterNUICallback('close', function(_, cb)
    menuOpen = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'toggleMenu', state = false })
    cb({ ok = true })
end)

RegisterNUICallback('setMapMode', function(data, cb)
    local mode = type(data) == 'table' and tostring(data.mode or ''):lower() or 'square'
    if mode ~= 'circle' then mode = 'square' end
    mapMode = mode
    applyMapStyle(true)
    cb({ ok = true })
end)

CreateThread(function()
    while not PlayerLoaded do
        if LocalPlayer and LocalPlayer.state and LocalPlayer.state.isLoggedIn then
            PlayerData = QBCore.Functions.GetPlayerData() or PlayerData
            PlayerLoaded = true
            break
        end
        Wait(500)
    end
    readNeeds()
    readProfile()
end)

CreateThread(function()
    Wait(1000)
    applyMapStyle(true)
    resetRadarBigmap()
    while true do
        applyMapStyle(false)
        Wait(0)
    end
end)

CreateThread(function()
    -- Keep minimap visible and hide native label clutter.
    while true do
        DisplayRadar(true)
        SetRadarZoom(1000)
        collapseRadarBigmap()
        HideHudComponentThisFrame(3)
        HideHudComponentThisFrame(4)
        HideHudComponentThisFrame(6)
        HideHudComponentThisFrame(7)
        Wait(0)
    end
end)

CreateThread(function()
    while true do
        if PlayerLoaded then
            readNeeds()
            readProfile()
        end
        Wait(1000)
    end
end)

CreateThread(function()
    while true do
        if PlayerLoaded then
            local ped = PlayerPedId()
            local playerId = PlayerId()

            local health = math.max(0, GetEntityHealth(ped) - 100)
            local armor = GetPedArmour(ped)
            local inVehicle = IsPedInAnyVehicle(ped, false)
            local vehicle = GetVehiclePedIsIn(ped, false)
            local speed = 0
            local fuel = 0
            local vehicleHealth = 100

            if inVehicle and vehicle ~= 0 then
                speed = math.floor(GetEntitySpeed(vehicle) * 2.236936)
                fuel = math.floor(GetVehicleFuelLevel(vehicle) or 0.0)
                fuel = math.max(0, math.min(100, fuel))

                local engineHealth = math.max(0.0, tonumber(GetVehicleEngineHealth(vehicle)) or 0.0)
                local bodyHealth = math.max(0.0, tonumber(GetVehicleBodyHealth(vehicle)) or 0.0)
                vehicleHealth = math.floor((math.min(engineHealth, bodyHealth) / 1000.0) * 100.0)
                vehicleHealth = math.max(0, math.min(100, vehicleHealth))
            end

            local stamina = math.floor(100 - GetPlayerSprintStaminaRemaining(playerId))
            stamina = math.max(0, math.min(100, stamina))

            local oxygen = 100
            if IsPedSwimmingUnderWater(ped) then
                oxygen = math.floor(math.max(0.0, GetPlayerUnderwaterTimeRemaining(playerId)) * 10.0)
                oxygen = math.max(0, math.min(100, oxygen))
            end

            local seatbeltOn, harnessOn = getSeatbeltStates()
            local coords = GetEntityCoords(ped)
            local streetHash, crossingHash = GetStreetNameAtCoord(coords.x, coords.y, coords.z)
            local street = GetStreetNameFromHashKey(streetHash or 0) or ''
            if street == '' then
                street = 'Unknown Street'
            end
            if crossingHash and crossingHash ~= 0 then
                local cross = GetStreetNameFromHashKey(crossingHash) or ''
                if cross ~= '' and cross ~= street then
                    street = string.format('%s / %s', street, cross)
                end
            end

            local timeStr = string.format('%02d:%02d', GetClockHours(), GetClockMinutes())
            local dateStr = getDateString()

            SendNUIMessage({
                action = 'update',
                health = health,
                armor = armor,
                hunger = needs.hunger,
                thirst = needs.thirst,
                stamina = stamina,
                oxygen = oxygen,
                speed = speed,
                fuel = fuel,
                vehicleHealth = vehicleHealth,
                inVehicle = inVehicle,
                seatbelt = seatbeltOn or harnessOn,
                harness = harnessOn,
                talking = NetworkIsPlayerTalking(playerId),
                playerName = profile.name,
                playerId = profile.id,
                cash = profile.cash,
                bank = profile.bank,
                job = profile.job,
                street = street,
                time = timeStr,
                date = dateStr,
            })
        end
        Wait(120)
    end
end)
