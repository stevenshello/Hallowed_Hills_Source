local QBCore = exports['qb-core']:GetCoreObject()

local function isJobExemptFromSpeedCameras(player)
    if not player or not player.PlayerData or not player.PlayerData.job then
        return false
    end

    local job = player.PlayerData.job
    local jobName = string.lower(tostring(job.name or ''))
    local onDuty = job.onduty == true
    if not onDuty then
        return false
    end

    for _, ignoredJob in pairs(Config.ignoredJobs or {}) do
        if jobName == string.lower(tostring(ignoredJob or '')) then
            return true
        end
    end

    for _, keyword in pairs(Config.ignoredJobKeywords or {}) do
        local kw = string.lower(tostring(keyword or ''))
        if kw ~= '' and string.find(jobName, kw, 1, true) then
            return true
        end
    end

    return false
end

local function ensureTicketTable()
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS hhm_tickets (
            id INT NOT NULL AUTO_INCREMENT,
            citizenid VARCHAR(64) NOT NULL,
            target_name VARCHAR(120) NULL,
            amount INT NOT NULL DEFAULT 0,
            reason VARCHAR(255) NOT NULL,
            officer_name VARCHAR(120) NOT NULL,
            officer_citizenid VARCHAR(64) NOT NULL,
            status VARCHAR(20) NOT NULL DEFAULT 'unpaid',
            issued_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
            paid_at TIMESTAMP NULL DEFAULT NULL,
            PRIMARY KEY (id),
            KEY idx_hhm_tickets_citizenid (citizenid),
            KEY idx_hhm_tickets_status (status)
        )
    ]], {})
end

CreateThread(function()
    ensureTicketTable()
end)

RegisterServerEvent('qb-speedcameras:server:PayBill', function(payload)
    local src = source
    local xPlayer = QBCore.Functions.GetPlayer(src)
    if not xPlayer then return end

    -- Server-side enforcement so exempt jobs cannot be fined due to client desync/spoofing.
    if isJobExemptFromSpeedCameras(xPlayer) then
        return
    end

    ensureTicketTable()

    local cameraLimit = tonumber(payload and payload.maxSpeed)
    if not cameraLimit then return end
    local cameraData = Config.Cameras[cameraLimit]
    if not cameraData then return end

    local amount = math.floor(tonumber(cameraData.fineAmount) or 0)
    if amount < 1 then return end

    local plate = tostring(payload and payload.plate or '')
    local measuredSpeed = math.floor(tonumber(payload and payload.vehicleSpeed) or 0)
    local unit = tostring(payload and payload.speedUnit or 'MPH')
    local reason = ('Speed camera violation%s%s: %s %s in a %s %s zone'):format(
        plate ~= '' and ' (plate ' or '',
        plate ~= '' and (plate .. ')') or '',
        measuredSpeed,
        unit,
        cameraLimit,
        unit
    )

    local charinfo = xPlayer.PlayerData.charinfo or {}
    local targetName = (tostring(charinfo.firstname or 'Unknown') .. ' ' .. tostring(charinfo.lastname or 'Unknown'))

    MySQL.insert.await([[
        INSERT INTO hhm_tickets (citizenid, target_name, amount, reason, officer_name, officer_citizenid, status)
        VALUES (?, ?, ?, ?, 'Speed Camera System', 'SYSTEM', 'unpaid')
    ]], {
        xPlayer.PlayerData.citizenid,
        targetName,
        amount,
        reason
    })
end)


RegisterServerEvent('qb-speedcameras:server:openGUI', function()
    -- TODO: Trigger event on all players in vehicle
    TriggerClientEvent('qb-speedcameras:client:openGUI', source)
end)

RegisterServerEvent('qb-speedcameras:server:closeGUI', function()
    -- TODO: Trigger event on all players in vehicle
    TriggerClientEvent('qb-speedcameras:client:closeGUI', source)
end)

QBCore.Functions.CreateCallback("qb-speedcameras:server:checkOwnership", function(source, cb, plate)
    local src = source
    local pData = QBCore.Functions.GetPlayer(src)
    MySQL.query('SELECT * FROM player_vehicles WHERE citizenid = ? AND plate = ?', {pData.PlayerData.citizenid, plate}, function(result)
        if result[1] then
            cb(true)
        else
            cb(false)
        end
    end)
end)
