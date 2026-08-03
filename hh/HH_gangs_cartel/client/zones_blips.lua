-- client/zones_blips.lua (REPLACEMENT)
-- Simplified, robust blip handler:
--  - Shows WHITE when neutral
--  - Shows ORANGE while capturing
--  - Reverts to WHITE if capture aborted (server will send states update)
--  - Shows RED for gang-owned, BLUE for police-owned
--  - Listens to 'gc:zonesData' updates from server and updates blips immediately

local Config = Config or {}
Config.Debug = Config.Debug or false

local BLIP_COLOR = {
    WHITE  = 0,
    RED    = 1,
    BLUE   = 3,
    ORANGE = 47,
}

local BLIP_SPRITE = 1 -- default blip sprite

local zoneBlips = {}  -- zoneId -> { blip = blipId, ring = blipId, state = 'neutral'|'gang'|'police', capturing = false }

local function dbg(...)
    if Config.Debug then
        print(string.format(...))
    end
end

local function isPoliceLikeOwner(value)
    local v = string.lower(tostring(value or ''))
    if v == '' then return false end
    if v == 'police' or v:sub(1, 4) == 'leo:' then return true end
    for _, jobName in ipairs(Config.PoliceJobs or {}) do
        if v == string.lower(tostring(jobName or '')) then
            return true
        end
    end
    return false
end

local function createOrUpdateBlip(zoneId, zoneDef, stateObj)
    local z = zoneBlips[zoneId]
    local center = zoneDef.center or zoneDef.flagPos or vector3(0,0,0)
    local radius = zoneDef.radius or 50.0

    -- create main blip
    if not z then
        z = {}
        z.blip = AddBlipForCoord(center.x, center.y, center.z)
        SetBlipSprite(z.blip, BLIP_SPRITE)
        SetBlipScale(z.blip, 0.9)
        SetBlipAsShortRange(z.blip, true)
        BeginTextCommandSetBlipName("STRING"); AddTextComponentString(zoneDef.label or zoneId); EndTextCommandSetBlipName(z.blip)

        -- ring (use radius as a circle using blip for now)
        z.ring = AddBlipForRadius(center.x, center.y, center.z, radius)
        SetBlipAlpha(z.ring, 120)
        SetBlipAsShortRange(z.ring, true)

        zoneBlips[zoneId] = z
    else
        -- update positions if center changed (some resources may move flags)
        local blipCoords = GetBlipCoords(z.blip)
        if (math.abs(blipCoords.x - center.x) > 0.1) or (math.abs(blipCoords.y - center.y) > 0.1) then
            SetBlipCoords(z.blip, center.x, center.y, center.z)
            SetBlipCoords(z.ring, center.x, center.y, center.z)
        end
    end

    -- decide desired color
    local desiredColor = BLIP_COLOR.WHITE
    if stateObj.capturing then
        desiredColor = BLIP_COLOR.ORANGE
    else
        if isPoliceLikeOwner(stateObj.state) or isPoliceLikeOwner(stateObj.owner) then
            desiredColor = BLIP_COLOR.BLUE
        elseif stateObj.state and stateObj.state ~= 'neutral' then
            desiredColor = BLIP_COLOR.RED
        end
    end

    -- store state
    z.state = stateObj.state or 'neutral'
    z.capturing = stateObj.capturing == true

    -- Enhanced Debug color decision
    local colorName = 'WHITE'
    if desiredColor == BLIP_COLOR.RED then colorName = 'RED'
    elseif desiredColor == BLIP_COLOR.BLUE then colorName = 'BLUE'
    elseif desiredColor == BLIP_COLOR.ORANGE then colorName = 'ORANGE' end

    print(string.format('^3🎨 CLIENT: Zone %s - DECIDING color: %s (%d) based on state=%s, capturing=%s',
        zoneId, colorName, desiredColor, stateObj.state or 'nil', tostring(stateObj.capturing)))

    -- Check if blip exists before applying color
    if not DoesBlipExist(z.blip) then
        print(string.format('^1❌ CLIENT ERROR: Blip for zone %s does not exist!', zoneId))
        return
    end

    if not DoesBlipExist(z.ring) then
        print(string.format('^1❌ CLIENT ERROR: Ring for zone %s does not exist!', zoneId))
        return
    end

    -- Get current blip color for comparison
    local currentColor = GetBlipColour(z.blip)
    print(string.format('^3🎨 CLIENT: Zone %s - Current color: %d, New color: %d (%s)',
        zoneId, currentColor, desiredColor, colorName))

    -- apply colors with force
    SetBlipColour(z.blip, desiredColor)
    SetBlipColour(z.ring, desiredColor)

    -- Verify the color was applied
    local verifiedColor = GetBlipColour(z.blip)
    if verifiedColor == desiredColor then
        print(string.format('^2✅ CLIENT: Zone %s blip color successfully updated to %s (%d)', zoneId, colorName, desiredColor))
    else
        print(string.format('^1❌ CLIENT ERROR: Zone %s blip color update FAILED! Expected: %d, Got: %d', zoneId, desiredColor, verifiedColor))
    end
end

-- Remove blip cleanup (if a zone disappears)
local function removeBlip(zoneId)
    local z = zoneBlips[zoneId]
    if not z then return end
    if DoesBlipExist(z.blip) then RemoveBlip(z.blip) end
    if DoesBlipExist(z.ring) then RemoveBlip(z.ring) end
    zoneBlips[zoneId] = nil
end

-- When server pushes zones, reconcile local blips
RegisterNetEvent('gc:zonesData', function(states)
    if not states then
        print('^1[CLIENT BLIP ERROR] Received nil states from server!')
        return
    end

    -- Enhanced debugging
    local zoneCount = 0
    for _ in pairs(states) do zoneCount = zoneCount + 1 end
    print(string.format('^2🔄 CLIENT: Received gc:zonesData with %d zones', zoneCount))

    -- Debug each zone state received
    for zoneId, s in pairs(states) do
        print(string.format('^3  📍 Zone %s: state=%s, capturing=%s, center=(%.1f,%.1f,%.1f)',
            zoneId,
            s.state or 'nil',
            tostring(s.capturing),
            s.center.x or 0, s.center.y or 0, s.center.z or 0
        ))

        -- Check if this zone should be RED (gang-owned) or BLUE (police-owned)
        if s.state and s.state ~= 'neutral' and not s.capturing then
            if s.state == 'police' then
                print(string.format('    🔵 Zone %s should be BLUE (police-owned)', zoneId))
            else
                print(string.format('    🔴 Zone %s should be RED (gang-owned: %s)', zoneId, s.state))
            end
        elseif s.capturing then
            print(string.format('    🟠 Zone %s should be ORANGE (capturing)', zoneId))
        else
            print(string.format('    ⚪ Zone %s should be WHITE (neutral)', zoneId))
        end
    end

    -- For each server state, ensure blip and correct color
    for zoneId, s in pairs(states) do
        -- server sends label/center/radius/flagPos in the payload; use them if present
        local def = {
            label = s.label,
            center = s.center,
            radius = s.radius,
            flagPos = s.flagPos
        }
        createOrUpdateBlip(zoneId, def, s)
    end

    -- Remove any local blips that server doesn't report (cleanup)
    for zId, _ in pairs(zoneBlips) do
        if not states[zId] then
            print(string.format('^3🗑️ Removing blip for zone %s (no longer reported by server)', zId))
            removeBlip(zId)
        end
    end

    -- Final debug output
    local localBlipCount = 0
    for _ in pairs(zoneBlips) do localBlipCount = localBlipCount + 1 end
    print(string.format('^2✅ CLIENT: Zone blip update complete. Local blips: %d', localBlipCount))
end)

-- Also do a safe cleanup on resource stop
AddEventHandler('onClientResourceStop', function(resourceName)
    if resourceName == GetCurrentResourceName() then
        for zoneId, z in pairs(zoneBlips) do
            if DoesBlipExist(z.blip) then RemoveBlip(z.blip) end
            if DoesBlipExist(z.ring) then RemoveBlip(z.ring) end
        end
        zoneBlips = {}
    end
end)

-- Request zone data when player loads in (for reconnects)
AddEventHandler('playerSpawned', function(spawnInfo)
    Wait(2000) -- Wait a bit for everything to load
    if Config.Debug then
        print('^3[CLIENT] Player spawned - requesting zone data from server...')
    end
    TriggerServerEvent('gc:requestZoneData')
end)

-- Also request on resource start (in case player was already connected)
CreateThread(function()
    Wait(5000) -- Wait for resource to fully start
    if Config.Debug then
        print('^3[CLIENT] Resource started - requesting zone data from server...')
    end
    TriggerServerEvent('gc:requestZoneData')
end)

-- Client-side debug command for F8 console
RegisterCommand('zonedebug', function(source, args)
    print('^2[CLIENT DEBUG] Checking local blip states...')

    if next(zoneBlips) == nil then
        print('^1[CLIENT DEBUG] No zone blips found locally!')
        return
    end

    for zoneId, z in pairs(zoneBlips) do
        if DoesBlipExist(z.blip) then
            local currentColor = GetBlipColour(z.blip)
            local colorName = 'WHITE'
            if currentColor == 1 then colorName = 'RED'
            elseif currentColor == 3 then colorName = 'BLUE'
            elseif currentColor == 47 then colorName = 'ORANGE' end

            print(string.format('^3[CLIENT DEBUG] Zone %s: color=%s (%d), state=%s',
                zoneId, colorName, currentColor, z.state or 'unknown'))
        else
            print(string.format('^1[CLIENT DEBUG] Zone %s: blip does not exist!', zoneId))
        end
    end

    print('^2[CLIENT DEBUG] Requesting zone data from server...')
    TriggerServerEvent('gc:requestZoneData')
end, false)

-- Simple test command
RegisterCommand('zonetest', function(source, args)
    print('^2[CLIENT TEST] Testing zone blip system...')

    if next(zoneBlips) == nil then
        print('^3[CLIENT TEST] No blips created yet')
    else
        print(string.format('^3[CLIENT TEST] Found %d local blips', #zoneBlips))
    end

    print('^2[CLIENT TEST] Requesting server zone data...')
    TriggerServerEvent('gc:requestZoneData')
end, false)

-- Expose helper for other client code if needed
_G.GC_ZoneBlips = {
    getZoneBlips = function() return zoneBlips end,
    forceUpdate = function(zoneId, stateObj)
        stateObj = stateObj or { state = 'neutral', capturing = false }
        createOrUpdateBlip(zoneId, { label = zoneId, center = stateObj.center or vector3(0,0,0), radius = stateObj.radius or 50 }, stateObj)
    end
}
