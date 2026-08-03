local QBCore = HHHunting and HHHunting.QBCore or exports['qb-core']:GetCoreObject()

local function hasMenu()
    return GetResourceState(Config.Menu) == 'started'
end

local function imagePath(file)
    if not file then return nil end
    return Config.ImagePath .. file
end

local function openMenu(rows)
    if hasMenu() then
        exports[Config.Menu]:openMenu(rows)
    else
        HHHunting.Notify('qb-menu is not started. E-key works, but menus need qb-menu.', 'error', 7000)
    end
end

local function money(n)
    n = tonumber(n) or 0
    local left, num, right = string.match(tostring(math.floor(n)), '^([^%d]*%d)(%d*)(.-)$')
    return left .. (num:reverse():gsub('(%d%d%d)', '%1,'):reverse()) .. right
end

local function requirementsText(requirements)
    local parts = {}
    for _, req in ipairs(requirements or {}) do
        parts[#parts + 1] = ('%sx %s'):format(req.amount, req.label or req.item)
    end
    return table.concat(parts, ', ')
end

RegisterNetEvent('HH_hunting:client:OpenHuntMaster', function()
    QBCore.Functions.TriggerCallback('HH_hunting:server:GetProfile', function(profile)
        profile = profile or { level = 1, xp = 0, maxLevel = Config.Progression.MaxLevel }
        HHHunting.PlayerLevel = profile.level or 1

        local xpLine = profile.nextLevelXP and ('XP: %s / %s'):format(profile.xp, profile.nextLevelXP) or ('XP: %s | MAX LEVEL'):format(profile.xp)
        local rows = {
            {
                header = '💜 HH Huntmaster',
                txt = ('Level %s/%s • %s'):format(profile.level, profile.maxLevel, xpLine),
                isMenuHeader = true,
                icon = 'fas fa-paw'
            },
            {
                header = 'Hunting Missions',
                txt = 'Turn in contracts for bank payouts and XP.',
                icon = 'fas fa-clipboard-list',
                params = { event = 'HH_hunting:client:OpenMissionMenu' }
            },
            {
                header = 'Sell Hunting Goods',
                txt = 'Sell pelts, meat, trophies, and rare parts.',
                icon = 'fas fa-dollar-sign',
                params = { event = 'HH_hunting:client:OpenSellMenu' }
            },
            {
                header = 'Hunting Supply Shop',
                txt = 'Buy bait, tracker, campfire, or a license.',
                icon = 'fas fa-store',
                params = { event = 'HH_hunting:client:OpenShopMenu' }
            },
            {
                header = 'How Hunting Works',
                txt = 'Go to a purple hunting zone, take down animals, harvest with a knife/tool, sell or cook goods.',
                icon = 'fas fa-circle-info',
                params = { event = 'HH_hunting:client:OpenHelpMenu' }
            },
            {
                header = 'Close',
                icon = 'fas fa-xmark',
                params = { event = '' }
            }
        }

        openMenu(rows)
    end)
end)

RegisterNetEvent('HH_hunting:client:OpenHelpMenu', function()
    local rows = {
        { header = '💜 HH Hunting Help', isMenuHeader = true, icon = 'fas fa-circle-info' },
        { header = '1. Hunt inside purple zones', txt = 'Animals spawn only while you are inside a hunting zone.', icon = 'fas fa-map-location-dot' },
        { header = '2. Harvest with a tool', txt = 'Use knife, dagger, hatchet, machete, switchblade, or battle axe.', icon = 'fas fa-knife' },
        { header = '3. Server-side money only', txt = 'Sales and missions pay through the server to ' .. Config.PayoutAccount .. '.', icon = 'fas fa-shield-halved' },
        { header = '4. Level unlocks better targets', txt = 'Boar level 4, coyote level 8, mountain lion level 14, elite contract level 30.', icon = 'fas fa-arrow-up' },
        { header = 'Back', icon = 'fas fa-arrow-left', params = { event = 'HH_hunting:client:OpenHuntMaster' } },
    }
    openMenu(rows)
end)

RegisterNetEvent('HH_hunting:client:OpenMissionMenu', function()
    QBCore.Functions.TriggerCallback('HH_hunting:server:GetProfile', function(profile)
        profile = profile or { level = 1 }
        local rows = {
            { header = '💜 Huntmaster Contracts', txt = 'Payouts go to ' .. Config.PayoutAccount .. '.', isMenuHeader = true, icon = 'fas fa-clipboard-list' }
        }

        for id, mission in pairs(Config.Missions) do
            local locked = (profile.level or 1) < (mission.minLevel or 1)
            rows[#rows + 1] = {
                header = (locked and '🔒 ' or '') .. mission.label,
                txt = ('Level %s • Requires: %s • Reward: $%s + %s XP%s'):format(
                    mission.minLevel or 1,
                    requirementsText(mission.requirements),
                    money(mission.reward.money),
                    mission.reward.xp,
                    locked and ' • LOCKED' or ''
                ),
                icon = locked and 'fas fa-lock' or 'fas fa-file-contract',
                disabled = locked,
                params = locked and nil or { event = 'HH_hunting:client:ConfirmMission', args = id }
            }
        end

        rows[#rows + 1] = { header = 'Back', icon = 'fas fa-arrow-left', params = { event = 'HH_hunting:client:OpenHuntMaster' } }
        openMenu(rows)
    end)
end)

RegisterNetEvent('HH_hunting:client:ConfirmMission', function(missionId)
    local mission = Config.Missions[missionId]
    if not mission then return end

    local rows = {
        { header = '💜 ' .. mission.label, txt = mission.description or '', isMenuHeader = true, icon = 'fas fa-file-contract' },
        { header = 'Requirements', txt = requirementsText(mission.requirements), icon = 'fas fa-boxes-stacked' },
        { header = 'Reward', txt = ('$%s to %s + %s XP'):format(money(mission.reward.money), Config.PayoutAccount, mission.reward.xp), icon = 'fas fa-money-bill-wave' },
        { header = 'Complete Contract', txt = 'Turn in the required items now.', icon = 'fas fa-check', params = { event = 'HH_hunting:client:FinishMission', args = missionId } },
        { header = 'Back', icon = 'fas fa-arrow-left', params = { event = 'HH_hunting:client:OpenMissionMenu' } },
    }
    openMenu(rows)
end)

RegisterNetEvent('HH_hunting:client:FinishMission', function(missionId)
    TriggerServerEvent('HH_hunting:server:FinishMission', missionId)
end)

RegisterNetEvent('HH_hunting:client:OpenShopMenu', function()
    local rows = {
        { header = '💜 HH Hunting Supply', txt = 'Purple gear. Black market vibes. Legal-ish paperwork.', isMenuHeader = true, icon = 'fas fa-store' }
    }

    for id, item in pairs(Config.ShopItems) do
        rows[#rows + 1] = {
            header = item.label,
            txt = ('$%s each'):format(money(item.price)),
            icon = imagePath(item.image) or 'fas fa-box',
            image = imagePath(item.image),
            params = { event = 'HH_hunting:client:OpenBuyAmountMenu', args = id }
        }
    end

    rows[#rows + 1] = { header = 'Back', icon = 'fas fa-arrow-left', params = { event = 'HH_hunting:client:OpenHuntMaster' } }
    openMenu(rows)
end)

RegisterNetEvent('HH_hunting:client:OpenBuyAmountMenu', function(itemId)
    local item = Config.ShopItems[itemId]
    if not item then return end

    local rows = {
        { header = '💜 Buy ' .. item.label, txt = ('$%s each'):format(money(item.price)), isMenuHeader = true, icon = imagePath(item.image) or 'fas fa-box', image = imagePath(item.image) },
        { header = 'Buy 1', txt = ('$%s'):format(money(item.price)), icon = 'fas fa-cart-plus', params = { event = 'HH_hunting:client:BuyItem', args = { id = itemId, amount = 1 } } },
        { header = 'Buy 5', txt = ('$%s'):format(money(item.price * 5)), icon = 'fas fa-cart-plus', params = { event = 'HH_hunting:client:BuyItem', args = { id = itemId, amount = 5 } } },
        { header = 'Buy 10', txt = ('$%s'):format(money(item.price * 10)), icon = 'fas fa-cart-plus', params = { event = 'HH_hunting:client:BuyItem', args = { id = itemId, amount = 10 } } },
        { header = 'Back', icon = 'fas fa-arrow-left', params = { event = 'HH_hunting:client:OpenShopMenu' } },
    }
    openMenu(rows)
end)

RegisterNetEvent('HH_hunting:client:BuyItem', function(data)
    if type(data) ~= 'table' then return end
    TriggerServerEvent('HH_hunting:server:BuyItem', data.id, data.amount)
end)

RegisterNetEvent('HH_hunting:client:OpenSellMenu', function()
    local rows = {
        { header = '💜 Sell Hunting Goods', txt = 'Level bonus is applied server-side.', isMenuHeader = true, icon = 'fas fa-dollar-sign' }
    }

    for id, item in pairs(Config.SellItems) do
        rows[#rows + 1] = {
            header = item.label,
            txt = ('$%s base each'):format(money(item.price)),
            icon = imagePath(item.image) or 'fas fa-box',
            image = imagePath(item.image),
            params = { event = 'HH_hunting:client:OpenSellAmountMenu', args = id }
        }
    end

    rows[#rows + 1] = { header = 'Back', icon = 'fas fa-arrow-left', params = { event = 'HH_hunting:client:OpenHuntMaster' } }
    openMenu(rows)
end)

RegisterNetEvent('HH_hunting:client:OpenSellAmountMenu', function(sellId)
    local item = Config.SellItems[sellId]
    if not item then return end

    local rows = {
        { header = '💜 Sell ' .. item.label, txt = ('$%s base each'):format(money(item.price)), isMenuHeader = true, icon = imagePath(item.image) or 'fas fa-box', image = imagePath(item.image) },
        { header = 'Sell 1', txt = ('$%s base'):format(money(item.price)), icon = 'fas fa-dollar-sign', params = { event = 'HH_hunting:client:SellItem', args = { id = sellId, amount = 1 } } },
        { header = 'Sell 5', txt = ('$%s base'):format(money(item.price * 5)), icon = 'fas fa-dollar-sign', params = { event = 'HH_hunting:client:SellItem', args = { id = sellId, amount = 5 } } },
        { header = 'Sell All', txt = 'Server counts and clamps safely.', icon = 'fas fa-sack-dollar', params = { event = 'HH_hunting:client:SellItem', args = { id = sellId, amount = 'all' } } },
        { header = 'Back', icon = 'fas fa-arrow-left', params = { event = 'HH_hunting:client:OpenSellMenu' } },
    }
    openMenu(rows)
end)

RegisterNetEvent('HH_hunting:client:SellItem', function(data)
    if type(data) ~= 'table' then return end
    TriggerServerEvent('HH_hunting:server:SellItem', data.id, data.amount)
end)
