local QBCore = exports['qb-core']:GetCoreObject()

local function hasRole(src, role)
    local roleCfg = Config.RoleAccess and Config.RoleAccess[role]
    if type(roleCfg) ~= 'table' then return false end
    local player = QBCore.Functions.GetPlayer(src)
    if not player then return false end
    local job = player.PlayerData.job or {}
    local grade = (job.grade and job.grade.level) or 0
    local min = roleCfg[tostring(job.name or '')]
    return min ~= nil and grade >= tonumber(min)
end

local function hasAnyRole(src, roles)
    for _, role in ipairs(roles) do
        if hasRole(src, role) then return true end
    end
    return false
end

local function getPlayerMeta(src)
    local p = QBCore.Functions.GetPlayer(src)
    if not p then return nil, nil end
    local ci = p.PlayerData.charinfo or {}
    return p.PlayerData.citizenid, ((ci.firstname or 'Unknown') .. ' ' .. (ci.lastname or ''))
end

local function nowSql()
    return os.date('%Y-%m-%d %H:%M:%S')
end

local function inHours(hours)
    return os.date('%Y-%m-%d %H:%M:%S', os.time() + math.max(1, tonumber(hours) or 1) * 3600)
end

local function inDays(days)
    return os.date('%Y-%m-%d %H:%M:%S', os.time() + math.max(1, tonumber(days) or 1) * 86400)
end

local function clampLimit(limit)
    local max = tonumber(Config.Defaults.QueryLimit) or 100
    local n = math.floor(tonumber(limit) or max)
    if n < 1 then n = 1 end
    if n > max then n = max end
    return n
end

local VALID_PLEA_STATUSES = {
    proposed = true,
    countered = true,
    accepted = true,
    rejected = true,
    withdrawn = true
}

local function ensureSchema()
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS hh_doj_cases (
        id INT AUTO_INCREMENT PRIMARY KEY,
        case_number VARCHAR(64) UNIQUE,
        case_type VARCHAR(32) NOT NULL,
        title VARCHAR(255) NOT NULL,
        details TEXT NULL,
        status VARCHAR(32) NOT NULL,
        filed_by_cid VARCHAR(64) NOT NULL,
        filed_by_name VARCHAR(128) NOT NULL,
        defendant_cid VARCHAR(64) NULL,
        defendant_name VARCHAR(128) NULL,
        created_at DATETIME NOT NULL,
        updated_at DATETIME NOT NULL
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;]])

    MySQL.query.await([[CREATE TABLE IF NOT EXISTS hh_doj_warrant_requests (
        id INT AUTO_INCREMENT PRIMARY KEY,
        case_id INT NULL,
        request_type VARCHAR(32) NOT NULL,
        target_cid VARCHAR(64) NOT NULL,
        target_name VARCHAR(128) NOT NULL,
        reason TEXT NOT NULL,
        status VARCHAR(32) NOT NULL,
        requested_by_cid VARCHAR(64) NOT NULL,
        requested_by_name VARCHAR(128) NOT NULL,
        reviewed_by_cid VARCHAR(64) NULL,
        reviewed_by_name VARCHAR(128) NULL,
        review_notes TEXT NULL,
        expires_at DATETIME NULL,
        created_at DATETIME NOT NULL,
        updated_at DATETIME NOT NULL
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;]])

    MySQL.query.await([[CREATE TABLE IF NOT EXISTS hh_doj_case_events (
        id INT AUTO_INCREMENT PRIMARY KEY,
        case_id INT NOT NULL,
        event_type VARCHAR(64) NOT NULL,
        event_data TEXT NULL,
        actor_cid VARCHAR(64) NOT NULL,
        actor_name VARCHAR(128) NOT NULL,
        created_at DATETIME NOT NULL
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;]])

    MySQL.query.await([[CREATE TABLE IF NOT EXISTS hh_doj_plea_deals (
        id INT AUTO_INCREMENT PRIMARY KEY,
        case_id INT NOT NULL,
        status VARCHAR(32) NOT NULL,
        offer_summary VARCHAR(255) NOT NULL,
        terms_text TEXT NULL,
        offered_to_cid VARCHAR(64) NULL,
        offered_to_name VARCHAR(128) NULL,
        offered_by_cid VARCHAR(64) NOT NULL,
        offered_by_name VARCHAR(128) NOT NULL,
        reviewed_by_cid VARCHAR(64) NULL,
        reviewed_by_name VARCHAR(128) NULL,
        review_notes TEXT NULL,
        expires_at DATETIME NULL,
        created_at DATETIME NOT NULL,
        updated_at DATETIME NOT NULL
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;]])

    MySQL.query.await([[CREATE TABLE IF NOT EXISTS hh_doj_warrants (
        id INT AUTO_INCREMENT PRIMARY KEY,
        request_id INT NULL,
        case_id INT NULL,
        warrant_type VARCHAR(32) NOT NULL,
        target_cid VARCHAR(64) NOT NULL,
        target_name VARCHAR(128) NOT NULL,
        reason TEXT NOT NULL,
        status VARCHAR(32) NOT NULL,
        issued_by_cid VARCHAR(64) NOT NULL,
        issued_by_name VARCHAR(128) NOT NULL,
        served_by_cid VARCHAR(64) NULL,
        served_by_name VARCHAR(128) NULL,
        issued_at DATETIME NOT NULL,
        expires_at DATETIME NULL,
        served_at DATETIME NULL
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;]])

    MySQL.query.await([[CREATE TABLE IF NOT EXISTS hh_doj_hearings (
        id INT AUTO_INCREMENT PRIMARY KEY,
        case_id INT NOT NULL,
        hearing_type VARCHAR(32) NOT NULL,
        courtroom VARCHAR(64) NOT NULL,
        scheduled_for DATETIME NOT NULL,
        status VARCHAR(32) NOT NULL,
        created_by_cid VARCHAR(64) NOT NULL,
        created_by_name VARCHAR(128) NOT NULL,
        created_at DATETIME NOT NULL
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;]])

    MySQL.query.await([[CREATE TABLE IF NOT EXISTS hh_doj_evidence (
        id INT AUTO_INCREMENT PRIMARY KEY,
        evidence_uid VARCHAR(64) UNIQUE,
        case_id INT NULL,
        item_name VARCHAR(128) NOT NULL,
        details TEXT NULL,
        holder VARCHAR(128) NOT NULL,
        created_by_cid VARCHAR(64) NOT NULL,
        created_by_name VARCHAR(128) NOT NULL,
        created_at DATETIME NOT NULL
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;]])

    MySQL.query.await([[CREATE TABLE IF NOT EXISTS hh_doj_evidence_chain (
        id INT AUTO_INCREMENT PRIMARY KEY,
        evidence_uid VARCHAR(64) NOT NULL,
        action VARCHAR(32) NOT NULL,
        from_holder VARCHAR(128) NULL,
        to_holder VARCHAR(128) NULL,
        actor_cid VARCHAR(64) NOT NULL,
        actor_name VARCHAR(128) NOT NULL,
        notes TEXT NULL,
        created_at DATETIME NOT NULL
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;]])

    MySQL.query.await([[CREATE TABLE IF NOT EXISTS hh_doj_inmates (
        id INT AUTO_INCREMENT PRIMARY KEY,
        citizenid VARCHAR(64) UNIQUE,
        name VARCHAR(128) NOT NULL,
        sentence_minutes INT NOT NULL,
        reason TEXT NULL,
        status VARCHAR(32) NOT NULL,
        parole_eligible_at DATETIME NULL,
        release_at DATETIME NULL,
        intake_by_cid VARCHAR(64) NOT NULL,
        intake_by_name VARCHAR(128) NOT NULL,
        updated_at DATETIME NOT NULL,
        created_at DATETIME NOT NULL
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;]])

    MySQL.query.await([[CREATE TABLE IF NOT EXISTS hh_doj_probation (
        id INT AUTO_INCREMENT PRIMARY KEY,
        citizenid VARCHAR(64) NOT NULL,
        name VARCHAR(128) NOT NULL,
        case_id INT NULL,
        status VARCHAR(32) NOT NULL,
        violation_count INT NOT NULL DEFAULT 0,
        conditions_text TEXT NULL,
        notes TEXT NULL,
        officer_cid VARCHAR(64) NOT NULL,
        officer_name VARCHAR(128) NOT NULL,
        start_at DATETIME NOT NULL,
        end_at DATETIME NOT NULL,
        updated_at DATETIME NOT NULL,
        created_at DATETIME NOT NULL
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;]])

    MySQL.query.await([[CREATE TABLE IF NOT EXISTS hh_doj_civil (
        id INT AUTO_INCREMENT PRIMARY KEY,
        plaintiff_cid VARCHAR(64) NOT NULL,
        plaintiff_name VARCHAR(128) NOT NULL,
        defendant_cid VARCHAR(64) NULL,
        defendant_name VARCHAR(128) NOT NULL,
        filing_type VARCHAR(64) NOT NULL,
        summary TEXT NOT NULL,
        status VARCHAR(32) NOT NULL,
        resolution TEXT NULL,
        updated_at DATETIME NOT NULL,
        created_at DATETIME NOT NULL
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;]])

    MySQL.query.await([[CREATE TABLE IF NOT EXISTS hh_doj_assets (
        id INT AUTO_INCREMENT PRIMARY KEY,
        case_id INT NULL,
        citizenid VARCHAR(64) NULL,
        owner_name VARCHAR(128) NOT NULL,
        asset_type VARCHAR(64) NOT NULL,
        asset_identifier VARCHAR(128) NOT NULL,
        reason TEXT NOT NULL,
        status VARCHAR(32) NOT NULL,
        seized_by_cid VARCHAR(64) NOT NULL,
        seized_by_name VARCHAR(128) NOT NULL,
        seized_at DATETIME NOT NULL,
        released_at DATETIME NULL
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;]])
end

local function resolveCaseId(ref)
    if not ref then return nil end
    if tonumber(ref) then return math.floor(tonumber(ref)) end
    local row = MySQL.single.await('SELECT id FROM hh_doj_cases WHERE case_number = ? LIMIT 1', { tostring(ref) })
    return row and row.id or nil
end

local function createCase(src, payload)
    if not hasAnyRole(src, { 'police', 'prosecutor', 'judge', 'defense' }) then
        return { ok = false, message = 'Unauthorized' }
    end
    payload = payload or {}
    local title = tostring(payload.title or '')
    if title == '' then return { ok = false, message = 'title is required' } end
    local cid, name = getPlayerMeta(src)
    local now = nowSql()
    local caseId = MySQL.insert.await([[INSERT INTO hh_doj_cases
        (case_number, case_type, title, details, status, filed_by_cid, filed_by_name, defendant_cid, defendant_name, created_at, updated_at)
        VALUES (?, ?, ?, ?, 'open', ?, ?, ?, ?, ?, ?)]], {
        '',
        tostring(payload.case_type or 'criminal'),
        title,
        tostring(payload.details or ''),
        cid,
        name,
        payload.defendant_cid and tostring(payload.defendant_cid) or nil,
        payload.defendant_name and tostring(payload.defendant_name) or nil,
        now,
        now
    })
    local caseNumber = ('CASE-%s-%06d'):format(os.date('%Y%m%d'), caseId)
    MySQL.update.await('UPDATE hh_doj_cases SET case_number = ? WHERE id = ?', { caseNumber, caseId })
    return { ok = true, message = 'Case created', case_id = caseId, case_number = caseNumber }
end

local function requestWarrant(src, payload)
    if not hasAnyRole(src, { 'police', 'prosecutor' }) then
        return { ok = false, message = 'Unauthorized' }
    end
    payload = payload or {}
    local targetCid = tostring(payload.target_cid or '')
    local targetName = tostring(payload.target_name or '')
    local reason = tostring(payload.reason or '')
    if targetCid == '' or targetName == '' or reason == '' then
        return { ok = false, message = 'target_cid, target_name, reason required' }
    end

    local cid, name = getPlayerMeta(src)
    local caseId = resolveCaseId(payload.case_id or payload.case_number)
    local now = nowSql()
    local requestId = MySQL.insert.await([[INSERT INTO hh_doj_warrant_requests
        (case_id, request_type, target_cid, target_name, reason, status, requested_by_cid, requested_by_name, created_at, updated_at)
        VALUES (?, ?, ?, ?, ?, 'pending', ?, ?, ?, ?)]], {
        caseId,
        tostring(payload.request_type or 'arrest'),
        targetCid,
        targetName,
        reason,
        cid,
        name,
        now,
        now
    })
    return { ok = true, message = 'Warrant request filed', request_id = requestId }
end

local function updateCaseStatus(src, payload)
    if not hasAnyRole(src, { 'police', 'prosecutor', 'judge' }) then
        return { ok = false, message = 'Unauthorized' }
    end
    payload = payload or {}
    local caseId = resolveCaseId(payload.case_id or payload.case_number)
    if not caseId then return { ok = false, message = 'Case not found' } end
    local status = tostring(payload.status or '')
    if status == '' then return { ok = false, message = 'status required' } end
    MySQL.update.await('UPDATE hh_doj_cases SET status=?, updated_at=? WHERE id=?', { status, nowSql(), caseId })
    return { ok = true, message = 'Case status updated', case_id = caseId, status = status }
end

local function addCaseEvent(src, payload)
    if not hasAnyRole(src, { 'police', 'prosecutor', 'judge', 'defense' }) then
        return { ok = false, message = 'Unauthorized' }
    end
    payload = payload or {}
    local caseId = resolveCaseId(payload.case_id or payload.case_number)
    if not caseId then return { ok = false, message = 'Case not found' } end
    local eventType = tostring(payload.event_type or '')
    if eventType == '' then return { ok = false, message = 'event_type required' } end
    local cid, name = getPlayerMeta(src)
    local eventId = MySQL.insert.await([[INSERT INTO hh_doj_case_events
        (case_id, event_type, event_data, actor_cid, actor_name, created_at)
        VALUES (?, ?, ?, ?, ?, ?)]], {
        caseId,
        eventType,
        tostring(payload.event_data or ''),
        cid,
        name,
        nowSql()
    })
    MySQL.update.await('UPDATE hh_doj_cases SET updated_at=? WHERE id=?', { nowSql(), caseId })
    return { ok = true, message = 'Case event logged', event_id = eventId, case_id = caseId }
end

local function reviewWarrantRequest(src, payload)
    if not hasRole(src, 'judge') then
        return { ok = false, message = 'Judge role required' }
    end
    payload = payload or {}
    local requestId = tonumber(payload.request_id)
    if not requestId then return { ok = false, message = 'request_id required' } end

    local req = MySQL.single.await('SELECT * FROM hh_doj_warrant_requests WHERE id = ? LIMIT 1', { requestId })
    if not req then return { ok = false, message = 'Request not found' } end
    if tostring(req.status) ~= 'pending' then return { ok = false, message = 'Request already reviewed' } end

    local approve = payload.approve == true
    local cid, name = getPlayerMeta(src)
    local now = nowSql()
    local notes = tostring(payload.review_notes or '')

    if not approve then
        MySQL.update.await([[UPDATE hh_doj_warrant_requests
            SET status='rejected', review_notes=?, reviewed_by_cid=?, reviewed_by_name=?, updated_at=?
            WHERE id=?]], { notes, cid, name, now, requestId })
        return { ok = true, message = 'Request rejected', request_id = requestId, status = 'rejected' }
    end

    local expiresAt = inHours(payload.expiry_hours or Config.Defaults.WarrantExpiryHours or 72)
    MySQL.update.await([[UPDATE hh_doj_warrant_requests
        SET status='approved', review_notes=?, reviewed_by_cid=?, reviewed_by_name=?, expires_at=?, updated_at=?
        WHERE id=?]], { notes, cid, name, expiresAt, now, requestId })

    local warrantId = MySQL.insert.await([[INSERT INTO hh_doj_warrants
        (request_id, case_id, warrant_type, target_cid, target_name, reason, status, issued_by_cid, issued_by_name, issued_at, expires_at)
        VALUES (?, ?, ?, ?, ?, ?, 'active', ?, ?, ?, ?)]], {
        requestId,
        req.case_id,
        tostring(req.request_type),
        req.target_cid,
        req.target_name,
        req.reason,
        cid,
        name,
        now,
        expiresAt
    })

    return { ok = true, message = 'Warrant approved', request_id = requestId, warrant_id = warrantId, expires_at = expiresAt }
end

local function serveWarrant(src, payload)
    if not hasRole(src, 'police') then
        return { ok = false, message = 'Police role required' }
    end
    payload = payload or {}
    local warrantId = tonumber(payload.warrant_id)
    if not warrantId then return { ok = false, message = 'warrant_id required' } end

    local row = MySQL.single.await('SELECT id, status FROM hh_doj_warrants WHERE id = ? LIMIT 1', { warrantId })
    if not row then return { ok = false, message = 'Warrant not found' } end
    if tostring(row.status) ~= 'active' then return { ok = false, message = 'Warrant is not active' } end

    local cid, name = getPlayerMeta(src)
    MySQL.update.await([[UPDATE hh_doj_warrants
        SET status='served', served_by_cid=?, served_by_name=?, served_at=?
        WHERE id=?]], { cid, name, nowSql(), warrantId })
    return { ok = true, message = 'Warrant served', warrant_id = warrantId }
end

local function submitEvidence(src, payload)
    if not hasAnyRole(src, { 'police', 'prosecutor', 'judge' }) then
        return { ok = false, message = 'Unauthorized' }
    end
    payload = payload or {}
    local itemName = tostring(payload.item_name or '')
    if itemName == '' then return { ok = false, message = 'item_name required' } end

    local caseId = resolveCaseId(payload.case_id or payload.case_number)
    local cid, name = getPlayerMeta(src)
    local uid = ('EVD-%s-%05d'):format(os.date('%y%m%d'), math.random(10000, 99999))
    local holder = tostring(payload.holder or cid)

    MySQL.insert.await([[INSERT INTO hh_doj_evidence
        (evidence_uid, case_id, item_name, details, holder, created_by_cid, created_by_name, created_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?)]], {
        uid,
        caseId,
        itemName,
        tostring(payload.details or ''),
        holder,
        cid,
        name,
        nowSql()
    })
    MySQL.insert.await([[INSERT INTO hh_doj_evidence_chain
        (evidence_uid, action, from_holder, to_holder, actor_cid, actor_name, notes, created_at)
        VALUES (?, 'submitted', ?, ?, ?, ?, ?, ?)]], {
        uid,
        'N/A',
        holder,
        cid,
        name,
        tostring(payload.notes or 'Initial submission'),
        nowSql()
    })
    return { ok = true, message = 'Evidence submitted', evidence_uid = uid, case_id = caseId }
end

local function transferEvidence(src, payload)
    if not hasAnyRole(src, { 'judge', 'police', 'prosecutor' }) then
        return { ok = false, message = 'Unauthorized' }
    end
    payload = payload or {}
    local uid = tostring(payload.evidence_uid or '')
    local toHolder = tostring(payload.to_holder or '')
    if uid == '' or toHolder == '' then
        return { ok = false, message = 'evidence_uid and to_holder required' }
    end

    local row = MySQL.single.await('SELECT evidence_uid, holder FROM hh_doj_evidence WHERE evidence_uid = ? LIMIT 1', { uid })
    if not row then return { ok = false, message = 'Evidence not found' } end

    local cid, name = getPlayerMeta(src)
    if not hasRole(src, 'judge') and tostring(row.holder) ~= tostring(cid) then
        return { ok = false, message = 'Only current holder or judge can transfer' }
    end

    MySQL.update.await('UPDATE hh_doj_evidence SET holder = ? WHERE evidence_uid = ?', { toHolder, uid })
    MySQL.insert.await([[INSERT INTO hh_doj_evidence_chain
        (evidence_uid, action, from_holder, to_holder, actor_cid, actor_name, notes, created_at)
        VALUES (?, 'transfer', ?, ?, ?, ?, ?, ?)]], {
        uid,
        tostring(row.holder),
        toHolder,
        cid,
        name,
        tostring(payload.notes or ''),
        nowSql()
    })
    return { ok = true, message = 'Evidence transferred', evidence_uid = uid }
end

local function scheduleHearing(src, payload)
    if not hasAnyRole(src, { 'judge', 'prosecutor' }) then
        return { ok = false, message = 'Judge/prosecutor role required' }
    end
    payload = payload or {}
    local caseId = resolveCaseId(payload.case_id or payload.case_number)
    if not caseId then return { ok = false, message = 'Case not found' } end
    local scheduledFor = tostring(payload.scheduled_for or '')
    if scheduledFor == '' then return { ok = false, message = 'scheduled_for required' } end

    local cid, name = getPlayerMeta(src)
    local docketId = MySQL.insert.await([[INSERT INTO hh_doj_hearings
        (case_id, hearing_type, courtroom, scheduled_for, status, created_by_cid, created_by_name, created_at)
        VALUES (?, ?, ?, ?, 'scheduled', ?, ?, ?)]], {
        caseId,
        tostring(payload.hearing_type or 'arraignment'),
        tostring(payload.courtroom or (Config.Courtrooms and Config.Courtrooms[1]) or 'Courtroom A'),
        scheduledFor,
        cid,
        name,
        nowSql()
    })

    MySQL.update.await('UPDATE hh_doj_cases SET status = ?, updated_at = ? WHERE id = ?', {
        'pending_trial',
        nowSql(),
        caseId
    })
    return { ok = true, message = 'Hearing scheduled', hearing_id = docketId, case_id = caseId }
end

local function intakeInmate(src, payload)
    if not hasAnyRole(src, { 'corrections', 'judge' }) then
        return { ok = false, message = 'DOC/judge role required' }
    end
    payload = payload or {}
    local citizenid = tostring(payload.citizenid or '')
    if citizenid == '' then return { ok = false, message = 'citizenid required' } end
    local inmateName = tostring(payload.name or citizenid)
    local sentenceMinutes = math.max(1, math.floor(tonumber(payload.sentence_minutes) or (Config.Defaults.SentenceMinutes or 60)))
    local releaseAt = os.date('%Y-%m-%d %H:%M:%S', os.time() + sentenceMinutes * 60)
    local paroleAt = os.date('%Y-%m-%d %H:%M:%S', os.time() + math.floor(sentenceMinutes * 0.5) * 60)
    local cid, name = getPlayerMeta(src)
    local now = nowSql()

    MySQL.query.await([[INSERT INTO hh_doj_inmates
        (citizenid, name, sentence_minutes, reason, status, parole_eligible_at, release_at, intake_by_cid, intake_by_name, updated_at, created_at)
        VALUES (?, ?, ?, ?, 'incarcerated', ?, ?, ?, ?, ?, ?)
        ON DUPLICATE KEY UPDATE
        name=VALUES(name), sentence_minutes=VALUES(sentence_minutes), reason=VALUES(reason), status='incarcerated',
        parole_eligible_at=VALUES(parole_eligible_at), release_at=VALUES(release_at),
        intake_by_cid=VALUES(intake_by_cid), intake_by_name=VALUES(intake_by_name), updated_at=VALUES(updated_at)]], {
        citizenid,
        inmateName,
        sentenceMinutes,
        tostring(payload.reason or ''),
        paroleAt,
        releaseAt,
        cid,
        name,
        now,
        now
    })

    local target = QBCore.Functions.GetPlayerByCitizenId(citizenid)
    if target then
        target.Functions.SetMetaData('injail', sentenceMinutes)
        TriggerClientEvent('QBCore:Notify', target.PlayerData.source, ('DOC intake: %d minutes'):format(sentenceMinutes), 'error')
    end

    return { ok = true, message = 'Inmate intake complete', citizenid = citizenid, release_at = releaseAt }
end

local function releaseInmate(src, payload)
    if not hasAnyRole(src, { 'corrections', 'judge' }) then
        return { ok = false, message = 'DOC/judge role required' }
    end
    payload = payload or {}
    local citizenid = tostring(payload.citizenid or '')
    if citizenid == '' then return { ok = false, message = 'citizenid required' } end

    MySQL.update.await("UPDATE hh_doj_inmates SET status='released', release_at=?, updated_at=? WHERE citizenid=?", {
        nowSql(),
        nowSql(),
        citizenid
    })
    local target = QBCore.Functions.GetPlayerByCitizenId(citizenid)
    if target then
        target.Functions.SetMetaData('injail', 0)
        TriggerClientEvent('QBCore:Notify', target.PlayerData.source, 'You were released by DOC', 'success')
    end
    return { ok = true, message = 'Inmate released', citizenid = citizenid }
end

local function createProbation(src, payload)
    if not hasAnyRole(src, { 'judge', 'prosecutor', 'corrections' }) then
        return { ok = false, message = 'Unauthorized' }
    end
    payload = payload or {}
    local citizenid = tostring(payload.citizenid or '')
    if citizenid == '' then return { ok = false, message = 'citizenid required' } end
    local personName = tostring(payload.name or citizenid)
    local caseId = resolveCaseId(payload.case_id or payload.case_number)
    local startAt = nowSql()
    local endAt = inDays(payload.duration_days or Config.Defaults.ProbationDays or 14)
    local cid, name = getPlayerMeta(src)
    local now = nowSql()

    local id = MySQL.insert.await([[INSERT INTO hh_doj_probation
        (citizenid, name, case_id, status, violation_count, conditions_text, notes, officer_cid, officer_name, start_at, end_at, updated_at, created_at)
        VALUES (?, ?, ?, 'active', 0, ?, ?, ?, ?, ?, ?, ?, ?)]], {
        citizenid,
        personName,
        caseId,
        tostring(payload.conditions_text or ''),
        tostring(payload.notes or ''),
        cid,
        name,
        startAt,
        endAt,
        now,
        now
    })

    return { ok = true, message = 'Probation order created', probation_id = id, end_at = endAt }
end

local function addProbationViolation(src, payload)
    if not hasAnyRole(src, { 'police', 'corrections', 'prosecutor' }) then
        return { ok = false, message = 'Unauthorized' }
    end
    payload = payload or {}
    local id = tonumber(payload.probation_id)
    if not id then return { ok = false, message = 'probation_id required' } end
    local row = MySQL.single.await('SELECT * FROM hh_doj_probation WHERE id = ? LIMIT 1', { id })
    if not row then return { ok = false, message = 'Probation order not found' } end
    if tostring(row.status) ~= 'active' then return { ok = false, message = 'Probation not active' } end

    local addNote = tostring(payload.notes or 'Probation violation')
    MySQL.update.await([[UPDATE hh_doj_probation
        SET violation_count = violation_count + 1,
            notes = CONCAT(IFNULL(notes,''), CASE WHEN IFNULL(notes,'') = '' THEN '' ELSE '\n' END, ?),
            updated_at = ?
        WHERE id = ?]], { addNote, nowSql(), id })

    local warrantRequestId = nil
    if payload.auto_warrant == true or (payload.auto_warrant == nil and Config.Defaults.AutoWarrantOnProbationViolation == true) then
        local cid, name = getPlayerMeta(src)
        warrantRequestId = MySQL.insert.await([[INSERT INTO hh_doj_warrant_requests
            (case_id, request_type, target_cid, target_name, reason, status, requested_by_cid, requested_by_name, created_at, updated_at)
            VALUES (?, 'probation_violation', ?, ?, ?, 'pending', ?, ?, ?, ?)]], {
            row.case_id,
            row.citizenid,
            row.name,
            ('Probation violation: %s'):format(addNote),
            cid,
            name,
            nowSql(),
            nowSql()
        })
    end

    return { ok = true, message = 'Probation violation recorded', probation_id = id, warrant_request_id = warrantRequestId }
end

local function createCivil(src, payload)
    local cid, name = getPlayerMeta(src)
    if not cid then return { ok = false, message = 'Player not loaded' } end
    payload = payload or {}
    local defendantName = tostring(payload.defendant_name or '')
    local summary = tostring(payload.summary or '')
    if defendantName == '' or summary == '' then
        return { ok = false, message = 'defendant_name and summary required' }
    end
    local filingId = MySQL.insert.await([[INSERT INTO hh_doj_civil
        (plaintiff_cid, plaintiff_name, defendant_cid, defendant_name, filing_type, summary, status, resolution, updated_at, created_at)
        VALUES (?, ?, ?, ?, ?, ?, 'open', NULL, ?, ?)]], {
        cid,
        name,
        payload.defendant_cid and tostring(payload.defendant_cid) or nil,
        defendantName,
        tostring(payload.filing_type or 'civil'),
        summary,
        nowSql(),
        nowSql()
    })
    return { ok = true, message = 'Civil filing created', filing_id = filingId }
end

local function createPleaDeal(src, payload)
    if not hasAnyRole(src, { 'judge', 'prosecutor', 'defense' }) then
        return { ok = false, message = 'Unauthorized' }
    end
    payload = payload or {}
    local caseId = resolveCaseId(payload.case_id or payload.case_number)
    if not caseId then return { ok = false, message = 'Case not found' } end

    local offerSummary = tostring(payload.offer_summary or '')
    if offerSummary == '' then return { ok = false, message = 'offer_summary required' } end

    local cid, name = getPlayerMeta(src)
    local now = nowSql()
    local expiresAt = nil
    if payload.expiry_hours and tonumber(payload.expiry_hours) then
        expiresAt = inHours(payload.expiry_hours)
    end

    local pleaId = MySQL.insert.await([[INSERT INTO hh_doj_plea_deals
        (case_id, status, offer_summary, terms_text, offered_to_cid, offered_to_name, offered_by_cid, offered_by_name, expires_at, created_at, updated_at)
        VALUES (?, 'proposed', ?, ?, ?, ?, ?, ?, ?, ?, ?)]], {
        caseId,
        offerSummary,
        tostring(payload.terms_text or ''),
        payload.offered_to_cid and tostring(payload.offered_to_cid) or nil,
        payload.offered_to_name and tostring(payload.offered_to_name) or nil,
        cid,
        name,
        expiresAt,
        now,
        now
    })

    local eventData = ('Plea offer #%d: %s'):format(pleaId, offerSummary)
    MySQL.insert.await([[INSERT INTO hh_doj_case_events
        (case_id, event_type, event_data, actor_cid, actor_name, created_at)
        VALUES (?, 'plea_offer', ?, ?, ?, ?)]], {
        caseId,
        eventData,
        cid,
        name,
        now
    })
    MySQL.update.await('UPDATE hh_doj_cases SET updated_at=? WHERE id=?', { now, caseId })
    return { ok = true, message = 'Plea offer created', plea_id = pleaId, case_id = caseId, status = 'proposed' }
end

local function updatePleaDealStatus(src, payload)
    if not hasAnyRole(src, { 'judge', 'prosecutor', 'defense' }) then
        return { ok = false, message = 'Unauthorized' }
    end
    payload = payload or {}
    local pleaId = tonumber(payload.plea_id)
    if not pleaId then return { ok = false, message = 'plea_id required' } end

    local status = tostring(payload.status or ''):lower()
    if not VALID_PLEA_STATUSES[status] then
        return { ok = false, message = 'Invalid plea status' }
    end

    local row = MySQL.single.await('SELECT id, case_id, status FROM hh_doj_plea_deals WHERE id = ? LIMIT 1', { pleaId })
    if not row then return { ok = false, message = 'Plea offer not found' } end

    local currentStatus = tostring(row.status or '')
    if (currentStatus == 'accepted' or currentStatus == 'rejected' or currentStatus == 'withdrawn')
        and status ~= currentStatus and not hasRole(src, 'judge') then
        return { ok = false, message = 'Only judge can modify finalized plea status' }
    end

    local cid, name = getPlayerMeta(src)
    local now = nowSql()
    local notes = tostring(payload.review_notes or '')
    MySQL.update.await([[UPDATE hh_doj_plea_deals
        SET status=?, reviewed_by_cid=?, reviewed_by_name=?, review_notes=?, updated_at=?
        WHERE id=?]], {
        status,
        cid,
        name,
        notes,
        now,
        pleaId
    })

    MySQL.insert.await([[INSERT INTO hh_doj_case_events
        (case_id, event_type, event_data, actor_cid, actor_name, created_at)
        VALUES (?, ?, ?, ?, ?, ?)]], {
        row.case_id,
        ('plea_%s'):format(status),
        ('Plea offer #%d updated to %s%s'):format(
            pleaId,
            status,
            notes ~= '' and (' - ' .. notes) or ''
        ),
        cid,
        name,
        now
    })
    MySQL.update.await('UPDATE hh_doj_cases SET updated_at=? WHERE id=?', { now, row.case_id })
    return { ok = true, message = 'Plea status updated', plea_id = pleaId, case_id = row.case_id, status = status }
end

local function seizeAsset(src, payload)
    if not hasRole(src, 'police') then return { ok = false, message = 'Police role required' } end
    payload = payload or {}
    local ownerName = tostring(payload.owner_name or '')
    local assetType = tostring(payload.asset_type or '')
    local assetIdentifier = tostring(payload.asset_identifier or '')
    local reason = tostring(payload.reason or '')
    if ownerName == '' or assetType == '' or assetIdentifier == '' or reason == '' then
        return { ok = false, message = 'owner_name, asset_type, asset_identifier, reason required' }
    end
    local cid, name = getPlayerMeta(src)
    local caseId = resolveCaseId(payload.case_id or payload.case_number)
    local id = MySQL.insert.await([[INSERT INTO hh_doj_assets
        (case_id, citizenid, owner_name, asset_type, asset_identifier, reason, status, seized_by_cid, seized_by_name, seized_at, released_at)
        VALUES (?, ?, ?, ?, ?, ?, 'seized', ?, ?, ?, NULL)]], {
        caseId,
        payload.citizenid and tostring(payload.citizenid) or nil,
        ownerName,
        assetType,
        assetIdentifier,
        reason,
        cid,
        name,
        nowSql()
    })
    return { ok = true, message = 'Asset seized', asset_id = id }
end

local function releaseAsset(src, payload)
    if not hasAnyRole(src, { 'judge', 'prosecutor' }) then
        return { ok = false, message = 'Judge/prosecutor role required' }
    end
    payload = payload or {}
    local id = tonumber(payload.asset_id)
    if not id then return { ok = false, message = 'asset_id required' } end
    MySQL.update.await("UPDATE hh_doj_assets SET status='released', released_at=? WHERE id=?", { nowSql(), id })
    return { ok = true, message = 'Asset released', asset_id = id }
end

local function getDashboard(src)
    if not hasAnyRole(src, { 'judge', 'prosecutor', 'defense', 'corrections', 'police' }) then
        return { ok = false, message = 'Unauthorized' }
    end
    local c1 = MySQL.single.await("SELECT COUNT(*) c FROM hh_doj_cases WHERE status IN ('open','pending_trial','trial','filed')", {})
    local c2 = MySQL.single.await("SELECT COUNT(*) c FROM hh_doj_warrant_requests WHERE status='pending'", {})
    local c3 = MySQL.single.await("SELECT COUNT(*) c FROM hh_doj_warrants WHERE status='active'", {})
    local c4 = MySQL.single.await("SELECT COUNT(*) c FROM hh_doj_inmates WHERE status='incarcerated'", {})
    local c5 = MySQL.single.await("SELECT COUNT(*) c FROM hh_doj_probation WHERE status='active'", {})
    return {
        ok = true,
        message = 'ok',
        counts = {
            open_cases = tonumber(c1 and c1.c or 0),
            pending_warrant_requests = tonumber(c2 and c2.c or 0),
            active_warrants = tonumber(c3 and c3.c or 0),
            incarcerated = tonumber(c4 and c4.c or 0),
            active_probation = tonumber(c5 and c5.c or 0)
        }
    }
end

local function listCases(src, filters)
    if not hasAnyRole(src, { 'judge', 'prosecutor', 'defense', 'corrections', 'police' }) then
        return { ok = false, message = 'Unauthorized' }
    end
    filters = filters or {}
    local sql = "SELECT id, case_number, case_type, title, status, defendant_name, created_at, updated_at FROM hh_doj_cases WHERE 1=1"
    local params = {}
    if filters.status and tostring(filters.status) ~= '' then
        sql = sql .. " AND status = ?"
        params[#params + 1] = tostring(filters.status)
    end
    if filters.search and tostring(filters.search) ~= '' then
        local s = '%' .. tostring(filters.search) .. '%'
        sql = sql .. " AND (case_number LIKE ? OR title LIKE ? OR defendant_name LIKE ?)"
        params[#params + 1] = s
        params[#params + 1] = s
        params[#params + 1] = s
    end
    sql = sql .. " ORDER BY id DESC LIMIT ?"
    params[#params + 1] = clampLimit(filters.limit)
    return { ok = true, message = 'ok', rows = MySQL.query.await(sql, params) }
end

local function getCaseDetail(src, ref)
    if not hasAnyRole(src, { 'judge', 'prosecutor', 'defense', 'corrections', 'police' }) then
        return { ok = false, message = 'Unauthorized' }
    end
    local caseId = resolveCaseId(ref)
    if not caseId then return { ok = false, message = 'Case not found' } end
    return {
        ok = true,
        message = 'ok',
        case_data = MySQL.single.await('SELECT * FROM hh_doj_cases WHERE id = ? LIMIT 1', { caseId }),
        case_events = MySQL.query.await('SELECT * FROM hh_doj_case_events WHERE case_id = ? ORDER BY id DESC', { caseId }),
        warrant_requests = MySQL.query.await('SELECT * FROM hh_doj_warrant_requests WHERE case_id = ? ORDER BY id DESC', { caseId }),
        warrants = MySQL.query.await('SELECT * FROM hh_doj_warrants WHERE case_id = ? ORDER BY id DESC', { caseId }),
        plea_deals = MySQL.query.await('SELECT * FROM hh_doj_plea_deals WHERE case_id = ? ORDER BY id DESC', { caseId }),
        hearings = MySQL.query.await('SELECT * FROM hh_doj_hearings WHERE case_id = ? ORDER BY scheduled_for ASC', { caseId }),
        evidence = MySQL.query.await('SELECT * FROM hh_doj_evidence WHERE case_id = ? ORDER BY id DESC', { caseId }),
        assets = MySQL.query.await('SELECT * FROM hh_doj_assets WHERE case_id = ? ORDER BY id DESC', { caseId })
    }
end

QBCore.Functions.CreateCallback('hh-dojdoc:server:getDashboard', function(src, cb) cb(getDashboard(src)) end)
QBCore.Functions.CreateCallback('hh-dojdoc:server:listCases', function(src, cb, filters) cb(listCases(src, filters)) end)
QBCore.Functions.CreateCallback('hh-dojdoc:server:getCaseDetail', function(src, cb, ref) cb(getCaseDetail(src, ref)) end)
QBCore.Functions.CreateCallback('hh-dojdoc:server:createCase', function(src, cb, payload) cb(createCase(src, payload)) end)
QBCore.Functions.CreateCallback('hh-dojdoc:server:updateCaseStatus', function(src, cb, payload) cb(updateCaseStatus(src, payload)) end)
QBCore.Functions.CreateCallback('hh-dojdoc:server:addCaseEvent', function(src, cb, payload) cb(addCaseEvent(src, payload)) end)
QBCore.Functions.CreateCallback('hh-dojdoc:server:requestWarrant', function(src, cb, payload) cb(requestWarrant(src, payload)) end)
QBCore.Functions.CreateCallback('hh-dojdoc:server:reviewWarrantRequest', function(src, cb, payload) cb(reviewWarrantRequest(src, payload)) end)
QBCore.Functions.CreateCallback('hh-dojdoc:server:serveWarrant', function(src, cb, payload) cb(serveWarrant(src, payload)) end)
QBCore.Functions.CreateCallback('hh-dojdoc:server:submitEvidence', function(src, cb, payload) cb(submitEvidence(src, payload)) end)
QBCore.Functions.CreateCallback('hh-dojdoc:server:transferEvidence', function(src, cb, payload) cb(transferEvidence(src, payload)) end)
QBCore.Functions.CreateCallback('hh-dojdoc:server:scheduleHearing', function(src, cb, payload) cb(scheduleHearing(src, payload)) end)
QBCore.Functions.CreateCallback('hh-dojdoc:server:intakeInmate', function(src, cb, payload) cb(intakeInmate(src, payload)) end)
QBCore.Functions.CreateCallback('hh-dojdoc:server:releaseInmate', function(src, cb, payload) cb(releaseInmate(src, payload)) end)
QBCore.Functions.CreateCallback('hh-dojdoc:server:createProbation', function(src, cb, payload) cb(createProbation(src, payload)) end)
QBCore.Functions.CreateCallback('hh-dojdoc:server:addProbationViolation', function(src, cb, payload) cb(addProbationViolation(src, payload)) end)
QBCore.Functions.CreateCallback('hh-dojdoc:server:createCivil', function(src, cb, payload) cb(createCivil(src, payload)) end)
QBCore.Functions.CreateCallback('hh-dojdoc:server:createPleaDeal', function(src, cb, payload) cb(createPleaDeal(src, payload)) end)
QBCore.Functions.CreateCallback('hh-dojdoc:server:updatePleaDealStatus', function(src, cb, payload) cb(updatePleaDealStatus(src, payload)) end)
QBCore.Functions.CreateCallback('hh-dojdoc:server:seizeAsset', function(src, cb, payload) cb(seizeAsset(src, payload)) end)
QBCore.Functions.CreateCallback('hh-dojdoc:server:releaseAsset', function(src, cb, payload) cb(releaseAsset(src, payload)) end)

RegisterNetEvent('hh-dojdoc:server:createCase', function(payload)
    local src = source
    TriggerClientEvent('hh-dojdoc:client:operationResult', src, 'createCase', createCase(src, payload))
end)

RegisterNetEvent('hh-dojdoc:server:requestWarrant', function(payload)
    local src = source
    TriggerClientEvent('hh-dojdoc:client:operationResult', src, 'requestWarrant', requestWarrant(src, payload))
end)

RegisterNetEvent('hh-dojdoc:server:submitEvidence', function(payload)
    local src = source
    TriggerClientEvent('hh-dojdoc:client:operationResult', src, 'submitEvidence', submitEvidence(src, payload))
end)

exports('GetActiveWarrantsForCitizen', function(citizenid)
    return MySQL.query.await("SELECT * FROM hh_doj_warrants WHERE status='active' AND target_cid = ? ORDER BY id DESC", { tostring(citizenid or '') })
end)

exports('GetCaseByNumber', function(caseNumber)
    local caseId = resolveCaseId(caseNumber)
    if not caseId then return nil end
    return MySQL.single.await('SELECT * FROM hh_doj_cases WHERE id = ? LIMIT 1', { caseId })
end)

exports('CreateEvidenceRecord', function(payload, createdByCid, createdByName)
    payload = payload or {}
    local uid = ('EVD-%s-%05d'):format(os.date('%y%m%d'), math.random(10000, 99999))
    local caseId = resolveCaseId(payload.case_id or payload.case_number)
    local holder = tostring(payload.holder or createdByCid or 'SYSTEM')
    MySQL.insert.await([[INSERT INTO hh_doj_evidence
        (evidence_uid, case_id, item_name, details, holder, created_by_cid, created_by_name, created_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?)]], {
        uid,
        caseId,
        tostring(payload.item_name or 'unknown_evidence'),
        tostring(payload.details or ''),
        holder,
        tostring(createdByCid or 'SYSTEM'),
        tostring(createdByName or 'SYSTEM'),
        nowSql()
    })
    MySQL.insert.await([[INSERT INTO hh_doj_evidence_chain
        (evidence_uid, action, from_holder, to_holder, actor_cid, actor_name, notes, created_at)
        VALUES (?, 'submitted', ?, ?, ?, ?, ?, ?)]], {
        uid,
        'N/A',
        holder,
        tostring(createdByCid or 'SYSTEM'),
        tostring(createdByName or 'SYSTEM'),
        tostring(payload.notes or 'Initial submission'),
        nowSql()
    })
    return uid
end)

local function autoMaintenance()
    MySQL.update.await("UPDATE hh_doj_warrants SET status='expired' WHERE status='active' AND expires_at IS NOT NULL AND expires_at <= ?", { nowSql() })
    MySQL.update.await("UPDATE hh_doj_probation SET status='completed', updated_at=? WHERE status='active' AND end_at <= ?", { nowSql(), nowSql() })
    local due = MySQL.query.await("SELECT citizenid FROM hh_doj_inmates WHERE status='incarcerated' AND release_at <= ?", { nowSql() })
    if #due > 0 then
        MySQL.update.await("UPDATE hh_doj_inmates SET status='released', updated_at=? WHERE status='incarcerated' AND release_at <= ?", { nowSql(), nowSql() })
        for _, row in ipairs(due) do
            local target = QBCore.Functions.GetPlayerByCitizenId(row.citizenid)
            if target then target.Functions.SetMetaData('injail', 0) end
        end
    end
end

if Config.Commands and Config.Commands.Enabled then
    QBCore.Commands.Add(Config.Commands.StatsCommand or 'dojstats', 'Show DOJ/DOC suite stats', {}, false, function(src)
        local dashboard = getDashboard(src)
        if src == 0 then
            print('[hh_dojdoc_suite] ' .. json.encode(dashboard.counts or {}))
            return
        end
        if not dashboard.ok then
            TriggerClientEvent('QBCore:Notify', src, dashboard.message or 'Unauthorized', 'error')
            return
        end
        local c = dashboard.counts or {}
        TriggerClientEvent('QBCore:Notify', src, ('Cases:%d Pending:%d Warrants:%d Inmates:%d Probation:%d'):format(
            c.open_cases or 0,
            c.pending_warrant_requests or 0,
            c.active_warrants or 0,
            c.incarcerated or 0,
            c.active_probation or 0
        ), 'primary')
    end)
end

AddEventHandler('onResourceStart', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end
    ensureSchema()
end)

CreateThread(function()
    while true do
        Wait(60000)
        autoMaintenance()
    end
end)
