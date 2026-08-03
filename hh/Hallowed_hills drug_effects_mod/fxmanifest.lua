fx_version 'cerulean'
game 'gta5'

name 'Drug Effects Mod'
author 'Your Name'
description 'Realistic drug effects and consumable abilities for FiveM'
version '1.0.0'

shared_scripts {
    '@qb-core/shared/locale.lua',
    'locales/en.lua',
    'config.lua'
}

client_scripts {
    'client/main.lua'
}

server_scripts {
    'server/main.lua'
}

-- No UI page needed for text-based system

lua54 'yes'