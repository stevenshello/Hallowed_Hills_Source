local QBCore = exports['qb-core']:GetCoreObject()

local function getOfficer(src)
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return nil end
    local job = Player.PlayerData.job
    if not job or not Config.OpenForJobs[job.name] then return nil end
    return Player
end

local function canManage(player)
    local job = player.PlayerData.job
    local minGrade = Config.ManagementGrades[job.name] or 99
    local gradeLevel = (job.grade and job.grade.level) or 0
    return gradeLevel >= minGrade
end

local function isPoliceJob(jobName)
    local policeRoleCfg = Config.DojRoleAccess and Config.DojRoleAccess.police
    if type(policeRoleCfg) ~= 'table' then return false end
    return policeRoleCfg[tostring(jobName or '')] ~= nil
end

local function canSetThreatLevel(player)
    local job = player.PlayerData.job or {}
    local jobName = tostring(job.name or '')
    local gradeLevel = (job.grade and job.grade.level) or 0

    local minGrade = Config.ThreatManagementGrades and Config.ThreatManagementGrades[jobName]
    if minGrade == nil and isPoliceJob(jobName) then
        minGrade = 2 -- Sergeant fallback for police-style jobs when not explicitly configured.
    end
    if minGrade == nil then return false end

    return gradeLevel >= tonumber(minGrade)
end

local function getThreatByKey(key)
    for _, lvl in ipairs(Config.ThreatLevels) do
        if lvl.key == key then return lvl end
    end
    return Config.ThreatLevels[1]
end

local function getThreatNotifyType(threatKey)
    if threatKey == 'green' then return 'success' end
    if threatKey == 'red' then return 'error' end
    return 'primary'
end

local function hasDojRole(player, role)
    local roleCfg = Config.DojRoleAccess and Config.DojRoleAccess[role]
    if type(roleCfg) ~= 'table' then return false end

    local job = player.PlayerData.job or {}
    local grade = (job.grade and job.grade.level) or 0
    local min = roleCfg[tostring(job.name or '')]
    return min ~= nil and grade >= tonumber(min)
end

local function getDojAccess(player)
    local roles = {
        judge = hasDojRole(player, 'judge'),
        prosecutor = hasDojRole(player, 'prosecutor'),
        defense = hasDojRole(player, 'defense'),
        corrections = hasDojRole(player, 'corrections'),
        police = hasDojRole(player, 'police')
    }

    local canView = roles.judge or roles.prosecutor or roles.defense or roles.corrections or roles.police
    local actions = {
        viewDashboard = canView,
        listCases = canView,
        getCaseDetail = canView,
        viewPleaDeals = roles.judge or roles.prosecutor or roles.defense,
        createCase = roles.police or roles.prosecutor or roles.judge or roles.defense,
        updateCaseStatus = roles.police or roles.prosecutor or roles.judge,
        addCaseEvent = roles.police or roles.prosecutor or roles.judge or roles.defense,
        requestWarrant = roles.police or roles.prosecutor,
        submitEvidence = roles.police or roles.prosecutor or roles.judge,
        scheduleHearing = roles.judge or roles.prosecutor,
        createPleaDeal = roles.judge or roles.prosecutor or roles.defense,
        updatePleaDealStatus = roles.judge or roles.prosecutor or roles.defense
    }

    local primaryRole = 'none'
    local primaryLabel = 'No DOJ/DOC Role'
    local orderedRoles = { 'judge', 'prosecutor', 'defense', 'corrections', 'police' }
    local roleLabels = {
        judge = 'Judge',
        prosecutor = 'Prosecutor',
        defense = 'Defense',
        corrections = 'Corrections',
        police = 'Police'
    }
    for _, roleName in ipairs(orderedRoles) do
        if roles[roleName] then
            primaryRole = roleName
            primaryLabel = roleLabels[roleName] or roleName
            break
        end
    end

    return {
        canView = canView,
        roles = roles,
        actions = actions,
        primaryRole = primaryRole,
        primaryRoleLabel = primaryLabel
    }
end

local SchemaCache = {
    tables = {},
    columns = {}
}

local function trimString(value)
    return (tostring(value or ''):gsub('^%s+', ''):gsub('%s+$', ''))
end

local function safeQuery(sql, params)
    local ok, rows = pcall(function()
        return MySQL.query.await(sql, params or {})
    end)
    if ok and type(rows) == 'table' then
        return rows
    end
    return {}
end

local function tableExists(tableName)
    tableName = tostring(tableName or '')
    if tableName == '' then return false end
    if SchemaCache.tables[tableName] ~= nil then
        return SchemaCache.tables[tableName]
    end

    local rows = safeQuery([[
        SELECT 1
        FROM information_schema.tables
        WHERE table_schema = DATABASE() AND table_name = ?
        LIMIT 1
    ]], { tableName })
    local exists = rows[1] ~= nil
    SchemaCache.tables[tableName] = exists
    return exists
end

local function columnExists(tableName, columnName)
    tableName = tostring(tableName or '')
    columnName = tostring(columnName or '')
    if tableName == '' or columnName == '' then return false end

    local key = tableName .. ':' .. columnName
    if SchemaCache.columns[key] ~= nil then
        return SchemaCache.columns[key]
    end

    local rows = safeQuery([[
        SELECT 1
        FROM information_schema.columns
        WHERE table_schema = DATABASE() AND table_name = ? AND column_name = ?
        LIMIT 1
    ]], { tableName, columnName })
    local exists = rows[1] ~= nil
    SchemaCache.columns[key] = exists
    return exists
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

local function sanitizeTicketAmount(value)
    local amount = math.floor(tonumber(value) or 0)
    if amount < 1 then return nil end
    if amount > 100000 then return nil end
    return amount
end

local function sanitizeTicketReason(value)
    local reason = trimString(value)
    if reason == '' then return nil end
    if #reason > 255 then
        reason = reason:sub(1, 255)
    end
    return reason
end

local function getPlayerNameFromData(playerData)
    local charinfo = playerData and playerData.charinfo or {}
    local first = trimString(charinfo.firstname or '')
    local last = trimString(charinfo.lastname or '')
    local full = trimString(first .. ' ' .. last)
    if full ~= '' then return full end
    return trimString(playerData and playerData.name or '') ~= '' and playerData.name or 'Unknown'
end

local function decodeCharinfo(raw)
    local ok, data = pcall(json.decode, raw or '{}')
    if ok and type(data) == 'table' then
        return data
    end
    return {}
end

local function decodeMetadata(raw)
    local ok, data = pcall(json.decode, raw or '{}')
    if ok and type(data) == 'table' then
        return data
    end
    return {}
end

local function parseDateParts(value)
    local raw = trimString(value)
    if raw == '' then return nil, nil, nil end

    local y, m, d = raw:match('^(%d%d%d%d)[%-/](%d%d?)[%-/](%d%d?)$')
    if not (y and m and d) then
        d, m, y = raw:match('^(%d%d?)[%-/](%d%d?)[%-/](%d%d%d%d)$')
    end
    if not (y and m and d) then return nil, nil, nil end

    local year = tonumber(y)
    local month = tonumber(m)
    local day = tonumber(d)
    if not year or not month or not day then return nil, nil, nil end
    if year < 1900 or year > 2100 then return nil, nil, nil end
    if month < 1 or month > 12 then return nil, nil, nil end
    if day < 1 or day > 31 then return nil, nil, nil end
    return year, month, day
end

local function getDobAndAge(rawDob)
    local y, m, d = parseDateParts(rawDob)
    if not y then return nil, nil end

    local now = os.date('*t')
    local age = now.year - y
    if now.month < m or (now.month == m and now.day < d) then
        age = age - 1
    end
    if age < 0 or age > 150 then
        age = nil
    end

    return string.format('%04d-%02d-%02d', y, m, d), age
end

local function isTruthy(value)
    local t = type(value)
    if t == 'boolean' then return value end
    if t == 'number' then return value ~= 0 end
    if t == 'string' then
        local v = value:lower()
        return v == 'true' or v == '1' or v == 'yes'
    end
    return false
end

local function getDriverLicenseStatus(metadata)
    local licences = (metadata and (metadata.licences or metadata.licenses)) or {}
    local driver = licences.driver
    if driver == nil then
        return 'Unknown'
    end
    return isTruthy(driver) and 'Valid' or 'Suspended/Revoked'
end

local function buildCaseRefList(rows)
    local out = {}
    for _, row in ipairs(rows or {}) do
        local ref = trimString((row.case_number or '') .. (row.title and (': ' .. tostring(row.title)) or ''))
        if ref ~= '' then
            out[#out + 1] = ref
        end
    end
    return out
end

local function getCitizenLegalStats(citizenid, fullName)
    local stats = {
        pending_cases = 0,
        previous_cases = 0,
        active_warrants = 0,
        pending_refs = {},
        previous_refs = {}
    }

    local cid = trimString(citizenid)
    local name = trimString(fullName)

    if cid ~= '' and tableExists('hh_doj_cases') then
        local pendingCount = safeQuery([[
            SELECT COUNT(*) c
            FROM hh_doj_cases
            WHERE defendant_cid = ? AND status IN ('open', 'filed', 'pending_trial', 'trial')
        ]], { cid })
        stats.pending_cases = tonumber(pendingCount[1] and pendingCount[1].c or 0) or 0

        local previousCount = safeQuery([[
            SELECT COUNT(*) c
            FROM hh_doj_cases
            WHERE defendant_cid = ? AND status = 'closed'
        ]], { cid })
        stats.previous_cases = tonumber(previousCount[1] and previousCount[1].c or 0) or 0

        local pendingRefs = safeQuery([[
            SELECT case_number, title
            FROM hh_doj_cases
            WHERE defendant_cid = ? AND status IN ('open', 'filed', 'pending_trial', 'trial')
            ORDER BY id DESC
            LIMIT 3
        ]], { cid })
        stats.pending_refs = buildCaseRefList(pendingRefs)

        local previousRefs = safeQuery([[
            SELECT case_number, title
            FROM hh_doj_cases
            WHERE defendant_cid = ? AND status = 'closed'
            ORDER BY id DESC
            LIMIT 3
        ]], { cid })
        stats.previous_refs = buildCaseRefList(previousRefs)
    end

    if cid ~= '' and tableExists('hh_doj_warrants') then
        local warr = safeQuery([[
            SELECT COUNT(*) c
            FROM hh_doj_warrants
            WHERE target_cid = ? AND status = 'active'
        ]], { cid })
        stats.active_warrants = stats.active_warrants + (tonumber(warr[1] and warr[1].c or 0) or 0)
    end

    if name ~= '' and tableExists('hhm_warrants') then
        local like = '%' .. name .. '%'
        local warr = safeQuery([[
            SELECT COUNT(*) c
            FROM hhm_warrants
            WHERE status = 'active' AND (suspect_name = ? OR suspect_name LIKE ?)
        ]], { name, like })
        stats.active_warrants = stats.active_warrants + (tonumber(warr[1] and warr[1].c or 0) or 0)
    end

    return stats
end

local function getPlateStolenStatus(plate)
    local upperPlate = trimString(plate):upper()
    if upperPlate == '' then
        return false, 0
    end

    local hits = 0
    if tableExists('hhm_bolos') then
        local like = '%' .. upperPlate .. '%'
        local row = safeQuery([[
            SELECT COUNT(*) c
            FROM hhm_bolos
            WHERE status = 'active' AND bolo_type = 'vehicle' AND (UPPER(target) = ? OR UPPER(target) LIKE ?)
        ]], { upperPlate, like })
        hits = hits + (tonumber(row[1] and row[1].c or 0) or 0)
    end

    return hits > 0, hits
end

CreateThread(function()
    ensureTicketTable()
end)

QBCore.Functions.CreateCallback('hallowed_mdt:server:getDashboard', function(source, cb)
    local officer = getOfficer(source)
    if not officer then
        cb({ ok = false, message = 'Unauthorized.' })
        return
    end

    local announcements = MySQL.query.await('SELECT text, updated_by, updated_at FROM hhm_announcement ORDER BY id DESC LIMIT 1', {})
    local threat = MySQL.query.await('SELECT level_key, label, color, updated_by, updated_at FROM hhm_threat_level ORDER BY id DESC LIMIT 1', {})
    local warrants = MySQL.query.await('SELECT id, suspect_name, charges, warrant_type, issuing_officer, notes, created_at, status FROM hhm_warrants ORDER BY id DESC LIMIT 50', {})
    local bolos = MySQL.query.await('SELECT id, bolo_type, target, notes, issuing_officer, created_at, status FROM hhm_bolos ORDER BY id DESC LIMIT 50', {})
    local incidents = MySQL.query.await('SELECT id, title, details, officer_name, created_at FROM hhm_incidents ORDER BY id DESC LIMIT 50', {})

    local duty = {}
    local players = QBCore.Functions.GetQBPlayers()
    for _, p in pairs(players) do
        local job = p.PlayerData.job
        if job and Config.OpenForJobs[job.name] and job.onduty then
            duty[#duty + 1] = {
                name = (p.PlayerData.charinfo.firstname .. ' ' .. p.PlayerData.charinfo.lastname),
                callsign = p.PlayerData.metadata and p.PlayerData.metadata['callsign'] or 'N/A',
                job = job.name,
                grade = job.grade and (job.grade.name or tostring(job.grade.level)) or 'N/A'
            }
        end
    end

    cb({
        ok = true,
        criminalCode = Config.CriminalCode,
        announcement = announcements[1] or nil,
        threat = threat[1] or getThreatByKey('green'),
        warrants = warrants,
        bolos = bolos,
        incidents = incidents,
        duty = duty,
        canManage = canManage(officer),
        canSetThreat = canSetThreatLevel(officer),
        dojAccess = getDojAccess(officer)
    })
end)

QBCore.Functions.CreateCallback('hallowed_mdt:server:getOfficerTickets', function(source, cb)
    local officer = getOfficer(source)
    if not officer then return cb({ ok = false, message = 'Unauthorized.' }) end

    ensureTicketTable()
    local rows = safeQuery([[
        SELECT id, citizenid, target_name, amount, reason, officer_name, status, issued_at, paid_at
        FROM hhm_tickets
        ORDER BY id DESC
        LIMIT 100
    ]], {})
    cb({ ok = true, tickets = rows })
end)

QBCore.Functions.CreateCallback('hallowed_mdt:server:createTicket', function(source, cb, data)
    local officer = getOfficer(source)
    if not officer then return cb({ ok = false, message = 'Unauthorized.' }) end

    ensureTicketTable()

    local targetCitizenId = trimString(data and data.citizenid or '')
    local amount = sanitizeTicketAmount(data and data.amount)
    local reason = sanitizeTicketReason(data and data.reason)

    if targetCitizenId == '' then
        return cb({ ok = false, message = 'Citizen ID is required.' })
    end
    if not amount then
        return cb({ ok = false, message = 'Invalid amount. Use 1 to 100000.' })
    end
    if not reason then
        return cb({ ok = false, message = 'Reason is required.' })
    end

    local targetPlayer = QBCore.Functions.GetPlayerByCitizenId(targetCitizenId)
    local targetName = trimString(data and data.target_name or '')
    if targetName == '' and targetPlayer then
        targetName = getPlayerNameFromData(targetPlayer.PlayerData)
    end
    if targetName == '' then
        local targetRow = safeQuery('SELECT charinfo FROM players WHERE citizenid = ? LIMIT 1', { targetCitizenId })
        local decoded = decodeCharinfo(targetRow[1] and targetRow[1].charinfo or '{}')
        targetName = trimString((decoded.firstname or '') .. ' ' .. (decoded.lastname or ''))
    end
    if targetName == '' then
        targetName = 'Unknown'
    end

    local officerName = getPlayerNameFromData(officer.PlayerData)
    local officerCitizenId = officer.PlayerData.citizenid

    MySQL.insert.await([[
        INSERT INTO hhm_tickets (citizenid, target_name, amount, reason, officer_name, officer_citizenid, status)
        VALUES (?, ?, ?, ?, ?, ?, 'unpaid')
    ]], {
        targetCitizenId,
        targetName,
        amount,
        reason,
        officerName,
        officerCitizenId
    })

    if targetPlayer then
        TriggerClientEvent('QBCore:Notify', targetPlayer.PlayerData.source, ('You received a ticket for $%s: %s'):format(amount, reason), 'error', 7500)
    end

    cb({ ok = true, message = ('Ticket issued to %s for $%s'):format(targetName, amount) })
end)

QBCore.Functions.CreateCallback('hallowed_mdt:server:getMyTickets', function(source, cb)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then return cb({ ok = false, message = 'Player not found.' }) end

    ensureTicketTable()
    local citizenid = Player.PlayerData.citizenid
    local rows = safeQuery([[
        SELECT id, citizenid, target_name, amount, reason, officer_name, status, issued_at, paid_at
        FROM hhm_tickets
        WHERE citizenid = ?
        ORDER BY id DESC
        LIMIT 100
    ]], { citizenid })
    cb({ ok = true, tickets = rows })
end)

QBCore.Functions.CreateCallback('hallowed_mdt:server:payTicket', function(source, cb, ticketId)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then return cb({ ok = false, message = 'Player not found.' }) end

    ensureTicketTable()

    local id = tonumber(ticketId)
    if not id then return cb({ ok = false, message = 'Invalid ticket id.' }) end

    local citizenid = Player.PlayerData.citizenid
    local rows = safeQuery([[
        SELECT id, amount, status
        FROM hhm_tickets
        WHERE id = ? AND citizenid = ?
        LIMIT 1
    ]], { id, citizenid })
    local row = rows[1]
    if not row then
        return cb({ ok = false, message = 'Ticket not found.' })
    end
    if tostring(row.status) ~= 'unpaid' then
        return cb({ ok = false, message = 'Ticket is already paid.' })
    end

    local amount = tonumber(row.amount) or 0
    if amount < 1 then
        return cb({ ok = false, message = 'Invalid ticket amount.' })
    end

    local paid = Player.Functions.RemoveMoney('bank', amount, 'hh-mdt-ticket-payment')
    if not paid then
        paid = Player.Functions.RemoveMoney('cash', amount, 'hh-mdt-ticket-payment')
    end
    if not paid then
        return cb({ ok = false, message = ('Not enough money. Need $%s in bank or cash.'):format(amount) })
    end

    MySQL.update.await('UPDATE hhm_tickets SET status = ?, paid_at = NOW() WHERE id = ? AND citizenid = ?', {
        'paid',
        id,
        citizenid
    })

    cb({ ok = true, message = ('Ticket #%s paid for $%s'):format(id, amount) })
end)

QBCore.Functions.CreateCallback('hallowed_mdt:server:searchCitizen', function(source, cb, query)
    local officer = getOfficer(source)
    if not officer then return cb({ ok = false, message = 'Unauthorized.' }) end

    query = ('%' .. trimString(query) .. '%')
    local rows = MySQL.query.await([[ 
        SELECT citizenid, charinfo, metadata
        FROM players
        WHERE charinfo LIKE ? OR citizenid LIKE ?
        LIMIT 25
    ]], { query, query })

    local out = {}
    for _, row in ipairs(rows) do
        local info = decodeCharinfo(row.charinfo)
        local metadata = decodeMetadata(row.metadata)
        local fullName = (info.firstname or 'Unknown') .. ' ' .. (info.lastname or 'Unknown')
        local dob, age = getDobAndAge(info.birthdate or info.dob)
        local legal = getCitizenLegalStats(row.citizenid, fullName)

        out[#out + 1] = {
            citizenid = row.citizenid,
            firstname = info.firstname or 'Unknown',
            lastname = info.lastname or 'Unknown',
            phone = info.phone or 'Unknown',
            dob = dob or 'Unknown',
            age = age,
            driver_license_status = getDriverLicenseStatus(metadata),
            active_warrants = legal.active_warrants,
            pending_cases = legal.pending_cases,
            previous_cases = legal.previous_cases,
            pending_charges = (#legal.pending_refs > 0 and table.concat(legal.pending_refs, ' | ') or ''),
            previous_charges = (#legal.previous_refs > 0 and table.concat(legal.previous_refs, ' | ') or '')
        }
    end

    cb({ ok = true, results = out })
end)

QBCore.Functions.CreateCallback('hallowed_mdt:server:searchPlate', function(source, cb, plate)
    local officer = getOfficer(source)
    if not officer then return cb({ ok = false, message = 'Unauthorized.' }) end

    local cleanPlate = trimString(plate):upper()
    local hasInsuranceCols = columnExists('player_vehicles', 'claim_fee_due') and columnExists('player_vehicles', 'uninsured_hold')
    local sql = [[ 
        SELECT v.plate, v.vehicle, v.citizenid, v.state, v.garage, v.depotprice, p.charinfo, p.metadata
    ]]
    if hasInsuranceCols then
        sql = sql .. [[, v.claim_fee_due, v.uninsured_hold ]]
    end
    sql = sql .. [[
        FROM player_vehicles v
        LEFT JOIN players p ON p.citizenid = v.citizenid
        WHERE v.plate = ?
        LIMIT 1
    ]]

    local rows = MySQL.query.await(sql, { cleanPlate })

    if not rows[1] then
        cb({
            ok = false,
            message = 'Plate not found.',
            result = {
                plate = cleanPlate,
                valid = false
            }
        })
        return
    end

    local row = rows[1]
    local info = decodeCharinfo(row.charinfo)
    local metadata = decodeMetadata(row.metadata)
    local ownerName = (info.firstname or 'Unknown') .. ' ' .. (info.lastname or 'Unknown')
    local dob, age = getDobAndAge(info.birthdate or info.dob)
    local legal = getCitizenLegalStats(row.citizenid, ownerName)
    local stolen, stolenHits = getPlateStolenStatus(cleanPlate)

    local insurance = {
        good = nil,
        status = 'Unknown',
        claim_fee_due = 0,
        uninsured_hold = 0
    }
    if hasInsuranceCols then
        local claimFee = tonumber(row.claim_fee_due) or 0
        local uninsuredHold = tonumber(row.uninsured_hold) or 0
        insurance.claim_fee_due = claimFee
        insurance.uninsured_hold = uninsuredHold
        insurance.good = uninsuredHold == 0 and claimFee <= 0
        insurance.status = insurance.good and 'Active' or 'Lapsed/Claim Hold'
    end

    local stateMap = {
        [0] = 'Out',
        [1] = 'Garaged',
        [2] = 'Impound'
    }
    local stateValue = tonumber(row.state)

    cb({
        ok = true,
        result = {
            plate = row.plate,
            valid = true,
            vehicle = row.vehicle,
            citizenid = row.citizenid,
            owner = ownerName,
            owner_phone = info.phone or 'Unknown',
            owner_dob = dob or 'Unknown',
            owner_age = age,
            driver_license_status = getDriverLicenseStatus(metadata),
            stolen = stolen,
            stolen_hits = stolenHits,
            insurance = insurance,
            state = stateValue,
            state_label = stateMap[stateValue] or 'Unknown',
            garage = row.garage or '',
            depotprice = tonumber(row.depotprice) or 0,
            active_warrants = legal.active_warrants,
            pending_cases = legal.pending_cases,
            previous_cases = legal.previous_cases,
            pending_charges = (#legal.pending_refs > 0 and table.concat(legal.pending_refs, ' | ') or ''),
            previous_charges = (#legal.previous_refs > 0 and table.concat(legal.previous_refs, ' | ') or '')
        }
    })
end)

QBCore.Functions.CreateCallback('hallowed_mdt:server:searchRecords', function(source, cb, query)
    local officer = getOfficer(source)
    if not officer then return cb({ ok = false, message = 'Unauthorized.' }) end

    local cleanQuery = trimString(query)
    local like = '%' .. cleanQuery .. '%'

    local output = {
        warrants = {},
        houses = {},
        businesses = {},
        warehouses = {}
    }

    if tableExists('hhm_warrants') then
        local rows = safeQuery([[
            SELECT id, suspect_name, charges, warrant_type, status, issuing_officer, created_at
            FROM hhm_warrants
            WHERE (? = '' OR suspect_name LIKE ? OR charges LIKE ? OR notes LIKE ? OR CAST(id AS CHAR) LIKE ?)
            ORDER BY id DESC
            LIMIT 25
        ]], { cleanQuery, like, like, like, like })

        for _, row in ipairs(rows) do
            output.warrants[#output.warrants + 1] = {
                source = 'mdt',
                id = row.id,
                target = row.suspect_name or 'Unknown',
                target_cid = nil,
                warrant_type = row.warrant_type or 'unknown',
                status = row.status or 'unknown',
                reason = row.charges or '',
                issued_by = row.issuing_officer or '',
                created_at = row.created_at
            }
        end
    end

    if tableExists('hh_doj_warrants') then
        local rows = safeQuery([[
            SELECT id, warrant_type, target_name, target_cid, reason, status, issued_by_name, issued_at
            FROM hh_doj_warrants
            WHERE (? = '' OR target_name LIKE ? OR target_cid LIKE ? OR reason LIKE ? OR CAST(id AS CHAR) LIKE ?)
            ORDER BY id DESC
            LIMIT 25
        ]], { cleanQuery, like, like, like, like })

        for _, row in ipairs(rows) do
            output.warrants[#output.warrants + 1] = {
                source = 'doj',
                id = row.id,
                target = row.target_name or 'Unknown',
                target_cid = row.target_cid or '',
                warrant_type = row.warrant_type or 'unknown',
                status = row.status or 'unknown',
                reason = row.reason or '',
                issued_by = row.issued_by_name or '',
                created_at = row.issued_at
            }
        end
    end

    if tableExists('player_houses') and tableExists('houselocations') then
        local rows = safeQuery([[
            SELECT ph.id, ph.house, ph.citizenid, hl.label, hl.price, hl.tier, p.charinfo
            FROM player_houses ph
            LEFT JOIN houselocations hl ON hl.name = ph.house
            LEFT JOIN players p ON p.citizenid = ph.citizenid
            WHERE (? = '' OR ph.house LIKE ? OR hl.label LIKE ? OR ph.citizenid LIKE ? OR p.charinfo LIKE ?)
            ORDER BY ph.id DESC
            LIMIT 40
        ]], { cleanQuery, like, like, like, like })

        for _, row in ipairs(rows) do
            local info = decodeCharinfo(row.charinfo)
            output.houses[#output.houses + 1] = {
                id = row.id,
                house = row.house or 'unknown',
                label = row.label or row.house or 'Unknown',
                citizenid = row.citizenid or '',
                owner_name = ((info.firstname or 'Unknown') .. ' ' .. (info.lastname or 'Unknown')),
                price = row.price,
                tier = row.tier
            }
        end
    end

    if tableExists('bank_accounts') then
        local rows = safeQuery([[
            SELECT id, account_name, account_type, account_balance, citizenid
            FROM bank_accounts
            WHERE account_type IN ('shared', 'job', 'gang')
              AND (? = '' OR account_name LIKE ? OR account_type LIKE ? OR IFNULL(citizenid, '') LIKE ?)
            ORDER BY id DESC
            LIMIT 40
        ]], { cleanQuery, like, like, like })

        for _, row in ipairs(rows) do
            output.businesses[#output.businesses + 1] = {
                source = 'banking',
                id = row.id,
                business_id = row.account_name or '',
                business_type = row.account_type or 'shared',
                owner_cid = row.citizenid or '',
                balance = row.account_balance or 0
            }
        end
    end

    if tableExists('hh_player_businesses') then
        local rows = safeQuery([[
            SELECT b.business_id, b.owner_citizenid, b.balance, p.charinfo
            FROM hh_player_businesses b
            LEFT JOIN players p ON p.citizenid = b.owner_citizenid
            WHERE (? = '' OR b.business_id LIKE ? OR IFNULL(b.owner_citizenid, '') LIKE ? OR p.charinfo LIKE ?)
            ORDER BY b.business_id ASC
            LIMIT 40
        ]], { cleanQuery, like, like, like })

        for _, row in ipairs(rows) do
            local info = decodeCharinfo(row.charinfo)
            output.businesses[#output.businesses + 1] = {
                source = 'hh',
                id = row.business_id,
                business_id = row.business_id or '',
                business_type = 'private',
                owner_cid = row.owner_citizenid or '',
                owner_name = ((info.firstname or 'Unknown') .. ' ' .. (info.lastname or 'Unknown')),
                balance = row.balance or 0
            }
        end
    end

    if tableExists('hh_private_shell_storage') then
        local rows = safeQuery([[
            SELECT owner_key, storage_level, inventory_json
            FROM hh_private_shell_storage
            WHERE (? = '' OR owner_key LIKE ? OR inventory_json LIKE ?)
            ORDER BY owner_key ASC
            LIMIT 40
        ]], { cleanQuery, like, like })

        for _, row in ipairs(rows) do
            output.warehouses[#output.warehouses + 1] = {
                source = 'hh_storage',
                warehouse_id = row.owner_key or '',
                owner = row.owner_key or '',
                storage_level = row.storage_level or 0
            }
        end
    end

    if tableExists('hd_private_warehouses') then
        local hasWarehouseId = columnExists('hd_private_warehouses', 'warehouse_id')
        local hasOwnerCid = columnExists('hd_private_warehouses', 'owner_citizenid')
        local rows = {}

        if hasWarehouseId and hasOwnerCid then
            rows = safeQuery([[
                SELECT warehouse_id, owner_citizenid
                FROM hd_private_warehouses
                WHERE (? = '' OR warehouse_id LIKE ? OR owner_citizenid LIKE ?)
                ORDER BY warehouse_id ASC
                LIMIT 40
            ]], { cleanQuery, like, like })
        elseif hasWarehouseId then
            rows = safeQuery([[
                SELECT warehouse_id
                FROM hd_private_warehouses
                WHERE (? = '' OR warehouse_id LIKE ?)
                ORDER BY warehouse_id ASC
                LIMIT 40
            ]], { cleanQuery, like })
        elseif hasOwnerCid then
            rows = safeQuery([[
                SELECT owner_citizenid
                FROM hd_private_warehouses
                WHERE (? = '' OR owner_citizenid LIKE ?)
                ORDER BY owner_citizenid ASC
                LIMIT 40
            ]], { cleanQuery, like })
        end

        for _, row in ipairs(rows) do
            output.warehouses[#output.warehouses + 1] = {
                source = 'legacy_storage',
                warehouse_id = row.warehouse_id or '',
                owner = row.owner_citizenid or '',
                storage_level = nil
            }
        end
    end

    cb({ ok = true, records = output })
end)

QBCore.Functions.CreateCallback('hallowed_mdt:server:createWarrant', function(source, cb, data)
    local officer = getOfficer(source)
    if not officer then return cb({ ok = false, message = 'Unauthorized.' }) end

    local officerName = officer.PlayerData.charinfo.firstname .. ' ' .. officer.PlayerData.charinfo.lastname
    MySQL.insert.await([[ 
        INSERT INTO hhm_warrants (suspect_name, charges, warrant_type, issuing_officer, notes, status)
        VALUES (?, ?, ?, ?, ?, 'active')
    ]], {
        data.suspect_name or 'UNKNOWN',
        data.charges or 'Unknown charge',
        data.warrant_type or 'arrest',
        officerName,
        data.notes or ''
    })

    cb({ ok = true, message = 'Warrant created.' })
end)

QBCore.Functions.CreateCallback('hallowed_mdt:server:resolveWarrant', function(source, cb, id)
    local officer = getOfficer(source)
    if not officer then return cb({ ok = false, message = 'Unauthorized.' }) end

    MySQL.update.await('UPDATE hhm_warrants SET status = ? WHERE id = ?', { 'resolved', id })
    cb({ ok = true, message = 'Warrant resolved.' })
end)

QBCore.Functions.CreateCallback('hallowed_mdt:server:createBolo', function(source, cb, data)
    local officer = getOfficer(source)
    if not officer then return cb({ ok = false, message = 'Unauthorized.' }) end

    local officerName = officer.PlayerData.charinfo.firstname .. ' ' .. officer.PlayerData.charinfo.lastname
    MySQL.insert.await([[ 
        INSERT INTO hhm_bolos (bolo_type, target, notes, issuing_officer, status)
        VALUES (?, ?, ?, ?, 'active')
    ]], {
        data.bolo_type or 'person',
        data.target or 'UNKNOWN',
        data.notes or '',
        officerName
    })

    cb({ ok = true, message = 'BOLO created.' })
end)

QBCore.Functions.CreateCallback('hallowed_mdt:server:createIncident', function(source, cb, data)
    local officer = getOfficer(source)
    if not officer then return cb({ ok = false, message = 'Unauthorized.' }) end

    local officerName = officer.PlayerData.charinfo.firstname .. ' ' .. officer.PlayerData.charinfo.lastname
    MySQL.insert.await('INSERT INTO hhm_incidents (title, details, officer_name) VALUES (?, ?, ?)', {
        data.title or 'Untitled Incident',
        data.details or '',
        officerName
    })

    cb({ ok = true, message = 'Incident logged.' })
end)

QBCore.Functions.CreateCallback('hallowed_mdt:server:setAnnouncement', function(source, cb, text)
    local officer = getOfficer(source)
    if not officer or not canManage(officer) then return cb({ ok = false, message = 'Unauthorized.' }) end

    local officerName = officer.PlayerData.charinfo.firstname .. ' ' .. officer.PlayerData.charinfo.lastname
    MySQL.insert.await('INSERT INTO hhm_announcement (text, updated_by) VALUES (?, ?)', { text or '', officerName })
    cb({ ok = true, message = 'Announcement updated.' })
end)

QBCore.Functions.CreateCallback('hallowed_mdt:server:setThreatLevel', function(source, cb, key)
    local officer = getOfficer(source)
    if not officer or not canSetThreatLevel(officer) then
        return cb({ ok = false, message = 'Unauthorized. Sergeant+ required for threat level updates.' })
    end

    local lvl = getThreatByKey(key)
    local officerName = officer.PlayerData.charinfo.firstname .. ' ' .. officer.PlayerData.charinfo.lastname
    MySQL.insert.await('INSERT INTO hhm_threat_level (level_key, label, color, updated_by) VALUES (?, ?, ?, ?)', {
        lvl.key,
        lvl.label,
        lvl.color,
        officerName
    })

    local notifyType = getThreatNotifyType(lvl.key)
    local copsMessage = ('Threat level changed to %s by %s.'):format(lvl.label, officerName)
    local civilianMartialMessage = 'MARTIAL LAW is now in effect. Follow all law-enforcement directives immediately.'
    local players = QBCore.Functions.GetQBPlayers()

    for _, p in pairs(players) do
        local target = p.PlayerData.source
        local jobName = p.PlayerData.job and p.PlayerData.job.name or ''
        if isPoliceJob(jobName) then
            TriggerClientEvent('QBCore:Notify', target, copsMessage, notifyType, 10000)
        elseif lvl.key == 'martial' then
            TriggerClientEvent('QBCore:Notify', target, civilianMartialMessage, 'error', 12000)
        end
    end

    if lvl.key == 'martial' then
        TriggerClientEvent('hallowed_mdt:client:martialLawHint', -1, civilianMartialMessage, lvl.color)
    end

    cb({ ok = true, message = 'Threat level updated.', threat = lvl })
end)
