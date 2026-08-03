local QBCore = exports['qb-core']:GetCoreObject()

local MOD = 'CARBOOST'

local ActiveContracts = {}
local PlayerToCrew = {}
local Crews = {}
local CrewInvites = {}
local StoreStock = {}
local ContractIndex = {}
local CrewSequence = 0
local OwnershipColumnCache = {}

local ActiveRaces = {}
local PlayerToRace = {}
local RaceSequence = 0

local function log(message)
    print(('[HH][%s] %s'):format(MOD, tostring(message or '')))
end

local function safeIdent(value, fallback)
    if type(value) ~= 'string' then return fallback end
    if value:match('^%w+$') then return value end
    return fallback
end

local function decodeTable(value, fallback)
    if type(value) ~= 'string' or value == '' then return fallback end
    local ok, parsed = pcall(json.decode, value)
    if not ok or type(parsed) ~= 'table' then return fallback end
    return parsed
end

local function encodeTable(value)
    local ok, encoded = pcall(json.encode, value)
    if not ok then return '{}' end
    return encoded
end

local function normalizeVec3(input)
    if type(input) ~= 'table' then return nil end
    local x = tonumber(input.x)
    local y = tonumber(input.y)
    local z = tonumber(input.z)
    if not x or not y or not z then return nil end
    return vector3(x, y, z)
end

local function isPolice(Player)
    if not Player or not Player.PlayerData or not Player.PlayerData.job then return false end
    local job = Player.PlayerData.job
    local name = tostring(job.name or ''):lower()
    local jtype = tostring(job.type or ''):lower()
    local onduty = job.onduty == true
    if not onduty then return false end
    if jtype == 'leo' then return true end
    return Config.PoliceJobs and Config.PoliceJobs[name] == true
end

local function getOnlinePoliceSources()
    local list = {}
    local players = QBCore.Functions.GetQBPlayers()
    for src, Player in pairs(players) do
        if isPolice(Player) then
            list[#list + 1] = tonumber(src)
        end
    end
    return list
end

local function hasLaptop(Player)
    if not Player or not Player.Functions or type(Config.RequiredLaptopItems) ~= 'table' then
        return false
    end
    for i = 1, #Config.RequiredLaptopItems do
        local itemName = tostring(Config.RequiredLaptopItems[i] or '')
        if itemName ~= '' then
            local item = Player.Functions.GetItemByName(itemName)
            if item and tonumber(item.amount or 0) > 0 then
                return true
            end
        end
    end
    return false
end

local function isNearPoint(src, point, radius)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return false end
    local coords = GetEntityCoords(ped)
    if not coords then return false end
    local dist = #(coords - point)
    return dist <= (radius or 2.0)
end

local function getLevelFromXp(xp)
    local amount = math.max(0, math.floor(tonumber(xp) or 0))
    local level = 1
    for lvl, req in pairs(Config.Levels or {}) do
        local numericLevel = tonumber(lvl)
        if numericLevel and amount >= (tonumber(req) or 0) and numericLevel > level then
            level = numericLevel
        end
    end
    return level
end

local function buildContractIndex()
    ContractIndex = {}
    for i = 1, #(Config.Contracts or {}) do
        local row = Config.Contracts[i]
        if type(row) == 'table' and row.key then
            ContractIndex[tostring(row.key)] = row
        end
    end
end

local function resetStoreStock()
    StoreStock = {}
    for i = 1, #(Config.StoreItems or {}) do
        local item = Config.StoreItems[i]
        if item and item.key then
            local stock = math.max(0, math.floor(tonumber(item.stockPerRestart) or 0))
            StoreStock[tostring(item.key)] = stock
        end
    end
end

local function ensureProfile(citizenid)
    if type(citizenid) ~= 'string' or citizenid == '' then return nil end
    local row = MySQL.single.await([[
        SELECT citizenid, display_name, avatar_url, xp, chips, boosts_completed, progress_json, pending_orders_json
        FROM hh_carboost_profiles
        WHERE citizenid = ?
    ]], { citizenid })

    if not row then
        MySQL.insert.await([[
            INSERT INTO hh_carboost_profiles
            (citizenid, display_name, avatar_url, xp, chips, boosts_completed, progress_json, pending_orders_json)
            VALUES (?, ?, ?, 0, 0, 0, '{}', '[]')
        ]], { citizenid, '', '' })
        row = {
            citizenid = citizenid,
            display_name = '',
            avatar_url = '',
            xp = 0,
            chips = 0,
            boosts_completed = 0,
            progress_json = '{}',
            pending_orders_json = '[]'
        }
    end

    row.progress = decodeTable(row.progress_json, {}) or {}
    row.pending_orders = decodeTable(row.pending_orders_json, {}) or {}
    row.level = getLevelFromXp(row.xp)
    return row
end

local function saveProfile(profile)
    if type(profile) ~= 'table' then return end
    local citizenid = tostring(profile.citizenid or '')
    if citizenid == '' then return end

    MySQL.update.await([[
        UPDATE hh_carboost_profiles
        SET display_name = ?, avatar_url = ?, xp = ?, chips = ?, boosts_completed = ?, progress_json = ?, pending_orders_json = ?
        WHERE citizenid = ?
    ]], {
        tostring(profile.display_name or ''),
        tostring(profile.avatar_url or ''),
        math.max(0, math.floor(tonumber(profile.xp) or 0)),
        math.max(0, math.floor(tonumber(profile.chips) or 0)),
        math.max(0, math.floor(tonumber(profile.boosts_completed) or 0)),
        encodeTable(profile.progress or {}),
        encodeTable(profile.pending_orders or {}),
        citizenid
    })
end

local function getContractUnlock(profile, contractCfg)
    if type(profile) ~= 'table' or type(contractCfg) ~= 'table' then
        return false, 'Invalid contract state'
    end

    if type(contractCfg.unlock) ~= 'table' then
        return true, ''
    end

    local reqKey = tostring(contractCfg.unlock.key or '')
    local reqCount = math.max(0, math.floor(tonumber(contractCfg.unlock.count) or 0))
    if reqKey == '' or reqCount <= 0 then
        return true, ''
    end

    local progress = profile.progress or {}
    local have = math.max(0, math.floor(tonumber(progress[reqKey]) or 0))
    if have >= reqCount then
        return true, ''
    end

    return false, ('Requires %d completions of %s'):format(reqCount, reqKey:upper())
end

local function getCrewFromSource(src)
    local crewId = PlayerToCrew[src]
    if not crewId then return nil, nil end
    local crew = Crews[crewId]
    if not crew then
        PlayerToCrew[src] = nil
        return nil, nil
    end
    return crewId, crew
end

local function getCrewMembers(crew)
    local members = {}
    if type(crew) ~= 'table' or type(crew.members) ~= 'table' then return members end
    for src, enabled in pairs(crew.members) do
        if enabled == true then
            members[#members + 1] = tonumber(src)
        end
    end
    table.sort(members)
    return members
end

local function getCrewDataForSource(src)
    local crewId, crew = getCrewFromSource(src)
    if not crewId or not crew then
        return {
            inCrew = false,
            crewId = nil,
            isLeader = false,
            members = {},
            invites = {}
        }
    end

    local members = {}
    for _, memberSrc in ipairs(getCrewMembers(crew)) do
        local playerName = GetPlayerName(memberSrc)
        members[#members + 1] = {
            src = memberSrc,
            name = tostring(playerName or ('ID %s'):format(memberSrc)),
            isLeader = memberSrc == crew.leader
        }
    end

    local inviteRows = {}
    local pending = CrewInvites[src]
    if type(pending) == 'table' then
        for id, invite in pairs(pending) do
            if type(invite) == 'table' then
                inviteRows[#inviteRows + 1] = {
                    crewId = tostring(id),
                    from = tonumber(invite.from or 0),
                    fromName = tostring(GetPlayerName(tonumber(invite.from or 0)) or 'Unknown'),
                    expiresAt = tonumber(invite.expiresAt or 0)
                }
            end
        end
    end

    return {
        inCrew = true,
        crewId = crewId,
        isLeader = crew.leader == src,
        members = members,
        invites = inviteRows
    }
end

local function notifyParty(state, eventName, payload)
    if type(state) ~= 'table' then return end
    local notified = {}
    local members = state.partyMembers or {}
    for i = 1, #members do
        local src = tonumber(members[i])
        if src and src > 0 and not notified[src] then
            TriggerClientEvent(eventName, src, payload)
            notified[src] = true
        end
    end
end

local function clearContractState(state, reason)
    if type(state) ~= 'table' then return end
    local members = state.partyMembers or {}
    local payload = {
        contractId = state.contractId,
        reason = tostring(reason or 'removed')
    }

    for i = 1, #members do
        local src = tonumber(members[i])
        if src and src > 0 then
            if ActiveContracts[src] == state then
                ActiveContracts[src] = nil
            end
            TriggerClientEvent('hh_carboosting:client:contractRemoved', src, payload)
        end
    end

    if type(state.responders) == 'table' then
        for i = 1, #state.responders do
            local policeSrc = tonumber(state.responders[i])
            if policeSrc and policeSrc > 0 then
                TriggerClientEvent('hh_carboosting:client:policeTrackerStop', policeSrc, {
                    contractId = state.contractId
                })
            end
        end
    end
end

local function chooseRandomVehicle(contractKey)
    local pool = Config.VehiclePools and Config.VehiclePools[contractKey] or nil
    if type(pool) ~= 'table' or #pool == 0 then
        return nil
    end

    for _ = 1, 20 do
        local model = tostring(pool[math.random(1, #pool)] or '')
        if model ~= '' then
            local shared = QBCore and QBCore.Shared and QBCore.Shared.Vehicles and QBCore.Shared.Vehicles[model] or nil
            if shared then
                return model
            end
        end
    end

    local fallback = tostring(pool[1] or '')
    if fallback == '' then return nil end
    return fallback
end

local function chooseSearchAreaAndSpawn()
    local areas = Config.SearchAreas or {}
    if #areas == 0 then return nil, nil end
    local area = areas[math.random(1, #areas)]
    if type(area) ~= 'table' then return nil, nil end

    local center = area.center
    local radius = math.max(80.0, tonumber(area.radius) or 180.0)
    if not center then return nil, nil end

    local angle = math.rad(math.random(0, 359))
    local dist = math.random(30, math.floor(radius * 0.9))
    local spawn = vector4(
        center.x + math.cos(angle) * dist,
        center.y + math.sin(angle) * dist,
        center.z,
        math.random(0, 359) + 0.0
    )

    return {
        center = vector3(center.x, center.y, center.z),
        radius = radius
    }, spawn
end

local function randomFloat(minValue, maxValue)
    local minV = tonumber(minValue) or 0.0
    local maxV = tonumber(maxValue) or minV
    if maxV < minV then
        minV, maxV = maxV, minV
    end
    return minV + (maxV - minV) * math.random()
end

local function clamp(value, minValue, maxValue)
    if value < minValue then return minValue end
    if value > maxValue then return maxValue end
    return value
end

local function getBuyerHubLocation()
    if Config.ReturnLocation and Config.ReturnLocation.coords then
        local ret = Config.ReturnLocation
        local heading = tonumber(ret.coords.w or ret.heading) or 180.0
        local radius = tonumber(ret.radius) or 35.0
        return {
            label = tostring(ret.label or 'Boost Return Buyer'),
            radius = radius,
            coords = vector4(ret.coords.x, ret.coords.y, ret.coords.z, heading)
        }
    end

    local hub
    if Config.BuyerHubUseMainHub == true and Config.Hub and Config.Hub.coords then
        hub = {
            label = Config.Hub.label or 'Buyer Hub',
            coords = Config.Hub.coords,
            radius = Config.Hub.radius,
            heading = Config.Hub.heading
        }
    else
        hub = Config.BuyerHub
    end

    if type(hub) ~= 'table' or not hub.coords then
        return nil
    end

    local heading = tonumber(hub.heading) or 180.0
    local radius = tonumber(hub.radius) or 8.0
    return {
        label = tostring(hub.label or 'Buyer Hub'),
        radius = radius,
        coords = vector4(hub.coords.x, hub.coords.y, hub.coords.z, heading)
    }
end

local function buildVehicleIntel(contractCfg)
    local classKey = tostring((contractCfg and contractCfg.class) or 'D'):upper()
    local intelCfg = type(Config.VehicleIntel) == 'table' and Config.VehicleIntel or {}
    local speedByClass = type(intelCfg.classSpeedMph) == 'table' and intelCfg.classSpeedMph or {}
    local multByClass = type(intelCfg.saleValueMultiplier) == 'table' and intelCfg.saleValueMultiplier or {}

    local speedRange = speedByClass[classKey] or speedByClass.D or { min = 110, max = 140 }
    local multRange = multByClass[classKey] or multByClass.D or { min = 0.9, max = 1.2 }

    local topSpeed = math.floor(randomFloat(speedRange.min, speedRange.max) + 0.5)
    local basePayout = math.max(1000, math.floor(tonumber(contractCfg and contractCfg.payout) or 30000))
    local saleValue = math.floor(basePayout * randomFloat(multRange.min, multRange.max) + 0.5)

    local sleeperCfg = type(intelCfg.sleeper) == 'table' and intelCfg.sleeper or {}
    local sleeperChanceMap = type(sleeperCfg.chancePercentByClass) == 'table' and sleeperCfg.chancePercentByClass or {}
    local sleeperChance = tonumber(sleeperChanceMap[classKey]) or 0.0
    local isSleeper = math.random() * 100.0 <= sleeperChance
    local tunerChipInstalled = false

    if isSleeper then
        local sleeperSpeed = sleeperCfg.speedMph or { min = 215, max = 232 }
        local sleeperValue = sleeperCfg.saleValue or { min = 500000, max = 600000 }
        topSpeed = math.floor(randomFloat(sleeperSpeed.min, sleeperSpeed.max) + 0.5)
        saleValue = math.floor(randomFloat(sleeperValue.min, sleeperValue.max) + 0.5)
        tunerChipInstalled = true
    end

    local classTierWeight = ({ D = 1, C = 2, B = 3, A = 4, S = 5, SS = 6 })[classKey] or 1
    local accel = clamp(math.floor(35 + classTierWeight * 9 + math.random(0, 20)), 35, 100)
    local handling = clamp(math.floor(30 + classTierWeight * 8 + math.random(0, 22)), 30, 100)

    if tunerChipInstalled then
        accel = clamp(accel + 15, 35, 100)
        handling = clamp(handling + 8, 30, 100)
    end

    return {
        class = classKey,
        saleValue = math.max(1000, saleValue),
        topSpeedMph = math.max(90, topSpeed),
        isSleeper = isSleeper,
        sleeperLabel = tostring(sleeperCfg.label or 'Sleeper Build'),
        tunerChipInstalled = tunerChipInstalled,
        tunerChipLabel = tostring(sleeperCfg.tunerChipLabel or 'Tuner Chip'),
        performance = {
            acceleration = accel,
            handling = handling
        }
    }
end

local function computeBuyoutDeposit(value)
    local percent = tonumber(Config.BuyoutDepositPercent) or 0.20
    percent = clamp(percent, 0.0, 1.0)
    local amount = math.floor((math.max(0, tonumber(value) or 0) * percent) + 0.5)
    return math.max(0, amount)
end

local function buildContractListForProfile(profile)
    local out = {}
    for i = 1, #(Config.Contracts or {}) do
        local contractCfg = Config.Contracts[i]
        local unlocked, reason = getContractUnlock(profile, contractCfg)
        out[#out + 1] = {
            key = contractCfg.key,
            label = contractCfg.label,
            class = contractCfg.class,
            tier = contractCfg.tier,
            payout = tonumber(contractCfg.payout) or 0,
            chips = tonumber(contractCfg.chips) or 0,
            xp = tonumber(contractCfg.xp) or 0,
            requiredHacks = tonumber(contractCfg.requiredHacks) or 1,
            requiresDualRole = contractCfg.requiresDualRole == true,
            unlocked = unlocked,
            lockReason = reason
        }
    end
    return out
end

local function getActiveContractSummary(state, src)
    if type(state) ~= 'table' then return nil end
    local isOwner = state.ownerSource == src
    return {
        contractId = state.contractId,
        contractKey = state.contractKey,
        contractLabel = state.contractLabel,
        status = state.status,
        isOwner = isOwner,
        vehicleModel = state.vehicleModel,
        hacksDone = state.hacksDone,
        hacksRequired = state.hacksRequired,
        trackerActive = state.trackerActive == true,
        crewId = state.crewId,
        requiresDualRole = state.requiresDualRole == true,
        partyMembers = state.partyMembers,
        searchArea = state.searchArea,
        delivery = state.delivery,
        deliveryLabel = tostring(state.deliveryLabel or 'Buyer Hub'),
        deliveryRadius = math.max(1.0, tonumber(state.deliveryRadius) or 60.0),
        vehicleNetId = state.vehicleNetId,
        class = tostring(state.contractCfg and state.contractCfg.class or ''),
        tier = tonumber(state.contractCfg and state.contractCfg.tier or 0) or 0,
        saleValue = math.max(0, math.floor(tonumber(state.saleValue) or 0)),
        buyoutDepositRequired = math.max(0, math.floor(tonumber(state.buyoutDepositRequired) or 0)),
        keepReserved = state.keepReserved == true,
        keepDepositPaid = math.max(0, math.floor(tonumber(state.keepDepositPaid) or 0)),
        topSpeedMph = math.max(0, math.floor(tonumber(state.topSpeedMph) or 0)),
        isSleeper = state.isSleeper == true,
        sleeperLabel = tostring(state.sleeperLabel or ''),
        tunerChipInstalled = state.tunerChipInstalled == true,
        tunerChipLabel = tostring(state.tunerChipLabel or ''),
        performance = state.performance or { acceleration = 0, handling = 0 }
    }
end

local function upsertContractRecord(state, ownerCid)
    if type(state) ~= 'table' or type(ownerCid) ~= 'string' or ownerCid == '' then
        return nil
    end

    local searchCenter = state.searchArea and state.searchArea.center or nil
    local searchRadius = state.searchArea and state.searchArea.radius or 0.0
    local spawn = state.spawn
    local delivery = state.delivery

    local insertId = MySQL.insert.await([[
        INSERT INTO hh_carboost_contracts
        (owner_cid, contract_key, vehicle_model, search_x, search_y, search_z, search_radius, spawn_x, spawn_y, spawn_z, spawn_w, delivery_x, delivery_y, delivery_z, delivery_w, status, crew_id)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    ]], {
        ownerCid,
        tostring(state.contractKey),
        tostring(state.vehicleModel),
        searchCenter and searchCenter.x or 0.0,
        searchCenter and searchCenter.y or 0.0,
        searchCenter and searchCenter.z or 0.0,
        tonumber(searchRadius) or 0.0,
        spawn and spawn.x or 0.0,
        spawn and spawn.y or 0.0,
        spawn and spawn.z or 0.0,
        spawn and spawn.w or 0.0,
        delivery and delivery.x or 0.0,
        delivery and delivery.y or 0.0,
        delivery and delivery.z or 0.0,
        delivery and delivery.w or 0.0,
        tostring(state.status or 'offered'),
        tostring(state.crewId or '')
    })

    return tonumber(insertId)
end

local function updateContractStatus(contractId, status)
    local id = tonumber(contractId)
    if not id then return end
    MySQL.update.await('UPDATE hh_carboost_contracts SET status = ? WHERE id = ?', {
        tostring(status or 'unknown'),
        id
    })
end

local function createCrewIfMissing(src)
    local existingId, existing = getCrewFromSource(src)
    if existingId and existing then
        return existingId, existing
    end

    CrewSequence = CrewSequence + 1
    local crewId = ('crew_%d_%d'):format(os.time(), CrewSequence)
    Crews[crewId] = {
        id = crewId,
        leader = src,
        members = { [src] = true }
    }
    PlayerToCrew[src] = crewId
    return crewId, Crews[crewId]
end

local function rebuildPartyMembers(ownerSrc, crewId)
    local members = {}
    if crewId and Crews[crewId] then
        for src, enabled in pairs(Crews[crewId].members or {}) do
            if enabled == true then
                members[#members + 1] = tonumber(src)
            end
        end
    else
        members[#members + 1] = ownerSrc
    end

    table.sort(members)
    if #members == 0 then
        members[#members + 1] = ownerSrc
    end
    return members
end

local function createContractForOwner(ownerSrc, contractKey, bypassChecks)
    local src = tonumber(ownerSrc)
    if not src or src <= 0 then
        return false, 'Invalid source'
    end

    local Player = QBCore.Functions.GetPlayer(src)
    if not Player or not Player.PlayerData then
        return false, 'Player not found'
    end

    local active = ActiveContracts[src]
    if active then
        return false, 'You already have an active boost'
    end

    local cfg = ContractIndex[tostring(contractKey or '')]
    if not cfg then
        return false, 'Unknown contract key'
    end

    local profile = ensureProfile(Player.PlayerData.citizenid)
    if not profile then
        return false, 'Profile unavailable'
    end

    if bypassChecks ~= true then
        if not hasLaptop(Player) then
            return false, 'You need a car boosting laptop'
        end

        local officers = getOnlinePoliceSources()
        if #officers < math.max(1, tonumber(Config.MinPoliceResponders) or 4) then
            return false, ('Need at least %d on-duty police'):format(math.max(1, tonumber(Config.MinPoliceResponders) or 4))
        end

        local unlocked, reason = getContractUnlock(profile, cfg)
        if not unlocked then
            return false, reason or 'Contract locked'
        end
    end

    local vehicleModel = chooseRandomVehicle(cfg.key)
    if not vehicleModel then
        return false, 'No configured vehicle pool for this contract'
    end

    local searchArea, spawn = chooseSearchAreaAndSpawn()
    if not searchArea or not spawn then
        return false, 'Search area configuration missing'
    end

    local buyerHub = getBuyerHubLocation()
    if not buyerHub or not buyerHub.coords then
        return false, 'Buyer hub configuration missing'
    end

    local intel = buildVehicleIntel(cfg)
    local buyoutDepositRequired = computeBuyoutDeposit(intel.saleValue)

    local crewId, crew = getCrewFromSource(src)
    if not crewId or not crew then
        crewId, crew = createCrewIfMissing(src)
    end

    if crew.leader ~= src then
        return false, 'Only crew leader can request contracts'
    end

    local partyMembers = rebuildPartyMembers(src, crewId)
    local responders = getOnlinePoliceSources()

    local contractState = {
        contractId = 0,
        ownerSource = src,
        ownerCitizenId = Player.PlayerData.citizenid,
        contractKey = cfg.key,
        contractLabel = cfg.label,
        status = 'offered',
        createdAt = os.time(),
        startedAt = 0,
        timeoutAt = os.time() + math.max(300, tonumber(Config.ContractTimeoutSeconds) or 1800),
        contractCfg = cfg,
        payout = tonumber(cfg.payout) or 0,
        chips = tonumber(cfg.chips) or 0,
        xp = tonumber(cfg.xp) or 0,
        hacksRequired = math.max(1, math.floor(tonumber(cfg.requiredHacks) or 1)),
        hacksDone = 0,
        trackerActive = false,
        vehicleModel = vehicleModel,
        vehicleLocated = false,
        vehicleNetId = nil,
        searchArea = {
            center = vector3(searchArea.center.x, searchArea.center.y, searchArea.center.z),
            radius = searchArea.radius
        },
        spawn = vector4(spawn.x, spawn.y, spawn.z, spawn.w),
        delivery = vector4(buyerHub.coords.x, buyerHub.coords.y, buyerHub.coords.z, buyerHub.coords.w),
        deliveryLabel = buyerHub.label,
        deliveryRadius = tonumber(buyerHub.radius) or 35.0,
        responders = responders,
        requiresDualRole = cfg.requiresDualRole == true,
        crewId = crewId,
        partyMembers = partyMembers,
        saleValue = intel.saleValue,
        buyoutDepositRequired = buyoutDepositRequired,
        keepReserved = false,
        keepDepositPaid = 0,
        topSpeedMph = intel.topSpeedMph,
        isSleeper = intel.isSleeper == true,
        sleeperLabel = intel.sleeperLabel,
        tunerChipInstalled = intel.tunerChipInstalled == true,
        tunerChipLabel = intel.tunerChipLabel,
        performance = intel.performance or { acceleration = 0, handling = 0 }
    }

    local contractId = upsertContractRecord(contractState, Player.PlayerData.citizenid)
    contractState.contractId = contractId or 0

    for i = 1, #partyMembers do
        local memberSrc = partyMembers[i]
        ActiveContracts[memberSrc] = contractState
    end

    for i = 1, #partyMembers do
        local memberSrc = tonumber(partyMembers[i])
        if memberSrc and memberSrc > 0 then
            TriggerClientEvent('hh_carboosting:client:contractCreated', memberSrc, {
                success = true,
                message = 'Contract generated',
                data = getActiveContractSummary(contractState, memberSrc)
            })
        end
    end

    return true, 'Contract generated', contractState
end

QBCore.Functions.CreateCallback('hh_carboosting:server:getMenuData', function(source, cb)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player or not Player.PlayerData then
        cb({ success = false, message = 'Player unavailable', data = nil })
        return
    end

    local profile = ensureProfile(Player.PlayerData.citizenid)
    if not profile then
        cb({ success = false, message = 'Profile unavailable', data = nil })
        return
    end

    profile.level = getLevelFromXp(profile.xp)
    local state = ActiveContracts[src]

    cb({
        success = true,
        message = 'ok',
        data = {
            profile = {
                citizenid = profile.citizenid,
                displayName = tostring(profile.display_name or ''),
                avatarUrl = tostring(profile.avatar_url or ''),
                xp = tonumber(profile.xp) or 0,
                level = profile.level,
                chips = tonumber(profile.chips) or 0,
                boostsCompleted = tonumber(profile.boosts_completed) or 0,
                progress = profile.progress
            },
            hasLaptop = hasLaptop(Player),
            contracts = buildContractListForProfile(profile),
            activeContract = getActiveContractSummary(state, src),
            crew = getCrewDataForSource(src),
            isAdmin = QBCore.Functions.HasPermission(src, 'admin') or QBCore.Functions.HasPermission(src, 'god')
        }
    })
end)

QBCore.Functions.CreateCallback('hh_carboosting:server:getStoreData', function(source, cb)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player or not Player.PlayerData then
        cb({ success = false, message = 'Player unavailable', data = nil })
        return
    end

    local profile = ensureProfile(Player.PlayerData.citizenid)
    if not profile then
        cb({ success = false, message = 'Profile unavailable', data = nil })
        return
    end

    local rows = {}
    for i = 1, #(Config.StoreItems or {}) do
        local item = Config.StoreItems[i]
        rows[#rows + 1] = {
            key = item.key,
            label = item.label,
            item = item.item,
            amount = tonumber(item.amount) or 1,
            cost = tonumber(item.cost) or 0,
            stock = math.max(0, math.floor(tonumber(StoreStock[item.key]) or 0))
        }
    end

    cb({
        success = true,
        message = 'ok',
        data = {
            chips = tonumber(profile.chips) or 0,
            items = rows,
            pendingOrders = profile.pending_orders or {}
        }
    })
end)

QBCore.Functions.CreateCallback('hh_carboosting:server:getHistory', function(source, cb)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player or not Player.PlayerData then
        cb({ success = false, message = 'Player unavailable', data = {} })
        return
    end

    local rows = MySQL.query.await([[
        SELECT contract_key, vehicle_model, payout, chips, xp_gain, hacks_required, hacks_completed, completion_seconds, failed, created_at
        FROM hh_carboost_history
        WHERE citizenid = ?
        ORDER BY id DESC
        LIMIT 40
    ]], { Player.PlayerData.citizenid }) or {}

    cb({ success = true, message = 'ok', data = rows })
end)

QBCore.Functions.CreateCallback('hh_carboosting:server:getLeaderboard', function(_, cb)
    local rows = MySQL.query.await([[
        SELECT citizenid, display_name, avatar_url, xp, chips, boosts_completed
        FROM hh_carboost_profiles
        ORDER BY boosts_completed DESC, xp DESC
        LIMIT 25
    ]]) or {}

    for i = 1, #rows do
        rows[i].level = getLevelFromXp(rows[i].xp)
    end

    cb({ success = true, message = 'ok', data = rows })
end)

RegisterNetEvent('hh_carboosting:server:updateProfile', function(displayName, avatarUrl)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player or not Player.PlayerData then return end

    local profile = ensureProfile(Player.PlayerData.citizenid)
    if not profile then return end

    local safeDisplay = tostring(displayName or '')
    local safeAvatar = tostring(avatarUrl or '')

    if #safeDisplay > 32 then safeDisplay = safeDisplay:sub(1, 32) end
    if #safeAvatar > 255 then safeAvatar = safeAvatar:sub(1, 255) end

    profile.display_name = safeDisplay
    profile.avatar_url = safeAvatar
    saveProfile(profile)

    TriggerClientEvent('QBCore:Notify', src, 'Boost profile updated.', 'success')
end)

RegisterNetEvent('hh_carboosting:server:createCrew', function()
    local src = source
    local _, existing = getCrewFromSource(src)
    if existing then
        TriggerClientEvent('QBCore:Notify', src, 'Crew already active.', 'error')
        return
    end

    createCrewIfMissing(src)
    TriggerClientEvent('QBCore:Notify', src, 'Crew created. Invite your team.', 'success')
end)

RegisterNetEvent('hh_carboosting:server:inviteCrew', function(targetSrc)
    local src = source
    local target = tonumber(targetSrc)
    if not target or target <= 0 or GetPlayerName(target) == nil then
        TriggerClientEvent('QBCore:Notify', src, 'Invalid target player.', 'error')
        return
    end

    local crewId, crew = getCrewFromSource(src)
    if not crewId or not crew then
        crewId, crew = createCrewIfMissing(src)
    end

    if crew.leader ~= src then
        TriggerClientEvent('QBCore:Notify', src, 'Only crew leader can invite.', 'error')
        return
    end

    if crew.members[target] == true then
        TriggerClientEvent('QBCore:Notify', src, 'Player already in your crew.', 'error')
        return
    end

    local count = #getCrewMembers(crew)
    if count >= math.max(1, tonumber(Config.MaxCrewMembers) or 4) then
        TriggerClientEvent('QBCore:Notify', src, 'Crew is already full.', 'error')
        return
    end

    CrewInvites[target] = CrewInvites[target] or {}
    CrewInvites[target][crewId] = {
        from = src,
        expiresAt = os.time() + 120
    }

    TriggerClientEvent('hh_carboosting:client:crewInvite', target, {
        crewId = crewId,
        from = src,
        fromName = tostring(GetPlayerName(src) or ('ID %s'):format(src)),
        expiresAt = os.time() + 120
    })

    TriggerClientEvent('QBCore:Notify', src, 'Crew invite sent.', 'success')
end)

RegisterNetEvent('hh_carboosting:server:respondCrewInvite', function(crewId, accepted)
    local src = source
    local id = tostring(crewId or '')
    if id == '' then return end

    local invites = CrewInvites[src]
    local invite = invites and invites[id] or nil
    if not invite then
        TriggerClientEvent('QBCore:Notify', src, 'Crew invite not found.', 'error')
        return
    end

    if os.time() > tonumber(invite.expiresAt or 0) then
        invites[id] = nil
        TriggerClientEvent('QBCore:Notify', src, 'Crew invite expired.', 'error')
        return
    end

    invites[id] = nil

    if accepted ~= true then
        TriggerClientEvent('QBCore:Notify', src, 'Crew invite declined.', 'primary')
        return
    end

    local crew = Crews[id]
    if not crew then
        TriggerClientEvent('QBCore:Notify', src, 'Crew no longer exists.', 'error')
        return
    end

    local count = #getCrewMembers(crew)
    if count >= math.max(1, tonumber(Config.MaxCrewMembers) or 4) then
        TriggerClientEvent('QBCore:Notify', src, 'Crew is full.', 'error')
        return
    end

    crew.members[src] = true
    PlayerToCrew[src] = id

    TriggerClientEvent('QBCore:Notify', src, 'Joined crew.', 'success')
    TriggerClientEvent('QBCore:Notify', crew.leader, ('%s joined your crew.'):format(GetPlayerName(src) or ('ID %s'):format(src)), 'success')
end)

RegisterNetEvent('hh_carboosting:server:leaveCrew', function()
    local src = source
    local crewId, crew = getCrewFromSource(src)
    if not crewId or not crew then
        TriggerClientEvent('QBCore:Notify', src, 'You are not in a crew.', 'error')
        return
    end

    if ActiveContracts[src] then
        TriggerClientEvent('QBCore:Notify', src, 'Cannot leave crew during active boost.', 'error')
        return
    end

    crew.members[src] = nil
    PlayerToCrew[src] = nil

    local members = getCrewMembers(crew)
    if #members == 0 then
        Crews[crewId] = nil
    elseif crew.leader == src then
        crew.leader = members[1]
        TriggerClientEvent('QBCore:Notify', crew.leader, 'You are now crew leader.', 'primary')
    end

    TriggerClientEvent('QBCore:Notify', src, 'You left the crew.', 'success')
end)

RegisterNetEvent('hh_carboosting:server:requestContract', function(contractKey)
    local src = source

    if Config.RequireHubForRequests == true and Config.Hub and Config.Hub.coords then
        local radius = tonumber(Config.Hub.radius) or 2.0
        if not isNearPoint(src, Config.Hub.coords, radius) then
            TriggerClientEvent('QBCore:Notify', src, 'You must be at the Signal Exchange to request contracts.', 'error')
            return
        end
    end

    local ok, message = createContractForOwner(src, contractKey, false)
    if not ok then
        TriggerClientEvent('QBCore:Notify', src, tostring(message or 'Unable to generate contract.'), 'error')
    else
        TriggerClientEvent('QBCore:Notify', src, tostring(message or 'Contract generated.'), 'success')
    end
end)

RegisterNetEvent('hh_carboosting:server:reserveKeepOption', function(contractId)
    local src = source
    local state = ActiveContracts[src]
    if not state then
        TriggerClientEvent('QBCore:Notify', src, 'No active contract.', 'error')
        return
    end

    if state.ownerSource ~= src then
        TriggerClientEvent('QBCore:Notify', src, 'Only contract owner can reserve buyout.', 'error')
        return
    end

    if tonumber(contractId) ~= tonumber(state.contractId) then
        TriggerClientEvent('QBCore:Notify', src, 'Contract mismatch.', 'error')
        return
    end

    if state.status ~= 'offered' then
        TriggerClientEvent('QBCore:Notify', src, 'Buyout deposit must be paid before boost starts.', 'error')
        return
    end

    if state.keepReserved == true then
        TriggerClientEvent('QBCore:Notify', src, 'Buyout deposit already paid.', 'error')
        return
    end

    local deposit = math.max(0, math.floor(tonumber(state.buyoutDepositRequired) or 0))
    if deposit <= 0 then
        TriggerClientEvent('QBCore:Notify', src, 'This contract cannot be reserved for buyout.', 'error')
        return
    end

    local Player = QBCore.Functions.GetPlayer(src)
    if not Player or not Player.PlayerData then return end

    local account = tostring(Config.BuyoutDepositAccount or Config.RewardAccount or 'bank')
    local removed = Player.Functions.RemoveMoney(account, deposit, 'hh-carboost-buyout-deposit')
    if removed ~= true then
        TriggerClientEvent('QBCore:Notify', src, ('Not enough %s for deposit ($%s).'):format(account, deposit), 'error')
        return
    end

    state.keepReserved = true
    state.keepDepositPaid = deposit

    notifyParty(state, 'hh_carboosting:client:contractUpdated', {
        success = true,
        message = 'Buyout deposit paid',
        data = {
            contractId = state.contractId,
            keepReserved = state.keepReserved,
            keepDepositPaid = state.keepDepositPaid
        }
    })

    TriggerClientEvent('QBCore:Notify', src, ('Deposit paid: $%s. Complete this boost to keep the car.'):format(deposit), 'success')
end)

RegisterNetEvent('hh_carboosting:server:startContract', function(contractId)
    local src = source
    local state = ActiveContracts[src]
    if not state then
        TriggerClientEvent('QBCore:Notify', src, 'No active contract found.', 'error')
        return
    end

    if state.ownerSource ~= src then
        TriggerClientEvent('QBCore:Notify', src, 'Only contract owner can start it.', 'error')
        return
    end

    if tonumber(contractId) ~= tonumber(state.contractId) then
        TriggerClientEvent('QBCore:Notify', src, 'Contract mismatch.', 'error')
        return
    end

    if state.status ~= 'offered' then
        TriggerClientEvent('QBCore:Notify', src, 'Contract already started.', 'error')
        return
    end

    if state.requiresDualRole == true and #state.partyMembers < 2 then
        TriggerClientEvent('QBCore:Notify', src, 'High-class contract requires at least 2 crew members.', 'error')
        return
    end

    local officers = getOnlinePoliceSources()
    if #officers < math.max(1, tonumber(Config.MinPoliceResponders) or 4) then
        TriggerClientEvent('QBCore:Notify', src, ('Need %d police online to start.'):format(math.max(1, tonumber(Config.MinPoliceResponders) or 4)), 'error')
        return
    end

    state.status = 'active'
    state.startedAt = os.time()
    state.trackerActive = true
    state.timeoutAt = os.time() + math.max(300, tonumber(Config.ContractTimeoutSeconds) or 1800)
    updateContractStatus(state.contractId, 'active')

    local minResponders = math.max(1, tonumber(Config.MinPoliceResponders) or 4)
    state.responders = {}
    for i = 1, #officers do
        if #state.responders >= minResponders then break end
        state.responders[#state.responders + 1] = officers[i]
    end

    notifyParty(state, 'hh_carboosting:client:contractUpdated', {
        success = true,
        message = 'Contract started',
        data = {
            contractId = state.contractId,
            status = state.status,
            startedAt = state.startedAt,
            trackerActive = state.trackerActive,
            hacksDone = state.hacksDone,
            hacksRequired = state.hacksRequired,
            keepReserved = state.keepReserved == true,
            keepDepositPaid = state.keepDepositPaid,
            saleValue = state.saleValue,
            topSpeedMph = state.topSpeedMph,
            isSleeper = state.isSleeper == true
        }
    })

    for i = 1, #state.responders do
        local policeSrc = state.responders[i]
        TriggerClientEvent('hh_carboosting:client:policeTrackerStart', policeSrc, {
            contractId = state.contractId,
            class = state.contractCfg.class,
            tier = state.contractCfg.tier,
            model = state.vehicleModel
        })
    end

    TriggerClientEvent('QBCore:Notify', src, ('Boost started. Track, hack, then deliver to %s.'):format(tostring(state.deliveryLabel or 'Buyer Hub')), 'success')
end)

RegisterNetEvent('hh_carboosting:server:transferContract', function(targetSrc)
    local src = source
    local target = tonumber(targetSrc)
    if not target or target <= 0 then
        TriggerClientEvent('QBCore:Notify', src, 'Invalid transfer target.', 'error')
        return
    end

    local state = ActiveContracts[src]
    if not state or state.ownerSource ~= src then
        TriggerClientEvent('QBCore:Notify', src, 'You are not contract owner.', 'error')
        return
    end

    if state.status ~= 'offered' then
        TriggerClientEvent('QBCore:Notify', src, 'Can only transfer before contract start.', 'error')
        return
    end

    if state.keepReserved == true then
        TriggerClientEvent('QBCore:Notify', src, 'Cannot transfer after paying buyout deposit.', 'error')
        return
    end

    local allowed = false
    for i = 1, #state.partyMembers do
        if state.partyMembers[i] == target then
            allowed = true
            break
        end
    end

    if not allowed then
        TriggerClientEvent('QBCore:Notify', src, 'Target must be in your crew.', 'error')
        return
    end

    local targetPlayer = QBCore.Functions.GetPlayer(target)
    if not targetPlayer or not targetPlayer.PlayerData then
        TriggerClientEvent('QBCore:Notify', src, 'Target player unavailable.', 'error')
        return
    end

    state.ownerSource = target
    state.ownerCitizenId = targetPlayer.PlayerData.citizenid
    MySQL.update.await('UPDATE hh_carboost_contracts SET owner_cid = ? WHERE id = ?', {
        state.ownerCitizenId,
        state.contractId
    })

    notifyParty(state, 'hh_carboosting:client:contractUpdated', {
        success = true,
        message = 'Contract ownership transferred',
        data = {
            contractId = state.contractId,
            ownerSource = state.ownerSource,
            ownerName = tostring(GetPlayerName(state.ownerSource) or ('ID %s'):format(state.ownerSource))
        }
    })
end)

RegisterNetEvent('hh_carboosting:server:vehicleLocated', function(contractId, vehicleNetId)
    local src = source
    local state = ActiveContracts[src]
    if not state then return end
    if tonumber(contractId) ~= tonumber(state.contractId) then return end
    if state.status ~= 'active' then return end

    state.vehicleLocated = true
    state.vehicleNetId = tonumber(vehicleNetId) or 0

    notifyParty(state, 'hh_carboosting:client:contractUpdated', {
        success = true,
        message = 'Vehicle located',
        data = {
            contractId = state.contractId,
            vehicleLocated = true,
            vehicleNetId = state.vehicleNetId
        }
    })
end)

RegisterNetEvent('hh_carboosting:server:recordHackResult', function(contractId, success)
    local src = source
    local state = ActiveContracts[src]
    if not state then return end
    if tonumber(contractId) ~= tonumber(state.contractId) then return end
    if state.status ~= 'active' then return end
    if state.trackerActive ~= true then return end

    local Player = QBCore.Functions.GetPlayer(src)
    if not Player or not Player.PlayerData then return end
    if not hasLaptop(Player) then
        TriggerClientEvent('QBCore:Notify', src, 'You need a car boosting laptop to hack.', 'error')
        return
    end

    local isSuccess = success == true
    if isSuccess then
        state.hacksDone = math.min(state.hacksRequired, state.hacksDone + 1)
        if state.hacksDone >= state.hacksRequired then
            state.trackerActive = false
            for i = 1, #(state.responders or {}) do
                local policeSrc = state.responders[i]
                TriggerClientEvent('hh_carboosting:client:policeTrackerStop', policeSrc, {
                    contractId = state.contractId
                })
            end
        end
    end

    notifyParty(state, 'hh_carboosting:client:contractUpdated', {
        success = true,
        message = isSuccess and 'Hack successful' or 'Hack failed',
        data = {
            contractId = state.contractId,
            trackerActive = state.trackerActive,
            hacksDone = state.hacksDone,
            hacksRequired = state.hacksRequired
        }
    })
end)

RegisterNetEvent('hh_carboosting:server:trackerPing', function(contractId, coords, speed)
    local src = source
    local state = ActiveContracts[src]
    if not state then return end
    if tonumber(contractId) ~= tonumber(state.contractId) then return end
    if state.status ~= 'active' or state.trackerActive ~= true then return end

    local pos = normalizeVec3(coords)
    if not pos then return end

    local payload = {
        contractId = state.contractId,
        coords = { x = pos.x, y = pos.y, z = pos.z },
        speed = math.max(0, math.floor(tonumber(speed) or 0)),
        model = state.vehicleModel,
        class = state.contractCfg.class,
        tier = state.contractCfg.tier
    }

    for i = 1, #(state.responders or {}) do
        local policeSrc = state.responders[i]
        TriggerClientEvent('hh_carboosting:client:policeTrackerPing', policeSrc, payload)
    end
end)

local function getOwnershipColumnMap()
    local cfg = type(Config.VehicleOwnership) == 'table' and Config.VehicleOwnership or {}
    local tableName = safeIdent(cfg.table, 'player_vehicles')
    if OwnershipColumnCache[tableName] then
        return tableName, OwnershipColumnCache[tableName]
    end

    local rows = MySQL.query.await([[
        SELECT COLUMN_NAME
        FROM INFORMATION_SCHEMA.COLUMNS
        WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = ?
    ]], { tableName }) or {}

    local columnMap = {}
    for i = 1, #rows do
        local name = tostring(rows[i].COLUMN_NAME or ''):lower()
        if name ~= '' then
            columnMap[name] = rows[i].COLUMN_NAME
        end
    end

    OwnershipColumnCache[tableName] = columnMap
    return tableName, columnMap
end

local function upsertOwnedVehicleRecord(ownerPlayer, state, vehicleEntity, deliveryData)
    local cfg = type(Config.VehicleOwnership) == 'table' and Config.VehicleOwnership or {}
    if cfg.enabled ~= true then
        return false, 'Vehicle ownership disabled'
    end
    if not ownerPlayer or not ownerPlayer.PlayerData then
        return false, 'Owner unavailable'
    end
    if not vehicleEntity or vehicleEntity == 0 then
        return false, 'Vehicle entity missing'
    end

    local tableName, colMap = getOwnershipColumnMap()
    if next(colMap or {}) == nil then
        return false, ('No columns found in %s'):format(tableName)
    end

    local function resolveColumn(configName, fallback)
        local configured = safeIdent(cfg[configName], fallback)
        return colMap[(configured or ''):lower()]
    end

    local plateCol = resolveColumn('plateColumn', 'plate')
    local cidCol = resolveColumn('citizenIdColumn', 'citizenid')
    local licenseCol = resolveColumn('licenseColumn', 'license')
    local modelCol = resolveColumn('modelColumn', 'vehicle')
    local hashCol = resolveColumn('hashColumn', 'hash')
    local modsCol = resolveColumn('modsColumn', 'mods')
    local stateCol = resolveColumn('stateColumn', 'state')
    local storedCol = resolveColumn('storedColumn', 'stored')
    local garageCol = resolveColumn('garageColumn', 'garage')
    local fuelCol = resolveColumn('fuelColumn', 'fuel')
    local engineCol = resolveColumn('engineColumn', 'engine')
    local bodyCol = resolveColumn('bodyColumn', 'body')

    if not plateCol or not cidCol then
        return false, 'Ownership table missing plate/citizenid columns'
    end

    local plate = tostring(GetVehicleNumberPlateText(vehicleEntity) or ''):match('^%s*(.-)%s*$') or ''
    if plate == '' then
        return false, 'Vehicle plate missing'
    end

    local props = type(deliveryData) == 'table' and deliveryData.props or nil
    local modsJson = type(props) == 'table' and encodeTable(props) or encodeTable({
        model = tostring(state.vehicleModel or ''),
        performance = state.performance or {},
        sleeper = state.isSleeper == true,
        topSpeedMph = tonumber(state.topSpeedMph) or 0,
        tunerChipInstalled = state.tunerChipInstalled == true
    })

    local cid = tostring(ownerPlayer.PlayerData.citizenid or '')
    local license = tostring(ownerPlayer.PlayerData.license or '')
    local model = tostring(state.vehicleModel or '')
    local hash = joaat(model)
    local garage = tostring(cfg.defaultGarage or 'pillboxgarage')

    local exists = MySQL.single.await(
        ('SELECT %s FROM %s WHERE %s = ? LIMIT 1'):format(plateCol, tableName, plateCol),
        { plate }
    )

    if exists then
        local setParts = {}
        local params = {}
        local function addSet(col, value)
            if col then
                setParts[#setParts + 1] = ('%s = ?'):format(col)
                params[#params + 1] = value
            end
        end

        addSet(cidCol, cid)
        addSet(licenseCol, license)
        addSet(modelCol, model)
        addSet(hashCol, hash)
        addSet(modsCol, modsJson)
        addSet(stateCol, 1)
        addSet(storedCol, 1)
        addSet(garageCol, garage)
        addSet(fuelCol, 100.0)
        addSet(engineCol, 1000.0)
        addSet(bodyCol, 1000.0)

        if #setParts == 0 then
            return false, 'No ownership columns available to update'
        end

        params[#params + 1] = plate
        local updated = MySQL.update.await(
            ('UPDATE %s SET %s WHERE %s = ?'):format(tableName, table.concat(setParts, ', '), plateCol),
            params
        )
        return (tonumber(updated) or 0) > 0, nil
    end

    local columns = {}
    local params = {}
    local function addInsert(col, value)
        if col then
            columns[#columns + 1] = col
            params[#params + 1] = value
        end
    end

    addInsert(plateCol, plate)
    addInsert(cidCol, cid)
    addInsert(licenseCol, license)
    addInsert(modelCol, model)
    addInsert(hashCol, hash)
    addInsert(modsCol, modsJson)
    addInsert(stateCol, 1)
    addInsert(storedCol, 1)
    addInsert(garageCol, garage)
    addInsert(fuelCol, 100.0)
    addInsert(engineCol, 1000.0)
    addInsert(bodyCol, 1000.0)

    local placeholders = {}
    for i = 1, #columns do
        placeholders[i] = '?'
    end

    if #columns == 0 then
        return false, 'No ownership columns available to insert'
    end

    local inserted = MySQL.insert.await(
        ('INSERT INTO %s (%s) VALUES (%s)'):format(tableName, table.concat(columns, ', '), table.concat(placeholders, ', ')),
        params
    )

    return inserted ~= nil, nil
end

local function completeContract(src, state, deliveryData)
    if type(state) ~= 'table' then return false, 'Invalid contract' end

    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then
        return false, 'Player ped unavailable'
    end

    local vehicle = GetVehiclePedIsIn(ped, false)
    if not vehicle or vehicle == 0 then
        return false, 'Drive the boost vehicle into the buyer hub.'
    end

    if GetPedInVehicleSeat(vehicle, -1) ~= ped then
        return false, 'Only the driver can deliver the boost vehicle.'
    end

    local model = GetEntityModel(vehicle)
    if model ~= joaat(tostring(state.vehicleModel or '')) then
        return false, 'This is not the target boost vehicle.'
    end

    if state.keepReserved == true and src ~= state.ownerSource then
        return false, 'Contract owner must deliver this vehicle to claim buyout.'
    end

    local coords = GetEntityCoords(ped)
    local deliveryVec = vector3(state.delivery.x, state.delivery.y, state.delivery.z)
    local deliveryRadius = math.max(1.0, tonumber(state.deliveryRadius) or 35.0)
    if #(coords - deliveryVec) > deliveryRadius then
        return false, ('You are not at the %s.'):format(tostring(state.deliveryLabel or 'buyer hub'))
    end

    if state.hacksDone < state.hacksRequired then
        return false, 'Finish all hacks before delivery.'
    end

    if state.trackerActive then
        return false, 'Tracker still active.'
    end

    local members = state.partyMembers or {}
    local online = {}
    for i = 1, #members do
        local memberSrc = tonumber(members[i])
        if memberSrc and memberSrc > 0 then
            local memberPlayer = QBCore.Functions.GetPlayer(memberSrc)
            if memberPlayer and memberPlayer.PlayerData then
                online[#online + 1] = { src = memberSrc, Player = memberPlayer }
            end
        end
    end

    if #online == 0 then
        return false, 'No eligible party members online.'
    end

    local totalPayout = state.keepReserved == true and 0 or math.max(0, math.floor(tonumber(state.saleValue or state.payout) or 0))
    local splitPay = #online > 0 and math.floor(totalPayout / #online) or 0
    local splitChips = math.max(1, math.floor((tonumber(state.chips) or 0) / #online))
    local splitXp = math.max(1, math.floor((tonumber(state.xp) or 0) / #online))

    local ownerPlayer = QBCore.Functions.GetPlayer(state.ownerSource)
    local keptVehicle = false
    local keepFailureReason = nil
    if state.keepReserved == true then
        local ok, err = upsertOwnedVehicleRecord(ownerPlayer, state, vehicle, deliveryData)
        keptVehicle = ok == true
        keepFailureReason = err
        if keptVehicle then
            TriggerClientEvent('vehiclekeys:client:SetOwner', state.ownerSource, tostring(GetVehicleNumberPlateText(vehicle) or ''))
        end
    end

    for i = 1, #online do
        local row = online[i]
        local profile = ensureProfile(row.Player.PlayerData.citizenid)
        if profile then
            local previousLevel = getLevelFromXp(profile.xp)
            profile.xp = math.max(0, math.floor(tonumber(profile.xp) or 0) + splitXp)
            profile.chips = math.max(0, math.floor(tonumber(profile.chips) or 0) + splitChips)
            profile.boosts_completed = math.max(0, math.floor(tonumber(profile.boosts_completed) or 0) + 1)
            profile.progress = profile.progress or {}
            profile.progress[state.contractKey] = math.max(0, math.floor(tonumber(profile.progress[state.contractKey]) or 0) + 1)
            saveProfile(profile)

            if splitPay > 0 then
                row.Player.Functions.AddMoney(Config.RewardAccount or 'cash', splitPay, 'hh-carboosting-payout')
            end

            local newLevel = getLevelFromXp(profile.xp)
            TriggerClientEvent('hh_carboosting:client:contractCompleted', row.src, {
                contractId = state.contractId,
                payout = splitPay,
                chips = splitChips,
                xp = splitXp,
                levelBefore = previousLevel,
                levelAfter = newLevel,
                contractLabel = state.contractLabel,
                vehicleModel = state.vehicleModel,
                saleValue = state.saleValue,
                topSpeedMph = state.topSpeedMph,
                isSleeper = state.isSleeper == true,
                keptVehicle = keptVehicle == true and row.src == state.ownerSource
            })

            MySQL.insert.await([[
                INSERT INTO hh_carboost_history
                (citizenid, contract_key, vehicle_model, payout, chips, xp_gain, hacks_required, hacks_completed, completion_seconds, failed)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 0)
            ]], {
                row.Player.PlayerData.citizenid,
                state.contractKey,
                state.vehicleModel,
                splitPay,
                splitChips,
                splitXp,
                state.hacksRequired,
                state.hacksDone,
                math.max(0, os.time() - math.max(1, tonumber(state.startedAt) or os.time()))
            })
        end
    end

    if state.keepReserved == true then
        if keptVehicle then
            TriggerClientEvent('QBCore:Notify', state.ownerSource, 'Buyout complete: vehicle transferred to your garage.', 'success')
        else
            local refundAmount = math.max(0, math.floor(tonumber(state.keepDepositPaid) or 0))
            if refundAmount > 0 and ownerPlayer and ownerPlayer.PlayerData then
                local account = tostring(Config.BuyoutDepositAccount or Config.RewardAccount or 'bank')
                ownerPlayer.Functions.AddMoney(account, refundAmount, 'hh-carboost-buyout-refund-failed')
            end
            TriggerClientEvent('QBCore:Notify', state.ownerSource, ('Buyout failed, deposit refunded. (%s)'):format(tostring(keepFailureReason or 'ownership write failed')), 'error')
        end
    end

    updateContractStatus(state.contractId, 'completed')
    clearContractState(state, 'completed')

    if state.keepReserved == true and keptVehicle then
        return true, 'Boost completed. Vehicle kept.'
    end

    return true, 'Boost completed and sold to buyer.'
end

RegisterNetEvent('hh_carboosting:server:completeDelivery', function(contractId, deliveryData)
    local src = source
    local state = ActiveContracts[src]
    if not state then
        TriggerClientEvent('QBCore:Notify', src, 'No active contract.', 'error')
        return
    end

    if tonumber(contractId) ~= tonumber(state.contractId) then
        TriggerClientEvent('QBCore:Notify', src, 'Contract mismatch.', 'error')
        return
    end

    local ok, message = completeContract(src, state, deliveryData)
    if not ok then
        TriggerClientEvent('QBCore:Notify', src, tostring(message or 'Delivery failed.'), 'error')
        return
    end

    TriggerClientEvent('QBCore:Notify', src, tostring(message or 'Boost completed.'), 'success')
end)

RegisterNetEvent('hh_carboosting:server:cancelContract', function(contractId)
    local src = source
    local state = ActiveContracts[src]
    if not state then
        TriggerClientEvent('QBCore:Notify', src, 'No active contract.', 'error')
        return
    end

    if state.ownerSource ~= src then
        TriggerClientEvent('QBCore:Notify', src, 'Only owner can cancel contract.', 'error')
        return
    end

    if tonumber(contractId) ~= tonumber(state.contractId) then
        TriggerClientEvent('QBCore:Notify', src, 'Contract mismatch.', 'error')
        return
    end

    if state.keepReserved == true and state.status == 'offered' then
        local deposit = math.max(0, math.floor(tonumber(state.keepDepositPaid) or 0))
        if deposit > 0 then
            local Player = QBCore.Functions.GetPlayer(src)
            if Player and Player.PlayerData then
                local account = tostring(Config.BuyoutDepositAccount or Config.RewardAccount or 'bank')
                Player.Functions.AddMoney(account, deposit, 'hh-carboost-buyout-refund')
                TriggerClientEvent('QBCore:Notify', src, ('Buyout deposit refunded: $%s'):format(deposit), 'primary')
            end
        end
        state.keepReserved = false
        state.keepDepositPaid = 0
    end

    updateContractStatus(state.contractId, 'cancelled')
    clearContractState(state, 'cancelled')
    TriggerClientEvent('QBCore:Notify', src, 'Contract cancelled.', 'primary')
end)

RegisterNetEvent('hh_carboosting:server:purchaseStoreItem', function(itemKey)
    local src = source
    local key = tostring(itemKey or '')
    if key == '' then return end

    if Config.RequireHubForStorePurchase == true and Config.Hub and Config.Hub.coords then
        local radius = tonumber(Config.Hub.radius) or 2.0
        if not isNearPoint(src, Config.Hub.coords, radius) then
            TriggerClientEvent('QBCore:Notify', src, 'You must be at the Signal Exchange to place store orders.', 'error')
            return
        end
    end

    local Player = QBCore.Functions.GetPlayer(src)
    if not Player or not Player.PlayerData then return end

    local profile = ensureProfile(Player.PlayerData.citizenid)
    if not profile then return end

    local cfg
    for i = 1, #(Config.StoreItems or {}) do
        if tostring(Config.StoreItems[i].key) == key then
            cfg = Config.StoreItems[i]
            break
        end
    end

    if not cfg then
        TriggerClientEvent('QBCore:Notify', src, 'Unknown store item.', 'error')
        return
    end

    local stock = math.max(0, math.floor(tonumber(StoreStock[key]) or 0))
    if stock <= 0 then
        TriggerClientEvent('QBCore:Notify', src, 'Item is out of stock.', 'error')
        return
    end

    local cost = math.max(0, math.floor(tonumber(cfg.cost) or 0))
    if (tonumber(profile.chips) or 0) < cost then
        TriggerClientEvent('QBCore:Notify', src, 'Not enough Boost Chips.', 'error')
        return
    end

    profile.chips = math.max(0, math.floor(tonumber(profile.chips) or 0) - cost)
    StoreStock[key] = stock - 1

    profile.pending_orders = profile.pending_orders or {}
    profile.pending_orders[#profile.pending_orders + 1] = {
        item = tostring(cfg.item),
        amount = math.max(1, math.floor(tonumber(cfg.amount) or 1)),
        label = tostring(cfg.label or cfg.item),
        orderedAt = os.time()
    }

    saveProfile(profile)
    TriggerClientEvent('QBCore:Notify', src, ('Order queued: %s. Pick it up at the dead drop.'):format(cfg.label), 'success')
end)

RegisterNetEvent('hh_carboosting:server:collectStoreOrders', function()
    local src = source

    if Config.RequireStorePickupForCollect == true and Config.StorePickup and Config.StorePickup.coords then
        local radius = tonumber(Config.StorePickup.radius) or 2.0
        if not isNearPoint(src, Config.StorePickup.coords, radius + 0.5) then
            TriggerClientEvent('QBCore:Notify', src, 'You must be at the dead drop locker to collect orders.', 'error')
            return
        end
    end

    local Player = QBCore.Functions.GetPlayer(src)
    if not Player or not Player.PlayerData then return end

    local profile = ensureProfile(Player.PlayerData.citizenid)
    if not profile then return end

    local pending = profile.pending_orders or {}
    if #pending == 0 then
        TriggerClientEvent('QBCore:Notify', src, 'No pending orders.', 'error')
        return
    end

    local remaining = {}
    local delivered = 0

    for i = 1, #pending do
        local order = pending[i]
        local itemName = tostring(order.item or '')
        local amount = math.max(1, math.floor(tonumber(order.amount) or 1))
        if itemName ~= '' then
            local ok = Player.Functions.AddItem(itemName, amount)
            if ok then
                delivered = delivered + 1
                TriggerClientEvent('inventory:client:ItemBox', src, QBCore.Shared.Items[itemName], 'add')
            else
                remaining[#remaining + 1] = order
            end
        end
    end

    profile.pending_orders = remaining
    saveProfile(profile)

    if delivered > 0 then
        TriggerClientEvent('QBCore:Notify', src, ('Collected %d store order(s).'):format(delivered), 'success')
    else
        TriggerClientEvent('QBCore:Notify', src, 'Inventory full. Could not collect orders.', 'error')
    end
end)

local function sanitizePlate(value)
    local plate = tostring(value or ''):upper()
    plate = plate:match('^%s*(.-)%s*$') or plate
    if #plate > 12 then
        plate = plate:sub(1, 12)
    end
    return plate
end

local function getRaceConfig()
    return type(Config.Racing) == 'table' and Config.Racing or {}
end

local function isRaceUnlocked(profile)
    local cfg = getRaceConfig()
    local unlockLevel = math.max(1, math.floor(tonumber(cfg.unlockLevel) or 8))
    local level = getLevelFromXp(profile and profile.xp or 0)
    return level >= unlockLevel, unlockLevel, level
end

local function chooseRaceTrack()
    local cfg = getRaceConfig()
    local tracks = cfg.tracks or {}
    if type(tracks) ~= 'table' or #tracks == 0 then return nil end
    local row = tracks[math.random(1, #tracks)]
    if type(row) ~= 'table' then return nil end
    if type(row.start) ~= 'userdata' and type(row.start) ~= 'table' then return nil end
    if type(row.finish) ~= 'userdata' and type(row.finish) ~= 'table' then return nil end
    return row
end

local function getDriverVehicleInfo(src)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return nil end
    local veh = GetVehiclePedIsIn(ped, false)
    if not veh or veh == 0 then return nil end
    if GetPedInVehicleSeat(veh, -1) ~= ped then
        return nil
    end
    local plate = sanitizePlate(GetVehicleNumberPlateText(veh))
    local model = GetEntityModel(veh)
    return {
        plate = plate,
        model = model
    }
end

local function ownsVehiclePlate(citizenid, plate)
    local cfg = getRaceConfig()
    local tableName = safeIdent(cfg.vehicleTable, 'player_vehicles')
    local plateCol = safeIdent(cfg.plateColumn, 'plate')
    local cidCol = safeIdent(cfg.citizenIdColumn, 'citizenid')

    local row = MySQL.single.await(
        ('SELECT %s FROM %s WHERE %s = ? AND %s = ? LIMIT 1'):format(plateCol, tableName, plateCol, cidCol),
        { plate, citizenid }
    )
    return row ~= nil
end

local function transferVehicleOwnership(plate, winnerCid, winnerLicense)
    local cfg = getRaceConfig()
    if cfg.transferOwnership ~= true then
        return false, 'Ownership transfer disabled'
    end

    local tableName = safeIdent(cfg.vehicleTable, 'player_vehicles')
    local plateCol = safeIdent(cfg.plateColumn, 'plate')
    local cidCol = safeIdent(cfg.citizenIdColumn, 'citizenid')
    local licCol = safeIdent(cfg.licenseColumn, '')

    local updated
    if licCol ~= '' then
        updated = MySQL.update.await(
            ('UPDATE %s SET %s = ?, %s = ? WHERE %s = ?'):format(tableName, cidCol, licCol, plateCol),
            { winnerCid, winnerLicense, plate }
        )
    else
        updated = MySQL.update.await(
            ('UPDATE %s SET %s = ? WHERE %s = ?'):format(tableName, cidCol, plateCol),
            { winnerCid, plate }
        )
    end
    return (tonumber(updated) or 0) > 0
end

local function clearRaceState(race, message)
    if type(race) ~= 'table' then return end
    ActiveRaces[race.raceId] = nil
    PlayerToRace[race.hostSrc] = nil
    PlayerToRace[race.targetSrc] = nil

    TriggerClientEvent('hh_carboosting:client:raceCancelled', race.hostSrc, { raceId = race.raceId, message = message or 'Race cancelled' })
    TriggerClientEvent('hh_carboosting:client:raceCancelled', race.targetSrc, { raceId = race.raceId, message = message or 'Race cancelled' })
end

local function finishRace(race, winnerSrc, message)
    if type(race) ~= 'table' then return end
    if race.status == 'finished' then return end
    race.status = 'finished'

    local loserSrc = (winnerSrc == race.hostSrc) and race.targetSrc or race.hostSrc
    local winnerPlayer = QBCore.Functions.GetPlayer(winnerSrc)
    local loserPlayer = QBCore.Functions.GetPlayer(loserSrc)

    local winnerCid = winnerPlayer and winnerPlayer.PlayerData and winnerPlayer.PlayerData.citizenid or ''
    local loserCid = loserPlayer and loserPlayer.PlayerData and loserPlayer.PlayerData.citizenid or ''
    local winnerLicense = winnerPlayer and winnerPlayer.PlayerData and winnerPlayer.PlayerData.license or ''

    local transferred = false
    if winnerCid ~= '' and winnerLicense ~= '' and race.loserPlate and race.loserPlate ~= '' then
        transferred = transferVehicleOwnership(race.loserPlate, winnerCid, winnerLicense) == true
    end

    if transferred then
        TriggerClientEvent('vehiclekeys:client:SetOwner', winnerSrc, race.loserPlate)
    end

    if winnerCid ~= '' and loserCid ~= '' then
        MySQL.insert.await([[
            INSERT INTO hh_carboost_race_history
            (winner_cid, loser_cid, winner_plate, loser_plate, track_key, created_at)
            VALUES (?, ?, ?, ?, ?, CURRENT_TIMESTAMP)
        ]], { winnerCid, loserCid, tostring(race.winnerPlate or ''), tostring(race.loserPlate or ''), tostring(race.trackKey or '') })
    end

    ActiveRaces[race.raceId] = nil
    PlayerToRace[race.hostSrc] = nil
    PlayerToRace[race.targetSrc] = nil

    TriggerClientEvent('hh_carboosting:client:raceResult', race.hostSrc, { raceId = race.raceId, message = message or 'Race finished' })
    TriggerClientEvent('hh_carboosting:client:raceResult', race.targetSrc, { raceId = race.raceId, message = message or 'Race finished' })

    if transferred and winnerPlayer and loserPlayer then
        TriggerClientEvent('QBCore:Notify', winnerSrc, ('Pink slip won: %s'):format(tostring(race.loserPlate)), 'success')
        TriggerClientEvent('QBCore:Notify', loserSrc, ('Pink slip lost: %s'):format(tostring(race.loserPlate)), 'error')
    end
end

RegisterNetEvent('hh_carboosting:server:raceChallenge', function(targetSrc)
    local src = source
    local target = tonumber(targetSrc)
    if not target or target <= 0 or GetPlayerName(target) == nil then
        TriggerClientEvent('QBCore:Notify', src, 'Invalid race target.', 'error')
        return
    end

    local cfg = getRaceConfig()
    if cfg.enabled ~= true then
        TriggerClientEvent('QBCore:Notify', src, 'Racing is disabled.', 'error')
        return
    end

    if ActiveContracts[src] or ActiveContracts[target] then
        TriggerClientEvent('QBCore:Notify', src, 'Cannot start pinkslip races during boosting.', 'error')
        return
    end

    if PlayerToRace[src] or PlayerToRace[target] then
        TriggerClientEvent('QBCore:Notify', src, 'One of you is already in a race.', 'error')
        return
    end

    local Player = QBCore.Functions.GetPlayer(src)
    if not Player or not Player.PlayerData then return end
    local profile = ensureProfile(Player.PlayerData.citizenid)
    if not profile then return end

    local unlocked, reqLevel, haveLevel = isRaceUnlocked(profile)
    if not unlocked then
        TriggerClientEvent('QBCore:Notify', src, ('Racing unlocks at level %d (you are %d).'):format(reqLevel, haveLevel), 'error')
        return
    end

    local info = getDriverVehicleInfo(src)
    if not info or info.plate == '' then
        TriggerClientEvent('QBCore:Notify', src, 'You must be driving your pinkslip vehicle.', 'error')
        return
    end

    if not ownsVehiclePlate(Player.PlayerData.citizenid, info.plate) then
        TriggerClientEvent('QBCore:Notify', src, 'You do not own this vehicle (cannot pinkslip).', 'error')
        return
    end

    local track = chooseRaceTrack()
    if not track then
        TriggerClientEvent('QBCore:Notify', src, 'No race tracks configured.', 'error')
        return
    end

    RaceSequence = RaceSequence + 1
    local raceId = RaceSequence

    local race = {
        raceId = raceId,
        status = 'invited',
        trackKey = tostring(track.key or ''),
        trackLabel = tostring(track.label or 'Pinkslip Race'),
        start = track.start,
        finish = track.finish,
        hostSrc = src,
        targetSrc = target,
        hostPlate = info.plate,
        winnerPlate = info.plate,
        loserPlate = '',
        invitedAt = os.time()
    }

    ActiveRaces[raceId] = race
    PlayerToRace[src] = raceId
    PlayerToRace[target] = raceId

    TriggerClientEvent('hh_carboosting:client:raceInvite', target, {
        raceId = raceId,
        fromName = tostring(GetPlayerName(src) or ('ID %s'):format(src)),
        trackLabel = race.trackLabel
    })

    TriggerClientEvent('QBCore:Notify', src, 'Pinkslip challenge sent.', 'success')
end)

RegisterNetEvent('hh_carboosting:server:raceRespond', function(raceId, accepted)
    local src = source
    local id = tonumber(raceId) or 0
    local race = ActiveRaces[id]
    if not race then return end
    if src ~= race.targetSrc then return end
    if race.status ~= 'invited' then return end

    if os.time() - (tonumber(race.invitedAt) or 0) > 60 then
        clearRaceState(race, 'Race invite expired')
        return
    end

    if accepted ~= true then
        clearRaceState(race, 'Race declined')
        TriggerClientEvent('QBCore:Notify', race.hostSrc, 'Race declined.', 'error')
        return
    end

    if ActiveContracts[race.hostSrc] or ActiveContracts[race.targetSrc] then
        clearRaceState(race, 'Boosting started')
        return
    end

    local Player = QBCore.Functions.GetPlayer(src)
    if not Player or not Player.PlayerData then
        clearRaceState(race, 'Target unavailable')
        return
    end

    local profile = ensureProfile(Player.PlayerData.citizenid)
    local unlocked = isRaceUnlocked(profile)
    if unlocked ~= true then
        TriggerClientEvent('QBCore:Notify', src, 'You have not unlocked pinkslip racing yet.', 'error')
        clearRaceState(race, 'Target locked')
        return
    end

    local info = getDriverVehicleInfo(src)
    if not info or info.plate == '' then
        TriggerClientEvent('QBCore:Notify', src, 'You must be driving your pinkslip vehicle to accept.', 'error')
        return
    end

    if not ownsVehiclePlate(Player.PlayerData.citizenid, info.plate) then
        TriggerClientEvent('QBCore:Notify', src, 'You do not own this vehicle (cannot pinkslip).', 'error')
        return
    end

    race.status = 'running'
    race.targetPlate = info.plate

    local countdown = math.max(3, math.floor(tonumber(getRaceConfig().countdownSeconds) or 8))
    local maxSeconds = math.max(30, math.floor(tonumber(getRaceConfig().maxRaceSeconds) or 300))

    TriggerClientEvent('hh_carboosting:client:raceStarting', race.hostSrc, {
        raceId = id,
        trackLabel = race.trackLabel,
        start = { x = race.start.x, y = race.start.y, z = race.start.z, w = race.start.w },
        finish = { x = race.finish.x, y = race.finish.y, z = race.finish.z },
        countdownSeconds = countdown,
        maxRaceSeconds = maxSeconds
    })

    TriggerClientEvent('hh_carboosting:client:raceStarting', race.targetSrc, {
        raceId = id,
        trackLabel = race.trackLabel,
        start = { x = race.start.x, y = race.start.y, z = race.start.z, w = race.start.w },
        finish = { x = race.finish.x, y = race.finish.y, z = race.finish.z },
        countdownSeconds = countdown,
        maxRaceSeconds = maxSeconds
    })

    TriggerClientEvent('QBCore:Notify', race.hostSrc, 'Race accepted. Get ready!', 'primary')
    TriggerClientEvent('QBCore:Notify', race.targetSrc, 'Race accepted. Get ready!', 'primary')
end)

RegisterNetEvent('hh_carboosting:server:raceFinish', function(raceId, coords)
    local src = source
    local id = tonumber(raceId) or 0
    local race = ActiveRaces[id]
    if not race then return end
    if race.status ~= 'running' then return end
    if src ~= race.hostSrc and src ~= race.targetSrc then return end

    local cfg = getRaceConfig()
    local finishRadius = tonumber(cfg.finishRadius) or 20.0
    local pos = normalizeVec3(coords)
    if not pos then return end

    local finish = vector3(race.finish.x, race.finish.y, race.finish.z)
    if #(pos - finish) > finishRadius then
        TriggerClientEvent('QBCore:Notify', src, 'Finish validation failed.', 'error')
        return
    end

    local vehInfo = getDriverVehicleInfo(src)
    if not vehInfo or vehInfo.plate == '' then
        TriggerClientEvent('QBCore:Notify', src, 'You must finish while driving your staked vehicle.', 'error')
        return
    end

    local expectedPlate = (src == race.hostSrc) and race.hostPlate or race.targetPlate
    if sanitizePlate(vehInfo.plate) ~= sanitizePlate(expectedPlate) then
        TriggerClientEvent('QBCore:Notify', src, 'Wrong vehicle for this pinkslip race.', 'error')
        return
    end

    local winner = src
    local loser = (src == race.hostSrc) and race.targetSrc or race.hostSrc

    race.winnerPlate = (winner == race.hostSrc) and race.hostPlate or race.targetPlate
    race.loserPlate = (winner == race.hostSrc) and race.targetPlate or race.hostPlate

    finishRace(race, winner, ('Winner: %s'):format(tostring(GetPlayerName(winner) or winner)))
    TriggerClientEvent('QBCore:Notify', loser, 'You lost the pinkslip race.', 'error')
end)

RegisterNetEvent('hh_carboosting:server:raceForfeit', function(raceId)
    local src = source
    local id = tonumber(raceId) or 0
    local race = ActiveRaces[id]
    if not race then return end
    if race.status ~= 'running' then return end
    if src ~= race.hostSrc and src ~= race.targetSrc then return end

    local winner = (src == race.hostSrc) and race.targetSrc or race.hostSrc
    race.winnerPlate = (winner == race.hostSrc) and race.hostPlate or race.targetPlate
    race.loserPlate = (winner == race.hostSrc) and race.targetPlate or race.hostPlate
    finishRace(race, winner, 'Race ended by forfeit')
end)

local function hasAdminPermission(src)
    if src == 0 then return true end
    return (QBCore.Functions.HasPermission(src, 'admin') or QBCore.Functions.HasPermission(src, 'god')) == true
end

RegisterNetEvent('hh_carboosting:server:adminAdjustPlayer', function(targetSrc, xpDelta, chipsDelta)
    local src = source
    if not hasAdminPermission(src) then
        TriggerClientEvent('QBCore:Notify', src, 'No permission.', 'error')
        return
    end

    local target = tonumber(targetSrc)
    local targetPlayer = target and QBCore.Functions.GetPlayer(target) or nil
    if not targetPlayer or not targetPlayer.PlayerData then
        TriggerClientEvent('QBCore:Notify', src, 'Target unavailable.', 'error')
        return
    end

    local profile = ensureProfile(targetPlayer.PlayerData.citizenid)
    if not profile then
        TriggerClientEvent('QBCore:Notify', src, 'Profile unavailable.', 'error')
        return
    end

    profile.xp = math.max(0, math.floor(tonumber(profile.xp) or 0) + math.floor(tonumber(xpDelta) or 0))
    profile.chips = math.max(0, math.floor(tonumber(profile.chips) or 0) + math.floor(tonumber(chipsDelta) or 0))
    saveProfile(profile)

    TriggerClientEvent('QBCore:Notify', src, 'Admin adjustment applied.', 'success')
    TriggerClientEvent('QBCore:Notify', target, 'Your boost profile was adjusted by admin.', 'primary')
end)

RegisterNetEvent('hh_carboosting:server:adminGiveContract', function(targetSrc, contractKey)
    local src = source
    if not hasAdminPermission(src) then
        TriggerClientEvent('QBCore:Notify', src, 'No permission.', 'error')
        return
    end

    local target = tonumber(targetSrc)
    if not target or target <= 0 then
        TriggerClientEvent('QBCore:Notify', src, 'Invalid target id.', 'error')
        return
    end

    local ok, message = createContractForOwner(target, contractKey, true)
    if not ok then
        TriggerClientEvent('QBCore:Notify', src, tostring(message or 'Failed to grant contract'), 'error')
        return
    end

    TriggerClientEvent('QBCore:Notify', src, 'Contract granted.', 'success')
    TriggerClientEvent('QBCore:Notify', target, 'Admin granted you a boost contract.', 'success')
end)

RegisterNetEvent('hh_carboosting:server:adminGenerateForAll', function(contractKey)
    local src = source
    if not hasAdminPermission(src) then
        TriggerClientEvent('QBCore:Notify', src, 'No permission.', 'error')
        return
    end

    local players = QBCore.Functions.GetQBPlayers()
    local generated = 0
    for playerSrc, Player in pairs(players) do
        if Player and Player.PlayerData and not ActiveContracts[playerSrc] then
            local ok = createContractForOwner(playerSrc, contractKey, true)
            if ok then
                generated = generated + 1
            end
        end
    end

    TriggerClientEvent('QBCore:Notify', src, ('Generated %d contracts.'):format(generated), 'success')
end)

RegisterCommand(Config.Commands.openMenu or 'boost', function(source)
    if source <= 0 then return end
    TriggerClientEvent('hh_carboosting:client:openMenu', source)
end, false)

RegisterCommand(Config.Commands.openMenuAlias or 'carboost', function(source)
    if source <= 0 then return end
    TriggerClientEvent('hh_carboosting:client:openMenu', source)
end, false)

RegisterCommand(Config.Commands.adminMenu or 'boostadmin', function(source)
    if source <= 0 then return end
    if not hasAdminPermission(source) then
        TriggerClientEvent('QBCore:Notify', source, 'No permission.', 'error')
        return
    end
    TriggerClientEvent('hh_carboosting:client:openAdminHelp', source)
end, false)

AddEventHandler('playerDropped', function()
    local src = source

    local raceId = PlayerToRace[src]
    if raceId then
        local race = ActiveRaces[raceId]
        if race and race.status == 'running' then
            local winner = (src == race.hostSrc) and race.targetSrc or race.hostSrc
            race.winnerPlate = (winner == race.hostSrc) and race.hostPlate or race.targetPlate
            race.loserPlate = (winner == race.hostSrc) and race.targetPlate or race.hostPlate
            finishRace(race, winner, 'Opponent disconnected')
        elseif race then
            clearRaceState(race, 'Opponent disconnected')
        end
    end
    local state = ActiveContracts[src]
    if state and state.ownerSource == src then
        updateContractStatus(state.contractId, 'failed')
        clearContractState(state, 'owner_dropped')
    else
        ActiveContracts[src] = nil
    end

    local crewId, crew = getCrewFromSource(src)
    if crewId and crew then
        crew.members[src] = nil
        PlayerToCrew[src] = nil
        local members = getCrewMembers(crew)
        if #members == 0 then
            Crews[crewId] = nil
        elseif crew.leader == src then
            crew.leader = members[1]
        end
    end

    CrewInvites[src] = nil
end)

CreateThread(function()
    while true do
        Wait(15000)
        local now = os.time()
        local visited = {}
        for src, state in pairs(ActiveContracts) do
            if type(state) == 'table' and not visited[state] then
                visited[state] = true
                if now > math.max(1, tonumber(state.timeoutAt) or 0) then
                    updateContractStatus(state.contractId, 'failed')
                    clearContractState(state, 'timed_out')
                end
            end
        end

        for target, invites in pairs(CrewInvites) do
            if type(invites) == 'table' then
                for crewId, invite in pairs(invites) do
                    if type(invite) == 'table' and now > math.max(0, tonumber(invite.expiresAt) or 0) then
                        invites[crewId] = nil
                    end
                end
            end
        end
    end
end)

AddEventHandler('onResourceStart', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end

    buildContractIndex()
    resetStoreStock()

    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS hh_carboost_profiles (
            citizenid VARCHAR(64) PRIMARY KEY,
            display_name VARCHAR(64) NOT NULL DEFAULT '',
            avatar_url VARCHAR(255) NOT NULL DEFAULT '',
            xp INT NOT NULL DEFAULT 0,
            chips INT NOT NULL DEFAULT 0,
            boosts_completed INT NOT NULL DEFAULT 0,
            progress_json LONGTEXT NULL,
            pending_orders_json LONGTEXT NULL,
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
            updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
        )
    ]])

    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS hh_carboost_history (
            id BIGINT PRIMARY KEY AUTO_INCREMENT,
            citizenid VARCHAR(64) NOT NULL,
            contract_key VARCHAR(16) NOT NULL,
            vehicle_model VARCHAR(64) NOT NULL,
            payout INT NOT NULL DEFAULT 0,
            chips INT NOT NULL DEFAULT 0,
            xp_gain INT NOT NULL DEFAULT 0,
            hacks_required INT NOT NULL DEFAULT 0,
            hacks_completed INT NOT NULL DEFAULT 0,
            completion_seconds INT NOT NULL DEFAULT 0,
            failed TINYINT NOT NULL DEFAULT 0,
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
            INDEX idx_hh_carboost_history_cid (citizenid)
        )
    ]])

    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS hh_carboost_contracts (
            id BIGINT PRIMARY KEY AUTO_INCREMENT,
            owner_cid VARCHAR(64) NOT NULL,
            contract_key VARCHAR(16) NOT NULL,
            vehicle_model VARCHAR(64) NOT NULL,
            search_x DOUBLE NOT NULL,
            search_y DOUBLE NOT NULL,
            search_z DOUBLE NOT NULL,
            search_radius DOUBLE NOT NULL,
            spawn_x DOUBLE NOT NULL,
            spawn_y DOUBLE NOT NULL,
            spawn_z DOUBLE NOT NULL,
            spawn_w DOUBLE NOT NULL,
            delivery_x DOUBLE NOT NULL,
            delivery_y DOUBLE NOT NULL,
            delivery_z DOUBLE NOT NULL,
            delivery_w DOUBLE NOT NULL,
            status VARCHAR(16) NOT NULL DEFAULT 'offered',
            crew_id VARCHAR(64) NOT NULL DEFAULT '',
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
            accepted_at TIMESTAMP NULL,
            completed_at TIMESTAMP NULL,
            INDEX idx_hh_carboost_contracts_owner (owner_cid),
            INDEX idx_hh_carboost_contracts_status (status)
        )
    ]])

    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS hh_carboost_race_history (
            id BIGINT PRIMARY KEY AUTO_INCREMENT,
            winner_cid VARCHAR(64) NOT NULL,
            loser_cid VARCHAR(64) NOT NULL,
            winner_plate VARCHAR(16) NOT NULL,
            loser_plate VARCHAR(16) NOT NULL,
            track_key VARCHAR(64) NOT NULL DEFAULT '',
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
            INDEX idx_hh_carboost_race_history_winner (winner_cid),
            INDEX idx_hh_carboost_race_history_loser (loser_cid)
        )
    ]])

    MySQL.query.await("UPDATE hh_carboost_contracts SET status = 'failed' WHERE status IN ('offered', 'active')")

    log('Resource started and schema ensured.')
end)
