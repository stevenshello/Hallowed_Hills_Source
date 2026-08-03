local QBCore = exports['qb-core']:GetCoreObject()

local OwnerGang = nil   -- string or nil
local ActiveRobberies = {}

local function isDebugEnabled()
    return Config and Config.Debug == true
end

local function debugLog(msg)
    if not isDebugEnabled() then return end
    print(('[HH_pawnrobbery:server] %s'):format(msg))
end

local function getRobberySpeedBonusPct(src)
    if GetResourceState('HH_talenttree') ~= 'started' then
        return 0
    end

    local talentExports = exports['HH_talenttree']
    if not talentExports or not talentExports.GetRobberySpeedBonusPct then
        return 0
    end

    local ok, value = pcall(function()
        return talentExports:GetRobberySpeedBonusPct(src)
    end)
    if not ok then
        return 0
    end

    local bonus = math.floor(tonumber(value) or 0)
    if bonus < 0 then bonus = 0 end
    if bonus > 95 then bonus = 95 end
    return bonus
end

local function callNative(name, ...)
    local fn = _G[name]
    if type(fn) ~= 'function' then
        debugLog(('Native unavailable: %s'):format(tostring(name)))
        return false, 'unavailable'
    end
    local ok, result = pcall(fn, ...)
    if not ok then
        debugLog(('Native call failed: %s error=%s'):format(tostring(name), tostring(result)))
        return false, result
    end
    return true, result
end

local function trimPlate(plate)
    if not plate then return '' end
    if QBCore and QBCore.Shared and QBCore.Shared.Trim then
        return QBCore.Shared.Trim(plate)
    end
    return (tostring(plate):gsub('^%s*(.-)%s*$', '%1'))
end

local function isPawnRoutePlate(plate)
    local clean = trimPlate(plate)
    return clean ~= '' and string.sub(clean, 1, 4) == 'PAWN'
end

local function cleanupOrphanedPawnRouteVehiclesForPlayer(src)
    local deletedCount = 0
    local allVehicles = GetAllVehicles()
    for _, veh in ipairs(allVehicles) do
        if veh and veh ~= 0 and DoesEntityExist(veh) then
            local plate = trimPlate(GetVehicleNumberPlateText(veh))
            if isPawnRoutePlate(plate) then
                local owner = NetworkGetEntityOwner(veh)
                if owner == src then
                    DeleteEntity(veh)
                    deletedCount = deletedCount + 1
                end
            end
        end
    end
    return deletedCount
end

local function cleanupMissionVehicle(netId, plate)
    local deleted = false
    local deletedCount = 0

    if netId and netId ~= 0 then
        local veh = NetworkGetEntityFromNetworkId(netId)
        if veh and veh ~= 0 and DoesEntityExist(veh) then
            DeleteEntity(veh)
            deleted = true
            deletedCount = deletedCount + 1
        end
    end

    local cleanPlate = trimPlate(plate)
    if cleanPlate ~= '' then
        local allVehicles = GetAllVehicles()
        for _, veh in ipairs(allVehicles) do
            if veh and veh ~= 0 and DoesEntityExist(veh) then
                local vehPlate = trimPlate(GetVehicleNumberPlateText(veh))
                if vehPlate == cleanPlate then
                    DeleteEntity(veh)
                    deleted = true
                    deletedCount = deletedCount + 1
                end
            end
        end
    end

    return deleted, deletedCount
end

local function adjustTrackedLoot(state, itemName, delta)
    if not state or not itemName then return end
    if not state.trackedLoot then state.trackedLoot = {} end
    local current = tonumber(state.trackedLoot[itemName] or 0) or 0
    local nextValue = current + (tonumber(delta) or 0)
    if nextValue < 0 then nextValue = 0 end
    state.trackedLoot[itemName] = math.floor(nextValue)
end

local function getTrackedLootTotal(state)
    if not state or not state.trackedLoot then return 0 end
    local total = 0
    for _, amount in pairs(state.trackedLoot) do
        total = total + (tonumber(amount) or 0)
    end
    return math.floor(total)
end

local function removeTrackedLootFromInventory(src, state)
    local ply = QBCore.Functions.GetPlayer(src)
    if not ply or not state or not state.trackedLoot then return 0 end

    local removedTotal = 0
    for itemName, trackedAmount in pairs(state.trackedLoot) do
        local outstanding = math.floor(tonumber(trackedAmount) or 0)
        if outstanding > 0 then
            local invItem = ply.Functions.GetItemByName(itemName)
            local inInventory = (invItem and invItem.amount) or 0
            local removeAmount = math.min(outstanding, inInventory)

            if removeAmount > 0 then
                local removed = ply.Functions.RemoveItem(itemName, removeAmount)
                if removed then
                    removedTotal = removedTotal + removeAmount
                    state.trackedLoot[itemName] = outstanding - removeAmount
                    TriggerClientEvent('inventory:client:ItemBox', src, QBCore.Shared.Items[itemName] or {label = itemName}, 'remove')
                else
                    debugLog(('Failed to remove tracked loot src=%s item=%s amount=%s'):format(
                        tostring(src), tostring(itemName), tostring(removeAmount)
                    ))
                end
            end
        end
    end

    return removedTotal
end

local function clearActiveRobbery(src, reason, notifyMsg, notifyType, removeTrackedLoot)
    local state = ActiveRobberies[src]
    if not state then
        debugLog(('clearActiveRobbery no active state src=%s reason=%s'):format(tostring(src), tostring(reason or 'n/a')))
        return
    end

    local netId = state and state.netId or nil
    local plate = state and state.plate or nil
    local removedLoot = 0
    if removeTrackedLoot and src and src > 0 then
        removedLoot = removeTrackedLootFromInventory(src, state)
    end
    local vehicleDeleted, deletedCount = cleanupMissionVehicle(netId, plate)
    local orphanDeleted = 0
    if src and src > 0 then
        orphanDeleted = cleanupOrphanedPawnRouteVehiclesForPlayer(src)
        if orphanDeleted > 0 then
            vehicleDeleted = true
            deletedCount = (deletedCount or 0) + orphanDeleted
        end
        -- Client-side fallback cleanup in case entity ownership blocks server deletion.
        TriggerClientEvent('hd_pawnrobbery:client:ForceDeleteVehicle', -1, netId or 0, plate or '')
    end
    ActiveRobberies[src] = nil

    if src and src > 0 then
        TriggerClientEvent('hd_pawnrobbery:client:CancelRobbery', src)
        if notifyMsg then
            TriggerClientEvent('QBCore:Notify', src, notifyMsg, notifyType or 'error')
        end
    end

    debugLog(('clearActiveRobbery src=%s reason=%s netId=%s plate=%s deleted=%s deletedCount=%s orphanDeleted=%s'):format(
        tostring(src),
        tostring(reason or 'n/a'),
        tostring(netId or 0),
        tostring(plate or ''),
        tostring(vehicleDeleted),
        tostring(deletedCount or 0),
        tostring(orphanDeleted or 0)
    ))
    if removeTrackedLoot then
        debugLog(('clearActiveRobbery removed tracked loot src=%s amount=%s'):format(tostring(src), tostring(removedLoot)))
    end
end

-- util: try qb-management first, else fallback account table
local function mgmtAvailable()
    return GetResourceState('qb-management') ~= 'missing'
end

-- fallback local account
local function ensureLocalAccount(society)
    MySQL.execute('INSERT IGNORE INTO hd_company_accounts (society, balance) VALUES (?, ?)', {society, 0})
end

local function addMoney(society, amount)
    if amount <= 0 then return end
    if mgmtAvailable() then
        local ok = pcall(function() exports['qb-management']:AddMoney(society, amount) end)
        if not ok then TriggerEvent('qb-management:server:addMoney', society, amount) end
    else
        ensureLocalAccount(society)
        MySQL.update('UPDATE hd_company_accounts SET balance = balance + ? WHERE society = ?', {amount, society})
    end
end

local function removeMoney(society, amount)
    if amount <= 0 then return true end
    if mgmtAvailable() then
        local ok = pcall(function() exports['qb-management']:RemoveMoney(society, amount) end)
        if not ok then TriggerEvent('qb-management:server:removeMoney', society, amount) end
        return true
    else
        ensureLocalAccount(society)
        local row = MySQL.single('SELECT balance FROM hd_company_accounts WHERE society = ?', {society})
        local bal = (row and row.balance) or 0
        if bal < amount then return false end
        MySQL.update('UPDATE hd_company_accounts SET balance = balance - ? WHERE society = ?', {amount, society})
        return true
    end
end

local function HasItem(src, item)
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return false end
    local it = Player.Functions.GetItemByName(item)
    return it ~= nil and it.amount and it.amount > 0
end

local function normalizePlate(plate)
    return trimPlate(plate)
end

local function grantMissionVehicleAccess(src, veh, netId, plate)
    if not veh or veh == 0 or not DoesEntityExist(veh) then
        return normalizePlate(plate), false
    end

    local cleanPlate = normalizePlate(plate or GetVehicleNumberPlateText(veh))
    callNative('SetVehicleDoorsLocked', veh, 1)
    callNative('SetVehicleDoorsLockedForAllPlayers', veh, false)
    callNative('SetVehicleNeedsToBeHotwired', veh, false)
    local ignoreLocksSet = pcall(function()
        Entity(veh).state:set('ignoreLocks', true, true)
    end)

    local keyGiven = false
    if cleanPlate ~= '' then
        if GetResourceState('qb-vehiclekeys') ~= 'missing' then
            keyGiven = pcall(function()
                exports['qb-vehiclekeys']:GiveKeys(src, cleanPlate)
            end)
            -- Force immediate local key cache update client-side.
            TriggerClientEvent('qb-vehiclekeys:client:AddKeys', src, cleanPlate)
        end

        -- Backwards compatibility path used by qb-vehicleshop and other scripts.
        TriggerClientEvent('vehiclekeys:client:SetOwner', src, cleanPlate)
    end

    if netId and netId ~= 0 then
        TriggerClientEvent('hd_pawnrobbery:client:UnlockVehicle', src, netId, cleanPlate)
        TriggerClientEvent('hd_pawnrobbery:client:GuaranteeVanKeys', src, netId, cleanPlate)
    end

    debugLog(('grantMissionVehicleAccess src=%s plate=%s netId=%s keyGiven=%s'):format(
        tostring(src),
        tostring(cleanPlate),
        tostring(netId or 0),
        tostring(keyGiven)
    ))
    if not ignoreLocksSet then
        debugLog(('grantMissionVehicleAccess failed to set ignoreLocks state src=%s netId=%s'):format(
            tostring(src), tostring(netId or 0)
        ))
    end

    return cleanPlate, keyGiven
end

QBCore.Functions.CreateCallback('hd_pawnrobbery:server:HasItem', function(src, cb, item)
    cb(HasItem(src, item))
end)

-- Load owner on resource start
CreateThread(function()
    local row = MySQL.single('SELECT owner_gang FROM hd_pawn_owners WHERE id = 1')
    OwnerGang = row and row.owner_gang or nil
    Wait(1000)
    TriggerClientEvent('hd_pawnrobbery:client:SetOwner', -1, OwnerGang)
end)

-- Helper: check purchase permission
local function canPurchase(ply)
    local gang = ply.PlayerData.gang and ply.PlayerData.gang.name or nil
    if not gang or gang == "" then return false, 'No gang' end

    -- Check gang leader from your custom gang system (hd_gangs_cartel_qb_fixed)
    local cid = ply.PlayerData.citizenid
    local gangMember = MySQL.query.await('SELECT rank FROM gc_gang_members WHERE identifier = ? LIMIT 1', { cid })

    -- If they're rank 1 (leader) in your gang system, allow purchase
    if gangMember and gangMember[1] and gangMember[1].rank == 1 then
        return true, gang
    end

    -- Fallback to QB-Core boss checks if BossOnlyPurchase is enabled
    if Config.BossOnlyPurchase and not (ply.PlayerData.gang.isboss or ply.PlayerData.gang.grade and ply.PlayerData.gang.grade.level and ply.PlayerData.gang.grade.level >= 4) then
        return false, 'Only gang leaders can purchase this property'
    end

    if Config.AllowedGangsToPurchase and next(Config.AllowedGangsToPurchase) ~= nil then
        local allowed = false
        for _, g in ipairs(Config.AllowedGangsToPurchase) do if g == gang then allowed = true break end end
        if not allowed then return false, 'Not allowed' end
    end
    return true, gang
end

RegisterNetEvent('hd_pawnrobbery:server:PurchasePawn', function()
    local src = source
    local ply = QBCore.Functions.GetPlayer(src); if not ply then return end
    if OwnerGang then
        TriggerClientEvent('QBCore:Notify', src, 'Already owned by '..OwnerGang, 'error')
        return
    end
    local ok, gangOrMsg = canPurchase(ply)
    if not ok then
        TriggerClientEvent('QBCore:Notify', src, gangOrMsg or Locale.not_boss, 'error')
        return
    end
    local price = Config.PurchasePrice or 50000000
    local paid = false
    if Config.PaymentSource == 'society' then
        -- remove from buyer gang's society
        local society = ply.PlayerData.gang.name
        if mgmtAvailable() then
            -- try remove; qb-management doesn't expose balance check, so we try then verify by comparing? Fallback: use local account logic.
            -- We'll implement a simple check via local store: if not available, assume allowed.
            local before = 0
            local okb, bal = pcall(function()
                return exports['qb-management']:GetAccount(society) -- some versions have this
            end)
            if okb and bal and bal.money and bal.money >= price then
                exports['qb-management']:RemoveMoney(society, price)
                paid = true
            else
                -- try blind remove; if it errors, we treat as insufficient
                local okr = pcall(function() exports['qb-management']:RemoveMoney(society, price) end)
                paid = okr
            end
        else
            ensureLocalAccount(society)
            local row = MySQL.single('SELECT balance FROM hd_company_accounts WHERE society = ?', {society})
            local bal = (row and row.balance) or 0
            if bal >= price then
                MySQL.update('UPDATE hd_company_accounts SET balance = balance - ? WHERE society = ?', {price, society})
                paid = true
            end
        end
    else -- player pays
        local cash = ply.Functions.GetMoney('cash')
        local bank = ply.Functions.GetMoney('bank')
        if cash >= price then
            ply.Functions.RemoveMoney('cash', price, 'pawn-purchase')
            paid = true
        elseif cash + bank >= price then
            local remain = price - cash
            if cash > 0 then ply.Functions.RemoveMoney('cash', cash, 'pawn-purchase') end
            ply.Functions.RemoveMoney('bank', remain, 'pawn-purchase')
            paid = true
        end
    end

    if not paid then
        TriggerClientEvent('QBCore:Notify', src, string.format(Locale.purchase_no_funds, price), 'error')
        return
    end

    OwnerGang = ply.PlayerData.gang.name
    MySQL.execute('INSERT INTO hd_pawn_owners (id, owner_gang, purchase_price, purchased_at) VALUES (1, ?, ?, NOW()) ON DUPLICATE KEY UPDATE owner_gang = VALUES(owner_gang), purchase_price = VALUES(purchase_price), purchased_at = VALUES(purchased_at)',
        {OwnerGang, price})
    TriggerClientEvent('QBCore:Notify', src, string.format(Locale.purchase_ok, price), 'success')
    TriggerClientEvent('hd_pawnrobbery:client:SetOwner', -1, OwnerGang)
end)

RegisterNetEvent('hd_pawnrobbery:server:BuyCrowbar', function()
    local src = source
    local ply = QBCore.Functions.GetPlayer(src); if not ply then return end

    local price = math.floor(tonumber(Config.CrowbarShopPrice) or 500)
    if price < 0 then price = 0 end
    local itemName = Config.CrowbarItem or 'weapon_crowbar'

    local paid = false
    local paidFrom = nil
    if ply.Functions.RemoveMoney('cash', price, 'pawn-crowbar-purchase') then
        paid = true
        paidFrom = 'cash'
    elseif ply.Functions.RemoveMoney('bank', price, 'pawn-crowbar-purchase') then
        paid = true
        paidFrom = 'bank'
    end

    if not paid then
        TriggerClientEvent('QBCore:Notify', src, ('Not enough money. You need $%s.'):format(price), 'error')
        debugLog(('BuyCrowbar failed insufficient funds src=%s price=%s'):format(tostring(src), tostring(price)))
        return
    end

    local added = ply.Functions.AddItem(itemName, 1)
    if not added then
        ply.Functions.AddMoney(paidFrom or 'cash', price, 'pawn-crowbar-refund')
        TriggerClientEvent('QBCore:Notify', src, 'Could not add crowbar to inventory. Purchase refunded.', 'error')
        debugLog(('BuyCrowbar failed inventory full src=%s item=%s price=%s (refunded)'):format(tostring(src), tostring(itemName), tostring(price)))
        return
    end

    TriggerClientEvent('inventory:client:ItemBox', src, QBCore.Shared.Items[itemName] or {label = itemName}, 'add')
    TriggerClientEvent('QBCore:Notify', src, ('Purchased %s for $%s'):format(itemName, price), 'success')
    debugLog(('BuyCrowbar success src=%s item=%s price=%s'):format(tostring(src), tostring(itemName), tostring(price)))
end)

RegisterNetEvent('hd_pawnrobbery:server:BuyStealthGloves', function()
    local src = source
    local ply = QBCore.Functions.GetPlayer(src); if not ply then return end

    local price = math.floor(tonumber(Config.StealthGlovesPrice) or 1500)
    if price < 0 then price = 0 end
    local itemName = tostring(Config.StealthGlovesItem or 'burglary_gloves')

    local paid = false
    local paidFrom = nil
    if ply.Functions.RemoveMoney('cash', price, 'pawn-gloves-purchase') then
        paid = true
        paidFrom = 'cash'
    elseif ply.Functions.RemoveMoney('bank', price, 'pawn-gloves-purchase') then
        paid = true
        paidFrom = 'bank'
    end

    if not paid then
        TriggerClientEvent('QBCore:Notify', src, ('Not enough money. You need $%s.'):format(price), 'error')
        debugLog(('BuyStealthGloves failed insufficient funds src=%s price=%s'):format(tostring(src), tostring(price)))
        return
    end

    local added = ply.Functions.AddItem(itemName, 1)
    if not added then
        ply.Functions.AddMoney(paidFrom or 'cash', price, 'pawn-gloves-refund')
        TriggerClientEvent('QBCore:Notify', src, 'Could not add gloves to inventory. Purchase refunded.', 'error')
        debugLog(('BuyStealthGloves failed inventory full src=%s item=%s price=%s (refunded)'):format(tostring(src), tostring(itemName), tostring(price)))
        return
    end

    TriggerClientEvent('inventory:client:ItemBox', src, QBCore.Shared.Items[itemName] or {label = itemName}, 'add')
    TriggerClientEvent('QBCore:Notify', src, ('Purchased %s for $%s'):format(itemName, price), 'success')
    debugLog(('BuyStealthGloves success src=%s item=%s price=%s'):format(tostring(src), tostring(itemName), tostring(price)))
end)

-- Start robbery: spawn van + route
RegisterNetEvent('hd_pawnrobbery:server:StartRobbery', function()
    local src = source
    local ply = QBCore.Functions.GetPlayer(src); if not ply then return end
    debugLog(('StartRobbery requested src=%s'):format(tostring(src)))

    if ActiveRobberies[src] then
        debugLog(('StartRobbery requested with existing mission; cleaning old mission for src=%s'):format(src))
        clearActiveRobbery(src, 'restart_old_session')
    end

    -- Crime Registration Integration
    -- Burglary
    local playerName = ply.PlayerData.charinfo.firstname .. " " .. ply.PlayerData.charinfo.lastname
    local playerCoords = GetEntityCoords(GetPlayerPed(src))
    local weaponInfo = "Crowbar"
    
    -- Get weapon information if player is holding a weapon
    local ped = GetPlayerPed(src)
    local currentWeapon = GetSelectedPedWeapon(ped)
    if currentWeapon ~= `WEAPON_UNARMED` then
        -- Convert weapon hash to readable name
        local weaponName = "Unknown Weapon"
        if currentWeapon == `WEAPON_PISTOL` then weaponName = "Pistol"
        elseif currentWeapon == `WEAPON_COMBATPISTOL` then weaponName = "Combat Pistol"
        elseif currentWeapon == `WEAPON_APPISTOL` then weaponName = "AP Pistol"
        elseif currentWeapon == `WEAPON_PISTOL50` then weaponName = "Pistol .50"
        elseif currentWeapon == `WEAPON_MICROSMG` then weaponName = "Micro SMG"
        elseif currentWeapon == `WEAPON_SMG` then weaponName = "SMG"
        elseif currentWeapon == `WEAPON_ASSAULTSMG` then weaponName = "Assault SMG"
        elseif currentWeapon == `WEAPON_ASSAULTRIFLE` then weaponName = "Assault Rifle"
        elseif currentWeapon == `WEAPON_CARBINERIFLE` then weaponName = "Carbine Rifle"
        elseif currentWeapon == `WEAPON_ADVANCEDRIFLE` then weaponName = "Advanced Rifle"
        elseif currentWeapon == `WEAPON_MG` then weaponName = "MG"
        elseif currentWeapon == `WEAPON_COMBATMG` then weaponName = "Combat MG"
        elseif currentWeapon == `WEAPON_PUMPSHOTGUN` then weaponName = "Pump Shotgun"
        elseif currentWeapon == `WEAPON_SAWNOFFSHOTGUN` then weaponName = "Sawed Off Shotgun"
        elseif currentWeapon == `WEAPON_ASSAULTSHOTGUN` then weaponName = "Assault Shotgun"
        elseif currentWeapon == `WEAPON_BULLPUPSHOTGUN` then weaponName = "Bullpup Shotgun"
        elseif currentWeapon == `WEAPON_STUNGUN` then weaponName = "Stun Gun"
        elseif currentWeapon == `WEAPON_SNIPERRIFLE` then weaponName = "Sniper Rifle"
        elseif currentWeapon == `WEAPON_HEAVYSNIPER` then weaponName = "Heavy Sniper"
        elseif currentWeapon == `WEAPON_REMOTESNIPER` then weaponName = "Remote Sniper"
        elseif currentWeapon == `WEAPON_GRENADELAUNCHER` then weaponName = "Grenade Launcher"
        elseif currentWeapon == `WEAPON_RPG` then weaponName = "RPG"
        elseif currentWeapon == `WEAPON_MINIGUN` then weaponName = "Minigun"
        else
            weaponName = "Weapon (Hash: " .. currentWeapon .. ")"
        end
        weaponInfo = weaponName
    end
    
    local stealthGlovesEquipped = tostring(Config.StealthGlovesItem or '') ~= '' and HasItem(src, Config.StealthGlovesItem)
    if Config.StealthGlovesEvidenceBypass == true and stealthGlovesEquipped then
        debugLog(('StartRobbery evidence bypassed by stealth gloves src=%s item=%s'):format(
            tostring(src),
            tostring(Config.StealthGlovesItem)
        ))
    else
        -- Register the crime with evidence system
        TriggerEvent("hh-crime:server:processCrime", "HH_pawnrobbery:server:StartRobbery", playerCoords, weaponInfo, playerName)
    end

    -- Check if player is near pawn shop
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 or not DoesEntityExist(ped) then
        TriggerClientEvent('QBCore:Notify', src, 'Could not verify your location.', 'error')
        return
    end
    local playerCoords = GetEntityCoords(ped)
    local shopDist = nil
    if Config.UseTablet and Config.PawnShop.tablet then
        shopDist = #(playerCoords - Config.PawnShop.tablet)
    end
    if Config.PawnShop.doors then
        for _, door in ipairs(Config.PawnShop.doors) do
            local d = #(playerCoords - door)
            if not shopDist or d < shopDist then shopDist = d end
        end
    end
    if shopDist and shopDist > (Config.PawnShop.interactDist or 2.0) then
        TriggerClientEvent('QBCore:Notify', src, 'You must be near the pawn shop to start a robbery.', 'error')
        return
    end

    -- pick route
    local total = #Config.Houses
    local count = math.min(Config.RouteLength or 5, total)
    local pool = {}
    for i=1,total do pool[i]=i end
    math.randomseed(GetGameTimer() + src)
    local route = {}
    for i=1,count do
        local idx = math.random(1, #pool)
        table.insert(route, pool[idx])
        table.remove(pool, idx)
    end

    -- spawn van (single configured model only)
    local sp = Config.SpawnPoint and Config.SpawnPoint.coords or vec3(0.0,0.0,0.0)
    local heading = Config.SpawnPoint and Config.SpawnPoint.heading or 0.0
    local configuredModel = (Config.VanModel and tostring(Config.VanModel) or 'gburrito')
    local modelHash = GetHashKey(configuredModel)

    local isInCdimage = true
    local isVehicleModel = true

    if type(IsModelInCdimage) == 'function' then
        local ok, result = pcall(IsModelInCdimage, modelHash)
        if ok then
            isInCdimage = (result == true)
        else
            debugLog(('IsModelInCdimage call failed for model=%s hash=%s error=%s'):format(
                tostring(configuredModel), tostring(modelHash), tostring(result)
            ))
        end
    else
        debugLog('IsModelInCdimage native unavailable; skipping model cdimage validation.')
    end

    if type(IsModelAVehicle) == 'function' then
        local ok, result = pcall(IsModelAVehicle, modelHash)
        if ok then
            isVehicleModel = (result == true)
        else
            debugLog(('IsModelAVehicle call failed for model=%s hash=%s error=%s'):format(
                tostring(configuredModel), tostring(modelHash), tostring(result)
            ))
        end
    else
        debugLog('IsModelAVehicle native unavailable; skipping vehicle model validation.')
    end
    debugLog(('Van model check src=%s model=%s hash=%s inCdimage=%s isVehicle=%s'):format(
        tostring(src), tostring(configuredModel), tostring(modelHash), tostring(isInCdimage), tostring(isVehicleModel)
    ))

    local modelLoaded = false
    if isInCdimage and isVehicleModel then
        if type(RequestModel) == 'function' and type(HasModelLoaded) == 'function' then
            RequestModel(modelHash)
            local timeoutAt = GetGameTimer() + 5000
            while not HasModelLoaded(modelHash) and GetGameTimer() < timeoutAt do
                Wait(0)
            end
            modelLoaded = HasModelLoaded(modelHash)
        else
            -- Some server builds don't expose these natives; allow spawn attempts anyway.
            modelLoaded = true
            debugLog('RequestModel/HasModelLoaded natives unavailable; proceeding with direct spawn attempts.')
        end
    end
    debugLog(('Van model load result src=%s model=%s loaded=%s'):format(
        tostring(src), tostring(configuredModel), tostring(modelLoaded)
    ))

    local function attemptSpawn(methodName, coords, headingValue)
        local candidate = 0
        local okCall = false

        if methodName == 'CreateVehicleServerSetter' and CreateVehicleServerSetter then
            okCall = pcall(function()
                candidate = CreateVehicleServerSetter(modelHash, 'automobile', coords.x, coords.y, coords.z, headingValue)
            end)
        elseif methodName == 'CreateVehicle' then
            okCall = pcall(function()
                candidate = CreateVehicle(modelHash, coords.x, coords.y, coords.z, headingValue, true, true)
            end)
        end

        local exists = candidate and candidate ~= 0 and DoesEntityExist(candidate)
        debugLog(('Spawn attempt src=%s method=%s model=%s hash=%s coords=(%.2f, %.2f, %.2f) pcall=%s exists=%s entity=%s'):format(
            tostring(src), tostring(methodName), tostring(configuredModel), tostring(modelHash),
            coords.x, coords.y, coords.z, tostring(okCall), tostring(exists), tostring(candidate or 0)
        ))
        return candidate, exists
    end

    local veh = 0
    local spawnSuccess = false
    local spawnMethod = 'none'
    if modelLoaded then
        veh, spawnSuccess = attemptSpawn('CreateVehicleServerSetter', sp, heading)
        spawnMethod = 'CreateVehicleServerSetter'
        if not spawnSuccess then
            veh, spawnSuccess = attemptSpawn('CreateVehicle', sp, heading)
            spawnMethod = 'CreateVehicle'
        end
    else
        debugLog(('Skipping spawn attempts because model failed to load src=%s model=%s'):format(tostring(src), tostring(configuredModel)))
    end

    if modelLoaded and type(SetModelAsNoLongerNeeded) == 'function' then
        SetModelAsNoLongerNeeded(modelHash)
    end

    -- Continue even if vehicle doesn't spawn - mission should work without vehicle
    local netId = 0
    local plate = ''
    if spawnSuccess and DoesEntityExist(veh) then
        netId = NetworkGetNetworkIdFromEntity(veh)
        plate = ('PAWN%s'):format(math.random(10,99))
        plate = normalizePlate(plate)
        callNative('SetVehicleNumberPlateText', veh, plate)
        local fuelOk = callNative('SetVehicleFuelLevel', veh, 100.0)
        if not fuelOk then
            -- Fallback to client fuel set when server-native is unavailable.
            TriggerClientEvent('hd_pawnrobbery:client:SetMissionVehicleFuel', src, netId, 100.0)
        end
        callNative('SetEntityAsMissionEntity', veh, true, true)

        plate = grantMissionVehicleAccess(src, veh, netId, plate)
        debugLog(('Spawn success src=%s netId=%s plate=%s model=%s method=%s'):format(
            tostring(src), tostring(netId), tostring(plate), tostring(configuredModel), tostring(spawnMethod)
        ))

        -- Notify player about keys (whether vehiclekeys worked or not)
        TriggerClientEvent('QBCore:Notify', src, ('Keys received for vehicle %s'):format(plate), 'success')
        TriggerClientEvent('QBCore:Notify', src, 'You received keys for the service vehicle', 'success')
    else
        -- No vehicle spawned - mission will proceed without it
        if veh and veh ~= 0 and DoesEntityExist(veh) then
            DeleteEntity(veh)
        end
        debugLog(('Spawn failed src=%s model=%s primary=(%.2f, %.2f, %.2f)'):format(
            tostring(src), tostring(configuredModel), sp.x, sp.y, sp.z
        ))
        TriggerClientEvent('QBCore:Notify', src, 'No service vehicle available. You\'ll need to collect loot manually.', 'warning')
    end

    -- take deposit (optional)
    local deposit = Config.VanDeposit or 0
    if deposit > 0 then
        if ply.Functions.RemoveMoney('bank', deposit, 'pawn-van-deposit') then
            -- ok
        elseif ply.Functions.RemoveMoney('cash', deposit, 'pawn-van-deposit') then
            -- ok
        else
            -- can't pay, delete car
            DeleteEntity(veh)
            TriggerClientEvent('QBCore:Notify', src, 'Not enough money for deposit', 'error')
            return
        end
    end

    -- send to client
    local robberyDuration = Config.RobberyDurationMs or 1200000
    local speedBonus = getRobberySpeedBonusPct(src)
    if speedBonus > 0 then
        robberyDuration = math.floor(robberyDuration * (1 - (speedBonus / 100)))
        if robberyDuration < 60000 then
            robberyDuration = 60000
        end
    end
    local expiresAt = GetGameTimer() + robberyDuration
    TriggerClientEvent('hd_pawnrobbery:client:SetRoute', src, route, netId, robberyDuration, plate)
    ActiveRobberies[src] = {
        netId = netId or 0,
        plate = plate,
        expiresAt = expiresAt,
        routeLength = count,
        startedAt = GetGameTimer(),
        housesDone = 0,
        soldDuringRoute = false,
        trackedLoot = {}
    }
    debugLog(('Started robbery src=%s netId=%s durationMs=%s routeLen=%s'):format(
        tostring(src),
        tostring(netId or 0),
        tostring(robberyDuration),
        tostring(count)
    ))
end)

RegisterNetEvent('hd_pawnrobbery:server:HouseAlarm', function(coords)
    local src = source
    local playerName = GetPlayerName(src) or ('ID ' .. tostring(src))
    local playerCoords = coords
    if type(playerCoords) ~= 'table' or playerCoords.x == nil then
        local ped = GetPlayerPed(src)
        if ped and ped > 0 then
            local c = GetEntityCoords(ped)
            playerCoords = { x = c.x, y = c.y, z = c.z }
        else
            playerCoords = { x = 0.0, y = 0.0, z = 0.0 }
        end
    end

    TriggerEvent("hh-crime:server:processCrime", "HH_pawnrobbery:house_alarm", playerCoords, "House Alarm", playerName)
end)

-- Return van (delete + refund deposit)
RegisterNetEvent('hd_pawnrobbery:server:ReturnVan', function(netId)
    local src = source
    local ply = QBCore.Functions.GetPlayer(src); if not ply then return end
    local active = ActiveRobberies[src]
    local targetNetId = netId or (active and active.netId) or 0
    local targetPlate = active and active.plate or nil
    local deleted, deletedCount = cleanupMissionVehicle(targetNetId, targetPlate)
    if active then
        active.netId = 0
        active.plate = nil
    end
    debugLog(('ReturnVan src=%s netId=%s plate=%s deleted=%s deletedCount=%s'):format(
        tostring(src), tostring(targetNetId), tostring(targetPlate or ''), tostring(deleted), tostring(deletedCount or 0)
    ))
    if Config.VanDeposit and Config.VanDeposit > 0 then
        ply.Functions.AddMoney('bank', Config.VanDeposit, 'pawn-van-deposit-refund')
        TriggerClientEvent('QBCore:Notify', src, string.format(Locale.van_deposit_refund, Config.VanDeposit), 'success')
    else
        TriggerClientEvent('QBCore:Notify', src, Locale.van_returned, 'success')
    end
end)

-- Finish one house: give loot & advance route
RegisterNetEvent('hd_pawnrobbery:server:FinishHouse', function(houseIndex, routeIndex)
    local src = source
    local ply = QBCore.Functions.GetPlayer(src); if not ply then return end
    local state = ActiveRobberies[src]
    if not state then
        debugLog(('FinishHouse ignored - no active robbery src=%s'):format(tostring(src)))
        return
    end

    local now = GetGameTimer()
    if state.expiresAt and now >= state.expiresAt then
        debugLog(('FinishHouse rejected due to expired timer src=%s now=%s expiresAt=%s'):format(
            tostring(src), tostring(now), tostring(state.expiresAt)
        ))
        clearActiveRobbery(src, 'finishhouse_after_expire', 'Robbery timer ran out. Mission ended and vehicle cleaned up.', 'error', true)
        return
    end

    -- give loot
    for _, entry in ipairs(Config.LootTable) do
        -- 50% chance each entry to drop; adjust as desired
        if math.random(1, 100) <= 50 then
            local amt = math.random(entry.min or 1, entry.max or 1)
            local added = ply.Functions.AddItem(entry.item, amt)
            if added then
                adjustTrackedLoot(state, entry.item, amt)
                TriggerClientEvent('inventory:client:ItemBox', src, QBCore.Shared.Items[entry.item] or {label = entry.item}, 'add')
            else
                debugLog(('FinishHouse loot add failed src=%s item=%s amt=%s'):format(
                    tostring(src), tostring(entry.item), tostring(amt)
                ))
            end
        end
    end

    local completedStep = tonumber(routeIndex) or ((state.housesDone or 0) + 1)
    if completedStep > (state.housesDone or 0) then
        state.housesDone = completedStep
    end
    debugLog(('FinishHouse success src=%s routeIndex=%s housesDone=%s trackedLootTotal=%s'):format(
        tostring(src),
        tostring(routeIndex or 0),
        tostring(state.housesDone or 0),
        tostring(getTrackedLootTotal(state))
    ))

    TriggerEvent('blackmarket:server:RewardActivity', src, 'pawn_house')

    -- advance
    TriggerClientEvent('hd_pawnrobbery:client:FinishHouse', src, (routeIndex or 1) + 1)
end)

local function canSellCurrentRouteLoot(src, state)
    if not state then return true end
    local needed = state.routeLength or (Config.RouteLength or 5)
    local done = state.housesDone or 0
    if done < needed then
        TriggerClientEvent('QBCore:Notify', src, ('Complete all %d houses before selling route loot.'):format(needed), 'error')
        debugLog(('Sell blocked src=%s housesDone=%s needed=%s'):format(tostring(src), tostring(done), tostring(needed)))
        return false
    end
    return true
end

local function finalizeRouteIfSoldOut(src, state)
    if not state then return end
    local needed = state.routeLength or (Config.RouteLength or 5)
    local done = state.housesDone or 0
    local outstanding = getTrackedLootTotal(state)
    debugLog(('Sell check src=%s housesDone=%s needed=%s outstandingLoot=%s soldDuringRoute=%s'):format(
        tostring(src), tostring(done), tostring(needed), tostring(outstanding), tostring(state.soldDuringRoute == true)
    ))
    if done >= needed and state.soldDuringRoute and outstanding <= 0 then
        clearActiveRobbery(src, 'route_sold_complete', 'Route completed and sold in time. Job counted.', 'success', false)
    end
end

local function isPremiumSeller(src, ply)
    if not OwnerGang then return false end
    local Player = ply or QBCore.Functions.GetPlayer(src)
    if not Player then return false end
    local gang = Player.PlayerData and Player.PlayerData.gang and Player.PlayerData.gang.name or nil
    return gang ~= nil and gang == OwnerGang
end

local function getSellableItemsForPlayer(ply)
    local sellables = {}
    local inv = ply.PlayerData.items or {}
    for _, item in pairs(inv) do
        if item and item.name and item.amount and item.amount > 0 and Config.PawnPrices[item.name] then
            local range = Config.PawnPrices[item.name]
            local estUnit = math.floor(((tonumber(range.min) or 0) + (tonumber(range.max) or 0)) / 2)
            table.insert(sellables, {
                item = item.name,
                label = (QBCore.Shared.Items[item.name] and QBCore.Shared.Items[item.name].label) or item.name,
                amount = math.floor(tonumber(item.amount) or 0),
                estUnit = estUnit
            })
        end
    end

    table.sort(sellables, function(a, b)
        return tostring(a.label) < tostring(b.label)
    end)

    return sellables
end

local function getTotalItemAmount(ply, itemName)
    local total = 0
    local inv = ply.PlayerData.items or {}
    for _, item in pairs(inv) do
        if item and item.name == itemName and item.amount and item.amount > 0 then
            total = total + math.floor(tonumber(item.amount) or 0)
        end
    end
    return total
end

local function sellSingleItem(src, ply, itemName, amount, premium, state)
    local amountNum = math.floor(tonumber(amount) or 0)
    if amountNum <= 0 then
        TriggerClientEvent('QBCore:Notify', src, 'Invalid quantity.', 'error')
        return false
    end

    local pr = Config.PawnPrices[itemName]
    if not pr then
        TriggerClientEvent('QBCore:Notify', src, 'This item cannot be sold here.', 'error')
        return false
    end

    local owned = getTotalItemAmount(ply, itemName)
    if owned < amountNum then
        TriggerClientEvent('QBCore:Notify', src, 'You do not have enough of that item.', 'error')
        return false
    end

    local base = math.random(pr.min, pr.max)
    local isCustomJewelry = (
        itemName == 'hh_jewel_necklace' or
        itemName == 'hh_jewel_watch' or
        itemName == 'hh_jewel_bracelet' or
        itemName == 'hh_jewel_ring'
    )

    local unit = base
    local companyCut = 0
    if premium then
        unit = isCustomJewelry and base or math.floor(base * (Config.PremiumMultiplier or 1.5))
        local markup = (unit - base) * amountNum
        companyCut = math.floor(markup * (Config.CompanyShare or 0.75))
    end

    local payout = unit * amountNum
    local removed = ply.Functions.RemoveItem(itemName, amountNum)
    if not removed then
        TriggerClientEvent('QBCore:Notify', src, 'Failed to remove item from inventory.', 'error')
        return false
    end

    ply.Functions.AddMoney('cash', payout, premium and 'pawn-premium-sell-single' or 'pawn-sell-basic-single')
    if premium and companyCut > 0 then
        addMoney(Config.SocietyName or 'pawnshop', companyCut)
    end

    if state then
        adjustTrackedLoot(state, itemName, -amountNum)
        state.soldDuringRoute = true
        finalizeRouteIfSoldOut(src, state)
    end

    TriggerClientEvent('inventory:client:ItemBox', src, QBCore.Shared.Items[itemName] or {label = itemName}, 'remove', amountNum)
    TriggerClientEvent('QBCore:Notify', src, ('Sold x%s %s for $%s'):format(amountNum, itemName, payout), 'success')
    return true
end

-- Premium selling: scan inventory, pay premium, add markup share to society
RegisterNetEvent('hd_pawnrobbery:server:PremiumSell', function()
    local src = source
    local ply = QBCore.Functions.GetPlayer(src); if not ply then return end
    local state = ActiveRobberies[src]
    debugLog(('PremiumSell requested src=%s active=%s'):format(tostring(src), tostring(state ~= nil)))
    if not canSellCurrentRouteLoot(src, state) then return end

    local inv = ply.PlayerData.items or {}
    local totalPaid = 0
    local totalCompany = 0
    local soldAny = false

    for slot, item in pairs(inv) do
        if item and item.name and item.amount and item.amount > 0 then
            if Config.PawnPrices[item.name] then
            local priceRange = Config.PawnPrices[item.name]
            local base = math.random(priceRange.min, priceRange.max)
            local isCustomJewelry = (
                item.name == 'hh_jewel_necklace' or
                item.name == 'hh_jewel_watch' or
                item.name == 'hh_jewel_bracelet' or
                item.name == 'hh_jewel_ring'
            )
            local premium = isCustomJewelry and base or math.floor(base * (Config.PremiumMultiplier or 1.5))
            local payout = premium * item.amount
            local markup = (premium - base) * item.amount
            local companyCut = math.floor(markup * (Config.CompanyShare or 0.75))

            if ply.Functions.RemoveItem(item.name, item.amount, slot) then
                soldAny = true
                ply.Functions.AddMoney('cash', payout, 'pawn-premium-sell')
                totalPaid = totalPaid + payout
                totalCompany = totalCompany + companyCut
                if state then
                    adjustTrackedLoot(state, item.name, -item.amount)
                end
                TriggerClientEvent('QBCore:Notify', src, string.format(Locale.sold_premium, item.amount, item.name, payout), 'success')
            end
            end
        end
    end

    if not soldAny then
        TriggerClientEvent('QBCore:Notify', src, Locale.nothing_to_sell, 'error')
        return
    end

    if totalCompany > 0 then
        addMoney(Config.SocietyName or 'pawnshop', totalCompany)
    end

    if state and soldAny then
        state.soldDuringRoute = true
        finalizeRouteIfSoldOut(src, state)
    end
end)

QBCore.Functions.CreateCallback('hd_pawnrobbery:server:GetSellableItems', function(src, cb)
    local ply = QBCore.Functions.GetPlayer(src)
    if not ply then
        cb({ items = {}, premium = false })
        return
    end

    local items = getSellableItemsForPlayer(ply)
    local premium = isPremiumSeller(src, ply)
    cb({
        items = items,
        premium = premium
    })
end)

RegisterNetEvent('hd_pawnrobbery:server:SellSpecificItem', function(itemName, amount)
    local src = source
    local ply = QBCore.Functions.GetPlayer(src)
    if not ply then return end

    local state = ActiveRobberies[src]
    if not canSellCurrentRouteLoot(src, state) then return end

    local premium = isPremiumSeller(src, ply)
    local ok = sellSingleItem(src, ply, tostring(itemName or ''), amount, premium, state)
    if ok then
        TriggerClientEvent('hd_pawnrobbery:client:RefreshSellMenu', src)
    end
end)

-- Admin utilities
QBCore.Commands.Add('pawnowner', 'Show pawn owner', {}, false, function(src, args)
    if OwnerGang then
        TriggerClientEvent('QBCore:Notify', src, string.format(Locale.owner_gang, OwnerGang), 'primary')
    else
        TriggerClientEvent('QBCore:Notify', src, 'Not owned', 'primary')
    end
end, 'admin')

QBCore.Commands.Add('pawnreset', 'Reset pawn ownership', {}, false, function(src, args)
    OwnerGang = nil
    MySQL.execute('DELETE FROM hd_pawn_owners WHERE id = 1')
    TriggerClientEvent('hd_pawnrobbery:client:SetOwner', -1, OwnerGang)
    TriggerClientEvent('QBCore:Notify', src, 'Pawn ownership reset.', 'success')
end, 'admin')


-- Vehicle robbery completion
RegisterNetEvent('hd_pawnrobbery:server:FinishVehicleRobbery', function()
    local src = source
    local ply = QBCore.Functions.GetPlayer(src); if not ply then return end

    -- Give loot from vehicle robbery (potentially different loot table)
    for _, entry in ipairs(Config.LootTable) do
        -- Lower chance for vehicles vs houses
        if math.random(1, 100) <= 30 then
            local amt = math.max(1, math.random(entry.min or 1, entry.max or 1) - 1) -- Slightly less loot
            ply.Functions.AddItem(entry.item, amt)
            TriggerClientEvent('inventory:client:ItemBox', src, QBCore.Shared.Items[entry.item] or {label = entry.item}, 'add')
        end
    end

    TriggerClientEvent('QBCore:Notify', src, 'Successfully robbed the vehicle!', 'success')
end)

-- Public sell: base price only, no premium, open to anyone
RegisterNetEvent('hd_pawnrobbery:server:SellToShop', function()
    local src = source
    local ply = QBCore.Functions.GetPlayer(src); if not ply then return end
    local state = ActiveRobberies[src]
    debugLog(('SellToShop requested src=%s active=%s'):format(tostring(src), tostring(state ~= nil)))
    if not canSellCurrentRouteLoot(src, state) then return end
    local inv = ply.PlayerData.items or {}
    local total = 0
    local sold = false
    for slot, item in pairs(inv) do
        if item and item.name and item.amount and item.amount > 0 then
            if Config.PawnPrices[item.name] then
            local pr = Config.PawnPrices[item.name]
            local unit = math.random(pr.min, pr.max)
            local payout = unit * item.amount
            if ply.Functions.RemoveItem(item.name, item.amount, slot) then
                ply.Functions.AddMoney('cash', payout, 'pawn-sell-basic')
                total = total + payout
                sold = true
                if state then
                    adjustTrackedLoot(state, item.name, -item.amount)
                end
            end
            end
        end
    end
    if not sold then
        TriggerClientEvent('QBCore:Notify', src, Locale.nothing_to_sell, 'error')
    else
        TriggerClientEvent('QBCore:Notify', src, ('Sold items for $%s'):format(total), 'success')
        if state then
            state.soldDuringRoute = true
            finalizeRouteIfSoldOut(src, state)
        end
    end
end)


RegisterNetEvent('hd_pawnrobbery:server:CancelRobbery', function(netId)
    local src = source
    local ply = QBCore.Functions.GetPlayer(src); if not ply then return end
    local active = ActiveRobberies[src]
    if not active then
        local deleted, deletedCount = cleanupMissionVehicle(netId, nil)
        local orphanDeleted = cleanupOrphanedPawnRouteVehiclesForPlayer(src)
        if orphanDeleted > 0 then
            deleted = true
            deletedCount = (deletedCount or 0) + orphanDeleted
        end
        TriggerClientEvent('hd_pawnrobbery:client:ForceDeleteVehicle', -1, netId or 0, '')
        debugLog(('CancelRobbery with no active state src=%s netId=%s deleted=%s deletedCount=%s'):format(
            tostring(src), tostring(netId or 0), tostring(deleted), tostring(deletedCount or 0)
        ))
        TriggerClientEvent('hd_pawnrobbery:client:CancelRobbery', src)
        TriggerClientEvent('QBCore:Notify', src, 'Robbery cancelled.', 'error')
        return
    end
    if active and netId and netId ~= 0 then
        active.netId = netId
    end
    clearActiveRobbery(src, 'manual_cancel', 'Robbery cancelled.', 'error', false)
end)

RegisterNetEvent('hd_pawnrobbery:server:ExpireRobbery', function()
    local src = source
    local state = ActiveRobberies[src]
    if not state then
        debugLog(('ExpireRobbery called with no active state src=%s'):format(tostring(src)))
        return
    end

    local now = GetGameTimer()
    if now < ((state.expiresAt or 0) - 250) then
        debugLog(('ExpireRobbery ignored early request src=%s now=%s expiresAt=%s'):format(
            tostring(src), tostring(now), tostring(state.expiresAt)
        ))
        return
    end

    clearActiveRobbery(src, 'client_expire_event', 'Robbery failed: timer expired. Route loot has been removed.', 'error', true)
end)

CreateThread(function()
    while true do
        Wait(1000)
        local now = GetGameTimer()
        for src, state in pairs(ActiveRobberies) do
            local player = QBCore.Functions.GetPlayer(src)
            if not player then
                clearActiveRobbery(src, 'player_missing')
            elseif state.expiresAt and now >= state.expiresAt then
                clearActiveRobbery(src, 'timer_expired', 'Robbery failed: timer expired. Route loot has been removed.', 'error', true)
            end
        end
    end
end)

AddEventHandler('playerDropped', function()
    local src = source
    if ActiveRobberies[src] then
        clearActiveRobbery(src, 'player_dropped')
    end
end)
