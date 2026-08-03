-- FiveM Chemical Robbery Script
-- hh_chemical_robbery
-- Version: 1.0.0

fx_version 'cerulean'
game 'gta5'

author 'Hallowed Hills'
description 'HH Chemical Robbery / Pharmacy Supply System'
version '1.0.0'

dependency 'oxmysql'

shared_scripts {
    '@qb-core/shared/locale.lua',
    'locales/en.lua', -- Default locale
    'config.lua'
}

client_scripts {
    'config.lua',
    'client/main.lua'
}

server_scripts {
    'config.lua',
    'server/main.lua'
}

lua54 'yes'
use_experimental_fxv2_oal 'yes'