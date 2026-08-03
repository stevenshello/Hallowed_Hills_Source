GangDB = {}
GangDB.__index = GangDB

local QBCore = exports['qb-core']:GetCoreObject()

local function getCitizenId(src)
  local Player = QBCore.Functions.GetPlayer(src)
  return Player and Player.PlayerData and Player.PlayerData.citizenid or nil
end

local function normalizeGangLabel(label)
  local value = tostring(label or ''):gsub('^%s+', ''):gsub('%s+$', '')
  value = value:gsub('%s+', ' ')
  return value
end

local function normalizedGangLookupKey(label)
  return string.lower(normalizeGangLabel(label))
end

local function getCharacterNameByCitizenId(citizenid)
  if not citizenid or citizenid == '' then
    return nil
  end

  local player = QBCore.Functions.GetPlayerByCitizenId(citizenid)
  if player and player.PlayerData then
    local charinfo = player.PlayerData.charinfo or {}
    local fullName = (tostring(charinfo.firstname or '') .. ' ' .. tostring(charinfo.lastname or '')):gsub('^%s+', ''):gsub('%s+$', '')
    if fullName ~= '' then
      return fullName
    end
    return GetPlayerName(player.PlayerData.source)
  end

  local row = MySQL.query.await('SELECT charinfo FROM players WHERE citizenid = ? LIMIT 1', { citizenid })
  if row and row[1] and row[1].charinfo then
    local charinfo = json.decode(row[1].charinfo) or {}
    local fullName = (tostring(charinfo.firstname or '') .. ' ' .. tostring(charinfo.lastname or '')):gsub('^%s+', ''):gsub('%s+$', '')
    if fullName ~= '' then
      return fullName
    end
  end

  return nil
end

local function fetchGangById(gangId)
  local rows = MySQL.query.await('SELECT * FROM gc_gangs WHERE id = ?', { gangId })
  return rows and rows[1] or nil
end

local function fetchMembers(gangId)
  return MySQL.query.await('SELECT identifier, `rank` FROM gc_gang_members WHERE gang_id = ?', { gangId }) or {}
end

local function fetchLogs(gangId, limit)
  return MySQL.query.await('SELECT entry, created_at FROM gc_gang_logs WHERE gang_id = ? ORDER BY id DESC LIMIT ?', { gangId, limit or 50 }) or {}
end

local function tasksOk(tasksJson, context)
  local ok = true
  local t = {}
  local ctx = (type(context) == 'table') and context or {}

  if type(ctx.tasks) == 'table' then
    t = ctx.tasks
  elseif tasksJson and tasksJson ~= '' then
    t = json.decode(tasksJson) or {}
  end

  local memberCount = tonumber(ctx.memberCount)
  local cashBalance = tonumber(ctx.cashBalance)

  for _, need in ipairs(Config.GangTasks) do
    local raw = t[need.key]
    local v = 0
    if type(raw) == 'table' then
      v = tonumber(raw.current or raw.value) or 0
    else
      v = tonumber(raw) or 0
    end

    -- Keep official-status checks aligned with what the UI shows for these tasks.
    if need.key == 'members' and memberCount then
      v = math.max(v, memberCount)
    elseif need.key == 'cash' and cashBalance then
      v = math.max(v, cashBalance)
    end

    if v < (tonumber(need.target) or 0) then
      ok = false
      break
    end
  end
  return ok
end

function GangDB:getSelfGang(src)
  local cid = getCitizenId(src); if not cid then return nil end
  local mem = MySQL.query.await('SELECT g.* , m.`rank` as myrank FROM gc_gang_members m JOIN gc_gangs g ON g.id = m.gang_id WHERE m.identifier = ? ORDER BY m.`rank` ASC, m.id DESC LIMIT 1', { cid })
  local row = mem and mem[1] or nil
  if not row then return nil end

  local members = fetchMembers(row.id)
  local memberMap = {}
  for _, m in ipairs(members) do
    local name = m.identifier
    for _, pid in ipairs(GetPlayers()) do
      local Player = QBCore.Functions.GetPlayer(tonumber(pid))
      if Player and Player.PlayerData and Player.PlayerData.citizenid == m.identifier then
        name = Player.PlayerData.charinfo and (Player.PlayerData.charinfo.firstname .. ' ' .. Player.PlayerData.charinfo.lastname) or GetPlayerName(tonumber(pid))
        break
      end
    end
    memberMap[m.identifier] = { rank = m.rank, name = name }
  end

  local logs = fetchLogs(row.id, 50)
  local tasks = {}
  if row.tasks and row.tasks ~= '' then
    tasks = json.decode(row.tasks) or {}
  end

  return {
    id = tostring(row.id),
    label = row.label,
    freq = row.freq or 0,
    official = tasksOk(row.tasks),
    cash = row.cash or 0,
    members = memberMap,
    ranks = Config.Ranks,
    tasks = tasks,
    log = logs
  }
end

function GangDB:getRankPermissionOverrides(gangId)
  local rows = MySQL.query.await('SELECT `rank`, `permissions` FROM gc_gang_ranks WHERE gang_id = ?', { gangId }) or {}
  local out = {}
  for _, row in ipairs(rows) do
    local rankId = tonumber(row.rank)
    if rankId then
      local perms = row.permissions
      if type(perms) == 'string' and perms ~= '' then
        perms = json.decode(perms) or {}
      end
      if type(perms) == 'table' then
        out[rankId] = perms
      end
    end
  end
  return out
end

function GangDB:getRankPermissions(gangId, rank)
  local rankId = tonumber(rank)
  if not rankId then return {} end

  local merged = {}
  local base = Config.Ranks[rankId]
  if base and base.perms then
    for k, v in pairs(base.perms) do
      merged[k] = (v == true)
    end
  end

  local overrides = self:getRankPermissionOverrides(gangId)
  local overridePerms = overrides[rankId]
  if overridePerms then
    for k, v in pairs(overridePerms) do
      merged[k] = (v == true)
    end
  end

  return merged
end

function GangDB:hasPerm(gangId, src, perm)
  local cid = getCitizenId(src); if not cid then return false end
  local r = MySQL.query.await('SELECT `rank` FROM gc_gang_members WHERE gang_id = ? AND identifier = ?', { gangId, cid })
  local rank = r and r[1] and tonumber(r[1].rank) or nil
  if not rank then return false end

  -- Leader retains full control.
  if rank == 1 then return true end

  local perms = self:getRankPermissions(gangId, rank)
  return perms[perm] == true
end

-- Debugged createGang function
function GangDB:findGangByLabel(label)
  local normalized = normalizedGangLookupKey(label)
  if normalized == '' then
    return nil
  end

  local rows = MySQL.query.await('SELECT id, label FROM gc_gangs') or {}
  for _, row in ipairs(rows) do
    if normalizedGangLookupKey(row.label) == normalized then
      return row
    end
  end

  return nil
end

function GangDB:createGang(label, ownerSrc)
  label = normalizeGangLabel(label)
  print('[DEBUG GANG] createGang: Starting for label:', label, 'src:', ownerSrc)

  if label == '' then
    print('[ERROR GANG] createGang: invalid/empty label')
    return nil, 'invalid_label'
  end

  local existingGang = self:findGangByLabel(label)
  if existingGang and existingGang.id then
    print('[ERROR GANG] createGang: duplicate label blocked for', label)
    return nil, 'duplicate_label'
  end

  local ins = MySQL.insert.await('INSERT INTO gc_gangs (label, freq, cash, tasks) VALUES (?, 0, 0, ?)', { label, json.encode({}) })
  print('[DEBUG GANG] createGang: Gang insert result (ins):', ins)

  if not ins then
    print('[ERROR GANG] createGang: failed to insert gang')
    return nil
  end

  local gid = tostring(ins)
  local cid = getCitizenId(ownerSrc)
  print('[DEBUG GANG] createGang: gid =', gid, 'cid =', tostring(cid))

  if not cid then
    print('[ERROR GANG] createGang: no citizenid found')
    -- Clean up the gang if no leader can be added
    MySQL.update.await('DELETE FROM gc_gangs WHERE id = ?', { ins })
    return nil
  end

  local memberIns = MySQL.insert.await('INSERT INTO gc_gang_members (gang_id, identifier, `rank`) VALUES (?, ?, 1) ON DUPLICATE KEY UPDATE `rank` = 1', { gid, cid })
  print('[DEBUG GANG] createGang: member insert result:', memberIns)

  if not memberIns then
    print('[ERROR GANG] createGang: failed to add leader to members')
    -- Clean up the gang if member insert fails
    MySQL.update.await('DELETE FROM gc_gangs WHERE id = ?', { ins })
    return nil
  end

  self:addLog(gid, (GetPlayerName(ownerSrc) or 'Player') .. ' created the gang')
  print('[DEBUG GANG] createGang: Success, gid:', gid)
  return gid
end

function GangDB:setFrequency(gangId, freq)
  MySQL.update.await('UPDATE gc_gangs SET freq = ? WHERE id = ?', { tonumber(freq) or 0, gangId })
end

-- Invites stored by citizenid
function GangDB:addInviteBySrc(gangId, targetSrc)
  local cid = getCitizenId(targetSrc);
  print('[GangDB] addInviteBySrc: Target playersrc=' .. tostring(targetSrc))
  print('[GangDB] addInviteBySrc: Target citizenid=' .. tostring(cid))

  if not cid then
    print('[GangDB] addInviteBySrc: No citizen ID found for target!')
    return false
  end

  -- Check if invite already exists for this gang+citizenid combination
  local existingInvites = MySQL.query.await('SELECT id FROM gc_gang_invites WHERE gang_id = ? AND identifier = ? LIMIT 1', { gangId, cid })
  if existingInvites and existingInvites[1] then
    print('[GangDB] addInviteBySrc: Invite already exists for gang ' .. tostring(gangId) .. ' and citizen ' .. cid)
    return true  -- Return true since invite effectively exists
  end

  local insertResult = MySQL.insert.await('INSERT INTO gc_gang_invites (gang_id, identifier) VALUES (?, ?)', { gangId, cid })
  if insertResult then
    print('[GangDB] addInviteBySrc: New invite added - Gang:' .. tostring(gangId) .. ' Citizen:' .. cid)
    return true
  else
    print('[GangDB] addInviteBySrc: Failed to insert new invite')
    return false
  end
end

function GangDB:getInvitesBySrc(targetSrc)
  local cid = getCitizenId(targetSrc); if not cid then return {} end
  local rows = MySQL.query.await('SELECT i.gang_id as idnum, g.label FROM gc_gang_invites i JOIN gc_gangs g ON g.id = i.gang_id WHERE i.identifier = ?', { cid }) or {}
  local list = {}
  for _, r in ipairs(rows) do table.insert(list, { id = tostring(r.idnum), label = r.label }) end
  return list
end

function GangDB:getInvitesByCitizenId(citizenid)
  if not citizenid or citizenid == '' then return {} end
  local rows = MySQL.query.await('SELECT i.gang_id as idnum, g.label FROM gc_gang_invites i JOIN gc_gangs g ON g.id = i.gang_id WHERE i.identifier = ?', { citizenid }) or {}
  local list = {}
  for _, r in ipairs(rows) do
    table.insert(list, { id = tostring(r.idnum), label = r.label })
  end
  return list
end

function GangDB:getDisplayNameBySource(src)
  local cid = getCitizenId(src)
  if not cid then
    return GetPlayerName(src)
  end
  return getCharacterNameByCitizenId(cid) or GetPlayerName(src)
end

function GangDB:acceptInviteBySrc(gangId, src)
  local cid = getCitizenId(src); if not cid then return false end
  local inv = MySQL.query.await('SELECT * FROM gc_gang_invites WHERE gang_id = ? AND identifier = ? LIMIT 1', { gangId, cid })
  if not inv or not inv[1] then return false end
  MySQL.query.await('DELETE FROM gc_gang_invites WHERE gang_id = ? AND identifier = ?', { gangId, cid })
  MySQL.insert.await('INSERT INTO gc_gang_members (gang_id, identifier, `rank`) VALUES (?, ?, 3) ON DUPLICATE KEY UPDATE `rank` = VALUES(`rank`)', { gangId, cid })
  self:addLog(gangId, (GetPlayerName(src) or 'Player') .. ' joined the gang')
  return true
end

function GangDB:setRankBySrc(gangId, targetSrc, rank)
  local Player = QBCore.Functions.GetPlayer(targetSrc)
  local cid = Player and Player.PlayerData and Player.PlayerData.citizenid or nil
  if not cid then return false end
  if not Config.Ranks[tonumber(rank)] then return false end
  local changed = MySQL.update.await('UPDATE gc_gang_members SET `rank` = ? WHERE gang_id = ? AND identifier = ?', { tonumber(rank), gangId, cid })
  return (changed or 0) > 0
end

-- Kicks a member (by citizenid) from a specific gang with safe SQL checks.
function GangDB:kickMemberByCitizenId(gangId, citizenid)
  if not gangId or not citizenid then
    print('^3[GANG]^7 kickMemberByCitizenId: missing gangId or citizenid')
    return false
  end

  -- Verify the target is actually in this gang
  local countResult = MySQL.scalar.await('SELECT COUNT(*) FROM gc_gang_members WHERE gang_id = ? AND identifier = ?', { gangId, citizenid })
  local count = 0
  if countResult ~= nil then
    count = tonumber(countResult) or 0
  end

  if count <= 0 then
    print('^3[GANG]^7 kickMemberByCitizenId: target not in gang or bad query, count:', count)
    return false
  end

  -- Perform the removal
  local affected = MySQL.update.await('DELETE FROM gc_gang_members WHERE gang_id = ? AND identifier = ?', { gangId, citizenid })

  -- Safely handle the affected rows result
  if affected and affected > 0 then
    self:addLog(gangId, 'Kicked member ' .. citizenid)
    print(('^3[GANG]^7 Kicked %s from gang %s (rows %d)'):format(citizenid, tostring(gangId), affected))
    return true
  else
    print('^3[GANG]^7 kickMemberByCitizenId: DELETE returned 0 rows')
    return false
  end
end

function GangDB:setRankByCitizenId(gangId, citizenid, rank)
  if not citizenid then return false end

  if not Config.Ranks[tonumber(rank)] then return false end

  -- Check if the citizenid is actually a member of this gang first
  local checkMember = MySQL.query.await('SELECT identifier FROM gc_gang_members WHERE gang_id = ? AND identifier = ?', { gangId, citizenid })
  if not checkMember or not checkMember[1] then
    return false
  end

  -- Update the rank
  local changed = MySQL.update.await('UPDATE gc_gang_members SET `rank` = ? WHERE gang_id = ? AND identifier = ?', { tonumber(rank), gangId, citizenid })

  -- Add log entry for successful rank change
  if changed and changed > 0 then
    self:addLog(gangId, ('Member rank updated for %s to %s'):format(citizenid, Config.Ranks[tonumber(rank)].name or rank))
  end

  return (changed or 0) > 0
end

function GangDB:addLog(gangId, text)
  MySQL.insert.await('INSERT INTO gc_gang_logs (gang_id, entry) VALUES (?, ?)', { gangId, text })
end

function GangDB:isOfficial(gangId)
  local g = fetchGangById(gangId); if not g then return false end
  local t = {}
  if g.tasks and g.tasks ~= '' then
    t = json.decode(g.tasks) or {}
  end
  return tasksOk(g.tasks, {
    tasks = t,
    memberCount = self:getMemberCount(gangId),
    cashBalance = tonumber(g.cash) or 0
  })
end

function GangDB:progressTask(gangId, key, amount)
  local g = fetchGangById(gangId); if not g then return end
  local t = {}; if g.tasks and g.tasks ~= '' then t = json.decode(g.tasks) or {} end
  t[key] = (t[key] or 0) + (amount or 1)
  MySQL.update.await('UPDATE gc_gangs SET tasks = ? WHERE id = ?', { json.encode(t), gangId })
end

-- Override gang task progress to exact value
function GangDB:setGangTaskProgress(gangId, key, amount)
  local g = fetchGangById(gangId); if not g then return end
  local t = {}; if g.tasks and g.tasks ~= '' then t = json.decode(g.tasks) or {} end
  t[key] = amount -- Set exact value instead of adding
  MySQL.update.await('UPDATE gc_gangs SET tasks = ? WHERE id = ?', { json.encode(t), gangId })
end

function GangDB:addCash(gangId, amount)
  MySQL.update.await('UPDATE gc_gangs SET cash = cash + ? WHERE id = ?', { tonumber(amount) or 0, gangId })
end

function GangDB:addZoneIncome(gangId, amount, notifyContext)
  local value = math.floor(tonumber(amount) or 0)
  if value <= 0 then return end

  -- Add zone income to tracking
  MySQL.update.await('UPDATE gc_gangs SET zone_income_total = COALESCE(zone_income_total, 0) + ? WHERE id = ?', { value, gangId })

  -- Progress the zone_income task
  self:progressTask(gangId, 'zone_income', value)

  -- Also add to gang cash if the gang has cash
  self:addCash(gangId, value)

  -- Notify all gang members
  local sourceType = (type(notifyContext) == 'table' and notifyContext.sourceType) or "Zone Income"
  self:notifyGangIncome(gangId, value, sourceType, notifyContext)
end

function GangDB:addRobberyIncome(gangId, amount, robberyLabel)
  local label = tostring(robberyLabel or '')
  if label == '' then
    label = 'A major robbery'
  end

  return self:addZoneIncome(gangId, amount, {
    sourceType = 'Robbery Payout',
    robberyLabel = label
  })
end

function GangDB:getZoneIncomeTotal(gangId)
  local row = MySQL.query.await('SELECT COALESCE(zone_income_total, 0) as zone_income FROM gc_gangs WHERE id = ?', { gangId })
  return row and row[1] and row[1].zone_income or 0
end

function GangDB:addMoney(gangId, amount)
  return self:addCash(gangId, amount)
end

function GangDB:removeMoney(gangId, amount)
  local result = MySQL.update.await('UPDATE gc_gangs SET cash = GREATEST(0, cash - ?) WHERE id = ?', { tonumber(amount) or 0, gangId })
  return result > 0
end

-- Gang payroll/paycheck system - ZONE-BASED
function GangDB:processGangPayroll()
  if not Config.GangPaycheckEnabled then
    print('^3[Gangs]^7 [PAYROLL] Gang payroll is disabled in config')
    return
  end

  print('^3[Gangs]^7 [PAYROLL] Processing gang payroll (ZONE-BASED)...')

  local onlinePlayers = #GetPlayers()
  local scaleByPlayers = Config.GangPaycheckPlayers ~= false
  local playerMultiplier = scaleByPlayers and math.max(1, onlinePlayers) or 1

  print(('^3[Gangs]^7 [PAYROLL] Scaling %s | online players: %d | multiplier: x%d')
    :format(scaleByPlayers and 'enabled' or 'disabled', onlinePlayers, playerMultiplier))

  -- Get all gangs
  local gangs = MySQL.query.await('SELECT id, label FROM gc_gangs', {})
  if not gangs or #gangs == 0 then
    print('^3[Gangs]^7 [PAYROLL] No gangs found for payroll processing')
    return
  end

  -- Get zones data to count owned zones per gang
  local zones = Zones:getAllStates()
  local gangZoneCounts = {}

  -- Count zones owned by each gang
  for zoneId, zoneData in pairs(zones) do
    local ownerId = zoneData.owner
    if ownerId then
      gangZoneCounts[ownerId] = (gangZoneCounts[ownerId] or 0) + 1
    end
  end

  print('^3[Gangs]^7 [PAYROLL] Zone ownership analysis complete: ', json.encode(gangZoneCounts))

  -- Process payroll for each gang
  local processedCount = 0
  local totalPayments = 0
  for _, gang in ipairs(gangs) do
    local gangId = gang.id
    local gangLabel = gang.label

    -- Calculate zone-based payment
    local zonesOwned = gangZoneCounts[tostring(gangId)] or 0
    local basePay = Config.GangPaycheckBase or 1000
    local payAmount = basePay * zonesOwned * playerMultiplier

    print(('^3[Gangs]^7 [PAYROLL] Gang %s owns %d zones, base pay: $%d, multiplier: x%d, final pay: $%d')
      :format(gangLabel, zonesOwned, basePay, playerMultiplier, payAmount))

    -- Only pay gangs that own at least 1 zone
    if zonesOwned > 0 then
      self:addCash(gangId, payAmount)
      totalPayments = totalPayments + payAmount

      -- Progress the zone_income task (payrolls count toward zone income goal)
      self:progressTask(gangId, 'zone_income', payAmount)

      -- Add log entry
      self:addLog(gangId, ('Gang Payroll: +$%s (%d zones x $%s x %d players)')
        :format(payAmount, zonesOwned, basePay, playerMultiplier))

      print(('^3[Gangs]^7 [PAYROLL] Paid $%d to gang %s (%s) - zone income progress +$%d')
        :format(payAmount, gangLabel, tostring(gangId), payAmount))

      -- Notify all gang members of the payroll
      self:notifyGangIncome(gangId, payAmount, 'Gang Payroll')
    else
      print(('^3[Gangs]^7 [PAYROLL] Gang %s owns 0 zones - no payroll payment')
        :format(gangLabel))
    end

    processedCount = processedCount + 1
  end

  print(('^3[Gangs]^7 [PAYROLL] Complete: Processed %d gangs, total payments: $%d')
    :format(processedCount, totalPayments))
end
-- Notify all gang members of income
function GangDB:notifyGangIncome(gangId, amount, sourceType, notifyContext)
  local value = math.floor(tonumber(amount) or 0)
  if value <= 0 then return end

  local members = fetchMembers(gangId)
  if not members or #members == 0 then return end

  local sourceLabel = tostring(sourceType or 'Income')
  print('^3[Gangs]^7 Notifying', #members, 'gang members of', sourceLabel .. ': $' .. value)

  local message = ('%s: +$%s added to gang bank!'):format(sourceLabel, value)
  if type(notifyContext) == 'table' and notifyContext.robberyLabel then
    local robberyLabel = tostring(notifyContext.robberyLabel or '')
    if robberyLabel ~= '' then
      message = ('%s was robbed and you received a payout of $%s'):format(robberyLabel, value)
    end
  end

  -- Notify each gang member who is online
  for _, member in ipairs(members) do
    -- Find the player's source ID from their citizenid
    for _, playerSrc in ipairs(GetPlayers()) do
      local player = QBCore.Functions.GetPlayer(tonumber(playerSrc))
      if player and player.PlayerData.citizenid == member.identifier then
        -- Send QBCore notification to this gang member
        TriggerClientEvent('QBCore:Notify', playerSrc, message, 'success', 5000)
        break
      end
    end
  end
end

-- Get payroll info for debugging
function GangDB:getPayrollInfo()
  return {
    enabled = Config.GangPaycheckEnabled or false,
    basePay = Config.GangPaycheckBase or 1000,
    interval = Config.GangPaycheckInterval or 15,
    scaleByPlayers = Config.GangPaycheckPlayers ~= false,
    playerCount = #GetPlayers()
  }
end

function GangDB:leaveGang(src)
  print('^3[GANG LEAVE]^7 Starting leave process for player:', src)

  -- Get citizen ID with debugging
  local cid = getCitizenId(src)
  print('^3[GANG LEAVE]^7 Citizen ID retrieved:', cid or 'NIL')

  if not cid then
    print('^3[GANG LEAVE]^7 FAILED: No citizen ID found for player')
    return false
  end

  -- First check if player is in a gang and get their gang info
  local memberInfo = MySQL.query.await('SELECT gm.gang_id, gm.`rank`, g.label FROM gc_gang_members gm JOIN gc_gangs g ON g.id = gm.gang_id WHERE gm.identifier = ?', { cid })
  if not memberInfo or not memberInfo[1] then
    print('^3[GANG LEAVE]^7 FAILED: Player is not in a gang')
    return false
  end

  local gangId = memberInfo[1].gang_id
  local playerRank = memberInfo[1].rank
  local gangLabel = memberInfo[1].label
  print('^3[GANG LEAVE]^7 Player is in gang:', gangLabel, 'rank:', playerRank)

  -- Count how many members are in the gang
  local memberCount = MySQL.query.await('SELECT COUNT(*) as count FROM gc_gang_members WHERE gang_id = ?', { gangId })
  local totalMembers = memberCount and memberCount[1] and memberCount[1].count or 0
  print('^3[GANG LEAVE]^7 Total members in gang:', totalMembers)

  -- If this player is the leader (rank 1), DISBAND THE ENTIRE GANG
  if playerRank == 1 then
    print('^3[GANG LEAVE]^7 LEADER LEAVING - DISBANDING GANG: ' .. gangLabel)

    -- Add disband log BEFORE deleting everything (avoids foreign key constraint error)
    self:addLog(gangId, 'Gang disbanded by leader: ' .. (GetPlayerName(src) or 'Player'))
    print('^3[GANG LEAVE]^7 Added disband log')

    -- Delete all gang logs
    MySQL.update.await('DELETE FROM gc_gang_logs WHERE gang_id = ?', { gangId })
    print('^3[GANG LEAVE]^7 Deleted gang logs')

    -- Delete all gang invites
    MySQL.update.await('DELETE FROM gc_gang_invites WHERE gang_id = ?', { gangId })
    print('^3[GANG LEAVE]^7 Deleted gang invites')

    -- Delete all gang members
    MySQL.update.await('DELETE FROM gc_gang_members WHERE gang_id = ?', { gangId })
    print('^3[GANG LEAVE]^7 Deleted gang members')

    -- Delete the gang itself from gc_gangs
    local deleteGang = MySQL.update.await('DELETE FROM gc_gangs WHERE id = ?', { gangId })
    print('^3[GANG LEAVE]^7 Deleted gang record. Affected:', deleteGang)

    print('^3[GANG LEAVE]^7 SUCCESS: Gang disbanded!')
    return true

  -- Regular member leaving - just remove their identifier from gc_gang_members
  else
    print('^3[GANG LEAVE]^7 Regular member leaving gang:', gangLabel)

    -- Just remove the regular member from gc_gang_members table
    local removeMember = MySQL.update.await('DELETE FROM gc_gang_members WHERE gang_id = ? AND identifier = ?', { gangId, cid })

    -- Safely handle the affected rows result
    if removeMember and removeMember > 0 then
      print('^3[GANG LEAVE]^7 Removed regular member. Affected rows:', removeMember)

      self:addLog(gangId, (GetPlayerName(src) or 'Player') .. ' left the gang')

      print('^3[GANG LEAVE]^7 SUCCESS: Member removed from gang')
      return true
    else
      print('^3[GANG LEAVE]^7 FAILED: Could not remove member from database')
      return false
    end
  end
end

function GangDB:setPermissions(gangId, rank, permissions)
  local permsJson = json.encode(permissions or {})
  local success = MySQL.update.await([[
    INSERT INTO gc_gang_ranks (gang_id, `rank`, permissions)
    VALUES (?, ?, ?)
    ON DUPLICATE KEY UPDATE permissions = VALUES(permissions)
  ]], { gangId, rank, permsJson })
  return (success or 0) > 0
end

-- Update member's online status (add online column if not exists)
function GangDB:updateMemberOnline(src, online)
  local cid = getCitizenId(src); if not cid then return end
  local status = online and 1 or 0
  MySQL.update.await('UPDATE gc_gang_members SET online = ? WHERE identifier = ?', { status, cid })
end

-- Simplified member fetching (online status determined by server presence)
local function fetchMembersSimple(gangId)
  return MySQL.query.await('SELECT identifier, `rank` FROM gc_gang_members WHERE gang_id = ?', { gangId }) or {}
end

-- Update getSelfGang to use simplified fetching
function GangDB:getSelfGang(src)
  local cid = getCitizenId(src); if not cid then return nil end
  local mem = MySQL.query.await('SELECT g.* , m.`rank` as myrank FROM gc_gang_members m JOIN gc_gangs g ON g.id = m.gang_id WHERE m.identifier = ? ORDER BY m.`rank` ASC, m.id DESC LIMIT 1', { cid })
  local row = mem and mem[1] or nil
  if not row then return nil end

  local members = fetchMembersSimple(row.id)
  local memberMap = {}
  for _, m in ipairs(members) do
    local Player = nil
    -- Try to find player by citizenid first
    Player = QBCore.Functions.GetPlayerByCitizenId(m.identifier)

    local name = m.identifier
    local isOnline = false

    if Player then
      name = Player.PlayerData.charinfo and (Player.PlayerData.charinfo.firstname .. ' ' .. Player.PlayerData.charinfo.lastname) or GetPlayerName(Player.PlayerData.source)
      isOnline = true
    else
      -- Try to get name from database if available
      local playerName = MySQL.query.await('SELECT charinfo FROM players WHERE citizenid = ? LIMIT 1', { m.identifier })
      if playerName and playerName[1] and playerName[1].charinfo then
        local charinfo = json.decode(playerName[1].charinfo)
        if charinfo and charinfo.firstname and charinfo.lastname then
          name = charinfo.firstname .. ' ' .. charinfo.lastname
        end
      end
    end

    memberMap[m.identifier] = {
      rank = m.rank,
      name = name,
      online = isOnline,
      src = Player and Player.PlayerData.source or nil
    }
  end

  local logs = fetchLogs(row.id, 50)
  local tasks = {}
  if row.tasks and row.tasks ~= '' then
    tasks = json.decode(row.tasks) or {}
  end

  local memberCount = 0
  for _ in pairs(memberMap) do
    memberCount = memberCount + 1
  end
  local cashBalance = tonumber(row.cash) or 0

  local taskMembers = tonumber(tasks.members) or 0
  if memberCount > taskMembers then
    tasks.members = memberCount
  end

  local taskCash = tonumber(tasks.cash) or 0
  if cashBalance > taskCash then
    tasks.cash = cashBalance
  end

  local uiRanks = {}
  local overrides = self:getRankPermissionOverrides(row.id)
  for idx, def in pairs(Config.Ranks or {}) do
    local rankId = tonumber(idx)
    local mergedPerms = {}
    if def and def.perms then
      for k, v in pairs(def.perms) do
        mergedPerms[k] = (v == true)
      end
    end
    if rankId and overrides[rankId] then
      for k, v in pairs(overrides[rankId]) do
        mergedPerms[k] = (v == true)
      end
    end
    uiRanks[idx] = {
      name = def.name,
      perms = mergedPerms
    }
  end

  return {
    id = tostring(row.id),
    label = row.label,
    freq = row.freq or 0,
    official = tasksOk(row.tasks, { tasks = tasks, memberCount = memberCount, cashBalance = cashBalance }),
    cash = row.cash or 0,
    bank = row.cash or 0,
    members = memberMap,
    ranks = uiRanks,
    tasks = tasks,
    log = logs,
    playerRank = row.myrank  -- Player's own rank for UI display
  }
end

-- Additional helper functions
function GangDB:getGangBalance(gangId)
  local row = MySQL.query.await('SELECT cash FROM gc_gangs WHERE id = ?', { gangId })
  return row and row[1] and row[1].cash or 0
end

function GangDB:getMemberCount(gangId)
  local row = MySQL.query.await('SELECT COUNT(*) as count FROM gc_gang_members WHERE gang_id = ?', { gangId })
  return row and row[1] and row[1].count or 0
end

-- Export GangDB for access by other server scripts
_G.GangDB = GangDB
exports('GangDB', function() return GangDB end)

return GangDB


