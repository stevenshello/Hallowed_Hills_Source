local QBCore = exports['qb-core']:GetCoreObject()
local MySQL = exports.oxmysql

local function MySQLSingle(query, params)
    local rows = MySQL:executeSync(query, params)
    return rows and type(rows) == "table" and rows[1] or nil
end


-- In-memory owner cache (avoids MySQL-in-callback issues)
local BusinessOwners = { pharmacy_store = nil, chemicals_store = nil }

local function RefreshOwnerCache()
    local rows = MySQL:executeSync('SELECT business_id, owner_citizenid FROM hh_player_businesses WHERE business_id IN (\'pharmacy_store\', \'chemicals_store\')', {})
    if rows then
        for _, row in ipairs(rows) do
            local bid = tostring(row.business_id or "")
            local cid = row.owner_citizenid
            BusinessOwners[bid] = (cid and tostring(cid) ~= "" and tostring(cid) ~= "NULL") and tostring(cid) or nil
        end
        print("^2[HH Chemical Robbery] Owner cache: pharmacy=" .. tostring(BusinessOwners.pharmacy_store) .. " chemicals=" .. tostring(BusinessOwners.chemicals_store) .. "^7")
    else
        print("^2[HH Chemical Robbery] Owner cache failed: MySQL:executeSync returned nil^7")
    end
end

print("^2[HH Chemical Robbery] Server file loaded (oxmysql v3)^7")
print("^2[HH Chemical Robbery] Server file loaded (oxmysql v3)^7")

-- Check if MySQL is working, if not use file-based fallback
local useDatabase = false
if MySQL and type(MySQL) == "table" and type(MySQL.execute) == "function" then
    print("^2[HH Chemical Robbery] MySQL export type: " .. type(MySQL) .. "^7")
    
    -- Force DB usage since the async test fails silently on boot
    useDatabase = true
    if useDatabase then
        print("^2[HH Chemical Robbery] Database connection working, using MySQL^7")
        RefreshOwnerCache()
        
        -- Startup initialization for player owned businesses
        CreateThread(function()
            Wait(3000) -- wait for database to be fully ready
            print("^2[HH Chemical Robbery] Initializing player business database records...^7")
            local busSuccess, busError = pcall(function()
                -- Insert default rows if they do not exist
                MySQL:execute([[
                    INSERT INTO hh_player_businesses (business_id, owner_citizenid, balance, stock_json, created_at, updated_at)
                    VALUES 
                        ('pharmacy_store', NULL, 0, '[]', NOW(), NOW()),
                        ('chemicals_store', NULL, 0, '[]', NOW(), NOW())
                    ON DUPLICATE KEY UPDATE business_id = business_id
                ]])
                
                -- Print columns to check exact spelling
                local cols = MySQL:query('DESCRIBE hh_player_businesses')
                if cols then
                    for _, col in ipairs(cols) do
                        print("^2[HH Chemical Robbery] Column: " .. tostring(col.Field or col.field) .. " (" .. tostring(col.Type or col.type) .. ")^7")
                    end
                end
                
                -- Self-healing recovery: if player paid but table rows were missing,
                -- restore ownership based on player jobs (grade 4 = owner)
                local players = MySQL:query('SELECT citizenid, job FROM players')
                if players then
                    for _, p in ipairs(players) do
                        local job = json.decode(p.job or "{}")
                        if job and job.name == "pharmacist" and job.grade and tonumber(job.grade.level) == 4 then
                            print("^2[HH Chemical Robbery] Recovering owner for pharmacy_store: " .. tostring(p.citizenid) .. "^7")
                            MySQL:execute("UPDATE hh_player_businesses SET owner_citizenid = ? WHERE business_id = 'pharmacy_store'", { p.citizenid })
                        elseif job and job.name == "chemicals_assistant" and job.grade and tonumber(job.grade.level) == 4 then
                            print("^2[HH Chemical Robbery] Recovering owner for chemicals_store: " .. tostring(p.citizenid) .. "^7")
                            MySQL:execute("UPDATE hh_player_businesses SET owner_citizenid = ? WHERE business_id = 'chemicals_store'", { p.citizenid })
                        end
                    end
                end
            end)
            if busSuccess then
                print("^2[HH Chemical Robbery] Successfully initialized hh_player_businesses records^7")
                RefreshOwnerCache()
            else
                print("^2[HH Chemical Robbery] ERROR: Failed to initialize hh_player_businesses: " .. tostring(busError) .. "^7")
            end
        end)
    else
        print("^2[HH Chemical Robbery] Database connection failed, using file-based fallback^7")
    end
else
    print("^2[HH Chemical Robbery] MySQL export not available, using file-based fallback^7")
end

-- File-based fallback data
local stockData = {
    pharmacy_store = 0,
    chemicals_store = 0
}

-- File-based order data for reimbursement system
local orderData = {}

local function getOnDutyLeoCount()
    local count = 0
    local players = QBCore.Functions.GetQBPlayers()
    for _, player in pairs(players) do
        local job = player and player.PlayerData and player.PlayerData.job or nil
        if job and job.type == 'leo' and job.onduty == true then
            count = count + 1
        end
    end
    return count
end


local function getProductsForLocationType(locationType)
    local products = {}
    local catalog = Config.ProductCatalog and Config.ProductCatalog[locationType]
    if type(catalog) == "table" then
        for _, item in ipairs(catalog) do
            if type(item) == "table" and item.name and item.label then
                products[#products + 1] = { item = item.name, label = item.label }
            end
        end
    end
    return products
end

local function getLocationTypeFromRobberyId(locationId)
    if locationId == "pharmacy_store" then return "pharmacy" end
    if locationId == "chemicals_store" then return "chemicals" end
    return nil
end

local function getProductLabel(itemName)
    local key = tostring(itemName or "")
    if Config.ProductCatalog then
        for _, catalog in pairs(Config.ProductCatalog) do
            if type(catalog) == "table" then
                for _, item in ipairs(catalog) do
                    if type(item) == "table" and item.name == key then
                        return item.label or key
                    end
                end
            end
        end
    end
    return key ~= "" and key or "Supplies"
end

local function isProductAllowedAtLocation(locationType, itemName)
    local key = tostring(itemName or "")
    for _, product in ipairs(getProductsForLocationType(locationType)) do
        if product.item == key then
            return true, product.label
        end
    end
    return false, nil
end

-- File-based persistence functions
local function SaveStockData()
    if not useDatabase then
        -- Try to save to the resource directory using GetResourcePath
        local resourcePath = GetResourcePath(GetCurrentResourceName())
        local filePaths = {
            resourcePath .. "/stock_data.json",
            "./stock_data.json",
            "stock_data.json",
            GetCurrentResourceName() .. "_stock_data.json"
        }
        
        for _, filePath in ipairs(filePaths) do
            local file = io.open(filePath, "w")
            if file then
                file:write(json.encode({stockData = stockData, orderData = orderData}))
                file:close()
                print("^2[HH Chemical Robbery] Stock and order data saved to file: " .. filePath .. "^7")
                return
            end
        end
        
        print("^2[HH Chemical Robbery] ERROR: Failed to save stock and order data to any file^7")
    end
end

local function LoadStockData()
    -- Try to load from multiple file paths
    local resourcePath = GetResourcePath(GetCurrentResourceName())
    local filePaths = {
        resourcePath .. "/stock_data.json",
        "./stock_data.json",
        "stock_data.json",
        GetCurrentResourceName() .. "_stock_data.json"
    }
    
    for _, filePath in ipairs(filePaths) do
        local file = io.open(filePath, "r")
        if file then
            local content = file:read("*all")
            file:close()
            local loadedData = json.decode(content)
            if loadedData then
                if loadedData.stockData then
                    stockData = loadedData.stockData
                    print("^2[HH Chemical Robbery] Stock data loaded from file: " .. filePath .. "^7")
                end
                if loadedData.orderData then
                    orderData = loadedData.orderData
                    print("^2[HH Chemical Robbery] Order data loaded from file: " .. filePath .. "^7")
                end
                return
            end
        end
    end
    
    print("^2[HH Chemical Robbery] No saved stock data found, using defaults^7")
end

-- ==============================
-- Resource Start
-- ==============================
AddEventHandler('onResourceStart', function(resource)
    if resource == GetCurrentResourceName() then
        print("^2[HH Chemical Robbery] Resource started successfully^7")
        print("^3[HH Chemical Robbery] Make sure stock_tables.sql is imported^7")
        
        -- Load saved stock data if using file-based fallback
        if not useDatabase then
            LoadStockData()
        end
    end
end)

-- ==============================
-- State
-- ==============================
local robberyCooldowns = {}

-- ==============================
-- Utility
-- ==============================
local function IsRobberyOnCooldown(locationId)
    local expiry = robberyCooldowns[locationId]
    if not expiry then return false, 0 end

    local remaining = expiry - os.time()
    if remaining <= 0 then
        robberyCooldowns[locationId] = nil
        return false, 0
    end

    return true, remaining
end

-- ==============================
-- Database Functions
-- ==============================
local function GetStockAmount(locationId)
    print("^2[HH Chemical Robbery] Querying stock for " .. locationId .. "^7")
    
    -- Use file-based fallback if database is not working
    if not useDatabase then
        print("^2[HH Chemical Robbery] Using file-based fallback for stock check^7")
        local stock = stockData[locationId] or 0
        print("^2[HH Chemical Robbery] File-based stock for " .. locationId .. ": " .. stock .. "^7")
        return stock
    end
    
    -- Database operations (only if database is working)
    local stockTableCheck = MySQLSingle('SHOW TABLES LIKE ?', { 'hd_chemical_stock' })
    local robberiesTableCheck = MySQLSingle('SHOW TABLES LIKE ?', { 'hd_chemical_robberies' })
    local ordersTableCheck = MySQLSingle('SHOW TABLES LIKE ?', { 'hd_chemical_orders' })
    local businessesTableCheck = MySQLSingle('SHOW TABLES LIKE ?', { 'hh_player_businesses' })
    
    if not stockTableCheck or not robberiesTableCheck or not ordersTableCheck or not businessesTableCheck then
        print("^2[HH Chemical Robbery] Creating missing tables^7")
        
        local success, errorMsg = pcall(function()
            MySQL:execute([[
                CREATE TABLE IF NOT EXISTS hd_chemical_stock (
                    id INT AUTO_INCREMENT PRIMARY KEY,
                    location_id VARCHAR(50) NOT NULL,
                    stock_amount INT DEFAULT 0,
                    last_order_time INT DEFAULT 0,
                    UNIQUE KEY unique_location (location_id)
                )
            ]])
        end)
        
        if success then
            print("^2[HH Chemical Robbery] Successfully verified table hd_chemical_stock^7")
            local initSuccess = pcall(function()
                MySQL:execute([[
                    INSERT INTO hd_chemical_stock (location_id, stock_amount, last_order_time)
                    VALUES ('pharmacy_store', 0, 0), ('chemicals_store', 0, 0)
                    ON DUPLICATE KEY UPDATE location_id = location_id
                ]])
            end)
        else
            useDatabase = false
            return stockData[locationId] or 0
        end
        
        local robSuccess = pcall(function()
            MySQL:execute([[
                CREATE TABLE IF NOT EXISTS hd_chemical_robberies (
                    id INT AUTO_INCREMENT PRIMARY KEY, location_id VARCHAR(50) NOT NULL, location_name VARCHAR(100), cash_stolen INT DEFAULT 0, items_stolen INT DEFAULT 0, item_name VARCHAR(50), item_name_label VARCHAR(100), player_citizenid VARCHAR(50), timestamp INT DEFAULT 0
                )
            ]])
        end)
        
        local orderSuccess = pcall(function()
            MySQL:execute([[
                CREATE TABLE IF NOT EXISTS hd_chemical_orders (
                    id INT AUTO_INCREMENT PRIMARY KEY, location_id VARCHAR(50) NOT NULL, player_citizenid VARCHAR(50) NOT NULL, quantity INT NOT NULL, price INT NOT NULL, money_type VARCHAR(10) NOT NULL, timestamp INT DEFAULT 0, reimbursed BOOLEAN DEFAULT FALSE, reimbursed_amount INT DEFAULT 0, reimbursed_timestamp INT DEFAULT 0
                )
            ]])
        end)
        
        RefreshOwnerCache()
    else
        print("^2[HH Chemical Robbery] All tables exist, using existing data^7")
    end
    
    local result = MySQLSingle('SELECT stock_amount FROM hd_chemical_stock WHERE location_id = ?', { locationId })
    if result then
        print("^2[HH Chemical Robbery] Found record, stock_amount: " .. result.stock_amount .. "^7")
    else
        print("^2[HH Chemical Robbery] No record found for " .. locationId .. "^7")
        -- Create the record if it doesn't exist
        local insertResult = MySQL:execute('INSERT IGNORE INTO hd_chemical_stock (location_id, stock_amount, last_order_time) VALUES (?, ?, ?)', { locationId, 0, os.time() })
        print("^2[HH Chemical Robbery] Insert result: " .. tostring(insertResult) .. "^7")
        if insertResult then
            print("^2[HH Chemical Robbery] Created new record for " .. locationId .. "^7")
            -- Wait a moment and then re-query to get the newly created record
            Citizen.Wait(100)
            result = MySQLSingle('SELECT stock_amount FROM hd_chemical_stock WHERE location_id = ?', { locationId })
            if result then
                print("^2[HH Chemical Robbery] Successfully read newly created record, stock_amount: " .. result.stock_amount .. "^7")
            else
                print("^2[HH Chemical Robbery] ERROR: Could not read newly created record for " .. locationId .. "^7")
                -- Fallback: return 0 and let the update function handle it
                result = { stock_amount = 0 }
            end
        else
            print("^2[HH Chemical Robbery] ERROR: Failed to create new record for " .. locationId .. "^7")
            result = { stock_amount = 0 }
        end
    end
    local stock = result and result.stock_amount or 0
    print("^2[HH Chemical Robbery] Stock check for " .. locationId .. ": " .. stock .. "^7")
    return stock
end

local function UpdateStockAmount(locationId, amount)
    print("^2[HH Chemical Robbery] Updating stock for " .. locationId .. " to " .. amount .. "^7")
    
    -- Use file-based fallback if database is not working
    if not useDatabase then
        print("^2[HH Chemical Robbery] Using file-based fallback for stock update^7")
        stockData[locationId] = amount
        print("^2[HH Chemical Robbery] File-based stock updated for " .. locationId .. " to " .. amount .. "^7")
        -- Save to file immediately
        SaveStockData()
        return
    end
    
    -- Database operations (only if database is working)
    -- First try to update existing record
    local updateResult = MySQL:execute('UPDATE hd_chemical_stock SET stock_amount = ?, last_order_time = ? WHERE location_id = ?', { amount, os.time(), locationId })
    
    if updateResult and updateResult > 0 then
        print("^2[HH Chemical Robbery] Successfully updated existing record for " .. locationId .. " to " .. amount .. "^7")
    else
        -- If update failed (no existing record), try to insert new record
        print("^2[HH Chemical Robbery] No existing record found, attempting to insert new record^7")
        local insertResult = MySQL:execute('INSERT IGNORE INTO hd_chemical_stock (location_id, stock_amount, last_order_time) VALUES (?, ?, ?)', { locationId, amount, os.time() })
        if insertResult then
            print("^2[HH Chemical Robbery] Successfully inserted new record for " .. locationId .. " with amount " .. amount .. "^7")
        else
            print("^2[HH Chemical Robbery] ERROR: Failed to insert new record for " .. locationId .. "^7")
            -- Switch to file-based fallback
            useDatabase = false
            print("^2[HH Chemical Robbery] Switching to file-based fallback^7")
            stockData[locationId] = amount
            print("^2[HH Chemical Robbery] File-based stock updated for " .. locationId .. " to " .. amount .. "^7")
            -- Save to file immediately
            SaveStockData()
        end
    end
end

-- ==============================
-- Log Order Function (for reimbursement system)
-- ==============================
local function LogOrder(locationId, playerCitizenId, quantity, price, moneyType)
    if not useDatabase then
        print("^2[HH Chemical Robbery] Using file-based fallback, logging order to file^7")
        -- Create a unique order ID
        local orderId = #orderData + 1
        local order = {
            id = orderId,
            location_id = locationId,
            player_citizenid = playerCitizenId,
            quantity = quantity,
            price = price,
            money_type = moneyType,
            timestamp = os.time(),
            reimbursed = false,
            reimbursed_amount = 0,
            reimbursed_timestamp = 0
        }
        table.insert(orderData, order)
        print("^2[HH Chemical Robbery] Order logged to file: " .. locationId .. ", " .. playerCitizenId .. ", " .. quantity .. ", $" .. price .. ", " .. moneyType .. "^7")
        -- Save to file immediately
        SaveStockData()
        return
    end
    
    print("^2[HH Chemical Robbery] Logging order: " .. locationId .. ", " .. playerCitizenId .. ", " .. quantity .. ", $" .. price .. ", " .. moneyType .. "^7")
    
    local result = MySQL:insert('INSERT INTO hd_chemical_orders (location_id, player_citizenid, quantity, price, money_type, timestamp) VALUES (?, ?, ?, ?, ?, ?)', {
        locationId,
        playerCitizenId,
        quantity,
        price,
        moneyType,
        os.time()
    })
    
    if result then
        print("^2[HH Chemical Robbery] Successfully logged order to database^7")
    else
        print("^2[HH Chemical Robbery] ERROR: Failed to log order to database^7")
    end
end

-- ==============================
-- Reimburse Players Function (for reimbursement system)
-- ==============================
local function ReimbursePlayersForRobbery(locationId, itemAmount)
    if not useDatabase then
        print("^2[HH Chemical Robbery] Using file-based fallback, processing reimbursement from file^7")
        
        -- Process file-based reimbursement
        local remainingItems = itemAmount
        local totalReimbursement = 0
        
        -- Sort orders by timestamp (oldest first)
        table.sort(orderData, function(a, b)
            return a.timestamp < b.timestamp
        end)
        
        for _, order in ipairs(orderData) do
            if remainingItems <= 0 then break end
            
            -- Only process orders for this location that haven't been reimbursed yet
            if order.location_id == locationId and not order.reimbursed then
                local orderQuantity = order.quantity
                local orderPrice = order.price
                local orderMoneyType = order.money_type
                local orderPlayerCitizenId = order.player_citizenid
                
                -- Calculate how many items to reimburse for this order
                local itemsToReimburse = math.min(orderQuantity, remainingItems)
                local reimbursementAmount = math.floor((itemsToReimburse / orderQuantity) * orderPrice)
                
                -- Find the player to reimburse
                local targetPlayer = QBCore.Functions.GetPlayerByCitizenId(orderPlayerCitizenId)
                
                if targetPlayer then
                    -- Give reimbursement to player
                    local reimburseSuccess = targetPlayer.Functions.AddMoney(orderMoneyType, reimbursementAmount)
                    if reimburseSuccess then
                        print("^2[HH Chemical Robbery] Successfully reimbursed $" .. reimbursementAmount .. " to player " .. orderPlayerCitizenId .. " for " .. itemsToReimburse .. " items^7")
                        totalReimbursement = totalReimbursement + reimbursementAmount
                        
                        -- Mark order as reimbursed in file
                        order.reimbursed = true
                        order.reimbursed_amount = reimbursementAmount
                        order.reimbursed_timestamp = os.time()
                        
                        print("^2[HH Chemical Robbery] Marked order " .. order.id .. " as reimbursed^7")
                        
                        -- Notify the reimbursed player
                        TriggerClientEvent('QBCore:Notify', targetPlayer.PlayerData.source, "You have been reimbursed $" .. reimbursementAmount .. " for " .. itemsToReimburse .. " items that were stolen from the store you ordered.", "success")
                    else
                        print("^2[HH Chemical Robbery] ERROR: Failed to reimburse player " .. orderPlayerCitizenId .. "^7")
                    end
                else
                    print("^2[HH Chemical Robbery] Player " .. orderPlayerCitizenId .. " not online, marking order as reimbursed anyway^7")
                    
                    -- Mark order as reimbursed even if player is offline
                    order.reimbursed = true
                    order.reimbursed_amount = reimbursementAmount
                    order.reimbursed_timestamp = os.time()
                end
                
                remainingItems = remainingItems - itemsToReimburse
            end
        end
        
        -- Save updated order data to file
        SaveStockData()
        
        print("^2[HH Chemical Robbery] Total file-based reimbursement for robbery: $" .. totalReimbursement .. "^7")
        return
    end
    
    print("^2[HH Chemical Robbery] Attempting to reimburse players for robbery at " .. locationId .. " (items stolen: " .. itemAmount .. ")^7")
    
    -- Get all unreimbursed orders for this location, ordered by timestamp (oldest first)
    local orders = MySQL:fetchAll('SELECT * FROM hd_chemical_orders WHERE location_id = ? AND reimbursed = FALSE ORDER BY timestamp ASC', { locationId })
    
    if not orders or #orders == 0 then
        print("^2[HH Chemical Robbery] No orders found to reimburse for location " .. locationId .. "^7")
        return
    end
    
    local remainingItems = itemAmount
    local totalReimbursement = 0
    
    for _, order in ipairs(orders) do
        if remainingItems <= 0 then break end
        
        local orderQuantity = order.quantity
        local orderPrice = order.price
        local orderMoneyType = order.money_type
        local orderPlayerCitizenId = order.player_citizenid
        
        -- Calculate how many items to reimburse for this order
        local itemsToReimburse = math.min(orderQuantity, remainingItems)
        local reimbursementAmount = math.floor((itemsToReimburse / orderQuantity) * orderPrice)
        
        -- Find the player to reimburse
        local targetPlayer = QBCore.Functions.GetPlayerByCitizenId(orderPlayerCitizenId)
        
        if targetPlayer then
            -- Give reimbursement to player
            local reimburseSuccess = targetPlayer.Functions.AddMoney(orderMoneyType, reimbursementAmount)
            if reimburseSuccess then
                print("^2[HH Chemical Robbery] Successfully reimbursed $" .. reimbursementAmount .. " to player " .. orderPlayerCitizenId .. " for " .. itemsToReimburse .. " items^7")
                totalReimbursement = totalReimbursement + reimbursementAmount
                
                -- Mark order as reimbursed
                local updateResult = MySQL:execute('UPDATE hd_chemical_orders SET reimbursed = TRUE, reimbursed_amount = ?, reimbursed_timestamp = ? WHERE id = ?', {
                    reimbursementAmount,
                    os.time(),
                    order.id
                })
                
                if updateResult then
                    print("^2[HH Chemical Robbery] Marked order " .. order.id .. " as reimbursed^7")
                else
                    print("^2[HH Chemical Robbery] ERROR: Failed to mark order " .. order.id .. " as reimbursed^7")
                end
            else
                print("^2[HH Chemical Robbery] ERROR: Failed to reimburse player " .. orderPlayerCitizenId .. "^7")
            end
        else
            print("^2[HH Chemical Robbery] Player " .. orderPlayerCitizenId .. " not online, marking order as reimbursed anyway^7")
            
            -- Mark order as reimbursed even if player is offline
            local updateResult = MySQL:execute('UPDATE hd_chemical_orders SET reimbursed = TRUE, reimbursed_amount = ?, reimbursed_timestamp = ? WHERE id = ?', {
                reimbursementAmount,
                os.time(),
                order.id
            })
        end
        
        remainingItems = remainingItems - itemsToReimburse
    end
    
    print("^2[HH Chemical Robbery] Total reimbursement for robbery: $" .. totalReimbursement .. "^7")
end

-- ==============================
-- Start Robbery
-- ==============================
RegisterNetEvent('hd_chemical_robbery:server:startRobbery', function(locationId)
    local src = source
    local player = QBCore.Functions.GetPlayer(src)
    if not player then 
        print("^2[HH Chemical Robbery] ERROR: Player not found for source " .. src .. "^7")
        return 
    end

    print("^2[HH Chemical Robbery] SERVER: Starting robbery for location " .. locationId .. " (Player: " .. player.PlayerData.citizenid .. ")^7")

    local location
    for _, loc in ipairs(Config.RobberyLocations) do
        if loc.id == locationId then
            location = loc
            break
        end
    end
    if not location then 
        print("^2[HH Chemical Robbery] ERROR: Location not found: " .. locationId .. "^7")
        return 
    end

    print("^2[HH Chemical Robbery] Location found: " .. location.itemNameLabel .. "^7")

    -- Check if player is a pharmacist or chemicals assistant and prevent them from robbing their workplaces
    if player.PlayerData.job.name == "pharmacist" and locationId == "pharmacy_store" then
        print("^2[HH Chemical Robbery] ERROR: Pharmacist cannot rob pharmacy store^7")
        TriggerClientEvent('QBCore:Notify', src, "You cannot rob your own workplace!", "error")
        TriggerClientEvent('hd_chemical_robbery:client:robberyDenied', src, "not_authorized")
        return
    end
    
    if player.PlayerData.job.name == "chemicals_assistant" and locationId == "chemicals_store" then
        print("^2[HH Chemical Robbery] ERROR: Chemicals assistant cannot rob chemicals store^7")
        TriggerClientEvent('QBCore:Notify', src, "You cannot rob your own workplace!", "error")
        TriggerClientEvent('hd_chemical_robbery:client:robberyDenied', src, "not_authorized")
        return
    end

    local requiredUnits = math.max(0, math.floor(tonumber(Config.PoliceAlert and Config.PoliceAlert.requiredUnits) or 0))
    if requiredUnits > 0 then
        local activeLeo = getOnDutyLeoCount()
        if activeLeo < requiredUnits then
            print(("^2[HH Chemical Robbery] ERROR: Not enough on-duty police (%d/%d)^7"):format(activeLeo, requiredUnits))
            TriggerClientEvent('QBCore:Notify', src, ("At least %d cops must be online and on duty."):format(requiredUnits), "error")
            TriggerClientEvent('hd_chemical_robbery:client:robberyDenied', src, "not_enough_police")
            return
        end
    end

    local onCooldown, timeLeft = IsRobberyOnCooldown(locationId)
    if onCooldown then
        print("^2[HH Chemical Robbery] Robbery on cooldown for " .. locationId .. " (" .. timeLeft .. " seconds remaining)^7")
        TriggerClientEvent('QBCore:Notify', src, Lang:t("robbery_cooldown"):format(timeLeft), "error")
        TriggerClientEvent('hd_chemical_robbery:client:robberyDenied', src, "cooldown")
        return
    end

    print("^2[HH Chemical Robbery] Checking stock for " .. locationId .. "^7")
    local stock = GetStockAmount(locationId)
    if stock <= 0 then
        print("^2[HH Chemical Robbery] ERROR: No stock available for " .. locationId .. "^7")
        TriggerClientEvent('QBCore:Notify', src, Lang:t("store_out_of_stock"), "error")
        TriggerClientEvent('hd_chemical_robbery:client:robberyDenied', src, "nostock")
        return
    end

    print("^2[HH Chemical Robbery] Stock available: " .. stock .. " units^7")
    robberyCooldowns[locationId] = os.time() + Config.RobberySettings.cooldownTime



    if Config.RobberySettings.alertCops then
        print("^2[HH Chemical Robbery] Alerting police for " .. locationId .. "^7")

        -- Crime Registration Integration
        -- Chemical Robbery
        local playerName = player.PlayerData.charinfo.firstname .. " " .. player.PlayerData.charinfo.lastname
        local playerCoords = GetEntityCoords(GetPlayerPed(src))
        local weaponInfo = "Unknown Weapon"
        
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
                weaponName = "Weapon (" .. currentWeapon .. ")"
            end
            weaponInfo = weaponName
        end

        -- Register the crime with evidence system
        TriggerEvent("hh-crime:server:processCrime", "hd_chemical_robbery:server:startRobbery", playerCoords, weaponInfo, playerName)
    end


    print("^2[HH Chemical Robbery] Sending startRobbery event to client for " .. locationId .. "^7")
    TriggerClientEvent('QBCore:Notify', src, Lang:t("robbery_in_progress"), "primary")
    TriggerClientEvent('hd_chemical_robbery:client:startRobbery', src, location)
end)

-- ==============================
-- Complete Robbery
-- ==============================
RegisterNetEvent('hd_chemical_robbery:server:completeRobbery', function(locationId)
    -- Handle both string and table locationId parameters
    local locationIdStr = locationId
    if type(locationId) == "table" then
        locationIdStr = locationId.id
        print("^2[HH Chemical Robbery] SERVER: Converting table locationId to string: " .. locationIdStr .. "^7")
    end
    
    print("^2[HH Chemical Robbery] SERVER: Received completeRobbery event for location: " .. locationIdStr .. "^7")
    local src = source
    local player = QBCore.Functions.GetPlayer(src)
    if not player then 
        print("^2[HH Chemical Robbery] ERROR: Player not found for source " .. src .. "^7")
        return 
    end

    print("^2[HH Chemical Robbery] SERVER: Processing completion for player " .. player.PlayerData.citizenid .. "^7")

    local location
    for _, loc in ipairs(Config.RobberyLocations) do
        if loc.id == locationIdStr then
            location = loc
            break
        end
    end
    if not location then 
        print("^2[HH Chemical Robbery] ERROR: Location not found: " .. locationIdStr .. "^7")
        return 
    end

    print("^2[HH Chemical Robbery] SERVER: Location found: " .. location.itemNameLabel .. "^7")

    local stock = GetStockAmount(locationIdStr)
    if stock <= 0 then
        print("^2[HH Chemical Robbery] ERROR: No stock available for " .. locationIdStr .. "^7")
        TriggerClientEvent('QBCore:Notify', src, Lang:t("store_out_of_stock"), "error")
        return
    end

    print("^2[HH Chemical Robbery] SERVER: Stock available: " .. stock .. " units^7")

    local cashAmount = math.random(Config.RobberySettings.minCashReward, Config.RobberySettings.maxCashReward)
    local itemAmount = math.random(1, 10)

    print("^2[HH Chemical Robbery] SERVER: Giving rewards: $" .. cashAmount .. " cash, " .. itemAmount .. " " .. location.itemName .. "^7")
    
    -- Give cash reward
    print("^2[HH Chemical Robbery] SERVER: Attempting to give $" .. cashAmount .. " cash^7")
    local cashSuccess = player.Functions.AddMoney('cash', cashAmount)
    if cashSuccess then
        print("^2[HH Chemical Robbery] SERVER: Successfully gave $" .. cashAmount .. " cash to player^7")
    else
        print("^2[HH Chemical Robbery] SERVER: ERROR: Failed to give cash reward. CashSuccess: " .. tostring(cashSuccess) .. "^7")
    end
    
    -- Give item reward based on configured product catalog.
    -- Pharmacy can now reward LSD supplies; cutting/binding agents are removed from this robbery system.
    local itemName = ""
    local itemLabel = ""
    local locationType = getLocationTypeFromRobberyId(locationIdStr)
    local rewards = getProductsForLocationType(locationType)
    if #rewards <= 0 then
        print("^1[HH Chemical Robbery] ERROR: No product rewards configured for location " .. tostring(locationIdStr) .. "^7")
        return
    end
    local reward = rewards[math.random(1, #rewards)]
    itemName = reward.item
    itemLabel = reward.label
    print("^2[HH Chemical Robbery] SERVER: Giving " .. itemAmount .. " " .. itemName .. " to player^7")
    
    local itemSuccess = player.Functions.AddItem(itemName, itemAmount)
    if itemSuccess then
        print("^2[HH Chemical Robbery] SERVER: Successfully gave " .. itemAmount .. " " .. itemName .. " to player^7")
    else
        print("^2[HH Chemical Robbery] SERVER: ERROR: Failed to give item reward. ItemSuccess: " .. tostring(itemSuccess) .. "^7")
    end

    -- Deduct stock amount
    local newStock = math.max(0, stock - itemAmount)
    print("^2[HH Chemical Robbery] SERVER: Deducting " .. itemAmount .. " from stock. Old: " .. stock .. ", New: " .. newStock .. "^7")
    UpdateStockAmount(locationIdStr, newStock)

    -- Log the robbery in database (if available) or file-based fallback
    if not useDatabase then
        print("^2[HH Chemical Robbery] SERVER: Using file-based fallback for robbery logging^7")
        print("^2[HH Chemical Robbery] SERVER: Robbery completed (file-based mode)^7")
    else
        print("^2[HH Chemical Robbery] SERVER: Attempting to log robbery to database^7")
        local logResult = MySQL:insert('INSERT INTO hd_chemical_robberies (location_id, location_name, cash_stolen, items_stolen, item_name, item_name_label, player_citizenid, timestamp) VALUES (?, ?, ?, ?, ?, ?, ?, ?)', {
            locationIdStr,
            location.itemNameLabel,
            cashAmount,
            itemAmount,
            location.itemName,
            location.itemNameLabel,
            player.PlayerData.citizenid,
            os.time()
        })
        if logResult then
            print("^2[HH Chemical Robbery] SERVER: Successfully logged robbery to database^7")
            
            -- Reimburse players who paid for the stock that was just robbed
            ReimbursePlayersForRobbery(locationIdStr, itemAmount)
        else
            print("^2[HH Chemical Robbery] SERVER: ERROR: Failed to log robbery to database^7")
        end
    end
    
    -- Process reimbursements for file-based mode
    if not useDatabase then
        print("^2[HH Chemical Robbery] SERVER: Processing file-based reimbursements for " .. itemAmount .. " items^7")
        ReimbursePlayersForRobbery(locationIdStr, itemAmount)
    end

    print("^2[HH Chemical Robbery] SERVER: Notifying client of completion^7")
    TriggerClientEvent('hd_chemical_robbery:client:completeRobbery', src, locationIdStr, cashAmount, itemAmount, itemLabel)
end)

-- ==============================
-- Unified Interaction Handler
-- ==============================
RegisterNetEvent('hd_chemical_robbery:server:unifiedInteraction', function(data)
    local src = source
    local player = QBCore.Functions.GetPlayer(src)
    if not player then return end

    print("^2[HH Chemical Robbery] Unified interaction:", data.locationId, data.actionType, data.itemType, data.quantity, data.price, "^7")

    local location
    for _, loc in ipairs(Config.InteractionLocations) do
        if loc.id == data.locationId then
            location = loc
            break
        end
    end
    if not location then return end

    if player.PlayerData.job.name ~= location.jobRequired then
        TriggerClientEvent('QBCore:Notify', src, Lang:t("not_authorized"), "error")
        return
    end

    local quantity = math.floor(tonumber(data.quantity) or 0)
    local maxQuantity = tonumber(Config.OrderSettings and Config.OrderSettings.maxCustomQuantity) or 5000
    if quantity < 1 or quantity > maxQuantity then
        TriggerClientEvent('QBCore:Notify', src, ("Invalid quantity. Must be 1-%d."):format(maxQuantity), "error")
        return
    end

    local orderUnitPrice = 30
    if Config.OrderSettings and Config.OrderSettings.orderOptions and Config.OrderSettings.orderOptions[1] then
        local first = Config.OrderSettings.orderOptions[1]
        local firstQty = tonumber(first.quantity) or 0
        local firstPrice = tonumber(first.price) or 0
        if firstQty > 0 and firstPrice >= 0 then
            orderUnitPrice = math.floor(firstPrice / firstQty)
        end
    end

    local shopUnitPrice = tonumber(Config.OrderSettings and Config.OrderSettings.shopPurchasePricePerUnit) or 10
    local unitPrice = data.actionType == "shop_purchase" and shopUnitPrice or orderUnitPrice
    local totalPrice = quantity * unitPrice

    local moneyType = player.PlayerData.money.cash >= totalPrice and 'cash' or 'bank'
    if player.PlayerData.money[moneyType] < totalPrice then
        TriggerClientEvent('QBCore:Notify', src, Lang:t("not_enough_money"), "error")
        return
    end

    player.Functions.RemoveMoney(moneyType, totalPrice)

    -- Determine which robbery location and item this affects
    local robberyLocation = ""
    local itemName = ""
    local itemNameLabel = ""
    
    if location.locationType == "pharmacy" then
        robberyLocation = "pharmacy_store"
    elseif location.locationType == "chemicals" then
        robberyLocation = "chemicals_store"
    end

    itemName = tostring(data.itemType or "")
    local productAllowed, productLabel = isProductAllowedAtLocation(location.locationType, itemName)
    itemNameLabel = productLabel or getProductLabel(itemName)

    if not productAllowed or itemName == "" then
        player.Functions.AddMoney(moneyType, totalPrice)
        TriggerClientEvent('QBCore:Notify', src, "Invalid item for this location. Money refunded.", "error")
        return
    end

    if robberyLocation and itemName then
        -- Handle different action types
        if data.actionType == "shop_purchase" then
            local currentStock = GetStockAmount(robberyLocation)
            if currentStock > 0 then
                player.Functions.AddMoney(moneyType, totalPrice)
                TriggerClientEvent('QBCore:Notify', src, "The store already has stock (" .. currentStock .. " units). You can only restock when the store is completely out!", "error")
                return
            end

            -- Shop purchase: Initialize supply run instead of instantly adding stock
            if not pendingSupplyRuns then pendingSupplyRuns = {} end
            pendingSupplyRuns[src] = {
                locationId = robberyLocation,
                quantity = quantity,
                totalPrice = totalPrice,
                moneyType = moneyType
            }
            TriggerClientEvent('hd_chemical_robbery:client:startSupplyRun', src, data.locationId)
            print("^2[HH Chemical Robbery] DEBUG: Started supply run for shop purchase^7")
        else
            -- Customer order: Give items directly to player, no stock impact
            print("^2[HH Chemical Robbery] DEBUG: Customer order - giving items directly to player^7")
            local itemSuccess = player.Functions.AddItem(itemName, quantity)
            if itemSuccess then
                print("^2[HH Chemical Robbery] DEBUG: Successfully gave " .. quantity .. " " .. itemName .. " to player^7")
            else
                print("^2[HH Chemical Robbery] DEBUG: ERROR: Failed to give " .. quantity .. " " .. itemName .. " to player^7")
                -- Refund the money if item addition fails
                player.Functions.AddMoney(moneyType, totalPrice)
                TriggerClientEvent('QBCore:Notify', src, "ERROR: Failed to process order. Money refunded.", "error")
                return
            end
            print("^2[HH Chemical Robbery] DEBUG: NOT logging customer order^7")
        end
    end

    TriggerClientEvent('QBCore:Notify', src, Lang:t("order_success"):format(quantity, itemNameLabel, totalPrice), "success")
end)

RegisterNetEvent('hd_chemical_robbery:server:finishSupplyRun', function()
    local src = source
    local player = QBCore.Functions.GetPlayer(src)
    if not player then return end
    
    if not pendingSupplyRuns or not pendingSupplyRuns[src] then
        print("^2[HH Chemical Robbery] WARNING: Player " .. src .. " tried to finish supply run but had no pending run.^7")
        return
    end
    
    local runData = pendingSupplyRuns[src]
    local locationId = runData.locationId
    local quantity = runData.quantity
    
    -- Add to stock
    local stock = GetStockAmount(locationId)
    UpdateStockAmount(locationId, stock + quantity)
    
    -- Log the purchase for reimbursement system
    LogOrder(locationId, player.PlayerData.citizenid, quantity, runData.totalPrice, runData.moneyType)
    
    -- Pay driver
    local payAmount = tonumber(Config.SupplyRuns and Config.SupplyRuns.payAmount) or 20000
    player.Functions.AddMoney('cash', payAmount, "supply-run-payment")
    TriggerClientEvent('QBCore:Notify', src, ("Supply run complete! Stock added and you were paid $%d."):format(payAmount), "success")
    
    -- Clear run
    pendingSupplyRuns[src] = nil
end)


-- ==============================
-- Optional Trash Search: LSD supplies
-- ==============================
local TrashSearchCooldowns = {}

RegisterNetEvent('hd_chemical_robbery:server:searchTrashForLsdSupplies', function(coords)
    local src = source
    local player = QBCore.Functions.GetPlayer(src)
    if not player then return end

    local cfg = Config.TrashSearch or {}
    if cfg.enabled ~= true then return end

    local now = os.time()
    local cooldown = tonumber(cfg.cooldownSeconds) or 180
    local last = tonumber(TrashSearchCooldowns[src]) or 0
    if (now - last) < cooldown then
        local left = cooldown - (now - last)
        TriggerClientEvent('QBCore:Notify', src, ("You already searched recently. Try again in %ds."):format(left), "error")
        return
    end
    TrashSearchCooldowns[src] = now

    -- Basic sanity check: client-sent object coords must be near player coords.
    if type(coords) == "table" and coords.x and coords.y and coords.z then
        local ped = GetPlayerPed(src)
        if ped and DoesEntityExist(ped) then
            local pCoords = GetEntityCoords(ped)
            local tCoords = vector3(tonumber(coords.x) or 0.0, tonumber(coords.y) or 0.0, tonumber(coords.z) or 0.0)
            if #(pCoords - tCoords) > 6.0 then
                TriggerClientEvent('QBCore:Notify', src, "You are too far from that trash can.", "error")
                return
            end
        end
    end

    local chance = math.max(0, math.min(100, tonumber(cfg.chance) or 12))
    local roll = math.random(1, 100)
    if roll > chance then
        TriggerClientEvent('QBCore:Notify', src, "You did not find anything useful.", "error")
        return
    end

    local itemName = tostring(cfg.itemName or "lsd_precursor")
    local itemLabel = tostring(cfg.itemLabel or getProductLabel(itemName))
    local minAmount = math.max(1, math.floor(tonumber(cfg.minAmount) or 1))
    local maxAmount = math.max(minAmount, math.floor(tonumber(cfg.maxAmount) or minAmount))
    local amount = math.random(minAmount, maxAmount)

    local ok = player.Functions.AddItem(itemName, amount)
    if ok then
        if QBCore.Shared and QBCore.Shared.Items and QBCore.Shared.Items[itemName] then
            TriggerClientEvent('inventory:client:ItemBox', src, QBCore.Shared.Items[itemName], 'add', amount)
        end
        TriggerClientEvent('QBCore:Notify', src, ("You found %sx %s."):format(amount, itemLabel), "success")
    else
        TriggerClientEvent('QBCore:Notify', src, "Your pockets are full.", "error")
    end
end)

-- ==============================
-- Admin Commands
-- ==============================
QBCore.Commands.Add('robberystatus', 'Check robbery status', {}, false, function(src)
    local player = QBCore.Functions.GetPlayer(src)
    if not player then return end

    local text = "=== Robbery Status ===\n"
    for _, loc in ipairs(Config.RobberyLocations) do
        local cd, t = IsRobberyOnCooldown(loc.id)
        local stock = GetStockAmount(loc.id)
        text = text .. loc.itemNameLabel .. " | Stock: " .. stock ..
            (cd and (" | Cooldown: " .. t) or " | Ready") .. "\n"
    end
    TriggerClientEvent('QBCore:Notify', src, text, "primary")
end)

-- Command to check order history and reimbursement status
QBCore.Commands.Add('orderhistory', 'Check order history and reimbursement status', {}, false, function(src)
    local player = QBCore.Functions.GetPlayer(src)
    if not player then return end

    if not useDatabase then
        TriggerClientEvent('QBCore:Notify', src, "Database not available, using file-based mode", "error")
        return
    end

    local orders = MySQL:fetchAll('SELECT * FROM hd_chemical_orders WHERE player_citizenid = ? ORDER BY timestamp DESC LIMIT 10', { player.PlayerData.citizenid })
    
    if not orders or #orders == 0 then
        TriggerClientEvent('QBCore:Notify', src, "No orders found", "info")
        return
    end

    local text = "=== Your Order History (Last 10) ===\n"
    for _, order in ipairs(orders) do
        local status = order.reimbursed and ("Reimbursed: $" .. order.reimbursed_amount) or "Not reimbursed yet"
        local location = order.location_id == "pharmacy_store" and "Pharmacy" or "Chemicals Store"
        text = text .. location .. " | " .. order.quantity .. " units | $" .. order.price .. " | " .. status .. "\n"
    end
    
    TriggerClientEvent('QBCore:Notify', src, text, "primary")
end)

-- Command to check all orders for admin purposes
QBCore.Commands.Add('allorders', 'Check all orders (Admin)', {}, false, function(src)
    local player = QBCore.Functions.GetPlayer(src)
    if not player then return end

    if not useDatabase then
        TriggerClientEvent('QBCore:Notify', src, "Database not available", "error")
        return
    end

    -- Check if player is admin (you can customize this check)
    if player.PlayerData.job.name ~= "admin" and player.PlayerData.citizenid ~= "admin_citizen_id" then
        TriggerClientEvent('QBCore:Notify', src, "Admin access required", "error")
        return
    end

    local orders = MySQL:fetchAll('SELECT * FROM hd_chemical_orders ORDER BY timestamp DESC LIMIT 20', {})
    
    if not orders or #orders == 0 then
        TriggerClientEvent('QBCore:Notify', src, "No orders found", "info")
        return
    end

    local text = "=== All Orders (Last 20) ===\n"
    for _, order in ipairs(orders) do
        local status = order.reimbursed and ("Reimbursed: $" .. order.reimbursed_amount) or "Not reimbursed"
        local location = order.location_id == "pharmacy_store" and "Pharmacy" or "Chemicals Store"
        text = text .. location .. " | " .. order.player_citizenid .. " | " .. order.quantity .. " units | $" .. order.price .. " | " .. status .. "\n"
    end
    
    TriggerClientEvent('QBCore:Notify', src, text, "primary")
end)

-- ==========================================
-- Player-Owned Business System (Chem/Pharm)
-- ==========================================

QBCore.Functions.CreateCallback('hd_chemical_robbery:server:getBusinessDetails', function(source, cb, locationId)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then cb(nil) return end

    local locationIdStr = tostring(locationId or "")
    if locationIdStr == "chemicals_unified" then
        locationIdStr = "chemicals_store"
    elseif locationIdStr == "pharmacy_unified" then
        locationIdStr = "pharmacy_store"
    end

    local jobRequired = "chemicals_assistant"
    if locationIdStr == "pharmacy_store" then
        jobRequired = "pharmacist"
    end

    -- Read from in-memory cache (no MySQL inside callback)
    local ownerCitizenId = BusinessOwners[locationIdStr]
    local isOwned        = (ownerCitizenId ~= nil and ownerCitizenId ~= "")
    local citizenId      = tostring(Player.PlayerData.citizenid or "")
    local isPlayerOwner  = isOwned and (tostring(ownerCitizenId):lower() == citizenId:lower())
    local playerJob      = Player.PlayerData.job or {}
    local isPlayerStaff  = (playerJob.name == jobRequired)

    print("^2[HH Chemical Robbery] getBusinessDetails: loc=" .. locationIdStr
        .. " cached_owner=" .. tostring(ownerCitizenId)
        .. " isOwned=" .. tostring(isOwned)
        .. " isPlayerOwner=" .. tostring(isPlayerOwner)
        .. " isPlayerStaff=" .. tostring(isPlayerStaff) .. "^7")

    cb({
        isOwned        = isOwned,
        ownerCitizenId = ownerCitizenId,
        isPlayerOwner  = isPlayerOwner,
        isPlayerStaff  = isPlayerStaff,
        jobName        = jobRequired,
        playerJobName  = playerJob.name,
        playerJobDuty  = playerJob.onduty or playerJob.duty
    })
end)

RegisterNetEvent('hd_chemical_robbery:server:purchaseBusiness', function(locationId)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end
    
    local locationIdStr = tostring(locationId or "")
    if locationIdStr == "chemicals_unified" then
        locationIdStr = "chemicals_store"
    elseif locationIdStr == "pharmacy_unified" then
        locationIdStr = "pharmacy_store"
    end
    
    local purchasePrice = 700000
    local jobRequired = "chemicals_assistant"
    local storeLabel = "Chemicals Store"
    if locationIdStr == "pharmacy_store" then
        jobRequired = "pharmacist"
        storeLabel = "Pharmacy Store"
    end
    
    local check = MySQLSingle('SELECT owner_citizenid FROM hh_player_businesses WHERE business_id = ?', { locationIdStr })
    if check and check.owner_citizenid and check.owner_citizenid ~= "" and check.owner_citizenid ~= "NULL" then
        TriggerClientEvent('QBCore:Notify', src, "This business is already owned!", "error")
        return
    end
    
    local currentBank = Player.PlayerData.money['bank'] or 0
    if currentBank < purchasePrice then
        TriggerClientEvent('QBCore:Notify', src, "You do not have enough money in your bank account ($700,000 required).", "error")
        return
    end
    
    Player.Functions.RemoveMoney('bank', purchasePrice, "purchased-chemical-store")
    
    MySQL:execute([[
        INSERT INTO hh_player_businesses (business_id, owner_citizenid, balance, stock_json, created_at, updated_at)
        VALUES (?, ?, 0, '[]', NOW(), NOW())
        ON DUPLICATE KEY UPDATE owner_citizenid = VALUES(owner_citizenid), updated_at = NOW()
    ]], {
        locationIdStr,
        Player.PlayerData.citizenid
    })
    
    Player.Functions.SetJob(jobRequired, 4)
    -- Update in-memory owner cache immediately
    BusinessOwners[locationIdStr] = Player.PlayerData.citizenid
    TriggerClientEvent('QBCore:Notify', src, "Congratulations! You have purchased the " .. storeLabel .. " for $700,000!", "success")
end)

-- Callback: return list of all online players for hire picker
QBCore.Functions.CreateCallback('hd_chemical_robbery:server:getOnlinePlayers', function(source, cb)
    local list = {}
    for _, player in pairs(QBCore.Functions.GetPlayers()) do
        local p = QBCore.Functions.GetPlayer(player)
        if p and p.PlayerData.citizenid then
            local charinfo = p.PlayerData.charinfo or {}
            local name = (charinfo.firstname or "Unknown") .. " " .. (charinfo.lastname or "")
            list[#list + 1] = {
                serverId  = player,
                name      = name,
                citizenid = p.PlayerData.citizenid
            }
        end
    end
    table.sort(list, function(a, b) return a.name < b.name end)
    cb(list)
end)

RegisterNetEvent('hd_chemical_robbery:server:hireEmployee', function(locationId, targetServerId, grade)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end
    
    local locationIdStr = tostring(locationId or "")
    if locationIdStr == "chemicals_unified" then
        locationIdStr = "chemicals_store"
    elseif locationIdStr == "pharmacy_unified" then
        locationIdStr = "pharmacy_store"
    end
    
    local jobRequired = "chemicals_assistant"
    local storeLabel = "Chemicals Store"
    if locationIdStr == "pharmacy_store" then
        jobRequired = "pharmacist"
        storeLabel = "Pharmacy Store"
    end
    
    local check = MySQLSingle('SELECT owner_citizenid FROM hh_player_businesses WHERE business_id = ?', { locationIdStr })
    if not check or tostring(check.owner_citizenid):lower() ~= tostring(Player.PlayerData.citizenid):lower() then
        TriggerClientEvent('QBCore:Notify', src, "You are not the owner of this business!", "error")
        return
    end
    
    local target = QBCore.Functions.GetPlayer(tonumber(targetServerId))
    if not target then
        TriggerClientEvent('QBCore:Notify', src, "Target player is not online.", "error")
        return
    end
    
    local gradeLevel = tonumber(grade) or 1
    target.Functions.SetJob(jobRequired, gradeLevel)
    local tname = target.PlayerData.charinfo.firstname .. " " .. target.PlayerData.charinfo.lastname
    TriggerClientEvent('QBCore:Notify', src, "Successfully hired " .. tname .. " at " .. storeLabel .. ".", "success")
    TriggerClientEvent('QBCore:Notify', target.PlayerData.source, "You have been hired at " .. storeLabel .. "!", "success")
end)

RegisterNetEvent('hd_chemical_robbery:server:fireEmployee', function(locationId, identifier)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end
    
    local locationIdStr = tostring(locationId or "")
    if locationIdStr == "chemicals_unified" then
        locationIdStr = "chemicals_store"
    elseif locationIdStr == "pharmacy_unified" then
        locationIdStr = "pharmacy_store"
    end
    
    local check = MySQLSingle('SELECT owner_citizenid FROM hh_player_businesses WHERE business_id = ?', { locationIdStr })
    if not check or tostring(check.owner_citizenid):lower() ~= tostring(Player.PlayerData.citizenid):lower() then
        TriggerClientEvent('QBCore:Notify', src, "You are not the owner of this business!", "error")
        return
    end
    
    local target = QBCore.Functions.GetPlayer(tonumber(identifier) or identifier)
    if not target then
        local targetOffline = MySQLSingle('SELECT citizenid FROM players WHERE citizenid = ?', { identifier })
        if targetOffline then
            local newJobJson = json.encode({ name = "unemployed", label = "Unemployed", payment = 10, grade = { name = "Freelancer", level = 0 }, isboss = false, duty = false })
            MySQL:execute('UPDATE players SET job = ? WHERE citizenid = ?', { newJobJson, identifier })
            TriggerClientEvent('QBCore:Notify', src, "Fired offline employee " .. identifier .. ".", "success")
        else
            TriggerClientEvent('QBCore:Notify', src, "Player not found online or in database.", "error")
        end
        return
    end
    
    target.Functions.SetJob("unemployed", 0)
    TriggerClientEvent('QBCore:Notify', src, "Successfully fired " .. target.PlayerData.charinfo.firstname .. " " .. target.PlayerData.charinfo.lastname .. ".", "success")
    TriggerClientEvent('QBCore:Notify', target.PlayerData.source, "You have been fired from the store.", "error")
end)

RegisterNetEvent('hd_chemical_robbery:server:setEmployeeGrade', function(locationId, identifier, grade)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end
    
    local locationIdStr = tostring(locationId or "")
    if locationIdStr == "chemicals_unified" then
        locationIdStr = "chemicals_store"
    elseif locationIdStr == "pharmacy_unified" then
        locationIdStr = "pharmacy_store"
    end
    
    local jobRequired = "chemicals_assistant"
    if locationIdStr == "pharmacy_store" then
        jobRequired = "pharmacist"
    end
    
    local check = MySQLSingle('SELECT owner_citizenid FROM hh_player_businesses WHERE business_id = ?', { locationIdStr })
    if not check or tostring(check.owner_citizenid):lower() ~= tostring(Player.PlayerData.citizenid):lower() then
        TriggerClientEvent('QBCore:Notify', src, "You are not the owner of this business!", "error")
        return
    end
    
    local target = QBCore.Functions.GetPlayer(tonumber(identifier) or identifier)
    if not target then
        local targetOffline = MySQLSingle('SELECT citizenid, job FROM players WHERE citizenid = ?', { identifier })
        if targetOffline then
            local currentJob = json.decode(targetOffline.job or "{}")
            if currentJob.name == jobRequired then
                currentJob.grade = { name = "Staff", level = tonumber(grade) or 1 }
                MySQL:execute('UPDATE players SET job = ? WHERE citizenid = ?', { json.encode(currentJob), identifier })
                TriggerClientEvent('QBCore:Notify', src, "Updated offline employee " .. identifier .. " rank to " .. grade .. ".", "success")
            else
                TriggerClientEvent('QBCore:Notify', src, "Target is not currently employed at this store.", "error")
            end
        else
            TriggerClientEvent('QBCore:Notify', src, "Player not found online or in database.", "error")
        end
        return
    end
    
    if target.PlayerData.job.name == jobRequired then
        target.Functions.SetJob(jobRequired, tonumber(grade) or 1)
        TriggerClientEvent('QBCore:Notify', src, "Successfully set rank for " .. target.PlayerData.charinfo.firstname .. " " .. target.PlayerData.charinfo.lastname .. " to " .. grade .. ".", "success")
        TriggerClientEvent('QBCore:Notify', target.PlayerData.source, "Your job rank has been updated to grade " .. grade .. ".", "success")
    else
        TriggerClientEvent('QBCore:Notify', src, "Player is not currently employed at this store.", "error")
    end
end)

RegisterNetEvent('hd_chemical_robbery:server:toggleDuty', function(locationId)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end
    
    local locationIdStr = tostring(locationId or "")
    if locationIdStr == "chemicals_unified" then
        locationIdStr = "chemicals_store"
    elseif locationIdStr == "pharmacy_unified" then
        locationIdStr = "pharmacy_store"
    end
    
    local jobRequired = "chemicals_assistant"
    if locationIdStr == "pharmacy_store" then
        jobRequired = "pharmacist"
    end
    
    if Player.PlayerData.job.name == jobRequired then
        local newDuty = not Player.PlayerData.job.duty
        Player.Functions.SetJobDuty(newDuty)
        local statusText = newDuty and "on duty" or "off duty"
        TriggerClientEvent('QBCore:Notify', src, "You are now " .. statusText .. ".", "success")
    else
        TriggerClientEvent('QBCore:Notify', src, "You are not employed here.", "error")
    end
end)
