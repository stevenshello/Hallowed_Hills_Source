fx_version 'cerulean'
game 'gta5'

name 'hh_businesses'
description 'Hallowed Hills business system with working weed kiosk purchases and strain-labeled seed inventory'
version 'hh-v6-weed-kiosk-purchase-distance-fix'

shared_scripts {
    '@qb-core/shared/locale.lua',
    '@hh_core/locales/en.lua',
    '@hh_core/Config/config.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/business_system.lua'
}

client_scripts {
    'client/business_system.lua'
}

dependencies {
    'oxmysql',
    'qb-core',
    'qb-target',
    'hh_core',
    'hh_drugs'
}
