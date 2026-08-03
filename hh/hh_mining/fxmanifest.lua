fx_version 'cerulean'
game 'gta5'

name 'hh_mining'
description 'Hallowed Hills mining, ore, diamonds, metals, oil/gas/coal processing, blips, and progress UI' -- lumber/rubber/cotton split to hh_materials
version '1.0.0'

ui_page 'html/progress_bar.html'

shared_scripts {
    '@qb-core/shared/locale.lua',
    '@hh_core/locales/en.lua',
    '@hh_core/Config/config.lua',
    'shared/domain_filter.lua'
}

files {
    'html/progress_bar.html'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua'
}

client_scripts {
    'client/progress_bar.lua',
    'client/progress_bar_notification.lua',
    'client/blips/main.lua',
    'client/processing_interiors.lua',
    'client/main.lua'
}

dependencies {
    'oxmysql',
    'qb-core',
    'qb-target',
    'PolyZone',
    'hh_core',
    'hh_progression',
    'hh_private_shells'
}
