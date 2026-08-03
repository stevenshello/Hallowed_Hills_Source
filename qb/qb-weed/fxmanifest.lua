fx_version 'cerulean'
game 'gta5'
lua54 'yes'
author 'Kakarot / HH grow-anywhere patch'
description 'HH weed growing with real-strain breeding map, farm cash/bank purchases, package audit, quality yield, and admin controls'
version 'hh-v40-farm-cash-bank-payments'

shared_scripts {
    'config.lua',
    '@qb-core/shared/locale.lua',
    'locales/en.lua',
    'locales/*.lua'
}

client_script 'client/main.lua'

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua'
}
