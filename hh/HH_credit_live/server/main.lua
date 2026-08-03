local QBCore = exports['qb-core']:GetCoreObject()

local function n(v, d) local x = tonumber(v); if x == nil then return d end; return x end
local function clamp(v, minV, maxV) if v < minV then return minV elseif v > maxV then return maxV else return v end end
local function ts(unix) return os.date('%Y-%m-%d %H:%M:%S', unix) end
local function now() return os.time() end
local function notify(src, msg, t) TriggerClientEvent('QBCore:Notify', src, msg, t or 'primary') end
local function player(src) return QBCore.Functions.GetPlayer(src) end
local function cid(src) local p = player(src); return p and p.PlayerData and p.PlayerData.citizenid or nil end
local function hasJob(src, job) local p = player(src); return p and p.PlayerData and p.PlayerData.job and p.PlayerData.job.name == job end
local function isOfficer(src) return hasJob(src, Config.CreditOfficeJob) end
local function isRepo(src) return hasJob(src, Config.RepoJob) end
local function canRepoManage(src) return isOfficer(src) or (Config.AllowRepoToManageCases and isRepo(src)) end

local function ensureProfile(citizenid)
    if not citizenid then return nil end
    local row = MySQL.single.await('SELECT * FROM credit_profiles WHERE citizenid = ?', { citizenid })
    if row then return row end
    MySQL.insert.await('INSERT INTO credit_profiles (citizenid, score, used_limit) VALUES (?, ?, ?)', {
        citizenid, Config.DefaultProfile.score, Config.DefaultProfile.usedLimit
    })
    return MySQL.single.await('SELECT * FROM credit_profiles WHERE citizenid = ?', { citizenid })
end

local function scoreDelta(citizenid, delta)
    if not citizenid or not delta or delta == 0 then return end
    local row = ensureProfile(citizenid)
    if not row then return end
    local newScore = clamp((n(row.score, Config.DefaultProfile.score) + delta), Config.ScoreRules.min, Config.ScoreRules.max)
    MySQL.update.await('UPDATE credit_profiles SET score = ?, updated_at = NOW() WHERE citizenid = ?', { newScore, citizenid })
end

local function txAdd(citizenid, accountType, accountId, txType, amount, description, metadata)
    MySQL.insert.await([[
        INSERT INTO credit_transactions (citizenid, account_type, account_id, tx_type, amount, description, metadata)
        VALUES (?, ?, ?, ?, ?, ?, ?)
    ]], { citizenid, accountType, accountId, txType, math.floor(n(amount, 0)), description or '', metadata and json.encode(metadata) or nil })
end

local function getActiveCard(citizenid)
    return MySQL.single.await("SELECT * FROM credit_cards WHERE citizenid = ? AND status = 'active' ORDER BY id DESC LIMIT 1", { citizenid })
end

local function setUsedLimit(citizenid, usedLimit)
    MySQL.update.await('UPDATE credit_profiles SET used_limit = ?, updated_at = NOW() WHERE citizenid = ?', {
        math.max(0, math.floor(n(usedLimit, 0))), citizenid
    })
end

local function suggestCardLimit(score, requested)
    local req = math.floor(n(requested, Config.Card.defaultLimit))
    local dynamic = Config.Card.defaultLimit + math.floor((score - Config.DefaultProfile.score) * 40)
    return clamp(math.floor((req + dynamic) / 2), Config.Card.minLimit, Config.Card.maxLimit)
end

local function cardCreate(citizenid, requested, officerCid)
    local profile = ensureProfile(citizenid)
    if not profile then return nil, 'profile_missing' end
    if n(profile.score, 0) < Config.Card.minScore then return nil, 'score_too_low' end
    if getActiveCard(citizenid) then return nil, 'active_card_exists' end

    local limit = suggestCardLimit(profile.score, requested)
    local due = ts(now() + (Config.Card.billingIntervalDays * 86400))
    local id = MySQL.insert.await([[
        INSERT INTO credit_cards (citizenid, card_label, card_limit, current_balance, apr, next_due_at, status)
        VALUES (?, 'Standard Credit Card', ?, 0, ?, ?, 'active')
    ]], { citizenid, limit, Config.Card.apr, due })

    setUsedLimit(citizenid, 0)
    scoreDelta(citizenid, Config.ScoreRules.loanApproved)
    txAdd(citizenid, 'card', id, 'approved', 0, 'Card approved', { officer = officerCid })
    return MySQL.single.await('SELECT * FROM credit_cards WHERE id = ?', { id }), nil
end

local function loanRate(itemType, score)
    local base = Config.Loan.interestByType[itemType] or Config.Loan.interestByType.other
    if score >= 720 then base = base - 0.02 elseif score <= 560 then base = base + 0.03 end
    return clamp(base, 0.03, 0.35)
end

local function loanQuote(itemType, amount, termWeeks, score)
    local principal = math.floor(clamp(n(amount, 0), Config.Loan.minAmount, Config.Loan.maxAmount))
    local term = math.floor(clamp(n(termWeeks, Config.Loan.defaultTermWeeks), Config.Loan.minTermWeeks, Config.Loan.maxTermWeeks))
    local rate = loanRate(itemType, score)
    local total = math.floor(principal * (1.0 + rate))
    return principal, term, rate, total, math.ceil(total / term)
end

local function loanCreate(citizenid, payload)
    local profile = ensureProfile(citizenid)
    if not profile then return nil, 'profile_missing' end

    local itemType = tostring(payload.itemType or 'other'):lower()
    local itemRef = tostring(payload.itemRef or 'unknown')
    local principal, term, rate, total, installment = loanQuote(itemType, payload.amount, payload.termWeeks, n(profile.score, Config.DefaultProfile.score))
    local nextDue = ts(now() + (Config.Loan.paymentIntervalDays * 86400))

    local loanId = MySQL.insert.await([[
        INSERT INTO credit_loans (
            citizenid, item_type, item_ref, principal, interest_rate, total_with_interest,
            installment_amount, term_weeks, payments_made, missed_payments, balance_due, next_due_at, status, issuer_citizenid
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, 0, 0, ?, ?, 'active', ?)
    ]], { citizenid, itemType, itemRef, principal, rate, total, installment, term, total, nextDue, payload.issuerCitizenId })

    if payload.disburseMoney ~= false then
        local online = QBCore.Functions.GetPlayerByCitizenId(citizenid)
        if online then online.Functions.AddMoney('bank', principal, 'credit-loan-disbursement') end
    end

    scoreDelta(citizenid, Config.ScoreRules.loanApproved)
    txAdd(citizenid, 'loan', loanId, 'loan_disbursement', principal, 'Loan approved', { itemType = itemType, itemRef = itemRef })
    return MySQL.single.await('SELECT * FROM credit_loans WHERE id = ?', { loanId }), nil
end

local function appCreate(citizenid, appType, requested, metadata)
    return MySQL.insert.await([[
        INSERT INTO credit_applications (citizenid, application_type, requested_amount, status, metadata)
        VALUES (?, ?, ?, 'pending', ?)
    ]], { citizenid, appType, math.floor(n(requested, 0)), metadata and json.encode(metadata) or nil })
end

local function chargeCard(citizenid, amount, description, metadata)
    local card = getActiveCard(citizenid)
    if not card then return false, 'no_active_card' end

    local charge = math.floor(n(amount, 0))
    if charge <= 0 then return false, 'invalid_amount' end

    local limit = math.floor(n(card.card_limit, 0))
    local bal = math.floor(n(card.current_balance, 0))
    local available = limit - bal
    if charge > available then return false, 'insufficient_credit' end

    local newBal = bal + charge
    MySQL.update.await('UPDATE credit_cards SET current_balance = ?, updated_at = NOW() WHERE id = ?', { newBal, card.id })
    setUsedLimit(citizenid, newBal)
    txAdd(citizenid, 'card', card.id, 'charge', charge, description or 'Card purchase', metadata)

    local util = limit > 0 and (newBal / limit) or 0.0
    if util >= Config.Card.utilizationHigh then
        scoreDelta(citizenid, Config.ScoreRules.highUtilizationPenalty)
    elseif util <= Config.Card.utilizationSafe then
        scoreDelta(citizenid, Config.ScoreRules.lowUtilizationReward)
    end

    return true, { charged = charge, newBalance = newBal, available = limit - newBal }
end

local function payCard(src, amount, moneyType)
    local p = player(src); if not p then return false, 'player_missing' end
    local citizenid = p.PlayerData.citizenid
    local card = getActiveCard(citizenid); if not card then return false, 'no_active_card' end
    local bal = math.floor(n(card.current_balance, 0)); if bal <= 0 then return false, 'no_balance' end
    local pay = math.min(math.floor(n(amount, bal)), bal); if pay <= 0 then return false, 'invalid_amount' end
    local account = moneyType == 'cash' and 'cash' or 'bank'
    if not p.Functions.RemoveMoney(account, pay, 'credit-card-payment') then return false, 'insufficient_funds' end

    local newBal = bal - pay
    local dueRow = MySQL.single.await('SELECT UNIX_TIMESTAMP(next_due_at) AS due_unix FROM credit_cards WHERE id = ?', { card.id })
    local isLate = dueRow and dueRow.due_unix and now() > dueRow.due_unix
    MySQL.update.await('UPDATE credit_cards SET current_balance = ?, next_due_at = ?, updated_at = NOW() WHERE id = ?', {
        newBal, ts(now() + (Config.Card.billingIntervalDays * 86400)), card.id
    })
    setUsedLimit(citizenid, newBal)
    MySQL.update.await('UPDATE credit_profiles SET total_credit_paid = total_credit_paid + ?, ontime_payments = ontime_payments + ? WHERE citizenid = ?', {
        pay, isLate and 0 or 1, citizenid
    })
    txAdd(citizenid, 'card', card.id, 'payment', pay, 'Card payment', { moneyType = account })
    scoreDelta(citizenid, isLate and Config.ScoreRules.paymentLate or Config.ScoreRules.cardPayment)
    return true, { paid = pay, balance = newBal }
end

local function payLoan(src, loanId, amount, moneyType)
    local p = player(src); if not p then return false, 'player_missing' end
    local citizenid = p.PlayerData.citizenid
    local loan = MySQL.single.await([[
        SELECT id, balance_due, installment_amount, payments_made, status, UNIX_TIMESTAMP(next_due_at) AS due_unix
        FROM credit_loans
        WHERE id = ? AND citizenid = ? AND status IN ('active', 'delinquent', 'defaulted')
        LIMIT 1
    ]], { tonumber(loanId), citizenid })
    if not loan then return false, 'loan_not_found' end

    local balance = math.floor(n(loan.balance_due, 0)); if balance <= 0 then return false, 'already_paid' end
    local pay = math.min(math.floor(n(amount, loan.installment_amount)), balance); if pay <= 0 then return false, 'invalid_amount' end
    local account = moneyType == 'cash' and 'cash' or 'bank'
    if not p.Functions.RemoveMoney(account, pay, 'credit-loan-payment') then return false, 'insufficient_funds' end

    local isLate = loan.due_unix and now() > loan.due_unix
    local newBal = balance - pay
    local paidInstallment = pay >= math.floor(n(loan.installment_amount, pay))
    local newPayments = n(loan.payments_made, 0) + (paidInstallment and 1 or 0)
    local nextDueUnix = paidInstallment and (now() + (Config.Loan.paymentIntervalDays * 86400)) or (loan.due_unix or now() + (Config.Loan.paymentIntervalDays * 86400))
    local status = newBal <= 0 and 'paid' or 'active'

    MySQL.update.await([[
        UPDATE credit_loans
        SET balance_due = ?, payments_made = ?, status = ?, next_due_at = ?, updated_at = NOW()
        WHERE id = ?
    ]], { math.max(0, newBal), newPayments, status, ts(nextDueUnix), loan.id })

    MySQL.update.await('UPDATE credit_profiles SET total_credit_paid = total_credit_paid + ?, ontime_payments = ontime_payments + ? WHERE citizenid = ?', {
        pay, isLate and 0 or 1, citizenid
    })
    txAdd(citizenid, 'loan', loan.id, 'payment', pay, 'Loan payment', { moneyType = account })
    scoreDelta(citizenid, status == 'paid' and (Config.ScoreRules.paymentOnTime + 4) or (isLate and Config.ScoreRules.paymentLate or Config.ScoreRules.paymentOnTime))
    return true, { paid = pay, balance = math.max(0, newBal), status = status }
end

local function createRepoCase(loan, reason)
    local existing = MySQL.single.await("SELECT id FROM repo_cases WHERE loan_id = ? AND status = 'open' LIMIT 1", { loan.id })
    if existing then return existing.id end
    return MySQL.insert.await([[
        INSERT INTO repo_cases (citizenid, loan_id, item_type, item_ref, amount_due, reason, status)
        VALUES (?, ?, ?, ?, ?, ?, 'open')
    ]], { loan.citizenid, loan.id, loan.item_type, loan.item_ref, math.floor(n(loan.balance_due, 0)), reason or 'Defaulted loan' })
end

local function delinquencyPass()
    local rows = MySQL.query.await([[
        SELECT id, citizenid, item_type, item_ref, balance_due, installment_amount, missed_payments, status, UNIX_TIMESTAMP(next_due_at) AS due_unix
        FROM credit_loans
        WHERE status IN ('active', 'delinquent')
    ]]) or {}

    for _, loan in ipairs(rows) do
        if n(loan.due_unix, 0) > 0 and now() >= loan.due_unix then
            local missed = math.floor(n(loan.missed_payments, 0) + 1)
            local lateFee = math.floor((n(loan.installment_amount, 0) * Config.Loan.lateFeePercent) + 0.5)
            local newBal = math.floor(n(loan.balance_due, 0) + lateFee)
            local nextDue = ts(now() + (Config.Loan.paymentIntervalDays * 86400))
            local newStatus = missed >= Config.Loan.repoAfterMissedPayments and 'defaulted' or 'delinquent'

            MySQL.update.await([[
                UPDATE credit_loans
                SET missed_payments = ?, balance_due = ?, status = ?, next_due_at = ?, last_missed_at = NOW(), updated_at = NOW()
                WHERE id = ?
            ]], { missed, newBal, newStatus, nextDue, loan.id })

            MySQL.update.await('UPDATE credit_profiles SET missed_payments = missed_payments + 1 WHERE citizenid = ?', { loan.citizenid })
            txAdd(loan.citizenid, 'loan', loan.id, 'late_fee', lateFee, 'Late fee applied', { missed = missed })
            if newStatus == 'defaulted' then
                scoreDelta(loan.citizenid, Config.ScoreRules.defaultPenalty)
                createRepoCase({
                    id = loan.id, citizenid = loan.citizenid, item_type = loan.item_type, item_ref = loan.item_ref, balance_due = newBal
                }, 'Defaulted after missed payments')
            else
                scoreDelta(loan.citizenid, Config.ScoreRules.missedPayment)
            end
        end
    end
end

CreateThread(function()
    Wait(2000)
    while true do
        Wait((Config.DelinquencyCheckMinutes or 10) * 60000)
        local ok, err = pcall(delinquencyPass)
        if not ok then print('^1[HH-Credit] Delinquency error:^7 ' .. tostring(err)) end
    end
end)

RegisterNetEvent('QBCore:Server:OnPlayerLoaded', function()
    local source = source
    local citizenid = cid(source)
    if citizenid then ensureProfile(citizenid) end
end)

QBCore.Functions.CreateCallback('hh-credit:server:getDashboard', function(source, cb)
    local citizenid = cid(source); if not citizenid then cb(nil); return end
    local profile = ensureProfile(citizenid)
    local card = getActiveCard(citizenid)
    local loans = MySQL.query.await("SELECT id, item_type, item_ref, installment_amount, balance_due, status, next_due_at FROM credit_loans WHERE citizenid = ? AND status IN ('active','delinquent','defaulted') ORDER BY id DESC", { citizenid }) or {}
    local totalLoanBalance = 0; for _, l in ipairs(loans) do totalLoanBalance = totalLoanBalance + math.floor(n(l.balance_due, 0)) end
    cb({ profile = profile, card = card, activeLoans = loans, loanCount = #loans, totalLoanBalance = totalLoanBalance })
end)

QBCore.Functions.CreateCallback('hh-credit:server:getActiveLoans', function(source, cb)
    local citizenid = cid(source); if not citizenid then cb({}); return end
    cb(MySQL.query.await("SELECT id, item_type, item_ref, principal, installment_amount, balance_due, payments_made, missed_payments, status, next_due_at FROM credit_loans WHERE citizenid = ? AND status IN ('active','delinquent','defaulted') ORDER BY id DESC", { citizenid }) or {})
end)

QBCore.Functions.CreateCallback('hh-credit:server:getPendingApplications', function(source, cb)
    if not isOfficer(source) then cb({}); return end
    cb(MySQL.query.await("SELECT id, citizenid, application_type, requested_amount, metadata, created_at FROM credit_applications WHERE status = 'pending' ORDER BY id ASC LIMIT 200") or {})
end)

QBCore.Functions.CreateCallback('hh-credit:server:getRepoCases', function(source, cb)
    if not canRepoManage(source) then cb({}); return end
    cb(MySQL.query.await("SELECT id, citizenid, loan_id, item_type, item_ref, amount_due, reason, status, assigned_to_citizenid, created_at FROM repo_cases WHERE status = 'open' ORDER BY id ASC LIMIT 300") or {})
end)

RegisterNetEvent('hh-credit:server:applyCard', function(requestedLimit)
    local src = source
    local citizenid = cid(src); if not citizenid then return end
    local profile = ensureProfile(citizenid)
    if n(profile.score, 0) < Config.Card.minScore then notify(src, ('Credit score too low. Minimum: %d'):format(Config.Card.minScore), 'error'); return end
    if getActiveCard(citizenid) then notify(src, 'You already have an active credit card.', 'error'); return end
    local appId = appCreate(citizenid, 'card', requestedLimit, { requestedLimit = math.floor(n(requestedLimit, Config.Card.defaultLimit)) })
    notify(src, ('Card application submitted. ID #%s'):format(appId), 'success')
end)

RegisterNetEvent('hh-credit:server:applyLoan', function(payload)
    local src = source
    payload = payload or {}
    local citizenid = cid(src); if not citizenid then return end
    local amount = math.floor(n(payload.amount, 0))
    local termWeeks = math.floor(n(payload.termWeeks, Config.Loan.defaultTermWeeks))
    if amount < Config.Loan.minAmount or amount > Config.Loan.maxAmount then notify(src, ('Loan amount must be $%s-$%s'):format(Config.Loan.minAmount, Config.Loan.maxAmount), 'error'); return end
    if termWeeks < Config.Loan.minTermWeeks or termWeeks > Config.Loan.maxTermWeeks then notify(src, ('Term must be %s-%s weeks'):format(Config.Loan.minTermWeeks, Config.Loan.maxTermWeeks), 'error'); return end
    local appId = appCreate(citizenid, 'loan', amount, {
        amount = amount, termWeeks = termWeeks, itemType = tostring(payload.itemType or 'other'):lower(), itemRef = tostring(payload.itemRef or 'unknown')
    })
    notify(src, ('Loan application submitted. ID #%s'):format(appId), 'success')
end)

RegisterNetEvent('hh-credit:server:payCard', function(amount, moneyType)
    local src = source
    local ok, res = payCard(src, amount, moneyType)
    if not ok then notify(src, ('Card payment failed: %s'):format(res), 'error'); return end
    notify(src, ('Card payment: $%s, balance: $%s'):format(res.paid, res.balance), 'success')
end)

RegisterNetEvent('hh-credit:server:payLoan', function(loanId, amount, moneyType)
    local src = source
    local ok, res = payLoan(src, loanId, amount, moneyType)
    if not ok then notify(src, ('Loan payment failed: %s'):format(res), 'error'); return end
    notify(src, ('Loan payment: $%s, balance: $%s'):format(res.paid, res.balance), 'success')
end)

RegisterNetEvent('hh-credit:server:reviewApplication', function(applicationId, action, notes)
    local src = source
    if not isOfficer(src) then notify(src, 'Not authorized.', 'error'); return end
    local officerCid = cid(src)
    local app = MySQL.single.await('SELECT id, citizenid, application_type, requested_amount, metadata, status FROM credit_applications WHERE id = ? LIMIT 1', { tonumber(applicationId) })
    if not app then notify(src, 'Application not found.', 'error'); return end
    if app.status ~= 'pending' then notify(src, 'Application already processed.', 'error'); return end

    action = tostring(action or ''):lower()
    if action == 'deny' then
        MySQL.update.await("UPDATE credit_applications SET status='denied', officer_citizenid=?, notes=?, updated_at=NOW() WHERE id = ?", { officerCid, tostring(notes or ''), app.id })
        notify(src, ('Application #%s denied.'):format(app.id), 'error')
        local target = QBCore.Functions.GetPlayerByCitizenId(app.citizenid); if target then notify(target.PlayerData.source, ('Your application #%s was denied.'):format(app.id), 'error') end
        return
    end
    if action ~= 'approve' then notify(src, 'Invalid action.', 'error'); return end

    local ok, err
    if app.application_type == 'card' then
        local meta = app.metadata and (json.decode(app.metadata) or {}) or {}
        local card; card, err = cardCreate(app.citizenid, meta.requestedLimit or app.requested_amount, officerCid); ok = card ~= nil
    elseif app.application_type == 'loan' then
        local meta = app.metadata and (json.decode(app.metadata) or {}) or {}
        local loan; loan, err = loanCreate(app.citizenid, {
            amount = meta.amount or app.requested_amount, termWeeks = meta.termWeeks or Config.Loan.defaultTermWeeks,
            itemType = meta.itemType or 'other', itemRef = meta.itemRef or 'unknown', issuerCitizenId = officerCid, disburseMoney = true
        }); ok = loan ~= nil
    else
        ok = false; err = 'unknown_application_type'
    end
    if not ok then notify(src, ('Approval failed: %s'):format(tostring(err)), 'error'); return end

    MySQL.update.await("UPDATE credit_applications SET status='approved', officer_citizenid=?, notes=?, updated_at=NOW() WHERE id = ?", { officerCid, tostring(notes or ''), app.id })
    notify(src, ('Application #%s approved.'):format(app.id), 'success')
    local target = QBCore.Functions.GetPlayerByCitizenId(app.citizenid); if target then notify(target.PlayerData.source, ('Your application #%s was approved.'):format(app.id), 'success') end
end)

RegisterNetEvent('hh-credit:server:completeRepoCase', function(caseId, notes)
    local src = source
    if not canRepoManage(src) then notify(src, 'Not authorized.', 'error'); return end
    local agentCid = cid(src)
    local row = MySQL.single.await('SELECT id, status, loan_id FROM repo_cases WHERE id = ? LIMIT 1', { tonumber(caseId) })
    if not row then notify(src, 'Case not found.', 'error'); return end
    if row.status ~= 'open' then notify(src, 'Case already closed.', 'error'); return end

    MySQL.update.await("UPDATE repo_cases SET status='completed', assigned_to_citizenid=?, notes=?, updated_at=NOW() WHERE id = ?", { agentCid, tostring(notes or ''), row.id })
    if row.loan_id then MySQL.update.await("UPDATE credit_loans SET status='repo_in_progress', updated_at=NOW() WHERE id = ? AND status='defaulted'", { row.loan_id }) end
    notify(src, ('Repo case #%s completed.'):format(row.id), 'success')
end)

RegisterNetEvent('hh-credit:server:chargeForPurchase', function(amount, description, metadata)
    local src = source
    local citizenid = cid(src); if not citizenid then return end
    local ok, res = chargeCard(citizenid, amount, description, metadata)
    if not ok then notify(src, ('Credit charge failed: %s'):format(res), 'error'); return end
    notify(src, ('Charged $%s to credit. Available: $%s'):format(res.charged, res.available), 'success')
end)

RegisterCommand('credittick', function(src)
    if src ~= 0 and not isOfficer(src) then notify(src, 'Only credit office can run this.', 'error'); return end
    delinquencyPass()
    if src == 0 then print('[HH-Credit] Delinquency pass done.') else notify(src, 'Delinquency pass done.', 'success') end
end, false)

exports('GetCreditProfile', function(citizenid) return ensureProfile(citizenid) end)
exports('GetCreditScore', function(citizenid) local p = ensureProfile(citizenid); return p and p.score or Config.DefaultProfile.score end)
exports('ChargeToCredit', function(citizenid, amount, description, metadata) return chargeCard(citizenid, amount, description, metadata) end)
exports('CreateLoan', function(payload)
    if type(payload) ~= 'table' or not payload.citizenid then return nil, 'invalid_payload' end
    return loanCreate(payload.citizenid, {
        amount = payload.amount, termWeeks = payload.termWeeks, itemType = payload.itemType, itemRef = payload.itemRef,
        issuerCitizenId = payload.issuerCitizenId, disburseMoney = payload.disburseMoney
    })
end)
