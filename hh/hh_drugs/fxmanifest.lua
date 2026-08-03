fx_version 'cerulean'
game 'gta5'

name 'hh_drugs'
description 'Hallowed Hills illegal drug gathering, drug processing, weed lab, blips, and progress UI' -- lumber/rubber/cotton split to hh_materials
version 'hh-v15-processing-interior-restart-evacuation'

ui_page 'html/progress_bar.html'

shared_scripts {
    '@qb-core/shared/locale.lua',
    '@hh_core/locales/en.lua',
    '@hh_core/Config/config.lua',
    'shared/domain_filter.lua',
    'shared/hh_weed_wax_config.lua'
}

files {
    'html/progress_bar.html'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua',
    'server/hh_simple_weed_lab.lua',
    'server/hh_weed_wax.lua'
}

client_scripts {
    'client/progress_bar.lua',
    'client/progress_bar_notification.lua',
    'client/blips/main.lua',
    'client/processing_interiors.lua',
    'client/hh_simple_weed_lab.lua',
    'client/hh_weed_wax.lua',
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
