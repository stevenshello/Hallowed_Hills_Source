fx_version 'cerulean'
game 'gta5'
lua54 'yes'
author 'Ghost / Hallowed Hills'
description 'HH_towing - Hallowed Hills repo/wrecker progression job with flatbed two-car recoveries'
version '1.7.1-HH_towing-roadside-start-swap'

dependencies {
    'qb-core',
    'PolyZone',
    'qb-menu'
}

-- Optional integrations checked at runtime: qb-target, LegacyFuel, qb-vehiclekeys / vehiclekeys, qb-inventory.

shared_scripts {
    '@qb-core/shared/locale.lua',
    'config.lua',
    'locales/en.lua'
}

client_scripts {
    '@PolyZone/client.lua',
    '@PolyZone/BoxZone.lua',
    '@PolyZone/ComboZone.lua',
    'client/main.lua'
}

server_scripts {
    'server/main.lua'
}
