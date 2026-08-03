local QBCore = exports['qb-core']:GetCoreObject()

local function notify(kind, text)
    if lib and lib.notify then
        lib.notify({
            title = 'Admin Gun Menu',
            description = text,
            type = kind or 'inform'
        })
        return
    end

    if QBCore and QBCore.Functions and QBCore.Functions.Notify then
        QBCore.Functions.Notify(text, kind or 'primary')
    end
end

RegisterNetEvent('hh_admin_gunmenu:client:notify', function(kind, text)
    notify(kind, text)
end)

RegisterNetEvent('hh_admin_gunmenu:client:spawnWeapon', function(weaponName, ammo)
    if type(weaponName) ~= 'string' then return end
    local weaponHash = joaat(weaponName)
    if weaponHash == 0 then
        notify('error', ('Invalid weapon hash for %s'):format(weaponName))
        return
    end

    local ped = PlayerPedId()
    local ammoCount = tonumber(ammo) or Config.DefaultAmmo or 250
    ammoCount = math.floor(ammoCount)
    if ammoCount < 0 then ammoCount = 0 end

    GiveWeaponToPed(ped, weaponHash, ammoCount, false, true)
    SetCurrentPedWeapon(ped, weaponHash, true)
    SetPedAmmo(ped, weaponHash, ammoCount)
    notify('success', ('Spawned %s with %d ammo'):format(weaponName, ammoCount))
end)

local function openWeaponsMenu(weapons)
    local options = {}

    for _, weapon in ipairs(weapons or {}) do
        options[#options + 1] = {
            title = ('%s (%s)'):format(weapon.label or weapon.name, weapon.name),
            description = ('Type: %s | Ammo Type: %s'):format(weapon.weapontype or 'Weapon', weapon.ammotype or 'N/A'),
            onSelect = function()
                local input = lib.inputDialog('Spawn Weapon', {
                    {
                        type = 'number',
                        label = 'Ammo Amount',
                        default = Config.DefaultAmmo or 250,
                        min = 0,
                        max = Config.MaxAmmo or 9999,
                        required = true
                    },
                    {
                        type = 'checkbox',
                        label = 'Also add as inventory weapon item'
                    }
                })

                if not input then return end
                local ammo = tonumber(input[1]) or Config.DefaultAmmo or 250
                local addItem = input[2] == true

                TriggerServerEvent('hh_admin_gunmenu:server:spawnWeapon', weapon.name, ammo)
                if addItem then
                    TriggerServerEvent('hh_admin_gunmenu:server:giveWeaponItem', weapon.name)
                end
            end
        }
    end

    lib.registerContext({
        id = 'hh_admin_gunmenu_weapons',
        title = ('Weapons (%d)'):format(#options),
        menu = 'hh_admin_gunmenu_main',
        options = options
    })

    lib.showContext('hh_admin_gunmenu_weapons')
end

local function openMagsMenu(mags)
    local options = {}

    for _, mag in ipairs(mags or {}) do
        options[#options + 1] = {
            title = ('%s (%s)'):format(mag.label or mag.name, mag.name),
            description = mag.description or 'Magazine item',
            onSelect = function()
                local input = lib.inputDialog('Give Magazines', {
                    {
                        type = 'number',
                        label = 'Amount',
                        default = 1,
                        min = 1,
                        max = Config.MaxMagAmount or 500,
                        required = true
                    }
                })

                if not input then return end
                local amount = tonumber(input[1]) or 1
                TriggerServerEvent('hh_admin_gunmenu:server:giveMagItem', mag.name, amount)
            end
        }
    end

    lib.registerContext({
        id = 'hh_admin_gunmenu_mags',
        title = ('Magazine Items (%d)'):format(#options),
        menu = 'hh_admin_gunmenu_main',
        options = options
    })

    lib.showContext('hh_admin_gunmenu_mags')
end

local function openMainMenu()
    local data = lib.callback.await('hh_admin_gunmenu:server:getMenuData', false)
    if not data or data.ok ~= true then
        notify('error', (data and data.message) or 'Could not open admin gun menu.')
        return
    end

    local weapons = data.weapons or {}
    local mags = data.mags or {}

    lib.registerContext({
        id = 'hh_admin_gunmenu_main',
        title = 'Admin Gun Menu',
        options = {
            {
                title = ('Weapons (%d)'):format(#weapons),
                description = 'Show all configured server weapons and spawn selected one',
                arrow = true,
                onSelect = function()
                    openWeaponsMenu(weapons)
                end
            },
            {
                title = ('Mags (%d)'):format(#mags),
                description = 'Show all configured mag items and give selected amount',
                arrow = true,
                onSelect = function()
                    openMagsMenu(mags)
                end
            }
        }
    })

    lib.showContext('hh_admin_gunmenu_main')
end

RegisterCommand(Config.Command or 'admingunmenu', function()
    openMainMenu()
end, false)

