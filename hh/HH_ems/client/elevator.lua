local QBCore = exports['qb-core']:GetCoreObject()

local Floors = {
    rooftop = vector4(338.8855, -583.8916, 74.1656, 67.9810),
    floor2 = vector4(325.3977, -598.9630, 43.2872, 247.7508),
    floor1 = vector4(340.1691, -595.3137, 28.7915, 247.7508)
}

local ElevatorZones = {
    rooftop = {
        point = Floors.rooftop,
        options = {
            { label = 'Floor 2', dest = 'floor2' }
        }
    },
    floor2 = {
        point = Floors.floor2,
        options = {
            { label = 'Rooftop', dest = 'rooftop' },
            { label = 'Floor 1', dest = 'floor1' }
        }
    },
    floor1 = {
        point = Floors.floor1,
        options = {
            { label = 'Floor 2', dest = 'floor2' },
            { label = 'Rooftop', dest = 'rooftop' }
        }
    }
}

local menuOpen = false

local function UseElevator(destination)
    local ped = PlayerPedId()
    DoScreenFadeOut(800)
    Wait(1000)
    SetEntityCoords(ped, destination.x, destination.y, destination.z)
    SetEntityHeading(ped, destination.w)
    Wait(500)
    DoScreenFadeIn(800)
end

local function OpenElevatorMenu(zoneId)
    local zone = ElevatorZones[zoneId]
    if not zone then return end

    if GetResourceState('qb-menu') ~= 'started' then
        QBCore.Functions.Notify('qb-menu is required for elevator selection.', 'error')
        return
    end

    local menuEntries = {
        {
            header = 'Hospital Elevator',
            isMenuHeader = true
        }
    }

    for _, option in ipairs(zone.options) do
        menuEntries[#menuEntries + 1] = {
            header = option.label,
            txt = 'Use elevator',
            params = {
                event = 'hh-ems:client:elevator:go',
                args = { dest = option.dest }
            }
        }
    end

    menuEntries[#menuEntries + 1] = {
        header = 'Close',
        params = { event = 'qb-menu:closeMenu' }
    }

    menuOpen = true
    exports['qb-menu']:openMenu(menuEntries)
    SetTimeout(500, function()
        menuOpen = false
    end)
end

RegisterNetEvent('hh-ems:client:elevator:go', function(data)
    if not data or not data.dest then return end
    local destination = Floors[data.dest]
    if not destination then return end
    UseElevator(destination)
end)

CreateThread(function()
    while true do
        local sleep = 500
        local ped = PlayerPedId()
        local pos = GetEntityCoords(ped)
        local activeZone = nil

        for zoneId, zone in pairs(ElevatorZones) do
            local point = zone.point
            local distance = #(pos - vector3(point.x, point.y, point.z))

            if distance < 5.0 then
                sleep = 0
                DrawMarker(1, point.x, point.y, point.z - 1.0, 0, 0, 0, 0, 0, 0, 1.0, 1.0, 1.0, 0, 150, 255, 100, false, true, 2, false, false, false, false)
                if distance < 1.5 then
                    activeZone = zoneId
                    DrawText3D(point.x, point.y, point.z + 1.0, "[E] Use Elevator")
                end
            end
        end

        if activeZone and IsControlJustPressed(0, 38) and not menuOpen then
            OpenElevatorMenu(activeZone)
        end

        Wait(sleep)
    end
end)

function DrawText3D(x, y, z, text)
    local onScreen, screenX, screenY = World3dToScreen2d(x, y, z)
    if onScreen then
        SetTextScale(0.45, 0.45)
        SetTextFont(4)
        SetTextProportional(1)
        SetTextCentre(true)
        SetTextColour(255, 255, 255, 215)
        SetTextDropshadow(0, 0, 0, 0, 255)
        BeginTextCommandDisplayText("STRING")
        AddTextComponentSubstringPlayerName(text)
        EndTextCommandDisplayText(screenX, screenY)
    end
end
