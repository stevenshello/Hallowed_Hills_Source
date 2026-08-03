fx_version 'cerulean'
game 'gta5'

name 'hh_dojdoc_suite'
author 'Hallowed Hills'
description 'Standalone DOJ/DOC backend suite for QBCore (cases, warrants, court, DOC, probation, evidence custody)'
version '1.0.0'

lua54 'yes'

shared_scripts {
    'config.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua'
}

client_scripts {
    'client/main.lua'
}

dependencies {
    'qb-core',
    'oxmysql'
}
