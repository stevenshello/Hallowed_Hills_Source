local QBCore = exports['qb-core']:GetCoreObject()

local function isStandaloneQuestUi()
    return type(Config) == 'table' and tostring(Config.QuestUiMode or 'gang') == 'standalone'
end

local function emptyQuestPayload()
    return {
        daily = {},
        weekly = {},
        monthly = {}
    }
end

-- Resolve GangDB from this resource first (preferred), with a safe fallback.
local function getGangDbRef()
    if GangDB then
        return GangDB
    end

    -- Prefer global fallback set by server/gangdb.lua and avoid self-export calls.
    -- In some runtime states, calling exports[current]:GangDB() can throw
    -- "No such export GangDB in resource ...".
    if _G and _G.GangDB then
        return _G.GangDB
    end

    return nil
end

-- Initialize callback registration when script starts
CreateThread(function()
    Wait(100) -- Small delay to ensure everything is loaded

    if QBCore and QBCore.Functions and QBCore.Functions.CreateCallback then
        QBCore.Functions.CreateCallback('gangs:server:getGangData', function(source, cb)
            print('^2[Gangs Debug]^7 gangs:server:getGangData callback triggered for source:', source)

            -- Always resolve GangDB from this running resource instance.
            local gangdb_ref = getGangDbRef()
            if gangdb_ref then
                local gangData = gangdb_ref:getSelfGang(source)
                print('^2[Gangs Debug]^7 Retrieved gang data:', type(gangData))
                if gangData then
                    print('^2[Gangs Debug]^7 Gang data found for player:', source, 'gang ID:', gangData.id)

                    if GangProgression then
                        local snapshot = nil

                        -- For gang UI, always prefer real gang progression by gang id.
                        if GangProgression.getSnapshotForGang and gangData.id then
                            snapshot = GangProgression:getSnapshotForGang(gangData.id)
                        end

                        -- Fallback only if gang snapshot is missing.
                        if not snapshot and GangProgression.getSnapshotForSource then
                            snapshot = GangProgression:getSnapshotForSource(source)
                        end

                        if snapshot then
                            if not isStandaloneQuestUi() then
                                gangData.progression = snapshot.progression
                                gangData.questLog = snapshot.quests
                                gangData.questResets = snapshot.resetsAt
                            else
                                gangData.progression = snapshot.progression
                                gangData.questLog = emptyQuestPayload()
                                gangData.questResets = {}
                            end
                            if Config and Config.Debug then
                                if isStandaloneQuestUi() then
                                    print(('[Gangs Debug] Snapshot attached (standalone mode, quests stripped) src=%s gang=%s'):format(
                                        tostring(source), tostring(gangData.id)
                                    ))
                                else
                                    print(('[Gangs Debug] Snapshot attached src=%s gang=%s daily=%d weekly=%d monthly=%d'):format(
                                        tostring(source),
                                        tostring(gangData.id),
                                        #(snapshot.quests and snapshot.quests.daily or {}),
                                        #(snapshot.quests and snapshot.quests.weekly or {}),
                                        #(snapshot.quests and snapshot.quests.monthly or {})
                                    ))
                                end
                            end
                        elseif Config and Config.Debug then
                            print(('[Gangs Debug] Snapshot missing for src=%s gang=%s'):format(
                                tostring(source), tostring(gangData.id)
                            ))
                        end
                    end
                else
                    print('^2[Gangs Debug]^7 No gang data found for player:', source)
                end
                cb(gangData)
            else
                print('^2[Gangs Debug]^7 GangDB export not available')
                cb(nil)
            end
        end)

        QBCore.Functions.CreateCallback('gangs:server:getGangInvites', function(source, cb)
            local gangdb_ref = getGangDbRef()
            if not gangdb_ref or not gangdb_ref.getInvitesBySrc then
                cb({})
                return
            end

            cb(gangdb_ref:getInvitesBySrc(source) or {})
        end)

        QBCore.Functions.CreateCallback('gangs:server:getGangProgressionSnapshot', function(source, cb, explicitGangId)
            if isStandaloneQuestUi() then
                local standaloneSnapshot = nil
                if GangProgression and GangProgression.getSnapshotForSource then
                    standaloneSnapshot = GangProgression:getSnapshotForSource(source)
                end
                cb({
                    progression = standaloneSnapshot and standaloneSnapshot.progression or nil,
                    quests = emptyQuestPayload(),
                    resetsAt = {}
                })
                return
            end

            local snapshot = nil
            local gangId = explicitGangId

            -- Prefer explicit gang id when provided (used by gang UI fallback).
            if gangId and GangProgression and GangProgression.getSnapshotForGang then
                snapshot = GangProgression:getSnapshotForGang(gangId)
            end

            if not snapshot and GangProgression and GangProgression.getSnapshotForSource then
                snapshot = GangProgression:getSnapshotForSource(source)
            end

            if not snapshot then
                if not gangId then
                    local gangdb_ref = getGangDbRef()
                    local gangData = gangdb_ref and gangdb_ref:getSelfGang(source) or nil
                    gangId = gangData and gangData.id or nil
                end
                if gangId and GangProgression and GangProgression.getSnapshotForGang then
                    snapshot = GangProgression:getSnapshotForGang(gangId)
                end
            end

            if Config and Config.Debug then
                if snapshot and snapshot.quests and not isStandaloneQuestUi() then
                    print(('[Gangs Debug] getGangProgressionSnapshot src=%s gang=%s daily=%d weekly=%d monthly=%d'):format(
                        tostring(source),
                        tostring(gangId or 'unknown'),
                        #(snapshot.quests.daily or {}),
                        #(snapshot.quests.weekly or {}),
                        #(snapshot.quests.monthly or {})
                    ))
                else
                    print(('[Gangs Debug] getGangProgressionSnapshot missing src=%s gang=%s'):format(
                        tostring(source),
                        tostring(gangId or 'unknown')
                    ))
                end
            end

            cb(snapshot)
        end)

        -- Standalone quest UI callback (not tied to gang menu payloads).
        QBCore.Functions.CreateCallback('hh_quests:server:getSnapshot', function(source, cb)
            local snapshot = nil
            if GangProgression and GangProgression.getSnapshotForSource then
                snapshot = GangProgression:getSnapshotForSource(source)
            end
            cb(snapshot)
        end)
        print('^2[Gangs]^7 Callback gangs:server:getGangData registered successfully')
    else
        print('^1[Gangs]^7 ERROR: QBCore callback system not available!')
    end
end)

-- Export the function for other resources to use
function GetPlayerGangData(playerId)
    local gangdb_ref = getGangDbRef()
    return gangdb_ref and gangdb_ref:getSelfGang(playerId) or nil
end

exports('GetPlayerGangData', GetPlayerGangData)

function GetGangProgressionData(playerId)
    if not GangProgression or not GangProgression.getSnapshotForSource then
        return nil
    end
    return GangProgression:getSnapshotForSource(playerId)
end

exports('GetGangProgressionData', GetGangProgressionData)

function CanGangAffordRequirement(playerId, requirement)
    if not GangProgression or not GangProgression.canAffordRequirementBySource then
        return false, 'Gang progression unavailable.'
    end
    return GangProgression:canAffordRequirementBySource(playerId, requirement)
end

exports('CanGangAffordRequirement', CanGangAffordRequirement)

function SpendGangPoints(playerId, amount, reason)
    if not GangProgression or not GangProgression.spendPointsBySource then
        return false, 'Gang progression unavailable.'
    end
    return GangProgression:spendPointsBySource(playerId, amount, reason)
end

exports('SpendGangPoints', SpendGangPoints)

function ProgressGangQuest(playerId, category, amount, meta)
    if not GangProgression or not GangProgression.progressCategoryForSource then
        return false, 'Gang progression unavailable.'
    end
    return GangProgression:progressCategoryForSource(playerId, category, amount, meta)
end

exports('ProgressGangQuest', ProgressGangQuest)

function AddGangXp(playerId, amount, reason)
    if not GangProgression or not GangProgression.addXpToSource then
        return false, 'Gang progression unavailable.'
    end
    return GangProgression:addXpToSource(playerId, amount, reason)
end

exports('AddGangXp', AddGangXp)

function RegisterMajorRobberyPayout(amount, meta)
    if not Zones or not Zones.registerMajorRobberyPayout then
        return false, 'zones_unavailable'
    end
    return Zones:registerMajorRobberyPayout(amount, meta)
end

exports('RegisterMajorRobberyPayout', RegisterMajorRobberyPayout)

function RegisterMajorRobberyLootPayout(lootEntries, meta, options)
    if not Zones or not Zones.registerMajorRobberyLootPayout then
        return false, 'zones_unavailable'
    end
    return Zones:registerMajorRobberyLootPayout(lootEntries, meta, options)
end

exports('RegisterMajorRobberyLootPayout', RegisterMajorRobberyLootPayout)

local function resolveOwnerInfo(ownerId)
    local id = tostring(ownerId or 'neutral')
    local name = 'Neutral'
    local ownerType = 'neutral'

    if id ~= '' and id ~= 'neutral' then
        local row = MySQL.single.await('SELECT label FROM gc_gangs WHERE id = ? LIMIT 1', { id })
        if row and row.label and tostring(row.label) ~= '' then
            name = tostring(row.label)
            ownerType = 'gang'
        elseif id == 'police' or id:sub(1, 4) == 'leo:' then
            name = 'Police'
            ownerType = 'leo'
        else
            name = id
            ownerType = 'unknown'
        end
    end

    return id, name, ownerType
end

function GetZoneOwnerData(zoneId)
    local zoneKey = tostring(zoneId or '')
    if zoneKey == '' or not Zones or not Zones.getAllStates then
        return nil
    end

    local states = Zones:getAllStates() or {}
    local zoneState = states[zoneKey]
    if type(zoneState) ~= 'table' then
        return nil
    end

    local specialState = type(zoneState.special) == 'table' and zoneState.special or {}
    local ownerId, ownerName, ownerType = resolveOwnerInfo(zoneState.owner or 'neutral')
    local trueOwnerId, trueOwnerName, trueOwnerType = resolveOwnerInfo(specialState.trueOwner or ownerId)

    return {
        zoneId = zoneKey,
        ownerId = ownerId,
        ownerName = ownerName,
        ownerType = ownerType,
        currentControllerId = ownerId,
        currentControllerName = ownerName,
        currentControllerType = ownerType,
        trueOwnerId = trueOwnerId,
        trueOwnerName = trueOwnerName,
        trueOwnerType = trueOwnerType,
        ownerUntil = tonumber(specialState.ownerUntil) or 0
    }
end

exports('GetZoneOwnerData', GetZoneOwnerData)

function GetGangOnlineMemberSources(gangId)
    local targetGangId = tostring(gangId or '')
    if targetGangId == '' then
        return {}
    end

    local rows = MySQL.query.await('SELECT identifier FROM gc_gang_members WHERE gang_id = ?', { targetGangId }) or {}
    if #rows < 1 then
        return {}
    end

    local onlineByCitizenId = {}
    for _, playerSrc in ipairs(GetPlayers()) do
        local src = tonumber(playerSrc)
        local player = src and QBCore.Functions.GetPlayer(src) or nil
        local citizenid = player and player.PlayerData and player.PlayerData.citizenid or nil
        if citizenid then
            onlineByCitizenId[tostring(citizenid)] = src
        end
    end

    local out = {}
    for _, row in ipairs(rows) do
        local memberSrc = onlineByCitizenId[tostring(row.identifier or '')]
        if memberSrc then
            out[#out + 1] = memberSrc
        end
    end

    return out
end

exports('GetGangOnlineMemberSources', GetGangOnlineMemberSources)

function LogGangActivity(gangId, text)
    local targetGangId = tostring(gangId or '')
    local entry = tostring(text or '')
    if targetGangId == '' or entry == '' then
        return false
    end

    local gangdb_ref = getGangDbRef()
    if not gangdb_ref or not gangdb_ref.addLog then
        return false
    end

    gangdb_ref:addLog(targetGangId, entry)
    return true
end

exports('LogGangActivity', LogGangActivity)

function AddGangBankMoney(gangId, amount, reason, zoneId)
    local targetGangId = tostring(gangId or '')
    local value = math.max(0, math.floor(tonumber(amount) or 0))
    if targetGangId == '' or value <= 0 then
        return false
    end

    local revenueZoneId = tostring(zoneId or (Config.CartelCampaign and Config.CartelCampaign.DefaultZoneId) or '')
    if revenueZoneId ~= '' and Zones and Zones.applySpecialRevenue then
        local ok = Zones:applySpecialRevenue(revenueZoneId, targetGangId, value, reason or 'territory_processing_tax', 'processing')
        if ok then
            return true
        end
    end

    local gangdb_ref = getGangDbRef()
    if not gangdb_ref or not gangdb_ref.addCash then
        return false
    end

    gangdb_ref:addCash(targetGangId, value)
    if gangdb_ref.addLog then
        gangdb_ref:addLog(targetGangId, ('Territory processing tax: +$%d (%s)'):format(value, tostring(reason or 'unknown')))
    end
    return true
end

exports('AddGangBankMoney', AddGangBankMoney)
