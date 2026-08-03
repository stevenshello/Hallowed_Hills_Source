local QBCore = exports['qb-core']:GetCoreObject()
local zones = {}

local isPlayerInsideBankZone = false
local isPlayerNearATM = false
local BankMenuState = {
    mode = 'bank',
    accounts = {},
    statements = {},
    playerData = {},
    acceptablePins = {}
}

local function FormatMoney(amount)
    local value = math.floor(tonumber(amount) or 0)
    local str = tostring(value)
    local formatted
    repeat
        str, formatted = string.gsub(str, '^(-?%d+)(%d%d%d)', '%1,%2')
    until formatted == 0
    return ('$%s'):format(str)
end

local function EnsureMenuResources()
    if GetResourceState('qb-menu') ~= 'started' then
        QBCore.Functions.Notify('qb-menu is required for banking menu', 'error', 5000)
        return false
    end
    if GetResourceState('qb-input') ~= 'started' then
        QBCore.Functions.Notify('qb-input is required for banking menu', 'error', 5000)
        return false
    end
    return true
end

local function NotifyStatus(status)
    if not status then
        QBCore.Functions.Notify(Lang:t('error.error'), 'error')
        return
    end
    QBCore.Functions.Notify(status.message or (status.success and 'Success' or 'Failed'), status.success and 'success' or 'error')
end

local function NearATM()
    local playerCoords = GetEntityCoords(PlayerPedId())
    for _, v in pairs(Config.atmModels) do
        local hash = joaat(v)
        local atm = IsObjectNearPoint(hash, playerCoords.x, playerCoords.y, playerCoords.z, 1.5)
        if atm then
            return true
        end
    end
    return false
end

local function BuildSessionAccounts(accounts)
    local seen = {}
    local filtered = {}
    for _, account in ipairs(accounts or {}) do
        local name = tostring(account.account_name or '')
        if name ~= '' and not seen[name] then
            seen[name] = true
            filtered[#filtered + 1] = account
        end
    end
    table.sort(filtered, function(a, b)
        return tostring(a.account_name or '') < tostring(b.account_name or '')
    end)
    return filtered
end

local function FindAccount(accountName)
    for _, account in ipairs(BankMenuState.accounts or {}) do
        if tostring(account.account_name) == tostring(accountName) then
            return account
        end
    end
    return nil
end

local function IsSharedOwner(account)
    if not account then return false end
    if tostring(account.account_type or '') ~= 'shared' then return false end
    local playerCid = BankMenuState.playerData and BankMenuState.playerData.citizenid or nil
    return playerCid and tostring(account.citizenid or '') == tostring(playerCid)
end

local function ParsePositiveAmount(rawAmount)
    local amount = tonumber(rawAmount)
    if not amount or amount <= 0 then
        QBCore.Functions.Notify(Lang:t('error.amount'), 'error')
        return nil
    end
    return math.floor(amount)
end

local function ParseCardPin(rawPin)
    local pin = tostring(rawPin or '')
    if not pin:match('^%d%d%d%d$') then
        QBCore.Functions.Notify('PIN must be 4 digits.', 'error')
        return nil
    end
    return tonumber(pin)
end

local function DecodeUsers(accountUsers)
    if type(accountUsers) == 'table' then
        return accountUsers
    end
    if type(accountUsers) ~= 'string' or accountUsers == '' then
        return {}
    end
    local ok, users = pcall(json.decode, accountUsers)
    if ok and type(users) == 'table' then
        return users
    end
    return {}
end

local OpenMainMenu
local OpenAccountMenu
local OpenManageAccountMenu
local OpenStatementsMenu
local StartSession

local function RefreshSession()
    StartSession(BankMenuState.mode, false)
end

local function RequestAmountReason(header, submitText)
    local input = exports['qb-input']:ShowInput({
        header = header,
        submitText = submitText,
        inputs = {
            {
                text = 'Amount',
                name = 'amount',
                type = 'number',
                isRequired = true
            },
            {
                text = 'Reason (optional)',
                name = 'reason',
                type = 'text',
                isRequired = false
            }
        }
    })
    if not input then return nil end
    local amount = ParsePositiveAmount(input.amount)
    if not amount then return nil end
    return amount, tostring(input.reason or '')
end

OpenStatementsMenu = function(accountName)
    local statements = BankMenuState.statements and BankMenuState.statements[accountName] or {}
    local menu = {
        {
            header = ('Statements: %s'):format(accountName),
            txt = ('Entries: %d'):format(#statements),
            isMenuHeader = true
        }
    }

    if #statements == 0 then
        menu[#menu + 1] = {
            header = 'No Statements',
            txt = 'No transactions recorded for this account.',
            isMenuHeader = true
        }
    else
        for _, statement in ipairs(statements) do
            local amount = FormatMoney(statement.amount or 0)
            local statementType = tostring(statement.statement_type or 'transaction')
            local reason = tostring(statement.reason or 'No reason')
            local dateText = 'Unknown date'
            local stamp = tonumber(statement.date)
            if stamp and stamp > 0 then
                if stamp > 9999999999 then stamp = math.floor(stamp / 1000) end
                dateText = os.date('%Y-%m-%d %H:%M', stamp)
            end

            menu[#menu + 1] = {
                header = ('%s %s'):format(statementType:gsub('^%l', string.upper), amount),
                txt = ('%s | %s'):format(reason, dateText),
                isMenuHeader = true
            }
        end
    end

    menu[#menu + 1] = {
        header = 'Back',
        txt = 'Return to account actions.',
        params = {
            event = 'qb-banking:client:OpenAccountMenu',
            args = { accountName = accountName }
        }
    }
    menu[#menu + 1] = {
        header = 'Close',
        txt = 'Exit banking menu.',
        params = { event = 'qb-menu:closeMenu' }
    }
    exports['qb-menu']:openMenu(menu)
end

OpenManageAccountMenu = function(accountName)
    local account = FindAccount(accountName)
    if not account then
        QBCore.Functions.Notify(Lang:t('error.account'), 'error')
        OpenMainMenu()
        return
    end

    local users = DecodeUsers(account.users)
    local menu = {
        {
            header = ('Manage: %s'):format(accountName),
            txt = ('Shared users: %d'):format(#users),
            isMenuHeader = true
        },
        {
            header = 'Rename Account',
            txt = 'Change this shared account name.',
            params = {
                event = 'qb-banking:client:RenameAccount',
                args = { accountName = accountName }
            }
        },
        {
            header = 'Delete Account',
            txt = 'Delete this shared account.',
            params = {
                event = 'qb-banking:client:DeleteAccount',
                args = { accountName = accountName }
            }
        },
        {
            header = 'Add User',
            txt = 'Add citizen ID access to this account.',
            params = {
                event = 'qb-banking:client:AddUserToAccount',
                args = { accountName = accountName }
            }
        }
    }

    if #users > 0 then
        for _, cid in ipairs(users) do
            menu[#menu + 1] = {
                header = ('Remove User: %s'):format(tostring(cid)),
                txt = 'Remove this user from the account.',
                params = {
                    event = 'qb-banking:client:RemoveUserFromAccount',
                    args = { accountName = accountName, userName = tostring(cid) }
                }
            }
        end
    end

    menu[#menu + 1] = {
        header = 'Back',
        txt = 'Return to account actions.',
        params = {
            event = 'qb-banking:client:OpenAccountMenu',
            args = { accountName = accountName }
        }
    }
    menu[#menu + 1] = {
        header = 'Close',
        txt = 'Exit banking menu.',
        params = { event = 'qb-menu:closeMenu' }
    }
    exports['qb-menu']:openMenu(menu)
end

OpenAccountMenu = function(accountName)
    local account = FindAccount(accountName)
    if not account then
        QBCore.Functions.Notify(Lang:t('error.account'), 'error')
        OpenMainMenu()
        return
    end

    local accountType = tostring(account.account_type or 'shared')
    local balance = FormatMoney(account.account_balance or 0)

    local menu = {
        {
            header = ('%s (%s)'):format(accountName, accountType),
            txt = ('Balance: %s'):format(balance),
            isMenuHeader = true
        },
        {
            header = 'Withdraw',
            txt = 'Withdraw money as cash.',
            params = {
                event = 'qb-banking:client:WithdrawFromAccount',
                args = { accountName = accountName }
            }
        },
        {
            header = 'Deposit',
            txt = 'Deposit cash into this account.',
            params = {
                event = 'qb-banking:client:DepositToAccount',
                args = { accountName = accountName }
            }
        },
        {
            header = 'Internal Transfer',
            txt = 'Transfer to your other account.',
            params = {
                event = 'qb-banking:client:InternalTransferFromAccount',
                args = { accountName = accountName }
            }
        },
        {
            header = 'External Transfer',
            txt = 'Transfer to another citizen ID.',
            params = {
                event = 'qb-banking:client:ExternalTransferFromAccount',
                args = { accountName = accountName }
            }
        }
    }

    if BankMenuState.mode == 'bank' and BankMenuState.statements and BankMenuState.statements[accountName] then
        menu[#menu + 1] = {
            header = 'View Statements',
            txt = 'View transaction history.',
            params = {
                event = 'qb-banking:client:OpenStatementsMenu',
                args = { accountName = accountName }
            }
        }
    end

    if BankMenuState.mode == 'bank' and IsSharedOwner(account) then
        menu[#menu + 1] = {
            header = 'Manage Shared Account',
            txt = 'Rename, delete, and manage users.',
            params = {
                event = 'qb-banking:client:OpenManageAccountMenu',
                args = { accountName = accountName }
            }
        }
    end

    menu[#menu + 1] = {
        header = 'Back',
        txt = 'Return to account list.',
        params = { event = 'qb-banking:client:OpenMainMenu' }
    }
    menu[#menu + 1] = {
        header = 'Close',
        txt = 'Exit banking menu.',
        params = { event = 'qb-menu:closeMenu' }
    }

    exports['qb-menu']:openMenu(menu)
end

OpenMainMenu = function()
    local isATM = BankMenuState.mode == 'atm'
    local cash = BankMenuState.playerData and BankMenuState.playerData.money and BankMenuState.playerData.money.cash or 0
    local bank = BankMenuState.playerData and BankMenuState.playerData.money and BankMenuState.playerData.money.bank or 0

    local menu = {
        {
            header = isATM and 'ATM Banking' or 'Banking',
            txt = ('Cash: %s | Bank: %s'):format(FormatMoney(cash), FormatMoney(bank)),
            isMenuHeader = true
        }
    }

    for _, account in ipairs(BankMenuState.accounts or {}) do
        local accountName = tostring(account.account_name or 'Unknown')
        local accountType = tostring(account.account_type or 'shared')
        local balance = FormatMoney(account.account_balance or 0)
        menu[#menu + 1] = {
            header = accountName,
            txt = ('Type: %s | Balance: %s'):format(accountType, balance),
            params = {
                event = 'qb-banking:client:OpenAccountMenu',
                args = { accountName = accountName }
            }
        }
    end

    if BankMenuState.mode == 'bank' then
        menu[#menu + 1] = {
            header = 'Open Shared Account',
            txt = 'Create a new shared account.',
            params = { event = 'qb-banking:client:OpenSharedAccountPrompt' }
        }
        menu[#menu + 1] = {
            header = 'Order Bank Card',
            txt = 'Create a new bank card with PIN.',
            params = { event = 'qb-banking:client:OrderCardPrompt' }
        }
        menu[#menu + 1] = {
            header = 'Reset Bank Card PIN',
            txt = 'Forgot your PIN? Set a new one for your existing card.',
            params = { event = 'qb-banking:client:ResetCardPinPrompt' }
        }
    end

    menu[#menu + 1] = {
        header = 'Refresh',
        txt = 'Reload account balances.',
        params = { event = 'qb-banking:client:RefreshSession' }
    }
    menu[#menu + 1] = {
        header = 'Close',
        txt = 'Exit banking menu.',
        params = { event = 'qb-menu:closeMenu' }
    }

    exports['qb-menu']:openMenu(menu)
end

StartSession = function(mode, requirePin)
    if not EnsureMenuResources() then return end

    if mode == 'atm' then
        QBCore.Functions.TriggerCallback('qb-banking:server:openATM', function(accounts, playerData, acceptablePins)
            if not accounts or not playerData then
                QBCore.Functions.Notify(Lang:t('error.error'), 'error')
                return
            end

            if requirePin then
                local pinInput = exports['qb-input']:ShowInput({
                    header = 'Enter Bank Card PIN',
                    submitText = 'Access ATM',
                    inputs = {
                        {
                            text = 'PIN',
                            name = 'pin',
                            type = 'number',
                            isRequired = true
                        }
                    }
                })
                if not pinInput or not pinInput.pin then
                    return
                end

                local pinValue = tonumber(pinInput.pin)
                local pinAccepted = false
                for _, pin in ipairs(acceptablePins or {}) do
                    if tonumber(pin) == pinValue then
                        pinAccepted = true
                        break
                    end
                end

                if not pinAccepted then
                    QBCore.Functions.Notify('Invalid PIN. Visit a bank to reset it.', 'error')
                    return
                end
            end

            BankMenuState.mode = 'atm'
            BankMenuState.accounts = BuildSessionAccounts(accounts)
            BankMenuState.statements = {}
            BankMenuState.playerData = playerData
            BankMenuState.acceptablePins = acceptablePins or {}
            OpenMainMenu()
        end)
    else
        QBCore.Functions.TriggerCallback('qb-banking:server:openBank', function(accounts, statements, playerData)
            if not accounts or not playerData then
                QBCore.Functions.Notify(Lang:t('error.error'), 'error')
                return
            end

            BankMenuState.mode = 'bank'
            BankMenuState.accounts = BuildSessionAccounts(accounts)
            BankMenuState.statements = statements or {}
            BankMenuState.playerData = playerData
            BankMenuState.acceptablePins = {}
            OpenMainMenu()
        end)
    end
end

local function OpenBank()
    StartSession('bank', false)
end

local function OpenATM()
    QBCore.Functions.Progressbar('accessing_atm', Lang:t('progress.atm'), 1500, false, true, {
        disableMovement = false,
        disableCarMovement = false,
        disableMouse = false,
        disableCombat = false,
    }, {
        animDict = 'amb@prop_human_atm@male@enter',
        anim = 'enter',
    }, {
        model = 'prop_cs_credit_card',
        bone = 28422,
        coords = vector3(0.1, 0.03, -0.05),
        rotation = vector3(0.0, 0.0, 180.0),
    }, {}, function()
        StartSession('atm', Config.requireAtmPin == true)
    end)
end

RegisterNetEvent('qb-banking:client:OpenMainMenu', function()
    OpenMainMenu()
end)

RegisterNetEvent('qb-banking:client:OpenAccountMenu', function(data)
    if not data or not data.accountName then return end
    OpenAccountMenu(tostring(data.accountName))
end)

RegisterNetEvent('qb-banking:client:OpenManageAccountMenu', function(data)
    if not data or not data.accountName then return end
    OpenManageAccountMenu(tostring(data.accountName))
end)

RegisterNetEvent('qb-banking:client:OpenStatementsMenu', function(data)
    if not data or not data.accountName then return end
    OpenStatementsMenu(tostring(data.accountName))
end)

RegisterNetEvent('qb-banking:client:RefreshSession', function()
    RefreshSession()
end)

RegisterNetEvent('qb-banking:client:WithdrawFromAccount', function(data)
    if not data or not data.accountName then return end
    local accountName = tostring(data.accountName)
    local amount, reason = RequestAmountReason(('Withdraw from %s'):format(accountName), 'Withdraw')
    if not amount then return end

    QBCore.Functions.TriggerCallback('qb-banking:server:withdraw', function(status)
        NotifyStatus(status)
        RefreshSession()
    end, {
        accountName = accountName,
        amount = amount,
        reason = reason
    })
end)

RegisterNetEvent('qb-banking:client:DepositToAccount', function(data)
    if not data or not data.accountName then return end
    local accountName = tostring(data.accountName)
    local amount, reason = RequestAmountReason(('Deposit to %s'):format(accountName), 'Deposit')
    if not amount then return end

    QBCore.Functions.TriggerCallback('qb-banking:server:deposit', function(status)
        NotifyStatus(status)
        RefreshSession()
    end, {
        accountName = accountName,
        amount = amount,
        reason = reason
    })
end)

RegisterNetEvent('qb-banking:client:InternalTransferFromAccount', function(data)
    if not data or not data.accountName then return end
    local fromAccountName = tostring(data.accountName)
    local targetOptions = {}
    for _, account in ipairs(BankMenuState.accounts or {}) do
        local accountName = tostring(account.account_name or '')
        if accountName ~= '' and accountName ~= fromAccountName then
            targetOptions[#targetOptions + 1] = {
                value = accountName,
                text = ('%s (%s)'):format(accountName, FormatMoney(account.account_balance or 0))
            }
        end
    end

    if #targetOptions == 0 then
        QBCore.Functions.Notify('No destination accounts available', 'error')
        return
    end

    local input = exports['qb-input']:ShowInput({
        header = ('Internal Transfer (%s)'):format(fromAccountName),
        submitText = 'Transfer',
        inputs = {
            {
                text = 'To Account',
                name = 'toAccountName',
                type = 'select',
                options = targetOptions,
                isRequired = true
            },
            {
                text = 'Amount',
                name = 'amount',
                type = 'number',
                isRequired = true
            },
            {
                text = 'Reason (optional)',
                name = 'reason',
                type = 'text',
                isRequired = false
            }
        }
    })

    if not input or not input.toAccountName then return end
    local amount = ParsePositiveAmount(input.amount)
    if not amount then return end

    QBCore.Functions.TriggerCallback('qb-banking:server:internalTransfer', function(status)
        NotifyStatus(status)
        RefreshSession()
    end, {
        fromAccountName = fromAccountName,
        toAccountName = tostring(input.toAccountName),
        amount = amount,
        reason = tostring(input.reason or '')
    })
end)

RegisterNetEvent('qb-banking:client:ExternalTransferFromAccount', function(data)
    if not data or not data.accountName then return end
    local fromAccountName = tostring(data.accountName)

    local input = exports['qb-input']:ShowInput({
        header = ('External Transfer (%s)'):format(fromAccountName),
        submitText = 'Transfer',
        inputs = {
            {
                text = 'Citizen ID',
                name = 'toAccountNumber',
                type = 'text',
                isRequired = true
            },
            {
                text = 'Amount',
                name = 'amount',
                type = 'number',
                isRequired = true
            },
            {
                text = 'Reason (optional)',
                name = 'reason',
                type = 'text',
                isRequired = false
            }
        }
    })

    if not input or not input.toAccountNumber then return end
    local amount = ParsePositiveAmount(input.amount)
    if not amount then return end

    QBCore.Functions.TriggerCallback('qb-banking:server:externalTransfer', function(status)
        NotifyStatus(status)
        RefreshSession()
    end, {
        fromAccountName = fromAccountName,
        toAccountNumber = tostring(input.toAccountNumber),
        amount = amount,
        reason = tostring(input.reason or '')
    })
end)

RegisterNetEvent('qb-banking:client:OrderCardPrompt', function()
    local input = exports['qb-input']:ShowInput({
        header = 'Order Bank Card',
        submitText = 'Create Card',
        inputs = {
            {
                text = 'PIN (4 digits)',
                name = 'pin',
                type = 'number',
                isRequired = true
            }
        }
    })
    if not input or not input.pin then return end
    local pin = ParseCardPin(input.pin)
    if not pin then
        return
    end

    QBCore.Functions.TriggerCallback('qb-banking:server:orderCard', function(status)
        NotifyStatus(status)
        RefreshSession()
    end, { pin = pin })
end)

RegisterNetEvent('qb-banking:client:ResetCardPinPrompt', function()
    local input = exports['qb-input']:ShowInput({
        header = 'Reset Bank Card PIN',
        submitText = 'Reset PIN',
        inputs = {
            {
                text = 'New PIN (4 digits)',
                name = 'pin',
                type = 'number',
                isRequired = true
            }
        }
    })
    if not input or not input.pin then return end
    local pin = ParseCardPin(input.pin)
    if not pin then return end

    QBCore.Functions.TriggerCallback('qb-banking:server:resetCardPin', function(status)
        NotifyStatus(status)
        RefreshSession()
    end, { pin = pin })
end)

RegisterNetEvent('qb-banking:client:OpenSharedAccountPrompt', function()
    local input = exports['qb-input']:ShowInput({
        header = 'Open Shared Account',
        submitText = 'Create Account',
        inputs = {
            {
                text = 'Account Name',
                name = 'accountName',
                type = 'text',
                isRequired = true
            },
            {
                text = 'Initial Deposit',
                name = 'amount',
                type = 'number',
                isRequired = true
            }
        }
    })
    if not input or not input.accountName then return end
    local amount = ParsePositiveAmount(input.amount)
    if not amount then return end

    QBCore.Functions.TriggerCallback('qb-banking:server:openAccount', function(status)
        NotifyStatus(status)
        RefreshSession()
    end, {
        accountName = tostring(input.accountName),
        amount = amount
    })
end)

RegisterNetEvent('qb-banking:client:RenameAccount', function(data)
    if not data or not data.accountName then return end
    local accountName = tostring(data.accountName)
    local input = exports['qb-input']:ShowInput({
        header = ('Rename %s'):format(accountName),
        submitText = 'Rename',
        inputs = {
            {
                text = 'New Account Name',
                name = 'newName',
                type = 'text',
                isRequired = true
            }
        }
    })
    if not input or not input.newName then return end

    QBCore.Functions.TriggerCallback('qb-banking:server:renameAccount', function(status)
        NotifyStatus(status)
        RefreshSession()
    end, {
        oldName = accountName,
        newName = tostring(input.newName)
    })
end)

RegisterNetEvent('qb-banking:client:DeleteAccount', function(data)
    if not data or not data.accountName then return end
    local accountName = tostring(data.accountName)
    QBCore.Functions.TriggerCallback('qb-banking:server:deleteAccount', function(status)
        NotifyStatus(status)
        RefreshSession()
    end, {
        accountName = accountName
    })
end)

RegisterNetEvent('qb-banking:client:AddUserToAccount', function(data)
    if not data or not data.accountName then return end
    local accountName = tostring(data.accountName)
    local input = exports['qb-input']:ShowInput({
        header = ('Add User: %s'):format(accountName),
        submitText = 'Add User',
        inputs = {
            {
                text = 'Citizen ID',
                name = 'userName',
                type = 'text',
                isRequired = true
            }
        }
    })
    if not input or not input.userName then return end

    QBCore.Functions.TriggerCallback('qb-banking:server:addUser', function(status)
        NotifyStatus(status)
        RefreshSession()
    end, {
        accountName = accountName,
        userName = tostring(input.userName)
    })
end)

RegisterNetEvent('qb-banking:client:RemoveUserFromAccount', function(data)
    if not data or not data.accountName or not data.userName then return end
    QBCore.Functions.TriggerCallback('qb-banking:server:removeUser', function(status)
        NotifyStatus(status)
        RefreshSession()
    end, {
        accountName = tostring(data.accountName),
        userName = tostring(data.userName)
    })
end)

RegisterNetEvent('qb-banking:client:useCard', function()
    if NearATM() then OpenATM() end
end)

RegisterNetEvent('qb-banking:client:openATM', function()
    if NearATM() then
        OpenATM()
    else
        QBCore.Functions.Notify('You are not near an ATM', 'error')
    end
end)

-- Threads

CreateThread(function()
    for i = 1, #Config.locations do
        local blip = AddBlipForCoord(Config.locations[i])
        SetBlipSprite(blip, Config.blipInfo.sprite)
        SetBlipDisplay(blip, 4)
        SetBlipScale(blip, Config.blipInfo.scale)
        SetBlipColour(blip, Config.blipInfo.color)
        SetBlipAsShortRange(blip, true)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentSubstringPlayerName(tostring(Config.blipInfo.name))
        EndTextCommandSetBlipName(blip)
    end
end)

if Config.useTarget then
    CreateThread(function()
        for i = 1, #Config.locations do
            exports['qb-target']:AddCircleZone('bank_' .. i, Config.locations[i], 1.0, {
                name = 'bank_' .. i,
                useZ = true,
                debugPoly = false,
            }, {
                options = {
                    {
                        icon = 'fas fa-university',
                        label = 'Open Bank',
                        action = function()
                            OpenBank()
                        end,
                    }
                },
                distance = 1.5
            })
        end
    end)

    if Config.enableAtmInteractions then
        CreateThread(function()
            for i = 1, #Config.atmModels do
                local atmModel = Config.atmModels[i]
                exports['qb-target']:AddTargetModel(atmModel, {
                    options = {
                        {
                            icon = 'fas fa-university',
                            label = 'Use ATM',
                            action = function()
                                OpenATM()
                            end,
                        }
                    },
                    distance = 1.5
                })
            end
        end)
    end
end

if not Config.useTarget then
    CreateThread(function()
        for i = 1, #Config.locations do
            local zone = CircleZone:Create(Config.locations[i], 3.0, {
                name = 'bank_' .. i,
                debugPoly = false,
            })
            zones[#zones + 1] = zone
        end

        local combo = ComboZone:Create(zones, {
            name = 'bank_combo',
            debugPoly = false,
        })

        combo:onPlayerInOut(function(isPointInside)
            isPlayerInsideBankZone = isPointInside
            if isPlayerInsideBankZone then
                exports['qb-core']:DrawText('Open Bank')
                CreateThread(function()
                    while isPlayerInsideBankZone do
                        Wait(0)
                        if IsControlJustPressed(0, 38) then
                            OpenBank()
                        end
                    end
                end)
            else
                exports['qb-core']:HideText()
            end
        end)
    end)

    if Config.enableAtmInteractions then
        CreateThread(function()
            while true do
                local waitTime = 1000
                local nearATM = NearATM()

                if nearATM then
                    waitTime = 0
                    if not isPlayerNearATM then
                        isPlayerNearATM = true
                        exports['qb-core']:DrawText('Use ATM')
                    end

                    if IsControlJustPressed(0, 38) then
                        OpenATM()
                    end
                elseif isPlayerNearATM then
                    isPlayerNearATM = false
                    if not isPlayerInsideBankZone then
                        exports['qb-core']:HideText()
                    end
                end

                Wait(waitTime)
            end
        end)
    end
end
