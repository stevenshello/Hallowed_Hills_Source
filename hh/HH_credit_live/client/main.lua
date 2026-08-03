local QBCore = exports['qb-core']:GetCoreObject()

local function money(v)
    return ('$%s'):format(math.floor(tonumber(v) or 0))
end

local function notify(msg, t)
    QBCore.Functions.Notify(msg, t or 'primary')
end

local function openMenu(entries)
    if not (exports['qb-menu'] and exports['qb-menu'].openMenu) then
        notify('qb-menu is missing.', 'error')
        return
    end
    exports['qb-menu']:openMenu(entries)
end

local function showInput(data)
    if not (exports['qb-input'] and exports['qb-input'].ShowInput) then
        notify('qb-input is missing.', 'error')
        return nil
    end
    return exports['qb-input']:ShowInput(data)
end

local function drawText3D(x, y, z, text)
    SetTextScale(0.32, 0.32)
    SetTextFont(4)
    SetTextProportional(1)
    SetTextColour(255, 255, 255, 220)
    SetTextEntry('STRING')
    SetTextCentre(true)
    AddTextComponentString(text)
    SetDrawOrigin(x, y, z, 0)
    DrawText(0.0, 0.0)
    ClearDrawOrigin()
end

local function openCreditMenu()
    QBCore.Functions.TriggerCallback('hh-credit:server:getDashboard', function(data)
        if not data then
            notify('Failed to load credit dashboard.', 'error')
            return
        end

        local profile = data.profile or {}
        local card = data.card
        local cardText = card and ('Limit: %s | Balance: %s'):format(money(card.card_limit), money(card.current_balance)) or 'No active credit card'

        local menu = {
            { header = 'Credit Services', isMenuHeader = true },
            { header = ('Score: %s'):format(profile.score or 0), txt = ('Used Limit: %s'):format(money(profile.used_limit or 0)), isMenuHeader = true },
            { header = 'Card Summary', txt = cardText, isMenuHeader = true },
            { header = 'Apply For Credit Card', params = { event = 'hh-credit:client:applyCard' } },
            { header = 'Apply For Loan', params = { event = 'hh-credit:client:applyLoan' } },
            { header = 'Pay Credit Card', params = { event = 'hh-credit:client:payCard' } },
            { header = ('View Active Loans (%s)'):format(data.loanCount or 0), params = { event = 'hh-credit:client:viewLoans' } },
            { header = 'Pay A Loan', params = { event = 'hh-credit:client:payLoanSelect' } },
            { header = 'Close', params = { event = 'qb-menu:closeMenu' } }
        }
        openMenu(menu)
    end)
end

local function openOfficeMenu()
    QBCore.Functions.TriggerCallback('hh-credit:server:getPendingApplications', function(apps)
        QBCore.Functions.TriggerCallback('hh-credit:server:getRepoCases', function(cases)
            local menu = {
                { header = 'Credit Office', isMenuHeader = true },
                { header = ('Pending Applications: %s'):format(#(apps or {})), params = { event = 'hh-credit:client:listApplications' } },
                { header = ('Open Repo Cases: %s'):format(#(cases or {})), params = { event = 'hh-credit:client:listRepoCases' } },
                { header = 'Close', params = { event = 'qb-menu:closeMenu' } }
            }
            openMenu(menu)
        end)
    end)
end

RegisterNetEvent('hh-credit:client:open', function()
    openCreditMenu()
end)

RegisterNetEvent('hh-credit:client:applyCard', function()
    local dialog = showInput({
        header = 'Credit Card Application',
        submitText = 'Submit',
        inputs = {
            { text = 'Requested Limit', name = 'requested_limit', type = 'number', isRequired = true }
        }
    })
    if not dialog then return end
    TriggerServerEvent('hh-credit:server:applyCard', tonumber(dialog.requested_limit))
end)

RegisterNetEvent('hh-credit:client:applyLoan', function()
    local dialog = showInput({
        header = 'Loan Application',
        submitText = 'Submit',
        inputs = {
            { text = 'Item Type (vehicle/house/business/other)', name = 'item_type', type = 'text', isRequired = true },
            { text = 'Item Reference (plate, address, etc)', name = 'item_ref', type = 'text', isRequired = true },
            { text = 'Amount', name = 'amount', type = 'number', isRequired = true },
            { text = 'Term (weeks)', name = 'term_weeks', type = 'number', isRequired = true }
        }
    })
    if not dialog then return end
    TriggerServerEvent('hh-credit:server:applyLoan', {
        itemType = dialog.item_type,
        itemRef = dialog.item_ref,
        amount = tonumber(dialog.amount),
        termWeeks = tonumber(dialog.term_weeks)
    })
end)

RegisterNetEvent('hh-credit:client:payCard', function()
    local dialog = showInput({
        header = 'Pay Credit Card',
        submitText = 'Pay',
        inputs = {
            { text = 'Amount', name = 'amount', type = 'number', isRequired = true },
            { text = 'From (bank/cash)', name = 'money_type', type = 'text', isRequired = true }
        }
    })
    if not dialog then return end
    TriggerServerEvent('hh-credit:server:payCard', tonumber(dialog.amount), tostring(dialog.money_type or 'bank'):lower())
end)

RegisterNetEvent('hh-credit:client:viewLoans', function()
    QBCore.Functions.TriggerCallback('hh-credit:server:getActiveLoans', function(loans)
        local menu = { { header = 'Active Loans', isMenuHeader = true } }
        for _, loan in ipairs(loans or {}) do
            menu[#menu + 1] = {
                header = ('#%s %s (%s)'):format(loan.id, loan.item_type, loan.status),
                txt = ('Ref: %s | Inst: %s | Balance: %s'):format(loan.item_ref, money(loan.installment_amount), money(loan.balance_due))
            }
        end
        if #menu == 1 then
            menu[#menu + 1] = { header = 'No active loans', isMenuHeader = true }
        end
        menu[#menu + 1] = { header = 'Back', params = { event = 'hh-credit:client:open' } }
        openMenu(menu)
    end)
end)

RegisterNetEvent('hh-credit:client:payLoanSelect', function()
    QBCore.Functions.TriggerCallback('hh-credit:server:getActiveLoans', function(loans)
        local menu = { { header = 'Choose Loan To Pay', isMenuHeader = true } }
        for _, loan in ipairs(loans or {}) do
            menu[#menu + 1] = {
                header = ('Loan #%s (%s)'):format(loan.id, loan.status),
                txt = ('Ref: %s | Balance: %s'):format(loan.item_ref, money(loan.balance_due)),
                params = { event = 'hh-credit:client:payLoanInput', args = { loanId = loan.id, installment = loan.installment_amount } }
            }
        end
        if #menu == 1 then menu[#menu + 1] = { header = 'No loans available', isMenuHeader = true } end
        menu[#menu + 1] = { header = 'Back', params = { event = 'hh-credit:client:open' } }
        openMenu(menu)
    end)
end)

RegisterNetEvent('hh-credit:client:payLoanInput', function(data)
    if not data or not data.loanId then return end
    local dialog = showInput({
        header = ('Pay Loan #%s'):format(data.loanId),
        submitText = 'Pay',
        inputs = {
            { text = ('Amount (suggested %s)'):format(money(data.installment or 0)), name = 'amount', type = 'number', isRequired = true },
            { text = 'From (bank/cash)', name = 'money_type', type = 'text', isRequired = true }
        }
    })
    if not dialog then return end
    TriggerServerEvent('hh-credit:server:payLoan', tonumber(data.loanId), tonumber(dialog.amount), tostring(dialog.money_type or 'bank'):lower())
end)

RegisterNetEvent('hh-credit:client:listApplications', function()
    QBCore.Functions.TriggerCallback('hh-credit:server:getPendingApplications', function(apps)
        local menu = { { header = 'Pending Applications', isMenuHeader = true } }
        for _, app in ipairs(apps or {}) do
            menu[#menu + 1] = {
                header = ('#%s %s | %s'):format(app.id, app.application_type, app.citizenid),
                txt = ('Requested: %s'):format(money(app.requested_amount)),
                params = { event = 'hh-credit:client:reviewApplication', args = { appId = app.id } }
            }
        end
        if #menu == 1 then menu[#menu + 1] = { header = 'No pending applications', isMenuHeader = true } end
        menu[#menu + 1] = { header = 'Back', params = { event = 'hh-credit:client:openOffice' } }
        openMenu(menu)
    end)
end)

RegisterNetEvent('hh-credit:client:reviewApplication', function(data)
    if not data or not data.appId then return end
    local dialog = showInput({
        header = ('Review Application #%s'):format(data.appId),
        submitText = 'Submit',
        inputs = {
            { text = 'Action (approve/deny)', name = 'action', type = 'text', isRequired = true },
            { text = 'Notes (optional)', name = 'notes', type = 'text', isRequired = false }
        }
    })
    if not dialog then return end
    TriggerServerEvent('hh-credit:server:reviewApplication', tonumber(data.appId), tostring(dialog.action or ''):lower(), dialog.notes or '')
end)

RegisterNetEvent('hh-credit:client:listRepoCases', function()
    QBCore.Functions.TriggerCallback('hh-credit:server:getRepoCases', function(cases)
        local menu = { { header = 'Open Repo Cases', isMenuHeader = true } }
        for _, caseData in ipairs(cases or {}) do
            menu[#menu + 1] = {
                header = ('#%s %s | %s'):format(caseData.id, caseData.item_type, caseData.citizenid),
                txt = ('Ref: %s | Due: %s'):format(caseData.item_ref, money(caseData.amount_due)),
                params = { event = 'hh-credit:client:completeRepoCaseInput', args = { caseId = caseData.id } }
            }
        end
        if #menu == 1 then menu[#menu + 1] = { header = 'No open repo cases', isMenuHeader = true } end
        menu[#menu + 1] = { header = 'Back', params = { event = 'hh-credit:client:openOffice' } }
        openMenu(menu)
    end)
end)

RegisterNetEvent('hh-credit:client:completeRepoCaseInput', function(data)
    if not data or not data.caseId then return end
    local dialog = showInput({
        header = ('Complete Repo Case #%s'):format(data.caseId),
        submitText = 'Complete',
        inputs = {
            { text = 'Notes', name = 'notes', type = 'text', isRequired = false }
        }
    })
    if not dialog then return end
    TriggerServerEvent('hh-credit:server:completeRepoCase', tonumber(data.caseId), dialog.notes or '')
end)

RegisterNetEvent('hh-credit:client:openOffice', function()
    openOfficeMenu()
end)

RegisterCommand('credit', function() openCreditMenu() end, false)
RegisterCommand('creditoffice', function() openOfficeMenu() end, false)
RegisterCommand('repocases', function() TriggerEvent('hh-credit:client:listRepoCases') end, false)

CreateThread(function()
    while true do
        local sleep = 1000
        if Config.UseWorldPrompts then
            local ped = PlayerPedId()
            local coords = GetEntityCoords(ped)

            for _, bank in ipairs(Config.BankLocations or {}) do
                local dist = #(coords - bank.coords)
                if dist < 15.0 then sleep = 0 end
                if dist < (Config.InteractDistance or 2.0) then
                    drawText3D(bank.coords.x, bank.coords.y, bank.coords.z + 1.0, '[E] Credit Services')
                    if IsControlJustReleased(0, 38) then
                        openCreditMenu()
                    end
                end
            end

            for _, office in ipairs(Config.CreditOfficeLocations or {}) do
                local dist = #(coords - office.coords)
                if dist < 15.0 then sleep = 0 end
                if dist < (Config.InteractDistance or 2.0) then
                    drawText3D(office.coords.x, office.coords.y, office.coords.z + 1.0, '[E] Credit Office')
                    if IsControlJustReleased(0, 38) then
                        openOfficeMenu()
                    end
                end
            end
        end
        Wait(sleep)
    end
end)
