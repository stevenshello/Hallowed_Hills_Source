local QBCore = exports['qb-core']:GetCoreObject()

RegisterNetEvent('hh-dojdoc:client:operationResult', function(action, payload)
    payload = payload or {}
    local msg = payload.message or (payload.ok and 'Success' or 'Failed')
    QBCore.Functions.Notify(('[DOJ/DOC] %s: %s'):format(tostring(action), tostring(msg)), payload.ok and 'success' or 'error')
end)

RegisterCommand('dojpanel', function()
    QBCore.Functions.TriggerCallback('hh-dojdoc:server:getDashboard', function(resp)
        if not resp or not resp.ok then
            QBCore.Functions.Notify(resp and resp.message or 'No access', 'error')
            return
        end

        local c = resp.counts or {}
        QBCore.Functions.Notify((
            'Cases:%d | Pending Requests:%d | Warrants:%d | Inmates:%d | Probation:%d'
        ):format(
            c.open_cases or 0,
            c.pending_warrant_requests or 0,
            c.active_warrants or 0,
            c.incarcerated or 0,
            c.active_probation or 0
        ), 'primary')
    end)
end, false)

RegisterCommand('dojcases', function(_, args)
    local search = table.concat(args, ' ')
    QBCore.Functions.TriggerCallback('hh-dojdoc:server:listCases', function(resp)
        if not resp or not resp.ok then
            QBCore.Functions.Notify(resp and resp.message or 'No access', 'error')
            return
        end

        local rows = resp.rows or {}
        if #rows == 0 then
            QBCore.Functions.Notify('No matching cases.', 'error')
            return
        end

        local top = rows[1]
        QBCore.Functions.Notify(('Top Case: %s | %s | %s'):format(
            tostring(top.case_number or top.id),
            tostring(top.title or 'Untitled'),
            tostring(top.status or 'unknown')
        ), 'success')
    end, {
        search = search,
        limit = 25
    })
end, false)
