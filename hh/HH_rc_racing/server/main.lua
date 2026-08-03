local QBCore = exports['qb-core']:GetCoreObject()

local races = {}
local playerRace = {}
local raceIdSeed = 1000

local function debugLog(message)
    if Config.Debug then
        print(('[HH_rc_racing] %s'):format(message))
    end
end

local function notify(target, message, notifyType, length)
    TriggerClientEvent('QBCore:Notify', target, message, notifyType or 'primary', length or 6000)
end

local function notifyRace(race, message, notifyType, length)
    for src in pairs(race.participants) do
        notify(src, message, notifyType, length)
    end
end

local function getPlayer(src)
    return QBCore.Functions.GetPlayer(src)
end

local function getPlayerName(src)
    local player = getPlayer(src)
    if not player then
        return ('ID %s'):format(src)
    end

    local charinfo = player.PlayerData and player.PlayerData.charinfo
    if charinfo and charinfo.firstname and charinfo.lastname then
        return (('%s %s'):format(charinfo.firstname, charinfo.lastname))
    end

    return GetPlayerName(src) or ('ID %s'):format(src)
end

local function tableCount(tbl)
    local count = 0
    for _ in pairs(tbl) do
        count = count + 1
    end
    return count
end

local function formatMs(ms)
    local total = math.max(0, math.floor(ms or 0))
    local minutes = math.floor(total / 60000)
    local seconds = math.floor((total % 60000) / 1000)
    local millis = total % 1000
    return ('%02d:%02d.%03d'):format(minutes, seconds, millis)
end

local function removeRaceMappings(raceId)
    local race = races[raceId]
    if not race then return end
    for src in pairs(race.participants) do
        if playerRace[src] == raceId then
            playerRace[src] = nil
        end
    end
end

local function getTrack(trackKey)
    if not trackKey then return nil end
    return Config.Tracks[tostring(trackKey):lower()]
end

local function clampEntryFee(amount)
    local defaultFee = Config.EntryFee.default or 0
    local minFee = Config.EntryFee.minimum or 0
    local maxFee = Config.EntryFee.maximum or defaultFee
    local value = tonumber(amount) or defaultFee
    value = math.floor(value)
    if value < minFee then value = minFee end
    if value > maxFee then value = maxFee end
    return value
end

local function tryTakeEntryFee(src, amount)
    if amount <= 0 then return true end
    local player = getPlayer(src)
    if not player then return false end

    local preferred = Config.EntryFeeAccount or 'bank'
    if player.Functions.RemoveMoney(preferred, amount, 'rc-race-entry') then
        return true
    end
    if preferred ~= 'cash' and player.Functions.RemoveMoney('cash', amount, 'rc-race-entry-fallback') then
        return true
    end
    if preferred ~= 'bank' and player.Functions.RemoveMoney('bank', amount, 'rc-race-entry-fallback') then
        return true
    end
    return false
end

local function giveMoney(src, amount, reason)
    if amount <= 0 then return false end
    local player = getPlayer(src)
    if not player then return false end
    return player.Functions.AddMoney(Config.RewardAccount or 'cash', amount, reason or 'rc-race-payout')
end

local function getRaceOrNotify(src, raceIdArg)
    local raceId = tonumber(raceIdArg)
    if not raceId then
        notify(src, 'Invalid race ID.', 'error')
        return nil
    end

    local race = races[raceId]
    if not race then
        notify(src, ('Race #%d not found.'):format(raceId), 'error')
        return nil
    end
    return race, raceId
end

local function cleanupRace(raceId)
    removeRaceMappings(raceId)
    races[raceId] = nil
end

local function finaliseRace(raceId, reason)
    local race = races[raceId]
    if not race or race.finalised then return end
    race.finalised = true
    race.state = 'finished'

    local results = {}
    for src, info in pairs(race.participants) do
        if info.finished and info.finishMs then
            results[#results + 1] = {
                src = src,
                name = info.name,
                ms = info.finishMs
            }
        end
    end

    table.sort(results, function(a, b)
        if a.ms == b.ms then
            return a.src < b.src
        end
        return a.ms < b.ms
    end)

    local totalPot = race.pot
    if #results > 0 then
        totalPot = totalPot + (Config.BaseWinnerBonus or 0)
    end

    local payoutInfo = {}
    for place = 1, math.min(3, #results) do
        local percent = Config.PayoutPercents[place] or 0
        local payout = math.floor(totalPot * percent)
        if payout > 0 and giveMoney(results[place].src, payout, ('rc-race-place-%d'):format(place)) then
            payoutInfo[#payoutInfo + 1] = ('#%d %s $%d'):format(place, results[place].name, payout)
            notify(results[place].src, ('You placed #%d and won $%d!'):format(place, payout), 'success', 9000)
        end
    end

    local winnerLine = (#results > 0 and ('Winner: %s (%s)'):format(results[1].name, formatMs(results[1].ms))) or 'No finishers'
    local payoutLine = (#payoutInfo > 0 and table.concat(payoutInfo, ' | ')) or 'No payouts'
    notifyRace(race, ('RC race #%d ended (%s). %s'):format(raceId, reason or 'finished', winnerLine), 'primary', 9000)
    notifyRace(race, payoutLine, 'primary', 9000)

    for src in pairs(race.participants) do
        TriggerClientEvent('hh_rc_racing:client:raceEnded', src, raceId, reason or 'finished')
    end

    debugLog(('Race #%d finalised. reason=%s participants=%d finishers=%d'):format(
        raceId,
        tostring(reason),
        tableCount(race.participants),
        #results
    ))

    cleanupRace(raceId)
end

local function getFirstParticipantSource(race)
    for _, src in ipairs(race.participantOrder) do
        if race.participants[src] then
            return src
        end
    end
    return nil
end

local function removeParticipantFromRace(raceId, src, options)
    local race = races[raceId]
    if not race or not race.participants[src] then return end
    options = options or {}

    local info = race.participants[src]
    race.participants[src] = nil
    if playerRace[src] == raceId then
        playerRace[src] = nil
    end

    for i = #race.participantOrder, 1, -1 do
        if race.participantOrder[i] == src then
            table.remove(race.participantOrder, i)
        end
    end

    if race.state == 'waiting' and options.refund and info.fee and info.fee > 0 then
        giveMoney(src, info.fee, 'rc-race-entry-refund')
    end

    if race.host == src then
        race.host = getFirstParticipantSource(race)
        if race.host then
            notify(race.host, ('You are now host of RC race #%d.'):format(raceId), 'primary')
        end
    end

    if tableCount(race.participants) == 0 then
        cleanupRace(raceId)
        return
    end

    if race.state == 'running' and options.forceFinaliseIfNoRacers then
        local unfinished = 0
        for _, pInfo in pairs(race.participants) do
            if not pInfo.finished then
                unfinished = unfinished + 1
            end
        end
        if unfinished == 0 then
            finaliseRace(raceId, 'all-finished')
        end
    end
end

local function createRace(src, trackKey, feeArg)
    if playerRace[src] then
        notify(src, 'You are already in an RC race.', 'error')
        return
    end

    local track = getTrack(trackKey)
    if not track then
        notify(src, ('Invalid track. Use /%s to view IDs.'):format(Config.Commands.list), 'error')
        return
    end

    local entryFee = clampEntryFee(feeArg)
    if not tryTakeEntryFee(src, entryFee) then
        notify(src, ('Need $%d entry fee to create this race.'):format(entryFee), 'error')
        return
    end

    raceIdSeed = raceIdSeed + 1
    local raceId = raceIdSeed
    local hostName = getPlayerName(src)

    races[raceId] = {
        id = raceId,
        host = src,
        hostName = hostName,
        trackKey = tostring(trackKey):lower(),
        state = 'waiting',
        createdAt = os.time(),
        participants = {
            [src] = {
                name = hostName,
                fee = entryFee,
                finished = false
            }
        },
        participantOrder = { src },
        pot = entryFee,
        finalised = false
    }

    playerRace[src] = raceId

    notify(src, ('Created RC race #%d on %s | Fee: $%d'):format(raceId, track.label, entryFee), 'success', 9000)
    notify(src, ('Use /%s %d when enough players join.'):format(Config.Commands.start, raceId), 'primary', 9000)
    TriggerClientEvent('chat:addMessage', -1, {
        color = { 84, 204, 255 },
        args = { 'RC Racing', ('%s created RC race #%d on %s (Join: /%s %d)'):format(hostName, raceId, track.label, Config.Commands.join, raceId) }
    })
end

local function joinRace(src, raceIdArg)
    if playerRace[src] then
        notify(src, 'You are already in an RC race.', 'error')
        return
    end

    local race, raceId = getRaceOrNotify(src, raceIdArg)
    if not race then return end
    if race.state ~= 'waiting' then
        notify(src, 'That race already started.', 'error')
        return
    end

    if tableCount(race.participants) >= (Config.MaxPlayers or 8) then
        notify(src, 'Race is full.', 'error')
        return
    end

    local fee = race.participants[race.host] and race.participants[race.host].fee or (Config.EntryFee.default or 0)
    if not tryTakeEntryFee(src, fee) then
        notify(src, ('Need $%d entry fee to join this race.'):format(fee), 'error')
        return
    end

    local playerName = getPlayerName(src)
    race.participants[src] = {
        name = playerName,
        fee = fee,
        finished = false
    }
    race.participantOrder[#race.participantOrder + 1] = src
    race.pot = race.pot + fee
    playerRace[src] = raceId

    notifyRace(race, ('%s joined RC race #%d (%d/%d)'):format(
        playerName,
        raceId,
        tableCount(race.participants),
        Config.MaxPlayers or 8
    ), 'primary')
end

local function leaveRace(src, raceIdArg)
    local raceId = tonumber(raceIdArg) or playerRace[src]
    if not raceId then
        notify(src, 'You are not in an RC race.', 'error')
        return
    end

    local race = races[raceId]
    if not race or not race.participants[src] then
        playerRace[src] = nil
        notify(src, 'Race not found.', 'error')
        return
    end

    local wasWaiting = race.state == 'waiting'
    local name = race.participants[src].name or getPlayerName(src)
    removeParticipantFromRace(raceId, src, {
        refund = wasWaiting,
        forceFinaliseIfNoRacers = true
    })

    if races[raceId] then
        notifyRace(races[raceId], ('%s left RC race #%d.'):format(name, raceId), 'error')
    end
    notify(src, ('Left RC race #%d.'):format(raceId), 'primary')
end

local function listRaces(src)
    local lines = {}
    for raceId, race in pairs(races) do
        local track = getTrack(race.trackKey)
        lines[#lines + 1] = {
            id = raceId,
            state = race.state,
            label = track and track.label or race.trackKey,
            players = tableCount(race.participants),
            fee = race.participants[race.host] and race.participants[race.host].fee or 0
        }
    end

    table.sort(lines, function(a, b) return a.id < b.id end)

    if #lines == 0 then
        notify(src, 'No active RC races. Create one with /' .. Config.Commands.create .. ' <trackId> [fee]', 'primary', 9000)
        return
    end

    notify(src, 'Active RC races:', 'primary')
    for i = 1, #lines do
        local row = lines[i]
        notify(src, ('#%d | %s | %s | %d players | $%d fee'):format(row.id, row.state, row.label, row.players, row.fee), 'primary', 9000)
    end
end

local function startRace(src, raceIdArg)
    local race, raceId = getRaceOrNotify(src, raceIdArg)
    if not race then return end
    if race.host ~= src then
        notify(src, 'Only the host can start this race.', 'error')
        return
    end
    if race.state ~= 'waiting' then
        notify(src, 'Race is already starting or running.', 'error')
        return
    end

    local totalPlayers = tableCount(race.participants)
    if totalPlayers < (Config.MinPlayers or 2) then
        notify(src, ('Need at least %d players to start.'):format(Config.MinPlayers or 2), 'error')
        return
    end

    local track = getTrack(race.trackKey)
    if not track then
        notify(src, 'Track config missing. Race cancelled.', 'error')
        cleanupRace(raceId)
        return
    end

    race.state = 'countdown'
    race.countdownAt = os.time()
    race.startedAt = nil

    for index, playerSrc in ipairs(race.participantOrder) do
        if race.participants[playerSrc] then
            TriggerClientEvent('hh_rc_racing:client:startRace', playerSrc, {
                raceId = raceId,
                trackKey = race.trackKey,
                trackLabel = track.label,
                laps = track.laps or 1,
                checkpoints = track.checkpoints,
                startGrid = track.startGrid,
                countdownSeconds = Config.Race.countdownSeconds or 7,
                vehicleModel = Config.VehicleModel,
                vehiclePlate = Config.VehiclePlate,
                freezeAfterSpawnMs = Config.FreezeAfterSpawnMs or 3000,
                checkpointRadius = Config.CheckpointRadius or 10.0,
                participantIndex = index,
                participantCount = totalPlayers
            })
        end
    end

    notifyRace(race, ('RC race #%d starting in %d seconds...'):format(raceId, Config.Race.countdownSeconds or 7), 'primary', 9000)

    CreateThread(function()
        Wait((Config.Race.countdownSeconds or 7) * 1000)
        local activeRace = races[raceId]
        if not activeRace or activeRace.state ~= 'countdown' then
            return
        end
        activeRace.state = 'running'
        activeRace.startedAt = os.time()
        notifyRace(activeRace, 'GO GO GO!', 'success', 5000)
    end)

    CreateThread(function()
        local totalTimeout = ((Config.Race.countdownSeconds or 7) + (Config.Race.timeoutSeconds or 900) + (Config.Race.finishGraceSeconds or 60)) * 1000
        Wait(totalTimeout)
        if races[raceId] then
            finaliseRace(raceId, 'timeout')
        end
    end)
end

local function cancelRace(src, raceIdArg)
    local race, raceId = getRaceOrNotify(src, raceIdArg)
    if not race then return end

    local isHost = race.host == src
    local isAdmin = QBCore.Functions.HasPermission(src, 'admin') or QBCore.Functions.HasPermission(src, 'god')
    if not isHost and not isAdmin then
        notify(src, 'Only host/admin can cancel race.', 'error')
        return
    end

    notifyRace(race, ('RC race #%d cancelled.'):format(raceId), 'error')
    cleanupRace(raceId)
end

RegisterNetEvent('hh_rc_racing:server:finish', function(raceIdArg, elapsedMs)
    local src = source
    local raceId = tonumber(raceIdArg)
    if not raceId then return end

    local race = races[raceId]
    if not race or (race.state ~= 'running' and race.state ~= 'countdown') then return end
    local info = race.participants[src]
    if not info or info.finished then return end

    local elapsed = math.max(1000, math.floor(tonumber(elapsedMs) or 0))
    info.finished = true
    info.finishMs = elapsed

    local finishedCount = 0
    local totalCount = 0
    for _, pInfo in pairs(race.participants) do
        totalCount = totalCount + 1
        if pInfo.finished then
            finishedCount = finishedCount + 1
        end
    end

    notifyRace(race, ('%s finished (%s) [%d/%d]'):format(info.name, formatMs(elapsed), finishedCount, totalCount), 'success', 7000)

    if finishedCount >= totalCount then
        finaliseRace(raceId, 'all-finished')
        return
    end

    if finishedCount == 1 then
        local grace = Config.Race.finishGraceSeconds or 60
        CreateThread(function()
            Wait(grace * 1000)
            if races[raceId] then
                finaliseRace(raceId, 'finish-grace')
            end
        end)
    end
end)

RegisterNetEvent('hh_rc_racing:server:forfeit', function(raceIdArg)
    local src = source
    local raceId = tonumber(raceIdArg) or playerRace[src]
    if not raceId then return end
    local race = races[raceId]
    if not race or not race.participants[src] then return end

    removeParticipantFromRace(raceId, src, {
        refund = false,
        forceFinaliseIfNoRacers = true
    })

    if races[raceId] then
        notifyRace(races[raceId], ('%s forfeited RC race #%d.'):format(getPlayerName(src), raceId), 'error')
    end
end)

AddEventHandler('playerDropped', function()
    local src = source
    local raceId = playerRace[src]
    if not raceId then return end
    local race = races[raceId]
    if not race then
        playerRace[src] = nil
        return
    end

    removeParticipantFromRace(raceId, src, {
        refund = false,
        forceFinaliseIfNoRacers = true
    })

    if races[raceId] then
        notifyRace(races[raceId], ('%s disconnected from race #%d.'):format(getPlayerName(src), raceId), 'error')
    end
end)

RegisterCommand(Config.Commands.create, function(source, args)
    if source <= 0 then return end
    local trackKey = args[1]
    if not trackKey then
        notify(source, ('Usage: /%s <trackId> [entryFee]'):format(Config.Commands.create), 'error')
        local available = {}
        for key, track in pairs(Config.Tracks) do
            available[#available + 1] = ('%s (%s)'):format(key, track.label)
        end
        table.sort(available)
        notify(source, ('Tracks: %s'):format(table.concat(available, ' | ')), 'primary', 11000)
        return
    end
    createRace(source, trackKey, args[2])
end, false)

RegisterCommand(Config.Commands.join, function(source, args)
    if source <= 0 then return end
    joinRace(source, args[1])
end, false)

RegisterCommand(Config.Commands.leave, function(source, args)
    if source <= 0 then return end
    leaveRace(source, args[1])
end, false)

RegisterCommand(Config.Commands.list, function(source)
    if source <= 0 then return end
    listRaces(source)
end, false)

RegisterCommand(Config.Commands.start, function(source, args)
    if source <= 0 then return end
    startRace(source, args[1])
end, false)

RegisterCommand(Config.Commands.cancel, function(source, args)
    if source <= 0 then return end
    cancelRace(source, args[1])
end, false)

CreateThread(function()
    Wait(1000)
    print('[HH_rc_racing] Loaded. Commands: /' .. Config.Commands.create .. ', /' .. Config.Commands.join .. ', /' .. Config.Commands.start .. ', /' .. Config.Commands.list)
end)
