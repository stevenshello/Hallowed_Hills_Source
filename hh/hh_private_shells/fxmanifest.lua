fx_version 'cerulean'
game 'gta5'

name 'hh_private_shells'
description 'Hallowed Hills private shells, warehouses, and private processing instances'
version 'hh-v2-interior-restart-evacuation'

shared_scripts {
    '@qb-core/shared/locale.lua',
    '@hh_core/locales/en.lua',
    '@hh_core/Config/config.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/private_shells.lua'
}

client_scripts {
    'client/private_shells.lua'
}

dependencies {
    'oxmysql',
    'qb-core',
    'qb-target',
    'PolyZone',
    'hh_core',
    'hh_progression'
}
