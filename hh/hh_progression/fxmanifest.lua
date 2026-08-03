fx_version 'cerulean'
game 'gta5'

name 'hh_progression'
description 'Hallowed Hills XP, skills, and blueprint gating'
version '1.0.0'

shared_scripts {
    '@qb-core/shared/locale.lua',
    '@hh_core/locales/en.lua',
    '@hh_core/Config/config.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/xp_integration.lua',
    'server/crafting_skills.lua',
    'server/blueprint_gating.lua'
}

client_scripts {
    'client/blueprint_integration.lua'
}

dependencies {
    'oxmysql',
    'qb-core',
    'hh_core'
}
