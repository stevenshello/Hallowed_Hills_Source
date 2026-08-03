Config = {}

Config.BrandName = 'Hallowed Hills'
Config.Debug = false
Config.Language = 'en'

-- Commands that open the creator menu.
Config.Commands = { 'blips', 'blipcreator', 'blipcreate' }

-- Permission wall.
-- false = anyone can open/use the creator. Recommended while testing/building.
-- true  = only ACE/QBCore/identifier admins can create/edit/delete/teleport.
Config.RequireAdmin = false

-- ACE setup example for live server:
--   add_ace group.admin hh.blips allow
--   add_principal identifier.license:YOUR_LICENSE_HERE group.admin
Config.AcePermission = 'hh.blips'
Config.ExtraAcePermissions = {
    'command',
    'command.blips',
    'qbcore.god',
    'qbcore.admin'
}

-- QBCore permission fallback.
Config.UseQBCorePermissions = true
Config.QBCorePermissions = { 'god', 'admin' }

-- Emergency direct allow list. Add exact IDs from /hh_blips_perms.
Config.AdminIdentifiers = {}

-- Blip defaults.
Config.DefaultSprite = 1
Config.DefaultColor = 5
Config.DefaultSize = 0.85
Config.DefaultCategory = 'general'
Config.AllowTeleport = true

-- Distance-limited blips refresh client-side on this interval.
Config.DistanceRefreshMs = 1500

-- When true, the UI has category grouping.
Config.EnableCategories = true
Config.Categories = {
    { id = 'general', name = 'General', icon = '◆' },
    { id = 'transport', name = 'Transportation', icon = 'CAR' },
    { id = 'services', name = 'Services', icon = 'JOB' },
    { id = 'shops', name = 'Shops', icon = 'SHOP' },
    { id = 'entertainment', name = 'Entertainment', icon = 'FUN' },
    { id = 'government', name = 'Government', icon = 'GOV' },
    { id = 'emergency', name = 'Emergency', icon = '911' },
    { id = 'other', name = 'Other', icon = '?' }
}

-- Quick presets shown in the creator menu.
Config.Presets = {
    { label = 'Police', sprite = 60, color = 29, category = 'emergency' },
    { label = 'EMS / Hospital', sprite = 61, color = 1, category = 'emergency' },
    { label = 'Mechanic', sprite = 446, color = 5, category = 'services' },
    { label = 'Shop', sprite = 52, color = 2, category = 'shops' },
    { label = 'Garage', sprite = 357, color = 3, category = 'transport' },
    { label = 'Gas', sprite = 361, color = 1, category = 'transport' },
    { label = 'Bank', sprite = 108, color = 2, category = 'services' },
    { label = 'Job', sprite = 280, color = 5, category = 'services' },
    { label = 'Casino', sprite = 679, color = 27, category = 'entertainment' },
    { label = 'Custom', sprite = 1, color = 5, category = 'general' }
}

Config.Notify = function(source, message, notifyType)
    -- Server-side fallback notification.
    TriggerClientEvent('chat:addMessage', source, {
        color = notifyType == 'error' and {255, 80, 80} or {180, 80, 255},
        multiline = true,
        args = { 'HH Blips', message }
    })
end
