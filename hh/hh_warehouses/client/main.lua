local inside = false
local currentWarehouse = nil
local warehousePed = nil
local spawnedObjects = {}
local zoneNames = {}
local fallbackThreads = {}

local function dbg(...)
    if Config.Debug then
        print('^5[hh_warehouses]^7', ...)
    end
end

local function notify(description, ntype)
    lib.notify({
        title = Config.Notify.title,
        description = description,
        type = ntype or 'inform'
    })
end

local function money(amount)
    amount = tonumber(amount) or 0
    return tostring(amount):reverse():gsub('(%d%d%d)', '%1,'):reverse():gsub('^,', '')
end

local function loadModel(model)
    local hash = type(model) == 'number' and model or joaat(model)
    if not IsModelInCdimage(hash) then return false end
    RequestModel(hash)
    while not HasModelLoaded(hash) do Wait(10) end
    return hash
end

local function vec3From4(v)
    return vector3(v.x, v.y, v.z)
end

local function removeTargetZone(name)
    if not Config.Target.enabled then return end
    pcall(function()
        exports.ox_target:removeZone(name)
    end)
end

local function cleanupInterior()
    lib.hideTextUI()

    for _, name in ipairs(zoneNames) do
        removeTargetZone(name)
    end
    zoneNames = {}

    for _, obj in ipairs(spawnedObjects) do
        if DoesEntityExist(obj) then
            if Config.Target.enabled then
                pcall(function() exports.ox_target:removeLocalEntity(obj) end)
            end
            DeleteEntity(obj)
        end
    end
    spawnedObjects = {}
end

local function addZoneName(name)
    zoneNames[#zoneNames + 1] = name
end

local function createWarehouseBlip()
    if not Config.Blip.enabled then return end

    local blip = AddBlipForCoord(Config.Blip.coords.x, Config.Blip.coords.y, Config.Blip.coords.z)
    SetBlipSprite(blip, Config.Blip.sprite)
    SetBlipDisplay(blip, 4)
    SetBlipScale(blip, Config.Blip.scale)
    SetBlipColour(blip, Config.Blip.color)
    SetBlipAsShortRange(blip, true)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString(Config.Blip.label)
    EndTextCommandSetBlipName(blip)
end

local function deleteBrokerPed()
    if warehousePed and DoesEntityExist(warehousePed) then
        if Config.Target.enabled then
            pcall(function() exports.ox_target:removeLocalEntity(warehousePed) end)
        end
        DeleteEntity(warehousePed)
    end
    warehousePed = nil
end

local function spawnBrokerPed()
    deleteBrokerPed()

    local hash = loadModel(Config.NPC.model)
    if not hash then
        print('^1[hh_warehouses]^7 Invalid NPC model: ' .. tostring(Config.NPC.model))
        return
    end

    local c = Config.NPC.coords
    local zOffset = Config.NPC.spawnZOffset or 0.0

    RequestCollisionAtCoord(c.x, c.y, c.z)
    local timeout = GetGameTimer() + 5000
    while not HasCollisionLoadedAroundEntity(PlayerPedId()) and GetGameTimer() < timeout do
        RequestCollisionAtCoord(c.x, c.y, c.z)
        Wait(50)
    end

    local spawnZ = c.z + zOffset
    warehousePed = CreatePed(4, hash, c.x, c.y, spawnZ, c.w, false, true)
    if not warehousePed or warehousePed == 0 then
        print('^1[hh_warehouses]^7 Failed to create warehouse NPC.')
        SetModelAsNoLongerNeeded(hash)
        return
    end

    SetEntityCoordsNoOffset(warehousePed, c.x, c.y, spawnZ, false, false, false)
    SetEntityHeading(warehousePed, c.w)
    SetPedDefaultComponentVariation(warehousePed)

    -- IMPORTANT: Do not always call PlaceEntityOnGroundProperly here.
    -- At the docks and around some MLOs, GTA can snap peds to collision below the visible floor.
    -- Manual Z placement is safer and tunable through Config.NPC.spawnZOffset.
    if Config.NPC.useGroundSnap then
        PlaceEntityOnGroundProperly(warehousePed)
    end

    FreezeEntityPosition(warehousePed, true)
    SetEntityInvincible(warehousePed, true)
    SetBlockingOfNonTemporaryEvents(warehousePed, true)

    if Config.NPC.scenario and Config.NPC.scenario ~= '' then
        TaskStartScenarioInPlace(warehousePed, Config.NPC.scenario, 0, true)
    end

    if Config.Target.enabled then
        local ok = pcall(function()
            exports.ox_target:addLocalEntity(warehousePed, {
                {
                    name = 'hh_warehouses_broker',
                    icon = 'fa-solid fa-warehouse',
                    label = Lang.npc_target,
                    distance = Config.Target.distance,
                    onSelect = function()
                        OpenWarehouseMenu()
                    end
                }
            })
        end)

        if not ok then
            print('^3[hh_warehouses]^7 ox_target addLocalEntity failed. NPC spawned, but no target was added.')
        end
    else
        CreateThread(function()
            while warehousePed and DoesEntityExist(warehousePed) do
                local ped = PlayerPedId()
                local dist = #(GetEntityCoords(ped) - vec3From4(Config.NPC.coords))
                if dist < 2.0 then
                    lib.showTextUI(Lang.open_menu)
                    if IsControlJustPressed(0, Config.Keys.interact) then
                        OpenWarehouseMenu()
                    end
                else
                    lib.hideTextUI()
                end
                Wait(dist < 10.0 and 0 or 750)
            end
        end)
    end

    dbg(('NPC spawned at %.2f %.2f %.2f'):format(c.x, c.y, c.z))
    SetModelAsNoLongerNeeded(hash)
end

local function setupParkInZone()
    if not Config.ParkIn.enabled then return end

    lib.zones.sphere({
        coords = vec3From4(Config.ParkIn.enterCoords),
        radius = Config.ParkIn.radius,
        debug = Config.Debug,
        onEnter = function()
            if IsPedInAnyVehicle(PlayerPedId(), false) then
                lib.showTextUI(Lang.park_in)
            end
        end,
        inside = function()
            if IsPedInAnyVehicle(PlayerPedId(), false) then
                if IsControlJustPressed(0, Config.Keys.interact) then
                    local veh = GetVehiclePedIsIn(PlayerPedId(), false)
                    OpenWarehouseMenu(veh)
                end
            end
        end,
        onExit = function()
            lib.hideTextUI()
        end
    })
end

local function removeInteriorTargetsAfterExit()
    cleanupInterior()
    inside = false
    currentWarehouse = nil
end

local function exitWarehouse(withVehicle)
    if not currentWarehouse then return end
    DoScreenFadeOut(250)
    Wait(250)

    lib.callback('hh_warehouses:server:exit', false, function(ok)
        if ok then
            removeInteriorTargetsAfterExit()
        else
            notify(Lang.error, 'error')
        end
        Wait(250)
        DoScreenFadeIn(250)
    end, currentWarehouse.id, withVehicle == true)
end

local function openStash(warehouseId, stashIndex)
    TriggerServerEvent('hh_warehouses:server:openStash', warehouseId, stashIndex)
end

local function setupStashes(data)
    local level = Config.Levels[data.level]
    if not level or not level.storages then return end

    for index, storage in ipairs(level.storages) do
        if Config.Target.enabled then
            local object = storage.object or `xm_prop_rsply_crate04a`
            local obj = CreateObject(object, storage.coords.x, storage.coords.y, storage.coords.z, false, false, false)
            SetEntityHeading(obj, storage.heading or 100.0)
            PlaceObjectOnGroundProperly(obj)
            FreezeEntityPosition(obj, true)
            spawnedObjects[#spawnedObjects + 1] = obj

            exports.ox_target:addLocalEntity(obj, {
                {
                    name = ('hh_warehouses_stash_%s_%s'):format(data.id, index),
                    icon = 'fa-solid fa-box-open',
                    label = ('Storage %s'):format(index),
                    distance = Config.Target.distance,
                    onSelect = function()
                        openStash(data.id, index)
                    end
                }
            })
        else
            fallbackThreads[#fallbackThreads + 1] = true
            CreateThread(function()
                while inside and currentWarehouse and currentWarehouse.id == data.id do
                    local ped = PlayerPedId()
                    local dist = #(GetEntityCoords(ped) - storage.coords)
                    if dist < 10.0 then
                        DrawMarker(2, storage.coords.x, storage.coords.y, storage.coords.z + 0.25, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.35, 0.35, 0.35, 96, 42, 150, 180, false, true, 2, nil, nil, false)
                        if dist < 1.2 then
                            lib.showTextUI((Lang.open_stash):format(index))
                            if IsControlJustPressed(0, Config.Keys.interact) then
                                openStash(data.id, index)
                            end
                        else
                            lib.hideTextUI()
                        end
                    end
                    Wait(dist < 10.0 and 0 or 600)
                end
            end)
        end
    end
end

local function setupExitTarget(data)
    local level = Config.Levels[data.level]
    if not level then return end

    if Config.Target.enabled then
        local name = 'hh_warehouses_exit_' .. data.id
        exports.ox_target:addSphereZone({
            name = name,
            coords = vec3From4(level.inside),
            radius = 2.0,
            debug = Config.Debug,
            options = {
                {
                    icon = 'fa-solid fa-door-open',
                    label = 'Exit Warehouse',
                    distance = Config.Target.distance,
                    onSelect = function()
                        exitWarehouse(false)
                    end
                }
            }
        })
        addZoneName(name)
    else
        CreateThread(function()
            local coords = vec3From4(level.inside)
            while inside and currentWarehouse and currentWarehouse.id == data.id do
                local dist = #(GetEntityCoords(PlayerPedId()) - coords)
                if dist < 8.0 then
                    DrawMarker(1, coords.x, coords.y, coords.z - 0.95, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.1, 1.1, 0.35, 96, 42, 150, 150, false, true, 2, nil, nil, false)
                    if dist < 1.5 then
                        lib.showTextUI(Lang.exit)
                        if IsControlJustPressed(0, Config.Keys.interact) then
                            exitWarehouse(false)
                        end
                    else
                        lib.hideTextUI()
                    end
                end
                Wait(dist < 8.0 and 0 or 600)
            end
        end)
    end
end

local function setupVehicleExitTarget(data)
    local level = Config.Levels[data.level]
    if not level or not level.parkIn then return end

    if Config.Target.enabled then
        local name = 'hh_warehouses_vehicle_exit_' .. data.id
        exports.ox_target:addSphereZone({
            name = name,
            coords = vec3From4(level.parkIn),
            radius = 4.0,
            debug = Config.Debug,
            options = {
                {
                    icon = 'fa-solid fa-car-side',
                    label = 'Exit With Vehicle',
                    distance = 3.0,
                    onSelect = function()
                        exitWarehouse(true)
                    end
                }
            }
        })
        addZoneName(name)
    else
        CreateThread(function()
            local coords = vec3From4(level.parkIn)
            while inside and currentWarehouse and currentWarehouse.id == data.id do
                local dist = #(GetEntityCoords(PlayerPedId()) - coords)
                if dist < 8.0 then
                    DrawMarker(1, coords.x, coords.y, coords.z - 0.95, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 3.0, 3.0, 0.35, 96, 42, 150, 120, false, true, 2, nil, nil, false)
                    if dist < 3.0 then
                        lib.showTextUI(Lang.vehicle_exit)
                        if IsControlJustPressed(0, Config.Keys.interact) then
                            exitWarehouse(true)
                        end
                    else
                        lib.hideTextUI()
                    end
                end
                Wait(dist < 8.0 and 0 or 600)
            end
        end)
    end
end

local function openGuestManagement()
    lib.registerContext({
        id = 'hh_warehouses_guest_menu',
        title = Lang.share_title,
        menu = 'hh_warehouses_manage',
        options = {
            {
                title = Lang.add_guest,
                description = Lang.add_guest_desc,
                icon = 'user-plus',
                onSelect = function()
                    lib.callback('hh_warehouses:server:getOnlinePlayers', false, function(players)
                        if not players or #players == 0 then
                            notify(Lang.no_players, 'error')
                            return
                        end

                        local input = lib.inputDialog(Lang.choose_player, {
                            { type = 'select', label = Lang.choose_player, options = players, required = true }
                        })
                        if not input or not input[1] then return end

                        lib.callback('hh_warehouses:server:addGuest', false, function(ok, msg)
                            notify(msg or (ok and Lang.guest_added or Lang.error), ok and 'success' or 'error')
                            openGuestManagement()
                        end, input[1])
                    end)
                end
            },
            {
                title = Lang.remove_guest,
                description = Lang.remove_guest_desc,
                icon = 'user-minus',
                onSelect = function()
                    lib.callback('hh_warehouses:server:getGuests', false, function(guests)
                        local options = {}
                        if guests and #guests > 0 then
                            for _, guest in ipairs(guests) do
                                options[#options + 1] = {
                                    title = guest.name or guest.identifier,
                                    description = Lang.remove_this_guest,
                                    icon = 'user-xmark',
                                    onSelect = function()
                                        lib.callback('hh_warehouses:server:removeGuest', false, function(ok, msg)
                                            notify(msg or (ok and Lang.guest_removed or Lang.error), ok and 'success' or 'error')
                                            openGuestManagement()
                                        end, guest.identifier)
                                    end
                                }
                            end
                        else
                            options[#options + 1] = { title = Lang.no_guests, icon = 'circle-xmark', disabled = true }
                        end

                        lib.registerContext({
                            id = 'hh_warehouses_remove_guest',
                            title = Lang.remove_guest,
                            menu = 'hh_warehouses_guest_menu',
                            options = options
                        })
                        lib.showContext('hh_warehouses_remove_guest')
                    end)
                end
            }
        }
    })
    lib.showContext('hh_warehouses_guest_menu')
end

local function openManagement()
    if not currentWarehouse then return end

    lib.callback('hh_warehouses:server:getMine', false, function(data)
        if not data then
            notify(Lang.no_warehouse, 'error')
            return
        end

        local level = Config.Levels[data.level]
        local options = {
            {
                title = (Lang.level_title):format(data.level),
                description = level and level.label or '',
                icon = 'warehouse',
                progress = data.level * 10,
                disabled = true
            }
        }

        if data.level < Config.MaxLevel then
            local upgradeCost = Config.Levels[data.level].upgradePrice or 0
            options[#options + 1] = {
                title = Lang.upgrade_title,
                description = (Lang.upgrade_desc):format(data.level + 1, money(upgradeCost)),
                icon = 'arrow-up',
                onSelect = function()
                    lib.callback('hh_warehouses:server:upgrade', false, function(ok, msg, newData)
                        if ok then
                            notify((Lang.upgraded):format(newData.level), 'success')
                            cleanupInterior()
                            currentWarehouse = newData
                            setupStashes(newData)
                            setupExitTarget(newData)
                            setupManagementTarget(newData)
                            if newData.vehicleInside then setupVehicleExitTarget(newData) end
                        else
                            notify(msg or Lang.error, 'error')
                        end
                    end)
                end
            }
        else
            options[#options + 1] = { title = Lang.upgrade_title, description = Lang.max_level_desc, icon = 'circle-check', disabled = true }
        end

        options[#options + 1] = {
            title = Lang.share_title,
            description = Lang.share_desc,
            icon = 'users',
            onSelect = openGuestManagement
        }

        options[#options + 1] = {
            title = Lang.rename_title,
            description = (Lang.rename_desc):format(data.label),
            icon = 'pen-to-square',
            onSelect = function()
                local input = lib.inputDialog(Lang.rename_title, {
                    { type = 'input', label = Lang.rename_title, required = true, min = 3, max = 28, default = data.label }
                })
                if not input or not input[1] then return end
                lib.callback('hh_warehouses:server:rename', false, function(ok, msg)
                    notify(msg or (ok and Lang.renamed or Lang.error), ok and 'success' or 'error')
                    if ok then openManagement() end
                end, input[1])
            end
        }

        options[#options + 1] = {
            title = Lang.sell_title,
            description = (Lang.sell_desc):format(data.level, money(Config.Levels[data.level].sellPrice or 0)),
            icon = 'money-bill-transfer',
            onSelect = function()
                local confirm = lib.alertDialog({
                    header = Lang.sell_title,
                    content = Lang.sell_confirm,
                    centered = true,
                    cancel = true
                })
                if confirm ~= 'confirm' then return end
                lib.callback('hh_warehouses:server:sell', false, function(ok, msg, paid)
                    if ok then
                        notify((Lang.sold):format(money(paid or 0)), 'success')
                        exitWarehouse(false)
                    else
                        notify(msg or Lang.error, 'error')
                    end
                end)
            end
        }

        lib.registerContext({ id = 'hh_warehouses_manage', title = Lang.management_title, options = options })
        lib.showContext('hh_warehouses_manage')
    end)
end

function setupManagementTarget(data)
    local level = Config.Levels[data.level]
    if not level then return end

    if Config.Target.enabled then
        local name = 'hh_warehouses_manage_' .. data.id
        exports.ox_target:addSphereZone({
            name = name,
            coords = vec3From4(level.management),
            radius = 2.0,
            debug = Config.Debug,
            options = {
                {
                    icon = 'fa-solid fa-gears',
                    label = 'Warehouse Management',
                    distance = Config.Target.distance,
                    onSelect = openManagement
                }
            }
        })
        addZoneName(name)
    else
        CreateThread(function()
            local coords = vec3From4(level.management)
            while inside and currentWarehouse and currentWarehouse.id == data.id do
                local dist = #(GetEntityCoords(PlayerPedId()) - coords)
                if dist < 8.0 then
                    DrawMarker(2, coords.x, coords.y, coords.z + 0.25, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.35, 0.35, 0.35, 96, 42, 150, 180, false, true, 2, nil, nil, false)
                    if dist < 1.5 then
                        lib.showTextUI(Lang.management)
                        if IsControlJustPressed(0, Config.Keys.interact) then
                            openManagement()
                        end
                    else
                        lib.hideTextUI()
                    end
                end
                Wait(dist < 8.0 and 0 or 600)
            end
        end)
    end
end

local function enterWarehouse(data, withVehicle)
    DoScreenFadeOut(250)
    Wait(250)

    local vehNet = nil
    if withVehicle then
        vehNet = NetworkGetNetworkIdFromEntity(withVehicle)
    end

    lib.callback('hh_warehouses:server:enter', false, function(ok, msg, freshData)
        if not ok then
            notify(msg or Lang.error, 'error')
            Wait(250)
            DoScreenFadeIn(250)
            return
        end

        cleanupInterior()
        inside = true
        currentWarehouse = freshData or data

        setupStashes(currentWarehouse)
        setupExitTarget(currentWarehouse)

        if currentWarehouse.isOwner then
            setupManagementTarget(currentWarehouse)
        end

        if currentWarehouse.vehicleInside then
            setupVehicleExitTarget(currentWarehouse)
        end

        Wait(250)
        DoScreenFadeIn(250)
    end, data.id, vehNet)
end

local function openSharedWarehouses()
    lib.callback('hh_warehouses:server:getSharedWithMe', false, function(rows)
        local options = {}
        if rows and #rows > 0 then
            for _, row in ipairs(rows) do
                local level = Config.Levels[row.level]
                options[#options + 1] = {
                    title = row.label,
                    description = ('Owner: %s • Level %s • %s'):format(row.owner_name or 'Unknown', row.level, level and level.label or 'Warehouse'),
                    icon = 'people-carry-box',
                    onSelect = function()
                        enterWarehouse(row, false)
                    end
                }
            end
        else
            options[#options + 1] = { title = Lang.shared_empty, icon = 'circle-xmark', disabled = true }
        end

        lib.registerContext({ id = 'hh_warehouses_shared', title = Lang.shared_title, menu = 'hh_warehouses_main', options = options })
        lib.showContext('hh_warehouses_shared')
    end)
end

function OpenWarehouseMenu(vehicle)
    lib.callback('hh_warehouses:server:getMine', false, function(row)
        local options = {}

        if row then
            local level = Config.Levels[row.level]
            options[#options + 1] = {
                title = (Lang.enter_title):format(row.label),
                description = (Lang.enter_desc):format(row.level, level and level.label or 'Warehouse'),
                icon = 'door-open',
                onSelect = function()
                    enterWarehouse(row, vehicle)
                end
            }
        else
            options[#options + 1] = {
                title = Lang.buy_title,
                description = (Lang.buy_desc):format(money(Config.Purchase.price)),
                icon = 'sack-dollar',
                disabled = vehicle ~= nil,
                onSelect = function()
                    lib.callback('hh_warehouses:server:buy', false, function(ok, msg, newRow)
                        notify(msg or (ok and Lang.bought or Lang.error), ok and 'success' or 'error')
                        if ok and newRow then
                            OpenWarehouseMenu()
                        end
                    end)
                end
            }
        end

        options[#options + 1] = {
            title = Lang.shared_title,
            description = Lang.shared_desc,
            icon = 'share-nodes',
            disabled = vehicle ~= nil,
            onSelect = openSharedWarehouses
        }

        if vehicle ~= nil and row == nil then
            options[#options].disabled = true
        end

        lib.registerContext({ id = 'hh_warehouses_main', title = Lang.menu_title, options = options })
        lib.showContext('hh_warehouses_main')
    end)
end

RegisterNetEvent('hh_warehouses:client:warpIntoVehicle', function(netId)
    if not netId then return end
    local veh = NetworkGetEntityFromNetworkId(netId)
    if veh and DoesEntityExist(veh) then
        TaskWarpPedIntoVehicle(PlayerPedId(), veh, -1)
    end
end)

RegisterNetEvent('hh_warehouses:client:notify', function(message, ntype)
    notify(message, ntype)
end)


if Config.NPC.respawnCommand and Config.NPC.respawnCommand ~= '' then
    RegisterCommand(Config.NPC.respawnCommand, function()
        spawnBrokerPed()
        notify('Warehouse broker NPC respawned.', 'success')
    end, false)
end

if Config.NPC.teleportCommand and Config.NPC.teleportCommand ~= '' then
    RegisterCommand(Config.NPC.teleportCommand, function()
        local c = Config.NPC.coords
        local zOffset = Config.NPC.spawnZOffset or 0.0
        SetEntityCoords(PlayerPedId(), c.x, c.y, c.z + zOffset + 0.5, false, false, false, false)
        SetEntityHeading(PlayerPedId(), c.w)
        notify(('Teleported to warehouse NPC: %.2f, %.2f, %.2f'):format(c.x, c.y, c.z + zOffset), 'inform')
    end, false)
end

local function nudgeBrokerPed(amount)
    if not warehousePed or not DoesEntityExist(warehousePed) then
        spawnBrokerPed()
        Wait(250)
    end

    if warehousePed and DoesEntityExist(warehousePed) then
        local coords = GetEntityCoords(warehousePed)
        SetEntityCoordsNoOffset(warehousePed, coords.x, coords.y, coords.z + amount, false, false, false)
        FreezeEntityPosition(warehousePed, true)
        notify(('Warehouse broker Z nudged to %.2f. Put this height into Config.NPC.spawnZOffset if it looks right.'):format(coords.z + amount), 'inform')
        print(('^5[hh_warehouses]^7 NPC current coords: vector4(%.4f, %.4f, %.4f, %.4f)'):format(coords.x, coords.y, coords.z + amount, GetEntityHeading(warehousePed)))
    end
end

if Config.NPC.raiseCommand and Config.NPC.raiseCommand ~= '' then
    RegisterCommand(Config.NPC.raiseCommand, function()
        nudgeBrokerPed(0.10)
    end, false)
end

if Config.NPC.lowerCommand and Config.NPC.lowerCommand ~= '' then
    RegisterCommand(Config.NPC.lowerCommand, function()
        nudgeBrokerPed(-0.10)
    end, false)
end

CreateThread(function()
    Wait(750)
    createWarehouseBlip()
    spawnBrokerPed()
    setupParkInZone()
    dbg('client started')
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end

    cleanupInterior()
    deleteBrokerPed()

    if inside then
        TriggerServerEvent('hh_warehouses:server:forceExitOnStop')
        SetEntityCoords(PlayerPedId(), Config.Exit.coords.x, Config.Exit.coords.y, Config.Exit.coords.z, false, false, false, false)
    end
end)

exports('IsPlayerInside', function() return inside end)
exports('isPlayerInside', function() return inside end)
exports('OpenWarehouseMenu', OpenWarehouseMenu)
