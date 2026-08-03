QBCore = exports['qb-core']:GetCoreObject()

local activeAirdrops = {}
local airdropBlips = {}

-- Function to spawn airdrop visually
function SpawnAirdropVisual(airdropData)
    if not airdropData or not airdropData.location then return end

    -- Load parachute model
    RequestModel(Config.AirdropModel)
    while not HasModelLoaded(Config.AirdropModel) do
        Wait(10)
    end

    -- Load crate model
    RequestModel(Config.CrateModel)
    while not HasModelLoaded(Config.CrateModel) do
        Wait(10)
    end

    -- Create parachute prop
    local parachute = CreateObject(Config.AirdropModel, airdropData.location.x, airdropData.location.y, airdropData.location.z + 100.0, true, true, false)
    SetEntityHeading(parachute, 0.0)
    FreezeEntityPosition(parachute, true)

    -- Create crate prop
    local crate = CreateObject(Config.CrateModel, airdropData.location.x, airdropData.location.y, airdropData.location.z - 1.0, true, true, false)
    FreezeEntityPosition(crate, false)

    -- Store airdrop objects
    activeAirdrops[airdropData.id] = {
        parachute = parachute,
        crate = crate,
        location = airdropData.location,
        weapon = airdropData.weapon,
        id = airdropData.id,
        markerThread = nil
    }

    -- Create blip if enabled
    if Config.ShowBlip and not airdropBlips[airdropData.id] then
        airdropBlips[airdropData.id] = AddBlipForCoord(airdropData.location.x, airdropData.location.y, airdropData.location.z)
        SetBlipSprite(airdropBlips[airdropData.id], Config.BlipSprite)
        SetBlipColour(airdropBlips[airdropData.id], Config.BlipColor)
        SetBlipScale(airdropBlips[airdropData.id], Config.BlipScale)
        SetBlipAsShortRange(airdropBlips[airdropData.id], true)
        BeginTextCommandSetBlipName("STRING")
        AddTextComponentString("Airdrop")
        EndTextCommandSetBlipName(airdropBlips[airdropData.id])

        -- Create red circle marker thread
        activeAirdrops[airdropData.id].markerThread = CreateThread(function()
            while activeAirdrops[airdropData.id] do
                DrawMarker(1, airdropData.location.x, airdropData.location.y, airdropData.location.z - 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 50.0, 50.0, 10.0, 255, 0, 0, 100, false, true, 2, nil, nil, false)
                Wait(0)
            end
        end)
    end

    -- Setup QB-Target interaction
    exports['qb-target']:AddTargetEntity(crate, {
        options = {
            {
                type = "client",
                event = "qb-airdrops:client:LootAirdrop",
                icon = "fas fa-box",
                label = Config.InteractMessage,
                airdropId = airdropData.id
            }
        },
        distance = Config.InteractDistance
    })

    -- Parachute falling animation
    CreateThread(function()
        local startHeight = 100.0
        local endHeight = -1.0
        local duration = 10000 -- 10 seconds
        local startTime = GetGameTimer()

        while true do
            local currentTime = GetGameTimer()
            local elapsed = currentTime - startTime
            local progress = elapsed / duration

            if progress >= 1.0 then
                break
            end

            local currentHeight = startHeight - (progress * (startHeight - endHeight))
            SetEntityCoords(parachute, airdropData.location.x, airdropData.location.y, airdropData.location.z + currentHeight, false, false, false, true)

            Wait(0)
        end
    end)

    print('^2[AIRDROPS]^7 Airdrop crate spawned at ' .. tostring(airdropData.location))
end

-- Function to remove airdrop
function RemoveAirdrop(airdropId)
    if activeAirdrops[airdropId] then
        -- Remove objects
        if DoesEntityExist(activeAirdrops[airdropId].parachute) then
            DeleteEntity(activeAirdrops[airdropId].parachute)
        end
        if DoesEntityExist(activeAirdrops[airdropId].crate) then
            DeleteEntity(activeAirdrops[airdropId].crate)
        end

        -- Remove QB-Target
        exports['qb-target']:RemoveTargetEntity(activeAirdrops[airdropId].crate)

        -- Remove blip
        if airdropBlips[airdropId] then
            RemoveBlip(airdropBlips[airdropId])
            airdropBlips[airdropId] = nil
        end

        -- Remove marker thread
        if activeAirdrops[airdropId].markerThread then
            TerminateThread(activeAirdrops[airdropId].markerThread)
        end

        -- Cleanup table
        activeAirdrops[airdropId] = nil

        print('^2[AIRDROPS]^7 Airdrop ' .. airdropId .. ' removed')
    end
end

-- Event handler for spawning airdrop
RegisterNetEvent('qb-airdrops:client:SpawnAirdrop', function(airdropData)
    SpawnAirdropVisual(airdropData)
end)

-- Event handler for removing airdrop
RegisterNetEvent('qb-airdrops:client:RemoveAirdrop', function(airdropId)
    RemoveAirdrop(airdropId)
end)

-- Event handler for looting airdrop
RegisterNetEvent('qb-airdrops:client:LootAirdrop', function(data)
    local airdropId = data.airdropId

    -- Play animation
    TaskStartScenarioInPlace(PlayerPedId(), "PROP_HUMAN_BUM_BIN", 0, true)
    QBCore.Functions.Progressbar("loot_airdrop", "Looting airdrop...", 5000, false, true, {
        disableMovement = true,
        disableCarMovement = true,
        disableMouse = false,
        disableCombat = true,
    }, {}, {}, {}, function()
        -- Success callback
        ClearPedTasks(PlayerPedId())
        QBCore.Functions.TriggerCallback('qb-airdrops:server:LootAirdrop', function(success)
            if success then
                RemoveAirdrop(airdropId)
            end
        end, airdropId)
    end, function()
        -- Cancel callback
        ClearPedTasks(PlayerPedId())
        QBCore.Functions.Notify("You canceled looting the airdrop!", "error")
    end)
end)

-- Cleanup on resource stop
AddEventHandler('onResourceStop', function(resourceName)
    if (GetCurrentResourceName() ~= resourceName) then return end

    -- Cleanup all active airdrops
    for id, airdrop in pairs(activeAirdrops) do
        RemoveAirdrop(id)
    end
end)

print('^2[AIRDROPS]^7 QB-Airdrops client loaded successfully!')
