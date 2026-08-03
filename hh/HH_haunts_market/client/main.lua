QBCore = exports['qb-core']:GetCoreObject()

local isNearShop = false
local ShopPed = nil

-- Check if player can sell cigars
local function CanSellCigars()
    -- Add error handling to prevent qb-target crashes
    local success, result = pcall(function()
        local PlayerData = QBCore.Functions.GetPlayerData()
        if not PlayerData or not PlayerData.items then return false end

        for itemName, _ in pairs(Config.CigarProducts) do
            local item = PlayerData.items[itemName]
            if item and item.amount and item.amount > 0 then
                return true
            end
        end
        return false
    end)

    if success then
        return result
    else
        print("[HD Haunted's Market] ERROR in CanSellCigars:", result)
        return false
    end
end

-- Create the shop menu
local function CreateShopMenu()
    print("[HD Haunted's Market] Creating shop menu...")

    local menuItems = {}
    local debugInfo = ""

    -- Get fresh player data
    local playerData = QBCore.Functions.GetPlayerData()
    debugInfo = debugInfo .. "Player loaded: " .. tostring(playerData ~= nil) .. " | "

    if playerData and playerData.items then
        debugInfo = debugInfo .. "Items loaded: " .. #playerData.items .. " | "
    else
        debugInfo = debugInfo .. "Items not loaded | "
    end

    print("[HD Haunted's Market] Debug: " .. debugInfo)

    -- Always show all 3 cigar types in the menu
    for itemName, itemData in pairs(Config.CigarProducts) do
        print("[HD Haunted's Market] Adding cigar to menu: " .. itemName)

        -- Check if player has this cigar
        local hasItem = false
        local itemCount = 0

        if playerData and playerData.items then
            for _, item in pairs(playerData.items) do
                if item and item.name == itemName then
                    print("[HD Haunted's Market] Found item " .. itemName .. " with amount: " .. tostring(item.amount))
                    itemCount = item.amount
                    if item.amount > 0 then
                        hasItem = true
                    end
                    break
                end
            end
        end

        -- Show the cigar in menu regardless of quantity
        local menuText = itemData.description .. " | Price: $" .. itemData.price .. " each"
        if itemCount > 0 then
            menuText = menuText .. " | You have: " .. itemCount
        else
            menuText = menuText .. " | You have: 0"
        end

        -- Different icon based on availability
        local menuIcon = 'fas fa-smoking'
        if itemCount == 0 then
            menuIcon = 'fas fa-times-circle'
        end

        table.insert(menuItems, {
            header = itemData.label .. " - $" .. itemData.price .. " each",
            txt = menuText,
            icon = menuIcon,
            params = {
                event = 'hd_hauntsmarket:client:SellCigar',
                args = {
                    itemName = itemName,
                    price = itemData.price,
                    label = itemData.label,
                    hasAmount = itemCount
                }
            }
        })
    end

    -- Add exit option
    table.insert(menuItems, {
        header = "Exit Hallowed Hills Market",
        txt = "",
        icon = 'fas fa-arrow-left',
        params = {
            event = 'qb-menu:client:closeMenu'
        }
    })

    -- Open the menu with configured shop header
    exports['qb-menu']:openMenu(menuItems, {
        header = Config.ShopName or "Hallowed Hills Market",
        submitText = "Select Cigar"
    })

    print("[HD Haunted's Market] âœ… Menu opened successfully with all 3 cigars")
end

-- Check if player has specific cigar type
function HasCigars(playerData, itemName)
    if not playerData.items then return false end

    for _, item in pairs(playerData.items) do
        if item.name == itemName and item.amount > 0 then
            return item
        end
    end
    return false
end

-- Event to handle cigar selling menu
RegisterNetEvent('hd_hauntsmarket:client:OpenSellMenu', function()
    CreateShopMenu()
end)

-- Event to handle individual cigar selling
RegisterNetEvent('hd_hauntsmarket:client:SellCigar', function(data)
    local itemName = data.itemName
    local price = data.price
    local label = data.label
    local hasAmount = data.hasAmount

    local input = exports['qb-input']:ShowInput({
        header = "Sell " .. label,
        submitText = "Sell",
        inputs = {
            {
                text = "Amount to sell",
                name = "amount",
                type = "number",
                isRequired = true,
                default = 1
            }
        }
    })

    if input then
        if not input.amount then return end

        local amount = tonumber(input.amount)
        if amount <= 0 then
            QBCore.Functions.Notify("Invalid amount!", "error")
            return
        end

        -- Check if player has enough of this cigar
        if amount > hasAmount then
            QBCore.Functions.Notify("You don't have that many " .. label .. " cigars!", "error", 5000)
            return
        end

        -- If they have enough, proceed with selling
        TriggerServerEvent('hd_hauntsmarket:server:SellCigar', itemName, amount, price, label)
        QBCore.Functions.Notify("Sold " .. amount .. " " .. label .. " cigar" .. (amount == 1 and "" or "s") .. " for $" .. (amount * price), "success", 5000)
    end
end)

-- Create shop ped and target
CreateThread(function()
    -- Spawn ped if enabled
    print("[HD Haunted's Market] Attempting to spawn ped...")
    if Config.ShopPed.enabled then
        print("[HD Haunted's Market] Ped model:", Config.ShopPed.model)
        local modelHash = GetHashKey(Config.ShopPed.model)
        print("[HD Haunted's Market] Model hash:", modelHash)

        -- Load the model with timeout
        RequestModel(modelHash)
        local timeout = 0
        while not HasModelLoaded(modelHash) and timeout < 500 do
            Wait(10)
            timeout = timeout + 1
        end

        if HasModelLoaded(modelHash) then
            print("[HD Haunted's Market] Model loaded successfully")

            -- Create ped at shop location
            print("[HD Haunted's Market] Creating ped at coordinates:", Config.ShopLocation.x, Config.ShopLocation.y, Config.ShopLocation.z)
            local ped = CreatePed(4, modelHash, Config.ShopLocation.x, Config.ShopLocation.y, Config.ShopLocation.z - 1.0, Config.ShopLocation.w, false, true)

            if DoesEntityExist(ped) then
                print("[HD Haunted's Market] Ped created successfully")
                ShopPed = ped

                SetEntityAsMissionEntity(ped, true, true)
                SetBlockingOfNonTemporaryEvents(ped, true)
                FreezeEntityPosition(ped, true)
                SetEntityInvincible(ped, true)

                -- Additional ped settings
                SetPedDefaultComponentVariation(ped)
                SetPedCanBeTargetted(ped, false)
                SetPedCanBeTargettedByPlayer(ped, false, false)
                SetPedCanBeTargettedByTeam(ped, false, 0)
                SetPedFleeAttributes(ped, 0, false)
                SetPedCanPlayAmbientAnims(ped, true)
                SetPedCanPlayAmbientBaseAnims(ped, true)

                print("[HD Haunted's Market] Ped setup complete")
            else
                print("[HD Haunted's Market] ERROR: Failed to create ped entity!")
            end
        else
            print("[HD Haunted's Market] ERROR: Model failed to load after timeout!")
        end
    end

    -- Add map blip if enabled
    if Config.ShopBlip.enabled then
        local blip = AddBlipForCoord(Config.ShopLocation.x, Config.ShopLocation.y, Config.ShopLocation.z)
        SetBlipSprite(blip, Config.ShopBlip.id)
        SetBlipColour(blip, Config.ShopBlip.color)
        SetBlipScale(blip, Config.ShopBlip.scale)
        SetBlipAsShortRange(blip, true)
        SetBlipHiddenOnLegend(blip, true)
        BeginTextCommandSetBlipName("STRING")
        AddTextComponentString(Config.ShopBlip.label)
        EndTextCommandSetBlipName(blip)
    end

    -- Wait a moment for ped to spawn
    Wait(1000)

    print("[HD Haunted's Market] Checking if ped entity exists...")

    -- Check if our ShopPed variable is still valid
    if ShopPed and DoesEntityExist(ShopPed) then
        print("[HD Haunted's Market] Successfully found ped, setting up targeting...")
        ShopPed = ShopPed  -- Now we have the ped entity

        -- Try target systems
        local hasQBTarget = GetResourceState('qb-target') == 'started'
        local hasQTarget = GetResourceState('qtarget') == 'started'

        if hasQBTarget then
            print("[HD Haunted's Market] Using qb-target for interaction")
            exports['qb-target']:AddTargetEntity(ShopPed, {
                options = {{
                    event = "hd_hauntsmarket:client:OpenSellMenu",
                    icon = Config.Target.icon,
                    label = Config.Target.label
                }},
                distance = Config.Target.distance
            })
            print("[HD Haunted's Market] qb-target setup complete")
        elseif hasQTarget then
            print("[HD Haunted's Market] Using qtarget for interaction")
            exports['qtarget']:AddTargetEntity(ShopPed, {
                options = {{
                    event = "hd_hauntsmarket:client:OpenSellMenu",
                    icon = Config.Target.icon,
                    label = Config.Target.label
                }},
                distance = Config.Target.distance
            })
            print("[HD Haunted's Market] qtarget setup complete")
        else
            print("[HD Haunted's Market] ERROR: No compatible target system found!")
            print("[HD Haunted's Market] qb-target status:", hasQBTarget and "running" or "not found")
            print("[HD Haunted's Market] qtarget status:", hasQTarget and "running" or "not found")

            -- Fallback: Add command-based interaction
            print("[HD Haunted's Market] Adding fallback /sellcigars command")
            RegisterCommand('sellcigars', function()
                if CanSellCigars() then
                    CreateShopMenu()
                else
                    QBCore.Functions.Notify("You don't have any cigars to sell!", "error")
                end
            end, false)
        end
    else
        print("[HD Haunted's Market] ERROR: Could not find spawned ped!")
        print("[HD Haunted's Market] Searched at coords:", Config.ShopLocation.x, Config.ShopLocation.y, Config.ShopLocation.z)

        -- Fallback command in case ped isn't found
        print("[HD Haunted's Market] Adding fallback /sellcigars command")
        RegisterCommand('sellcigars', function()
            if CanSellCigars() then
                CreateShopMenu()
            else
                QBCore.Functions.Notify("You don't have any cigars to sell!", "error")
            end
        end, false)
    end
end)

-- Update target availability when inventory changes
RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
    if ShopPed and DoesEntityExist(ShopPed) then
        local hasQBTarget = GetResourceState('qb-target') == 'started'
        local hasQTarget = GetResourceState('qtarget') == 'started'

        if hasQBTarget then
            exports['qb-target']:RemoveTargetEntity(ShopPed, "Sell Cigars")
            Wait(100)
            exports['qb-target']:AddTargetEntity(ShopPed, {
                options = {{
                    event = "hd_hauntsmarket:client:OpenSellMenu",
                    icon = Config.Target.icon,
                    label = Config.Target.label
                }},
                distance = Config.Target.distance
            })
        elseif hasQTarget then
            exports['qtarget']:RemoveTargetEntity(ShopPed, "Sell Cigars")
            Wait(100)
            exports['qtarget']:AddTargetEntity(ShopPed, {
                options = {{
                    event = "hd_hauntsmarket:client:OpenSellMenu",
                    icon = Config.Target.icon,
                    label = Config.Target.label
                }},
                distance = Config.Target.distance
            })
        end
    end
end)

RegisterNetEvent('QBCore:Player:SetPlayerData', function()
    Wait(500) -- Small delay to ensure inventory is updated
    if ShopPed and DoesEntityExist(ShopPed) then
        local hasQBTarget = GetResourceState('qb-target') == 'started'
        local hasQTarget = GetResourceState('qtarget') == 'started'

        if hasQBTarget then
            exports['qb-target']:RemoveTargetEntity(ShopPed, Config.Target.label)
            Wait(100)
            exports['qb-target']:AddTargetEntity(ShopPed, {
                options = {{
                    event = "hd_hauntsmarket:client:OpenSellMenu",
                    icon = Config.Target.icon,
                    label = Config.Target.label
                }},
                distance = Config.Target.distance
            })
        elseif hasQTarget then
            exports['qtarget']:RemoveTargetEntity(ShopPed, Config.Target.label)
            Wait(100)
            exports['qtarget']:AddTargetEntity(ShopPed, {
                options = {{
                    event = "hd_hauntsmarket:client:OpenSellMenu",
                    icon = Config.Target.icon,
                    label = Config.Target.label
                }},
                distance = Config.Target.distance
            })
        end
    end
end)

