local QBCore = exports['qb-core']:GetCoreObject()
local db = {}

-- Helper function to handle database queries
local function executeQuery(query, parameters, cb)
    return MySQL.Async.fetchAll(query, parameters, cb)
end

-- Gang Management
function db.createGang(gangData, cb)
    local query = [[
        INSERT INTO gc_gangs (name, label, type_id, freq, cash, bank, tasks)
        VALUES (?, ?, (SELECT id FROM gc_gang_types WHERE name = ?), ?, 0, 0, '{}')
    ]]

    local params = {
        gangData.name,
        gangData.label,
        gangData.type or Config.DefaultGangType,
        Config.DefaultRadioFreq
    }

    MySQL.Async.insert(query, params, function(gangId)
        if not gangId then return cb(false, "Failed to create gang") end

        -- Create default ranks for the gang
        local rankQueries = {}
        local rankParams = {}

        for _, rank in ipairs(Config.DefaultRanks) do
            local rankData = {
                name = rank.name,
                label = rank.label,
                level = rank.level,
                is_leader = rank.isLeader and 1 or 0
            }

            table.insert(rankQueries, "(?, ?, ?, ?, ?)")
            table.insert(rankParams, gangId)
            table.insert(rankParams, rankData.name)
            table.insert(rankParams, rankData.label)
            table.insert(rankParams, rankData.level)
            table.insert(rankParams, json.encode({})) -- Default empty permissions
        end

        local rankQuery = string.format(
            "INSERT INTO gc_gang_ranks (gang_id, name, label, level, permissions) VALUES %s",
            table.concat(rankQueries, ",")
        )

        MySQL.Async.insert(rankQuery, rankParams, function(rankResult)
            if not rankResult then
                -- Rollback gang creation if ranks fail
                MySQL.Async.execute("DELETE FROM gc_gangs WHERE id = ?", {gangId})
                return cb(false, "Failed to create gang ranks")
            end

            -- Add the creator as the leader
            local getLeaderRank = "SELECT id FROM gc_gang_ranks WHERE gang_id = ? AND is_leader = 1 LIMIT 1"
            MySQL.Async.fetchScalar(getLeaderRank, {gangId}, function(leaderRankId)
                if not leaderRankId then
                    MySQL.Async.execute("DELETE FROM gc_gangs WHERE id = ?", {gangId})
                    return cb(false, "Failed to find leader rank")
                end

                local memberQuery = [[
                    INSERT INTO gc_gang_members (gang_id, citizenid, rank_id, status)
                    VALUES (?, ?, ?, 'active')
                ]]

                MySQL.Async.insert(memberQuery, {gangId, gangData.leaderCitizenId, leaderRankId}, function(memberId)
                    if not memberId then
                        MySQL.Async.execute("DELETE FROM gc_gangs WHERE id = ?", {gangId})
                        return cb(false, "Failed to add leader to gang")
                    end

                    -- Log the gang creation
                    local logQuery = [[
                        INSERT INTO gc_gang_logs (gang_id, citizenid, action, details)
                        VALUES (?, ?, 'gang_created', ?)
                    ]]

                    local logDetails = json.encode({
                        name = gangData.name,
                        label = gangData.label,
                        type = gangData.type or Config.DefaultGangType
                    })

                    MySQL.Async.insert(logQuery, {gangId, gangData.leaderCitizenId, logDetails})

                    -- Return the created gang data
                    db.getGangById(gangId, function(gang)
                        cb(gang, "Gang created successfully")
                    end)
                end)
            end)
        end)
    end)
end

function db.getGangById(gangId, cb)
    local query = [[
        SELECT g.*, gt.name as type_name, gt.label as type_label
        FROM gc_gangs g
        LEFT JOIN gc_gang_types gt ON g.type_id = gt.id
        WHERE g.id = ?
    ]]

    MySQL.Async.fetchAll(query, {gangId}, function(result)
        if not result or #result == 0 then return cb(nil) end

        local gang = result[1]

        -- Get gang members
        local membersQuery = [[
            SELECT m.*, r.name as rank_name, r.label as rank_label, r.level as rank_level, r.permissions as rank_permissions
            FROM gc_gang_members m
            LEFT JOIN gc_gang_ranks r ON m.rank_id = r.id
            WHERE m.gang_id = ? AND m.status = 'active'
        ]]

        MySQL.Async.fetchAll(membersQuery, {gangId}, function(members)
            gang.members = {}
            for _, member in ipairs(members) do
                gang.members[member.citizenid] = member
            end

            -- Get gang ranks
            local ranksQuery = "SELECT * FROM gc_gang_ranks WHERE gang_id = ? ORDER BY level DESC"
            MySQL.Async.fetchAll(ranksQuery, {gangId}, function(ranks)
                gang.ranks = {}
                for _, rank in ipairs(ranks) do
                    rank.permissions = json.decode(rank.permissions or '{}')
                    gang.ranks[rank.id] = rank
                end

                -- Get gang tasks
                local tasksQuery = "SELECT * FROM gc_gang_tasks WHERE gang_id = ?"
                MySQL.Async.fetchAll(tasksQuery, {gangId}, function(tasks)
                    gang.tasks = tasks or {}

                    -- Parse JSON fields
                    if type(gang.tasks) == 'string' then
                        gang.tasks = json.decode(gang.tasks) or {}
                    end

                    cb(gang)
                end)
            end)
        end)
    end)
end

function db.getGangByMember(citizenId, cb)
    local query = [[
        SELECT g.*, gt.name as type_name, gt.label as type_label
        FROM gc_gangs g
        LEFT JOIN gc_gang_types gt ON g.type_id = gt.id
        WHERE g.id IN (SELECT gang_id FROM gc_gang_members WHERE citizenid = ? AND status = 'active')
    ]]

    MySQL.Async.fetchAll(query, {citizenId}, function(result)
        if not result or #result == 0 then return cb(nil) end
        db.getGangById(result[1].id, cb)
    end)
end

-- Member Management
function db.addGangMember(gangId, citizenId, rankId, cb)
    local query = [[
        INSERT INTO gc_gang_members (gang_id, citizenid, rank_id, status)
        VALUES (?, ?, ?, 'active')
        ON DUPLICATE KEY UPDATE status = 'active', rank_id = ?
    ]]

    MySQL.Async.insert(query, {gangId, citizenId, rankId, rankId}, function(rowsChanged)
        if not rowsChanged then return cb(false, "Failed to add member") end

        -- Log the action
        local logQuery = [[
            INSERT INTO gc_gang_logs (gang_id, citizenid, action, details)
            VALUES (?, ?, 'member_added', ?)
        ]]

        local logDetails = json.encode({
            member = citizenId,
            rank_id = rankId
        })

        MySQL.Async.insert(logQuery, {gangId, citizenId, logDetails}, function()
            cb(true, "Member added successfully")
        end)
    end)
end

function db.removeGangMember(gangId, citizenId, cb)
    local query = "UPDATE gc_gang_members SET status = 'inactive' WHERE gang_id = ? AND citizenid = ?"

    MySQL.Async.execute(query, {gangId, citizenId}, function(rowsChanged)
        if rowsChanged == 0 then return cb(false, "Member not found") end

        -- Log the action
        local logQuery = [[
            INSERT INTO gc_gang_logs (gang_id, citizenid, action, details)
            VALUES (?, ?, 'member_removed', ?)
        ]]

        local logDetails = json.encode({
            member = citizenId
        })

        MySQL.Async.insert(logQuery, {gangId, citizenId, logDetails}, function()
            cb(true, "Member removed successfully")
        end)
    end)
end

function db.updateMemberRank(gangId, citizenId, newRankId, cb)
    local query = "UPDATE gc_gang_members SET rank_id = ? WHERE gang_id = ? AND citizenid = ?"

    MySQL.Async.execute(query, {newRankId, gangId, citizenId}, function(rowsChanged)
        if rowsChanged == 0 then return cb(false, "Failed to update rank") end

        -- Log the action
        local logQuery = [[
            INSERT INTO gc_gang_logs (gang_id, citizenid, action, details)
            VALUES (?, ?, 'rank_updated', ?)
        ]]

        local logDetails = json.encode({
            member = citizenId,
            new_rank_id = newRankId
        })

        MySQL.Async.insert(logQuery, {gangId, citizenId, logDetails}, function()
            cb(true, "Rank updated successfully")
        end)
    end)
end

-- Rank Management
function db.createGangRank(gangId, rankData, cb)
    local query = [[
        INSERT INTO gc_gang_ranks (gang_id, name, label, level, permissions)
        VALUES (?, ?, ?, ?, ?)
    ]]

    local params = {
        gangId,
        rankData.name,
        rankData.label,
        rankData.level or 1,
        json.encode(rankData.permissions or {})
    }

    MySQL.Async.insert(query, params, function(rankId)
        if not rankId then return cb(false, "Failed to create rank") end

        -- Log the action
        local logQuery = [[
            INSERT INTO gc_gang_logs (gang_id, action, details)
            VALUES (?, 'rank_created', ?)
        ]]

        local logDetails = json.encode({
            rank_id = rankId,
            name = rankData.name,
            label = rankData.label,
            level = rankData.level
        })

        MySQL.Async.insert(logQuery, {gangId, logDetails}, function()
            cb(rankId, "Rank created successfully")
        end)
    end)
end

function db.updateGangRank(rankId, rankData, cb)
    local query = [[
        UPDATE gc_gang_ranks
        SET name = ?, label = ?, level = ?, permissions = ?
        WHERE id = ?
    ]]

    local params = {
        rankData.name,
        rankData.label,
        rankData.level or 1,
        json.encode(rankData.permissions or {}),
        rankId
    }

    MySQL.Async.execute(query, params, function(rowsChanged)
        if rowsChanged == 0 then return cb(false, "Failed to update rank") end

        -- Log the action
        local logQuery = [[
            INSERT INTO gc_gang_logs (gang_id, action, details)
            SELECT gang_id, 'rank_updated', ?
            FROM gc_gang_ranks
            WHERE id = ?
        ]]

        local logDetails = json.encode({
            rank_id = rankId,
            name = rankData.name,
            label = rankData.label,
            level = rankData.level
        })

        MySQL.Async.insert(logQuery, {logDetails, rankId}, function()
            cb(true, "Rank updated successfully")
        end)
    end)
end

function db.deleteGangRank(rankId, cb)
    -- First, get the rank info for logging
    local getRankQuery = "SELECT * FROM gc_gang_ranks WHERE id = ?"

    MySQL.Async.fetchAll(getRankQuery, {rankId}, function(result)
        if not result or #result == 0 then return cb(false, "Rank not found") end

        local rank = result[1]

        -- Check if any members have this rank
        local checkMembersQuery = "SELECT COUNT(*) as count FROM gc_gang_members WHERE rank_id = ?"

        MySQL.Async.fetchAll(checkMembersQuery, {rankId}, function(memberResult)
            if memberResult and memberResult[1] and memberResult[1].count > 0 then
                return cb(false, "Cannot delete rank with members assigned to it")
            end

            -- Delete the rank
            local deleteQuery = "DELETE FROM gc_gang_ranks WHERE id = ?"

            MySQL.Async.execute(deleteQuery, {rankId}, function(rowsChanged)
                if rowsChanged == 0 then return cb(false, "Failed to delete rank") end

                -- Log the action
                local logQuery = [[
                    INSERT INTO gc_gang_logs (gang_id, action, details)
                    VALUES (?, 'rank_deleted', ?)
                ]]

                local logDetails = json.encode({
                    rank_id = rankId,
                    name = rank.name,
                    label = rank.label
                })

                MySQL.Async.insert(logQuery, {rank.gang_id, logDetails}, function()
                    cb(true, "Rank deleted successfully")
                end)
            end)
        end)
    end)
end

-- Gang Bank
function db.updateGangBank(gangId, amount, action, cb)
    local query = ""

    if action == 'deposit' then
        query = "UPDATE gc_gangs SET bank = bank + ? WHERE id = ?"
    elseif action == 'withdraw' then
        query = "UPDATE gc_gangs SET bank = GREATEST(0, bank - ?) WHERE id = ?"
    else
        return cb(false, "Invalid bank action")
    end

    MySQL.Async.execute(query, {amount, gangId}, function(rowsChanged)
        if rowsChanged == 0 then return cb(false, "Failed to update gang bank") end

        -- Log the transaction
        local logQuery = [[
            INSERT INTO gc_gang_logs (gang_id, action, details)
            VALUES (?, ?, ?)
        ]]

        local logAction = action == 'deposit' and 'bank_deposit' or 'bank_withdraw'
        local logDetails = json.encode({
            amount = amount,
            action = action
        })

        MySQL.Async.insert(logQuery, {gangId, logAction, logDetails}, function()
            -- Get updated bank balance
            local getBalanceQuery = "SELECT bank FROM gc_gangs WHERE id = ?"
            MySQL.Async.fetchAll(getBalanceQuery, {gangId}, function(result)
                if not result or #result == 0 then return cb(false, "Failed to get updated balance") end
                cb(true, "Bank updated successfully", result[1].bank)
            end)
        end)
    end)
end

-- Gang Tasks
function db.createGangTask(gangId, taskData, cb)
    local query = [[
        INSERT INTO gc_gang_tasks
        (gang_id, type_id, title, description, reward, exp_reward, required_rank, assigned_to, status, due_date)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    ]]

    local params = {
        gangId,
        taskData.type_id,
        taskData.title,
        taskData.description,
        taskData.reward or 0,
        taskData.exp_reward or 0,
        taskData.required_rank,
        taskData.assigned_to,
        taskData.status or 'available',
        taskData.due_date
    }

    MySQL.Async.insert(query, params, function(taskId)
        if not taskId then return cb(false, "Failed to create task") end

        -- Log the action
        local logQuery = [[
            INSERT INTO gc_gang_logs (gang_id, action, details)
            VALUES (?, 'task_created', ?)
        ]]

        local logDetails = json.encode({
            task_id = taskId,
            title = taskData.title,
            assigned_to = taskData.assigned_to
        })

        MySQL.Async.insert(logQuery, {gangId, logDetails}, function()
            cb(taskId, "Task created successfully")
        end)
    end)
end

function db.updateTaskStatus(taskId, status, cb)
    local query = "UPDATE gc_gang_tasks SET status = ? WHERE id = ?"

    MySQL.Async.execute(query, {status, taskId}, function(rowsChanged)
        if rowsChanged == 0 then return cb(false, "Task not found") end

        -- Log the action
        local logQuery = [[
            INSERT INTO gc_gang_logs (gang_id, action, details)
            SELECT gang_id, 'task_updated', ?
            FROM gc_gang_tasks
            WHERE id = ?
        ]]

        local logDetails = json.encode({
            task_id = taskId,
            new_status = status
        })

        MySQL.Async.insert(logQuery, {logDetails, taskId}, function()
            cb(true, "Task status updated successfully")
        end)
    end)
end

-- Radio Frequency
function db.updateGangFrequency(gangId, frequency, cb)
    local query = "UPDATE gc_gangs SET freq = ? WHERE id = ?"

    MySQL.Async.execute(query, {frequency, gangId}, function(rowsChanged)
        if rowsChanged == 0 then return cb(false, "Failed to update frequency") end

        -- Log the action
        local logQuery = [[
            INSERT INTO gc_gang_logs (gang_id, action, details)
            VALUES (?, 'frequency_updated', ?)
        ]]

        local logDetails = json.encode({
            new_frequency = frequency
        })

        MySQL.Async.insert(logQuery, {gangId, logDetails}, function()
            cb(true, "Frequency updated successfully")
        end)
    end)
end

-- Gang Invites
function db.createGangInvite(gangId, senderCitizenId, targetCitizenId, rankId, cb)
    local query = [[
        INSERT INTO gc_gang_invites
        (gang_id, sender_citizenid, target_citizenid, rank_id, status, expires_at)
        VALUES (?, ?, ?, ?, 'pending', DATE_ADD(NOW(), INTERVAL 7 DAY))
        ON DUPLICATE KEY UPDATE status = 'pending', expires_at = DATE_ADD(NOW(), INTERVAL 7 DAY)
    ]]

    MySQL.Async.insert(query, {gangId, senderCitizenId, targetCitizenId, rankId}, function(inviteId)
        if not inviteId then return cb(false, "Failed to create invite") end

        -- Log the action
        local logQuery = [[
            INSERT INTO gc_gang_logs (gang_id, citizenid, action, details)
            VALUES (?, ?, 'invite_sent', ?)
        ]]

        local logDetails = json.encode({
            invite_id = inviteId,
            target = targetCitizenId,
            rank_id = rankId
        })

        MySQL.Async.insert(logQuery, {gangId, senderCitizenId, logDetails}, function()
            cb(inviteId, "Invite sent successfully")
        end)
    end)
end

function db.acceptGangInvite(inviteId, cb)
    -- Get the invite details first
    local getInviteQuery = "SELECT * FROM gc_gang_invites WHERE id = ? AND status = 'pending'"

    MySQL.Async.fetchAll(getInviteQuery, {inviteId}, function(result)
        if not result or #result == 0 then return cb(false, "Invite not found or already used") end

        local invite = result[1]

        -- Update the invite status
        local updateInviteQuery = "UPDATE gc_gang_invites SET status = 'accepted' WHERE id = ?"

        MySQL.Async.execute(updateInviteQuery, {inviteId}, function()
            -- Add the member to the gang
            db.addGangMember(invite.gang_id, invite.target_citizenid, invite.rank_id, function(success, message)
                if not success then return cb(false, message) end

                -- Log the action
                local logQuery = [[
                    INSERT INTO gc_gang_logs (gang_id, citizenid, action, details)
                    VALUES (?, ?, 'invite_accepted', ?)
                ]]

                local logDetails = json.encode({
                    invite_id = inviteId,
                    rank_id = invite.rank_id
                })

                MySQL.Async.insert(logQuery, {invite.gang_id, invite.target_citizenid, logDetails}, function()
                    cb(true, "Invite accepted successfully")
                end)
            end)
        end)
    end)
end

function db.declineGangInvite(inviteId, cb)
    -- Get the invite details first
    local getInviteQuery = "SELECT * FROM gc_gang_invites WHERE id = ? AND status = 'pending'"

    MySQL.Async.fetchAll(getInviteQuery, {inviteId}, function(result)
        if not result or #result == 0 then return cb(false, "Invite not found or already used") end

        local invite = result[1]

        -- Update the invite status
        local updateInviteQuery = "UPDATE gc_gang_invites SET status = 'declined' WHERE id = ?"

        MySQL.Async.execute(updateInviteQuery, {inviteId}, function()
            -- Log the action
            local logQuery = [[
                INSERT INTO gc_gang_logs (gang_id, citizenid, action, details)
                VALUES (?, ?, 'invite_declined', ?)
            ]]

            local logDetails = json.encode({
                invite_id = inviteId
            })

            MySQL.Async.insert(logQuery, {invite.gang_id, invite.target_citizenid, logDetails}, function()
                cb(true, "Invite declined")
            end)
        end)
    end)
end

-- Gang Logs
function db.getGangLogs(gangId, limit, offset, cb)
    local query = [[
        SELECT l.*,
               COALESCE(p1.name, 'System') as player_name,
               COALESCE(p2.name, 'System') as target_name
        FROM gc_gang_logs l
        LEFT JOIN players p1 ON l.citizenid = p1.citizenid
        LEFT JOIN players p2 ON JSON_EXTRACT(l.details, '$.member') = p2.citizenid
        WHERE l.gang_id = ?
        ORDER BY l.created_at DESC
        LIMIT ? OFFSET ?
    ]]

    MySQL.Async.fetchAll(query, {gangId, limit or 50, offset or 0}, function(logs)
        if not logs then return cb({}) end

        -- Parse JSON details
        for _, log in ipairs(logs) do
            if log.details and type(log.details) == 'string' then
                log.details = json.decode(log.details) or {}
            end
        end

        -- Get total count for pagination
        local countQuery = "SELECT COUNT(*) as total FROM gc_gang_logs WHERE gang_id = ?"

        MySQL.Async.fetchAll(countQuery, {gangId}, function(countResult)
            local total = countResult and countResult[1] and countResult[1].total or 0

            cb({
                logs = logs,
                total = total,
                limit = limit or 50,
                offset = offset or 0
            })
        end)
    end)
end

-- Cleanup expired invites (to be called periodically)
function db.cleanupExpiredInvites()
    local query = "UPDATE gc_gang_invites SET status = 'expired' WHERE status = 'pending' AND expires_at < NOW()"
    MySQL.Async.execute(query, {}, function(rowsChanged)
        if rowsChanged > 0 then
            print(string.format("Cleaned up %d expired gang invites", rowsChanged))
        end
    end)
end

-- Initialize the database (create tables if they don't exist)
function db.initializeDatabase()
    -- This will be called when the resource starts to ensure all tables exist
    local queries = {}

    -- Run the schema file
    local schemaPath = GetResourcePath(GetCurrentResourceName()) .. "/sql/schema_qb.sql"
    local schemaFile = LoadResourceFile(GetCurrentResourceName(), "sql/schema_qb.sql")

    if schemaFile then
        -- Split the file into individual queries
        for query in schemaFile:gmatch("[^;]+") do
            query = query:gsub("^%s*", ""):gsub("%s*$", "")
            if query:len() > 0 then
                table.insert(queries, query)
            end
        end
    end

    -- Execute all queries
    local function executeNextQuery(index)
        if index > #queries then
            print("^2[Gangs] ^7Database initialization complete")
            return
        end

        MySQL.Async.execute(queries[index], {}, function()
            executeNextQuery(index + 1)
        end)
    end

    if #queries > 0 then
        print("^2[Gangs] ^7Initializing database...")
        executeNextQuery(1)
    end

    -- Clean up expired invites every hour
    db.cleanupExpiredInvites()
    SetTimeout(60 * 60 * 1000, db.cleanupExpiredInvites) -- Every hour
end

return db
